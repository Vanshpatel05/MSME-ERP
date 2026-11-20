const mongoose = require("mongoose");

const CustomerLedger = require("../models/customerLedger.model");
const Customer = require("../models/customer.model");
const User = require("../models/user.model");

const VALID_TRANSACTION_TYPES = [
  "sale",
  "payment",
  "opening_balance",
  "adjustment",
];

// --------------------------------------------------
// Helpers
// --------------------------------------------------

const isValidObjectId = (value) => {
  return mongoose.Types.ObjectId.isValid(value);
};

const toAmount = (value) => {
  if (
    value === undefined ||
    value === null ||
    value === ""
  ) {
    return 0;
  }

  const amount = Number(value);

  if (!Number.isFinite(amount)) {
    throw new Error(
      "Ledger amount must be a valid finite number"
    );
  }

  return amount;
};

// --------------------------------------------------
// CREATE LEDGER ENTRY
// --------------------------------------------------

const createLedgerEntry = async ({
  customerId,
  transactionDate,
  transactionType,
  referenceId,
  debit,
  credit,
  createdBy,
  session = null,
}) => {
  // ------------------------------------------------
  // BASIC VALIDATION
  // ------------------------------------------------

  if (!customerId) {
    throw new Error("Customer is required");
  }

  if (!isValidObjectId(customerId)) {
    throw new Error("Invalid customer ID");
  }

  if (!transactionDate) {
    throw new Error(
      "Transaction date is required"
    );
  }

  const parsedDate =
    new Date(transactionDate);

  if (Number.isNaN(parsedDate.getTime())) {
    throw new Error(
      "Invalid transaction date"
    );
  }

  if (!transactionType) {
    throw new Error(
      "Transaction type is required"
    );
  }

  if (
    !VALID_TRANSACTION_TYPES.includes(
      transactionType
    )
  ) {
    throw new Error(
      "Invalid customer ledger transaction type"
    );
  }

  if (!createdBy) {
    throw new Error(
      "Created by user is required"
    );
  }

  if (!isValidObjectId(createdBy)) {
    throw new Error(
      "Invalid created by user ID"
    );
  }

  if (!referenceId) {
    throw new Error(
      "Ledger reference ID is required"
    );
  }

  if (!isValidObjectId(referenceId)) {
    throw new Error(
      "Invalid ledger reference ID"
    );
  }

  // ------------------------------------------------
  // DEBIT / CREDIT VALIDATION
  // ------------------------------------------------

  const debitAmount = toAmount(debit);
  const creditAmount = toAmount(credit);

  if (debitAmount < 0) {
    throw new Error(
      "Ledger debit cannot be negative"
    );
  }

  if (creditAmount < 0) {
    throw new Error(
      "Ledger credit cannot be negative"
    );
  }

  if (
    debitAmount > 0 &&
    creditAmount > 0
  ) {
    throw new Error(
      "Ledger entry cannot contain both debit and credit"
    );
  }

  if (
    debitAmount === 0 &&
    creditAmount === 0
  ) {
    throw new Error(
      "Ledger entry must contain either debit or credit"
    );
  }

  // ------------------------------------------------
  // VERIFY CUSTOMER
  // ------------------------------------------------

  let customerQuery =
    Customer.findById(customerId);

  if (session) {
    customerQuery =
      customerQuery.session(session);
  }

  const customer =
    await customerQuery;

  if (!customer) {
    throw new Error(
      "Customer not found"
    );
  }

  // ------------------------------------------------
  // VERIFY USER
  // ------------------------------------------------

  let userQuery =
    User.findById(createdBy);

  if (session) {
    userQuery =
      userQuery.session(session);
  }

  const user = await userQuery;

  if (!user) {
    throw new Error(
      "Creating user not found"
    );
  }

  if (user.status !== "active") {
    throw new Error(
      "Creating user is not active"
    );
  }

  // ------------------------------------------------
  // CREATE LEDGER ENTRY
  // ------------------------------------------------

  const ledgerDocument = {
    customerId,
    transactionDate: parsedDate,
    transactionType,
    referenceId,
    debit: mongoose.Types.Decimal128.fromString(debitAmount.toString()),
    credit: mongoose.Types.Decimal128.fromString(creditAmount.toString()),
    createdBy,
  };

  let ledgerEntry;

  if (session) {
    const created =
      await CustomerLedger.create(
        [ledgerDocument],
        { session, ordered: true }
      );

    ledgerEntry = created[0];
  } else {
    ledgerEntry =
      await CustomerLedger.create(
        ledgerDocument
      );
  }

  return ledgerEntry;
};

// --------------------------------------------------
// GET CUSTOMER LEDGER
// --------------------------------------------------

const getCustomerLedger = async (
  customerId
) => {
  if (!customerId) {
    throw new Error(
      "Customer is required"
    );
  }

  if (!isValidObjectId(customerId)) {
    throw new Error(
      "Invalid customer ID"
    );
  }

  const customer =
    await Customer.findById(
      customerId
    );

  if (!customer) {
    throw new Error(
      "Customer not found"
    );
  }

  return CustomerLedger.find({
    customerId,
  }).sort({
    transactionDate: 1,
    createdAt: 1,
  });
};

module.exports = {
  createLedgerEntry,
  getCustomerLedger,
};