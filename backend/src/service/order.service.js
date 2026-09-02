const mongoose = require("mongoose");

const Order = require("../models/order.model");
const OrderItem = require("../models/orderItem.model");

const createOrder = async ({
  orderData,
  items,
  createdBy,
}) => {
  if (!items || items.length === 0) {
    throw new Error("Order must contain at least one item");
  }

  const session = await mongoose.startSession();

  try {
    session.startTransaction();

    const order = await Order.create(
      [
        {
          ...orderData,
          createdBy,
        },
      ],
      { session }
    );

    const createdOrder = order[0];

    const orderItems = [];

    for (const item of items) {
      const orderItem = await OrderItem.create(
        [
          {
            orderId: createdOrder._id,
            productId: item.productId,
            quantity: item.quantity,
            unitPrice: item.unitPrice,
            discount: item.discount,
            taxAmount: item.taxAmount,
            lineTotal: item.lineTotal,
          },
        ],
        { session }
      );

      orderItems.push(orderItem[0]);
    }

    await session.commitTransaction();

    return {
      order: createdOrder,
      orderItems,
    };
  } catch (error) {
    await session.abortTransaction();
    throw error;
  } finally {
    await session.endSession();
  }
};

module.exports = {
  createOrder,
};