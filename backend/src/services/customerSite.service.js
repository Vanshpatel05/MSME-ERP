const mongoose = require("mongoose");

const CustomerSite = require("../models/customerSite.model");
const Customer = require("../models/customer.model");
const Order = require("../models/order.model");
const Sale = require("../models/sale.model");
const Payment = require("../models/payment.model");

const isValidObjectId = (id) => {
  return mongoose.Types.ObjectId.isValid(id);
};

const enrichSiteFinancials = async (sites) => {
  if (!sites || sites.length === 0) return [];

  const siteIds = sites.map((s) => s._id);

  // Get sales grouped by siteId
  const salesAgg = await Sale.aggregate([
    {
      $match: {
        siteId: { $in: siteIds },
      },
    },
    {
      $group: {
        _id: "$siteId",
        totalInvoiced: { $sum: "$totalAmount" },
        salesCount: { $sum: 1 },
        saleIds: { $push: "$_id" },
      },
    },
  ]);

  const salesMap = new Map();
  const allSaleIds = [];
  for (const row of salesAgg) {
    salesMap.set(row._id.toString(), {
      totalInvoiced: Number(row.totalInvoiced ? row.totalInvoiced.toString() : 0),
      salesCount: row.salesCount || 0,
      saleIds: row.saleIds || [],
    });
    if (row.saleIds) {
      allSaleIds.push(...row.saleIds);
    }
  }

  // Get payments grouped by siteId or saleId
  const paymentsAgg = await Payment.aggregate([
    {
      $match: {
        $or: [
          { siteId: { $in: siteIds } },
          { saleId: { $in: allSaleIds } },
        ],
      },
    },
    {
      $project: {
        siteId: 1,
        saleId: 1,
        amount: 1,
      },
    },
  ]);

  const paymentsMap = new Map();
  for (const p of paymentsAgg) {
    let targetSiteId = p.siteId ? p.siteId.toString() : null;
    if (!targetSiteId && p.saleId) {
      for (const [sId, sData] of salesMap.entries()) {
        if (sData.saleIds.some((id) => id.toString() === p.saleId.toString())) {
          targetSiteId = sId;
          break;
        }
      }
    }
    if (targetSiteId) {
      const current = paymentsMap.get(targetSiteId) || 0;
      paymentsMap.set(targetSiteId, current + Number(p.amount ? p.amount.toString() : 0));
    }
  }

  return sites.map((site) => {
    const sId = site._id.toString();
    const sData = salesMap.get(sId) || { totalInvoiced: 0, salesCount: 0 };
    const paid = paymentsMap.get(sId) || 0;
    const invoiced = sData.totalInvoiced || 0;
    const due = Math.round((invoiced - paid) * 100) / 100;

    const doc = site.toObject ? site.toObject() : { ...site };
    doc.totalInvoiced = invoiced;
    doc.totalPaid = paid;
    doc.outstanding = due;
    doc.salesCount = sData.salesCount;
    return doc;
  });
};

// Get all customer sites
const getAllCustomerSites = async () => {
  const sites = await CustomerSite.find()
    .sort({ siteName: 1, createdAt: -1 });
  return await enrichSiteFinancials(sites);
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

  const enriched = await enrichSiteFinancials([customerSite]);
  return enriched[0];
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

  const sites = await CustomerSite.find({ customerId })
    .sort({ siteName: 1, createdAt: -1 });
  return await enrichSiteFinancials(sites);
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

  let finalSiteCode = siteCode ? String(siteCode).trim() : "";
  if (!finalSiteCode) {
    const count = await CustomerSite.countDocuments();
    finalSiteCode = `SITE-${String(count + 1).padStart(4, "0")}`;
    let seq = count + 1;
    while (await CustomerSite.exists({ siteCode: finalSiteCode })) {
      seq++;
      finalSiteCode = `SITE-${String(seq).padStart(4, "0")}`;
    }
  } else {
    const existingSite = await CustomerSite.findOne({
      siteCode: finalSiteCode,
    });

    if (existingSite) {
      throw new Error("Site code already exists");
    }
  }

  return await CustomerSite.create({
    siteCode: finalSiteCode,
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