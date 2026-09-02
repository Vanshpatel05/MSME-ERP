const mongoose = require("mongoose");

const Purchase = require("../models/purchase.model");
const PurchaseItem = require("../models/purchaseItem.model");
const StockReceipt = require("../models/stockReceipt.model");
const StockReceiptItem = require("../models/stockReceiptItem.model");

const { increaseStock } = require("./inventory.service");

const createPurchase = async ({
  purchaseData,
  items,
  createdBy,
}) => {
  const session = await mongoose.startSession();

  try {
    session.startTransaction();

    const purchase = await Purchase.create(
      [
        {
          ...purchaseData,
          createdBy,
        },
      ],
      { session }
    );

    const createdPurchase = purchase[0];

    const purchaseItems = [];

    for (const item of items) {
      const purchaseItem = await PurchaseItem.create(
        [
          {
            purchaseId: createdPurchase._id,
            productId: item.productId,
            quantity: item.quantity,
            unit: item.unit,
            purchasePrice: item.purchasePrice,
            lineTotal: item.lineTotal,
          },
        ],
        { session }
      );

      purchaseItems.push(purchaseItem[0]);
    }

    const stockReceipt = await StockReceipt.create(
      [
        {
          purchaseId: createdPurchase._id,
          branchId: createdPurchase.branchId,
          receiptDate: createdPurchase.purchaseDate,
          status: "received",
          receivedBy: createdBy,
        },
      ],
      { session }
    );

    const createdStockReceipt = stockReceipt[0];

    const stockReceiptItems = [];

    for (const item of items) {
      const stockReceiptItem = await StockReceiptItem.create(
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

      stockReceiptItems.push(stockReceiptItem[0]);

      await increaseStock({
        productId: item.productId,
        branchId: createdPurchase.branchId,
        quantity: item.quantity,
        unit: item.unit,
        createdBy,
        referenceType: "purchase",
        referenceId: createdPurchase._id,
        description: `Stock received from purchase ${createdPurchase.invoiceNumber}`,
        session,
      });
    }

    await session.commitTransaction();

    return {
      purchase: createdPurchase,
      purchaseItems,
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
  createPurchase,
};