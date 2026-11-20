const express = require("express");

const {
  createLabourTransaction,
  getLabourTransactions,
  getLabourTransactionById,
  getLabourTransactionsByLabour,
  deleteLabourTransaction,
} = require("../controllers/labourTransaction.controller");

const router = express.Router();

router.post("/", createLabourTransaction);
router.get("/", getLabourTransactions);
router.get("/labour/:labourId", getLabourTransactionsByLabour);
router.get("/:id", getLabourTransactionById);
router.delete("/:id", deleteLabourTransaction);

module.exports = router;