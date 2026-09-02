const express = require("express");

const {
  getPayments,
  getPaymentById,
  getPaymentsByCustomer,
  getPaymentsBySale,
  createPaymentController,
} = require("../controllers/payment.controller");

const router = express.Router();

router.get("/", getPayments);
router.get("/customer/:customerId", getPaymentsByCustomer);
router.get("/sale/:saleId", getPaymentsBySale);
router.get("/:id", getPaymentById);

router.post("/", createPaymentController);

module.exports = router;