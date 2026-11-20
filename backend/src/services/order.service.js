const mongoose = require("mongoose");

const Order = require("../models/order.model");
const OrderItem = require("../models/orderItem.model");
const Customer = require("../models/customer.model");
const CustomerSite = require("../models/customerSite.model");
const Branch = require("../models/branch.model");
const Product = require("../models/product.model");
const Sale = require("../models/sale.model");
const SaleItem = require("../models/saleItem.model");
const User = require("../models/user.model");
const Payment = require("../models/payment.model");

const VALID_PAYMENT_TYPES = [
  "cash",
  "credit",
  "cod",
];

const isValidObjectId = (id) => {
  return mongoose.Types.ObjectId.isValid(id);
};

const getOrdersWithDetails = async (filter = {}) => {
  const orders = await Order.find(filter)
    .sort({ orderDate: -1, createdAt: -1 })
    .populate("saleId")
    .populate("customerId")
    .populate("sellingBranchId")
    .populate("fulfillmentBranchId")
    .populate("siteId")
    .lean();

  if (orders.length === 0) {
    return orders;
  }

  const orderItems = await OrderItem.find({
    orderId: { $in: orders.map((order) => order._id) },
  })
    .populate("productId")
    .lean();

  const itemsByOrderId = new Map();

  for (const item of orderItems) {
    const orderId = item.orderId.toString();
    const items = itemsByOrderId.get(orderId) || [];
    items.push(item);
    itemsByOrderId.set(orderId, items);
  }

  const saleIds = orders
    .map((o) => (o.saleId ? (o.saleId._id || o.saleId) : null))
    .filter(Boolean);

  const payments = await Payment.find({
    saleId: { $in: saleIds },
  }).lean();

  const paymentsBySaleId = new Map();
  for (const p of payments) {
    const sId = p.saleId ? p.saleId.toString() : "";
    if (!sId) continue;
    const list = paymentsBySaleId.get(sId) || [];
    list.push(p);
    paymentsBySaleId.set(sId, list);
  }

  return orders.map((order) => {
    let saleObj = order.saleId;
    if (saleObj && typeof saleObj === "object" && saleObj._id) {
      const sId = saleObj._id.toString();
      const salePayments = paymentsBySaleId.get(sId) || [];
      let totalPaid = 0;
      for (const sp of salePayments) {
        totalPaid += Number(sp.amount?.toString() || 0);
      }
      const totalAmount = Number(saleObj.totalAmount?.toString() || 0);
      const outstandingAmount = Math.max(0, totalAmount - totalPaid);
      saleObj = {
        ...saleObj,
        payments: salePayments,
        paidAmount: totalPaid,
        outstandingAmount,
      };
    }

    return {
      ...order,
      saleId: saleObj,
      items: itemsByOrderId.get(order._id.toString()) || [],
    };
  });
};

const createOrderForSale = async ({
  sale,
  saleItems,
  deliveryData,
  createdBy,
  session,
}) => {
  const deliveryAddress = String(
    deliveryData?.deliveryAddress || ""
  ).trim();

  if (!deliveryAddress) {
    throw new Error("Delivery address is required");
  }

  const existingOrder = await Order.findOne({
    saleId: sale._id,
  }).session(session);

  if (existingOrder) {
    throw new Error("An order already exists for this sale");
  }

  const orderDocuments = await Order.create(
    [
      {
        saleId: sale._id,
        customerId: sale.customerId || null,
        sellingBranchId: sale.sellingBranchId,
        fulfillmentBranchId: sale.fulfillmentBranchId,
        siteId: sale.siteId,
        deliveryAddress,
        deliveryCharges: sale.deliveryCharges,
        paymentType: sale.paymentType,
        status: "pending",
        orderDate: sale.saleDate,
        expectedDeliveryDate:
          deliveryData.expectedDeliveryDate || undefined,
        notes: deliveryData.notes,
        createdBy,
      },
    ],
    { session, ordered: true }
  );

  const order = orderDocuments[0];
  const orderItems = await OrderItem.create(
    saleItems.map((saleItem) => ({
      orderId: order._id,
      productId: saleItem.productId,
      quantity: saleItem.quantity,
      unitPrice: saleItem.sellingPrice,
      discount: 0,
      taxAmount: 0,
      lineTotal: saleItem.lineTotal,
    })),
    { session, ordered: true }
  );

  return { order, orderItems };
};

// --------------------------------------------------
// GET ALL ORDERS
// --------------------------------------------------

const getAllOrders = async () => {
  return getOrdersWithDetails();
};

