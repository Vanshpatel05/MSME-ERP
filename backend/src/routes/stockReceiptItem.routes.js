const express = require("express");

const {
  getStockReceiptItems,
  getStockReceiptItemById,
  getStockReceiptItemsByReceipt,
} = require("../controllers/stockReceiptItem.controller");

const router = express.Router();

router.get("/", getStockReceiptItems);
router.get("/receipt/:receiptId", getStockReceiptItemsByReceipt);
router.get("/:id", getStockReceiptItemById);

module.exports = router;