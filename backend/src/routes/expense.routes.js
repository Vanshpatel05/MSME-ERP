const express = require("express");

const {
  getExpenses,
  getExpenseById,
  getExpensesByBranch,
  createExpense,
  updateExpense,
  deleteExpense,
} = require("../controllers/expense.controller");

const router = express.Router();

router.get("/", getExpenses);
router.get("/branch/:branchId", getExpensesByBranch);
router.get("/:id", getExpenseById);
router.post("/", createExpense);
router.put("/:id", updateExpense);
router.delete("/:id", deleteExpense);

module.exports = router;