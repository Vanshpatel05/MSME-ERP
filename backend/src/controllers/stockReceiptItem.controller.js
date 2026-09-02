const StockReceiptItem = require("../models/stockReceiptItem.model");

const getStockReceiptItems = async (req, res) => {
  try {
    const items = await StockReceiptItem.find();
    res.status(200).json(items);
  } catch (error) {
    res.status(500).json({
      message: "Failed to fetch stock receipt items",
      error: error.message,
    });
  }
};

const getStockReceiptItemById = async (req, res) => {
  try {
    const item = await StockReceiptItem.findById(req.params.id);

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

const getStockReceiptItemsByReceipt = async (req, res) => {
  try {
    const items = await StockReceiptItem.find({
      stockReceiptId: req.params.stockReceiptId,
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