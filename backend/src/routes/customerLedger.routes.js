const express = require("express");

const {
  getCustomerLedgers,
  getCustomerLedgerById,
  getCustomerLedger,
  createLedgerEntryController,
} = require("../controllers/customerLedger.controller");

const router = express.Router();

router.get("/", getCustomerLedgers);
router.get("/customer/:customerId", getCustomerLedger);
router.get("/:id", getCustomerLedgerById);

router.post("/", createLedgerEntryController);

module.exports = router;