// --------------------------------------------------
// GET ORDER BY ID
// --------------------------------------------------

const getOrderById = async (orderId) => {
  if (!isValidObjectId(orderId)) {
    throw new Error("Invalid order ID");
  }

  const [order] = await getOrdersWithDetails({ _id: orderId });

  if (!order) {
    throw new Error("Order not found");
  }

  return order;
};

// --------------------------------------------------
// GET ORDERS BY CUSTOMER
// --------------------------------------------------

const getOrdersByCustomer = async (customerId) => {
  if (!isValidObjectId(customerId)) {
    throw new Error("Invalid customer ID");
  }

  const customer = await Customer.findById(customerId);

  if (!customer) {
    throw new Error("Customer not found");
  }

  return getOrdersWithDetails({ customerId });
};

// --------------------------------------------------
// GET ORDERS BY SELLING BRANCH
// --------------------------------------------------

const getOrdersByBranch = async (branchId) => {
  if (!isValidObjectId(branchId)) {
    throw new Error("Invalid branch ID");
  }

  const branch = await Branch.findById(branchId);

  if (!branch) {
    throw new Error("Branch not found");
  }

  return getOrdersWithDetails({
    $or: [
      { sellingBranchId: branchId },
      { fulfillmentBranchId: branchId },
    ],
  });
};

// --------------------------------------------------
// CREATE ORDER
// --------------------------------------------------

