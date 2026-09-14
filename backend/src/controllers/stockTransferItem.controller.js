const mongoose = require("mongoose");

const StockTransferItem = require("../models/stockTransferItem.model");

// --------------------------------------------------
// Helpers
// --------------------------------------------------

const isValidObjectId = (value) => {
  return mongoose.Types.ObjectId.isValid(value);
};

// --------------------------------------------------
// Get All Stock Transfer Items
// --------------------------------------------------

const getStockTransferItems = async (req, res) => {
  try {
    const items =
      await StockTransferItem.find()
        .sort({
          createdAt: -1,
        });

    res.status(200).json(items);
  } catch (error) {
    res.status(500).json({
      message:
        "Failed to fetch stock transfer items",
      error: error.message,
    });
  }
};

// --------------------------------------------------
// Get Stock Transfer Item By ID
// --------------------------------------------------

const getStockTransferItemById = async (
  req,
  res
) => {
  try {
    const itemId =
      req.params.id;

    if (
      !isValidObjectId(itemId)
    ) {
      return res.status(400).json({
        message:
          "Invalid stock transfer item ID",
      });
    }

    const item =
      await StockTransferItem.findById(
        itemId
      );

    if (!item) {
      return res.status(404).json({
        message:
          "Stock transfer item not found",
      });
    }

    res.status(200).json(item);
  } catch (error) {
    res.status(500).json({
      message:
        "Failed to fetch stock transfer item",
      error: error.message,
    });
  }
};

// --------------------------------------------------
// Get Stock Transfer Items By Transfer
// --------------------------------------------------

const getStockTransferItemsByTransfer =
  async (req, res) => {
    try {
      const transferId =
        req.params.transferId;

      if (
        !isValidObjectId(
          transferId
        )
      ) {
        return res.status(400).json({
          message:
            "Invalid stock transfer ID",
        });
      }

      const items =
        await StockTransferItem.find({
          transferId,
        }).sort({
          createdAt: 1,
        });

      res.status(200).json(items);
    } catch (error) {
      res.status(500).json({
        message:
          "Failed to fetch stock transfer items",
        error: error.message,
      });
    }
  };

module.exports = {
  getStockTransferItems,
  getStockTransferItemById,
  getStockTransferItemsByTransfer,
};