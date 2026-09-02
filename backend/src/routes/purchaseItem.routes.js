const express = require("express");

const {
  getPurchaseItems,
  getPurchaseItemById,
  getPurchaseItemsByPurchase,
} = require("../controllers/purchaseItem.controller");

const router = express.Router();

router.get("/", getPurchaseItems);
router.get("/purchase/:purchaseId", getPurchaseItemsByPurchase);
router.get("/:id", getPurchaseItemById);

module.exports = router;