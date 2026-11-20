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

    createdBy: {
      type: mongoose.Schema.Types.ObjectId,
      required: true,
      ref: "User",
    },

    status: {
      type: String,
      required: true,
      enum: ["pending", "completed", "cancelled"],
      default: "pending",
      trim: true,
    },

    acceptedBy: {
      type: mongoose.Schema.Types.ObjectId,
      ref: "User",
    },

    acceptedAt: {
      type: Date,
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