const mongoose = require("mongoose");

const stockReceiptItemSchema = new mongoose.Schema(
  {
    stockReceiptId: {
      type: mongoose.Schema.Types.ObjectId,
      required: true,
      ref: "StockReceipt",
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
    collection: "stock_receipt_items",
  }
);

const StockReceiptItem = mongoose.model(
  "StockReceiptItem",
  stockReceiptItemSchema
);

module.exports = StockReceiptItem;