const mongoose = require("mongoose");

const labourSchema = new mongoose.Schema(
  {
    branchId: {
      type: mongoose.Schema.Types.ObjectId,
      required: true,
      ref: "Branch",
    },

    name: {
      type: String,
      required: true,
      trim: true,
    },

    phone: {
      type: String,
      trim: true,
    },

    labourType: {
      type: String,
      required: true,
      trim: true,
    },

    status: {
      type: String,
      required: true,
      default: "active",
      trim: true,
    },

    dailyRate: {
      type: mongoose.Schema.Types.Decimal128,
    },

    notes: {
      type: String,
      trim: true,
    },
  },
  {
    timestamps: true,
    collection: "labour",
  }
);

const Labour = mongoose.model("Labour", labourSchema);

module.exports = Labour;