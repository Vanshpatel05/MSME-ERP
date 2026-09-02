const CustomerLedger = require("../models/customerLedger.model");

const {
  createLedgerEntry,
  getCustomerLedger,
} = require("../services/customerLedger.service");

const getCustomerLedgers = async (req, res) => {
  try {
    const ledgers = await CustomerLedger.find();

    res.status(200).json(ledgers);
  } catch (error) {
    res.status(500).json({
      message: "Failed to fetch customer ledgers",
      error: error.message,
    });
  }
};

const getCustomerLedgerById = async (req, res) => {
  try {
    const ledger = await CustomerLedger.findById(req.params.id);

    if (!ledger) {
      return res.status(404).json({
        message: "Ledger entry not found",
      });
    }

    res.status(200).json(ledger);
  } catch (error) {
    res.status(500).json({
      message: "Failed to fetch ledger entry",
      error: error.message,
    });
  }
};

const getCustomerLedgerController = async (req, res) => {
  try {
    const ledger = await getCustomerLedger(
      req.params.customerId
    );

    res.status(200).json(ledger);
  } catch (error) {
    res.status(500).json({
      message: "Failed to fetch customer ledger",
      error: error.message,
    });
  }
};

const createLedgerEntryController = async (req, res) => {
  try {
    const ledgerEntry = await createLedgerEntry(req.body);

    res.status(201).json({
      message: "Ledger entry created successfully",
      ledgerEntry,
    });
  } catch (error) {
    res.status(500).json({
      message: "Failed to create ledger entry",
      error: error.message,
    });
  }
};

module.exports = {
  getCustomerLedgers,
  getCustomerLedgerById,
  getCustomerLedger: getCustomerLedgerController,
  createLedgerEntryController,
};