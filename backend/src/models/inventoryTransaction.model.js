const mongoose = require("mongoose");

const inventoryTransactionSchema = new mongoose.Schema(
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

    transactionType: {
      type: String,
      required: true,
      trim: true,
    },

    quantity: {
      type: mongoose.Schema.Types.Decimal128,
      required: true,
    },

    previousQuantity: {
      type: mongoose.Schema.Types.Decimal128,
      required: true,
    },

    newQuantity: {
      type: mongoose.Schema.Types.Decimal128,
      required: true,
    },

    referenceType: {
      type: String,
      trim: true,
    },

    referenceId: {
      type: mongoose.Schema.Types.ObjectId,
    },

    description: {
      type: String,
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
    collection: "inventory_transactions",
  }
);

const InventoryTransaction = mongoose.model(
  "InventoryTransaction",
  inventoryTransactionSchema
);

module.exports = InventoryTransaction;