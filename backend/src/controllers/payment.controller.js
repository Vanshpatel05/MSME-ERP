const mongoose = require("mongoose");

const Payment = require("../models/payment.model");

const {
  receivePayment,
  getPaymentsByCustomer,
  getPaymentsBySale,
} = require("../services/payment.service");

// --------------------------------------------------
// Helpers
// --------------------------------------------------

const isValidObjectId = (value) => {
  return mongoose.Types.ObjectId.isValid(value);
};

const isClientError = (message) => {
  const clientErrorMessages = [
    "required",
    "invalid",
    "not found",
    "must be",
    "cannot",
    "already exists",
    "not allowed",
    "insufficient",
  ];

  return clientErrorMessages.some(
    (text) =>
      message &&
      message
        .toLowerCase()
        .includes(text.toLowerCase())
  );
};

// --------------------------------------------------
// Get All Payments
// --------------------------------------------------

const getPayments = async (req, res) => {
  try {
    const payments =
      await Payment.find()
        .sort({
          paymentDate: -1,
          createdAt: -1,
        });

    res.status(200).json(payments);
  } catch (error) {
    res.status(500).json({
      message: "Failed to fetch payments",
      error: error.message,
    });
  }
};

// --------------------------------------------------
// Get Payment By ID
// --------------------------------------------------

const getPaymentById = async (
  req,
  res
) => {
  try {
    const paymentId =
      req.params.id;

    if (
      !isValidObjectId(paymentId)
    ) {
      return res.status(400).json({
        message: "Invalid payment ID",
      });
    }

    const payment =
      await Payment.findById(
        paymentId
      );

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

// --------------------------------------------------
// Get Payments By Customer
// --------------------------------------------------

const getPaymentsByCustomerController =
  async (req, res) => {
    try {
      const customerId =
        req.params.customerId;

      if (
        !isValidObjectId(
          customerId
        )
      ) {
        return res.status(400).json({
          message:
            "Invalid customer ID",
        });
      }

      const payments =
        await getPaymentsByCustomer(
          customerId
        );

      res.status(200).json(
        payments
      );
    } catch (error) {
      if (
        isClientError(
          error.message
        )
      ) {
        return res.status(400).json({
          message:
            error.message,
        });
      }

      res.status(500).json({
        message:
          "Failed to fetch customer payments",
        error: error.message,
      });
    }
  };

// --------------------------------------------------
// Get Payments By Sale
// --------------------------------------------------

const getPaymentsBySaleController =
  async (req, res) => {
    try {
      const saleId =
        req.params.saleId;

      if (
        !isValidObjectId(
          saleId
        )
      ) {
        return res.status(400).json({
          message:
            "Invalid sale ID",
        });
      }

      const payments =
        await getPaymentsBySale(
          saleId
        );

      res.status(200).json(
        payments
      );
    } catch (error) {
      if (
        isClientError(
          error.message
        )
      ) {
        return res.status(400).json({
          message:
            error.message,
        });
      }

      res.status(500).json({
        message:
          "Failed to fetch sale payments",
        error: error.message,
      });
    }
  };

// --------------------------------------------------
// Receive Payment
// --------------------------------------------------
//
// IMPORTANT:
//
// receivedBy is taken from the authenticated
// JWT user, NOT from req.body.
//
// branchId remains supplied by the request because
// it represents the branch that ACTUALLY received
// the money.
//
// This allows:
//
// Sale at DCD-01
// Payment received at DCD-02
//
// which is part of our agreed business design.
// --------------------------------------------------

const receivePaymentController =
  async (req, res) => {
    try {
      const {
        saleId,
        amount,
        paymentMode,
        paymentDate,
        branchId,
        referenceNumber,
        notes,
      } = req.body;

      // ----------------------------------------------
      // Authenticated user
      // ----------------------------------------------

      if (
        !req.user ||
        !req.user.userId
      ) {
        return res.status(401).json({
          message:
            "Authenticated user information is missing",
        });
      }

      const receivedBy =
        req.user.userId;

      // ----------------------------------------------
      // Basic validation
      // ----------------------------------------------

      if (
        !saleId ||
        !amount ||
        !paymentMode ||
        !branchId
      ) {
        return res.status(400).json({
          message:
            "saleId, amount, paymentMode and branchId are required",
        });
      }

      if (
        !isValidObjectId(
          saleId
        )
      ) {
        return res.status(400).json({
          message:
            "Invalid sale ID",
        });
      }

      if (
        !isValidObjectId(
          branchId
        )
      ) {
        return res.status(400).json({
          message:
            "Invalid branch ID",
        });
      }

      // ----------------------------------------------
      // Receive payment
      // ----------------------------------------------

      const result =
        await receivePayment({
          saleId,
          amount,
          paymentMode,
          paymentDate,
          branchId,
          receivedBy,
          referenceNumber,
          notes,
        });

      res.status(201).json({
        message:
          "Payment received successfully",
        ...result,
      });
    } catch (error) {
      if (
        isClientError(
          error.message
        )
      ) {
        return res.status(400).json({
          message:
            error.message,
        });
      }

      res.status(500).json({
        message:
          "Failed to receive payment",
        error: error.message,
      });
    }
  };

module.exports = {
  getPayments,
  getPaymentById,
  getPaymentsByCustomerController,
  getPaymentsBySaleController,
  receivePaymentController,
};