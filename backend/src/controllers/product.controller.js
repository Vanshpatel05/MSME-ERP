const mongoose = require("mongoose");

const {
  getAllProducts,
  getProductById: getProductByIdService,
  createProduct: createProductService,
  updateProduct: updateProductService,
  deleteProduct: deleteProductService,
} = require("../services/product.service");

// Get all products
const getProducts = async (req, res) => {
  try {
    const products = await getAllProducts();

    res.status(200).json({
      success: true,
      data: products,
    });
  } catch (error) {
    res.status(500).json({
      success: false,
      message: "Failed to fetch products",
      error: error.message,
    });
  }
};

// Get one product
const getProductById = async (req, res) => {
  try {
    if (!mongoose.Types.ObjectId.isValid(req.params.id)) {
      return res.status(400).json({
        success: false,
        message: "Invalid product ID",
      });
    }

    const product = await getProductByIdService(req.params.id);

    res.status(200).json({
      success: true,
      data: product,
    });
  } catch (error) {
    if (error.message === "Invalid product ID") {
      return res.status(400).json({
        success: false,
        message: error.message,
      });
    }

    if (error.message === "Product not found") {
      return res.status(404).json({
        success: false,
        message: error.message,
      });
    }

    res.status(500).json({
      success: false,
      message: "Failed to fetch product",
      error: error.message,
    });
  }
};

// Create product
const createProduct = async (req, res) => {
  try {
    const product = await createProductService(req.body);

    res.status(201).json({
      success: true,
      data: product,
    });
  } catch (error) {
    const clientErrors = [
      "Product code is required",
      "Product name is required",
      "Product unit is required",
      "Selling price is required",
      "Product code already exists",
    ];

    if (
      clientErrors.includes(error.message) ||
      error.code === 11000
    ) {
      return res.status(400).json({
        success: false,
        message: error.message,
      });
    }

    res.status(500).json({
      success: false,
      message: "Failed to create product",
      error: error.message,
    });
  }
};

// Update product
const updateProduct = async (req, res) => {
  try {
    if (!mongoose.Types.ObjectId.isValid(req.params.id)) {
      return res.status(400).json({
        success: false,
        message: "Invalid product ID",
      });
    }

    const product = await updateProductService(
      req.params.id,
      req.body
    );

    res.status(200).json({
      success: true,
      data: product,
    });
  } catch (error) {
    const clientErrors = [
      "Invalid product ID",
      "Product not found",
      "Product code cannot be empty",
      "Product name cannot be empty",
      "Product unit cannot be empty",
      "Product code already exists",
    ];

    if (
      clientErrors.includes(error.message) ||
      error.code === 11000
    ) {
      const statusCode =
        error.message === "Product not found" ? 404 : 400;

      return res.status(statusCode).json({
        success: false,
        message: error.message,
      });
    }

    res.status(500).json({
      success: false,
      message: "Failed to update product",
      error: error.message,
    });
  }
};

// Delete product
const deleteProduct = async (req, res) => {
  try {
    if (!mongoose.Types.ObjectId.isValid(req.params.id)) {
      return res.status(400).json({
        success: false,
        message: "Invalid product ID",
      });
    }

    const result = await deleteProductService(req.params.id);

    res.status(200).json({
      success: true,
      data: result,
    });
  } catch (error) {
    if (error.message === "Invalid product ID") {
      return res.status(400).json({
        success: false,
        message: error.message,
      });
    }

    if (error.message === "Product not found") {
      return res.status(404).json({
        success: false,
        message: error.message,
      });
    }

    if (
      error.message ===
      "Product cannot be deleted because transaction or stock history exists. Deactivate the product instead."
    ) {
      return res.status(400).json({
        success: false,
        message: error.message,
      });
    }

    res.status(500).json({
      success: false,
      message: "Failed to delete product",
      error: error.message,
    });
  }
};

module.exports = {
  getProducts,
  getProductById,
  createProduct,
  updateProduct,
  deleteProduct,
};