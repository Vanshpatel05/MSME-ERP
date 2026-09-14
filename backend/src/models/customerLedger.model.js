const mongoose = require("mongoose");

const VALID_TRANSACTION_TYPES = [
  "sale",
  "payment",
  "opening_balance",
  "adjustment",
];

const customerLedgerSchema =
  new mongoose.Schema(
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
        enum: VALID_TRANSACTION_TYPES,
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

// --------------------------------------------------
// Indexes
// --------------------------------------------------

customerLedgerSchema.index({
  customerId: 1,
  transactionDate: 1,
});

customerLedgerSchema.index({
  referenceId: 1,
});

customerLedgerSchema.index({
  createdBy: 1,
});

const CustomerLedger =
  mongoose.model(
    "CustomerLedger",
    customerLedgerSchema
  );

module.exports = CustomerLedger;