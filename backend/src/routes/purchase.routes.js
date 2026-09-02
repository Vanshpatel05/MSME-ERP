const express = require("express");

const {
  getPurchases,
  getPurchaseById,
  getPurchasesBySupplier,
  getPurchasesByBranch,
  createPurchaseController,
} = require("../controllers/purchase.controller");

const router = express.Router();

router.get("/", getPurchases);
router.get("/supplier/:supplierId", getPurchasesBySupplier);
router.get("/branch/:branchId", getPurchasesByBranch);
router.get("/:id", getPurchaseById);

router.post("/", createPurchaseController);

module.exports = router;