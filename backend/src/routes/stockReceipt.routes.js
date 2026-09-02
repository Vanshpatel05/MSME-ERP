const express = require("express");

const {
  getStockReceipts,
  getStockReceiptById,
  getStockReceiptsByBranch,
  getStockReceiptsByPurchase,
  createStockReceiptController,
} = require("../controllers/stockReceipt.controller");

const router = express.Router();

router.get("/", getStockReceipts);
router.get("/branch/:branchId", getStockReceiptsByBranch);
router.get("/purchase/:purchaseId", getStockReceiptsByPurchase);
router.get("/:id", getStockReceiptById);

router.post("/", createStockReceiptController);

module.exports = router;