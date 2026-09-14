const mongoose = require("mongoose");

const DailyBook = require("../models/dailyBook.model");
const Branch = require("../models/branch.model");

const DAILY_BOOK_FIELDS = [
  "openingBalance",
  "cashSales",
  "creditSales",
  "cashReceived",
  "upiReceived",
  "bankReceived",
  "otherReceived",
  "cashRefunded",
  "upiRefunded",
  "bankRefunded",
  "otherRefunded",
  "labourWithdrawals",
  "totalSales",
  "totalCollections",
  "totalSalesReturns",
  "totalRefunds",
  "totalExpenses",
  "closingBalance",
];

const NUMERIC_FIELDS = [
  "openingBalance",
  "cashSales",
  "creditSales",
  "cashReceived",
  "upiReceived",
  "bankReceived",
  "otherReceived",
  "cashRefunded",
  "upiRefunded",
  "bankRefunded",
  "otherRefunded",
  "labourWithdrawals",
  "totalSales",
  "totalCollections",
  "totalSalesReturns",
  "totalRefunds",
  "totalExpenses",
  "closingBalance",
];

function toDecimal(value) {
  if (value === undefined || value === null || value === "") {
    return mongoose.Types.Decimal128.fromString("0");
  }

  return mongoose.Types.Decimal128.fromString(String(value));
}

function decimalToNumber(value) {
  if (value === undefined || value === null) {
    return 0;
  }

  return Number(value.toString());
}

function startOfDay(date) {
  const d = new Date(date);

  d.setHours(0, 0, 0, 0);

  return d;
}

function endOfDay(date) {
  const d = new Date(date);

  d.setHours(23, 59, 59, 999);

  return d;
}

function calculateClosingBalance(book) {
  const openingBalance = decimalToNumber(book.openingBalance);

  const totalCollections = decimalToNumber(book.totalCollections);

  const totalRefunds = decimalToNumber(book.totalRefunds);

  const totalExpenses = decimalToNumber(book.totalExpenses);

  const labourWithdrawals = decimalToNumber(book.labourWithdrawals);

  /*
   * IMPORTANT:
   *
   * cashSales are NOT added here.
   *
   * A cash sale can already create a payment/collection.
   * Adding both would double-count the same money.
   *
   * Therefore closing balance is based on:
   *
   * Opening Balance
   * + Actual Collections
   * - Actual Refunds
   * - Expenses
   * - Labour Withdrawals
   */

  const closing =
    openingBalance +
    totalCollections -
    totalRefunds -
    totalExpenses -
    labourWithdrawals;

  return mongoose.Types.Decimal128.fromString(closing.toFixed(2));
}

async function verifyBranch(branchId, session = null) {
  if (!mongoose.Types.ObjectId.isValid(branchId)) {
    throw new Error("Invalid branchId");
  }

  const query = Branch.findById(branchId);

  if (session) {
    query.session(session);
  }

  const branch = await query;

  if (!branch) {
    throw new Error("Branch not found");
  }

  return branch;
}

async function getPreviousDailyBook(branchId, bookDate, session = null) {
  const date = startOfDay(bookDate);

  const query = DailyBook.findOne({
    branchId,
    bookDate: {
      $lt: date,
    },
  }).sort({
    bookDate: -1,
  });

  if (session) {
    query.session(session);
  }

  return query;
}

async function getOrCreateDailyBook(
  branchId,
  bookDate,
  openingBalance = null,
  session = null
) {
  await verifyBranch(branchId, session);

  const date = startOfDay(bookDate);

  const existingQuery = DailyBook.findOne({
    branchId,
    bookDate: date,
  });

  if (session) {
    existingQuery.session(session);
  }

  const existingBook = await existingQuery;

  if (existingBook) {
    return existingBook;
  }

  /*
   * Find the most recent Daily Book for this branch.
   *
   * If one exists:
   *     openingBalance = previous closingBalance
   *
   * Otherwise:
   *     openingBalance = manually supplied value
   *
   * If no manual value is supplied for the first book,
   * default to zero.
   */

  const previousBook = await getPreviousDailyBook(
    branchId,
    date,
    session
  );

  let calculatedOpeningBalance;

  if (previousBook) {
    calculatedOpeningBalance = previousBook.closingBalance;
  } else {
    calculatedOpeningBalance = toDecimal(openingBalance);
  }

  const newBook = new DailyBook({
    branchId,
    bookDate: date,

    openingBalance: calculatedOpeningBalance,

    cashSales: toDecimal(0),
    creditSales: toDecimal(0),

    cashReceived: toDecimal(0),
    upiReceived: toDecimal(0),
    bankReceived: toDecimal(0),
    otherReceived: toDecimal(0),

    cashRefunded: toDecimal(0),
    upiRefunded: toDecimal(0),
    bankRefunded: toDecimal(0),
    otherRefunded: toDecimal(0),

    labourWithdrawals: toDecimal(0),

    totalSales: toDecimal(0),
    totalCollections: toDecimal(0),
    totalSalesReturns: toDecimal(0),
    totalRefunds: toDecimal(0),
    totalExpenses: toDecimal(0),

    closingBalance: calculatedOpeningBalance,

    status: "open",
  });

  await newBook.save({ session });

  return newBook;
}

async function updateDailyBook(
  branchId,
  bookDate,
  updates,
  session = null
) {
  const book = await getOrCreateDailyBook(
    branchId,
    bookDate,
    null,
    session
  );

  for (const field of DAILY_BOOK_FIELDS) {
    if (updates[field] === undefined) {
      continue;
    }

    if (NUMERIC_FIELDS.includes(field)) {
      book[field] = toDecimal(updates[field]);
    } else {
      book[field] = updates[field];
    }
  }

  book.closingBalance = calculateClosingBalance(book);

  await book.save({ session });

  return book;
}

async function incrementDailyBook(
  branchId,
  bookDate,
  increments,
  session = null
) {
  const book = await getOrCreateDailyBook(
    branchId,
    bookDate,
    null,
    session
  );

  for (const field of DAILY_BOOK_FIELDS) {
    if (increments[field] === undefined) {
      continue;
    }

    if (!NUMERIC_FIELDS.includes(field)) {
      continue;
    }

    const currentValue = decimalToNumber(book[field]);

    const incrementValue = decimalToNumber(
      toDecimal(increments[field])
    );

    book[field] = mongoose.Types.Decimal128.fromString(
      (currentValue + incrementValue).toFixed(2)
    );
  }

  book.closingBalance = calculateClosingBalance(book);

  await book.save({ session });

  return book;
}

async function getDailyBooks(filters = {}) {
  const query = {};

  if (filters.branchId) {
    query.branchId = filters.branchId;
  }

  if (filters.date) {
    query.bookDate = {
      $gte: startOfDay(filters.date),
      $lte: endOfDay(filters.date),
    };
  }

  return DailyBook.find(query).sort({
    bookDate: -1,
  });
}

async function getDailyBookById(id) {
  if (!mongoose.Types.ObjectId.isValid(id)) {
    throw new Error("Invalid daily book id");
  }

  const book = await DailyBook.findById(id);

  if (!book) {
    throw new Error("Daily Book not found");
  }

  return book;
}

async function getDailyBooksByBranch(branchId) {
  await verifyBranch(branchId);

  return DailyBook.find({
    branchId,
  }).sort({
    bookDate: -1,
  });
}

module.exports = {
  getOrCreateDailyBook,
  updateDailyBook,
  incrementDailyBook,
  getDailyBooks,
  getDailyBookById,
  getDailyBooksByBranch,
  calculateClosingBalance,
};