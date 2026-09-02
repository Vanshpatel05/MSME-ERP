const mongoose = require("mongoose");

const StockTransfer = require("../models/stockTransfer.model");
const StockTransferItem = require("../models/stockTransferItem.model");

const {
  increaseStock,
  decreaseStock,
} = require("./inventory.service");

const createStockTransfer = async ({
  transferData,
  items,
  createdBy,
}) => {
  if (!items || items.length === 0) {
    throw new Error("Stock transfer must contain at least one item");
  }

  if (
    transferData.fromBranchId.toString() ===
    transferData.toBranchId.toString()
  ) {
    throw new Error("Source and destination branches cannot be the same");
  }

  const session = await mongoose.startSession();

  try {
    session.startTransaction();

    const stockTransfer = await StockTransfer.create(
      [
        {
          ...transferData,
          createdBy,
        },
      ],
      { session }
    );

    const createdStockTransfer = stockTransfer[0];

    const transferItems = [];

    for (const item of items) {
      const transferItem = await StockTransferItem.create(
        [
          {
            transferId: createdStockTransfer._id,
            productId: item.productId,
            quantity: item.quantity,
            unit: item.unit,
          },
        ],
        { session }
      );

      transferItems.push(transferItem[0]);

      await decreaseStock({
        productId: item.productId,
        branchId: createdStockTransfer.fromBranchId,
        quantity: item.quantity,
        unit: item.unit,
        createdBy,
        referenceType: "stock_transfer",
        referenceId: createdStockTransfer._id,
        description: `Stock transferred to branch ${createdStockTransfer.toBranchId}`,
        session,
      });

      await increaseStock({
        productId: item.productId,
        branchId: createdStockTransfer.toBranchId,
        quantity: item.quantity,
        unit: item.unit,
        createdBy,
        referenceType: "stock_transfer",
        referenceId: createdStockTransfer._id,
        description: `Stock received from branch ${createdStockTransfer.fromBranchId}`,
        session,
      });
    }

    await session.commitTransaction();

    return {
      stockTransfer: createdStockTransfer,
      transferItems,
    };
  } catch (error) {
    await session.abortTransaction();
    throw error;
  } finally {
    await session.endSession();
  }
};

module.exports = {
  createStockTransfer,
};