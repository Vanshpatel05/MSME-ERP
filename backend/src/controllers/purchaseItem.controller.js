const PurchaseItem = require("../models/purchaseItem.model");

const getPurchaseItems = async (req, res) => {
  try {
    const items = await PurchaseItem.find();
    res.status(200).json(items);
  } catch (error) {
    res.status(500).json({
      message: "Failed to fetch purchase items",
      error: error.message,
    });
  }
};

const getPurchaseItemById = async (req, res) => {
  try {
    const item = await PurchaseItem.findById(req.params.id);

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

const getPurchaseItemsByPurchase = async (req, res) => {
  try {
    const items = await PurchaseItem.find({
      purchaseId: req.params.purchaseId,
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