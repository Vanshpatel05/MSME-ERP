const mongoose = require("mongoose");

const Inventory = require("../models/inventory.model");

// --------------------------------------------------
// Helpers
// --------------------------------------------------

const isValidObjectId = (value) => {
  return mongoose.Types.ObjectId.isValid(value);
};

// --------------------------------------------------
// Get All Inventory
// --------------------------------------------------

const getInventory = async (req, res) => {
  try {
    const inventory = await Inventory.find()
      .populate("productId")
      .sort({
        branchId: 1,
        productId: 1,
      });

    res.status(200).json(inventory);
  } catch (error) {
    res.status(500).json({
      message: "Failed to fetch inventory",
      error: error.message,
    });
  }
};

// --------------------------------------------------
// Get Inventory By ID
// --------------------------------------------------

const getInventoryById = async (req, res) => {
  try {
    const inventoryId = req.params.id;

    if (!isValidObjectId(inventoryId)) {
      return res.status(400).json({
        message: "Invalid inventory ID",
      });
    }

    const inventory =
      await Inventory.findById(inventoryId);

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

// --------------------------------------------------
// Get Inventory By Branch
// --------------------------------------------------

const getInventoryByBranch = async (req, res) => {
  try {
    const branchId = req.params.branchId;

    if (!isValidObjectId(branchId)) {
      return res.status(400).json({
        message: "Invalid branch ID",
      });
    }

    const inventory =
      await Inventory.find({
        branchId,
      })
        .populate("productId")
        .sort({
          productId: 1,
        });

    res.status(200).json(inventory);
  } catch (error) {
    res.status(500).json({
      message: "Failed to fetch branch inventory",
      error: error.message,
    });
  }
};

// --------------------------------------------------
// Get Inventory By Product
// --------------------------------------------------

const getInventoryByProduct = async (req, res) => {
  try {
    const productId = req.params.productId;

    if (!isValidObjectId(productId)) {
      return res.status(400).json({
        message: "Invalid product ID",
      });
    }

    const inventory =
      await Inventory.find({
        productId,
      }).sort({
        branchId: 1,
      });

    res.status(200).json(inventory);
  } catch (error) {
    res.status(500).json({
      message: "Failed to fetch product inventory",
      error: error.message,
    });
  }
};

// --------------------------------------------------
// Get Inventory By Branch And Product
// --------------------------------------------------

const getInventoryByBranchAndProduct =
  async (req, res) => {
    try {
      const {
        branchId,
        productId,
      } = req.params;

      if (!isValidObjectId(branchId)) {
        return res.status(400).json({
          message: "Invalid branch ID",
        });
      }

      if (!isValidObjectId(productId)) {
        return res.status(400).json({
          message: "Invalid product ID",
        });
      }

      const inventory =
        await Inventory.findOne({
          branchId,
          productId,
        });

      if (!inventory) {
        return res.status(404).json({
          message: "Inventory record not found",
        });
      }

      res.status(200).json(inventory);
    } catch (error) {
      res.status(500).json({
        message:
          "Failed to fetch inventory record",
        error: error.message,
      });
    }
  };

// --------------------------------------------------
// Exports
// --------------------------------------------------

module.exports = {
  getInventory,
  getInventoryById,
  getInventoryByBranch,
  getInventoryByProduct,
  getInventoryByBranchAndProduct,
};