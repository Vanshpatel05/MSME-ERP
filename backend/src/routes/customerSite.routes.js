const express = require("express");

const {
  getCustomerSites,
  getCustomerSiteById,
  getCustomerSitesByCustomer,
  createCustomerSite,
  updateCustomerSite,
  deleteCustomerSite,
} = require("../controllers/customerSite.controller");

const router = express.Router();

router.get("/", getCustomerSites);
router.get("/customer/:customerId", getCustomerSitesByCustomer);
router.get("/:id", getCustomerSiteById);
router.post("/", createCustomerSite);
router.put("/:id", updateCustomerSite);
router.delete("/:id", deleteCustomerSite);

module.exports = router;