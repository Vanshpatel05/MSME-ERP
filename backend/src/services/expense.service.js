const mongoose = require("mongoose");

const Expense = require("../models/expense.model");
const Branch = require("../models/branch.model");
const User = require("../models/user.model");

const {
  incrementDailyBook,
} = require("./dailyBook.service");

const PAYMENT_MODES = [
  "cash",
  "upi",
  "bank",
  "other",
];

// --------------------------------------------------
// Helpers
// --------------------------------------------------

const isValidObjectId = (value) => {
  return mongoose.Types.ObjectId.isValid(value);
};

const toDecimal128 = (value) => {
  return mongoose.Types.Decimal128.fromString(
    String(value)
  );
};

const validateAmount = (amount) => {
  if (
    amount === undefined ||
    amount === null ||
    amount === ""
  ) {
    throw new Error(
      "Expense amount is required"
    );
  }

  const numericAmount = Number(amount);

  if (
    !Number.isFinite(numericAmount) ||
    numericAmount <= 0
  ) {
    throw new Error(
      "Expense amount must be greater than 0"
    );
  }

  return toDecimal128(numericAmount);
};

const validateDate = (date) => {
  if (!date) {
    throw new Error(
      "Expense date is required"
    );
  }

  const parsedDate = new Date(date);

  if (
    Number.isNaN(
      parsedDate.getTime()
    )
  ) {
    throw new Error(
      "Invalid expense date"
    );
  }

  return parsedDate;
};

const validatePaymentMode = (
  paymentMode
) => {
  if (!paymentMode) {
    throw new Error(
      "Payment mode is required"
    );
  }

  const normalizedMode =
    String(paymentMode)
      .trim()
      .toLowerCase();

  if (
    !PAYMENT_MODES.includes(
      normalizedMode
    )
  ) {
    throw new Error(
      `Invalid payment mode. Allowed values: ${PAYMENT_MODES.join(
        ", "
      )}`
    );
  }

  return normalizedMode;
};

const validateCategory = (
  expenseCategory
) => {
  if (
    !expenseCategory ||
    !String(expenseCategory).trim()
  ) {
    throw new Error(
      "Expense category is required"
    );
  }

  return String(
    expenseCategory
  ).trim();
};

const validateBranch = async (
  branchId,
  session
) => {
  if (
    !branchId ||
    !isValidObjectId(branchId)
  ) {
    throw new Error(
      "Valid branchId is required"
    );
  }

  const branch =
    await Branch.findById(
      branchId
    ).session(session);

  if (!branch) {
    throw new Error(
      "Branch not found"
    );
  }

  return branch;
};

const validateUser = async (
  userId,
  session
) => {
  if (
    !userId ||
    !isValidObjectId(userId)
  ) {
    throw new Error(
      "Valid createdBy is required"
    );
  }

  const user =
    await User.findById(
      userId
    ).session(session);

  if (!user) {
    throw new Error(
      "User not found"
    );
  }

  return user;
};

// --------------------------------------------------
// Daily Book Expense Helper
// --------------------------------------------------
//
// Expense is money leaving the branch.
//
// Therefore:
//
// totalExpenses += expense amount
//
// incrementDailyBook() also recalculates:
//
// closingBalance =
// openingBalance
// + totalCollections
// - totalRefunds
// - totalExpenses
// - labourWithdrawals
//
// --------------------------------------------------

const changeDailyBookExpense = async (
  branchId,
  expenseDate,
  difference,
  session
) => {
  const change =
    Number(difference);

  if (
    !Number.isFinite(change)
  ) {
    throw new Error(
      "Invalid Daily Book expense adjustment"
    );
  }

  return incrementDailyBook(
    branchId,
    expenseDate,
    {
      totalExpenses:
        change,
    },
    session
  );
};

// --------------------------------------------------
// Create Expense
// --------------------------------------------------

