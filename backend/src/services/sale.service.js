const mongoose = require("mongoose");

const isValidObjectId = (value) => {
  return mongoose.Types.ObjectId.isValid(value);
};

const executeWithRetry = async (fn, maxRetries = 3) => {
  for (let attempt = 1; attempt <= maxRetries; attempt++) {
    const session = await mongoose.startSession();
    session.startTransaction();
    try {
      const result = await fn(session);
      await session.commitTransaction();
      return result;
    } catch (error) {
      if (session.inTransaction()) {
        await session.abortTransaction();
      }
      const isWriteConflict =
        error.code === 112 ||
        (error.message && error.message.includes("WriteConflict"));

      if (isWriteConflict && attempt < maxRetries) {
        await new Promise((resolve) => setTimeout(resolve, attempt * 200));
        continue;
      }
      throw error;
    } finally {
      await session.endSession();
    }
  }
};

const Sale = require("../models/sale.model");
const SaleItem = require("../models/saleItem.model");
const Customer = require("../models/customer.model");
const CustomerSite = require("../models/customerSite.model");
const Branch = require("../models/branch.model");
const Product = require("../models/product.model");
const Order = require("../models/order.model");

const Payment = require("../models/payment.model");
const CustomerLedger = require("../models/customerLedger.model");
const { createPayment } = require("./payment.service");
const { createLedgerEntry } = require("./customerLedger.service");
const { incrementDailyBook, syncDailyBookForDate } = require("./dailyBook.service");
const { getNextInvoiceNumber } = require("./counter.service");
const { createOrderForSale } = require("./order.service");
const { decreaseStock, increaseStock } = require("./inventory.service");

const VALID_PAYMENT_TYPES = [
  "cash",
  "upi",
  "credit",
  "cod",
];

const VALID_PAYMENT_MODES = [
  "cash",
  "upi",
  "bank",
  "other",
];

