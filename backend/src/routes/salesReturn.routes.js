const express = require("express");

const salesReturnController = require("../controllers/salesReturn.controller");

const router = express.Router();

router.post(
  "/",
  salesReturnController.createSalesReturn
);

router.get(
  "/",
  salesReturnController.getSalesReturns
);

router.get(
  "/sale/:saleId/returnable",
  salesReturnController.getReturnableSale
);

router.get(
  "/sale/:saleId",
  salesReturnController.getSalesReturnsBySale
);

router.get(
  "/customer/:customerId",
  salesReturnController.getSalesReturnsByCustomer
);

router.get(
  "/:id",
  salesReturnController.getSalesReturnById
);

module.exports = router;

