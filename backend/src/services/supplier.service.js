const mongoose = require("mongoose");

const Supplier = require("../models/supplier.model");
const Purchase = require("../models/purchase.model");

const isValidObjectId = (id) => {
  return mongoose.Types.ObjectId.isValid(id);
};

const getAllSuppliers = async () => {
  return await Supplier.find().sort({
    name: 1,
    createdAt: -1,
  });
};

const getSupplierById = async (supplierId) => {
  if (!isValidObjectId(supplierId)) {
    throw new Error("Invalid supplier ID");
  }

  const supplier = await Supplier.findById(supplierId);

  if (!supplier) {
    throw new Error("Supplier not found");
  }

  return supplier;
};

const createSupplier = async (data) => {
  const {
    supplierCode,
    name,
    status,
    phone,
    address,
    email,
    gstNumber,
    pan,
    openingBalance,
    notes,
  } = data;

  if (!supplierCode || !supplierCode.trim()) {
    throw new Error("Supplier code is required");
  }

  if (!name || !name.trim()) {
    throw new Error("Supplier name is required");
  }

  const existingSupplier = await Supplier.findOne({
    supplierCode: supplierCode.trim(),
  });

  if (existingSupplier) {
    throw new Error("Supplier code already exists");
  }

  const supplier = await Supplier.create({
    supplierCode: supplierCode.trim(),
    name: name.trim(),
    status: status || "active",
    phone: phone ? phone.trim() : undefined,
    address: address ? address.trim() : undefined,
    email: email ? email.trim().toLowerCase() : undefined,
    gstNumber: gstNumber
      ? gstNumber.trim().toUpperCase()
      : undefined,
    pan: pan ? pan.trim().toUpperCase() : undefined,
    openingBalance,
    notes: notes ? notes.trim() : undefined,
  });

  return supplier;
};

const updateSupplier = async (supplierId, data) => {
  if (!isValidObjectId(supplierId)) {
    throw new Error("Invalid supplier ID");
  }

  const existingSupplier = await Supplier.findById(supplierId);

  if (!existingSupplier) {
    throw new Error("Supplier not found");
  }

  const updateData = {};

  if (data.supplierCode !== undefined) {
    if (!data.supplierCode.trim()) {
      throw new Error("Supplier code cannot be empty");
    }

    const duplicateSupplier = await Supplier.findOne({
      supplierCode: data.supplierCode.trim(),
      _id: { $ne: supplierId },
    });

    if (duplicateSupplier) {
      throw new Error("Supplier code already exists");
    }

    updateData.supplierCode = data.supplierCode.trim();
  }

  if (data.name !== undefined) {
    if (!data.name.trim()) {
      throw new Error("Supplier name cannot be empty");
    }

    updateData.name = data.name.trim();
  }

  if (data.status !== undefined) {
    updateData.status = data.status;
  }

  if (data.phone !== undefined) {
    updateData.phone = data.phone
      ? data.phone.trim()
      : undefined;
  }

  if (data.address !== undefined) {
    updateData.address = data.address
      ? data.address.trim()
      : undefined;
  }

  if (data.email !== undefined) {
    updateData.email = data.email
      ? data.email.trim().toLowerCase()
      : undefined;
  }

  if (data.gstNumber !== undefined) {
    updateData.gstNumber = data.gstNumber
      ? data.gstNumber.trim().toUpperCase()
      : undefined;
  }

  if (data.pan !== undefined) {
    updateData.pan = data.pan
      ? data.pan.trim().toUpperCase()
      : undefined;
  }

  if (data.openingBalance !== undefined) {
    updateData.openingBalance = data.openingBalance;
  }

  if (data.notes !== undefined) {
    updateData.notes = data.notes
      ? data.notes.trim()
      : undefined;
  }

  return await Supplier.findByIdAndUpdate(
    supplierId,
    updateData,
    {
      new: true,
      runValidators: true,
    }
  );
};

const deleteSupplier = async (supplierId) => {
  if (!isValidObjectId(supplierId)) {
    throw new Error("Invalid supplier ID");
  }

  const supplier = await Supplier.findById(supplierId);

  if (!supplier) {
    throw new Error("Supplier not found");
  }

  // Supplier cannot be deleted once purchase history exists.
  const purchaseExists = await Purchase.exists({
    supplierId,
  });

  if (purchaseExists) {
    throw new Error(
      "Supplier cannot be deleted because purchase history exists. Deactivate the supplier instead."
    );
  }

  await Supplier.findByIdAndDelete(supplierId);

  return {
    message: "Supplier deleted successfully",
  };
};

module.exports = {
  getAllSuppliers,
  getSupplierById,
  createSupplier,
  updateSupplier,
  deleteSupplier,
};