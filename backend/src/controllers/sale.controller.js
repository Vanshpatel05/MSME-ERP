const Sale = require("../models/sale.model");

const {
  createSale,
} = require("../services/sale.service");

const getSales = async (req, res) => {
  try {
    const sales = await Sale.find();

    res.status(200).json(sales);
  } catch (error) {
    res.status(500).json({
      message: "Failed to fetch sales",
      error: error.message,
    });
  }
};

const getSaleById = async (req, res) => {
  try {
    const sale = await Sale.findById(req.params.id);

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

const getSalesByCustomer = async (req, res) => {
  try {
    const sales = await Sale.find({
      customerId: req.params.customerId,
    });

    res.status(200).json(sales);
  } catch (error) {
    res.status(500).json({
      message: "Failed to fetch customer sales",
      error: error.message,
    });
  }
};

const getSalesByBranch = async (req, res) => {
  try {
    const sales = await Sale.find({
      sellingBranchId: req.params.branchId,
    });

    res.status(200).json(sales);
  } catch (error) {
    res.status(500).json({
      message: "Failed to fetch branch sales",
      error: error.message,
    });
  }
};

const createSaleController = async (req, res) => {
  try {
    const {
      saleData,
      items,
      paymentData,
    } = req.body;

    const createdBy = req.body.createdBy;

    if (!saleData || !items || items.length === 0) {
      return res.status(400).json({
        message: "saleData and items are required",
      });
    }

    const result = await createSale({
      saleData,
      items,
      paymentData,
      createdBy,
    });

    res.status(201).json({
      message: "Sale created successfully",
      ...result,
    });
  } catch (error) {
    res.status(500).json({
      message: "Failed to create sale",
      error: error.message,
    });
  }
};

module.exports = {
  getSales,
  getSaleById,
  getSalesByCustomer,
  getSalesByBranch,
  createSaleController,
};