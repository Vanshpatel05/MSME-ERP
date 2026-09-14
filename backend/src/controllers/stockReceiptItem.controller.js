const mongoose = require("mongoose");

const StockReceiptItem = require("../models/stockReceiptItem.model");

// --------------------------------------------------
// GET ALL STOCK RECEIPT ITEMS
// --------------------------------------------------

const getStockReceiptItems = async (req, res) => {
  try {
    const items = await StockReceiptItem.find().sort({
      createdAt: -1,
    });

    res.status(200).json(items);
  } catch (error) {
    res.status(500).json({
      message: "Failed to fetch stock receipt items",
      error: error.message,
    });
  }
};

// --------------------------------------------------
// GET STOCK RECEIPT ITEM BY ID
// --------------------------------------------------

const getStockReceiptItemById = async (req, res) => {
  try {
    if (!mongoose.Types.ObjectId.isValid(req.params.id)) {
      return res.status(400).json({
        message: "Invalid stock receipt item ID",
      });
    }

    const item = await StockReceiptItem.findById(
      req.params.id
    );

    if (!item) {
      return res.status(404).json({
        message: "Stock receipt item not found",
      });
    }

    res.status(200).json(item);
  } catch (error) {
    res.status(500).json({
      message: "Failed to fetch stock receipt item",
      error: error.message,
    });
  }
};

// --------------------------------------------------
// GET ITEMS BY RECEIPT
// --------------------------------------------------

const getStockReceiptItemsByReceipt = async (req, res) => {
  try {
    if (
      !mongoose.Types.ObjectId.isValid(
        req.params.receiptId
      )
    ) {
      return res.status(400).json({
        message: "Invalid stock receipt ID",
      });
    }

    const items = await StockReceiptItem.find({
      stockReceiptId: req.params.receiptId,
    }).sort({
      createdAt: 1,
    });

    res.status(200).json(items);
  } catch (error) {
    res.status(500).json({
      message: "Failed to fetch stock receipt items",
      error: error.message,
    });
  }
};

module.exports = {
  getStockReceiptItems,
  getStockReceiptItemById,
  getStockReceiptItemsByReceipt,
};