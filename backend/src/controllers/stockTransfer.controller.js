const StockTransfer = require("../models/stockTransfer.model");

const {
  createStockTransfer,
} = require("../services/stockTransfer.service");

const getStockTransfers = async (req, res) => {
  try {
    const stockTransfers = await StockTransfer.find();

    res.status(200).json(stockTransfers);
  } catch (error) {
    res.status(500).json({
      message: "Failed to fetch stock transfers",
      error: error.message,
    });
  }
};

const getStockTransferById = async (req, res) => {
  try {
    const stockTransfer = await StockTransfer.findById(req.params.id);

    if (!stockTransfer) {
      return res.status(404).json({
        message: "Stock transfer not found",
      });
    }

    res.status(200).json(stockTransfer);
  } catch (error) {
    res.status(500).json({
      message: "Failed to fetch stock transfer",
      error: error.message,
    });
  }
};

const getStockTransfersByBranch = async (req, res) => {
  try {
    const stockTransfers = await StockTransfer.find({
      $or: [
        { fromBranchId: req.params.branchId },
        { toBranchId: req.params.branchId },
      ],
    });

    res.status(200).json(stockTransfers);
  } catch (error) {
    res.status(500).json({
      message: "Failed to fetch branch stock transfers",
      error: error.message,
    });
  }
};

const createStockTransferController = async (req, res) => {
  try {
    const { transferData, items } = req.body;

    const createdBy = req.body.createdBy;

    if (!transferData || !items || items.length === 0) {
      return res.status(400).json({
        message: "transferData and items are required",
      });
    }

    const result = await createStockTransfer({
      transferData,
      items,
      createdBy,
    });

    res.status(201).json({
      message: "Stock transfer created successfully",
      ...result,
    });
  } catch (error) {
    res.status(500).json({
      message: "Failed to create stock transfer",
      error: error.message,
    });
  }
};

module.exports = {
  getStockTransfers,
  getStockTransferById,
  getStockTransfersByBranch,
  createStockTransferController,
};