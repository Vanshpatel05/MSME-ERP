const CustomerSite = require("../models/customerSite.model");

// Get all customer sites
const getCustomerSites = async (req, res) => {
  try {
    const customerSites = await CustomerSite.find();

    res.status(200).json(customerSites);
  } catch (error) {
    res.status(500).json({
      message: "Failed to fetch customer sites",
      error: error.message,
    });
  }
};

// Get one customer site
const getCustomerSiteById = async (req, res) => {
  try {
    const customerSite = await CustomerSite.findById(req.params.id);

    if (!customerSite) {
      return res.status(404).json({
        message: "Customer site not found",
      });
    }

    res.status(200).json(customerSite);
  } catch (error) {
    res.status(500).json({
      message: "Failed to fetch customer site",
      error: error.message,
    });
  }
};

// Get sites belonging to one customer
const getCustomerSitesByCustomer = async (req, res) => {
  try {
    const customerSites = await CustomerSite.find({
      customerId: req.params.customerId,
    });

    res.status(200).json(customerSites);
  } catch (error) {
    res.status(500).json({
      message: "Failed to fetch customer sites",
      error: error.message,
    });
  }
};

// Create customer site
const createCustomerSite = async (req, res) => {
  try {
    const customerSite = await CustomerSite.create(req.body);

    res.status(201).json(customerSite);
  } catch (error) {
    res.status(500).json({
      message: "Failed to create customer site",
      error: error.message,
    });
  }
};

// Update customer site
const updateCustomerSite = async (req, res) => {
  try {
    const customerSite = await CustomerSite.findByIdAndUpdate(
      req.params.id,
      req.body,
      {
        new: true,
        runValidators: true,
      }
    );

    if (!customerSite) {
      return res.status(404).json({
        message: "Customer site not found",
      });
    }

    res.status(200).json(customerSite);
  } catch (error) {
    res.status(500).json({
      message: "Failed to update customer site",
      error: error.message,
    });
  }
};

// Delete customer site
const deleteCustomerSite = async (req, res) => {
  try {
    const customerSite = await CustomerSite.findByIdAndDelete(req.params.id);

    if (!customerSite) {
      return res.status(404).json({
        message: "Customer site not found",
      });
    }

    res.status(200).json({
      message: "Customer site deleted successfully",
    });
  } catch (error) {
    res.status(500).json({
      message: "Failed to delete customer site",
      error: error.message,
    });
  }
};

module.exports = {
  getCustomerSites,
  getCustomerSiteById,
  getCustomerSitesByCustomer,
  createCustomerSite,
  updateCustomerSite,
  deleteCustomerSite,
};