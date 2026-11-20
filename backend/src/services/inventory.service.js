const mongoose = require("mongoose");

const Inventory = require("../models/inventory.model");
const InventoryTransaction = require("../models/inventoryTransaction.model");

const toDecimal128 = (value) => {
  if (value === undefined || value === null || value === "") {
    return mongoose.Types.Decimal128.fromString("0");
  }

  return mongoose.Types.Decimal128.fromString(
    String(value)
  );
};

const toNumber = (value) => {
  if (value === undefined || value === null) {
    return 0;
  }

  return Number(value.toString());
};

const validateStockInput = ({
  productId,
  branchId,
  quantity,
  unit,
  createdBy,
}) => {
  if (!productId) {
    throw new Error("Product is required");
  }

  if (!mongoose.isValidObjectId(productId)) {
    throw new Error("Invalid product ID");
  }

  if (!branchId) {
    throw new Error("Branch is required");
  }

  if (!mongoose.isValidObjectId(branchId)) {
    throw new Error("Invalid branch ID");
  }

  if (!createdBy) {
    throw new Error("Created by user is required");
  }

  if (!mongoose.isValidObjectId(createdBy)) {
    throw new Error("Invalid created by user ID");
  }

  if (quantity === undefined || quantity === null) {
    throw new Error("Stock quantity is required");
  }

  const numericQuantity = Number(quantity);

  if (!Number.isFinite(numericQuantity)) {
    throw new Error("Stock quantity must be a valid number");
  }

  if (numericQuantity <= 0) {
    throw new Error(
      "Stock quantity must be greater than zero"
    );
  }

  if (!unit || !String(unit).trim()) {
    throw new Error("Unit is required");
  }
};

const increaseStock = async ({
  productId,
  branchId,
  quantity,
  unit,
  createdBy,
  referenceType,
  referenceId,
  description,
  session,
}) => {
  validateStockInput({
    productId,
    branchId,
    quantity,
    unit,
    createdBy,
  });

  if (referenceId && !mongoose.isValidObjectId(referenceId)) {
    throw new Error("Invalid reference ID");
  }

  const inventoryQuery = Inventory.findOne({
    productId,
    branchId,
  });

  if (session) {
    inventoryQuery.session(session);
  }

  let inventory = await inventoryQuery;

  if (!inventory) {
    inventory = new Inventory({
      productId,
      branchId,
      quantity: toDecimal128(0),
      reservedQuantity: toDecimal128(0),
      availableQuantity: toDecimal128(0),
      unit: String(unit).trim(),
    });
  }

  const previousQuantity = toNumber(
    inventory.quantity
  );

  const reservedQuantity = toNumber(
    inventory.reservedQuantity
  );

  const newQuantity =
    previousQuantity + Number(quantity);

  const newAvailableQuantity =
    newQuantity - reservedQuantity;

  inventory.quantity =
    toDecimal128(newQuantity);

  inventory.availableQuantity =
    toDecimal128(newAvailableQuantity);

  inventory.unit = String(unit).trim();

  await inventory.save({
    session,
  });

  const transaction = {
    productId: new mongoose.Types.ObjectId(String(productId)),
    branchId: new mongoose.Types.ObjectId(String(branchId)),
    transactionType: "stock_in",
    quantity: toDecimal128(quantity),
    previousQuantity: toDecimal128(previousQuantity),
    newQuantity: toDecimal128(newQuantity),
    createdBy: new mongoose.Types.ObjectId(String(createdBy)),
  };

  if (referenceType) {
    transaction.referenceType = String(referenceType).trim();
  }

  if (referenceId) {
    transaction.referenceId = new mongoose.Types.ObjectId(String(referenceId));
  }

  if (description) {
    transaction.description = String(description).trim();
  }

  await InventoryTransaction.create(
    [transaction],
    { session, ordered: true }
  );

  return inventory;
};

const decreaseStock = async ({
  productId,
  branchId,
  quantity,
  unit,
  createdBy,
  referenceType,
  referenceId,
  description,
  session,
}) => {
  validateStockInput({
    productId,
    branchId,
    quantity,
    unit,
    createdBy,
  });

  if (referenceId && !mongoose.isValidObjectId(referenceId)) {
    throw new Error("Invalid reference ID");
  }

  const inventoryQuery = Inventory.findOne({
    productId,
    branchId,
  });

  if (session) {
    inventoryQuery.session(session);
  }

  let inventory = await inventoryQuery;

  if (!inventory) {
    inventory = new Inventory({
      productId,
      branchId,
      quantity: toDecimal128(0),
      reservedQuantity: toDecimal128(0),
      availableQuantity: toDecimal128(0),
      unit: String(unit).trim(),
    });
  }

  const previousQuantity = toNumber(
    inventory.quantity
  );

  const reservedQuantity = toNumber(
    inventory.reservedQuantity
  );

  const newQuantity =
    previousQuantity - Number(quantity);

  // Negative stock is intentionally allowed.
  const newAvailableQuantity =
    newQuantity - reservedQuantity;

  inventory.quantity =
    toDecimal128(newQuantity);

  inventory.availableQuantity =
    toDecimal128(newAvailableQuantity);

  inventory.unit = String(unit).trim();

  await inventory.save({
    session,
  });

  const transaction = {
    productId: new mongoose.Types.ObjectId(String(productId)),
    branchId: new mongoose.Types.ObjectId(String(branchId)),
    transactionType: "stock_out",
    quantity: toDecimal128(quantity),
    previousQuantity: toDecimal128(previousQuantity),
    newQuantity: toDecimal128(newQuantity),
    createdBy: new mongoose.Types.ObjectId(String(createdBy)),
  };

  if (referenceType) {
    transaction.referenceType = String(referenceType).trim();
  }

  if (referenceId) {
    transaction.referenceId = new mongoose.Types.ObjectId(String(referenceId));
  }

  if (description) {
    transaction.description = String(description).trim();
  }

  await InventoryTransaction.create(
    [transaction],
    { session, ordered: true }
  );

  return inventory;
};

module.exports = {
  increaseStock,
  decreaseStock,
};