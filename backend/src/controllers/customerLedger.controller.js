const mongoose = require("mongoose");

const CustomerLedger = require("../models/customerLedger.model");

const {
  getCustomerLedger: getCustomerLedgerService,
} = require("../services/customerLedger.service");

// --------------------------------------------------
// Get All Customer Ledger Entries
// --------------------------------------------------

const getCustomerLedgers = async (req, res) => {
  try {
    const ledgers =
      await CustomerLedger.find().sort({
        transactionDate: -1,
        createdAt: -1,
      });

    res.status(200).json(ledgers);
  } catch (error) {
    res.status(500).json({
      message:
        "Failed to fetch customer ledgers",
      error: error.message,
    });
  }
};

// --------------------------------------------------
// Get Customer Ledger Entry By ID
// --------------------------------------------------

const getCustomerLedgerById = async (
  req,
  res
) => {
  try {
    const ledgerId = req.params.id;

    if (
      !mongoose.Types.ObjectId.isValid(
        ledgerId
      )
    ) {
      return res.status(400).json({
        message: "Invalid ledger entry ID",
      });
    }

    const ledger =
      await CustomerLedger.findById(
        ledgerId
      );

    if (!ledger) {
      return res.status(404).json({
        message:
          "Ledger entry not found",
      });
    }

    res.status(200).json(ledger);
  } catch (error) {
    res.status(500).json({
      message:
        "Failed to fetch ledger entry",
      error: error.message,
    });
  }
};

// --------------------------------------------------
// Get Customer Ledger
// --------------------------------------------------

const getCustomerLedger = async (
  req,
  res
) => {
  try {
    const customerId =
      req.params.customerId;

    if (
      !mongoose.Types.ObjectId.isValid(
        customerId
      )
    ) {
      return res.status(400).json({
        message: "Invalid customer ID",
      });
    }

    const ledger =
      await getCustomerLedgerService(
        customerId
      );

    res.status(200).json(ledger);
  } catch (error) {
    if (
      error.message ===
      "Customer not found"
    ) {
      return res.status(404).json({
        message: error.message,
      });
    }

    res.status(500).json({
      message:
        "Failed to fetch customer ledger",
      error: error.message,
    });
  }
};

module.exports = {
  getCustomerLedgers,
  getCustomerLedgerById,
  getCustomerLedger,
};