const mongoose = require("mongoose");

const LabourTransaction = require("../models/labourTransaction.model");
const {
  createLabourTransaction: createLabourTransactionService,
  deleteLabourTransaction: deleteLabourTransactionService,
} = require("../services/labourTransaction.service");

// --------------------------------------------------
// Create Labour Transaction
// --------------------------------------------------

const createLabourTransaction = async (req, res, next) => {
  try {
    if (!req.user || !req.user.userId) {
      return res.status(401).json({
        success: false,
        message: "Authenticated user information is missing",
      });
    }

    const result = await createLabourTransactionService({
      transactionData: req.body.transactionData || req.body,
      createdBy: req.user.userId,
    });

    return res.status(201).json({
      success: true,
      data: result,
    });
  } catch (error) {
    next(error);
  }
};

// --------------------------------------------------
// Helpers
// --------------------------------------------------

const isValidObjectId = (value) => {
  return mongoose.Types.ObjectId.isValid(value);
};

// --------------------------------------------------
// Get All Labour Transactions
// --------------------------------------------------

const getLabourTransactions = async (
  req,
  res,
  next
) => {
  try {
    const transactions =
      await LabourTransaction.find().sort({
        transactionDate: -1,
        createdAt: -1,
      });

    return res.status(200).json({
      success: true,
      data: transactions,
    });
  } catch (error) {
    next(error);
  }
};

// --------------------------------------------------
// Get Labour Transaction By ID
// --------------------------------------------------

const getLabourTransactionById = async (
  req,
  res,
  next
) => {
  try {
    const transactionId = req.params.id;

    if (!isValidObjectId(transactionId)) {
      return res.status(400).json({
        success: false,
        message: "Invalid labour transaction ID",
      });
    }

    const transaction =
      await LabourTransaction.findById(
        transactionId
      );

    if (!transaction) {
      return res.status(404).json({
        success: false,
        message: "Labour transaction not found",
      });
    }

    return res.status(200).json({
      success: true,
      data: transaction,
    });
  } catch (error) {
    next(error);
  }
};

// --------------------------------------------------
// Get Labour Transactions By Labour
// --------------------------------------------------

const getLabourTransactionsByLabour = async (
  req,
  res,
  next
) => {
  try {
    const labourId = req.params.labourId;

    if (!isValidObjectId(labourId)) {
      return res.status(400).json({
        success: false,
        message: "Invalid labour ID",
      });
    }

    const transactions =
      await LabourTransaction.find({
        labourId,
      }).sort({
        transactionDate: -1,
        createdAt: -1,
      });

    return res.status(200).json({
      success: true,
      data: transactions,
    });
  } catch (error) {
    next(error);
  }
};

const deleteLabourTransaction = async (req, res, next) => {
  try {
    const result = await deleteLabourTransactionService(req.params.id);
    return res.status(200).json({
      success: true,
      message: "Labour transaction deleted successfully",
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
  createLabourTransaction,
  getLabourTransactions,
  getLabourTransactionById,
  getLabourTransactionsByLabour,
  deleteLabourTransaction,
};