const createSale = async ({
  saleData,
  items,
  paymentData,
  deliveryData,
  createdBy,
  session: externalSession,
}) => {
  if (!saleData) {
    throw new Error("Sale data is required");
  }

  if (!items || items.length === 0) {
    throw new Error("Sale must contain at least one item");
  }

  if (!createdBy) {
    throw new Error("Created by user is required");
  }

  if (!saleData.sellingBranchId) {
    throw new Error("Selling branch is required");
  }

  if (!saleData.fulfillmentBranchId) {
    throw new Error("Fulfillment branch is required");
  }

  if (
    deliveryData &&
    !String(deliveryData.deliveryAddress || "").trim()
  ) {
    throw new Error("Delivery address is required");
  }

  if (!saleData.saleDate) {
    throw new Error("Sale date is required");
  }

  if (!saleData.paymentType) {
    throw new Error("Payment type is required");
  }

  if (!VALID_PAYMENT_TYPES.includes(saleData.paymentType)) {
    throw new Error("Invalid payment type");
  }

  if (
    saleData.subtotal === undefined ||
    saleData.subtotal === null
  ) {
    throw new Error("Sale subtotal is required");
  }

  if (
    saleData.discount === undefined ||
    saleData.discount === null
  ) {
    throw new Error("Sale discount is required");
  }

  if (
  saleData.taxableAmount === undefined ||
  saleData.taxableAmount === null
) {
  throw new Error("Sale taxable amount is required");
}

if (
  saleData.cgstAmount === undefined ||
  saleData.cgstAmount === null
) {
  throw new Error("Sale CGST amount is required");
}

if (
  saleData.sgstAmount === undefined ||
  saleData.sgstAmount === null
) {
  throw new Error("Sale SGST amount is required");
}

if (
  saleData.igstAmount === undefined ||
  saleData.igstAmount === null
) {
  throw new Error("Sale IGST amount is required");
}

if (
  saleData.taxAmount === undefined ||
  saleData.taxAmount === null
) {
  throw new Error("Sale tax amount is required");
}

if (
  saleData.deliveryCharges === undefined ||
  saleData.deliveryCharges === null
) {
  throw new Error("Delivery charges are required");
}

if (
  saleData.totalAmount === undefined ||
  saleData.totalAmount === null
) {
  throw new Error("Sale total amount is required");
}

  if (Number(saleData.subtotal) < 0) {
    throw new Error("Sale subtotal cannot be negative");
  }

  if (Number(saleData.discount) < 0) {
    throw new Error("Sale discount cannot be negative");
  }

  if (Number(saleData.taxableAmount) < 0) {
  throw new Error("Sale taxable amount cannot be negative");
}

if (Number(saleData.cgstAmount) < 0) {
  throw new Error("Sale CGST amount cannot be negative");
}

if (Number(saleData.sgstAmount) < 0) {
  throw new Error("Sale SGST amount cannot be negative");
}

if (Number(saleData.igstAmount) < 0) {
  throw new Error("Sale IGST amount cannot be negative");
}

if (Number(saleData.taxAmount) < 0) {
  throw new Error("Sale tax amount cannot be negative");
}

if (Number(saleData.deliveryCharges) < 0) {
  throw new Error("Delivery charges cannot be negative");
}

if (Number(saleData.totalAmount) < 0) {
  throw new Error("Sale total amount cannot be negative");
}

const subtotalAmount = Number(saleData.subtotal);
const discountAmount = Number(saleData.discount);
const taxableAmount = Number(saleData.taxableAmount);

const cgstAmount = Number(saleData.cgstAmount);
const sgstAmount = Number(saleData.sgstAmount);
const igstAmount = Number(saleData.igstAmount);

const taxAmount = Number(saleData.taxAmount);
const deliveryCharges = Number(saleData.deliveryCharges);
const totalAmount = Number(saleData.totalAmount);

const expectedTaxableAmount =
  subtotalAmount - discountAmount;

if (expectedTaxableAmount < 0) {
  throw new Error(
    "Discount cannot exceed subtotal"
  );
}

if (
  Math.abs(taxableAmount - expectedTaxableAmount) > 0.05
) {
  throw new Error(
    "Taxable amount does not match subtotal minus discount"
  );
}

const expectedTaxAmount =
  cgstAmount +
  sgstAmount +
  igstAmount;

if (Math.abs(taxAmount - expectedTaxAmount) > 0.05) {
  throw new Error(
    "Tax amount does not match GST breakdown"
  );
}

const roundOff =
  saleData.roundOff !== undefined && saleData.roundOff !== null
    ? Number(saleData.roundOff)
    : 0;

const expectedTotalAmount =
  taxableAmount +
  taxAmount +
  deliveryCharges +
  roundOff;

if (
  Math.abs(totalAmount - expectedTotalAmount) > 0.05
) {
  throw new Error(
    "Total amount does not match sale calculation"
  );
}

  // Credit and COD sales require a customer.
  if (
    ["credit", "cod"].includes(saleData.paymentType) &&
    !saleData.customerId
  ) {
    throw new Error(
      "Customer is required for credit and COD sales"
    );
  }

  // Walk-in sales may optionally provide customer name/phone.
  // These details are stored directly on the sale.

  if (paymentData) {
    if (!paymentData.amount && paymentData.amountPaid) {
      paymentData.amount = paymentData.amountPaid;
    }
    if (
      !paymentData.amount ||
      Number(paymentData.amount) <= 0
    ) {
      throw new Error(
        "Payment amount must be greater than zero"
      );
    }

    if (!paymentData.paymentMode) {
      throw new Error("Payment mode is required");
    }

    if (!VALID_PAYMENT_MODES.includes(paymentData.paymentMode)) {
      throw new Error("Invalid payment mode");
    }

    if (!paymentData.paymentDate) {
      throw new Error("Payment date is required");
    }

    // Payment branch is the branch where money is
    // actually received.
    if (!paymentData.branchId) {
      throw new Error(
        "Payment receiving branch is required"
      );
    }
  }

  // Cash or UPI sale must be fully paid at sale time.
  if (["cash", "upi"].includes(saleData.paymentType) && !paymentData) {
    throw new Error(
      `Full payment is required for a ${saleData.paymentType} sale`
    );
  }

  const isInternalSession = !externalSession;
  const session = externalSession || (await mongoose.startSession());

  try {
    if (isInternalSession) {
      session.startTransaction();
    }

    // --------------------------------------------------
    // Validate branches
    // --------------------------------------------------

    const sellingBranch = await Branch.findById(
      saleData.sellingBranchId
    ).session(session);

    if (!sellingBranch) {
      throw new Error("Selling branch not found");
    }

    const fulfillmentBranch = await Branch.findById(
      saleData.fulfillmentBranchId
    ).session(session);

    if (!fulfillmentBranch) {
      throw new Error("Fulfillment branch not found");
    }

    // --------------------------------------------------
    // Validate customer
    // --------------------------------------------------

    let customer = null;

    if (saleData.customerId) {
      customer = await Customer.findById(
        saleData.customerId
      ).session(session);

      if (!customer) {
        throw new Error("Customer not found");
      }
    }

    // --------------------------------------------------
    // Validate customer site
    // --------------------------------------------------

    if (saleData.siteId) {
      if (!saleData.customerId) {
        throw new Error(
          "Customer is required when a site is selected"
        );
      }

      const site = await CustomerSite.findOne({
        _id: saleData.siteId,
        customerId: saleData.customerId,
      }).session(session);

      if (!site) {
        throw new Error(
          "Selected site does not belong to the selected customer"
        );
      }
    }

    // --------------------------------------------------
    // Validate payment receiving branch
    // --------------------------------------------------

    if (paymentData) {
      const paymentReceivingBranch = await Branch.findById(
        paymentData.branchId
      ).session(session);

      if (!paymentReceivingBranch) {
        throw new Error(
          "Payment receiving branch not found"
        );
      }
    }

    // --------------------------------------------------
    // Validate sale items
    // --------------------------------------------------

    for (const item of items) {
      if (!item.productId) {
        throw new Error(
          "Product is required for every sale item"
        );
      }

      if (
        !item.quantity ||
        Number(item.quantity) <= 0
      ) {
        throw new Error(
          "Sale item quantity must be greater than zero"
        );
      }

      if (!item.unit || !String(item.unit).trim()) {
        const prod = await Product.findById(item.productId).session(session);
        item.unit = (prod && prod.unit) ? prod.unit : "Nos";
      }

      if (
        item.sellingPrice === undefined ||
        item.sellingPrice === null
      ) {
        throw new Error(
          "Selling price is required for every sale item"
        );
      }

      if (
        item.lineTotal === undefined ||
        item.lineTotal === null
      ) {
        throw new Error(
          "Line total is required for every sale item"
        );
      }

      if (Number(item.sellingPrice) < 0) {
        throw new Error(
          "Selling price cannot be negative"
        );
      }

      if (Number(item.lineTotal) < 0) {
        throw new Error(
          "Sale item line total cannot be negative"
        );
      }

      const product = await Product.findById(
        item.productId
      ).session(session);

      if (!product) {
        throw new Error(
          `Product not found: ${item.productId}`
        );
      }

      if (
        product.unit &&
        item.unit.trim().toLowerCase() !==
          product.unit.trim().toLowerCase()
      ) {
        throw new Error(
          `Unit mismatch for product ${product.name}`
        );
      }
    }

    // --------------------------------------------------
    // Customer snapshot on sale
    // --------------------------------------------------

    const customerName = customer
      ? customer.name
      : saleData.customerName;

    const customerPhone =
  customer?.phone ||
  saleData.customerPhone ||
  undefined;

    // --------------------------------------------------
    // Generate invoice
    // --------------------------------------------------

   const invoiceNumber =
  saleData.invoiceNumber || (await getNextInvoiceNumber(session));

const saleAmount = Number(
  saleData.totalAmount.toString()
);

const paidAmount = paymentData
  ? Number(paymentData.amount)
  : 0;

let paymentStatus;

if (Math.abs(paidAmount - saleAmount) <= 0.05) {
  paymentStatus = "paid";
} else if (paidAmount > 0) {
  paymentStatus = "partial";
} else {
  paymentStatus = "pending";
}

const saleResult = await Sale.create(
  [
    {
      ...saleData,
      invoiceNumber,
      customerName,
      customerPhone,
      paymentStatus,
      deliveryAddress: deliveryData?.deliveryAddress ?? '',
      createdBy,
    },
  ],
  { session, ordered: true }
);

const createdSale = saleResult[0];

    // --------------------------------------------------
    // Create sale items + reduce fulfillment stock
    // --------------------------------------------------

    const saleItems = [];

    for (const item of items) {
      const saleItemResult = await SaleItem.create(
        [
          {
            saleId: createdSale._id,
            productId: item.productId,
            quantity: item.quantity,
            unit: item.unit,
            sellingPrice: item.sellingPrice,
            lineTotal: item.lineTotal,
          },
        ],
        { session, ordered: true }
      );

      saleItems.push(saleItemResult[0]);

      // Stock is reduced from fulfillment branch.
      await decreaseStock({
        productId: item.productId,
        branchId: createdSale.fulfillmentBranchId,
        quantity: item.quantity,
        unit: item.unit,
        createdBy,
        referenceType: "sale",
        referenceId: createdSale._id,
        description:
          `Stock sold through invoice ${createdSale.invoiceNumber}`,
        session,
      });
    }

    let order = null;
    let orderItems = [];

    if (deliveryData) {
      const deliveryOrder = await createOrderForSale({
        sale: createdSale,
        saleItems,
        deliveryData,
        createdBy,
        session,
      });

      order = deliveryOrder.order;
      orderItems = deliveryOrder.orderItems;
    }

    // --------------------------------------------------
    // Payment validation
    // --------------------------------------------------

    if (paymentData) {
      if (paidAmount > saleAmount + 0.05) {
        throw new Error(
          `Payment cannot exceed sale amount of ${saleAmount}`
        );
      }

      if (
        (saleData.paymentType === "cash" || saleData.paymentType === "upi") &&
        Math.abs(paidAmount - saleAmount) > 0.05
      ) {
        throw new Error(
          `${saleData.paymentType.toUpperCase()} sale must be fully paid`
        );
      }
    }

    // --------------------------------------------------
    // Create initial payment
    // --------------------------------------------------

    let payment = null;

    if (paymentData) {
      payment = await createPayment({
        paymentData: {
          ...paymentData,
          saleId: createdSale._id,
          customerId: createdSale.customerId || undefined,
          branchId: paymentData.branchId,
          receivedBy: createdBy,
          referenceNumber: paymentData.referenceNumber,
          notes: paymentData.notes,
        },
        session,
      });
    }

    // --------------------------------------------------
    // Payment status
    // --------------------------------------------------

    const outstandingAmount =
  saleAmount - paidAmount;

createdSale.updatedAt = new Date();

await createdSale.save({ session });

    // --------------------------------------------------
    // Customer ledger
    // --------------------------------------------------

    if (createdSale.customerId) {
      // Sale creates debit/outstanding.
      await createLedgerEntry({
        customerId: createdSale.customerId,
        transactionDate: createdSale.saleDate,
        transactionType: "sale",
        referenceId: createdSale._id,
        debit: createdSale.totalAmount,
        credit: 0,
        createdBy,
        session,
      });

      // Initial payment reduces outstanding.
      if (paymentData && payment) {
        await createLedgerEntry({
          customerId: createdSale.customerId,
          transactionDate: paymentData.paymentDate,
          transactionType: "payment",
          referenceId: payment._id,
          debit: 0,
          credit: paymentData.amount,
          createdBy,
          session,
        });
      }
    }

    // --------------------------------------------------
    // Selling branch Daily Book
    // --------------------------------------------------

    const saleDailyBookIncrements = {
      totalSales: saleAmount,
    };

    if (createdSale.paymentType === "cash") {
      saleDailyBookIncrements.cashSales = saleAmount;
    } else if (createdSale.paymentType === "upi") {
      saleDailyBookIncrements.upiSales = saleAmount;
    } else if (
      createdSale.paymentType === "credit" ||
      createdSale.paymentType === "cod"
    ) {
      saleDailyBookIncrements.creditSales = saleAmount;
    }

    const saleDailyBook = await incrementDailyBook(
      createdSale.sellingBranchId,
      createdSale.saleDate,
      saleDailyBookIncrements,
      session
    );

    // --------------------------------------------------
    // Payment receiving branch Daily Book
    // --------------------------------------------------

    let paymentDailyBook = null;

    if (paymentData && payment) {
      const paymentAmount = Number(
        paymentData.amount
      );

      const paymentIncrements = {
        totalCollections: paymentAmount,
      };

      if (paymentData.paymentMode === "cash") {
        paymentIncrements.cashReceived =
          paymentAmount;
      }

      if (paymentData.paymentMode === "upi") {
        paymentIncrements.upiReceived =
          paymentAmount;
      }

      if (paymentData.paymentMode === "bank") {
        paymentIncrements.bankReceived =
          paymentAmount;
      }

      if (paymentData.paymentMode === "other") {
        paymentIncrements.otherReceived =
          paymentAmount;
      }

      paymentDailyBook = await incrementDailyBook(
        paymentData.branchId,
        paymentData.paymentDate,
        paymentIncrements,
        session
      );
    }

    // Ensure 100% synchronization of daily books with authoritative records
    await syncDailyBookForDate(
      createdSale.sellingBranchId,
      createdSale.saleDate,
      session
    );
    if (
      paymentData &&
      paymentData.branchId &&
      String(paymentData.branchId) !== String(createdSale.sellingBranchId)
    ) {
      await syncDailyBookForDate(
        paymentData.branchId,
        paymentData.paymentDate,
        session
      );
    }

    if (isInternalSession) {
      await session.commitTransaction();
    }

    return {
      sale: createdSale,
      saleItems,
      order,
      orderItems,
      payment,
      dailyBook: saleDailyBook,
      paymentDailyBook,
      paidAmount,
      outstandingAmount,
    };
  } catch (error) {
    if (isInternalSession && session.inTransaction()) {
      await session.abortTransaction();
    }

    throw error;
  } finally {
    if (isInternalSession) {
      await session.endSession();
    }
  }
};

