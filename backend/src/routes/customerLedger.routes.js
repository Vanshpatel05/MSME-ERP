const express = require("express");

const {
  getCustomerLedgers,
  getCustomerLedgerById,
  getCustomerLedger,
} = require("../controllers/customerLedger.controller");

const router = express.Router();

// Get all ledger entries
router.get("/", getCustomerLedgers);

// Get ledger for one customer
router.get(
  "/customer/:customerId",
  getCustomerLedger
);

// Get one ledger entry
router.get(
  "/:id",
  getCustomerLedgerById
);

module.exports = router;