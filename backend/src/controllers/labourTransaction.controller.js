const LabourTransaction = require("../models/labourTransaction.model");

const getLabourTransactions = async (req, res) => {
  try {
    const transactions = await LabourTransaction.find()
      .sort({ transactionDate: -1 });

    res.status(200).json(transactions);
  } catch (error) {
    res.status(500).json({
      message: "Failed to fetch labour transactions",
      error: error.message,
    });
  }
};

const getLabourTransactionById = async (req, res) => {
  try {
    const transaction = await LabourTransaction.findById(
      req.params.id
    );

    if (!transaction) {
      return res.status(404).json({
        message: "Labour transaction not found",
      });
    }

    res.status(200).json(transaction);
  } catch (error) {
    res.status(500).json({
      message: "Failed to fetch labour transaction",
      error: error.message,
    });
  }
};

const getLabourTransactionsByLabour = async (req, res) => {
  try {
    const transactions = await LabourTransaction.find({
      labourId: req.params.labourId,
    }).sort({ transactionDate: -1 });

    res.status(200).json(transactions);
  } catch (error) {
    res.status(500).json({
      message: "Failed to fetch labour transactions",
      error: error.message,
    });
  }
};

module.exports = {
  getLabourTransactions,
  getLabourTransactionById,
  getLabourTransactionsByLabour,
};