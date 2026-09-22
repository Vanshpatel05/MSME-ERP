const mongoose = require("mongoose");

const Sale = require("../models/sale.model");
const SaleItem = require("../models/saleItem.model");
const Customer = require("../models/customer.model");
const CustomerSite = require("../models/customerSite.model");
const Branch = require("../models/branch.model");
const Product = require("../models/product.model");

const { decreaseStock } = require("./inventory.service");
const { createPayment } = require("./payment.service");
const { createLedgerEntry } = require("./customerLedger.service");
const { incrementDailyBook } = require("./dailyBook.service");
const { getNextInvoiceNumber } = require("./counter.service");

const VALID_PAYMENT_TYPES = [
  "cash",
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
  createdBy,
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
  Math.abs(taxableAmount - expectedTaxableAmount) > 0.01
) {
  throw new Error(
    "Taxable amount does not match subtotal minus discount"
  );
}

const expectedTaxAmount =
  cgstAmount +
  sgstAmount +
  igstAmount;

if (Math.abs(taxAmount - expectedTaxAmount) > 0.01) {
  throw new Error(
    "Tax amount does not match GST breakdown"
  );
}

const expectedTotalAmount =
  taxableAmount +
  taxAmount +
  deliveryCharges;

if (
  Math.abs(totalAmount - expectedTotalAmount) > 0.01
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

  // Cash sale must be fully paid at sale time.
  if (saleData.paymentType === "cash" && !paymentData) {
    throw new Error(
      "Full payment is required for a cash sale"
    );
  }

  const session = await mongoose.startSession();

  try {
    session.startTransaction();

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

      if (!item.unit) {
        throw new Error(
          "Unit is required for every sale item"
        );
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
  await getNextInvoiceNumber(session);

const saleAmount = Number(
  saleData.totalAmount.toString()
);

const paidAmount = paymentData
  ? Number(paymentData.amount)
  : 0;

let paymentStatus;

if (paidAmount === saleAmount) {
  paymentStatus = "paid";
} else if (paidAmount > 0) {
  paymentStatus = "partial";
} else {
  paymentStatus = "pending";
}

console.log(
  "SALE DATA BEFORE CREATE:",
  {
    ...saleData,
    invoiceNumber,
    customerName,
    customerPhone,
    paymentStatus,
    createdBy,
  }
);

const saleResult = await Sale.create(
  [
    {
      ...saleData,
      invoiceNumber,
      customerName,
      customerPhone,
      paymentStatus,
      createdBy,
    },
  ],
  { session }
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
        { session }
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

    // --------------------------------------------------
    // Payment validation
    // --------------------------------------------------

   if (paymentData) {
  if (paidAmount > saleAmount) {
    throw new Error(
      `Payment cannot exceed sale amount of ${saleAmount}`
    );
  }

  if (
    saleData.paymentType === "cash" &&
    paidAmount !== saleAmount
  ) {
    throw new Error(
      "Cash sale must be fully paid"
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
          customerId: createdSale.customerId,
          branchId: paymentData.branchId,
          receivedBy: createdBy,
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
    }

    if (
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

    await session.commitTransaction();

    return {
      sale: createdSale,
      saleItems,
      payment,
      dailyBook: saleDailyBook,
      paymentDailyBook,
      paidAmount,
      outstandingAmount,
    };
  } catch (error) {
  console.error("========== SALE CREATE FAILED ==========");

  console.error("ERROR MESSAGE:", error.message);

  console.error("ERROR NAME:", error.name);

  console.error(
    "ERROR DETAILS:",
    JSON.stringify(error, null, 2)
  );

  console.error(
    "MONGO VALIDATION DETAILS:",
    JSON.stringify(
      error.errInfo?.details,
      null,
      2
    )
  );

  console.error("========================================");

  await session.abortTransaction();
  throw error;
}
};

module.exports = {
  createSale,
};
