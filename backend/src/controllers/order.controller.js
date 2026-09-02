const Order = require("../models/order.model");

const {
  createOrder,
} = require("../services/order.service");

const getOrders = async (req, res) => {
  try {
    const orders = await Order.find();

    res.status(200).json(orders);
  } catch (error) {
    res.status(500).json({
      message: "Failed to fetch orders",
      error: error.message,
    });
  }
};

const getOrderById = async (req, res) => {
  try {
    const order = await Order.findById(req.params.id);

    if (!order) {
      return res.status(404).json({
        message: "Order not found",
      });
    }

    res.status(200).json(order);
  } catch (error) {
    res.status(500).json({
      message: "Failed to fetch order",
      error: error.message,
    });
  }
};

const getOrdersByCustomer = async (req, res) => {
  try {
    const orders = await Order.find({
      customerId: req.params.customerId,
    });

    res.status(200).json(orders);
  } catch (error) {
    res.status(500).json({
      message: "Failed to fetch customer orders",
      error: error.message,
    });
  }
};

const getOrdersByBranch = async (req, res) => {
  try {
    const orders = await Order.find({
      sellingBranchId: req.params.branchId,
    });

    res.status(200).json(orders);
  } catch (error) {
    res.status(500).json({
      message: "Failed to fetch branch orders",
      error: error.message,
    });
  }
};

const createOrderController = async (req, res) => {
  try {
    const {
      orderData,
      items,
    } = req.body;

    const createdBy = req.body.createdBy;

    if (!orderData || !items || items.length === 0) {
      return res.status(400).json({
        message: "orderData and items are required",
      });
    }

    const result = await createOrder({
      orderData,
      items,
      createdBy,
    });

    res.status(201).json({
      message: "Order created successfully",
      ...result,
    });
  } catch (error) {
    res.status(500).json({
      message: "Failed to create order",
      error: error.message,
    });
  }
};

module.exports = {
  getOrders,
  getOrderById,
  getOrdersByCustomer,
  getOrdersByBranch,
  createOrderController,
};