const mongoose = require("mongoose");

const customerSchema = new mongoose.Schema(
  {
    customerCode: {
      type: String,
      required: true,
      trim: true,
    },

    name: {
      type: String,
      required: true,
      trim: true,
    },

    customerType: {
      type: String,
      required: true,
      trim: true,
    },

    phone: {
      type: String,
      trim: true,
    },

    address: {
      type: String,
      trim: true,
    },

    email: {
      type: String,
      trim: true,
      lowercase: true,
    },

    pan: {
      type: String,
      trim: true,
      uppercase: true,
    },

    gstNumber: {
      type: String,
      trim: true,
      uppercase: true,
    },

    creditLimit: {
      type: mongoose.Schema.Types.Decimal128,
      default: 0,
    },

    openingBalance: {
      type: mongoose.Schema.Types.Decimal128,
      default: 0,
    },

    openingBalanceType: {
      type: String,
      trim: true,
    },

    status: {
      type: String,
      required: true,
      default: "active",
      trim: true,
    },

    notes: {
      type: String,
      trim: true,
    },
  },
  {
    timestamps: true,
    collection: "customer",
  }
);

const Customer = mongoose.model("Customer", customerSchema);

module.exports = Customer;