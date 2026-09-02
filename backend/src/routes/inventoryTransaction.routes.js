const express = require("express");

const {
  getInventoryTransactions,
  getInventoryTransactionById,
  getInventoryTransactionsByProduct,
  getInventoryTransactionsByBranch,
} = require("../controllers/inventoryTransaction.controller");

const router = express.Router();

router.get("/", getInventoryTransactions);
router.get("/product/:productId", getInventoryTransactionsByProduct);
router.get("/branch/:branchId", getInventoryTransactionsByBranch);
router.get("/:id", getInventoryTransactionById);

module.exports = router;