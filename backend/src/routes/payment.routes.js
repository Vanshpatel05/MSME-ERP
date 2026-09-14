const express = require("express");

const {
  getPayments,
  getPaymentById,
  getPaymentsByCustomerController,
  getPaymentsBySaleController,
  receivePaymentController,
} = require("../controllers/payment.controller");

const router = express.Router();

router.get("/", getPayments);

router.get(
  "/customer/:customerId",
  getPaymentsByCustomerController
);

router.get(
  "/sale/:saleId",
  getPaymentsBySaleController
);

// IMPORTANT: specific route must come before /:id
router.post(
  "/receive",
  receivePaymentController
);

router.get("/:id", getPaymentById);

module.exports = router;