const createExpense = async (
  expenseData
) => {
  if (!expenseData) {
    throw new Error(
      "Expense data is required"
    );
  }

  const session =
    await mongoose.startSession();

  try {
    let createdExpense;

    await session.withTransaction(
      async () => {
        const {
          branchId,
          expenseDate,
          expenseCategory,
          amount,
          paymentMode,
          createdBy,
        } = expenseData;

        // ------------------------------------------
        // VALIDATE BRANCH AND USER
        // ------------------------------------------

        await validateBranch(
          branchId,
          session
        );

        await validateUser(
          createdBy,
          session
        );

        // ------------------------------------------
        // VALIDATE EXPENSE DATA
        // ------------------------------------------

        const validatedDate =
          validateDate(
            expenseDate
          );

        const validatedCategory =
          validateCategory(
            expenseCategory
          );

        const validatedAmount =
          validateAmount(amount);

        const validatedPaymentMode =
          validatePaymentMode(
            paymentMode
          );

        // ------------------------------------------
        // CREATE EXPENSE
        // ------------------------------------------

        const expense =
          new Expense({
            branchId,
            expenseDate:
              validatedDate,
            expenseCategory:
              validatedCategory,
            amount:
              validatedAmount,
            paymentMode:
              validatedPaymentMode,
            createdBy,
          });

        createdExpense =
          await expense.save({
            session,
          });

        // ------------------------------------------
        // UPDATE DAILY BOOK
        // ------------------------------------------

        await changeDailyBookExpense(
          branchId,
          validatedDate,
          Number(
            validatedAmount.toString()
          ),
          session
        );
      }
    );

    return createdExpense;
  } finally {
    await session.endSession();
  }
};

// --------------------------------------------------
// Get All Expenses
// --------------------------------------------------

const getExpenses =
  async () => {
    return Expense.find()
      .populate("branchId", "name code")
      .populate("createdBy", "name")
      .sort({
        expenseDate: -1,
        createdAt: -1,
      });
  };

// --------------------------------------------------
// Get Expense By ID
// --------------------------------------------------

const getExpenseById =
  async (
    expenseId
  ) => {
    if (
      !isValidObjectId(
        expenseId
      )
    ) {
      throw new Error(
        "Invalid expense ID"
      );
    }

    const expense =
      await Expense.findById(
        expenseId
      )
        .populate("branchId", "name code")
        .populate("createdBy", "name");

    if (!expense) {
      throw new Error(
        "Expense not found"
      );
    }

    return expense;
  };

// --------------------------------------------------
// Get Expenses By Branch
// --------------------------------------------------

const getExpensesByBranch =
  async (
    branchId
  ) => {
    if (
      !isValidObjectId(
        branchId
      )
    ) {
      throw new Error(
        "Invalid branch ID"
      );
    }

    return Expense.find({
      branchId,
    })
      .populate("branchId", "name code")
      .populate("createdBy", "name")
      .sort({
        expenseDate: -1,
        createdAt: -1,
      });
  };

// --------------------------------------------------
// Update Expense
// --------------------------------------------------

