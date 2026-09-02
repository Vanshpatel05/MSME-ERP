const mongoose = require("mongoose");

const purchaseSchema = new mongoose.Schema(
  {
    supplierId: {
      type: mongoose.Schema.Types.ObjectId,
      required: true,
      ref: "Supplier",
    },

    branchId: {
      type: mongoose.Schema.Types.ObjectId,
      required: true,
      ref: "Branch",
    },

    purchaseDate: {
      type: Date,
      required: true,
    },

    invoiceNumber: {
      type: String,
      required: true,
      trim: true,
    },

    subtotal: {
      type: mongoose.Schema.Types.Decimal128,
      required: true,
    },

    taxAmount: {
      type: mongoose.Schema.Types.Decimal128,
      required: true,
      default: 0,
    },

    totalAmount: {
      type: mongoose.Schema.Types.Decimal128,
      required: true,
    },

    paymentStatus: {
      type: String,
      required: true,
      trim: true,
    },

    paymentMode: {
      type: String,
      trim: true,
    },

    notes: {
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
    collection: "purchases",
  }
);

purchaseSchema.index(
  { supplierId: 1, invoiceNumber: 1 },
  { unique: true }
);

const Purchase = mongoose.model("Purchase", purchaseSchema);

module.exports = Purchase;