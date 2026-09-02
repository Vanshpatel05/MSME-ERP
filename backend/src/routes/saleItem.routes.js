const express = require("express");

const {
  getSaleItems,
  getSaleItemById,
  getSaleItemsBySale,
} = require("../controllers/saleItem.controller");

const router = express.Router();

router.get("/", getSaleItems);
router.get("/sale/:saleId", getSaleItemsBySale);
router.get("/:id", getSaleItemById);

module.exports = router;