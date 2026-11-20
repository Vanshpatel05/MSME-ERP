const {
  getAllCustomers,
  getCustomerById: getCustomerByIdService,
  createCustomer: createCustomerService,
  updateCustomer: updateCustomerService,
  deleteCustomer: deleteCustomerService,
} = require("../services/customer.service");

// --------------------------------------------------
// Get All Customers
// --------------------------------------------------

const getCustomers = async (req, res) => {
  try {
    const customers = await getAllCustomers();

    res.status(200).json({
      success: true,
      data: customers,
    });
  } catch (error) {
    res.status(500).json({
      success: false,
      message: "Failed to fetch customers",
      error: error.message,
    });
  }
};

// --------------------------------------------------
// Get Customer By ID
// --------------------------------------------------

const getCustomerById = async (req, res) => {
  try {
    const customer =
      await getCustomerByIdService(req.params.id);

    res.status(200).json({
      success: true,
      data: customer,
  });
  } catch (error) {
    if (
      error.message === "Invalid customer ID"
    ) {
      return res.status(400).json({
        message: error.message,
      });
    }

    if (
      error.message === "Customer not found"
    ) {
      return res.status(404).json({
        message: error.message,
      });
    }

    res.status(500).json({
      message: "Failed to fetch customer",
      error: error.message,
    });
  }
};

// --------------------------------------------------
// Create Customer
// --------------------------------------------------

const createCustomer = async (req, res) => {
  try {
    const customer =
      await createCustomerService(req.body);

    res.status(201).json(customer);
  } catch (error) {
    if (
      error.name === "ValidationError" ||
      error.code === 11000 ||
      error.message.includes("required") ||
      error.message.includes("already exists")
    ) {
      return res.status(400).json({
        message:
          error.code === 11000
            ? "Customer with the same unique value already exists"
            : error.message,
      });
    }

    res.status(500).json({
      message: "Failed to create customer",
      error: error.message,
    });
  }
};

// --------------------------------------------------
// Update Customer
// --------------------------------------------------

const updateCustomer = async (req, res) => {
  try {
    const customer =
      await updateCustomerService(
        req.params.id,
        req.body
      );

    res.status(200).json(customer);
  } catch (error) {
    if (
      error.message === "Invalid customer ID"
    ) {
      return res.status(400).json({
        message: error.message,
      });
    }

    if (
      error.message === "Customer not found"
    ) {
      return res.status(404).json({
        message: error.message,
      });
    }

    if (
      error.name === "ValidationError" ||
      error.code === 11000 ||
      error.message.includes("required") ||
      error.message.includes("empty") ||
      error.message.includes("already exists")
    ) {
      return res.status(400).json({
        message:
          error.code === 11000
            ? "Customer with the same unique value already exists"
            : error.message,
      });
    }

    res.status(500).json({
      message: "Failed to update customer",
      error: error.message,
    });
  }
};

// --------------------------------------------------
// Delete Customer
// --------------------------------------------------

const deleteCustomer = async (req, res) => {
  try {
    const result =
      await deleteCustomerService(
        req.params.id
      );

    res.status(200).json(result);
  } catch (error) {
    if (
      error.message === "Invalid customer ID"
    ) {
      return res.status(400).json({
        message: error.message,
      });
    }

    if (
      error.message === "Customer not found"
    ) {
      return res.status(404).json({
        message: error.message,
      });
    }

    if (
      error.message.includes(
        "cannot be deleted"
      )
    ) {
      return res.status(400).json({
        message: error.message,
      });
    }

    res.status(500).json({
      message: "Failed to delete customer",
      error: error.message,
    });
  }
};

module.exports = {
  getCustomers,
  getCustomerById,
  createCustomer,
  updateCustomer,
  deleteCustomer,
};