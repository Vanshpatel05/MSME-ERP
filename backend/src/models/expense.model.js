const mongoose = require("mongoose");

const expenseSchema = new mongoose.Schema(
  {
    branchId: {
      type: mongoose.Schema.Types.ObjectId,
      required: true,
      ref: "Branch",
    },

    expenseDate: {
      type: Date,
      required: true,
    },

    expenseCategory: {
      type: String,
      required: true,
      trim: true,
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

    createdBy: {
      type: mongoose.Schema.Types.ObjectId,
      required: true,
      ref: "User",
    },
  },
  {
    timestamps: true,
    collection: "expenses",
  }
);

const Expense = mongoose.model("Expense", expenseSchema);

module.exports = Expense;