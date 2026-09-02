const express = require("express");

const {
  getLabourTransactions,
  getLabourTransactionById,
  getLabourTransactionsByLabour,
} = require("../controllers/labourTransaction.controller");

const router = express.Router();

router.get("/", getLabourTransactions);
router.get("/labour/:labourId", getLabourTransactionsByLabour);
router.get("/:id", getLabourTransactionById);

module.exports = router;