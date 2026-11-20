const mongoose = require("mongoose");

const LabourTransaction = require("../models/labourTransaction.model");
const Labour = require("../models/labour.model");
const Branch = require("../models/branch.model");
const User = require("../models/user.model");
const Expense = require("../models/expense.model");

const {
  incrementDailyBook,
} = require("./dailyBook.service");

const VALID_TRANSACTION_TYPES = [
  "earning",
  "withdrawal",
];

/*
 * --------------------------------------------------
 * CREATE LABOUR TRANSACTION
 * --------------------------------------------------
 *
 * EARNING:
 *   Stored as a labour transaction.
 *   Does NOT affect Daily Book.
 *
 * WITHDRAWAL:
 *   Stored as a labour transaction.
 *   Money leaves the labour's branch.
 *   Therefore Daily Book labourWithdrawals increases.
 *
 * The labour's registered branch is always used.
 */

const createLabourTransaction = async ({
  transactionData,
  createdBy,
}) => {
  // ------------------------------------------------
  // BASIC VALIDATION
  // ------------------------------------------------

  if (!transactionData) {
    throw new Error(
      "Transaction data is required"
    );
  }

  if (!createdBy) {
    throw new Error(
      "Created by user is required"
    );
  }

  if (
    !mongoose.isValidObjectId(
      createdBy
    )
  ) {
    throw new Error(
      "Invalid created by user ID"
    );
  }

  if (!transactionData.labourId) {
    throw new Error(
      "Labour is required"
    );
  }

  if (
    !mongoose.isValidObjectId(
      transactionData.labourId
    )
  ) {
    throw new Error(
      "Invalid labour ID"
    );
  }

  if (!transactionData.transactionDate) {
    throw new Error(
      "Transaction date is required"
    );
  }

  const transactionDate =
    new Date(
      transactionData.transactionDate
    );

  if (
    Number.isNaN(
      transactionDate.getTime()
    )
  ) {
    throw new Error(
      "Invalid transaction date"
    );
  }

  if (!transactionData.transactionType) {
    throw new Error(
      "Transaction type is required"
    );
  }

  if (
    !VALID_TRANSACTION_TYPES.includes(
      transactionData.transactionType
    )
  ) {
    throw new Error(
      "Invalid labour transaction type"
    );
  }

  if (
    transactionData.amount ===
      undefined ||
    transactionData.amount === null
  ) {
    throw new Error(
      "Transaction amount is required"
    );
  }

  const amount =
    Number(
      transactionData.amount
    );

  if (
    !Number.isFinite(amount) ||
    amount <= 0
  ) {
    throw new Error(
      "Transaction amount must be greater than zero"
    );
  }

  // ------------------------------------------------
  // START TRANSACTION
  // ------------------------------------------------

  const session =
    await mongoose.startSession();

  try {
    let transaction;

    await session.withTransaction(
      async () => {
        // ------------------------------------------
        // VERIFY CREATED-BY USER
        // ------------------------------------------

        const user =
          await User.findById(
            createdBy
          ).session(session);

        if (!user) {
          throw new Error(
            "Created by user not found"
          );
        }

        // ------------------------------------------
        // VERIFY LABOUR
        // ------------------------------------------

        const labour =
          await Labour.findById(
            transactionData.labourId
          ).session(session);

        if (!labour) {
          throw new Error(
            "Labour not found"
          );
        }

        // ------------------------------------------
        // VERIFY LABOUR BRANCH
        // ------------------------------------------

        if (!labour.branchId) {
          throw new Error(
            "Labour is not linked to a branch"
          );
        }

        const branch =
          await Branch.findById(
            labour.branchId
          ).session(session);

        if (!branch) {
          throw new Error(
            "Labour's branch not found"
          );
        }

        // ------------------------------------------
        // CREATE LABOUR TRANSACTION
        // ------------------------------------------

        const transactionDocuments =
          await LabourTransaction.create(
            [
              {
                labourId:
                  labour._id,

                transactionDate,

                transactionType:
                  transactionData.transactionType,

                amount,

                createdBy,

                branchId:
                  labour.branchId,

                description:
                  transactionData.description,
              },
            ],
            { session, ordered: true }
          );

        transaction =
          transactionDocuments[0];

        // ------------------------------------------
        // DAILY BOOK
        // ------------------------------------------
        //
        // EARNING:
        //   No Daily Book change.
        //
        // WITHDRAWAL:
        //   Money leaves the branch.
        //   Increase labourWithdrawals.
        //
        // incrementDailyBook() also recalculates
        // closingBalance centrally.
        // ------------------------------------------

        if (
          transactionData.transactionType ===
          "withdrawal"
        ) {
          await incrementDailyBook(
            labour.branchId,
            transactionDate,
            {
              labourWithdrawals:
                amount,
            },
            session
          );

          await Expense.create(
            [
              {
                branchId: new mongoose.Types.ObjectId(
                  String(labour.branchId)
                ),
                expenseDate: transactionDate,
                expenseCategory: "Labour Wages Payout",
                amount: mongoose.Types.Decimal128.fromString(
                  amount.toString()
                ),
                paymentMode: "cash",
                description: `Labour wage payout for ${labour.name}${
                  transactionData.description
                    ? ": " + transactionData.description.trim()
                    : ""
                }`,
                createdBy: new mongoose.Types.ObjectId(
                  String(createdBy)
                ),
              },
            ],
            { session, ordered: true }
          );
        }
      }
    );

    return transaction;
  } finally {
    await session.endSession();
  }
};

