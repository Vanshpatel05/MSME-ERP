const mongoose = require("mongoose");

const inventorySchema = new mongoose.Schema(
  {
    productId: {
      type: mongoose.Schema.Types.ObjectId,
      required: true,
      ref: "Product",
    },

    branchId: {
      type: mongoose.Schema.Types.ObjectId,
      required: true,
      ref: "Branch",
    },

    quantity: {
      type: mongoose.Schema.Types.Decimal128,
      required: true,
      default: 0,
    },

    reservedQuantity: {
      type: mongoose.Schema.Types.Decimal128,
      required: true,
      default: 0,
    },

    availableQuantity: {
      type: mongoose.Schema.Types.Decimal128,
      required: true,
      default: 0,
    },

    unit: {
      type: String,
      required: true,
      trim: true,
    },

    source: {
      type: String,
      trim: true,
    },
  },
  {
    timestamps: true,
    collection: "inventory",
  }
);

inventorySchema.index(
  { branchId: 1, productId: 1 },
  { unique: true }
);

const Inventory = mongoose.model("Inventory", inventorySchema);

module.exports = Inventory;