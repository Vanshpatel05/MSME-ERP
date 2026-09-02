const mongoose = require("mongoose");

const stockTransferSchema = new mongoose.Schema(
  {
    fromBranchId: {
      type: mongoose.Schema.Types.ObjectId,
      required: true,
      ref: "Branch",
    },

    toBranchId: {
      type: mongoose.Schema.Types.ObjectId,
      required: true,
      ref: "Branch",
    },

    transferDate: {
      type: Date,
      required: true,
    },

    status: {
      type: String,
      required: true,
      trim: true,
    },

    createdBy: {
      type: mongoose.Schema.Types.ObjectId,
      required: true,
      ref: "User",
    },
  },
  {
    timestamps: true,
    collection: "stock_transfers",
  }
);

const StockTransfer = mongoose.model(
  "StockTransfer",
  stockTransferSchema
);

module.exports = StockTransfer;