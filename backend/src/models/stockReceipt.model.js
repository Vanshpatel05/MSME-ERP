const mongoose = require("mongoose");

const stockReceiptSchema = new mongoose.Schema(
  {
    purchaseId: {
      type: mongoose.Schema.Types.ObjectId,
      ref: "Purchase",
    },

    branchId: {
      type: mongoose.Schema.Types.ObjectId,
      required: true,
      ref: "Branch",
    },

    receiptDate: {
      type: Date,
      required: true,
    },

    status: {
      type: String,
      required: true,
      trim: true,
    },

    receivedBy: {
      type: mongoose.Schema.Types.ObjectId,
      required: true,
      ref: "User",
    },

    notes: {
      type: String,
      trim: true,
    },
  },
  {
    timestamps: true,
    collection: "stock_receipts",
  }
);

const StockReceipt = mongoose.model(
  "StockReceipt",
  stockReceiptSchema
);

module.exports = StockReceipt;