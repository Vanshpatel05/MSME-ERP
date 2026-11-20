const mongoose = require("mongoose");

const StockTransfer = require("../models/stockTransfer.model");

const {
  createStockTransfer,
  acceptStockTransfer,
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

const getStockTransfers = async (req, res, next) => {
  try {
    const stockTransfers =
      await StockTransfer.find().sort({
        transferDate: -1,
        createdAt: -1,
      });

    return res.status(200).json({
      success: true,
      data: stockTransfers,
    });
  } catch (error) {
    next(error);
  }
};

// --------------------------------------------------
// Get Stock Transfer By ID
// --------------------------------------------------

const getStockTransferById = async (
  req,
  res,
  next
) => {
  try {
    const transferId = req.params.id;

    if (!isValidObjectId(transferId)) {
      return res.status(400).json({
        success: false,
        message: "Invalid stock transfer ID",
      });
    }

    const stockTransfer =
      await StockTransfer.findById(transferId);

    if (!stockTransfer) {
      return res.status(404).json({
        success: false,
        message: "Stock transfer not found",
      });
    }

    return res.status(200).json({
      success: true,
      data: stockTransfer,
    });
  } catch (error) {
    next(error);
  }
};

// --------------------------------------------------
// Get Stock Transfers By Branch
// --------------------------------------------------
//
// Includes transfers where the branch is:
// - source branch
// - destination branch
// --------------------------------------------------

const getStockTransfersByBranch = async (
  req,
  res,
  next
) => {
  try {
    const branchId = req.params.branchId;

    if (!isValidObjectId(branchId)) {
      return res.status(400).json({
        success: false,
        message: "Invalid branch ID",
      });
    }

    const stockTransfers =
      await StockTransfer.find({
        $or: [
          {
            fromBranchId: branchId,
          },
          {
            toBranchId: branchId,
          },
        ],
      }).sort({
        transferDate: -1,
        createdAt: -1,
      });

    return res.status(200).json({
      success: true,
      data: stockTransfers,
    });
  } catch (error) {
    next(error);
  }
};

// --------------------------------------------------
// Create Stock Transfer
// --------------------------------------------------
//
// Business transaction handled by service:
// - source stock decreases
// - inventory transactions created
// - transfer record created with status: pending
// - destination stock increases ONLY on acceptance
// --------------------------------------------------

const createStockTransferController = async (
  req,
  res,
  next
) => {
  try {
    if (!req.user || !req.user.userId) {
      return res.status(401).json({
        success: false,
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
        success: false,
        message:
          "transferData and items are required",
      });
    }

    const createdBy = req.user.userId;

    const result = await createStockTransfer({
      transferData,
      items,
      createdBy,
    });

    return res.status(201).json({
      success: true,
      message:
        "Stock transfer created successfully (pending acceptance)",
      data: result,
    });
  } catch (error) {
    next(error);
  }
};

// --------------------------------------------------
// Accept Stock Transfer (Destination Branch)
// --------------------------------------------------
//
// - Only destination branch can accept
// - Increases destination stock
// - Sets status to completed
// --------------------------------------------------

const acceptStockTransferController = async (
  req,
  res,
  next
) => {
  try {
    if (!req.user || !req.user.userId) {
      return res.status(401).json({
        success: false,
        message:
          "Authenticated user information is missing",
      });
    }

    const transferId = req.params.id;

    if (!isValidObjectId(transferId)) {
      return res.status(400).json({
        success: false,
        message: "Invalid stock transfer ID",
      });
    }

    const acceptedBy = req.user.userId;

    const result = await acceptStockTransfer({
      transferId,
      acceptedBy,
    });

    return res.status(200).json({
      success: true,
      message: "Stock transfer accepted and stock updated",
      data: result,
    });
  } catch (error) {
    next(error);
  }
};

// --------------------------------------------------
// Exports
// --------------------------------------------------

module.exports = {
  getStockTransfers,
  getStockTransferById,
  getStockTransfersByBranch,
  createStockTransferController,
  acceptStockTransferController,
};