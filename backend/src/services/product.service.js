const mongoose = require("mongoose");

const Product = require("../models/product.model");
const SaleItem = require("../models/saleItem.model");
const PurchaseItem = require("../models/purchaseItem.model");
const Inventory = require("../models/inventory.model");
const InventoryTransaction = require("../models/inventoryTransaction.model");
const OrderItem = require("../models/orderItem.model");
const StockReceiptItem = require("../models/stockReceiptItem.model");
const StockTransferItem = require("../models/stockTransferItem.model");
const SalesReturnItem = require("../models/salesReturnItem.model");

const isValidObjectId = (id) => {
  return mongoose.Types.ObjectId.isValid(id);
};

const getAllProducts = async () => {
  return await Product.find().sort({
    name: 1,
    createdAt: -1,
  });
};

const getProductById = async (productId) => {
  if (!isValidObjectId(productId)) {
    throw new Error("Invalid product ID");
  }

  const product = await Product.findById(productId);

  if (!product) {
    throw new Error("Product not found");
  }

  return product;
};

const createProduct = async (data) => {
  const {
    productCode,
    name,
    category,
    unit,
    sellingPrice,
    purchasePrice,
    gstRate,
    status,
  } = data;

  if (!name || !name.trim()) {
    throw new Error("Product name is required");
  }

  if (!unit || !unit.trim()) {
    throw new Error("Product unit is required");
  }

  if (
    sellingPrice === undefined ||
    sellingPrice === null ||
    sellingPrice === ""
  ) {
    throw new Error("Selling price is required");
  }

  let finalProductCode = productCode ? String(productCode).trim() : "";
  if (!finalProductCode) {
    const count = await Product.countDocuments();
    finalProductCode = `DCD-P${String(count + 1).padStart(4, "0")}`;
    let seq = count + 1;
    while (await Product.exists({ productCode: finalProductCode })) {
      seq++;
      finalProductCode = `DCD-P${String(seq).padStart(4, "0")}`;
    }
  } else {
    const existingProduct = await Product.findOne({
      productCode: finalProductCode,
    });

    if (existingProduct) {
      throw new Error("Product code already exists");
    }
  }

  const product = await Product.create({
    productCode: finalProductCode,
    name: name.trim(),
    category: category ? category.trim() : undefined,
    unit: unit.trim(),
    sellingPrice,
    purchasePrice,
    gstRate,
    status: status || "active",
  });

  return product;
};

const updateProduct = async (productId, data) => {
  if (!isValidObjectId(productId)) {
    throw new Error("Invalid product ID");
  }

  const existingProduct = await Product.findById(productId);

  if (!existingProduct) {
    throw new Error("Product not found");
  }

  const updateData = {};

  if (data.productCode !== undefined) {
    if (!data.productCode.trim()) {
      throw new Error("Product code cannot be empty");
    }

    const duplicateProduct = await Product.findOne({
      productCode: data.productCode.trim(),
      _id: { $ne: productId },
    });

    if (duplicateProduct) {
      throw new Error("Product code already exists");
    }

    updateData.productCode = data.productCode.trim();
  }

  if (data.name !== undefined) {
    if (!data.name.trim()) {
      throw new Error("Product name cannot be empty");
    }

    updateData.name = data.name.trim();
  }

  if (data.category !== undefined) {
    updateData.category = data.category
      ? data.category.trim()
      : undefined;
  }

  if (data.unit !== undefined) {
    if (!data.unit.trim()) {
      throw new Error("Product unit cannot be empty");
    }

    updateData.unit = data.unit.trim();
  }

  if (data.sellingPrice !== undefined) {
    updateData.sellingPrice = data.sellingPrice;
  }

  if (data.purchasePrice !== undefined) {
    updateData.purchasePrice = data.purchasePrice;
  }

  if (data.gstRate !== undefined) {
    updateData.gstRate = data.gstRate;
  }

  if (data.status !== undefined) {
    updateData.status = data.status;
  }

  return await Product.findByIdAndUpdate(
    productId,
    updateData,
    {
      new: true,
      runValidators: true,
    }
  );
};

const deleteProduct = async (productId) => {
  if (!isValidObjectId(productId)) {
    throw new Error("Invalid product ID");
  }

  const product = await Product.findById(productId);

  if (!product) {
    throw new Error("Product not found");
  }

  const [
    saleItemExists,
    purchaseItemExists,
    inventoryExists,
    inventoryTransactionExists,
    orderItemExists,
    stockReceiptItemExists,
    stockTransferItemExists,
    salesReturnItemExists,
  ] = await Promise.all([
    SaleItem.exists({ productId }),
    PurchaseItem.exists({ productId }),
    Inventory.exists({ productId }),
    InventoryTransaction.exists({ productId }),
    OrderItem.exists({ productId }),
    StockReceiptItem.exists({ productId }),
    StockTransferItem.exists({ productId }),
    SalesReturnItem.exists({ productId }),
  ]);

  if (
    saleItemExists ||
    purchaseItemExists ||
    inventoryExists ||
    inventoryTransactionExists ||
    orderItemExists ||
    stockReceiptItemExists ||
    stockTransferItemExists ||
    salesReturnItemExists
  ) {
    throw new Error(
      "Product cannot be deleted because transaction or stock history exists. Deactivate the product instead."
    );
  }

  await Product.findByIdAndDelete(productId);

  return {
    message: "Product deleted successfully",
  };
};

module.exports = {
  getAllProducts,
  getProductById,
  createProduct,
  updateProduct,
  deleteProduct,
};