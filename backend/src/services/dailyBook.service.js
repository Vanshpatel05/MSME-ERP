const mongoose = require("mongoose");

const DailyBook = require("../models/dailyBook.model");
const Branch = require("../models/branch.model");
const Sale = require("../models/sale.model");
const Payment = require("../models/payment.model");
const Expense = require("../models/expense.model");
const SalesReturn = require("../models/salesReturn.model");
const LabourTransaction = require("../models/labourTransaction.model");

const DAILY_BOOK_FIELDS = [
  "openingBalance",
  "cashSales",
  "upiSales",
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
  "upiSales",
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

  /*
   * IMPORTANT:
   *
   * Labour withdrawals automatically create an Expense record
   * ("Labour Wages Payout"), so they are already accounted for in totalExpenses.
   * Subtracting labourWithdrawals separately would double-count labour payouts.
   */

  const closing =
    openingBalance +
    totalCollections -
    totalRefunds -
    totalExpenses;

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
    upiSales: toDecimal(0),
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

async function syncDailyBookForDate(branchId, bookDate, session = null) {
  await verifyBranch(branchId, session);

  const start = startOfDay(bookDate);
  const end = endOfDay(bookDate);

  const book = await getOrCreateDailyBook(branchId, bookDate, null, session);

  // 1. Authoritative Sales breakdown
  let salesQuery = Sale.find({
    sellingBranchId: branchId,
    saleDate: { $gte: start, $lte: end },
  });
  if (session) salesQuery = salesQuery.session(session);
  const sales = await salesQuery;

  let totalSales = 0;
  let cashSales = 0;
  let upiSales = 0;
  let creditSales = 0;

  for (const s of sales) {
    const amt = decimalToNumber(s.totalAmount);
    totalSales += amt;
    const pType = (s.paymentType || "").toLowerCase();
    if (pType === "cash") {
      cashSales += amt;
    } else if (pType === "upi") {
      upiSales += amt;
    } else if (pType === "credit" || pType === "cod") {
      creditSales += amt;
    } else {
      cashSales += amt;
    }
  }

  // 2. Authoritative Payments breakdown
  let paymentsQuery = Payment.find({
    branchId: branchId,
    paymentDate: { $gte: start, $lte: end },
  });
  if (session) paymentsQuery = paymentsQuery.session(session);
  const payments = await paymentsQuery;

  let totalCollections = 0;
  let cashReceived = 0;
  let upiReceived = 0;
  let bankReceived = 0;
  let otherReceived = 0;

  for (const p of payments) {
    const amt = decimalToNumber(p.amount);
    totalCollections += amt;
    const pMode = (p.paymentMode || "").toLowerCase();
    if (pMode === "cash") cashReceived += amt;
    else if (pMode === "upi") upiReceived += amt;
    else if (pMode === "bank") bankReceived += amt;
    else otherReceived += amt;
  }

  // 3. Authoritative Expenses
  let expensesQuery = Expense.find({
    branchId: branchId,
    expenseDate: { $gte: start, $lte: end },
  });
  if (session) expensesQuery = expensesQuery.session(session);
  const expenses = await expensesQuery;

  let totalExpenses = 0;
  for (const e of expenses) {
    totalExpenses += decimalToNumber(e.amount);
  }

  // 4. Authoritative Sales Returns & Refunds
  let returnsQuery = SalesReturn.find({
    branchId: branchId,
    returnDate: { $gte: start, $lte: end },
  });
  if (session) returnsQuery = returnsQuery.session(session);
  const returns = await returnsQuery;

  let totalSalesReturns = 0;
  let totalRefunds = 0;
  let cashRefunded = 0;
  let upiRefunded = 0;
  let bankRefunded = 0;
  let otherRefunded = 0;

  for (const r of returns) {
    totalSalesReturns += decimalToNumber(r.totalReturnAmount);
    const refAmt = decimalToNumber(r.refundAmount);
    if (refAmt > 0 && r.refundType === "actual_refund") {
      totalRefunds += refAmt;
      const refMode = (r.refundMode || "").toLowerCase();
      if (refMode === "cash") cashRefunded += refAmt;
      else if (refMode === "upi") upiRefunded += refAmt;
      else if (refMode === "bank") bankRefunded += refAmt;
      else otherRefunded += refAmt;
    }
  }

  // 5. Authoritative Labour Withdrawals
  let labourQuery = LabourTransaction.find({
    branchId: branchId,
    transactionDate: { $gte: start, $lte: end },
    transactionType: "withdrawal",
  });
  if (session) labourQuery = labourQuery.session(session);
  const labourTxns = await labourQuery;

  let labourWithdrawals = 0;
  for (const l of labourTxns) {
    labourWithdrawals += decimalToNumber(l.amount);
  }

  // Apply to book
  book.totalSales = toDecimal(totalSales.toFixed(2));
  book.cashSales = toDecimal(cashSales.toFixed(2));
  book.upiSales = toDecimal(upiSales.toFixed(2));
  book.creditSales = toDecimal(creditSales.toFixed(2));

  book.totalCollections = toDecimal(totalCollections.toFixed(2));
  book.cashReceived = toDecimal(cashReceived.toFixed(2));
  book.upiReceived = toDecimal(upiReceived.toFixed(2));
  book.bankReceived = toDecimal(bankReceived.toFixed(2));
  book.otherReceived = toDecimal(otherReceived.toFixed(2));

  book.totalExpenses = toDecimal(totalExpenses.toFixed(2));
  book.totalSalesReturns = toDecimal(totalSalesReturns.toFixed(2));
  book.totalRefunds = toDecimal(totalRefunds.toFixed(2));
  book.cashRefunded = toDecimal(cashRefunded.toFixed(2));
  book.upiRefunded = toDecimal(upiRefunded.toFixed(2));
  book.bankRefunded = toDecimal(bankRefunded.toFixed(2));
  book.otherRefunded = toDecimal(otherRefunded.toFixed(2));
  book.labourWithdrawals = toDecimal(labourWithdrawals.toFixed(2));

  book.closingBalance = calculateClosingBalance(book);

  await book.save({ session });
  return book;
}

async function getDailyBooks(filters = {}) {
  const query = {};

  if (filters.branchId && filters.branchId !== "all") {
    query.branchId = filters.branchId;
  }

  if (filters.date) {
    query.bookDate = {
      $gte: startOfDay(filters.date),
      $lte: endOfDay(filters.date),
    };
  }

  const books = await DailyBook.find(query).sort({
    bookDate: -1,
  });

  for (const book of books) {
    try {
      await syncDailyBookForDate(book.branchId, book.bookDate);
    } catch (_) {}
  }

  return DailyBook.find(query)
    .populate("branchId", "name code")
    .sort({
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

  try {
    await syncDailyBookForDate(book.branchId, book.bookDate);
  } catch (_) {}

  return DailyBook.findById(id).populate("branchId", "name code");
}

async function getDailyBooksByBranch(branchId) {
  await verifyBranch(branchId);
  return getDailyBooks({ branchId });
}

module.exports = {
  getOrCreateDailyBook,
  updateDailyBook,
  incrementDailyBook,
  syncDailyBookForDate,
  getDailyBooks,
  getDailyBookById,
  getDailyBooksByBranch,
  calculateClosingBalance,
};