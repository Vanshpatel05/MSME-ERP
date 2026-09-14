const mongoose = require("mongoose");

const OrderItem = require("../models/orderItem.model");

// --------------------------------------------------
// GET ALL ORDER ITEMS
// --------------------------------------------------

const getOrderItems = async (req, res) => {
  try {
    const items = await OrderItem.find().sort({
      _id: 1,
    });

    res.status(200).json(items);
  } catch (error) {
    res.status(500).json({
      message: "Failed to fetch order items",
      error: error.message,
    });
  }
};

// --------------------------------------------------
// GET ORDER ITEM BY ID
// --------------------------------------------------

const getOrderItemById = async (req, res) => {
  try {
    if (!mongoose.Types.ObjectId.isValid(req.params.id)) {
      return res.status(400).json({
        message: "Invalid order item ID",
      });
    }

    const item = await OrderItem.findById(
      req.params.id
    );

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

// --------------------------------------------------
// GET ORDER ITEMS BY ORDER
// --------------------------------------------------

const getOrderItemsByOrder = async (req, res) => {
  try {
    if (
      !mongoose.Types.ObjectId.isValid(
        req.params.orderId
      )
    ) {
      return res.status(400).json({
        message: "Invalid order ID",
      });
    }

    const items = await OrderItem.find({
      orderId: req.params.orderId,
    }).sort({
      _id: 1,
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