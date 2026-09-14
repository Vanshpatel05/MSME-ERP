const mongoose = require("mongoose");

const labourTransactionSchema = new mongoose.Schema(
  {
    labourId: {
      type: mongoose.Schema.Types.ObjectId,
      required: true,
      ref: "Labour",
    },

    branchId: {
      type: mongoose.Schema.Types.ObjectId,
      required: true,
      ref: "Branch",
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

    amount: {
      type: mongoose.Schema.Types.Decimal128,
      required: true,
    },

    createdBy: {
      type: mongoose.Schema.Types.ObjectId,
      required: true,
      ref: "User",
    },

    description: {
      type: String,
      trim: true,
    },
  },
  {
    timestamps: true,
    collection: "labour_transactions",
  }
);

const LabourTransaction = mongoose.model(
  "LabourTransaction",
  labourTransactionSchema
);

module.exports = LabourTransaction;