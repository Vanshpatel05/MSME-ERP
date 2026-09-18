const mongoose = require("mongoose");

const {
  getAllCustomerSites,
  getCustomerSiteById: getCustomerSiteByIdService,
  getCustomerSitesByCustomer: getCustomerSitesByCustomerService,
  createCustomerSite: createCustomerSiteService,
  updateCustomerSite: updateCustomerSiteService,
  deleteCustomerSite: deleteCustomerSiteService,
} = require("../services/customerSite.service");

// Get all customer sites
const getCustomerSites = async (req, res) => {
  try {
    const customerSites = await getAllCustomerSites();

    res.status(200).json({
      success: true,
      data: customerSites,
    });
  } catch (error) {
    res.status(500).json({
      success: false,
      message: "Failed to fetch customer sites",
      error: error.message,
    });
  }
};

// Get one customer site
const getCustomerSiteById = async (req, res) => {
  try {
    if (!mongoose.Types.ObjectId.isValid(req.params.id)) {
      return res.status(400).json({
        success: false,
        message: "Invalid customer site ID",
      });
    }

    const customerSite = await getCustomerSiteByIdService(
      req.params.id
    );

    res.status(200).json({
      success: true,
      data: customerSite,
    });
  } catch (error) {
    if (error.message === "Customer site not found") {
      return res.status(404).json({
        success: false,
        message: error.message,
      });
    }

    if (error.message === "Invalid customer site ID") {
      return res.status(400).json({
        success: false,
        message: error.message,
      });
    }

    res.status(500).json({
      success: false,
      message: "Failed to fetch customer site",
      error: error.message,
    });
  }
};

// Get sites belonging to one customer
const getCustomerSitesByCustomer = async (req, res) => {
  try {
    if (!mongoose.Types.ObjectId.isValid(req.params.customerId)) {
      return res.status(400).json({
        success: false,
        message: "Invalid customer ID",
      });
    }

    const customerSites =
      await getCustomerSitesByCustomerService(
        req.params.customerId
      );

    res.status(200).json({
      success: true,
      data: customerSites,
    });
  } catch (error) {
    if (error.message === "Invalid customer ID") {
      return res.status(400).json({
        success: false,
        message: error.message,
      });
    }

    if (error.message === "Customer not found") {
      return res.status(404).json({
        success: false,
        message: error.message,
      });
    }

    res.status(500).json({
      success: false,
      message: "Failed to fetch customer sites",
      error: error.message,
    });
  }
};

// Create customer site
const createCustomerSite = async (req, res) => {
  try {
    const customerSite =
      await createCustomerSiteService(req.body);

    res.status(201).json({
      success: true,
      data: customerSite,
    });
  } catch (error) {
    const clientErrors = [
      "Site code is required",
      "Valid customer ID is required",
      "Site name is required",
      "Site address is required",
      "Customer not found",
      "Site code already exists",
    ];

    if (clientErrors.includes(error.message)) {
      return res.status(400).json({
        success: false,
        message: error.message,
      });
    }

    res.status(500).json({
      success: false,
      message: "Failed to create customer site",
      error: error.message,
    });
  }
};

// Update customer site
const updateCustomerSite = async (req, res) => {
  try {
    if (!mongoose.Types.ObjectId.isValid(req.params.id)) {
      return res.status(400).json({
        success: false,
        message: "Invalid customer site ID",
      });
    }

    const customerSite =
      await updateCustomerSiteService(
        req.params.id,
        req.body
      );

    res.status(200).json({
      success: true,
      data: customerSite,
    });
  } catch (error) {
    const notFoundErrors = [
      "Customer site not found",
    ];

    const clientErrors = [
      "Invalid customer site ID",
      "Site code cannot be empty",
      "Site code already exists",
      "Invalid customer ID",
      "Customer not found",
      "Site name cannot be empty",
      "Site address cannot be empty",
    ];

    if (notFoundErrors.includes(error.message)) {
      return res.status(404).json({
        success: false,
        message: error.message,
      });
    }

    if (clientErrors.includes(error.message)) {
      return res.status(400).json({
        success: false,
        message: error.message,
      });
    }

    res.status(500).json({
      success: false,
      message: "Failed to update customer site",
      error: error.message,
    });
  }
};

// Delete customer site
const deleteCustomerSite = async (req, res) => {
  try {
    if (!mongoose.Types.ObjectId.isValid(req.params.id)) {
      return res.status(400).json({
        success: false,
        message: "Invalid customer site ID",
      });
    }

    const result =
      await deleteCustomerSiteService(req.params.id);

    res.status(200).json({
      success: true,
      message: result.message,
    });
  } catch (error) {
    if (error.message === "Invalid customer site ID") {
      return res.status(400).json({
        success: false,
        message: error.message,
      });
    }

    if (error.message === "Customer site not found") {
      return res.status(404).json({
        success: false,
        message: error.message,
      });
    }

    if (
      error.message ===
      "Customer site cannot be deleted because it is already used in business records. Deactivate it instead."
    ) {
      return res.status(400).json({
        success: false,
        message: error.message,
      });
    }

    res.status(500).json({
      success: false,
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