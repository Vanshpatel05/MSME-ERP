const expenseService = require("../services/expense.service");

// Get all expenses
const getExpenses = async (req, res) => {
  try {
    const expenses = await expenseService.getExpenses();

    res.status(200).json(expenses);
  } catch (error) {
    res.status(500).json({
      message: "Failed to fetch expenses",
      error: error.message,
    });
  }
};

// Get one expense
const getExpenseById = async (req, res) => {
  try {
    const expense = await expenseService.getExpenseById(req.params.id);

    res.status(200).json(expense);
  } catch (error) {
    if (error.message === "Expense not found") {
      return res.status(404).json({
        message: error.message,
      });
    }

    if (error.message === "Invalid expense ID") {
      return res.status(400).json({
        message: error.message,
      });
    }

    res.status(500).json({
      message: "Failed to fetch expense",
      error: error.message,
    });
  }
};

// Get expenses for a branch
const getExpensesByBranch = async (req, res) => {
  try {
    const expenses = await expenseService.getExpensesByBranch(
      req.params.branchId
    );

    res.status(200).json(expenses);
  } catch (error) {
    if (error.message === "Invalid branch ID") {
      return res.status(400).json({
        message: error.message,
      });
    }

    res.status(500).json({
      message: "Failed to fetch branch expenses",
      error: error.message,
    });
  }
};

// Create expense
const createExpense = async (req, res) => {
  try {
    const expense = await expenseService.createExpense(req.body);

    res.status(201).json(expense);
  } catch (error) {
    const validationErrors = [
      "Expense amount is required",
      "Expense amount must be greater than 0",
      "Expense date is required",
      "Invalid expense date",
      "Expense category is required",
      "Payment mode is required",
      "Invalid payment mode. Allowed values: cash, upi, bank, other",
      "Valid branchId is required",
      "Branch not found",
      "Valid createdBy is required",
      "User not found",
    ];

    if (validationErrors.includes(error.message)) {
      return res.status(400).json({
        message: error.message,
      });
    }

    res.status(500).json({
      message: "Failed to create expense",
      error: error.message,
    });
  }
};

// Update expense
const updateExpense = async (req, res) => {
  try {
    const expense = await expenseService.updateExpense(
      req.params.id,
      req.body
    );

    res.status(200).json(expense);
  } catch (error) {
    const badRequestErrors = [
      "Invalid expense ID",
      "Expense not found",
      "Expense amount is required",
      "Expense amount must be greater than 0",
      "Expense date is required",
      "Invalid expense date",
      "Expense category is required",
      "Payment mode is required",
      "Invalid payment mode. Allowed values: cash, upi, bank, other",
      "Valid branchId is required",
      "Branch not found",
      "Daily Book total expenses cannot become negative",
    ];

    if (badRequestErrors.includes(error.message)) {
      return res.status(
        error.message === "Expense not found" ? 404 : 400
      ).json({
        message: error.message,
      });
    }

    res.status(500).json({
      message: "Failed to update expense",
      error: error.message,
    });
  }
};

// Delete expense
const deleteExpense = async (req, res) => {
  try {
    const expense = await expenseService.deleteExpense(req.params.id);

    res.status(200).json({
      message: "Expense deleted successfully",
      expense,
    });
  } catch (error) {
    if (error.message === "Expense not found") {
      return res.status(404).json({
        message: error.message,
      });
    }

    if (
      error.message === "Invalid expense ID" ||
      error.message === "Daily Book total expenses cannot become negative"
    ) {
      return res.status(400).json({
        message: error.message,
      });
    }

    res.status(500).json({
      message: "Failed to delete expense",
      error: error.message,
    });
  }
};

module.exports = {
  getExpenses,
  getExpenseById,
  getExpensesByBranch,
  createExpense,
  updateExpense,
  deleteExpense,
};