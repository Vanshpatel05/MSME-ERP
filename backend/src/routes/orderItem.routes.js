const express = require("express");

const {
  getOrderItems,
  getOrderItemById,
  getOrderItemsByOrder,
} = require("../controllers/orderItem.controller");

const router = express.Router();

router.get("/", getOrderItems);
router.get("/order/:orderId", getOrderItemsByOrder);
router.get("/:id", getOrderItemById);

module.exports = router;