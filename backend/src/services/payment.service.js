const mongoose = require("mongoose");

const Payment = require("../models/payment.model");
const Sale = require("../models/sale.model");
const Branch = require("../models/branch.model");
const Customer = require("../models/customer.model");

const {
  createLedgerEntry,
} = require("./customerLedger.service");

const {
  incrementDailyBook,
  syncDailyBookForDate,
} = require("./dailyBook.service");

const VALID_PAYMENT_MODES = [
  "cash",
  "upi",
  "bank",
  "other",
];

const normalizePaymentMode = (mode) => {
  if (!mode) return "cash";
  const m = String(mode).toLowerCase().trim();
  if (m === "cash") return "cash";
  if (
    m === "upi" ||
    m.includes("qr") ||
    m.includes("gpay") ||
    m.includes("phonepe") ||
    m.includes("paytm")
  ) {
    return "upi";
  }
  if (
    m === "bank" ||
    m.includes("transfer") ||
    m.includes("cheque") ||
    m.includes("check") ||
    m.includes("neft") ||
    m.includes("rtgs") ||
    m.includes("card") ||
    m.includes("pos")
  ) {
    return "bank";
  }
  return "other";
};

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

  const normalizedMode = normalizePaymentMode(paymentData.paymentMode);
  paymentData.paymentMode = normalizedMode;

  if (
    !VALID_PAYMENT_MODES.includes(
      normalizedMode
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
    { session, ordered: true }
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
  referenceNumber,
  notes,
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

  const normalizedMode = normalizePaymentMode(paymentMode);

  if (!VALID_PAYMENT_MODES.includes(normalizedMode)) {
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

    if (sale.paymentStatus === "paid") {
      throw new Error("Sale is already fully paid");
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

    if (outstandingAmount <= 0.05) {
      throw new Error(
        "Sale is already fully paid"
      );
    }

    const paymentAmount = Number(amount);

    // If sale does NOT have an existing customer (walk-in sale):
    // allow a 0.05 rounding tolerance so 97.38 against 97.375 doesn't error
    if (!sale.customerId && paymentAmount > outstandingAmount + 0.05) {
      throw new Error(
        `Payment exceeds outstanding amount of ${outstandingAmount.toFixed(2)}`
      );
    }

    // --------------------------------------------------
    // Create payment
    // --------------------------------------------------

    const payment = await createPayment({
      paymentData: {
        saleId: sale._id,
        customerId: sale.customerId || undefined,
        siteId: sale.siteId || undefined,
        paymentDate,
        amount,
        paymentMode,
        branchId,
        receivedBy,
        referenceNumber,
        notes,
      },
      session,
    });

    // --------------------------------------------------
    // Customer ledger
    // --------------------------------------------------

    if (sale.customerId) {
      const customerExists = await Customer.findById(
        sale.customerId
      ).session(session);

      if (customerExists) {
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
    }

    // --------------------------------------------------
    // Update payment status
    // --------------------------------------------------

    const newTotalPaid =
      totalPaid + paymentAmount;

    const newOutstanding =
      Math.max(0, saleTotal - newTotalPaid);

    if (newOutstanding <= 0.05) {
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

    await syncDailyBookForDate(branchId, paymentDate, session);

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

// --------------------------------------------------
// Receive Customer Payment (Advance or Khata Credit)
// --------------------------------------------------

const receiveCustomerPayment = async ({
  customerId,
  siteId,
  amount,
  paymentMode,
  paymentDate,
  branchId,
  receivedBy,
  referenceNumber,
  notes,
}) => {
  if (!customerId) {
    throw new Error("Customer is required");
  }

  if (!amount || Number(amount) <= 0) {
    throw new Error("Payment amount must be greater than zero");
  }

  if (!branchId) {
    throw new Error("Payment receiving branch is required");
  }

  if (!receivedBy) {
    throw new Error("Received by user is required");
  }

  const normalizedMode = normalizePaymentMode(paymentMode);
  const paymentAmount = Number(amount);
  const pDate = paymentDate ? new Date(paymentDate) : new Date();

  const session = await mongoose.startSession();
  session.startTransaction();

  try {
    const customer = await Customer.findById(customerId).session(session);
    if (!customer) {
      throw new Error("Customer not found");
    }

    const branch = await Branch.findById(branchId).session(session);
    if (!branch) {
      throw new Error("Receiving branch not found");
    }

    const paymentDocs = await Payment.create(
      [
        {
          customerId: customer._id,
          siteId: siteId && mongoose.Types.ObjectId.isValid(siteId) ? new mongoose.Types.ObjectId(String(siteId)) : undefined,
          branchId: branch._id,
          paymentDate: pDate,
          amount: mongoose.Types.Decimal128.fromString(paymentAmount.toString()),
          paymentMode: normalizedMode,
          receivedBy: new mongoose.Types.ObjectId(String(receivedBy)),
          referenceNumber: referenceNumber ? String(referenceNumber).trim() : undefined,
          notes: notes ? String(notes).trim() : undefined,
        },
      ],
      { session, ordered: true }
    );

    const payment = paymentDocs[0];

    // Create customer ledger entry (crediting their account / advance)
    await createLedgerEntry({
      customerId: customer._id,
      transactionDate: pDate,
      transactionType: "payment",
      referenceId: payment._id,
      debit: 0,
      credit: paymentAmount,
      createdBy: receivedBy,
      session,
    });

    // Update Daily Book
    const genIncrements = {
      totalCollections: paymentAmount,
    };
    if (normalizedMode === "cash") genIncrements.cashReceived = paymentAmount;
    else if (normalizedMode === "upi") genIncrements.upiReceived = paymentAmount;
    else if (normalizedMode === "bank") genIncrements.bankReceived = paymentAmount;
    else genIncrements.otherReceived = paymentAmount;

    await incrementDailyBook(
      branch._id,
      pDate,
      genIncrements,
      session
    );

    await syncDailyBookForDate(branch._id, pDate, session);

    await session.commitTransaction();

    return {
      payment,
      customer,
      receivingBranch: branch,
    };
  } catch (error) {
    await session.abortTransaction();
    throw error;
  } finally {
    await session.endSession();
  }
};

module.exports = {
  createPayment,
  receivePayment,
  receiveCustomerPayment,
  getPaymentsByCustomer,
  getPaymentsBySale,
};

