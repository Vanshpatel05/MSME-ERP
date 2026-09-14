const mongoose = require("mongoose");

const StockTransfer = require("../models/stockTransfer.model");

const {
  createStockTransfer,
} = require("../services/stockTransfer.service");

// --------------------------------------------------
// Helpers
// --------------------------------------------------

const isValidObjectId = (value) => {
  return mongoose.Types.ObjectId.isValid(value);
};

// --------------------------------------------------
// Get All Stock Transfers
// --------------------------------------------------

const getStockTransfers = async (req, res) => {
  try {
    const stockTransfers =
      await StockTransfer.find()
        .sort({
          transferDate: -1,
          createdAt: -1,
        });

    res.status(200).json(stockTransfers);
  } catch (error) {
    res.status(500).json({
      message:
        "Failed to fetch stock transfers",
      error: error.message,
    });
  }
};

// --------------------------------------------------
// Get Stock Transfer By ID
// --------------------------------------------------

const getStockTransferById = async (
  req,
  res
) => {
  try {
    const transferId =
      req.params.id;

    if (
      !isValidObjectId(
        transferId
      )
    ) {
      return res.status(400).json({
        message:
          "Invalid stock transfer ID",
      });
    }

    const stockTransfer =
      await StockTransfer.findById(
        transferId
      );

    if (!stockTransfer) {
      return res.status(404).json({
        message:
          "Stock transfer not found",
      });
    }

    res.status(200).json(
      stockTransfer
    );
  } catch (error) {
    res.status(500).json({
      message:
        "Failed to fetch stock transfer",
      error: error.message,
    });
  }
};

// --------------------------------------------------
// Get Stock Transfers By Branch
// --------------------------------------------------
//
// Returns transfers where the branch is either:
// - the source branch
// - the destination branch
//
// This is useful for both DCD-01 and DCD-02.
// --------------------------------------------------

const getStockTransfersByBranch = async (
  req,
  res
) => {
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

    const stockTransfers =
      await StockTransfer.find({
        $or: [
          {
            fromBranchId:
              branchId,
          },
          {
            toBranchId:
              branchId,
          },
        ],
      }).sort({
        transferDate: -1,
        createdAt: -1,
      });

    res.status(200).json(
      stockTransfers
    );
  } catch (error) {
    res.status(500).json({
      message:
        "Failed to fetch branch stock transfers",
      error: error.message,
    });
  }
};

// --------------------------------------------------
// Create Stock Transfer
// --------------------------------------------------

const createStockTransferController =
  async (req, res) => {
    try {
      // ----------------------------------------------
      // Authenticated user
      // ----------------------------------------------

      if (
        !req.user ||
        !req.user.userId
      ) {
        return res.status(401).json({
          message:
            "Authenticated user information is missing",
        });
      }

      const {
        transferData,
        items,
      } = req.body;

      if (
        !transferData ||
        !Array.isArray(items) ||
        items.length === 0
      ) {
        return res.status(400).json({
          message:
            "transferData and items are required",
        });
      }

      // ----------------------------------------------
      // Never trust createdBy from the client.
      // ----------------------------------------------

      const createdBy =
        req.user.userId;

      // ----------------------------------------------
      // Create transfer through the service.
      //
      // The service is responsible for the actual
      // transaction:
      //
      // source stock ↓
      // destination stock ↑
      // inventory transactions
      // transfer record
      // ----------------------------------------------

      const result =
        await createStockTransfer({
          transferData,
          items,
          createdBy,
        });

      res.status(201).json({
        message:
          "Stock transfer created successfully",
        ...result,
      });
    } catch (error) {
      res.status(400).json({
        message:
          error.message,
      });
    }
  };

module.exports = {
  getStockTransfers,
  getStockTransferById,
  getStockTransfersByBranch,
  createStockTransferController,
};