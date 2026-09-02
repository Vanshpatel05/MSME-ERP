const express = require("express");

const {
  getOrders,
  getOrderById,
  getOrdersByCustomer,
  getOrdersByBranch,
  createOrderController,
} = require("../controllers/order.controller");

const router = express.Router();

router.get("/", getOrders);
router.get("/customer/:customerId", getOrdersByCustomer);
router.get("/branch/:branchId", getOrdersByBranch);
router.get("/:id", getOrderById);

router.post("/", createOrderController);

module.exports = router;