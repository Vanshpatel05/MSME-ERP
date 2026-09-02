const mongoose = require("mongoose");

const orderItemSchema = new mongoose.Schema(
  {
    orderId: {
      type: mongoose.Schema.Types.ObjectId,
      required: true,
      ref: "Order",
    },

    productId: {
      type: mongoose.Schema.Types.ObjectId,
      required: true,
      ref: "Product",
    },

    quantity: {
      type: mongoose.Schema.Types.Decimal128,
      required: true,
    },

    unitPrice: {
      type: mongoose.Schema.Types.Decimal128,
      required: true,
    },

    discount: {
      type: mongoose.Schema.Types.Decimal128,
      required: true,
      default: 0,
    },

    taxAmount: {
      type: mongoose.Schema.Types.Decimal128,
      required: true,
      default: 0,
    },

    lineTotal: {
      type: mongoose.Schema.Types.Decimal128,
      required: true,
    },
  },
  {
    timestamps: false,
    collection: "order_items",
  }
);

const OrderItem = mongoose.model("OrderItem", orderItemSchema);

module.exports = OrderItem;