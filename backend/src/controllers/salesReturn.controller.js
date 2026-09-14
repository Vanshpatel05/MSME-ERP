const mongoose = require("mongoose");

const salesReturnService = require("../services/salesReturn.service");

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
    "exceed",
    "return",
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
// Create Sales Return
// --------------------------------------------------

const createSalesReturn = async (req, res) => {
  try {
    // The user creating the return must come
    // from the authenticated JWT.
    if (
      !req.user ||
      !req.user.userId
    ) {
      return res.status(401).json({
        success: false,
        message:
          "Authenticated user information is missing",
      });
    }

    const salesReturn =
      await salesReturnService.createSalesReturn({
        ...req.body,

        // Never trust createdBy from the client.
        createdBy: req.user.userId,
      });

    res.status(201).json({
      success: true,
      message:
        "Sales return created successfully",
      data: salesReturn,
    });
  } catch (error) {
    if (
      isClientError(
        error.message
      )
    ) {
      return res.status(400).json({
        success: false,
        message: error.message,
      });
    }

    res.status(500).json({
      success: false,
      message:
        "Failed to create sales return",
      error: error.message,
    });
  }
};

// --------------------------------------------------
// Get All Sales Returns
// --------------------------------------------------

const getSalesReturns = async (req, res) => {
  try {
    const salesReturns =
      await salesReturnService.getSalesReturns();

    res.status(200).json({
      success: true,
      data: salesReturns,
    });
  } catch (error) {
    res.status(500).json({
      success: false,
      message:
        "Failed to fetch sales returns",
      error: error.message,
    });
  }
};

// --------------------------------------------------
// Get Sales Return By ID
// --------------------------------------------------

const getSalesReturnById = async (req, res) => {
  try {
    const returnId =
      req.params.id;

    if (
      !isValidObjectId(
        returnId
      )
    ) {
      return res.status(400).json({
        success: false,
        message:
          "Invalid sales return ID",
      });
    }

    const salesReturn =
      await salesReturnService.getSalesReturnById(
        returnId
      );

    res.status(200).json({
      success: true,
      data: salesReturn,
    });
  } catch (error) {
    if (
      isClientError(
        error.message
      )
    ) {
      return res.status(404).json({
        success: false,
        message: error.message,
      });
    }

    res.status(500).json({
      success: false,
      message:
        "Failed to fetch sales return",
      error: error.message,
    });
  }
};

// --------------------------------------------------
// Get Sales Returns By Sale
// --------------------------------------------------

const getSalesReturnsBySale = async (
  req,
  res
) => {
  try {
    const saleId =
      req.params.saleId;

    if (
      !isValidObjectId(
        saleId
      )
    ) {
      return res.status(400).json({
        success: false,
        message:
          "Invalid sale ID",
      });
    }

    const salesReturns =
      await salesReturnService.getSalesReturnsBySale(
        saleId
      );

    res.status(200).json({
      success: true,
      data: salesReturns,
    });
  } catch (error) {
    if (
      isClientError(
        error.message
      )
    ) {
      return res.status(400).json({
        success: false,
        message: error.message,
      });
    }

    res.status(500).json({
      success: false,
      message:
        "Failed to fetch sales returns for sale",
      error: error.message,
    });
  }
};

// --------------------------------------------------
// Get Sales Returns By Customer
// --------------------------------------------------

const getSalesReturnsByCustomer =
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
          success: false,
          message:
            "Invalid customer ID",
        });
      }

      const salesReturns =
        await salesReturnService.getSalesReturnsByCustomer(
          customerId
        );

      res.status(200).json({
        success: true,
        data: salesReturns,
      });
    } catch (error) {
      if (
        isClientError(
          error.message
        )
      ) {
        return res.status(400).json({
          success: false,
          message: error.message,
        });
      }

      res.status(500).json({
        success: false,
        message:
          "Failed to fetch customer sales returns",
        error: error.message,
      });
    }
  };

// --------------------------------------------------
// Get Returnable Sale
// --------------------------------------------------

const getReturnableSale = async (
  req,
  res
) => {
  try {
    const saleId =
      req.params.saleId;

    if (
      !isValidObjectId(
        saleId
      )
    ) {
      return res.status(400).json({
        success: false,
        message:
          "Invalid sale ID",
      });
    }

    const sale =
      await salesReturnService.getReturnableSale(
        saleId
      );

    res.status(200).json({
      success: true,
      data: sale,
    });
  } catch (error) {
    if (
      isClientError(
        error.message
      )
    ) {
      return res.status(404).json({
        success: false,
        message: error.message,
      });
    }

    res.status(500).json({
      success: false,
      message:
        "Failed to fetch returnable sale",
      error: error.message,
    });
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