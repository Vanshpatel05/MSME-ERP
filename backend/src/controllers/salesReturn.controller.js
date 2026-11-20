const mongoose = require("mongoose");

const salesReturnService = require("../services/salesReturn.service");

// --------------------------------------------------
// Helpers
// --------------------------------------------------

const isValidObjectId = (value) => {
  return mongoose.Types.ObjectId.isValid(value);
};

// --------------------------------------------------
// Create Sales Return
// --------------------------------------------------

const createSalesReturn = async (req, res, next) => {
  try {
    // The user creating the return must come
    // from the authenticated JWT.
    if (!req.user || !req.user.userId) {
      return res.status(401).json({
        success: false,
        message: "Authenticated user information is missing",
      });
    }

    const salesReturn =
      await salesReturnService.createSalesReturn({
        ...req.body,

        // Never trust createdBy from the client.
        createdBy: req.user.userId,
      });

    return res.status(201).json({
      success: true,
      message: "Sales return created successfully",
      data: salesReturn,
    });
  } catch (error) {
    console.error("Create sales return error:", error);
    return res.status(error.statusCode || 400).json({
      success: false,
      message: error.message || "Failed to process sales return",
    });
  }
};

// --------------------------------------------------
// Get All Sales Returns
// --------------------------------------------------

const getSalesReturns = async (req, res, next) => {
  try {
    const salesReturns =
      await salesReturnService.getSalesReturns();

    return res.status(200).json({
      success: true,
      data: salesReturns,
    });
  } catch (error) {
    next(error);
  }
};

// --------------------------------------------------
// Get Sales Return By ID
// --------------------------------------------------

const getSalesReturnById = async (req, res, next) => {
  try {
    const returnId = req.params.id;

    if (!isValidObjectId(returnId)) {
      return res.status(400).json({
        success: false,
        message: "Invalid sales return ID",
      });
    }

    const salesReturn =
      await salesReturnService.getSalesReturnById(
        returnId
      );

    return res.status(200).json({
      success: true,
      data: salesReturn,
    });
  } catch (error) {
    next(error);
  }
};

// --------------------------------------------------
// Get Sales Returns By Sale
// --------------------------------------------------

const getSalesReturnsBySale = async (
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

    const salesReturns =
      await salesReturnService.getSalesReturnsBySale(
        saleId
      );

    return res.status(200).json({
      success: true,
      data: salesReturns,
    });
  } catch (error) {
    next(error);
  }
};

// --------------------------------------------------
// Get Sales Returns By Customer
// --------------------------------------------------

const getSalesReturnsByCustomer = async (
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

    const salesReturns =
      await salesReturnService.getSalesReturnsByCustomer(
        customerId
      );

    return res.status(200).json({
      success: true,
      data: salesReturns,
    });
  } catch (error) {
    next(error);
  }
};

// --------------------------------------------------
// Get Returnable Sale
// --------------------------------------------------

const getReturnableSale = async (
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

    const sale =
      await salesReturnService.getReturnableSale(
        saleId
      );

    return res.status(200).json({
      success: true,
      data: sale,
    });
  } catch (error) {
    next(error);
  }
};

// --------------------------------------------------
// Exports
// --------------------------------------------------

module.exports = {
  createSalesReturn,
  getSalesReturns,
  getSalesReturnById,
  getSalesReturnsBySale,
  getSalesReturnsByCustomer,
  getReturnableSale,
};