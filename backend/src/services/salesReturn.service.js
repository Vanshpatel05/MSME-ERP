const mongoose = require("mongoose");

const SalesReturn = require("../models/salesReturn.model");
const SalesReturnItem = require("../models/salesReturnItem.model");
const Sale = require("../models/sale.model");
const SaleItem = require("../models/saleItem.model");
const Payment = require("../models/payment.model");
const Customer = require("../models/customer.model");
const Branch = require("../models/branch.model");
const User = require("../models/user.model");

const {
  increaseStock,
} = require("./inventory.service");

const {
  createLedgerEntry,
} = require("./customerLedger.service");

const {
  incrementDailyBook,
} = require("./dailyBook.service");

const VALID_REFUND_MODES = [
  "none",
  "cash",
  "upi",
  "bank",
  "other",
  "credit_adjustment",
];

const toNumber = (value) => {
  if (value === null || value === undefined) {
    return 0;
  }

  return Number(value.toString());
};

const roundMoney = (value) => {
  return (
    Math.round(
      (Number(value) + Number.EPSILON) * 100
    ) / 100
  );
};

/*
 * --------------------------------------------------
 * GENERATE RETURN NUMBER
 * --------------------------------------------------
 */

const generateReturnNumber = async (session) => {
  const lastReturn =
    await SalesReturn.findOne({})
      .sort({ createdAt: -1 })
      .session(session);

  let nextNumber = 1;

  if (
    lastReturn &&
    lastReturn.returnNumber
  ) {
    const match = String(
      lastReturn.returnNumber
    ).match(/(\d+)$/);

    if (match) {
      nextNumber =
        Number(match[1]) + 1;
    }
  }

  return `DCD-RET-${String(
    nextNumber
  ).padStart(6, "0")}`;
};

/*
 * --------------------------------------------------
 * GENERATE WALK-IN CUSTOMER CODE
 * --------------------------------------------------
 */

const generateWalkInCustomerCode = async (
  session
) => {
  const lastCustomer =
    await Customer.findOne({
      customerCode:
        /^DCD-WALKIN-\d+$/,
    })
      .sort({ customerCode: -1 })
      .session(session);

  let nextNumber = 1;

  if (
    lastCustomer &&
    lastCustomer.customerCode
  ) {
    const match = String(
      lastCustomer.customerCode
    ).match(/(\d+)$/);

    if (match) {
      nextNumber =
        Number(match[1]) + 1;
    }
  }

  return `DCD-WALKIN-${String(
    nextNumber
  ).padStart(4, "0")}`;
};

/*
 * --------------------------------------------------
 * CREATE WALK-IN CUSTOMER ACCOUNT
 * --------------------------------------------------
 *
 * Normally a Walk-in does not need an account.
 *
 * An account is created only when a return creates
 * excess payment that the customer wants to retain
 * as credit.
 */

const createWalkInCustomer = async (
  customerName,
  customerPhone,
  session
) => {
  const customerCode =
    await generateWalkInCustomerCode(
      session
    );

  const customer =
    await Customer.create(
      [
        {
          customerCode,

          name:
            customerName ||
            "Walk-in Customer",

          customerType: "Retailer",

          phone:
            customerPhone || "",

          address: "",
          email: "",
          pan: "",
          gstNumber: "",

          creditLimit: 0,

          openingBalance: 0,

          openingBalanceType:
            "credit",

          status: "active",

          notes:
            "Automatically created for sales-return customer credit.",
        },
      ],
      { session }
    );

  return customer[0];
};

/*
 * --------------------------------------------------
 * DAILY BOOK - SALES RETURN
 * --------------------------------------------------
 *
 * Records the value of goods returned.
 *
 * This is NOT an actual cash/UPI/bank refund.
 */

const addDailyBookSalesReturn = async (
  branchId,
  returnDate,
  returnAmount,
  session
) => {
  return incrementDailyBook(
    branchId,
    returnDate,
    {
      totalSalesReturns:
        returnAmount,
    },
    session
  );
};

