const InventoryTransaction = require("../models/inventoryTransaction.model");

const getInventoryTransactions = async (req, res) => {
  try {
    const transactions = await InventoryTransaction.find()
      .sort({ createdAt: -1 });

    res.status(200).json(transactions);
  } catch (error) {
    res.status(500).json({
      message: "Failed to fetch inventory transactions",
      error: error.message,
    });
  }
};

const getInventoryTransactionById = async (req, res) => {
  try {
    const transaction = await InventoryTransaction.findById(
      req.params.id
    );

    if (!transaction) {
      return res.status(404).json({
        message: "Inventory transaction not found",
      });
    }

    res.status(200).json(transaction);
  } catch (error) {
    res.status(500).json({
      message: "Failed to fetch inventory transaction",
      error: error.message,
    });
  }
};

const getInventoryTransactionsByProduct = async (req, res) => {
  try {
    const transactions = await InventoryTransaction.find({
      productId: req.params.productId,
    }).sort({ createdAt: -1 });

    res.status(200).json(transactions);
  } catch (error) {
    res.status(500).json({
      message: "Failed to fetch product transactions",
      error: error.message,
    });
  }
};

const getInventoryTransactionsByBranch = async (req, res) => {
  try {
    const transactions = await InventoryTransaction.find({
      branchId: req.params.branchId,
    }).sort({ createdAt: -1 });

    res.status(200).json(transactions);
  } catch (error) {
    res.status(500).json({
      message: "Failed to fetch branch transactions",
      error: error.message,
    });
  }
};

module.exports = {
  getInventoryTransactions,
  getInventoryTransactionById,
  getInventoryTransactionsByProduct,
  getInventoryTransactionsByBranch,
};
