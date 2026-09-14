const express = require("express");

const {
  getSales,
  getSaleById,
  getSalesByCustomer,
  getSalesByBranch,
  searchSales,
  createSaleController,
} = require("../controllers/sale.controller");

const router = express.Router();

router.get("/", getSales);

router.get("/search", searchSales);

router.get(
  "/customer/:customerId",
  getSalesByCustomer
);

router.get(
  "/branch/:branchId",
  getSalesByBranch
);

router.get("/:id", getSaleById);

router.post("/", createSaleController);

module.exports = router;
