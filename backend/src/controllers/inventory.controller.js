const Inventory = require("../models/inventory.model");

// Get all inventory
const getInventory = async (req, res) => {
  try {
    const inventory = await Inventory.find();

    res.status(200).json(inventory);
  } catch (error) {
    res.status(500).json({
      message: "Failed to fetch inventory",
      error: error.message,
    });
  }
};

// Get one inventory record
const getInventoryById = async (req, res) => {
  try {
    const inventory = await Inventory.findById(req.params.id);

    if (!inventory) {
      return res.status(404).json({
        message: "Inventory record not found",
      });
    }

    res.status(200).json(inventory);
  } catch (error) {
    res.status(500).json({
      message: "Failed to fetch inventory record",
      error: error.message,
    });
  }
};

// Get inventory for a branch
const getInventoryByBranch = async (req, res) => {
  try {
    const inventory = await Inventory.find({
      branchId: req.params.branchId,
    });

    res.status(200).json(inventory);
  } catch (error) {
    res.status(500).json({
      message: "Failed to fetch branch inventory",
      error: error.message,
    });
  }
};

// Get inventory for a product
const getInventoryByProduct = async (req, res) => {
  try {
    const inventory = await Inventory.find({
      productId: req.params.productId,
    });

    res.status(200).json(inventory);
  } catch (error) {
    res.status(500).json({
      message: "Failed to fetch product inventory",
      error: error.message,
    });
  }
};

// Get inventory for a specific product at a specific branch
const getInventoryByBranchAndProduct = async (req, res) => {
  try {
    const inventory = await Inventory.findOne({
      branchId: req.params.branchId,
      productId: req.params.productId,
    });

    if (!inventory) {
      return res.status(404).json({
        message: "Inventory record not found",
      });
    }

    res.status(200).json(inventory);
  } catch (error) {
    res.status(500).json({
      message: "Failed to fetch inventory record",
      error: error.message,
    });
  }
};

// Create inventory record
const createInventory = async (req, res) => {
  try {
    const inventory = await Inventory.create(req.body);

    res.status(201).json(inventory);
  } catch (error) {
    res.status(500).json({
      message: "Failed to create inventory record",
      error: error.message,
    });
  }
};

// Update inventory record
const updateInventory = async (req, res) => {
  try {
    const inventory = await Inventory.findByIdAndUpdate(
      req.params.id,
      req.body,
      {
        new: true,
        runValidators: true,
      }
    );

    if (!inventory) {
      return res.status(404).json({
        message: "Inventory record not found",
      });
    }

    res.status(200).json(inventory);
  } catch (error) {
    res.status(500).json({
      message: "Failed to update inventory record",
      error: error.message,
    });
  }
};

// Delete inventory record
const deleteInventory = async (req, res) => {
  try {
    const inventory = await Inventory.findByIdAndDelete(req.params.id);

    if (!inventory) {
      return res.status(404).json({
        message: "Inventory record not found",
      });
    }

    res.status(200).json({
      message: "Inventory record deleted successfully",
    });
  } catch (error) {
    res.status(500).json({
      message: "Failed to delete inventory record",
      error: error.message,
    });
  }
};

module.exports = {
  getInventory,
  getInventoryById,
  getInventoryByBranch,
  getInventoryByProduct,
  getInventoryByBranchAndProduct,
  createInventory,
  updateInventory,
  deleteInventory,
};