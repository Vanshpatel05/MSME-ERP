const mongoose = require("mongoose");

const dailyBookSchema = new mongoose.Schema(
  {
    branchId: {
      type: mongoose.Schema.Types.ObjectId,
      ref: "Branch",
      required: true,
    },

    bookDate: {
      type: Date,
      required: true,
    },

    openingBalance: {
      type: mongoose.Schema.Types.Decimal128,
      required: true,
      default: 0,
    },

    cashSales: {
      type: mongoose.Schema.Types.Decimal128,
      required: true,
      default: 0,
    },

    upiSales: {
      type: mongoose.Schema.Types.Decimal128,
      required: true,
      default: 0,
    },

    creditSales: {
      type: mongoose.Schema.Types.Decimal128,
      required: true,
      default: 0,
    },

    cashReceived: {
      type: mongoose.Schema.Types.Decimal128,
      required: true,
      default: 0,
    },

    upiReceived: {
      type: mongoose.Schema.Types.Decimal128,
      required: true,
      default: 0,
    },

    bankReceived: {
      type: mongoose.Schema.Types.Decimal128,
      required: true,
      default: 0,
    },

    otherReceived: {
      type: mongoose.Schema.Types.Decimal128,
      required: true,
      default: 0,
    },

    cashRefunded: {
      type: mongoose.Schema.Types.Decimal128,
      required: true,
      default: 0,
    },

    upiRefunded: {
      type: mongoose.Schema.Types.Decimal128,
      required: true,
      default: 0,
    },

    bankRefunded: {
      type: mongoose.Schema.Types.Decimal128,
      required: true,
      default: 0,
    },

    otherRefunded: {
      type: mongoose.Schema.Types.Decimal128,
      required: true,
      default: 0,
    },

    labourWithdrawals: {
      type: mongoose.Schema.Types.Decimal128,
      required: true,
      default: 0,
    },

    totalSales: {
      type: mongoose.Schema.Types.Decimal128,
      required: true,
      default: 0,
    },

    totalCollections: {
      type: mongoose.Schema.Types.Decimal128,
      required: true,
      default: 0,
    },

    totalSalesReturns: {
      type: mongoose.Schema.Types.Decimal128,
      required: true,
      default: 0,
    },

    totalRefunds: {
      type: mongoose.Schema.Types.Decimal128,
      required: true,
      default: 0,
    },

    totalExpenses: {
      type: mongoose.Schema.Types.Decimal128,
      required: true,
      default: 0,
    },

    closingBalance: {
      type: mongoose.Schema.Types.Decimal128,
      required: true,
      default: 0,
    },

    status: {
      type: String,
      required: true,
      default: "open",
    },
  },
  {
    timestamps: true,
    collection: "daily_books",
  }
);

dailyBookSchema.index(
  { branchId: 1, bookDate: 1 },
  { unique: true }
);

module.exports = mongoose.model("DailyBook", dailyBookSchema);