const mongoose = require("mongoose");

const productSchema = new mongoose.Schema(
  {
    productCode: {
      type: String,
      required: true,
      unique: true,
      trim: true,
    },

    name: {
      type: String,
      required: true,
      trim: true,
    },

    category: {
      type: String,
      trim: true,
    },

    unit: {
      type: String,
      required: true,
      trim: true,
    },

    sellingPrice: {
      type: mongoose.Schema.Types.Decimal128,
      required: true,
      default: 0,
    },

    purchasePrice: {
      type: mongoose.Schema.Types.Decimal128,
    },

    gstRate: {
      type: mongoose.Schema.Types.Decimal128,
    },

    status: {
      type: String,
      required: true,
      default: "active",
      trim: true,
    },
  },
  {
    timestamps: true,
    collection: "products",
  }
);

const Product = mongoose.model("Product", productSchema);

module.exports = Product;