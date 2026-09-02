const express = require("express");

const {
  getStockTransfers,
  getStockTransferById,
  getStockTransfersByBranch,
  createStockTransferController,
} = require("../controllers/stockTransfer.controller");

const router = express.Router();

router.get("/", getStockTransfers);
router.get("/branch/:branchId", getStockTransfersByBranch);
router.get("/:id", getStockTransferById);

router.post("/", createStockTransferController);

module.exports = router;