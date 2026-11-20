const mongoose = require("mongoose");

const expenseService = require("../services/expense.service");

// --------------------------------------------------
// Helpers
// --------------------------------------------------

const isValidObjectId = (value) => {
  return mongoose.Types.ObjectId.isValid(value);
};

// --------------------------------------------------
// Get All Expenses
// --------------------------------------------------

const getExpenses = async (req, res, next) => {
  try {
    const { branchId, date, startDate, endDate, category } = req.query;
    const filter = {};

    if (branchId && isValidObjectId(branchId)) {
      filter.branchId = branchId;
    }

    if (category && String(category).trim()) {
      filter.expenseCategory = new RegExp(String(category).trim(), "i");
    }

    if (date) {
      const d = new Date(date);
      if (!isNaN(d.getTime())) {
        const start = new Date(d);
        start.setHours(0, 0, 0, 0);
        const end = new Date(d);
        end.setHours(23, 59, 59, 999);
        filter.expenseDate = { $gte: start, $lte: end };
      }
    } else if (startDate || endDate) {
      filter.expenseDate = {};
      if (startDate) {
        const s = new Date(startDate);
        if (!isNaN(s.getTime())) {
          s.setHours(0, 0, 0, 0);
          filter.expenseDate.$gte = s;
        }
      }
      if (endDate) {
        const e = new Date(endDate);
        if (!isNaN(e.getTime())) {
          e.setHours(23, 59, 59, 999);
          filter.expenseDate.$lte = e;
        }
      }
    }

    const Expense = require("../models/expense.model");
    const expenses = await Expense.find(filter)
      .populate("branchId", "name code")
      .populate("createdBy", "name")
      .sort({
        expenseDate: -1,
        createdAt: -1,
      });

    return res.status(200).json({
      success: true,
      data: expenses,
    });
  } catch (error) {
    next(error);
  }
};

// --------------------------------------------------
// Get Expense By ID
// --------------------------------------------------

const getExpenseById = async (
  req,
  res,
  next
) => {
  try {
    const expenseId = req.params.id;

    if (!isValidObjectId(expenseId)) {
      return res.status(400).json({
        success: false,
        message: "Invalid expense ID",
      });
    }

    const expense =
      await expenseService.getExpenseById(
        expenseId
      );

    return res.status(200).json({
      success: true,
      data: expense,
    });
  } catch (error) {
    next(error);
  }
};

// --------------------------------------------------
// Get Expenses By Branch
// --------------------------------------------------

const getExpensesByBranch = async (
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

    const expenses =
      await expenseService.getExpensesByBranch(
        branchId
      );

    return res.status(200).json({
      success: true,
      data: expenses,
    });
  } catch (error) {
    next(error);
  }
};

// --------------------------------------------------
// Create Expense
// --------------------------------------------------

const createExpense = async (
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

    // Never trust createdBy from request body.
    const expenseData = {
      ...req.body,
      createdBy: req.user.userId,
    };

    const expense =
      await expenseService.createExpense(
        expenseData
      );

    return res.status(201).json({
      success: true,
      message: "Expense created successfully",
      data: expense,
    });
  } catch (error) {
    next(error);
  }
};

// --------------------------------------------------
// Update Expense
// --------------------------------------------------

const updateExpense = async (
  req,
  res,
  next
) => {
  try {
    const expenseId = req.params.id;

    if (!isValidObjectId(expenseId)) {
      return res.status(400).json({
        success: false,
        message: "Invalid expense ID",
      });
    }

    const expense =
      await expenseService.updateExpense(
        expenseId,
        req.body
      );

    return res.status(200).json({
      success: true,
      message: "Expense updated successfully",
      data: expense,
    });
  } catch (error) {
    next(error);
  }
};

// --------------------------------------------------
// Delete Expense
// --------------------------------------------------

const deleteExpense = async (
  req,
  res,
  next
) => {
  try {
    const expenseId = req.params.id;

    if (!isValidObjectId(expenseId)) {
      return res.status(400).json({
        success: false,
        message: "Invalid expense ID",
      });
    }

    const expense =
      await expenseService.deleteExpense(
        expenseId
      );

    return res.status(200).json({
      success: true,
      message: "Expense deleted successfully",
      data: expense,
    });
  } catch (error) {
    next(error);
  }
};

// --------------------------------------------------
// Exports
// --------------------------------------------------

module.exports = {
  getExpenses,
  getExpenseById,
  getExpensesByBranch,
  createExpense,
  updateExpense,
  deleteExpense,
};