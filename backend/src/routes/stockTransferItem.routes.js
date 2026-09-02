const express = require("express");

const {
  getStockTransferItems,
  getStockTransferItemById,
  getStockTransferItemsByTransfer,
} = require("../controllers/stockTransferItem.controller");

const router = express.Router();

router.get("/", getStockTransferItems);
router.get("/transfer/:transferId", getStockTransferItemsByTransfer);
router.get("/:id", getStockTransferItemById);

module.exports = router;