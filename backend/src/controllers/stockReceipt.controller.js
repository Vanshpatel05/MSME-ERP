const StockReceipt = require("../models/stockReceipt.model");

const {
  createStockReceipt,
} = require("../services/stockReceipt.service");

const getStockReceipts = async (req, res) => {
  try {
    const stockReceipts = await StockReceipt.find();

    res.status(200).json(stockReceipts);
  } catch (error) {
    res.status(500).json({
      message: "Failed to fetch stock receipts",
      error: error.message,
    });
  }
};

const getStockReceiptById = async (req, res) => {
  try {
    const stockReceipt = await StockReceipt.findById(req.params.id);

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

const getStockReceiptsByBranch = async (req, res) => {
  try {
    const stockReceipts = await StockReceipt.find({
      branchId: req.params.branchId,
    });

    res.status(200).json(stockReceipts);
  } catch (error) {
    res.status(500).json({
      message: "Failed to fetch branch stock receipts",
      error: error.message,
    });
  }
};

const getStockReceiptsByPurchase = async (req, res) => {
  try {
    const stockReceipts = await StockReceipt.find({
      purchaseId: req.params.purchaseId,
    });

    res.status(200).json(stockReceipts);
  } catch (error) {
    res.status(500).json({
      message: "Failed to fetch purchase stock receipts",
      error: error.message,
    });
  }
};

const createStockReceiptController = async (req, res) => {
  try {
    const {
      receiptData,
      items,
    } = req.body;

    if (!receiptData || !items || items.length === 0) {
      return res.status(400).json({
        message: "receiptData and items are required",
      });
    }

    const result = await createStockReceipt({
      receiptData,
      items,
    });

    res.status(201).json({
      message: "Stock receipt created successfully",
      ...result,
    });
  } catch (error) {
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