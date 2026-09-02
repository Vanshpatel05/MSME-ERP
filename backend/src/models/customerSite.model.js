const mongoose = require("mongoose");

const customerSiteSchema = new mongoose.Schema(
  {
    siteCode: {
      type: String,
      required: true,
      unique: true,
      trim: true,
    },

    customerId: {
      type: mongoose.Schema.Types.ObjectId,
      required: true,
      ref: "Customer",
    },

    siteName: {
      type: String,
      required: true,
      trim: true,
    },

    siteAddress: {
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

    contactPerson: {
      type: String,
      trim: true,
    },

    contactPhone: {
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
    collection: "customer_sites",
  }
);

const CustomerSite = mongoose.model("CustomerSite", customerSiteSchema);

module.exports = CustomerSite;