const deleteSale = async (saleId) => {
  if (!isValidObjectId(saleId)) {
    throw new Error("Invalid sale ID");
  }

  return executeWithRetry(async (session) => {
    const sale = await Sale.findById(saleId).session(session);
    if (!sale) {
      throw new Error("Sale not found");
    }

    const branchId = sale.fulfillmentBranchId || sale.sellingBranchId;
    const saleDate = sale.saleDate;
    const isCash = sale.paymentType.toLowerCase() === "cash";
    const isCredit = sale.paymentType.toLowerCase() === "credit";
    const finalAmount = Number(
      sale.finalAmount
        ? sale.finalAmount.toString()
        : sale.totalAmount.toString()
    );

    const payments = await Payment.find({ saleId: sale._id }).session(session);
    let totalPaid = 0;
    let cashPaid = 0;
    let upiPaid = 0;
    let bankPaid = 0;

    const paymentIds = payments.map((p) => p._id);

    for (const p of payments) {
      const pAmt = Number(p.amount ? p.amount.toString() : 0);
      totalPaid += pAmt;
      if (p.paymentMode === "cash") cashPaid += pAmt;
      else if (p.paymentMode === "upi") upiPaid += pAmt;
      else if (p.paymentMode === "bank") bankPaid += pAmt;
    }

    const saleItems = await SaleItem.find({ saleId: sale._id }).session(session);
    for (const item of saleItems) {
      await increaseStock({
        productId: item.productId,
        branchId: branchId,
        quantity: Number(item.quantity.toString()),
        unit: item.unit,
        createdBy: sale.createdBy,
        referenceType: "sale_deletion",
        referenceId: sale._id,
        description: `Stock restored due to deletion of invoice ${sale.invoiceNumber}`,
        session,
      });
    }

    await incrementDailyBook(
      branchId,
      saleDate,
      {
        totalSales: -finalAmount,
        cashSales: isCash ? -finalAmount : 0,
        creditSales: isCredit ? -finalAmount : 0,
        totalCollections: -totalPaid,
        cashReceived: -cashPaid,
        upiReceived: -upiPaid,
        bankReceived: -bankPaid,
      },
      session
    );

    await Order.deleteMany({ saleId: sale._id }).session(session);
    await SaleItem.deleteMany({ saleId: sale._id }).session(session);
    await Payment.deleteMany({ saleId: sale._id }).session(session);
    await CustomerLedger.deleteMany({
      $or: [
        { referenceId: sale._id },
        { referenceId: { $in: paymentIds } },
      ],
    }).session(session);
    await Sale.deleteOne({ _id: sale._id }).session(session);

    await syncDailyBookForDate(branchId, saleDate, session);

    return { success: true, deletedSaleId: saleId };
  });
};

