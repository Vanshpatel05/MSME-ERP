const mongoose = require("mongoose");

const branchSchema = new mongoose.Schema(
  {
    name: {
      type: String,
      required: true,
      trim: true,
    },

    code: {
      type: String,
      required: true,
      unique: true,
      trim: true,
    },

    address: {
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
  },
  {
    timestamps: true,
    collection: "branches",
  }
);

const Branch = mongoose.model("Branch", branchSchema);

module.exports = Branch;