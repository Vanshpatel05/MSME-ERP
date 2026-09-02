const mongoose = require("mongoose");

const dailyBookSchema = new mongoose.Schema(
  {
    branchId: {
      type: mongoose.Schema.Types.ObjectId,
      required: true,
      ref: "Branch",
    },

    bookDate: {
      type: Date,
      required: true,
    },

    cashSales: {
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
      trim: true,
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

const DailyBook = mongoose.model("DailyBook", dailyBookSchema);

module.exports = DailyBook;