const updateExpense = async (
  expenseId,
  expenseData
) => {
  if (!expenseData) {
    throw new Error(
      "Expense data is required"
    );
  }

  const session =
    await mongoose.startSession();

  try {
    let updatedExpense;

    await session.withTransaction(
      async () => {
        // ------------------------------------------
        // VALIDATE EXPENSE ID
        // ------------------------------------------

        if (
          !isValidObjectId(
            expenseId
          )
        ) {
          throw new Error(
            "Invalid expense ID"
          );
        }

        // ------------------------------------------
        // FIND EXISTING EXPENSE
        // ------------------------------------------

        const existingExpense =
          await Expense.findById(
            expenseId
          ).session(session);

        if (!existingExpense) {
          throw new Error(
            "Expense not found"
          );
        }

        // ------------------------------------------
        // PREPARE NEW VALUES
        // ------------------------------------------

        const newBranchId =
          expenseData.branchId !==
          undefined
            ? expenseData.branchId
            : existingExpense.branchId;

        const newExpenseDate =
          expenseData.expenseDate !==
          undefined
            ? expenseData.expenseDate
            : existingExpense.expenseDate;

        const newCategory =
          expenseData.expenseCategory !==
          undefined
            ? expenseData.expenseCategory
            : existingExpense.expenseCategory;

        const newAmount =
          expenseData.amount !==
          undefined
            ? expenseData.amount
            : existingExpense.amount;

        const newPaymentMode =
          expenseData.paymentMode !==
          undefined
            ? expenseData.paymentMode
            : existingExpense.paymentMode;

        // ------------------------------------------
        // VALIDATE NEW VALUES
        // ------------------------------------------

        await validateBranch(
          newBranchId,
          session
        );

        const validatedDate =
          validateDate(
            newExpenseDate
          );

        const validatedCategory =
          validateCategory(
            newCategory
          );

        const validatedAmount =
          validateAmount(
            newAmount
          );

        const validatedPaymentMode =
          validatePaymentMode(
            newPaymentMode
          );

        // ------------------------------------------
        // OLD VALUES
        // ------------------------------------------

        const oldAmount =
          Number(
            existingExpense.amount.toString()
          );

        const newAmountNumber =
          Number(
            validatedAmount.toString()
          );

        const oldBranchId =
          existingExpense.branchId;

        const oldExpenseDate =
          existingExpense.expenseDate;

        // ------------------------------------------
        // CHECK DAILY BOOK CHANGE
        // ------------------------------------------

        const branchChanged =
          String(oldBranchId) !==
          String(newBranchId);

        const dateChanged =
          oldExpenseDate.getTime() !==
          validatedDate.getTime();

        // ------------------------------------------
        // MOVE BETWEEN DAILY BOOKS
        // ------------------------------------------

        if (
          branchChanged ||
          dateChanged
        ) {
          // Remove old expense
          await changeDailyBookExpense(
            oldBranchId,
            oldExpenseDate,
            -oldAmount,
            session
          );

          // Add new expense
          await changeDailyBookExpense(
            newBranchId,
            validatedDate,
            newAmountNumber,
            session
          );
        }

        // ------------------------------------------
        // SAME DAILY BOOK
        // ------------------------------------------
        //
        // Only adjust the difference.
        // ------------------------------------------

        else {
          const difference =
            newAmountNumber -
            oldAmount;

          if (
            difference !== 0
          ) {
            await changeDailyBookExpense(
              newBranchId,
              validatedDate,
              difference,
              session
            );
          }
        }

        // ------------------------------------------
        // UPDATE EXPENSE DOCUMENT
        // ------------------------------------------

        existingExpense.branchId =
          newBranchId;

        existingExpense.expenseDate =
          validatedDate;

        existingExpense.expenseCategory =
          validatedCategory;

        existingExpense.amount =
          validatedAmount;

        existingExpense.paymentMode =
          validatedPaymentMode;

        // createdBy intentionally remains
        // unchanged.

        updatedExpense =
          await existingExpense.save({
            session,
          });
      }
    );

    return updatedExpense;
  } finally {
    await session.endSession();
  }
};

// --------------------------------------------------
// Delete Expense
// --------------------------------------------------

const deleteExpense = async (
  expenseId
) => {
  const session =
    await mongoose.startSession();

  try {
    let deletedExpense;

    await session.withTransaction(
      async () => {
        // ------------------------------------------
        // VALIDATE EXPENSE ID
        // ------------------------------------------

        if (
          !isValidObjectId(
            expenseId
          )
        ) {
          throw new Error(
            "Invalid expense ID"
          );
        }

        // ------------------------------------------
        // FIND EXPENSE
        // ------------------------------------------

        const expense =
          await Expense.findById(
            expenseId
          ).session(session);

        if (!expense) {
          throw new Error(
            "Expense not found"
          );
        }

        // ------------------------------------------
        // REVERSE DAILY BOOK EXPENSE
        // ------------------------------------------

        const amount =
          Number(
            expense.amount.toString()
          );

        await changeDailyBookExpense(
          expense.branchId,
          expense.expenseDate,
          -amount,
          session
        );

        // ------------------------------------------
        // DELETE EXPENSE
        // ------------------------------------------

        deletedExpense =
          expense;

        await Expense.deleteOne(
          {
            _id: expenseId,
          },
          {
            session,
          }
        );
      }
    );

    return deletedExpense;
  } finally {
    await session.endSession();
  }
};

module.exports = {
  createExpense,
  getExpenses,
  getExpenseById,
  getExpensesByBranch,
  updateExpense,
  deleteExpense,
};