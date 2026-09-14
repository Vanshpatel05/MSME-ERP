const mongoose = require("mongoose");

const Sale = require("../models/sale.model");

const {
  createSale,
} = require("../services/sale.service");

// --------------------------------------------------
// Helpers
// --------------------------------------------------

const isValidObjectId = (value) => {
  return mongoose.Types.ObjectId.isValid(value);
};

// --------------------------------------------------
// Get All Sales
// --------------------------------------------------

const getSales = async (req, res) => {
  try {
    const sales = await Sale.find()
      .sort({
        saleDate: -1,
        createdAt: -1,
      });

    res.status(200).json(sales);
  } catch (error) {
    res.status(500).json({
      message: "Failed to fetch sales",
      error: error.message,
    });
  }
};

// --------------------------------------------------
// Get Sale By ID
// --------------------------------------------------

const getSaleById = async (req, res) => {
  try {
    const saleId = req.params.id;

    if (!isValidObjectId(saleId)) {
      return res.status(400).json({
        message: "Invalid sale ID",
      });
    }

    const sale = await Sale.findById(saleId);

    if (!sale) {
      return res.status(404).json({
        message: "Sale not found",
      });
    }

    res.status(200).json(sale);
  } catch (error) {
    res.status(500).json({
      message: "Failed to fetch sale",
      error: error.message,
    });
  }
};

// --------------------------------------------------
// Get Sales By Customer
// --------------------------------------------------

const getSalesByCustomer = async (req, res) => {
  try {
    const customerId = req.params.customerId;

    if (!isValidObjectId(customerId)) {
      return res.status(400).json({
        message: "Invalid customer ID",
      });
    }

    const sales = await Sale.find({
      customerId,
    }).sort({
      saleDate: -1,
      createdAt: -1,
    });

    res.status(200).json(sales);
  } catch (error) {
    res.status(500).json({
      message: "Failed to fetch customer sales",
      error: error.message,
    });
  }
};

// --------------------------------------------------
// Get Sales By Selling Branch
// --------------------------------------------------

const getSalesByBranch = async (req, res) => {
  try {
    const branchId = req.params.branchId;

    if (!isValidObjectId(branchId)) {
      return res.status(400).json({
        message: "Invalid branch ID",
      });
    }

    const sales = await Sale.find({
      sellingBranchId: branchId,
    }).sort({
      saleDate: -1,
      createdAt: -1,
    });

    res.status(200).json(sales);
  } catch (error) {
    res.status(500).json({
      message: "Failed to fetch branch sales",
      error: error.message,
    });
  }
};

// --------------------------------------------------
// Search Sales
// --------------------------------------------------
//
// Used by the Return Stock workflow.
//
// Searches by:
// - invoice number
// - customer name
// - customer phone
//
// Walk-in sales are included because customerName
// and customerPhone are stored directly on Sale.
// --------------------------------------------------

const searchSales = async (req, res) => {
  try {
    const query = req.query.q;

    if (
      !query ||
      !String(query).trim()
    ) {
      return res.status(400).json({
        success: false,
        message: "Search query is required",
      });
    }

    const searchText =
      String(query).trim();

    // Escape regex special characters
    // so user input is treated as plain text.
    const escapedSearchText =
      searchText.replace(
        /[.*+?^${}()|[\]\\]/g,
        "\\$&"
      );

    const searchRegex =
      new RegExp(
        escapedSearchText,
        "i"
      );

    const sales =
      await Sale.find({
        $or: [
          {
            invoiceNumber:
              searchRegex,
          },
          {
            customerName:
              searchRegex,
          },
          {
            customerPhone:
              searchRegex,
          },
        ],
      })
        .sort({
          saleDate: -1,
          createdAt: -1,
        })
        .select(
          "_id invoiceNumber customerId customerName customerPhone sellingBranchId fulfillmentBranchId saleDate totalAmount paymentType paymentStatus invoiceRequired siteId"
        );

    res.status(200).json({
      success: true,
      data: sales,
    });
  } catch (error) {
    res.status(500).json({
      success: false,
      message: "Failed to search sales",
      error: error.message,
    });
  }
};

// --------------------------------------------------
// Create Sale
// --------------------------------------------------

const createSaleController = async (
  req,
  res
) => {
  try {
    const {
      saleData,
      items,
      paymentData,
    } = req.body;

    // ----------------------------------------------
    // Authentication
    // ----------------------------------------------
    //
    // createdBy MUST come from the authenticated
    // JWT, not from the request body.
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

    const createdBy =
      req.user.userId;

    // ----------------------------------------------
    // Basic request validation
    // ----------------------------------------------

    if (
      !saleData ||
      !Array.isArray(items) ||
      items.length === 0
    ) {
      return res.status(400).json({
        message:
          "saleData and at least one item are required",
      });
    }

    // ----------------------------------------------
    // Create complete sale
    // ----------------------------------------------

    const result =
      await createSale({
        saleData,
        items,
        paymentData,
        createdBy,
      });

    res.status(201).json({
      message:
        "Sale created successfully",
      ...result,
    });
  } catch (error) {
    // ----------------------------------------------
    // Business / validation errors
    // ----------------------------------------------

    const clientErrorMessages = [
      "required",
      "Invalid",
      "not found",
      "must be",
      "cannot",
      "already exists",
      "not allowed",
    ];

    const isClientError =
      clientErrorMessages.some(
        (text) =>
          error.message &&
          error.message
            .toLowerCase()
            .includes(
              text.toLowerCase()
            )
      );

    if (isClientError) {
      return res.status(400).json({
        message:
          "Failed to create sale",
        error: error.message,
      });
    }

    // ----------------------------------------------
    // Unexpected server/database errors
    // ----------------------------------------------

    res.status(500).json({
      message:
        "Failed to create sale",
      error: error.message,
    });
  }
};

module.exports = {
  getSales,
  getSaleById,
  getSalesByCustomer,
  getSalesByBranch,
  searchSales,
  createSaleController,
};