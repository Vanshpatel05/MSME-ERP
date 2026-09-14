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

const getPurchases = async (req, res) => {
  try {
    const purchases = await Purchase.find()
      .sort({
        purchaseDate: -1,
        createdAt: -1,
      });

    res.status(200).json(purchases);
  } catch (error) {
    res.status(500).json({
      message: "Failed to fetch purchases",
      error: error.message,
    });
  }
};

// --------------------------------------------------
// Get Purchase By ID
// --------------------------------------------------

const getPurchaseById = async (req, res) => {
  try {
    const purchaseId = req.params.id;

    if (!isValidObjectId(purchaseId)) {
      return res.status(400).json({
        message: "Invalid purchase ID",
      });
    }

    const purchase =
      await Purchase.findById(purchaseId);

    if (!purchase) {
      return res.status(404).json({
        message: "Purchase not found",
      });
    }

    res.status(200).json(purchase);
  } catch (error) {
    res.status(500).json({
      message: "Failed to fetch purchase",
      error: error.message,
    });
  }
};

// --------------------------------------------------
// Get Purchases By Supplier
// --------------------------------------------------

const getPurchasesBySupplier = async (
  req,
  res
) => {
  try {
    const supplierId =
      req.params.supplierId;

    if (!isValidObjectId(supplierId)) {
      return res.status(400).json({
        message: "Invalid supplier ID",
      });
    }

    const purchases =
      await Purchase.find({
        supplierId,
      }).sort({
        purchaseDate: -1,
        createdAt: -1,
      });

    res.status(200).json(purchases);
  } catch (error) {
    res.status(500).json({
      message:
        "Failed to fetch supplier purchases",
      error: error.message,
    });
  }
};

// --------------------------------------------------
// Get Purchases By Branch
// --------------------------------------------------

const getPurchasesByBranch = async (
  req,
  res
) => {
  try {
    const branchId =
      req.params.branchId;

    if (!isValidObjectId(branchId)) {
      return res.status(400).json({
        message: "Invalid branch ID",
      });
    }

    const purchases =
      await Purchase.find({
        branchId,
      }).sort({
        purchaseDate: -1,
        createdAt: -1,
      });

    res.status(200).json(purchases);
  } catch (error) {
    res.status(500).json({
      message:
        "Failed to fetch branch purchases",
      error: error.message,
    });
  }
};

// --------------------------------------------------
// Create Purchase
// --------------------------------------------------

const createPurchaseController = async (
  req,
  res
) => {
  try {
    const {
      purchaseData,
      items,
    } = req.body;

    // ----------------------------------------------
    // Authenticated user
    // ----------------------------------------------
    //
    // Never trust createdBy supplied by the client.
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
      !purchaseData ||
      !Array.isArray(items) ||
      items.length === 0
    ) {
      return res.status(400).json({
        message:
          "purchaseData and at least one item are required",
      });
    }

    // ----------------------------------------------
    // Create purchase
    // ----------------------------------------------

    const result =
      await createPurchase({
        purchaseData,
        items,
        createdBy,
      });

    res.status(201).json({
      message:
        "Purchase created successfully",
      ...result,
    });
  } catch (error) {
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
          "Failed to create purchase",
        error: error.message,
      });
    }

    res.status(500).json({
      message:
        "Failed to create purchase",
      error: error.message,
    });
  }
};

module.exports = {
  getPurchases,
  getPurchaseById,
  getPurchasesBySupplier,
  getPurchasesByBranch,
  createPurchaseController,
};