/*
 * --------------------------------------------------
 * GET ALL LABOUR TRANSACTIONS
 * --------------------------------------------------
 */

const getLabourTransactions =
  async () => {
    return LabourTransaction.find()
      .sort({
        transactionDate: -1,
        createdAt: -1,
      });
  };

/*
 * --------------------------------------------------
 * GET LABOUR TRANSACTION BY ID
 * --------------------------------------------------
 */

const getLabourTransactionById =
  async (
    transactionId
  ) => {
    if (!transactionId) {
      throw new Error(
        "Labour transaction ID is required"
      );
    }

    if (
      !mongoose.isValidObjectId(
        transactionId
      )
    ) {
      throw new Error(
        "Invalid labour transaction ID"
      );
    }

    const transaction =
      await LabourTransaction.findById(
        transactionId
      );

    if (!transaction) {
      throw new Error(
        "Labour transaction not found"
      );
    }

    return transaction;
  };

/*
 * --------------------------------------------------
 * GET TRANSACTIONS BY LABOUR
 * --------------------------------------------------
 */

const getLabourTransactionsByLabour =
  async (
    labourId
  ) => {
    if (!labourId) {
      throw new Error(
        "Labour ID is required"
      );
    }

    if (
      !mongoose.isValidObjectId(
        labourId
      )
    ) {
      throw new Error(
        "Invalid labour ID"
      );
    }

    const labour =
      await Labour.findById(
        labourId
      );

    if (!labour) {
      throw new Error(
        "Labour not found"
      );
    }

    return LabourTransaction.find({
      labourId,
    }).sort({
      transactionDate: -1,
      createdAt: -1,
    });
  };

const deleteLabourTransaction = async (transactionId) => {
  if (!mongoose.Types.ObjectId.isValid(transactionId)) {
    throw new Error("Invalid transaction ID");
  }

  const session = await mongoose.startSession();
  session.startTransaction();

  try {
    const tx = await LabourTransaction.findById(transactionId).session(session);
    if (!tx) {
      throw new Error("Labour transaction not found");
    }

    if (tx.transactionType === "withdrawal") {
      await Expense.deleteOne({
        expenseCategory: "Labour Wages Payout",
        branchId: tx.branchId,
        amount: tx.amount,
      }).session(session);
    }

    await LabourTransaction.deleteOne({ _id: transactionId }).session(session);

    await session.commitTransaction();
    return { success: true, deletedId: transactionId };
  } catch (error) {
    await session.abortTransaction();
    throw error;
  } finally {
    await session.endSession();
  }
};

module.exports = {
  createLabourTransaction,
  getLabourTransactions,
  getLabourTransactionById,
  getLabourTransactionsByLabour,
  deleteLabourTransaction,
};