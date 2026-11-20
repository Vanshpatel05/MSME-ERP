const mongoose = require("mongoose");

const Customer = require("../models/customer.model");
const Sale = require("../models/sale.model");
const Payment = require("../models/payment.model");
const CustomerLedger = require("../models/customerLedger.model");
const CustomerSite = require("../models/customerSite.model");

// --------------------------------------------------
// Helpers
// --------------------------------------------------

const isValidObjectId = (value) => {
  return mongoose.Types.ObjectId.isValid(value);
};

const validateCustomerId = (customerId) => {
  if (!isValidObjectId(customerId)) {
    throw new Error("Invalid customer ID");
  }
};

// --------------------------------------------------
// Get All Customers
// --------------------------------------------------

const getAllCustomers = async () => {
  return Customer.aggregate([
    {
      $lookup: {
        from: "customer_ledger",
        localField: "_id",
        foreignField: "customerId",
        as: "ledgerEntries",
      },
    },

    {
      $addFields: {
        outstanding: {
          $round: [
            {
              $subtract: [
                {
                  $add: [
                    {
                      $cond: [
                        { $eq: ["$openingBalanceType", "credit"] },
                        {
                          $multiply: [
                            { $ifNull: ["$openingBalance", 0] },
                            -1,
                          ],
                        },
                        { $ifNull: ["$openingBalance", 0] },
                      ],
                    },
                    {
                      $sum: "$ledgerEntries.debit",
                    },
                  ],
                },
                {
                  $sum: "$ledgerEntries.credit",
                },
              ],
            },
            2,
          ],
        },
      },
    },

    {
      $project: {
        ledgerEntries: 0,
      },
    },

    {
      $sort: {
        name: 1,
        createdAt: -1,
      },
    },
  ]);
};

// --------------------------------------------------
// Get Customer By ID
// --------------------------------------------------

const getCustomerById = async (customerId) => {
  validateCustomerId(customerId);

  const results = await Customer.aggregate([
    {
      $match: {
        _id: new mongoose.Types.ObjectId(String(customerId)),
      },
    },
    {
      $lookup: {
        from: "customer_ledger",
        localField: "_id",
        foreignField: "customerId",
        as: "ledgerEntries",
      },
    },
    {
      $addFields: {
        outstanding: {
          $round: [
            {
              $subtract: [
                {
                  $add: [
                    {
                      $cond: [
                        { $eq: ["$openingBalanceType", "credit"] },
                        {
                          $multiply: [
                            { $ifNull: ["$openingBalance", 0] },
                            -1,
                          ],
                        },
                        { $ifNull: ["$openingBalance", 0] },
                      ],
                    },
                    {
                      $sum: "$ledgerEntries.debit",
                    },
                  ],
                },
                {
                  $sum: "$ledgerEntries.credit",
                },
              ],
            },
            2,
          ],
        },
      },
    },
    {
      $project: {
        ledgerEntries: 0,
      },
    },
  ]);

  if (!results || results.length === 0) {
    throw new Error("Customer not found");
  }

  return results[0];
};

// --------------------------------------------------
// Create Customer
// --------------------------------------------------

const createCustomer = async (data) => {
  if (!data || typeof data !== "object") {
    throw new Error("Customer data is required");
  }

  if (
    !data.name ||
    typeof data.name !== "string" ||
    !data.name.trim()
  ) {
    throw new Error("Customer name is required");
  }

  if (
    !data.customerType ||
    typeof data.customerType !== "string"
  ) {
    throw new Error("Customer type is required");
  }

  // Customer name must be unique (phone numbers are allowed to repeat)
  const escapedName = data.name.trim().replace(/[.*+?^${}()|[\]\\]/g, "\\$&");
  const duplicateByName = await Customer.findOne({
    name: { $regex: `^${escapedName}$`, $options: "i" },
  });

  if (duplicateByName) {
    throw new Error("A customer with this name already exists");
  }

  const customer = await Customer.create({
    ...data,
    name: data.name.trim(),
  });

  return customer;
};

// --------------------------------------------------
// Update Customer
// --------------------------------------------------

const updateCustomer = async (customerId, data) => {
  validateCustomerId(customerId);

  if (!data || typeof data !== "object") {
    throw new Error("Customer data is required");
  }

  if (
    data.name !== undefined &&
    (
      typeof data.name !== "string" ||
      !data.name.trim()
    )
  ) {
    throw new Error("Customer name cannot be empty");
  }

  const updateData = {
    ...data,
  };

  if (updateData.name !== undefined) {
    updateData.name = updateData.name.trim();

    // Name must stay unique across other customers
    const escapedName = updateData.name.replace(/[.*+?^${}()|[\]\\]/g, "\\$&");
    const duplicateByName = await Customer.findOne({
      _id: { $ne: customerId },
      name: { $regex: `^${escapedName}$`, $options: "i" },
    });

    if (duplicateByName) {
      throw new Error("A customer with this name already exists");
    }
  }

  const customer =
    await Customer.findByIdAndUpdate(
      customerId,
      updateData,
      {
        new: true,
        runValidators: true,
      }
    );

  if (!customer) {
    throw new Error("Customer not found");
  }

  return customer;
};

// --------------------------------------------------
// Delete Customer
// --------------------------------------------------

const deleteCustomer = async (customerId) => {
  validateCustomerId(customerId);

  const customer =
    await Customer.findById(customerId);

  if (!customer) {
    throw new Error("Customer not found");
  }

  // A customer with existing business history
  // must not be physically deleted.

  const [
    saleExists,
    paymentExists,
    ledgerExists,
    siteExists,
  ] = await Promise.all([
    Sale.exists({
      customerId: customerId,
    }),

    Payment.exists({
      customerId: customerId,
    }),

    CustomerLedger.exists({
      customerId: customerId,
    }),

    CustomerSite.exists({
      customerId: customerId,
    }),
  ]);

  if (
    saleExists ||
    paymentExists ||
    ledgerExists ||
    siteExists
  ) {
    throw new Error(
      "Customer cannot be deleted because business history exists. Deactivate the customer instead."
    );
  }

  await Customer.findByIdAndDelete(customerId);

  return {
    message: "Customer deleted successfully",
  };
};

module.exports = {
  getAllCustomers,
  getCustomerById,
  createCustomer,
  updateCustomer,
  deleteCustomer,
};