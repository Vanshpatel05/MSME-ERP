const mongoose = require("mongoose");

const Payment = require("../models/payment.model");

const {
  receivePayment,
  receiveCustomerPayment,
  getPaymentsByCustomer,
  getPaymentsBySale,
} = require("../services/payment.service");

// --------------------------------------------------
// Helpers
// --------------------------------------------------

const isValidObjectId = (value) => {
  return mongoose.Types.ObjectId.isValid(value);
};

// --------------------------------------------------
// Get All Payments
// --------------------------------------------------

const getPayments = async (req, res, next) => {
  try {
    const payments = await Payment.find().sort({
      paymentDate: -1,
      createdAt: -1,
    });

    return res.status(200).json({
      success: true,
      data: payments,
    });
  } catch (error) {
    next(error);
  }
};

// --------------------------------------------------
// Get Payment By ID
// --------------------------------------------------

const getPaymentById = async (req, res, next) => {
  try {
    const paymentId = req.params.id;

    if (!isValidObjectId(paymentId)) {
      return res.status(400).json({
        success: false,
        message: "Invalid payment ID",
      });
    }

    const payment = await Payment.findById(paymentId);

    if (!payment) {
      return res.status(404).json({
        success: false,
        message: "Payment not found",
      });
    }

    return res.status(200).json({
      success: true,
      data: payment,
    });
  } catch (error) {
    next(error);
  }
};

// --------------------------------------------------
// Get Payments By Customer
// --------------------------------------------------

const getPaymentsByCustomerController = async (
  req,
  res,
  next
) => {
  try {
    const customerId = req.params.customerId;

    if (!isValidObjectId(customerId)) {
      return res.status(400).json({
        success: false,
        message: "Invalid customer ID",
      });
    }

    const payments = await getPaymentsByCustomer(customerId);

    return res.status(200).json({
      success: true,
      data: payments,
    });
  } catch (error) {
    next(error);
  }
};

// --------------------------------------------------
// Get Payments By Sale
// --------------------------------------------------

const getPaymentsBySaleController = async (
  req,
  res,
  next
) => {
  try {
    const saleId = req.params.saleId;

    if (!isValidObjectId(saleId)) {
      return res.status(400).json({
        success: false,
        message: "Invalid sale ID",
      });
    }

    const payments = await getPaymentsBySale(saleId);

    return res.status(200).json({
      success: true,
      data: payments,
    });
  } catch (error) {
    next(error);
  }
};

// --------------------------------------------------
// Receive Payment
// --------------------------------------------------
//
// IMPORTANT:
//
// receivedBy comes from the authenticated JWT user.
//
// branchId comes from the request because it represents
// the branch that ACTUALLY received the money.
//
// Example:
//
// Sale at DCD-01
// Payment received at DCD-02
//
// This is allowed by our business design.
// --------------------------------------------------

const receivePaymentController = async (
  req,
  res,
  next
) => {
  try {
    const {
      customerId,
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

    if (!req.user || !req.user.userId) {
      return res.status(401).json({
        success: false,
        message: "Authenticated user information is missing",
      });
    }

    const receivedBy = req.user.userId;

    // ----------------------------------------------
    // Basic validation
    // ----------------------------------------------

    if (
      amount === undefined ||
      amount === null ||
      !paymentMode ||
      !branchId
    ) {
      return res.status(400).json({
        success: false,
        message:
          "amount, paymentMode and branchId are required",
      });
    }

    if (!isValidObjectId(branchId)) {
      return res.status(400).json({
        success: false,
        message: "Invalid branch ID",
      });
    }

    // ----------------------------------------------
    // If saleId is provided -> receive against sale
    // ----------------------------------------------

    if (saleId) {
      if (!isValidObjectId(saleId)) {
        return res.status(400).json({
          success: false,
          message: "Invalid sale ID",
        });
      }

      const result = await receivePayment({
        saleId,
        amount,
        paymentMode,
        paymentDate,
        branchId,
        receivedBy,
        referenceNumber,
        notes,
      });

      return res.status(201).json({
        success: true,
        message: "Payment received successfully",
        data: result,
      });
    }

    // ----------------------------------------------
    // If customerId is provided -> receive customer payment
    // ----------------------------------------------

    if (customerId) {
      if (!isValidObjectId(customerId)) {
        return res.status(400).json({
          success: false,
          message: "Invalid customer ID",
        });
      }

      const result = await receiveCustomerPayment({
        customerId,
        amount,
        paymentMode,
        paymentDate,
        branchId,
        receivedBy,
        referenceNumber,
        notes,
      });

      return res.status(201).json({
        success: true,
        message: "Customer payment received successfully",
        data: result,
      });
    }

    return res.status(400).json({
      success: false,
      message: "Either saleId or customerId is required",
    });
  } catch (error) {
    next(error);
  }
};

const createPaymentController = async (req, res, next) => {
  try {
    const {
      customerId,
      saleId,
      amount,
      paymentMode,
      paymentDate,
      branchId,
      referenceNumber,
      notes,
    } = req.body;

    if (!req.user || !req.user.userId) {
      return res.status(401).json({
        success: false,
        message: "Authenticated user information is missing",
      });
    }

    const receivedBy = req.user.userId;

    if (!amount || Number(amount) <= 0) {
      return res.status(400).json({
        success: false,
        message: "Valid amount is required",
      });
    }

    if (!branchId || !isValidObjectId(branchId)) {
      return res.status(400).json({
        success: false,
        message: "Valid branch ID is required",
      });
    }

    // If saleId is present, receive payment against the sale
    if (saleId && isValidObjectId(saleId)) {
      const result = await receivePayment({
        saleId,
        amount,
        paymentMode,
        paymentDate,
        branchId,
        receivedBy,
        referenceNumber,
        notes,
      });

      return res.status(201).json({
        success: true,
        message: "Payment received against sale successfully",
        data: result,
      });
    }

    // Otherwise, receive payment against the customer account (advance / ledger payment)
    if (!customerId || !isValidObjectId(customerId)) {
      return res.status(400).json({
        success: false,
        message: "Either valid saleId or customerId is required",
      });
    }

    const result = await receiveCustomerPayment({
      customerId,
      amount,
      paymentMode,
      paymentDate,
      branchId,
      receivedBy,
      referenceNumber,
      notes,
    });

    return res.status(201).json({
      success: true,
      message: "Customer payment received successfully",
      data: result,
    });
  } catch (error) {
    next(error);
  }
};

// --------------------------------------------------
// Exports
// --------------------------------------------------

module.exports = {
  getPayments,
  getPaymentById,
  getPaymentsByCustomerController,
  getPaymentsBySaleController,
  receivePaymentController,
  createPaymentController,
};