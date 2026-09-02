const mongoose = require("mongoose");

const Sale = require("../models/sale.model");
const SaleItem = require("../models/saleItem.model");

const { decreaseStock } = require("./inventory.service");
const { createPayment } = require("./payment.service");
const { createLedgerEntry } = require("./customerLedger.service");
const {
  getOrCreateDailyBook,
} = require("./dailyBook.service");

const createSale = async ({
  saleData,
  items,
  paymentData,
  createdBy,
}) => {
  if (!items || items.length === 0) {
    throw new Error("Sale must contain at least one item");
  }

  const session = await mongoose.startSession();

  try {
    session.startTransaction();

    const sale = await Sale.create(
      [
        {
          ...saleData,
          createdBy,
        },
      ],
      { session }
    );

    const createdSale = sale[0];

    const saleItems = [];

    for (const item of items) {
      const saleItem = await SaleItem.create(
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

      saleItems.push(saleItem[0]);

      await decreaseStock({
        productId: item.productId,
        branchId: createdSale.fulfillmentBranchId,
        quantity: item.quantity,
        unit: item.unit,
        createdBy,
        referenceType: "sale",
        referenceId: createdSale._id,
        description: `Stock sold through sale ${createdSale.saleNumber}`,
        session,
      });
    }

    let payment = null;

    if (paymentData) {
      payment = await createPayment({
        paymentData: {
          ...paymentData,
          saleId: createdSale._id,
          customerId: createdSale.customerId,
          branchId: createdSale.sellingBranchId,
          receivedBy: createdBy,
        },
        session,
      });
    }

    if (createdSale.customerId) {
      if (createdSale.paymentType === "credit") {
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
      }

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

    const dailyBook = await getOrCreateDailyBook({
      branchId: createdSale.sellingBranchId,
      bookDate: createdSale.saleDate,
      session,
    });

    const saleAmount = Number(
      createdSale.totalAmount.toString()
    );

    const paymentAmount = paymentData
      ? Number(paymentData.amount)
      : 0;

    if (createdSale.paymentType === "cash") {
      dailyBook.cashSales =
        Number(dailyBook.cashSales.toString()) +
        saleAmount;
    }

    if (createdSale.paymentType === "credit") {
      dailyBook.creditSales =
        Number(dailyBook.creditSales.toString()) +
        saleAmount;
    }

    if (paymentData) {
      if (paymentData.paymentMode === "cash") {
        dailyBook.cashReceived =
          Number(dailyBook.cashReceived.toString()) +
          paymentAmount;
      }

      if (paymentData.paymentMode === "upi") {
        dailyBook.upiReceived =
          Number(dailyBook.upiReceived.toString()) +
          paymentAmount;
      }

      if (paymentData.paymentMode === "bank") {
        dailyBook.bankReceived =
          Number(dailyBook.bankReceived.toString()) +
          paymentAmount;
      }

      if (paymentData.paymentMode === "other") {
        dailyBook.otherReceived =
          Number(dailyBook.otherReceived.toString()) +
          paymentAmount;
      }
    }

    dailyBook.totalSales =
      Number(dailyBook.totalSales.toString()) +
      saleAmount;

    dailyBook.totalCollections =
      Number(dailyBook.totalCollections.toString()) +
      paymentAmount;

    dailyBook.updatedAt = new Date();

    await dailyBook.save({ session });

    await session.commitTransaction();

    return {
      sale: createdSale,
      saleItems,
      payment,
      dailyBook,
    };
  } catch (error) {
    await session.abortTransaction();
    throw error;
  } finally {
    await session.endSession();
  }
};

module.exports = {
  createSale,
};