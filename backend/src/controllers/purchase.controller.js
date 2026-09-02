const Purchase = require("../models/purchase.model");
const PurchaseItem = require("../models/purchaseItem.model");

const { createPurchase } = require("../services/purchase.service");

const getPurchases = async (req, res) => {
  try {
    const purchases = await Purchase.find();

    res.status(200).json(purchases);
  } catch (error) {
    res.status(500).json({
      message: "Failed to fetch purchases",
      error: error.message,
    });
  }
};

const getPurchaseById = async (req, res) => {
  try {
    const purchase = await Purchase.findById(req.params.id);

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

const getPurchasesBySupplier = async (req, res) => {
  try {
    const purchases = await Purchase.find({
      supplierId: req.params.supplierId,
    });

    res.status(200).json(purchases);
  } catch (error) {
    res.status(500).json({
      message: "Failed to fetch supplier purchases",
      error: error.message,
    });
  }
};

const getPurchasesByBranch = async (req, res) => {
  try {
    const purchases = await Purchase.find({
      branchId: req.params.branchId,
    });

    res.status(200).json(purchases);
  } catch (error) {
    res.status(500).json({
      message: "Failed to fetch branch purchases",
      error: error.message,
    });
  }
};

const createPurchaseController = async (req, res) => {
  try {
    const { purchaseData, items } = req.body;

    const createdBy = req.body.createdBy;

    if (!purchaseData || !items || items.length === 0) {
      return res.status(400).json({
        message: "purchaseData and items are required",
      });
    }

    const result = await createPurchase({
      purchaseData,
      items,
      createdBy,
    });

    res.status(201).json({
      message: "Purchase created successfully",
      ...result,
    });
  } catch (error) {
    res.status(500).json({
      message: "Failed to create purchase",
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