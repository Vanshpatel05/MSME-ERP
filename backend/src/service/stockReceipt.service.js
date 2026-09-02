const mongoose = require("mongoose");

const StockReceipt = require("../models/stockReceipt.model");
const StockReceiptItem = require("../models/stockReceiptItem.model");

const createStockReceipt = async ({
  receiptData,
  items,
}) => {
  if (!items || items.length === 0) {
    throw new Error("Stock receipt must contain at least one item");
  }

  const session = await mongoose.startSession();

  try {
    session.startTransaction();

    const stockReceipt = await StockReceipt.create(
      [
        receiptData,
      ],
      { session }
    );

    const createdStockReceipt = stockReceipt[0];

    const stockReceiptItems = [];

    for (const item of items) {
      const receiptItem = await StockReceiptItem.create(
        [
          {
            stockReceiptId: createdStockReceipt._id,
            productId: item.productId,
            quantity: item.quantity,
            unit: item.unit,
          },
        ],
        { session }
      );

      stockReceiptItems.push(receiptItem[0]);
    }

    await session.commitTransaction();

    return {
      stockReceipt: createdStockReceipt,
      stockReceiptItems,
    };
  } catch (error) {
    await session.abortTransaction();
    throw error;
  } finally {
    await session.endSession();
  }
};

module.exports = {
  createStockReceipt,
};