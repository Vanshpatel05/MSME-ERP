const mongoose = require("mongoose");

const StockReceipt = require("../models/stockReceipt.model");

const {
  createStockReceipt,
} = require("../services/stockReceipt.service");

// --------------------------------------------------
// GET ALL STOCK RECEIPTS
// --------------------------------------------------

const getStockReceipts = async (req, res) => {
  try {
    const stockReceipts = await StockReceipt.find().sort({
      receiptDate: -1,
      createdAt: -1,
    });

    res.status(200).json(stockReceipts);
  } catch (error) {
    res.status(500).json({
      message: "Failed to fetch stock receipts",
      error: error.message,
    });
  }
};

// --------------------------------------------------
// GET STOCK RECEIPT BY ID
// --------------------------------------------------

const getStockReceiptById = async (req, res) => {
  try {
    if (!mongoose.Types.ObjectId.isValid(req.params.id)) {
      return res.status(400).json({
        message: "Invalid stock receipt ID",
      });
    }

    const stockReceipt = await StockReceipt.findById(
      req.params.id
    );

    if (!stockReceipt) {
      return res.status(404).json({
        message: "Stock receipt not found",
      });
    }

    res.status(200).json(stockReceipt);
  } catch (error) {
    res.status(500).json({
      message: "Failed to fetch stock receipt",
      error: error.message,
    });
  }
};

// --------------------------------------------------
// GET STOCK RECEIPTS BY BRANCH
// --------------------------------------------------

const getStockReceiptsByBranch = async (req, res) => {
  try {
    if (
      !mongoose.Types.ObjectId.isValid(
        req.params.branchId
      )
    ) {
      return res.status(400).json({
        message: "Invalid branch ID",
      });
    }

    const stockReceipts = await StockReceipt.find({
      branchId: req.params.branchId,
    }).sort({
      receiptDate: -1,
      createdAt: -1,
    });

    res.status(200).json(stockReceipts);
  } catch (error) {
    res.status(500).json({
      message: "Failed to fetch branch stock receipts",
      error: error.message,
    });
  }
};

// --------------------------------------------------
// GET STOCK RECEIPTS BY PURCHASE
// --------------------------------------------------

const getStockReceiptsByPurchase = async (req, res) => {
  try {
    if (
      !mongoose.Types.ObjectId.isValid(
        req.params.purchaseId
      )
    ) {
      return res.status(400).json({
        message: "Invalid purchase ID",
      });
    }

    const stockReceipts = await StockReceipt.find({
      purchaseId: req.params.purchaseId,
    }).sort({
      receiptDate: -1,
      createdAt: -1,
    });

    res.status(200).json(stockReceipts);
  } catch (error) {
    res.status(500).json({
      message: "Failed to fetch purchase stock receipts",
      error: error.message,
    });
  }
};

// --------------------------------------------------
// CREATE STOCK RECEIPT
// --------------------------------------------------

const createStockReceiptController = async (req, res) => {
  try {
    const {
      receiptData,
      items,
    } = req.body;

    if (
      !receiptData ||
      !items ||
      !Array.isArray(items) ||
      items.length === 0
    ) {
      return res.status(400).json({
        message:
          "receiptData and at least one item are required",
      });
    }

    // createdBy MUST come from the authenticated user.
    // Never trust receivedBy from the client.
    const createdBy = req.user.userId;

    const result = await createStockReceipt({
      receiptData,
      items,
      createdBy,
    });

    res.status(201).json({
      message: "Stock receipt created successfully",
      ...result,
    });
  } catch (error) {
    const clientErrors = [
      "Stock receipt data is required",
      "Stock receipt must contain at least one item",
      "Created by user is required",
      "Invalid created by user ID",
      "User not found",
      "User is not active",
      "Branch is required",
      "Invalid branch ID",
      "Branch not found",
      "Receipt date is required",
      "Stock receipt status is required",
      "Invalid purchase ID",
      "Purchase not found",
      "Stock receipt branch must match the purchase branch",
      "Product is required for every stock receipt item",
      "Invalid product ID",
      "Stock receipt quantity is required for every item",
      "Stock receipt quantity must be greater than zero",
      "Unit is required for every stock receipt item",
    ];

    if (
      clientErrors.includes(error.message) ||
      error.message.startsWith("Product not found:") ||
      error.message.startsWith("Unit mismatch for product")
    ) {
      return res.status(400).json({
        message: error.message,
      });
    }

    res.status(500).json({
      message: "Failed to create stock receipt",
      error: error.message,
    });
  }
};

module.exports = {
  getStockReceipts,
  getStockReceiptById,
  getStockReceiptsByBranch,
  getStockReceiptsByPurchase,
  createStockReceiptController,
};