const mongoose = require("mongoose");

const salesReturnItemSchema = new mongoose.Schema(
  {
    salesReturnId: {
      type: mongoose.Schema.Types.ObjectId,
      ref: "SalesReturn",
      required: true,
    },

    originalSaleItemId: {
      type: mongoose.Schema.Types.ObjectId,
      ref: "SaleItem",
      required: true,
    },

    productId: {
      type: mongoose.Schema.Types.ObjectId,
      ref: "Product",
      required: true,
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

    returnPrice: {
      type: mongoose.Schema.Types.Decimal128,
      required: true,
    },

    lineTotal: {
      type: mongoose.Schema.Types.Decimal128,
      required: true,
    },

    createdAt: {
      type: Date,
      default: Date.now,
    },
  },
  {
    collection: "sales_return_items",
  }
);

const SalesReturnItem = mongoose.model(
  "SalesReturnItem",
  salesReturnItemSchema
);

module.exports = SalesReturnItem;