/*
 * --------------------------------------------------
 * DAILY BOOK - ACTUAL REFUND
 * --------------------------------------------------
 *
 * Only actual money leaving the branch is recorded
 * as a refund.
 *
 * credit_adjustment does NOT reduce cash/UPI/bank.
 */

const addDailyBookRefund = async (
  branchId,
  refundDate,
  refundMode,
  refundAmount,
  session
) => {
  const amount =
    toNumber(refundAmount);

  if (amount <= 0) {
    return null;
  }

  const increments = {
    totalRefunds: amount,
  };

  switch (refundMode) {
    case "cash":
      increments.cashRefunded =
        amount;
      break;

    case "upi":
      increments.upiRefunded =
        amount;
      break;

    case "bank":
      increments.bankRefunded =
        amount;
      break;

    case "other":
      increments.otherRefunded =
        amount;
      break;

    default:
      throw new Error(
        `Invalid actual refund mode: ${refundMode}`
      );
  }

  return incrementDailyBook(
    branchId,
    refundDate,
    increments,
    session
  );
};

/*
 * --------------------------------------------------
 * CALCULATE PAYMENT STATUS
 * --------------------------------------------------
 */

const calculatePaymentStatus = (
  invoiceTotal,
  totalPaid
) => {
  const total =
    roundMoney(invoiceTotal);

  const paid =
    roundMoney(totalPaid);

  if (paid >= total) {
    return "paid";
  }

  if (paid > 0) {
    return "partial";
  }

  return "pending";
};

/*
 * --------------------------------------------------
 * CREATE SALES RETURN
 * --------------------------------------------------
 */

