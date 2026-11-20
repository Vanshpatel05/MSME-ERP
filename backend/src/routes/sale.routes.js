const express = require("express");

const {
  getSales,
  getSaleById,
  getSalesByCustomer,
  getSalesByBranch,
  searchSales,
  createSaleController,
  deleteSaleController,
  updateSaleController,
} = require("../controllers/sale.controller");
const authenticateToken = require("../middleware/auth.middleware");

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
router.put("/:id", authenticateToken, updateSaleController);
router.delete("/:id", authenticateToken, deleteSaleController);

module.exports = router;
