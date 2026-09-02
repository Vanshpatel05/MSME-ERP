const express = require("express");

const {
  getLabours,
  getLabourById,
  getLabourByBranch,
  createLabour,
  updateLabour,
  deleteLabour,
} = require("../controllers/labour.controller");

const router = express.Router();

router.get("/", getLabours);
router.get("/branch/:branchId", getLabourByBranch);
router.get("/:id", getLabourById);
router.post("/", createLabour);
router.put("/:id", updateLabour);
router.delete("/:id", deleteLabour);

module.exports = router;