const mongoose = require("mongoose");

const StockTransfer = require("../models/stockTransfer.model");
const StockTransferItem = require("../models/stockTransferItem.model");
const Branch = require("../models/branch.model");
const Product = require("../models/product.model");
const User = require("../models/user.model");

const {
  increaseStock,
  decreaseStock,
} = require("./inventory.service");

const createStockTransfer = async ({
  transferData,
  items,
  createdBy,
}) => {
  // --------------------------------------------------
  // BASIC VALIDATION
  // --------------------------------------------------

  if (!transferData) {
    throw new Error("Transfer data is required");
  }

  if (!items || items.length === 0) {
    throw new Error(
      "Stock transfer must contain at least one item"
    );
  }

  if (!createdBy) {
    throw new Error("Created by user is required");
  }

  if (!mongoose.isValidObjectId(createdBy)) {
    throw new Error("Invalid created by user ID");
  }

  // --------------------------------------------------
  // REQUIRED TRANSFER FIELDS
  // --------------------------------------------------

  if (!transferData.fromBranchId) {
    throw new Error("Source branch is required");
  }

  if (!mongoose.isValidObjectId(transferData.fromBranchId)) {
    throw new Error("Invalid source branch ID");
  }

  if (!transferData.toBranchId) {
    throw new Error("Destination branch is required");
  }

  if (!mongoose.isValidObjectId(transferData.toBranchId)) {
    throw new Error("Invalid destination branch ID");
  }

  if (!transferData.transferDate) {
    throw new Error("Transfer date is required");
  }

  // --------------------------------------------------
  // SAME BRANCH CHECK
  // --------------------------------------------------

  if (
    transferData.fromBranchId.toString() ===
    transferData.toBranchId.toString()
  ) {
    throw new Error(
      "Source and destination branches cannot be the same"
    );
  }

  // --------------------------------------------------
  // DUPLICATE PRODUCT CHECK
  // --------------------------------------------------

  const productIds = new Set();

  for (const item of items) {
    if (!item.productId) {
      throw new Error(
        "Product is required for every stock transfer item"
      );
    }

    if (!mongoose.isValidObjectId(item.productId)) {
      throw new Error("Invalid product ID");
    }

    const productId = item.productId.toString();

    if (productIds.has(productId)) {
      throw new Error(
        "The same product cannot appear more than once in a stock transfer"
      );
    }

    productIds.add(productId);
  }

  // --------------------------------------------------
  // ITEM VALIDATION
  // --------------------------------------------------

  for (const item of items) {
    if (
      item.quantity === undefined ||
      item.quantity === null
    ) {
      throw new Error(
        "Stock transfer quantity is required for every item"
      );
    }

    if (
      !Number.isFinite(Number(item.quantity)) ||
      Number(item.quantity) <= 0
    ) {
      throw new Error(
        "Stock transfer quantity must be greater than zero"
      );
    }

    if (!item.unit || !String(item.unit).trim()) {
      throw new Error(
        "Unit is required for every stock transfer item"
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
    // VERIFY SOURCE BRANCH
    // ------------------------------------------------

    const sourceBranch =
      await Branch.findById(
        transferData.fromBranchId
      ).session(session);

    if (!sourceBranch) {
      throw new Error("Source branch not found");
    }

    // ------------------------------------------------
    // VERIFY DESTINATION BRANCH
    // ------------------------------------------------

    const destinationBranch =
      await Branch.findById(
        transferData.toBranchId
      ).session(session);

    if (!destinationBranch) {
      throw new Error(
        "Destination branch not found"
      );
    }

    // ------------------------------------------------
    // VERIFY PRODUCTS AND UNITS
    // ------------------------------------------------

    const verifiedProducts = new Map();

    for (const item of items) {
      const product =
        await Product.findById(
          item.productId
        ).session(session);

      if (!product) {
        throw new Error(
          `Product not found: ${item.productId}`
        );
      }

      const transferUnit =
        String(item.unit).trim();

      const productUnit =
        String(product.unit || "").trim();

      if (
        productUnit &&
        transferUnit.toLowerCase() !==
          productUnit.toLowerCase()
      ) {
        throw new Error(
          `Unit mismatch for product ${product.name}`
        );
      }

      verifiedProducts.set(
        item.productId.toString(),
        product
      );
    }

    // ------------------------------------------------
    // CREATE STOCK TRANSFER (status: pending)
    // ------------------------------------------------

    const stockTransfer =
      await StockTransfer.create(
        [
          {
            fromBranchId:
              transferData.fromBranchId,

            toBranchId:
              transferData.toBranchId,

            transferDate:
              transferData.transferDate,

            createdBy,

            status: "pending",
          },
        ],
        { session, ordered: true }
      );

    const createdStockTransfer =
      stockTransfer[0];

    const transferItems = [];

    // ------------------------------------------------
    // CREATE ITEMS + DECREASE SOURCE STOCK ONLY
    // ------------------------------------------------

    for (const item of items) {
      const transferItem =
        await StockTransferItem.create(
          [
            {
              transferId:
                createdStockTransfer._id,

              productId:
                item.productId,

              quantity:
                item.quantity,

              unit:
                String(item.unit).trim(),
            },
          ],
          { session, ordered: true }
        );

      transferItems.push(
        transferItem[0]
      );

      // ----------------------------------------------
      // STOCK OUT FROM SOURCE BRANCH ONLY
      // ----------------------------------------------

      await decreaseStock({
        productId:
          item.productId,

        branchId:
          createdStockTransfer.fromBranchId,

        quantity:
          item.quantity,

        unit:
          item.unit,

        createdBy,

        referenceType:
          "stock_transfer",

        referenceId:
          createdStockTransfer._id,

        description:
          `Stock transferred to branch ${createdStockTransfer.toBranchId}`,

        session,
      });
    }

    // ------------------------------------------------
    // COMMIT TRANSACTION
    // ------------------------------------------------

    await session.commitTransaction();

    return {
      stockTransfer:
        createdStockTransfer,

      transferItems,
    };
  } catch (error) {
    await session.abortTransaction();
    throw error;
  } finally {
    await session.endSession();
  }
};

/*
 * --------------------------------------------------
 * ACCEPT STOCK TRANSFER (destination branch)
 * --------------------------------------------------
 * - Verifies transfer is in "pending" status
 * - Increases stock at destination branch
 * - Updates transfer status to "completed"
 * - Records acceptedBy and acceptedAt
 */
const acceptStockTransfer = async ({
  transferId,
  acceptedBy,
}) => {
  if (!transferId) {
    throw new Error("Transfer ID is required");
  }

  if (!mongoose.isValidObjectId(transferId)) {
    throw new Error("Invalid transfer ID");
  }

  if (!acceptedBy) {
    throw new Error("Accepted by user is required");
  }

  if (!mongoose.isValidObjectId(acceptedBy)) {
    throw new Error("Invalid accepted by user ID");
  }

  const session = await mongoose.startSession();

  try {
    session.startTransaction();

    // ------------------------------------------------
    // VERIFY USER
    // ------------------------------------------------

    const user = await User.findById(acceptedBy).session(session);
    if (!user) {
      throw new Error("Accepted by user not found");
    }

    // ------------------------------------------------
    // FIND TRANSFER
    // ------------------------------------------------

    const transfer = await StockTransfer.findById(transferId).session(session);
    if (!transfer) {
      throw new Error("Stock transfer not found");
    }

    // ------------------------------------------------
    // CHECK STATUS
    // ------------------------------------------------
    if (transfer.status !== "pending") {
      throw new Error(
        `Cannot accept transfer with status: ${transfer.status}. Only pending transfers can be accepted.`
      );
    }

    // ------------------------------------------------
    // VERIFY DESTINATION BRANCH
    // ------------------------------------------------

    const destinationBranch = await Branch.findById(transfer.toBranchId).session(session);
    if (!destinationBranch) {
      throw new Error("Destination branch not found");
    }

    // ------------------------------------------------
    // GET TRANSFER ITEMS
    // ------------------------------------------------

    const transferItems = await StockTransferItem.find({
      transferId: transfer._id,
    }).session(session);

    if (transferItems.length === 0) {
      throw new Error("No items found for this transfer");
    }

    // ------------------------------------------------
    // INCREASE STOCK AT DESTINATION BRANCH
    // ------------------------------------------------

    for (const item of transferItems) {
      await increaseStock({
        productId: item.productId,
        branchId: transfer.toBranchId,
        quantity: item.quantity,
        unit: item.unit,
        createdBy: acceptedBy,
        referenceType: "stock_transfer_accept",
        referenceId: transfer._id,
        description: `Stock accepted from branch ${transfer.fromBranchId}`,
        session,
      });
    }

    // ------------------------------------------------
    // UPDATE TRANSFER STATUS
    // ------------------------------------------------

    transfer.status = "completed";
    transfer.acceptedBy = acceptedBy;
    transfer.acceptedAt = new Date();
    await transfer.save({ session });

    await session.commitTransaction();

    return {
      stockTransfer: transfer,
      transferItems,
    };
  } catch (error) {
    await session.abortTransaction();
    throw error;
  } finally {
    await session.endSession();
  }
};

module.exports = {
  createStockTransfer,
  acceptStockTransfer,
};