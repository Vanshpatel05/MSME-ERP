const mongoose = require("mongoose");

const saleSchema = new mongoose.Schema(
  {
    invoiceNumber: {
      type: String,
      required: true,
      unique: true,
      trim: true,
    },

    customerId: {
      type: mongoose.Schema.Types.ObjectId,
      ref: "Customer",
    },

    customerName: {
      type: String,
      trim: true,
    },

    customerPhone: {
      type: String,
      trim: true,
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

    taxableAmount: {
      type: mongoose.Schema.Types.Decimal128,
      required: true,
      default: 0,
    },

    cgstAmount: {
      type: mongoose.Schema.Types.Decimal128,
      required: true,
      default: 0,
    },

    sgstAmount: {
      type: mongoose.Schema.Types.Decimal128,
      required: true,
      default: 0,
    },

    igstAmount: {
      type: mongoose.Schema.Types.Decimal128,
      required: true,
      default: 0,
    },

    taxAmount: {
      type: mongoose.Schema.Types.Decimal128,
      required: true,
      default: 0,
    },

    deliveryCharges: {
      type: mongoose.Schema.Types.Decimal128,
      required: true,
      default: 0,
    },

    roundOff: {
      type: mongoose.Schema.Types.Decimal128,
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
      default: true,
    },

    siteId: {
      type: mongoose.Schema.Types.ObjectId,
      ref: "CustomerSite",
    },

    notes: {
      type: String,
      trim: true,
    },

    deliveryAddress: {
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