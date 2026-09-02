const SaleItem = require("../models/saleItem.model");

const getSaleItems = async (req, res) => {
  try {
    const items = await SaleItem.find();
    res.status(200).json(items);
  } catch (error) {
    res.status(500).json({
      message: "Failed to fetch sale items",
      error: error.message,
    });
  }
};

const getSaleItemById = async (req, res) => {
  try {
    const item = await SaleItem.findById(req.params.id);

    if (!item) {
      return res.status(404).json({
        message: "Sale item not found",
      });
    }

    res.status(200).json(item);
  } catch (error) {
    res.status(500).json({
      message: "Failed to fetch sale item",
      error: error.message,
    });
  }
};

const getSaleItemsBySale = async (req, res) => {
  try {
    const items = await SaleItem.find({
      saleId: req.params.saleId,
    });

    res.status(200).json(items);
  } catch (error) {
    res.status(500).json({
      message: "Failed to fetch sale items",
      error: error.message,
    });
  }
};

module.exports = {
  getSaleItems,
  getSaleItemById,
  getSaleItemsBySale,
};