const mongoose = require("mongoose");

const SaleItem = require("../models/saleItem.model");

// --------------------------------------------------
// GET ALL SALE ITEMS
// --------------------------------------------------

const getSaleItems = async (req, res) => {
  try {
    const items = await SaleItem.find().sort({
      createdAt: -1,
    });

    res.status(200).json(items);
  } catch (error) {
    res.status(500).json({
      message: "Failed to fetch sale items",
      error: error.message,
    });
  }
};

// --------------------------------------------------
// GET SALE ITEM BY ID
// --------------------------------------------------

const getSaleItemById = async (req, res) => {
  try {
    if (!mongoose.Types.ObjectId.isValid(req.params.id)) {
      return res.status(400).json({
        message: "Invalid sale item ID",
      });
    }

    const item = await SaleItem.findById(
      req.params.id
    );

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

// --------------------------------------------------
// GET SALE ITEMS BY SALE
// --------------------------------------------------

const getSaleItemsBySale = async (req, res) => {
  try {
    if (
      !mongoose.Types.ObjectId.isValid(
        req.params.saleId
      )
    ) {
      return res.status(400).json({
        message: "Invalid sale ID",
      });
    }

    const items = await SaleItem.find({
      saleId: req.params.saleId,
    }).sort({
      createdAt: 1,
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