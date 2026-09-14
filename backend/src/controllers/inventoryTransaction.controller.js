const mongoose = require("mongoose");

const InventoryTransaction = require("../models/inventoryTransaction.model");

// --------------------------------------------------
// Helpers
// --------------------------------------------------

const isValidObjectId = (value) => {
  return mongoose.Types.ObjectId.isValid(value);
};

// --------------------------------------------------
// Get All Inventory Transactions
// --------------------------------------------------

const getInventoryTransactions = async (req, res) => {
  try {
    const transactions =
      await InventoryTransaction.find()
        .sort({
          createdAt: -1,
        });

    res.status(200).json(transactions);
  } catch (error) {
    res.status(500).json({
      message:
        "Failed to fetch inventory transactions",
      error: error.message,
    });
  }
};

// --------------------------------------------------
// Get Inventory Transaction By ID
// --------------------------------------------------

const getInventoryTransactionById =
  async (req, res) => {
    try {
      const transactionId =
        req.params.id;

      if (
        !isValidObjectId(
          transactionId
        )
      ) {
        return res.status(400).json({
          message:
            "Invalid inventory transaction ID",
        });
      }

      const transaction =
        await InventoryTransaction.findById(
          transactionId
        );

      if (!transaction) {
        return res.status(404).json({
          message:
            "Inventory transaction not found",
        });
      }

      res.status(200).json(
        transaction
      );
    } catch (error) {
      res.status(500).json({
        message:
          "Failed to fetch inventory transaction",
        error: error.message,
      });
    }
  };

// --------------------------------------------------
// Get Inventory Transactions By Product
// --------------------------------------------------

const getInventoryTransactionsByProduct =
  async (req, res) => {
    try {
      const productId =
        req.params.productId;

      if (
        !isValidObjectId(
          productId
        )
      ) {
        return res.status(400).json({
          message:
            "Invalid product ID",
        });
      }

      const transactions =
        await InventoryTransaction.find({
          productId,
        }).sort({
          createdAt: -1,
        });

      res.status(200).json(
        transactions
      );
    } catch (error) {
      res.status(500).json({
        message:
          "Failed to fetch product transactions",
        error: error.message,
      });
    }
  };

// --------------------------------------------------
// Get Inventory Transactions By Branch
// --------------------------------------------------

const getInventoryTransactionsByBranch =
  async (req, res) => {
    try {
      const branchId =
        req.params.branchId;

      if (
        !isValidObjectId(
          branchId
        )
      ) {
        return res.status(400).json({
          message:
            "Invalid branch ID",
        });
      }

      const transactions =
        await InventoryTransaction.find({
          branchId,
        }).sort({
          createdAt: -1,
        });

      res.status(200).json(
        transactions
      );
    } catch (error) {
      res.status(500).json({
        message:
          "Failed to fetch branch transactions",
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