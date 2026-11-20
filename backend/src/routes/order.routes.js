const express = require("express");

const {
  getOrders,
  getOrderById,
  getOrdersByCustomer,
  getOrdersByBranch,
  createOrderController,
  updateOrderStatusController,
  markOrderDeliveredController,
} = require("../controllers/order.controller");

const router = express.Router();

router.get("/", getOrders);
router.get("/customer/:customerId", getOrdersByCustomer);
router.get("/branch/:branchId", getOrdersByBranch);
router.get("/:id", getOrderById);

router.post("/", createOrderController);

router.put("/:id/deliver", markOrderDeliveredController);
router.patch("/:id/deliver", markOrderDeliveredController);
router.put("/:id/status", updateOrderStatusController);
router.patch("/:id/status", updateOrderStatusController);

module.exports = router;