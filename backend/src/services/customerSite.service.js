const mongoose = require("mongoose");

const CustomerSite = require("../models/customerSite.model");
const Customer = require("../models/customer.model");
const Order = require("../models/order.model");
const Sale = require("../models/sale.model");

const isValidObjectId = (id) => {
  return mongoose.Types.ObjectId.isValid(id);
};

// Get all customer sites
const getAllCustomerSites = async () => {
  return await CustomerSite.find()
    .sort({ siteName: 1, createdAt: -1 });
};

// Get one customer site
const getCustomerSiteById = async (siteId) => {
  if (!isValidObjectId(siteId)) {
    throw new Error("Invalid customer site ID");
  }

  const customerSite = await CustomerSite.findById(siteId);

  if (!customerSite) {
    throw new Error("Customer site not found");
  }

  return customerSite;
};

// Get all sites belonging to a customer
const getCustomerSitesByCustomer = async (customerId) => {
  if (!isValidObjectId(customerId)) {
    throw new Error("Invalid customer ID");
  }

  const customer = await Customer.findById(customerId);

  if (!customer) {
    throw new Error("Customer not found");
  }

  return await CustomerSite.find({ customerId })
    .sort({ siteName: 1, createdAt: -1 });
};

// Create customer site
const createCustomerSite = async (data) => {
  const {
    siteCode,
    customerId,
    siteName,
    siteAddress,
    status,
    contactPerson,
    contactPhone,
    notes,
  } = data;

  if (!siteCode || !siteCode.trim()) {
    throw new Error("Site code is required");
  }

  if (!customerId || !isValidObjectId(customerId)) {
    throw new Error("Valid customer ID is required");
  }

  if (!siteName || !siteName.trim()) {
    throw new Error("Site name is required");
  }

  if (!siteAddress || !siteAddress.trim()) {
    throw new Error("Site address is required");
  }

  const customer = await Customer.findById(customerId);

  if (!customer) {
    throw new Error("Customer not found");
  }

  const existingSite = await CustomerSite.findOne({
    siteCode: siteCode.trim(),
  });

  if (existingSite) {
    throw new Error("Site code already exists");
  }

  return await CustomerSite.create({
    siteCode: siteCode.trim(),
    customerId,
    siteName: siteName.trim(),
    siteAddress: siteAddress.trim(),
    status: status || "active",
    contactPerson,
    contactPhone,
    notes,
  });
};

// Update customer site
const updateCustomerSite = async (siteId, data) => {
  if (!isValidObjectId(siteId)) {
    throw new Error("Invalid customer site ID");
  }

  const existingSite = await CustomerSite.findById(siteId);

  if (!existingSite) {
    throw new Error("Customer site not found");
  }

  const updateData = {};

  if (data.siteCode !== undefined) {
    if (!data.siteCode.trim()) {
      throw new Error("Site code cannot be empty");
    }

    const duplicateSite = await CustomerSite.findOne({
      siteCode: data.siteCode.trim(),
      _id: { $ne: siteId },
    });

    if (duplicateSite) {
      throw new Error("Site code already exists");
    }

    updateData.siteCode = data.siteCode.trim();
  }

  if (data.customerId !== undefined) {
    if (!isValidObjectId(data.customerId)) {
      throw new Error("Invalid customer ID");
    }

    const customer = await Customer.findById(data.customerId);

    if (!customer) {
      throw new Error("Customer not found");
    }

    updateData.customerId = data.customerId;
  }

  if (data.siteName !== undefined) {
    if (!data.siteName.trim()) {
      throw new Error("Site name cannot be empty");
    }

    updateData.siteName = data.siteName.trim();
  }

  if (data.siteAddress !== undefined) {
    if (!data.siteAddress.trim()) {
      throw new Error("Site address cannot be empty");
    }

    updateData.siteAddress = data.siteAddress.trim();
  }

  if (data.status !== undefined) {
    updateData.status = data.status;
  }

  if (data.contactPerson !== undefined) {
    updateData.contactPerson = data.contactPerson;
  }

  if (data.contactPhone !== undefined) {
    updateData.contactPhone = data.contactPhone;
  }

  if (data.notes !== undefined) {
    updateData.notes = data.notes;
  }

  return await CustomerSite.findByIdAndUpdate(
    siteId,
    updateData,
    {
      new: true,
      runValidators: true,
    }
  );
};

// Delete customer site
const deleteCustomerSite = async (siteId) => {
  if (!isValidObjectId(siteId)) {
    throw new Error("Invalid customer site ID");
  }

  const customerSite = await CustomerSite.findById(siteId);

  if (!customerSite) {
    throw new Error("Customer site not found");
  }

  // Do not physically delete a site that already has business history.
  const orderUsingSite = await Order.exists({
    siteId: siteId,
  });

  const saleUsingSite = await Sale.exists({
    siteId: siteId,
  });

  if (orderUsingSite || saleUsingSite) {
    throw new Error(
      "Customer site cannot be deleted because it is already used in business records. Deactivate it instead."
    );
  }

  await CustomerSite.findByIdAndDelete(siteId);

  return {
    message: "Customer site deleted successfully",
  };
};

module.exports = {
  getAllCustomerSites,
  getCustomerSiteById,
  getCustomerSitesByCustomer,
  createCustomerSite,
  updateCustomerSite,
  deleteCustomerSite,
};