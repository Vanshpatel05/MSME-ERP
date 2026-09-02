const StockTransferItem = require("../models/stockTransferItem.model");

const getStockTransferItems = async (req, res) => {
  try {
    const items = await StockTransferItem.find();
    res.status(200).json(items);
  } catch (error) {
    res.status(500).json({
      message: "Failed to fetch stock transfer items",
      error: error.message,
    });
  }
};

const getStockTransferItemById = async (req, res) => {
  try {
    const item = await StockTransferItem.findById(req.params.id);

    if (!item) {
      return res.status(404).json({
        message: "Stock transfer item not found",
      });
    }

    res.status(200).json(item);
  } catch (error) {
    res.status(500).json({
      message: "Failed to fetch stock transfer item",
      error: error.message,
    });
  }
};

const getStockTransferItemsByTransfer = async (req, res) => {
  try {
    const items = await StockTransferItem.find({
      transferId: req.params.transferId,
    });

    res.status(200).json(items);
  } catch (error) {
    res.status(500).json({
      message: "Failed to fetch stock transfer items",
      error: error.message,
    });
  }
};

module.exports = {
  getStockTransferItems,
  getStockTransferItemById,
  getStockTransferItemsByTransfer,
};