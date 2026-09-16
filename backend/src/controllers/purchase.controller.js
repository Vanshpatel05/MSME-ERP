const mongoose = require("mongoose");

const Purchase = require("../models/purchase.model");

const {
  createPurchase,
} = require("../services/purchase.service");

// --------------------------------------------------
// Helpers
// --------------------------------------------------

const isValidObjectId = (value) => {
  return mongoose.Types.ObjectId.isValid(value);
};

// --------------------------------------------------
// Get All Purchases
// --------------------------------------------------

const getPurchases = async (req, res, next) => {
  try {
    const purchases = await Purchase.find().sort({
      purchaseDate: -1,
      createdAt: -1,
    });

    return res.status(200).json({
      success: true,
      data: purchases,
    });
  } catch (error) {
    next(error);
  }
};

// --------------------------------------------------
// Get Purchase By ID
// --------------------------------------------------

const getPurchaseById = async (req, res, next) => {
  try {
    const purchaseId = req.params.id;

    if (!isValidObjectId(purchaseId)) {
      return res.status(400).json({
        success: false,
        message: "Invalid purchase ID",
      });
    }

    const purchase = await Purchase.findById(purchaseId);

    if (!purchase) {
      return res.status(404).json({
        success: false,
        message: "Purchase not found",
      });
    }

    return res.status(200).json({
      success: true,
      data: purchase,
    });
  } catch (error) {
    next(error);
  }
};

// --------------------------------------------------
// Get Purchases By Supplier
// --------------------------------------------------

const getPurchasesBySupplier = async (req, res, next) => {
  try {
    const supplierId = req.params.supplierId;

    if (!isValidObjectId(supplierId)) {
      return res.status(400).json({
        success: false,
        message: "Invalid supplier ID",
      });
    }

    const purchases = await Purchase.find({
      supplierId,
    }).sort({
      purchaseDate: -1,
      createdAt: -1,
    });

    return res.status(200).json({
      success: true,
      data: purchases,
    });
  } catch (error) {
    next(error);
  }
};

// --------------------------------------------------
// Get Purchases By Branch
// --------------------------------------------------

const getPurchasesByBranch = async (req, res, next) => {
  try {
    const branchId = req.params.branchId;

    if (!isValidObjectId(branchId)) {
      return res.status(400).json({
        success: false,
        message: "Invalid branch ID",
      });
    }

    const purchases = await Purchase.find({
      branchId,
    }).sort({
      purchaseDate: -1,
      createdAt: -1,
    });

    return res.status(200).json({
      success: true,
      data: purchases,
    });
  } catch (error) {
    next(error);
  }
};

// --------------------------------------------------
// Create Purchase
// --------------------------------------------------

const createPurchaseController = async (
  req,
  res,
  next
) => {
  try {
    const {
      purchaseData,
      items,
    } = req.body;

    // Never trust createdBy from the client.
    if (!req.user || !req.user.userId) {
      return res.status(401).json({
        success: false,
        message:
          "Authenticated user information is missing",
      });
    }

    const createdBy = req.user.userId;

    if (
      !purchaseData ||
      !Array.isArray(items) ||
      items.length === 0
    ) {
      return res.status(400).json({
        success: false,
        message:
          "purchaseData and at least one item are required",
      });
    }

    const result = await createPurchase({
      purchaseData,
      items,
      createdBy,
    });

    return res.status(201).json({
      success: true,
      message: "Purchase created successfully",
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
  getPurchases,
  getPurchaseById,
  getPurchasesBySupplier,
  getPurchasesByBranch,
  createPurchaseController,
};