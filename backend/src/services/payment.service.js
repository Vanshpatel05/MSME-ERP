const mongoose = require("mongoose");

const Payment = require("../models/payment.model");
const Sale = require("../models/sale.model");
const Branch = require("../models/branch.model");

const {
  createLedgerEntry,
} = require("./customerLedger.service");

const {
  incrementDailyBook,
} = require("./dailyBook.service");

const VALID_PAYMENT_MODES = [
  "cash",
  "upi",
  "bank",
  "other",
];

// --------------------------------------------------
// Create Payment
// --------------------------------------------------

const createPayment = async ({
  paymentData,
  session,
}) => {
  if (!paymentData) {
    throw new Error("Payment data is required");
  }

  if (
    !paymentData.amount ||
    Number(paymentData.amount) <= 0
  ) {
    throw new Error(
      "Payment amount must be greater than zero"
    );
  }

  if (
    !VALID_PAYMENT_MODES.includes(
      paymentData.paymentMode
    )
  ) {
    throw new Error("Invalid payment mode");
  }

  if (!paymentData.paymentDate) {
    throw new Error("Payment date is required");
  }

  if (!paymentData.branchId) {
    throw new Error(
      "Payment receiving branch is required"
    );
  }

  if (!paymentData.receivedBy) {
    throw new Error("Received by user is required");
  }

  const branch = await Branch.findById(
    paymentData.branchId
  ).session(session);

  if (!branch) {
    throw new Error(
      "Payment receiving branch not found"
    );
  }

  const payment = await Payment.create(
    [paymentData],
    { session }
  );

  return payment[0];
};

// --------------------------------------------------
// Receive Payment Against Existing Sale
// --------------------------------------------------

const receivePayment = async ({
  saleId,
  amount,
  paymentMode,
  paymentDate,
  branchId,
  receivedBy,
}) => {
  if (!saleId) {
    throw new Error("Sale is required");
  }

  if (!amount || Number(amount) <= 0) {
    throw new Error(
      "Payment amount must be greater than zero"
    );
  }

  if (!paymentMode) {
    throw new Error("Payment mode is required");
  }

  if (!VALID_PAYMENT_MODES.includes(paymentMode)) {
    throw new Error("Invalid payment mode");
  }

  if (!paymentDate) {
    throw new Error("Payment date is required");
  }

  if (!branchId) {
    throw new Error(
      "Payment receiving branch is required"
    );
  }

  if (!receivedBy) {
    throw new Error("Received by user is required");
  }

  const session = await mongoose.startSession();

  try {
    session.startTransaction();

    // --------------------------------------------------
    // Find sale
    // --------------------------------------------------

    const sale = await Sale.findById(
      saleId
    ).session(session);

    if (!sale) {
      throw new Error("Sale not found");
    }

    // Cash sales are already fully settled.
    if (sale.paymentType === "cash") {
      throw new Error(
        "Additional payment cannot be received for a cash sale"
      );
    }

    // --------------------------------------------------
    // Validate receiving branch
    // --------------------------------------------------

    const receivingBranch = await Branch.findById(
      branchId
    ).session(session);

    if (!receivingBranch) {
      throw new Error(
        "Payment receiving branch not found"
      );
    }

    // --------------------------------------------------
    // Calculate existing payments
    // --------------------------------------------------

    const previousPayments = await Payment.find({
      saleId: sale._id,
    }).session(session);

    let totalPaid = 0;

    for (const previousPayment of previousPayments) {
      totalPaid += Number(
        previousPayment.amount.toString()
      );
    }

    const saleTotal = Number(
      sale.totalAmount.toString()
    );

    const outstandingAmount =
      saleTotal - totalPaid;

    if (outstandingAmount <= 0) {
      throw new Error(
        "Sale is already fully paid"
      );
    }

    const paymentAmount = Number(amount);

    if (paymentAmount > outstandingAmount) {
      throw new Error(
        `Payment exceeds outstanding amount of ${outstandingAmount}`
      );
    }

    // --------------------------------------------------
    // Create payment
    // --------------------------------------------------

    const payment = await createPayment({
      paymentData: {
        saleId: sale._id,
        customerId: sale.customerId,
        paymentDate,
        amount,
        paymentMode,
        branchId,
        receivedBy,
      },
      session,
    });

    // --------------------------------------------------
    // Customer ledger
    // --------------------------------------------------

    if (sale.customerId) {
      await createLedgerEntry({
        customerId: sale.customerId,
        transactionDate: paymentDate,
        transactionType: "payment",
        referenceId: payment._id,
        debit: 0,
        credit: amount,
        createdBy: receivedBy,
        session,
      });
    }

    // --------------------------------------------------
    // Update payment status
    // --------------------------------------------------

    const newTotalPaid =
      totalPaid + paymentAmount;

    const newOutstanding =
      saleTotal - newTotalPaid;

    if (newOutstanding === 0) {
      sale.paymentStatus = "paid";
    } else {
      sale.paymentStatus = "partial";
    }

    sale.updatedAt = new Date();

    await sale.save({ session });

    // --------------------------------------------------
    // Daily Book
    // --------------------------------------------------

    const paymentIncrements = {
      totalCollections: paymentAmount,
    };

    if (paymentMode === "cash") {
      paymentIncrements.cashReceived =
        paymentAmount;
    }

    if (paymentMode === "upi") {
      paymentIncrements.upiReceived =
        paymentAmount;
    }

    if (paymentMode === "bank") {
      paymentIncrements.bankReceived =
        paymentAmount;
    }

    if (paymentMode === "other") {
      paymentIncrements.otherReceived =
        paymentAmount;
    }

    const dailyBook = await incrementDailyBook(
      branchId,
      paymentDate,
      paymentIncrements,
      session
    );

    await session.commitTransaction();

    return {
      sale,
      payment,
      receivingBranch,
      totalPaid: newTotalPaid,
      outstandingAmount: newOutstanding,
      dailyBook,
    };
  } catch (error) {
    await session.abortTransaction();
    throw error;
  } finally {
    await session.endSession();
  }
};

// --------------------------------------------------
// Get Payments By Customer
// --------------------------------------------------

const getPaymentsByCustomer = async (
  customerId
) => {
  if (!customerId) {
    throw new Error("Customer is required");
  }

  return Payment.find({
    customerId,
  }).sort({
    paymentDate: -1,
    createdAt: -1,
  });
};

// --------------------------------------------------
// Get Payments By Sale
// --------------------------------------------------

const getPaymentsBySale = async (saleId) => {
  if (!saleId) {
    throw new Error("Sale is required");
  }

  return Payment.find({
    saleId,
  }).sort({
    paymentDate: -1,
    createdAt: -1,
  });
};

module.exports = {
  createPayment,
  receivePayment,
  getPaymentsByCustomer,
  getPaymentsBySale,
};

