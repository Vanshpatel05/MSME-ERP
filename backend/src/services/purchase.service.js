const mongoose = require("mongoose");

const Purchase = require("../models/purchase.model");
const PurchaseItem = require("../models/purchaseItem.model");
const Supplier = require("../models/supplier.model");
const Branch = require("../models/branch.model");
const Product = require("../models/product.model");
const User = require("../models/user.model");

const {
  createStockReceiptWithinSession,
} = require("./stockReceipt.service");

const VALID_PAYMENT_STATUSES = [
  "pending",
  "partial",
  "paid",
];

const createPurchase = async ({
  purchaseData,
  items,
  createdBy,
}) => {
  // --------------------------------------------------
  // BASIC VALIDATION
  // --------------------------------------------------

  if (!purchaseData) {
    throw new Error("Purchase data is required");
  }

  if (!items || items.length === 0) {
    throw new Error(
      "Purchase must contain at least one item"
    );
  }

  if (!createdBy) {
    throw new Error("Created by user is required");
  }

  if (!mongoose.isValidObjectId(createdBy)) {
    throw new Error("Invalid created by user ID");
  }

  // --------------------------------------------------
  // REQUIRED PURCHASE FIELDS
  // --------------------------------------------------

  if (!purchaseData.supplierId) {
    throw new Error("Supplier is required");
  }

  if (!mongoose.isValidObjectId(purchaseData.supplierId)) {
    throw new Error("Invalid supplier ID");
  }

  if (!purchaseData.branchId) {
    throw new Error("Branch is required");
  }

  if (!mongoose.isValidObjectId(purchaseData.branchId)) {
    throw new Error("Invalid branch ID");
  }

  if (!purchaseData.purchaseDate) {
    throw new Error("Purchase date is required");
  }

  if (!purchaseData.invoiceNumber) {
    throw new Error(
      "Purchase invoice number is required"
    );
  }

  if (
    purchaseData.subtotal === undefined ||
    purchaseData.subtotal === null
  ) {
    throw new Error("Purchase subtotal is required");
  }

  if (
    purchaseData.taxAmount === undefined ||
    purchaseData.taxAmount === null
  ) {
    throw new Error(
      "Purchase tax amount is required"
    );
  }

  if (
    purchaseData.totalAmount === undefined ||
    purchaseData.totalAmount === null
  ) {
    throw new Error(
      "Purchase total amount is required"
    );
  }

  if (!purchaseData.paymentStatus) {
    throw new Error(
      "Purchase payment status is required"
    );
  }

  if (
    !VALID_PAYMENT_STATUSES.includes(
      purchaseData.paymentStatus
    )
  ) {
    throw new Error(
      "Invalid purchase payment status"
    );
  }

  // --------------------------------------------------
  // AMOUNT VALIDATION
  // --------------------------------------------------

  const subtotal = Number(
    purchaseData.subtotal
  );

  const taxAmount = Number(
    purchaseData.taxAmount
  );

  const totalAmount = Number(
    purchaseData.totalAmount
  );

  if (!Number.isFinite(subtotal) || subtotal < 0) {
    throw new Error(
      "Purchase subtotal cannot be negative"
    );
  }

  if (
    !Number.isFinite(taxAmount) ||
    taxAmount < 0
  ) {
    throw new Error(
      "Purchase tax amount cannot be negative"
    );
  }

  if (
    !Number.isFinite(totalAmount) ||
    totalAmount < 0
  ) {
    throw new Error(
      "Purchase total amount cannot be negative"
    );
  }

  // --------------------------------------------------
  // ITEM VALIDATION
  // --------------------------------------------------

  for (const item of items) {
    if (!item.productId) {
      throw new Error(
        "Product is required for every purchase item"
      );
    }

    if (!mongoose.isValidObjectId(item.productId)) {
      throw new Error("Invalid product ID");
    }

    if (
      item.quantity === undefined ||
      item.quantity === null
    ) {
      throw new Error(
        "Purchase item quantity is required"
      );
    }

    if (
      !Number.isFinite(Number(item.quantity)) ||
      Number(item.quantity) <= 0
    ) {
      throw new Error(
        "Purchase item quantity must be greater than zero"
      );
    }

    if (!item.unit || !String(item.unit).trim()) {
      throw new Error(
        "Unit is required for every purchase item"
      );
    }

    if (
      item.purchasePrice === undefined ||
      item.purchasePrice === null
    ) {
      throw new Error(
        "Purchase price is required for every purchase item"
      );
    }

    if (
      !Number.isFinite(Number(item.purchasePrice)) ||
      Number(item.purchasePrice) < 0
    ) {
      throw new Error(
        "Purchase price cannot be negative"
      );
    }

    if (
      item.lineTotal === undefined ||
      item.lineTotal === null
    ) {
      throw new Error(
        "Line total is required for every purchase item"
      );
    }

    if (
      !Number.isFinite(Number(item.lineTotal)) ||
      Number(item.lineTotal) < 0
    ) {
      throw new Error(
        "Purchase item line total cannot be negative"
      );
    }
  }

  // --------------------------------------------------
  // START DATABASE TRANSACTION
  // --------------------------------------------------

  const session = await mongoose.startSession();

  try {
    session.startTransaction();

    // ------------------------------------------------
    // VERIFY CREATED BY USER
    // ------------------------------------------------

    const user = await User.findById(
      createdBy
    ).session(session);

    if (!user) {
      throw new Error("Created by user not found");
    }

    // ------------------------------------------------
    // VERIFY SUPPLIER
    // ------------------------------------------------

    const supplier = await Supplier.findById(
      purchaseData.supplierId
    ).session(session);

    if (!supplier) {
      throw new Error("Supplier not found");
    }

    // ------------------------------------------------
    // VERIFY BRANCH
    // ------------------------------------------------

    const branch = await Branch.findById(
      purchaseData.branchId
    ).session(session);

    if (!branch) {
      throw new Error("Branch not found");
    }

    // ------------------------------------------------
    // VERIFY PRODUCTS
    // ------------------------------------------------

    for (const item of items) {
      const product = await Product.findById(
        item.productId
      ).session(session);

      if (!product) {
        throw new Error(
          `Product not found: ${item.productId}`
        );
      }

      // ----------------------------------------------
      // UNIT MATCH
      // ----------------------------------------------

      if (
        product.unit &&
        String(item.unit).trim().toLowerCase() !==
          String(product.unit)
            .trim()
            .toLowerCase()
      ) {
        throw new Error(
          `Unit mismatch for product ${product.name}`
        );
      }
    }

    // ------------------------------------------------
    // CREATE PURCHASE
    // ------------------------------------------------

    const purchase = await Purchase.create(
      [
        {
          ...purchaseData,
          createdBy,
        },
      ],
      { session, ordered: true }
    );

    const createdPurchase = purchase[0];

    // ------------------------------------------------
    // CREATE PURCHASE ITEMS
    // ------------------------------------------------

    const purchaseItems = [];

    for (const item of items) {
      const purchaseItem =
        await PurchaseItem.create(
          [
            {
              purchaseId:
                createdPurchase._id,
              productId: item.productId,
              quantity: item.quantity,
              unit: String(item.unit).trim(),
              purchasePrice:
                item.purchasePrice,
              lineTotal: item.lineTotal,
            },
          ],
          { session, ordered: true }
        );

      purchaseItems.push(purchaseItem[0]);
    }

    // ------------------------------------------------
    // CREATE STOCK RECEIPT
    // ------------------------------------------------

    const stockReceiptResult =
      await createStockReceiptWithinSession({
        receiptData: {
          purchaseId:
            createdPurchase._id,
          branchId:
            createdPurchase.branchId,
          receiptDate:
            createdPurchase.purchaseDate,
          status: "received",
        },
        items,
        createdBy,
        session,
      });

    // ------------------------------------------------
    // COMMIT TRANSACTION
    // ------------------------------------------------

    await session.commitTransaction();

    return {
      purchase: createdPurchase,
      purchaseItems,
      stockReceipt:
        stockReceiptResult.stockReceipt,
      stockReceiptItems:
        stockReceiptResult.stockReceiptItems,
    };
  } catch (error) {
    await session.abortTransaction();
    throw error;
  } finally {
    await session.endSession();
  }
};

module.exports = {
  createPurchase,
};