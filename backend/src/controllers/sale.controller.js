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

const getSales = async (req, res, next) => {
  try {
    const sales = await Sale.find().sort({
      saleDate: -1,
      createdAt: -1,
    });

    return res.status(200).json({
      success: true,
      data: sales,
    });
  } catch (error) {
    next(error);
  }
};

// --------------------------------------------------
// Get Sale By ID
// --------------------------------------------------

const getSaleById = async (req, res, next) => {
  try {
    const saleId = req.params.id;

    if (!isValidObjectId(saleId)) {
      return res.status(400).json({
        success: false,
        message: "Invalid sale ID",
      });
    }

    const sale = await Sale.findById(saleId);

    if (!sale) {
      return res.status(404).json({
        success: false,
        message: "Sale not found",
      });
    }

    return res.status(200).json({
      success: true,
      data: sale,
    });
  } catch (error) {
    next(error);
  }
};

// --------------------------------------------------
// Get Sales By Customer
// --------------------------------------------------

const getSalesByCustomer = async (req, res, next) => {
  try {
    const customerId = req.params.customerId;

    if (!isValidObjectId(customerId)) {
      return res.status(400).json({
        success: false,
        message: "Invalid customer ID",
      });
    }

    const sales = await Sale.find({
      customerId,
    }).sort({
      saleDate: -1,
      createdAt: -1,
    });

    return res.status(200).json({
      success: true,
      data: sales,
    });
  } catch (error) {
    next(error);
  }
};

// --------------------------------------------------
// Get Sales By Selling Branch
// --------------------------------------------------

const getSalesByBranch = async (req, res, next) => {
  try {
    const branchId = req.params.branchId;

    if (!isValidObjectId(branchId)) {
      return res.status(400).json({
        success: false,
        message: "Invalid branch ID",
      });
    }

    const sales = await Sale.find({
      sellingBranchId: branchId,
    }).sort({
      saleDate: -1,
      createdAt: -1,
    });

    return res.status(200).json({
      success: true,
      data: sales,
    });
  } catch (error) {
    next(error);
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

const searchSales = async (req, res, next) => {
  try {
    const query = req.query.q;

    if (!query || !String(query).trim()) {
      return res.status(400).json({
        success: false,
        message: "Search query is required",
      });
    }

    const searchText = String(query).trim();

    // Escape regex special characters so user
    // input is treated as plain text.
    const escapedSearchText = searchText.replace(
      /[.*+?^${}()|[\]\\]/g,
      "\\$&"
    );

    const searchRegex = new RegExp(
      escapedSearchText,
      "i"
    );

    const sales = await Sale.find({
      $or: [
        {
          invoiceNumber: searchRegex,
        },
        {
          customerName: searchRegex,
        },
        {
          customerPhone: searchRegex,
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

    return res.status(200).json({
      success: true,
      data: sales,
    });
  } catch (error) {
    next(error);
  }
};

// --------------------------------------------------
// Create Sale
// --------------------------------------------------
//
// createdBy MUST come from the authenticated JWT.
//
// The service is responsible for the complete
// business transaction:
// - sale
// - sale items
// - inventory
// - order
// - order items
// - payment
// - customer ledger
// - daily book
// --------------------------------------------------

const createSaleController = async (
  req,
  res,
  next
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

    if (!req.user || !req.user.userId) {
      return res.status(401).json({
        success: false,
        message:
          "Authenticated user information is missing",
      });
    }

    const createdBy = req.user.userId;

    // ----------------------------------------------
    // Basic request validation
    // ----------------------------------------------

    if (
      !saleData ||
      !Array.isArray(items) ||
      items.length === 0
    ) {
      return res.status(400).json({
        success: false,
        message:
          "saleData and at least one item are required",
      });
    }

    // ----------------------------------------------
    // Create complete sale
    // ----------------------------------------------

    const result = await createSale({
      saleData,
      items,
      paymentData,
      createdBy,
    });

    return res.status(201).json({
      success: true,
      message: "Sale created successfully",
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
  getSales,
  getSaleById,
  getSalesByCustomer,
  getSalesByBranch,
  searchSales,
  createSaleController,
};