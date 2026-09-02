const mongoose = require("mongoose");

const stockTransferItemSchema = new mongoose.Schema(
  {
    transferId: {
      type: mongoose.Schema.Types.ObjectId,
      required: true,
      ref: "StockTransfer",
    },

    productId: {
      type: mongoose.Schema.Types.ObjectId,
      required: true,
      ref: "Product",
    },

    quantity: {
      type: mongoose.Schema.Types.Decimal128,
      required: true,
    },

    unit: {
      type: String,
      required: true,
      trim: true,
    },
  },
  {
    timestamps: true,
    collection: "stock_transfer_items",
  }
);

const StockTransferItem = mongoose.model(
  "StockTransferItem",
  stockTransferItemSchema
);

module.exports = StockTransferItem;