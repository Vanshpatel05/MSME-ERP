const mongoose = require("mongoose");

const customerLedgerSchema = new mongoose.Schema(
  {
    customerId: {
      type: mongoose.Schema.Types.ObjectId,
      required: true,
      ref: "Customer",
    },

    transactionDate: {
      type: Date,
      required: true,
    },

    transactionType: {
      type: String,
      required: true,
      trim: true,
    },

    referenceId: {
      type: mongoose.Schema.Types.ObjectId,
      required: true,
    },

    debit: {
      type: mongoose.Schema.Types.Decimal128,
      required: true,
      default: 0,
    },

    credit: {
      type: mongoose.Schema.Types.Decimal128,
      required: true,
      default: 0,
    },

    createdBy: {
      type: mongoose.Schema.Types.ObjectId,
      required: true,
      ref: "User",
    },
  },
  {
    timestamps: true,
    collection: "customer_ledger",
  }
);

const CustomerLedger = mongoose.model(
  "CustomerLedger",
  customerLedgerSchema
);

module.exports = CustomerLedger;