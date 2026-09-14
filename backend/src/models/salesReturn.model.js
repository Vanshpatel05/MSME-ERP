const mongoose = require("mongoose");

const salesReturnSchema = new mongoose.Schema(
  {
    returnNumber: {
      type: String,
      required: true,
      unique: true,
      trim: true,
    },

    originalSaleId: {
      type: mongoose.Schema.Types.ObjectId,
      ref: "Sale",
      required: true,
    },

    customerId: {
      type: mongoose.Schema.Types.ObjectId,
      ref: "Customer",
      default: null,
    },

    returnBranchId: {
      type: mongoose.Schema.Types.ObjectId,
      ref: "Branch",
      required: true,
    },

    returnDate: {
      type: Date,
      required: true,
    },

    totalAmount: {
      type: mongoose.Schema.Types.Decimal128,
      required: true,
      default: 0,
    },

    refundMode: {
      type: String,
      enum: [
        "none",
        "cash",
        "upi",
        "bank",
        "other",
        "credit_adjustment",
      ],
      required: true,
    },

    refundAmount: {
      type: mongoose.Schema.Types.Decimal128,
      required: true,
      default: 0,
    },

    reason: {
      type: String,
      trim: true,
      default: null,
    },

    createdBy: {
      type: mongoose.Schema.Types.ObjectId,
      ref: "User",
      required: true,
    },
  },
  {
    collection: "sales_returns",
    timestamps: true,
  }
);

const SalesReturn = mongoose.model(
  "SalesReturn",
  salesReturnSchema
);

module.exports = SalesReturn;