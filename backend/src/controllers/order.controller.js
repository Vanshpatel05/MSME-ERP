const mongoose = require("mongoose");

const {
  getAllOrders,
  getOrderById: getOrderByIdService,
  getOrdersByCustomer: getOrdersByCustomerService,
  getOrdersByBranch: getOrdersByBranchService,
  createOrder: createOrderService,
  updateOrderStatus: updateOrderStatusService,
} = require("../services/order.service");

// --------------------------------------------------
// GET ALL ORDERS
// --------------------------------------------------

const getOrders = async (req, res) => {
  try {
    const orders = await getAllOrders();

    res.status(200).json(orders);
  } catch (error) {
    res.status(500).json({
      message: "Failed to fetch orders",
      error: error.message,
    });
  }
};

// --------------------------------------------------
// GET ORDER BY ID
// --------------------------------------------------

const getOrderById = async (req, res) => {
  try {
    if (!mongoose.Types.ObjectId.isValid(req.params.id)) {
      return res.status(400).json({
        message: "Invalid order ID",
      });
    }

    const order = await getOrderByIdService(req.params.id);

    res.status(200).json(order);
  } catch (error) {
    if (
      error.message === "Invalid order ID" ||
      error.message === "Order not found"
    ) {
      return res.status(
        error.message === "Order not found" ? 404 : 400
      ).json({
        message: error.message,
      });
    }

    res.status(500).json({
      message: "Failed to fetch order",
      error: error.message,
    });
  }
};

// --------------------------------------------------
// GET ORDERS BY CUSTOMER
// --------------------------------------------------

const getOrdersByCustomer = async (req, res) => {
  try {
    if (!mongoose.Types.ObjectId.isValid(req.params.customerId)) {
      return res.status(400).json({
        message: "Invalid customer ID",
      });
    }

    const orders =
      await getOrdersByCustomerService(
        req.params.customerId
      );

    res.status(200).json(orders);
  } catch (error) {
    if (
      error.message === "Invalid customer ID" ||
      error.message === "Customer not found"
    ) {
      return res.status(400).json({
        message: error.message,
      });
    }

    res.status(500).json({
      message: "Failed to fetch customer orders",
      error: error.message,
    });
  }
};

// --------------------------------------------------
// GET ORDERS BY BRANCH
// --------------------------------------------------

const getOrdersByBranch = async (req, res) => {
  try {
    if (!mongoose.Types.ObjectId.isValid(req.params.branchId)) {
      return res.status(400).json({
        message: "Invalid branch ID",
      });
    }

    const orders =
      await getOrdersByBranchService(
        req.params.branchId
      );

    res.status(200).json(orders);
  } catch (error) {
    if (
      error.message === "Invalid branch ID" ||
      error.message === "Branch not found"
    ) {
      return res.status(400).json({
        message: error.message,
      });
    }

    res.status(500).json({
      message: "Failed to fetch branch orders",
      error: error.message,
    });
  }
};

// --------------------------------------------------
// CREATE ORDER
// --------------------------------------------------

const createOrderController = async (req, res) => {
  try {
    const {
      orderData,
      items,
    } = req.body;

    if (!orderData || !Array.isArray(items) || items.length === 0) {
      return res.status(400).json({
        message: "orderData and items are required",
      });
    }

    // createdBy MUST come from authenticated JWT.
    // Never trust createdBy from req.body.
    const createdBy = req.user.userId;

    const result = await createOrderService({
      orderData,
      items,
      createdBy,
    });

    res.status(201).json({
      message: "Order created successfully",
      ...result,
    });
  } catch (error) {
    const badRequestErrors = [
      "Order data is required",
      "Order must contain at least one item",
      "Valid created by user is required",
      "Created by user not found",
      "Created by user is inactive",
      "Valid sale ID is required",
      "Referenced sale not found",
      "An order already exists for this sale",
      "Valid selling branch ID is required",
      "Valid fulfillment branch ID is required",
      "Delivery address is required",
      "Payment type is required",
      "Invalid payment type",
      "Order date is required",
      "Order status is required",
      "Walk-in sale cannot have a customer ID",
      "Walk-in sale cannot have a customer site",
      "Valid customer ID is required for an account customer order",
      "Customer not found",
      "Referenced sale does not belong to the selected customer",
      "Selling branch not found",
      "Fulfillment branch not found",
      "Order selling branch does not match the sale selling branch",
      "Order fulfillment branch does not match the sale fulfillment branch",
      "Order payment type does not match the sale payment type",
      "Invalid customer site ID",
      "Selected site does not belong to the selected customer",
      "Selected customer site is inactive",
      "Referenced sale has no sale items",
      "Order items must exactly match the referenced sale items",
      "Valid product ID is required for every order item",
      "Order item quantity must be greater than zero",
      "Valid non-negative unit price is required",
      "Valid non-negative discount is required",
      "Valid non-negative tax amount is required",
      "Valid non-negative line total is required",
    ];

    if (
      badRequestErrors.includes(error.message) ||
      error.message.startsWith("Product not found:") ||
      error.message.startsWith("Duplicate product in order items:") ||
      error.message.startsWith("Product ") ||
      error.message.startsWith("Order quantity for product") ||
      error.message.startsWith("Order unit price for product") ||
      error.message.startsWith("Order unit for product") ||
      error.message.startsWith("Sale item for product")
    ) {
      return res.status(400).json({
        message: error.message,
      });
    }

    res.status(500).json({
      message: "Failed to create order",
      error: error.message,
    });
  }
};

// --------------------------------------------------
// UPDATE ORDER STATUS
// --------------------------------------------------

const updateOrderStatusController = async (req, res) => {
  try {
    const { id } = req.params;
    const { status, actualDeliveryDate, notes } = req.body;

    const updatedOrder = await updateOrderStatusService(id, {
      status,
      actualDeliveryDate,
      notes,
    });

    res.status(200).json({
      message: `Order status updated to ${status}`,
      order: updatedOrder,
    });
  } catch (error) {
    if (
      error.message === "Invalid order ID" ||
      error.message === "Order not found"
    ) {
      return res.status(error.message === "Order not found" ? 404 : 400).json({
        message: error.message,
      });
    }

    if (
      error.message === "Order status is required" ||
      error.message.startsWith("Invalid order status")
    ) {
      return res.status(400).json({
        message: error.message,
      });
    }

    res.status(500).json({
      message: "Failed to update order status",
      error: error.message,
    });
  }
};

// --------------------------------------------------
// MARK ORDER DELIVERED
// --------------------------------------------------

const markOrderDeliveredController = async (req, res) => {
  try {
    const { id } = req.params;
    const { actualDeliveryDate, notes } = req.body || {};

    const updatedOrder = await updateOrderStatusService(id, {
      status: "delivered",
      actualDeliveryDate: actualDeliveryDate || new Date(),
      notes,
    });

    res.status(200).json({
      message: "Order marked as delivered successfully",
      order: updatedOrder,
    });
  } catch (error) {
    if (
      error.message === "Invalid order ID" ||
      error.message === "Order not found"
    ) {
      return res.status(error.message === "Order not found" ? 404 : 400).json({
        message: error.message,
      });
    }

    res.status(500).json({
      message: "Failed to mark order as delivered",
      error: error.message,
    });
  }
};

module.exports = {
  getOrders,
  getOrderById,
  getOrdersByCustomer,
  getOrdersByBranch,
  createOrderController,
  updateOrderStatusController,
  markOrderDeliveredController,
};