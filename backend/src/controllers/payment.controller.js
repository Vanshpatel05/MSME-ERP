const Payment = require("../models/payment.model");

const {
  createPayment,
} = require("../services/payment.service");

const getPayments = async (req, res) => {
  try {
    const payments = await Payment.find();

    res.status(200).json(payments);
  } catch (error) {
    res.status(500).json({
      message: "Failed to fetch payments",
      error: error.message,
    });
  }
};

const getPaymentById = async (req, res) => {
  try {
    const payment = await Payment.findById(req.params.id);

    if (!payment) {
      return res.status(404).json({
        message: "Payment not found",
      });
    }

    res.status(200).json(payment);
  } catch (error) {
    res.status(500).json({
      message: "Failed to fetch payment",
      error: error.message,
    });
  }
};

const getPaymentsByCustomer = async (req, res) => {
  try {
    const payments = await Payment.find({
      customerId: req.params.customerId,
    });

    res.status(200).json(payments);
  } catch (error) {
    res.status(500).json({
      message: "Failed to fetch customer payments",
      error: error.message,
    });
  }
};

const getPaymentsBySale = async (req, res) => {
  try {
    const payments = await Payment.find({
      saleId: req.params.saleId,
    });

    res.status(200).json(payments);
  } catch (error) {
    res.status(500).json({
      message: "Failed to fetch sale payments",
      error: error.message,
    });
  }
};

const createPaymentController = async (req, res) => {
  try {
    const payment = await createPayment({
      paymentData: req.body,
    });

    res.status(201).json({
      message: "Payment created successfully",
      payment,
    });
  } catch (error) {
    res.status(500).json({
      message: "Failed to create payment",
      error: error.message,
    });
  }
};

module.exports = {
  getPayments,
  getPaymentById,
  getPaymentsByCustomer,
  getPaymentsBySale,
  createPaymentController,
};