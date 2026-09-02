const mongoose = require("mongoose");

const saleSchema = new mongoose.Schema(
  {
    saleNumber: {
      type: String,
      required: true,
      unique: true,
      trim: true,
    },

    customerId: {
      type: mongoose.Schema.Types.ObjectId,
      ref: "Customer",
    },

    sellingBranchId: {
      type: mongoose.Schema.Types.ObjectId,
      required: true,
      ref: "Branch",
    },

    fulfillmentBranchId: {
      type: mongoose.Schema.Types.ObjectId,
      required: true,
      ref: "Branch",
    },

    saleDate: {
      type: Date,
      required: true,
    },

    subtotal: {
      type: mongoose.Schema.Types.Decimal128,
      required: true,
    },

    discount: {
      type: mongoose.Schema.Types.Decimal128,
      required: true,
      default: 0,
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

    paymentType: {
      type: String,
      required: true,
      trim: true,
    },

    paymentStatus: {
      type: String,
      required: true,
      trim: true,
    },

    invoiceRequired: {
      type: Boolean,
      required: true,
      default: false,
    },

    invoiceNumber: {
      type: String,
      trim: true,
    },

    siteId: {
      type: mongoose.Schema.Types.ObjectId,
      ref: "CustomerSite",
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
    collection: "sales",
  }
);

const Sale = mongoose.model("Sale", saleSchema);

module.exports = Sale;