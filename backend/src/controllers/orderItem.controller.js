const OrderItem = require("../models/orderItem.model");

const getOrderItems = async (req, res) => {
  try {
    const items = await OrderItem.find();
    res.status(200).json(items);
  } catch (error) {
    res.status(500).json({
      message: "Failed to fetch order items",
      error: error.message,
    });
  }
};

const getOrderItemById = async (req, res) => {
  try {
    const item = await OrderItem.findById(req.params.id);

    if (!item) {
      return res.status(404).json({
        message: "Order item not found",
      });
    }

    res.status(200).json(item);
  } catch (error) {
    res.status(500).json({
      message: "Failed to fetch order item",
      error: error.message,
    });
  }
};

const getOrderItemsByOrder = async (req, res) => {
  try {
    const items = await OrderItem.find({
      orderId: req.params.orderId,
    });

    res.status(200).json(items);
  } catch (error) {
    res.status(500).json({
      message: "Failed to fetch order items",
      error: error.message,
    });
  }
};

module.exports = {
  getOrderItems,
  getOrderItemById,
  getOrderItemsByOrder,
};