const createSalesReturn = async (
  returnData
) => {
  const session =
    await mongoose.startSession();

  try {
    let result;

    await session.withTransaction(
      async () => {
        // ------------------------------------------
        // BASIC VALIDATION
        // ------------------------------------------

        if (!returnData) {
          throw new Error(
            "Return data is required."
          );
        }

        const {
          originalSaleId,
          returnBranchId,
          returnDate,
          items,
          refundMode,
          refundAmount,
          reason,
          createdBy,
        } = returnData;

        if (!originalSaleId) {
          throw new Error(
            "Original sale ID is required."
          );
        }

        if (
          !mongoose.isValidObjectId(
            originalSaleId
          )
        ) {
          throw new Error(
            "Invalid original sale ID."
          );
        }

        if (!returnBranchId) {
          throw new Error(
            "Return branch ID is required."
          );
        }

        if (
          !mongoose.isValidObjectId(
            returnBranchId
          )
        ) {
          throw new Error(
            "Invalid return branch ID."
          );
        }

        if (!returnDate) {
          throw new Error(
            "Return date is required."
          );
        }

        if (
          !Array.isArray(items) ||
          items.length === 0
        ) {
          throw new Error(
            "At least one item is required for a sales return."
          );
        }

        if (!createdBy) {
          throw new Error(
            "Created by is required."
          );
        }

        if (
          !mongoose.isValidObjectId(
            createdBy
          )
        ) {
          throw new Error(
            "Invalid created by user ID."
          );
        }

        const normalizedRefundMode =
          refundMode || "none";

        if (
          !VALID_REFUND_MODES.includes(
            normalizedRefundMode
          )
        ) {
          throw new Error(
            `Invalid refund mode. Allowed modes: ${VALID_REFUND_MODES.join(
              ", "
            )}.`
          );
        }

        // ------------------------------------------
        // VERIFY USER
        // ------------------------------------------

        const user =
          await User.findById(
            createdBy
          ).session(session);

        if (!user) {
          throw new Error(
            "Created by user not found."
          );
        }

        // ------------------------------------------
        // FIND ORIGINAL SALE
        // ------------------------------------------

        const sale =
          await Sale.findById(
            originalSaleId
          ).session(session);

        if (!sale) {
          throw new Error(
            "Original sale not found."
          );
        }

        // ------------------------------------------
        // VERIFY RETURN BRANCH
        // ------------------------------------------

        const returnBranch =
          await Branch.findById(
            returnBranchId
          ).session(session);

        if (!returnBranch) {
          throw new Error(
            "Return branch not found."
          );
        }

        // ------------------------------------------
        // FIND ORIGINAL SALE ITEMS
        // ------------------------------------------

        const originalSaleItems =
          await SaleItem.find({
            saleId: sale._id,
          }).session(session);

        if (
          originalSaleItems.length === 0
        ) {
          throw new Error(
            "No sale items were found for the original invoice."
          );
        }

        const originalItemMap =
          new Map();

        for (
          const saleItem of
          originalSaleItems
        ) {
          originalItemMap.set(
            String(saleItem._id),
            saleItem
          );
        }

        // ------------------------------------------
        // FIND PREVIOUS RETURNS
        // ------------------------------------------

        const previousReturns =
          await SalesReturn.find({
            originalSaleId:
              sale._id,
          }).session(session);

        const previousReturnIds =
          previousReturns.map(
            (salesReturn) =>
              salesReturn._id
          );

        const previousReturnItems =
          previousReturnIds.length > 0
            ? await SalesReturnItem.find({
                salesReturnId: {
                  $in:
                    previousReturnIds,
                },
              }).session(session)
            : [];

        // ------------------------------------------
        // CALCULATE ALREADY RETURNED QUANTITY
        // ------------------------------------------

        const alreadyReturnedMap =
          new Map();

        for (
          const returnItem of
          previousReturnItems
        ) {
          const originalSaleItemId =
            String(
              returnItem.originalSaleItemId
            );

          const existingQuantity =
            alreadyReturnedMap.get(
              originalSaleItemId
            ) || 0;

          alreadyReturnedMap.set(
            originalSaleItemId,
            existingQuantity +
              toNumber(
                returnItem.quantity
              )
          );
        }

        // ------------------------------------------
        // VALIDATE CURRENT RETURN ITEMS
        // ------------------------------------------

        const currentRequestQuantityMap =
          new Map();

        const validatedItems = [];

        for (
          const item of items
        ) {
          if (
            !item.originalSaleItemId
          ) {
            throw new Error(
              "Each return item must contain originalSaleItemId."
            );
          }

          if (
            !mongoose.isValidObjectId(
              item.originalSaleItemId
            )
          ) {
            throw new Error(
              "Invalid original sale item ID."
            );
          }

          const originalSaleItemId =
            String(
              item.originalSaleItemId
            );

          const originalSaleItem =
            originalItemMap.get(
              originalSaleItemId
            );

          if (!originalSaleItem) {
            throw new Error(
              `Original sale item ${originalSaleItemId} was not found in the invoice.`
            );
          }

          const quantity =
            toNumber(
              item.quantity
            );

          if (
            !Number.isFinite(
              quantity
            ) ||
            quantity <= 0
          ) {
            throw new Error(
              "Return quantity must be greater than zero."
            );
          }

          const originalQuantity =
            toNumber(
              originalSaleItem.quantity
            );

          const alreadyReturned =
            alreadyReturnedMap.get(
              originalSaleItemId
            ) || 0;

          const currentRequestQuantity =
            currentRequestQuantityMap.get(
              originalSaleItemId
            ) || 0;

          const remainingReturnableQuantity =
            roundMoney(
              originalQuantity -
                alreadyReturned -
                currentRequestQuantity
            );

          if (
            quantity >
            remainingReturnableQuantity
          ) {
            throw new Error(
              `Return quantity for sale item ${originalSaleItemId} exceeds the remaining returnable quantity. Remaining quantity: ${remainingReturnableQuantity}.`
            );
          }

          currentRequestQuantityMap.set(
            originalSaleItemId,
            currentRequestQuantity +
              quantity
          );

          // ----------------------------------------
          // RETURN PRICE MUST MATCH SALE PRICE
          // ----------------------------------------

          const originalSellingPrice =
            toNumber(
              originalSaleItem.sellingPrice
            );

          if (
            item.returnPrice !==
              undefined &&
            item.returnPrice !==
              null &&
            roundMoney(
              toNumber(
                item.returnPrice
              )
            ) !==
              roundMoney(
                originalSellingPrice
              )
          ) {
            throw new Error(
              `Return price for product ${originalSaleItem.productId} must match the original selling price of ${originalSellingPrice}.`
            );
          }

          const returnPrice =
            originalSellingPrice;

          // ----------------------------------------
          // UNIT MUST MATCH ORIGINAL SALE UNIT
          // ----------------------------------------

          const originalUnit =
            String(
              originalSaleItem.unit ||
                ""
            ).trim();

          const requestedUnit =
            item.unit !==
                undefined &&
            item.unit !== null
              ? String(
                  item.unit
                ).trim()
              : originalUnit;

          if (
            requestedUnit.toLowerCase() !==
            originalUnit.toLowerCase()
          ) {
            throw new Error(
              `Unit mismatch for returned product ${originalSaleItem.productId}.`
            );
          }

          const lineTotal =
            roundMoney(
              quantity *
                returnPrice
            );

          validatedItems.push({
            originalSaleItemId:
              originalSaleItem._id,

            productId:
              originalSaleItem.productId,

            quantity,

            unit:
              originalUnit,

            returnPrice,

            lineTotal,
          });
        }

        // ------------------------------------------
        // CURRENT RETURN VALUE
        // ------------------------------------------

        const currentReturnAmount =
          roundMoney(
            validatedItems.reduce(
              (total, item) =>
                total +
                item.lineTotal,
              0
            )
          );

        // ------------------------------------------
        // PREVIOUS RETURN VALUE
        // ------------------------------------------

        const previousReturnedAmount =
          roundMoney(
            previousReturnItems.reduce(
              (total, item) =>
                total +
                toNumber(
                  item.lineTotal
                ),
              0
            )
          );

        // ------------------------------------------
        // ORIGINAL INVOICE TOTAL
        // ------------------------------------------

        const originalInvoiceTotal =
          roundMoney(
            toNumber(
              sale.totalAmount
            )
          );

        // ------------------------------------------
        // CURRENT ADJUSTED INVOICE
        // ------------------------------------------

        const currentInvoiceTotal =
          Math.max(
            0,
            roundMoney(
              originalInvoiceTotal -
                previousReturnedAmount -
                currentReturnAmount
            )
          );

        // ------------------------------------------
        // FIND ALL PAYMENTS FOR ORIGINAL SALE
        // ------------------------------------------

        const payments =
          await Payment.find({
            saleId: sale._id,
          }).session(session);

        const totalPaid =
          roundMoney(
            payments.reduce(
              (total, payment) =>
                total +
                toNumber(
                  payment.amount
                ),
              0
            )
          );

        // ------------------------------------------
        // CURRENT OUTSTANDING / EXCESS
        // ------------------------------------------

        const calculatedOutstanding =
          roundMoney(
            currentInvoiceTotal -
              totalPaid
          );

        const currentOutstanding =
          Math.max(
            0,
            calculatedOutstanding
          );

        const excessAmount =
          calculatedOutstanding < 0
            ? roundMoney(
                Math.abs(
                  calculatedOutstanding
                )
              )
            : 0;

        // ------------------------------------------
        // DETERMINE ACTUAL REFUND
        // ------------------------------------------

        let actualRefundAmount = 0;

        if (excessAmount > 0) {
          if (
            normalizedRefundMode ===
            "none"
          ) {
            throw new Error(
              `Adjusted invoice has an excess payment of ${excessAmount}. Select an actual refund mode or credit adjustment.`
            );
          }

          if (
            normalizedRefundMode ===
            "credit_adjustment"
          ) {
            actualRefundAmount = 0;
          } else {
            actualRefundAmount =
              refundAmount !==
                undefined &&
              refundAmount !== null
                ? roundMoney(
                    toNumber(
                      refundAmount
                    )
                  )
                : excessAmount;

            if (
              actualRefundAmount !==
              excessAmount
            ) {
              throw new Error(
                `Refund amount must exactly equal the excess payment of ${excessAmount}.`
              );
            }
          }
        } else {
          actualRefundAmount = 0;

          if (
            refundAmount !==
              undefined &&
            refundAmount !== null &&
            toNumber(
              refundAmount
            ) > 0
          ) {
            throw new Error(
              "Refund amount cannot be greater than zero when there is no excess payment."
            );
          }

          if (
            normalizedRefundMode ===
            "credit_adjustment"
          ) {
            throw new Error(
              "Credit adjustment is only required when the adjusted invoice has an excess payment."
            );
          }
        }

        // ------------------------------------------
        // RESOLVE CUSTOMER
        // ------------------------------------------

        let customer = null;

        let customerId =
          sale.customerId ||
          null;

        if (customerId) {
          if (
            !mongoose.isValidObjectId(
              customerId
            )
          ) {
            throw new Error(
              "Invalid customer ID on original sale."
            );
          }

          customer =
            await Customer.findById(
              customerId
            ).session(session);

          if (!customer) {
            throw new Error(
              "Customer linked to the original sale was not found."
            );
          }
        } else if (
          excessAmount > 0 &&
          normalizedRefundMode ===
            "credit_adjustment"
        ) {
          customer =
            await createWalkInCustomer(
              sale.customerName,
              sale.customerPhone,
              session
            );

          customerId =
            customer._id;
        }

        // ------------------------------------------
        // GENERATE RETURN NUMBER
        // ------------------------------------------

        const returnNumber =
          await generateReturnNumber(
            session
          );

        const now =
          new Date();

        // ------------------------------------------
        // STORED REFUND MODE
        // ------------------------------------------

        let storedRefundMode =
          "none";

        if (excessAmount > 0) {
          storedRefundMode =
            normalizedRefundMode;
        }

        // ------------------------------------------
        // CREATE SALES RETURN
        // ------------------------------------------

        const salesReturnData = {
          returnNumber,

          originalSaleId:
            sale._id,

          returnBranchId:
            returnBranch._id,

          returnDate:
            new Date(returnDate),

          totalAmount:
            currentReturnAmount,

          refundMode:
            storedRefundMode,

          refundAmount:
            actualRefundAmount,

          createdBy,

          createdAt: now,

          updatedAt: now,
        };

        if (customerId) {
          salesReturnData.customerId =
            customerId;
        }

        if (reason) {
          salesReturnData.reason =
            reason;
        }

        const createdReturns =
          await SalesReturn.create(
            [salesReturnData],
            { session }
          );

        const createdReturn =
          createdReturns[0];

        // ------------------------------------------
        // CREATE RETURN ITEMS + STOCK IN
        // ------------------------------------------

        const returnItemDocuments =
          [];

        for (
          const item of
          validatedItems
        ) {
          returnItemDocuments.push({
            salesReturnId:
              createdReturn._id,

            originalSaleItemId:
              item.originalSaleItemId,

            productId:
              item.productId,

            quantity:
              item.quantity,

            unit:
              item.unit,

            returnPrice:
              item.returnPrice,

            lineTotal:
              item.lineTotal,

            createdAt: now,
          });

          /*
           * IMPORTANT:
           * session belongs inside the object.
           *
           * This keeps inventory increase inside
           * the same transaction as the return.
           */

          await increaseStock({
            productId:
              item.productId,

            branchId:
              returnBranch._id,

            quantity:
              item.quantity,

            unit:
              item.unit,

            createdBy,

            referenceType:
              "sales_return",

            referenceId:
              createdReturn._id,

            description:
              `Stock returned against invoice ${sale.invoiceNumber}`,

            session,
          });
        }

        await SalesReturnItem.insertMany(
          returnItemDocuments,
          { session }
        );

        // ------------------------------------------
        // CUSTOMER LEDGER
        // ------------------------------------------
        //
        // Return creates customer credit.
        //
        // Actual refund creates a debit that cancels
        // the refunded portion.
        //
        // Credit adjustment leaves the credit on
        // the customer's account.
        // ------------------------------------------

        if (customerId) {
          await createLedgerEntry({
            customerId,

            transactionDate:
              new Date(returnDate),

            transactionType:
              "adjustment",

            referenceId:
              createdReturn._id,

            debit: 0,

            credit:
              currentReturnAmount,

            createdBy,

            session,
          });

          if (
            actualRefundAmount > 0
          ) {
            await createLedgerEntry({
              customerId,

              transactionDate:
                new Date(returnDate),

              transactionType:
                "adjustment",

              referenceId:
                createdReturn._id,

              debit:
                actualRefundAmount,

              credit: 0,

              createdBy,

              session,
            });
          }
        }

        // ------------------------------------------
        // UPDATE SALE PAYMENT STATUS
        // ------------------------------------------
        //
        // The original sale remains historically
        // unchanged in amount.
        //
        // Its payment status is recalculated against
        // the adjusted/current invoice.
        // ------------------------------------------

        sale.paymentStatus =
          calculatePaymentStatus(
            currentInvoiceTotal,
            totalPaid
          );

        sale.updatedAt =
          new Date();

        await sale.save({
          session,
        });

        // ------------------------------------------
        // DAILY BOOK - RETURN VALUE
        // ------------------------------------------

        await addDailyBookSalesReturn(
          returnBranch._id,
          new Date(returnDate),
          currentReturnAmount,
          session
        );

        // ------------------------------------------
        // DAILY BOOK - ACTUAL REFUND
        // ------------------------------------------

        if (
          actualRefundAmount > 0
        ) {
          await addDailyBookRefund(
            returnBranch._id,
            new Date(returnDate),
            normalizedRefundMode,
            actualRefundAmount,
            session
          );
        }

        // ------------------------------------------
        // RESULT
        // ------------------------------------------

        result = {
          return:
            createdReturn,

          invoice: {
            invoiceNumber:
              sale.invoiceNumber,

            originalInvoiceTotal,

            previousReturnedAmount,

            currentReturnAmount,

            currentInvoiceTotal,

            totalPaid,

            currentOutstanding,

            excessAmount,
          },

          refund: {
            refundMode:
              storedRefundMode,

            refundAmount:
              actualRefundAmount,
          },

          customer: customer
            ? {
                customerId:
                  customer._id,

                customerCode:
                  customer.customerCode,

                name:
                  customer.name,

                phone:
                  customer.phone,
              }
            : {
                customerId:
                  sale.customerId ||
                  null,

                name:
                  sale.customerName ||
                  "Walk-in Customer",

                phone:
                  sale.customerPhone ||
                  "",
              },

          paymentStatus:
            sale.paymentStatus,
        };
      }
    );

    return result;
  } finally {
    await session.endSession();
  }
};

