const Inventory = require("../models/inventory.model");
const InventoryTransaction = require("../models/inventoryTransaction.model");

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
  let inventory = await Inventory.findOne({
    productId,
    branchId,
  }).session(session);

  if (!inventory) {
    inventory = new Inventory({
      productId,
      branchId,
      quantity: 0,
      reservedQuantity: 0,
      availableQuantity: 0,
      unit,
    });
  }

  const previousQuantity = Number(inventory.quantity.toString());

  const newQuantity = previousQuantity + Number(quantity);

  inventory.quantity = newQuantity;

  inventory.availableQuantity =
    newQuantity - Number(inventory.reservedQuantity.toString());

  inventory.updatedAt = new Date();

  await inventory.save({ session });

  await InventoryTransaction.create(
    [
      {
        productId,
        branchId,
        transactionType: "stock_in",
        quantity,
        previousQuantity,
        newQuantity,
        createdBy,
        referenceType,
        referenceId,
        description,
      },
    ],
    { session }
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
  let inventory = await Inventory.findOne({
    productId,
    branchId,
  }).session(session);

  if (!inventory) {
    inventory = new Inventory({
      productId,
      branchId,
      quantity: 0,
      reservedQuantity: 0,
      availableQuantity: 0,
      unit,
    });
  }

  const previousQuantity = Number(inventory.quantity.toString());

  const newQuantity = previousQuantity - Number(quantity);

  inventory.quantity = newQuantity;

  inventory.availableQuantity =
    newQuantity - Number(inventory.reservedQuantity.toString());

  inventory.updatedAt = new Date();

  await inventory.save({ session });

  await InventoryTransaction.create(
    [
      {
        productId,
        branchId,
        transactionType: "stock_out",
        quantity,
        previousQuantity,
        newQuantity,
        createdBy,
        referenceType,
        referenceId,
        description,
      },
    ],
    { session }
  );

  return inventory;
};

module.exports = {
  increaseStock,
  decreaseStock,
};