const updateSale = async ({
  saleId,
  saleData,
  items,
  paymentData,
  deliveryData,
  createdBy,
}) => {
  if (!isValidObjectId(saleId)) {
    throw new Error("Invalid sale ID");
  }

  return executeWithRetry(async (session) => {
    const oldSale = await Sale.findById(saleId).session(session);
    if (!oldSale) {
      throw new Error("Sale not found for update");
    }

    const branchId = oldSale.fulfillmentBranchId || oldSale.sellingBranchId;
    const isCash = oldSale.paymentType.toLowerCase() === "cash";
    const isCredit = oldSale.paymentType.toLowerCase() === "credit";
    const finalAmount = Number(
      oldSale.finalAmount
        ? oldSale.finalAmount.toString()
        : oldSale.totalAmount.toString()
    );

    const oldPayments = await Payment.find({ saleId: oldSale._id }).session(
      session
    );
    let totalPaid = 0;
    let cashPaid = 0;
    let upiPaid = 0;
    let bankPaid = 0;
    const oldPaymentIds = oldPayments.map((p) => p._id);

    for (const p of oldPayments) {
      const pAmt = Number(p.amount ? p.amount.toString() : 0);
      totalPaid += pAmt;
      if (p.paymentMode === "cash") cashPaid += pAmt;
      else if (p.paymentMode === "upi") upiPaid += pAmt;
      else if (p.paymentMode === "bank") bankPaid += pAmt;
    }

    const oldSaleItems = await SaleItem.find({ saleId: oldSale._id }).session(
      session
    );
    for (const item of oldSaleItems) {
      await increaseStock({
        productId: item.productId,
        branchId: branchId,
        quantity: Number(item.quantity.toString()),
        unit: item.unit,
        createdBy: createdBy || oldSale.createdBy,
        referenceType: "sale_update_reversal",
        referenceId: oldSale._id,
        description: `Stock restored for edit of invoice ${oldSale.invoiceNumber}`,
        session,
      });
    }

    await incrementDailyBook(
      branchId,
      oldSale.saleDate,
      {
        totalSales: -finalAmount,
        cashSales: isCash ? -finalAmount : 0,
        creditSales: isCredit ? -finalAmount : 0,
        totalCollections: -totalPaid,
        cashReceived: -cashPaid,
        upiReceived: -upiPaid,
        bankReceived: -bankPaid,
      },
      session
    );

    await Order.deleteMany({ saleId: oldSale._id }).session(session);
    await SaleItem.deleteMany({ saleId: oldSale._id }).session(session);
    await Payment.deleteMany({ saleId: oldSale._id }).session(session);
    await CustomerLedger.deleteMany({
      $or: [
        { referenceId: oldSale._id },
        { referenceId: { $in: oldPaymentIds } },
      ],
    }).session(session);
    await Sale.deleteOne({ _id: oldSale._id }).session(session);

    await syncDailyBookForDate(branchId, oldSale.saleDate, session);

    saleData._id = oldSale._id;
    saleData.invoiceNumber = oldSale.invoiceNumber;
    const newSaleResult = await createSale({
      saleData,
      items,
      paymentData,
      deliveryData,
      createdBy: createdBy || oldSale.createdBy,
      session,
    });

    return newSaleResult;
  });
};

module.exports = {
  createSale,
  deleteSale,
  updateSale,
};
