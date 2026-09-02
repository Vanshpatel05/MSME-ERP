const express = require("express");

const {
  getDailyBooks,
  getDailyBookById,
  getDailyBooksByBranch,
} = require("../controllers/dailyBook.controller");

const router = express.Router();

router.get("/", getDailyBooks);
router.get("/branch/:branchId", getDailyBooksByBranch);
router.get("/:id", getDailyBookById);

module.exports = router;