/*
 * --------------------------------------------------
 * GET ALL SALES RETURNS
 * --------------------------------------------------
 */

const getSalesReturns = async () => {
  return SalesReturn.find({})
    .sort({
      returnDate: -1,
      createdAt: -1,
    })
    .populate(
      "originalSaleId",
      "invoiceNumber customerName customerPhone saleDate totalAmount"
    )
    .populate(
      "returnBranchId",
      "name code address"
    )
    .populate(
      "customerId",
      "customerCode name phone customerType"
    );
};

/*
 * --------------------------------------------------
 * GET RETURN BY ID
 * --------------------------------------------------
 */

const getSalesReturnById = async (
  id
) => {
  if (
    !mongoose.Types.ObjectId.isValid(
      id
    )
  ) {
    throw new Error(
      "Invalid sales return ID."
    );
  }

  const salesReturn =
    await SalesReturn.findById(id)
      .populate(
        "originalSaleId",
        "invoiceNumber customerName customerPhone saleDate totalAmount"
      )
      .populate(
        "returnBranchId",
        "name code address"
      )
      .populate(
        "customerId",
        "customerCode name phone customerType"
      );

  if (!salesReturn) {
    throw new Error(
      "Sales return not found."
    );
  }

  const items =
    await SalesReturnItem.find({
      salesReturnId:
        salesReturn._id,
    }).populate(
      "productId",
      "productCode name category unit sellingPrice"
    );

  return {
    ...salesReturn.toObject(),
    items,
  };
};

