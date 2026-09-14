const express = require("express");

const {
  getInventory,
  getInventoryById,
  getInventoryByBranch,
  getInventoryByProduct,
  getInventoryByBranchAndProduct,
} = require("../controllers/inventory.controller");

const router = express.Router();

// Get all inventory
router.get("/", getInventory);

// Get inventory for a specific branch and product
router.get(
  "/branch/:branchId/product/:productId",
  getInventoryByBranchAndProduct
);

// Get all inventory for a branch
router.get(
  "/branch/:branchId",
  getInventoryByBranch
);

// Get inventory across branches for a product
router.get(
  "/product/:productId",
  getInventoryByProduct
);

// Get one inventory record
router.get(
  "/:id",
  getInventoryById
);

module.exports = router;