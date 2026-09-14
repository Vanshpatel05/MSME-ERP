const mongoose = require("mongoose");

const {
  getAllSuppliers,
  getSupplierById: getSupplierByIdService,
  createSupplier: createSupplierService,
  updateSupplier: updateSupplierService,
  deleteSupplier: deleteSupplierService,
} = require("../services/supplier.service");

// Get all suppliers
const getSuppliers = async (req, res) => {
  try {
    const suppliers = await getAllSuppliers();

    res.status(200).json(suppliers);
  } catch (error) {
    res.status(500).json({
      message: "Failed to fetch suppliers",
      error: error.message,
    });
  }
};

// Get one supplier
const getSupplierById = async (req, res) => {
  try {
    if (!mongoose.Types.ObjectId.isValid(req.params.id)) {
      return res.status(400).json({
        message: "Invalid supplier ID",
      });
    }

    const supplier = await getSupplierByIdService(
      req.params.id
    );

    res.status(200).json(supplier);
  } catch (error) {
    if (error.message === "Invalid supplier ID") {
      return res.status(400).json({
        message: error.message,
      });
    }

    if (error.message === "Supplier not found") {
      return res.status(404).json({
        message: error.message,
      });
    }

    res.status(500).json({
      message: "Failed to fetch supplier",
      error: error.message,
    });
  }
};

// Create supplier
const createSupplier = async (req, res) => {
  try {
    const supplier = await createSupplierService(req.body);

    res.status(201).json(supplier);
  } catch (error) {
    const clientErrors = [
      "Supplier code is required",
      "Supplier name is required",
      "Supplier code already exists",
    ];

    if (
      clientErrors.includes(error.message) ||
      error.code === 11000
    ) {
      return res.status(400).json({
        message: error.message,
      });
    }

    res.status(500).json({
      message: "Failed to create supplier",
      error: error.message,
    });
  }
};

// Update supplier
const updateSupplier = async (req, res) => {
  try {
    if (!mongoose.Types.ObjectId.isValid(req.params.id)) {
      return res.status(400).json({
        message: "Invalid supplier ID",
      });
    }

    const supplier = await updateSupplierService(
      req.params.id,
      req.body
    );

    res.status(200).json(supplier);
  } catch (error) {
    const clientErrors = [
      "Invalid supplier ID",
      "Supplier not found",
      "Supplier code cannot be empty",
      "Supplier name cannot be empty",
      "Supplier code already exists",
    ];

    if (
      clientErrors.includes(error.message) ||
      error.code === 11000
    ) {
      const statusCode =
        error.message === "Supplier not found"
          ? 404
          : 400;

      return res.status(statusCode).json({
        message: error.message,
      });
    }

    res.status(500).json({
      message: "Failed to update supplier",
      error: error.message,
    });
  }
};

// Delete supplier
const deleteSupplier = async (req, res) => {
  try {
    if (!mongoose.Types.ObjectId.isValid(req.params.id)) {
      return res.status(400).json({
        message: "Invalid supplier ID",
      });
    }

    const result = await deleteSupplierService(
      req.params.id
    );

    res.status(200).json(result);
  } catch (error) {
    if (error.message === "Invalid supplier ID") {
      return res.status(400).json({
        message: error.message,
      });
    }

    if (error.message === "Supplier not found") {
      return res.status(404).json({
        message: error.message,
      });
    }

    if (
      error.message ===
      "Supplier cannot be deleted because purchase history exists. Deactivate the supplier instead."
    ) {
      return res.status(400).json({
        message: error.message,
      });
    }

    res.status(500).json({
      message: "Failed to delete supplier",
      error: error.message,
    });
  }
};

module.exports = {
  getSuppliers,
  getSupplierById,
  createSupplier,
  updateSupplier,
  deleteSupplier,
};