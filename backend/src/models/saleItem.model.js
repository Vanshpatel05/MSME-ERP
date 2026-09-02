const mongoose = require("mongoose");

const saleItemSchema = new mongoose.Schema(
  {
    saleId: {
      type: mongoose.Schema.Types.ObjectId,
      required: true,
      ref: "Sale",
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

    sellingPrice: {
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
    collection: "sale_items",
  }
);

const SaleItem = mongoose.model("SaleItem", saleItemSchema);

module.exports = SaleItem;