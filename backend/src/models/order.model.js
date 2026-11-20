const mongoose = require("mongoose");

const orderSchema = new mongoose.Schema(
  {
    saleId: {
      type: mongoose.Schema.Types.ObjectId,
      required: true,
      ref: "Sale",
    },

    // Null is allowed only for Walk-in sales.
    customerId: {
      type: mongoose.Schema.Types.ObjectId,
      required: false,
      default: null,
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

    siteId: {
      type: mongoose.Schema.Types.ObjectId,
      ref: "CustomerSite",
    },

    deliveryAddress: {
      type: String,
      required: true,
      trim: true,
    },

    deliveryCharges: {
      type: mongoose.Schema.Types.Decimal128,
      default: 0,
    },

    paymentType: {
      type: String,
      required: true,
      trim: true,
    },

    status: {
      type: String,
      required: true,
      trim: true,
    },

    orderDate: {
      type: Date,
      required: true,
    },

    expectedDeliveryDate: {
      type: Date,
    },

    actualDeliveryDate: {
      type: Date,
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
    collection: "orders",
  }
);

const Order = mongoose.model("Order", orderSchema);

module.exports = Order;