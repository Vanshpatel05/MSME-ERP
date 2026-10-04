const express = require("express");

const {
  createLabourTransaction,
  getLabourTransactions,
  getLabourTransactionById,
  getLabourTransactionsByLabour,
} = require("../controllers/labourTransaction.controller");

const router = express.Router();

router.post("/", createLabourTransaction);
router.get("/", getLabourTransactions);
router.get("/labour/:labourId", getLabourTransactionsByLabour);
router.get("/:id", getLabourTransactionById);

module.exports = router;