/*
 * --------------------------------------------------
 * GET RETURNS BY SALE
 * --------------------------------------------------
 */

const getSalesReturnsBySale = async (
  saleId
) => {
  if (
    !mongoose.Types.ObjectId.isValid(
      saleId
    )
  ) {
    throw new Error(
      "Invalid sale ID."
    );
  }

  const salesReturns =
    await SalesReturn.find({
      originalSaleId:
        saleId,
    })
      .sort({
        returnDate: -1,
        createdAt: -1,
      })
      .populate(
        "returnBranchId",
        "name code address"
      )
      .populate(
        "customerId",
        "customerCode name phone customerType"
      );

  return Promise.all(
    salesReturns.map(
      async (salesReturn) => {
        const items =
          await SalesReturnItem.find({
            salesReturnId:
              salesReturn._id,
          }).populate(
            "productId",
            "productCode name category unit sellingPrice"
          );

        return {
          ...salesReturn.toObject(),
          items,
        };
      }
    )
  );
};

/*
 * --------------------------------------------------
 * GET RETURNS BY CUSTOMER
 * --------------------------------------------------
 */

const getSalesReturnsByCustomer = async (
  customerId
) => {
  if (
    !mongoose.Types.ObjectId.isValid(
      customerId
    )
  ) {
    throw new Error(
      "Invalid customer ID."
    );
  }

  return SalesReturn.find({
    customerId,
  })
    .sort({
      returnDate: -1,
      createdAt: -1,
    })
    .populate(
      "originalSaleId",
      "invoiceNumber customerName customerPhone saleDate totalAmount"
    )
    .populate(
      "returnBranchId",
      "name code address"
    );
};