const createOrder = async ({
  orderData,
  items,
  createdBy,
}) => {
  // ------------------------------------------------
  // BASIC VALIDATION
  // ------------------------------------------------

  if (!orderData) {
    throw new Error("Order data is required");
  }

  if (!Array.isArray(items) || items.length === 0) {
    throw new Error("Order must contain at least one item");
  }

  if (!createdBy || !isValidObjectId(createdBy)) {
    throw new Error("Valid created by user is required");
  }

  if (!orderData.saleId || !isValidObjectId(orderData.saleId)) {
    throw new Error("Valid sale ID is required");
  }

  if (
    !orderData.sellingBranchId ||
    !isValidObjectId(orderData.sellingBranchId)
  ) {
    throw new Error("Valid selling branch ID is required");
  }

  if (
    !orderData.fulfillmentBranchId ||
    !isValidObjectId(orderData.fulfillmentBranchId)
  ) {
    throw new Error("Valid fulfillment branch ID is required");
  }

  if (!orderData.deliveryAddress) {
    throw new Error("Delivery address is required");
  }

  if (!orderData.paymentType) {
    throw new Error("Payment type is required");
  }

  if (!VALID_PAYMENT_TYPES.includes(orderData.paymentType)) {
    throw new Error("Invalid payment type");
  }

  if (!orderData.orderDate) {
    throw new Error("Order date is required");
  }

  if (!orderData.status) {
    throw new Error("Order status is required");
  }

  // ------------------------------------------------
  // START TRANSACTION
  // ------------------------------------------------

  const session = await mongoose.startSession();

  try {
    session.startTransaction();

    // ------------------------------------------------
    // VERIFY USER
    // ------------------------------------------------

    const user = await User.findById(createdBy)
      .session(session);

    if (!user) {
      throw new Error("Created by user not found");
    }

    if (user.status !== "active") {
      throw new Error("Created by user is inactive");
    }

    // ------------------------------------------------
    // VERIFY SALE
    // ------------------------------------------------

    const sale = await Sale.findById(orderData.saleId)
      .session(session);

    if (!sale) {
      throw new Error("Referenced sale not found");
    }

    // ------------------------------------------------
    // PREVENT DUPLICATE ORDER
    // ------------------------------------------------

    const existingOrder = await Order.findOne({
      saleId: sale._id,
    }).session(session);

    if (existingOrder) {
      throw new Error(
        "An order already exists for this sale"
      );
    }

    // ------------------------------------------------
    // DETERMINE CUSTOMER TYPE
    // ------------------------------------------------

    const isWalkIn = !sale.customerId;

    // ------------------------------------------------
    // CUSTOMER VALIDATION
    // ------------------------------------------------

    if (isWalkIn) {
      if (orderData.customerId) {
        throw new Error(
          "Walk-in sale cannot have a customer ID"
        );
      }

      if (orderData.siteId) {
        throw new Error(
          "Walk-in sale cannot have a customer site"
        );
      }
    } else {
      if (
        !orderData.customerId ||
        !isValidObjectId(orderData.customerId)
      ) {
        throw new Error(
          "Valid customer ID is required for an account customer order"
        );
      }

      const customer = await Customer.findById(
        orderData.customerId
      ).session(session);

      if (!customer) {
        throw new Error("Customer not found");
      }

      if (
        sale.customerId.toString() !==
        orderData.customerId.toString()
      ) {
        throw new Error(
          "Referenced sale does not belong to the selected customer"
        );
      }
    }

    // ------------------------------------------------
    // VERIFY SELLING BRANCH
    // ------------------------------------------------

    const sellingBranch = await Branch.findById(
      orderData.sellingBranchId
    ).session(session);

    if (!sellingBranch) {
      throw new Error("Selling branch not found");
    }

    // ------------------------------------------------
    // VERIFY FULFILLMENT BRANCH
    // ------------------------------------------------

    const fulfillmentBranch = await Branch.findById(
      orderData.fulfillmentBranchId
    ).session(session);

    if (!fulfillmentBranch) {
      throw new Error("Fulfillment branch not found");
    }

    // ------------------------------------------------
    // SALE ↔ SELLING BRANCH
    // ------------------------------------------------

    if (
      sale.sellingBranchId.toString() !==
      orderData.sellingBranchId.toString()
    ) {
      throw new Error(
        "Order selling branch does not match the sale selling branch"
      );
    }

    // ------------------------------------------------
    // SALE ↔ FULFILLMENT BRANCH
    // ------------------------------------------------

    if (
      sale.fulfillmentBranchId.toString() !==
      orderData.fulfillmentBranchId.toString()
    ) {
      throw new Error(
        "Order fulfillment branch does not match the sale fulfillment branch"
      );
    }

    // ------------------------------------------------
    // SALE ↔ PAYMENT TYPE
    // ------------------------------------------------

    if (
      sale.paymentType !==
      orderData.paymentType
    ) {
      throw new Error(
        "Order payment type does not match the sale payment type"
      );
    }

    // ------------------------------------------------
    // VERIFY CUSTOMER SITE
    // ------------------------------------------------

    if (orderData.siteId) {
      if (!isValidObjectId(orderData.siteId)) {
        throw new Error("Invalid customer site ID");
      }

      const site = await CustomerSite.findOne({
        _id: orderData.siteId,
        customerId: sale.customerId,
      }).session(session);

      if (!site) {
        throw new Error(
          "Selected site does not belong to the selected customer"
        );
      }

      if (site.status !== "active") {
        throw new Error(
          "Selected customer site is inactive"
        );
      }
    }

    // ------------------------------------------------
    // LOAD SALE ITEMS
    // ------------------------------------------------

    const saleItems = await SaleItem.find({
      saleId: sale._id,
    })
      .sort({ _id: 1 })
      .session(session);

    if (saleItems.length === 0) {
      throw new Error(
        "Referenced sale has no sale items"
      );
    }

    // ------------------------------------------------
    // ORDER MUST MATCH SALE ITEM COUNT
    // ------------------------------------------------

    if (items.length !== saleItems.length) {
      throw new Error(
        "Order items must exactly match the referenced sale items"
      );
    }

    const saleItemMap = new Map();

    for (const saleItem of saleItems) {
      saleItemMap.set(
        saleItem.productId.toString(),
        saleItem
      );
    }

    const orderProductIds = new Set();

    // ------------------------------------------------
    // VALIDATE EACH ORDER ITEM
    // ------------------------------------------------

    for (const item of items) {
      if (
        !item.productId ||
        !isValidObjectId(item.productId)
      ) {
        throw new Error(
          "Valid product ID is required for every order item"
        );
      }

      const productId = item.productId.toString();

      if (orderProductIds.has(productId)) {
        throw new Error(
          `Duplicate product in order items: ${productId}`
        );
      }

      orderProductIds.add(productId);

      const product = await Product.findById(
        item.productId
      ).session(session);

      if (!product) {
        throw new Error(
          `Product not found: ${item.productId}`
        );
      }

      // Quantity
      if (
        item.quantity === undefined ||
        item.quantity === null ||
        Number(item.quantity) <= 0
      ) {
        throw new Error(
          "Order item quantity must be greater than zero"
        );
      }

      // Unit price
      if (
        item.unitPrice === undefined ||
        item.unitPrice === null ||
        Number(item.unitPrice) < 0
      ) {
        throw new Error(
          "Valid non-negative unit price is required"
        );
      }

      // Discount
      if (
        item.discount === undefined ||
        item.discount === null ||
        Number(item.discount) < 0
      ) {
        throw new Error(
          "Valid non-negative discount is required"
        );
      }

      // Tax
      if (
        item.taxAmount === undefined ||
        item.taxAmount === null ||
        Number(item.taxAmount) < 0
      ) {
        throw new Error(
          "Valid non-negative tax amount is required"
        );
      }

      // Line total
      if (
        item.lineTotal === undefined ||
        item.lineTotal === null ||
        Number(item.lineTotal) < 0
      ) {
        throw new Error(
          "Valid non-negative line total is required"
        );
      }

      // ------------------------------------------------
      // FIND MATCHING SALE ITEM
      // ------------------------------------------------

      const saleItem = saleItemMap.get(productId);

      if (!saleItem) {
        throw new Error(
          `Product ${productId} does not exist in the referenced sale`
        );
      }

      // ------------------------------------------------
      // QUANTITY MUST MATCH SALE
      // ------------------------------------------------

      if (
        Number(item.quantity) !==
        Number(saleItem.quantity)
      ) {
        throw new Error(
          `Order quantity for product ${productId} does not match the sale quantity`
        );
      }

      // ------------------------------------------------
      // PRICE MUST MATCH SALE
      // ------------------------------------------------

      if (
        Number(item.unitPrice) !==
        Number(saleItem.sellingPrice)
      ) {
        throw new Error(
          `Order unit price for product ${productId} does not match the sale price`
        );
      }

      // ------------------------------------------------
      // UNIT MUST MATCH SALE
      // ------------------------------------------------

      if (
        item.unit &&
        saleItem.unit &&
        item.unit !== saleItem.unit
      ) {
        throw new Error(
          `Order unit for product ${productId} does not match the sale unit`
        );
      }
    }

    // ------------------------------------------------
    // ENSURE NO SALE ITEM IS MISSING
    // ------------------------------------------------

    for (const saleItem of saleItems) {
      if (
        !orderProductIds.has(
          saleItem.productId.toString()
        )
      ) {
        throw new Error(
          `Sale item for product ${saleItem.productId} is missing from the order`
        );
      }
    }

    // ------------------------------------------------
    // PREPARE FINAL ORDER
    // ------------------------------------------------

    const finalOrderData = {
      ...orderData,
      customerId: isWalkIn
        ? null
        : orderData.customerId,
      createdBy,
    };

    // ------------------------------------------------
    // CREATE ORDER
    // ------------------------------------------------

    const orderDocuments = await Order.create(
      [finalOrderData],
      { session, ordered: true }
    );

    const createdOrder = orderDocuments[0];

    // ------------------------------------------------
    // CREATE ORDER ITEMS
    // ------------------------------------------------

    const orderItems = [];

    for (const item of items) {
      const orderItemDocuments =
        await OrderItem.create(
          [
            {
              orderId: createdOrder._id,
              productId: item.productId,
              quantity: item.quantity,
              unitPrice: item.unitPrice,
              discount: item.discount,
              taxAmount: item.taxAmount,
              lineTotal: item.lineTotal,
            },
          ],
          { session, ordered: true }
        );

      orderItems.push(orderItemDocuments[0]);
    }

    // ------------------------------------------------
    // COMMIT
    // ------------------------------------------------

    await session.commitTransaction();

    return {
      order: createdOrder,
      orderItems,
    };
  } catch (error) {
    await session.abortTransaction();
    throw error;
  } finally {
    await session.endSession();
  }
};

