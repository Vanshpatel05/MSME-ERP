const mongoose = require("mongoose");

const StockReceipt = require("../models/stockReceipt.model");
const StockReceiptItem = require("../models/stockReceiptItem.model");
const Branch = require("../models/branch.model");
const Product = require("../models/product.model");
const Purchase = require("../models/purchase.model");
const User = require("../models/user.model");

const {
  increaseStock,
} = require("./inventory.service");

const createStockReceiptWithinSession = async ({
  receiptData,
  items,
  createdBy,
  session,
}) => {
  // --------------------------------------------------
  // BASIC VALIDATION
  // --------------------------------------------------

  if (!receiptData) {
    throw new Error("Stock receipt data is required");
  }

  if (!items || !Array.isArray(items) || items.length === 0) {
    throw new Error(
      "Stock receipt must contain at least one item"
    );
  }

  if (!createdBy) {
    throw new Error("Created by user is required");
  }

  if (!mongoose.isValidObjectId(createdBy)) {
    throw new Error("Invalid created by user ID");
  }

  // --------------------------------------------------
  // VERIFY USER
  // --------------------------------------------------

  const userQuery = User.findById(createdBy);

  if (session) {
    userQuery.session(session);
  }

  const user = await userQuery;

  if (!user) {
    throw new Error("User not found");
  }

  if (user.status !== "active") {
    throw new Error("User is not active");
  }

  // --------------------------------------------------
  // REQUIRED RECEIPT FIELDS
  // --------------------------------------------------

  if (!receiptData.branchId) {
    throw new Error("Branch is required");
  }

  if (!mongoose.isValidObjectId(receiptData.branchId)) {
    throw new Error("Invalid branch ID");
  }

  if (!receiptData.receiptDate) {
    throw new Error("Receipt date is required");
  }

  if (!receiptData.status) {
    throw new Error("Stock receipt status is required");
  }

  // --------------------------------------------------
  // VERIFY BRANCH
  // --------------------------------------------------

  const branchQuery = Branch.findById(
    receiptData.branchId
  );

  if (session) {
    branchQuery.session(session);
  }

  const branch = await branchQuery;

  if (!branch) {
    throw new Error("Branch not found");
  }

  // --------------------------------------------------
  // VERIFY PURCHASE IF PROVIDED
  // --------------------------------------------------

  if (receiptData.purchaseId !== undefined &&
      receiptData.purchaseId !== null) {
    if (!mongoose.isValidObjectId(receiptData.purchaseId)) {
      throw new Error("Invalid purchase ID");
    }

    const purchaseQuery = Purchase.findById(
      receiptData.purchaseId
    );

    if (session) {
      purchaseQuery.session(session);
    }

    const purchase = await purchaseQuery;

    if (!purchase) {
      throw new Error("Purchase not found");
    }

    // A receipt for a purchase must be received at the
    // same branch as the purchase.
    if (
      purchase.branchId.toString() !==
      receiptData.branchId.toString()
    ) {
      throw new Error(
        "Stock receipt branch must match the purchase branch"
      );
    }
  }

  // --------------------------------------------------
  // VALIDATE ITEMS
  // --------------------------------------------------

  for (const item of items) {
    if (!item.productId) {
      throw new Error(
        "Product is required for every stock receipt item"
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
        "Stock receipt quantity is required for every item"
      );
    }

    if (
      !Number.isFinite(Number(item.quantity)) ||
      Number(item.quantity) <= 0
    ) {
      throw new Error(
        "Stock receipt quantity must be greater than zero"
      );
    }

    if (!item.unit || !String(item.unit).trim()) {
      throw new Error(
        "Unit is required for every stock receipt item"
      );
    }

    // ----------------------------------------------
    // VERIFY PRODUCT
    // ----------------------------------------------

    const productQuery = Product.findById(
      item.productId
    );

    if (session) {
      productQuery.session(session);
    }

    const product = await productQuery;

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
        String(product.unit).trim().toLowerCase()
    ) {
      throw new Error(
        `Unit mismatch for product ${product.name}`
      );
    }
  }

  // --------------------------------------------------
  // CREATE STOCK RECEIPT
  // --------------------------------------------------

  const stockReceipt = await StockReceipt.create(
    [
      {
        ...receiptData,
        receivedBy: createdBy,
      },
    ],
    { session, ordered: true }
  );

  const createdStockReceipt = stockReceipt[0];

  // --------------------------------------------------
  // CREATE STOCK RECEIPT ITEMS
  // --------------------------------------------------

  const stockReceiptItems = [];

  for (const item of items) {
    const receiptItem =
      await StockReceiptItem.create(
        [
          {
            stockReceiptId:
              createdStockReceipt._id,
            productId: item.productId,
            quantity: item.quantity,
            unit: String(item.unit).trim(),
          },
        ],
        { session, ordered: true }
      );

    stockReceiptItems.push(receiptItem[0]);

    // ------------------------------------------------
    // INCREASE INVENTORY
    // ------------------------------------------------

    await increaseStock({
      productId: item.productId,
      branchId: createdStockReceipt.branchId,
      quantity: item.quantity,
      unit: String(item.unit).trim(),
      createdBy,
      referenceType: "stock_receipt",
      referenceId: createdStockReceipt._id,
      description:
        `Stock received through stock receipt ${createdStockReceipt._id}`,
      session,
    });
  }

  return {
    stockReceipt: createdStockReceipt,
    stockReceiptItems,
  };
};

const createStockReceipt = async ({
  receiptData,
  items,
  createdBy,
}) => {
  const session = await mongoose.startSession();

  try {
    session.startTransaction();

    const result =
      await createStockReceiptWithinSession({
        receiptData,
        items,
        createdBy,
        session,
      });

    await session.commitTransaction();

    return result;
  } catch (error) {
    await session.abortTransaction();
    throw error;
  } finally {
    await session.endSession();
  }
};

module.exports = {
  createStockReceipt,
  createStockReceiptWithinSession,
};