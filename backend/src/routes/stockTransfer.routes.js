const express = require("express");

const {
  getStockTransfers,
  getStockTransferById,
  getStockTransfersByBranch,
  createStockTransferController,
  acceptStockTransferController,
} = require("../controllers/stockTransfer.controller");

const router = express.Router();

router.get("/", getStockTransfers);
router.get("/branch/:branchId", getStockTransfersByBranch);
router.get("/:id", getStockTransferById);

router.post("/", createStockTransferController);
router.post("/:id/accept", acceptStockTransferController);

module.exports = router;