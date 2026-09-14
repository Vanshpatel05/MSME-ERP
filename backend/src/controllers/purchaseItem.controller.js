const mongoose = require("mongoose");

const PurchaseItem = require("../models/purchaseItem.model");

// --------------------------------------------------
// GET ALL PURCHASE ITEMS
// --------------------------------------------------

const getPurchaseItems = async (req, res) => {
  try {
    const items = await PurchaseItem.find().sort({
      createdAt: -1,
    });

    res.status(200).json(items);
  } catch (error) {
    res.status(500).json({
      message: "Failed to fetch purchase items",
      error: error.message,
    });
  }
};

// --------------------------------------------------
// GET PURCHASE ITEM BY ID
// --------------------------------------------------

const getPurchaseItemById = async (req, res) => {
  try {
    if (!mongoose.Types.ObjectId.isValid(req.params.id)) {
      return res.status(400).json({
        message: "Invalid purchase item ID",
      });
    }

    const item = await PurchaseItem.findById(
      req.params.id
    );

    if (!item) {
      return res.status(404).json({
        message: "Purchase item not found",
      });
    }

    res.status(200).json(item);
  } catch (error) {
    res.status(500).json({
      message: "Failed to fetch purchase item",
      error: error.message,
    });
  }
};

// --------------------------------------------------
// GET PURCHASE ITEMS BY PURCHASE
// --------------------------------------------------

const getPurchaseItemsByPurchase = async (req, res) => {
  try {
    if (
      !mongoose.Types.ObjectId.isValid(
        req.params.purchaseId
      )
    ) {
      return res.status(400).json({
        message: "Invalid purchase ID",
      });
    }

    const items = await PurchaseItem.find({
      purchaseId: req.params.purchaseId,
    }).sort({
      createdAt: 1,
    });

    res.status(200).json(items);
  } catch (error) {
    res.status(500).json({
      message: "Failed to fetch purchase items",
      error: error.message,
    });
  }
};

module.exports = {
  getPurchaseItems,
  getPurchaseItemById,
  getPurchaseItemsByPurchase,
};