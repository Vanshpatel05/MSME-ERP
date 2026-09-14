const mongoose = require("mongoose");

const Branch = require("../models/branch.model");
const Inventory = require("../models/inventory.model");
const InventoryTransaction = require("../models/inventoryTransaction.model");
const Sale = require("../models/sale.model");
const Purchase = require("../models/purchase.model");
const Payment = require("../models/payment.model");
const DailyBook = require("../models/dailyBook.model");
const Expense = require("../models/expense.model");
const Labour = require("../models/labour.model");
const LabourTransaction = require("../models/labourTransaction.model");
const StockTransfer = require("../models/stockTransfer.model");
const StockReceipt = require("../models/stockReceipt.model");

const isValidObjectId = (id) => {
  return mongoose.Types.ObjectId.isValid(id);
};

// --------------------------------------------------
// GET ALL BRANCHES
// --------------------------------------------------

const getAllBranches = async () => {
  return await Branch.find().sort({
    name: 1,
    createdAt: -1,
  });
};

// --------------------------------------------------
// GET BRANCH BY ID
// --------------------------------------------------

const getBranchById = async (branchId) => {
  if (!isValidObjectId(branchId)) {
    throw new Error("Invalid branch ID");
  }

  const branch = await Branch.findById(branchId);

  if (!branch) {
    throw new Error("Branch not found");
  }

  return branch;
};

// --------------------------------------------------
// CREATE BRANCH
// --------------------------------------------------

const createBranch = async (data) => {
  const {
    name,
    code,
    address,
    status,
  } = data;

  if (!name || !name.trim()) {
    throw new Error("Branch name is required");
  }

  if (!code || !code.trim()) {
    throw new Error("Branch code is required");
  }

  if (!address || !address.trim()) {
    throw new Error("Branch address is required");
  }

  const existingCode = await Branch.findOne({
    code: code.trim(),
  });

  if (existingCode) {
    throw new Error("Branch code already exists");
  }

  const branch = await Branch.create({
    name: name.trim(),
    code: code.trim(),
    address: address.trim(),
    status: status || "active",
  });

  return branch;
};

// --------------------------------------------------
// UPDATE BRANCH
// --------------------------------------------------

const updateBranch = async (branchId, data) => {
  if (!isValidObjectId(branchId)) {
    throw new Error("Invalid branch ID");
  }

  const existingBranch = await Branch.findById(branchId);

  if (!existingBranch) {
    throw new Error("Branch not found");
  }

  const updateData = {};

  if (data.name !== undefined) {
    if (
      typeof data.name !== "string" ||
      !data.name.trim()
    ) {
      throw new Error("Branch name cannot be empty");
    }

    updateData.name = data.name.trim();
  }

  if (data.code !== undefined) {
    if (
      typeof data.code !== "string" ||
      !data.code.trim()
    ) {
      throw new Error("Branch code cannot be empty");
    }

    const duplicateCode = await Branch.findOne({
      code: data.code.trim(),
      _id: { $ne: branchId },
    });

    if (duplicateCode) {
      throw new Error("Branch code already exists");
    }

    updateData.code = data.code.trim();
  }

  if (data.address !== undefined) {
    if (
      typeof data.address !== "string" ||
      !data.address.trim()
    ) {
      throw new Error("Branch address cannot be empty");
    }

    updateData.address = data.address.trim();
  }

  if (data.status !== undefined) {
    updateData.status = data.status;
  }

  return await Branch.findByIdAndUpdate(
    branchId,
    updateData,
    {
      new: true,
      runValidators: true,
    }
  );
};

// --------------------------------------------------
// DELETE BRANCH
// --------------------------------------------------

const deleteBranch = async (branchId) => {
  if (!isValidObjectId(branchId)) {
    throw new Error("Invalid branch ID");
  }

  const branch = await Branch.findById(branchId);

  if (!branch) {
    throw new Error("Branch not found");
  }

  // A branch with any business history must not
  // be physically deleted.
  //
  // Deactivate it instead.

  const [
    inventoryExists,
    inventoryTransactionExists,
    salesExist,
    purchasesExist,
    paymentsExist,
    dailyBooksExist,
    expensesExist,
    labourExists,
    labourTransactionExists,
    stockTransfersExist,
    stockReceiptsExist,
  ] = await Promise.all([
    Inventory.exists({
      branchId,
    }),

    InventoryTransaction.exists({
      branchId,
    }),

    Sale.exists({
      $or: [
        {
          sellingBranchId: branchId,
        },
        {
          fulfillmentBranchId: branchId,
        },
      ],
    }),

    Purchase.exists({
      branchId,
    }),

    Payment.exists({
      branchId,
    }),

    DailyBook.exists({
      branchId,
    }),

    Expense.exists({
      branchId,
    }),

    Labour.exists({
      branchId,
    }),

    LabourTransaction.exists({
      branchId,
    }),

    StockTransfer.exists({
      $or: [
        {
          fromBranchId: branchId,
        },
        {
          toBranchId: branchId,
        },
      ],
    }),

    StockReceipt.exists({
      branchId,
    }),
  ]);

  if (
    inventoryExists ||
    inventoryTransactionExists ||
    salesExist ||
    purchasesExist ||
    paymentsExist ||
    dailyBooksExist ||
    expensesExist ||
    labourExists ||
    labourTransactionExists ||
    stockTransfersExist ||
    stockReceiptsExist
  ) {
    throw new Error(
      "Branch cannot be deleted because business history exists. Deactivate the branch instead."
    );
  }

  await Branch.findByIdAndDelete(branchId);

  return {
    message: "Branch deleted successfully",
  };
};

module.exports = {
  getAllBranches,
  getBranchById,
  createBranch,
  updateBranch,
  deleteBranch,
};