/*
 * --------------------------------------------------
 * GET RETURNABLE SALE
 * --------------------------------------------------
 *
 * Used by the UI before creating a return.
 *
 * Shows:
 * - original invoice
 * - returned quantities
 * - remaining quantities
 * - current invoice
 * - total paid
 * - outstanding
 * - excess payment
 */

const getReturnableSale = async (
  saleId
) => {
  if (
    !mongoose.Types.ObjectId.isValid(
      saleId
    )
  ) {
    throw new Error(
      "Invalid sale ID."
    );
  }

  const sale =
    await Sale.findById(
      saleId
    );

  if (!sale) {
    throw new Error(
      "Sale not found."
    );
  }

  const saleItems =
    await SaleItem.find({
      saleId:
        sale._id,
    }).populate(
      "productId",
      "productCode name category unit sellingPrice status"
    );

  const previousReturns =
    await SalesReturn.find({
      originalSaleId:
        sale._id,
    })
      .sort({
        returnDate: -1,
        createdAt: -1,
      })
      .populate(
        "returnBranchId",
        "name code address"
      )
      .populate(
        "customerId",
        "customerCode name phone customerType"
      );

  const previousReturnIds =
    previousReturns.map(
      (salesReturn) =>
        salesReturn._id
    );

  const previousReturnItems =
    previousReturnIds.length > 0
      ? await SalesReturnItem.find({
          salesReturnId: {
            $in:
              previousReturnIds,
          },
        })
      : [];

  const returnedQuantityMap =
    new Map();

  for (
    const returnItem of
    previousReturnItems
  ) {
    const originalSaleItemId =
      String(
        returnItem.originalSaleItemId
      );

    const existingQuantity =
      returnedQuantityMap.get(
        originalSaleItemId
      ) || 0;

    returnedQuantityMap.set(
      originalSaleItemId,
      existingQuantity +
        toNumber(
          returnItem.quantity
        )
    );
  }

  const items =
    saleItems.map(
      (saleItem) => {
        const originalQuantity =
          toNumber(
            saleItem.quantity
          );

        const alreadyReturnedQuantity =
          returnedQuantityMap.get(
            String(
              saleItem._id
            )
          ) || 0;

        const remainingReturnableQuantity =
          Math.max(
            0,
            roundMoney(
              originalQuantity -
                alreadyReturnedQuantity
            )
          );

        return {
          originalSaleItemId:
            saleItem._id,

          productId:
            saleItem.productId,

          originalQuantity,

          alreadyReturnedQuantity,

          remainingReturnableQuantity,

          unit:
            saleItem.unit,

          sellingPrice:
            toNumber(
              saleItem.sellingPrice
            ),

          lineTotal:
            toNumber(
              saleItem.lineTotal
            ),

          fullyReturned:
            remainingReturnableQuantity <=
            0,
        };
      }
    );

  const originalInvoiceTotal =
    roundMoney(
      toNumber(
        sale.totalAmount
      )
    );

  const totalReturnedAmount =
    roundMoney(
      previousReturnItems.reduce(
        (total, item) =>
          total +
          toNumber(
            item.lineTotal
          ),
        0
      )
    );

  const currentInvoiceTotal =
    Math.max(
      0,
      roundMoney(
        originalInvoiceTotal -
          totalReturnedAmount
      )
    );

  const payments =
    await Payment.find({
      saleId:
        sale._id,
    }).sort({
      paymentDate: 1,
      createdAt: 1,
    });

  const totalPaid =
    roundMoney(
      payments.reduce(
        (total, payment) =>
          total +
          toNumber(
            payment.amount
          ),
        0
      )
    );

  const calculatedOutstanding =
    roundMoney(
      currentInvoiceTotal -
        totalPaid
    );

  const currentOutstanding =
    Math.max(
      0,
      calculatedOutstanding
    );

  const excessAmount =
    calculatedOutstanding < 0
      ? roundMoney(
          Math.abs(
            calculatedOutstanding
          )
        )
      : 0;

  let customer = null;

  if (sale.customerId) {
    customer =
      await Customer.findById(
        sale.customerId
      ).select(
        "customerCode name customerType phone address creditLimit status"
      );
  }

  return {
    sale: {
      _id:
        sale._id,

      invoiceNumber:
        sale.invoiceNumber,

      customerId:
        sale.customerId ||
        null,

      customerName:
        sale.customerName ||
        customer?.name ||
        "Walk-in Customer",

      customerPhone:
        sale.customerPhone ||
        customer?.phone ||
        "",

      sellingBranchId:
        sale.sellingBranchId,

      fulfillmentBranchId:
        sale.fulfillmentBranchId,

      saleDate:
        sale.saleDate,

      paymentType:
        sale.paymentType,

      paymentStatus:
        sale.paymentStatus,
    },

    customer: customer
      ? {
          _id:
            customer._id,

          customerCode:
            customer.customerCode,

          name:
            customer.name,

          customerType:
            customer.customerType,

          phone:
            customer.phone,

          address:
            customer.address,

          creditLimit:
            customer.creditLimit,

          status:
            customer.status,
        }
      : {
          _id: null,

          customerCode:
            null,

          name:
            sale.customerName ||
            "Walk-in Customer",

          customerType:
            "walk_in",

          phone:
            sale.customerPhone ||
            "",

          address:
            "",
        },

    invoice: {
      invoiceNumber:
        sale.invoiceNumber,

      originalInvoiceTotal,

      totalReturnedAmount,

      currentInvoiceTotal,

      totalPaid,

      currentOutstanding,

      excessAmount,
    },

    items,

    payments,

    previousReturns,

    hasReturnableItems:
      items.some(
        (item) =>
          item.remainingReturnableQuantity >
          0
      ),
  };
};

module.exports = {
  createSalesReturn,
  getSalesReturns,
  getSalesReturnById,
  getSalesReturnsBySale,
  getSalesReturnsByCustomer,
  getReturnableSale,
};