// --------------------------------------------------
// UPDATE ORDER STATUS (DELIVERED, DISPATCHED, ETC.)
// --------------------------------------------------

const updateOrderStatus = async (
  orderId,
  { status, actualDeliveryDate, notes } = {}
) => {
  if (!isValidObjectId(orderId)) {
    throw new Error("Invalid order ID");
  }

  const order = await Order.findById(orderId);
  if (!order) {
    throw new Error("Order not found");
  }

  if (!status) {
    throw new Error("Order status is required");
  }

  const validStatuses = ["pending", "dispatched", "delivered", "cancelled"];
  const normalizedStatus = status.toLowerCase().trim();
  if (!validStatuses.includes(normalizedStatus)) {
    throw new Error(
      `Invalid order status. Allowed: ${validStatuses.join(", ")}`
    );
  }

  order.status = normalizedStatus;
  if (normalizedStatus === "delivered") {
    order.actualDeliveryDate = actualDeliveryDate
      ? new Date(actualDeliveryDate)
      : (order.actualDeliveryDate || new Date());
  }
  if (notes !== undefined && notes !== null) {
    order.notes = notes;
  }

  await order.save();
  return getOrderById(orderId);
};

module.exports = {
  getAllOrders,
  getOrderById,
  getOrdersByCustomer,
  getOrdersByBranch,
  createOrder,
  createOrderForSale,
  updateOrderStatus,
};