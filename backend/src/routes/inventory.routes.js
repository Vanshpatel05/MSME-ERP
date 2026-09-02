const express = require("express");

const {
  getInventory,
  getInventoryById,
  getInventoryByBranch,
  getInventoryByProduct,
  getInventoryByBranchAndProduct,
  createInventory,
  updateInventory,
  deleteInventory,
} = require("../controllers/inventory.controller");

const router = express.Router();

router.get("/", getInventory);

router.get(
  "/branch/:branchId/product/:productId",
  getInventoryByBranchAndProduct
);

router.get("/branch/:branchId", getInventoryByBranch);

router.get("/product/:productId", getInventoryByProduct);

router.get("/:id", getInventoryById);

router.post("/", createInventory);

router.put("/:id", updateInventory);

router.delete("/:id", deleteInventory);

module.exports = router;