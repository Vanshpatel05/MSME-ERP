const mongoose = require("mongoose");

const paymentSchema = new mongoose.Schema(
  {
    customerId: {
      type: mongoose.Schema.Types.ObjectId,
      ref: "Customer",
    },

    saleId: {
      type: mongoose.Schema.Types.ObjectId,
      ref: "Sale",
    },

    siteId: {
      type: mongoose.Schema.Types.ObjectId,
      ref: "CustomerSite",
    },

    paymentDate: {
      type: Date,
      required: true,
    },

    amount: {
      type: mongoose.Schema.Types.Decimal128,
      required: true,
    },

    paymentMode: {
      type: String,
      required: true,
      trim: true,
    },

    branchId: {
      type: mongoose.Schema.Types.ObjectId,
      required: true,
      ref: "Branch",
    },

    receivedBy: {
      type: mongoose.Schema.Types.ObjectId,
      required: true,
      ref: "User",
    },

    referenceNumber: {
      type: String,
      trim: true,
    },

    notes: {
      type: String,
      trim: true,
    },
  },
  {
    timestamps: true,
    collection: "payments",
  }
);

const Payment = mongoose.model("Payment", paymentSchema);

module.exports = Payment;