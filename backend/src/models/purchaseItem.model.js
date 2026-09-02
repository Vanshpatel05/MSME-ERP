const mongoose = require("mongoose");

const purchaseItemSchema = new mongoose.Schema(
  {
    purchaseId: {
      type: mongoose.Schema.Types.ObjectId,
      required: true,
      ref: "Purchase",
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

    purchasePrice: {
      type: mongoose.Schema.Types.Decimal128,
      required: true,
    },

    lineTotal: {
      type: mongoose.Schema.Types.Decimal128,
      required: true,
    },
  },
  {
    timestamps: true,
    collection: "purchase_items",
  }
);

const PurchaseItem = mongoose.model(
  "PurchaseItem",
  purchaseItemSchema
);

module.exports = PurchaseItem;