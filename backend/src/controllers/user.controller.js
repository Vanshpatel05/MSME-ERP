const mongoose = require("mongoose");

const {
  getAllUsers,
  getUserById: getUserByIdService,
  createUser: createUserService,
  updateUser: updateUserService,
  deleteUser: deleteUserService,
} = require("../services/user.service");

// Get all users
const getUsers = async (req, res) => {
  try {
    const users = await getAllUsers();

    res.status(200).json(users);
  } catch (error) {
    res.status(500).json({
      message: "Failed to fetch users",
      error: error.message,
    });
  }
};

// Get one user
const getUserById = async (req, res) => {
  try {
    if (!mongoose.Types.ObjectId.isValid(req.params.id)) {
      return res.status(400).json({
        message: "Invalid user ID",
      });
    }

    const user = await getUserByIdService(req.params.id);

    res.status(200).json(user);
  } catch (error) {
    if (error.message === "Invalid user ID") {
      return res.status(400).json({
        message: error.message,
      });
    }

    if (error.message === "User not found") {
      return res.status(404).json({
        message: error.message,
      });
    }

    res.status(500).json({
      message: "Failed to fetch user",
      error: error.message,
    });
  }
};

// Create a user
const createUser = async (req, res) => {
  try {
    const user = await createUserService(req.body);

    res.status(201).json(user);
  } catch (error) {
    const clientErrors = [
      "Employee code is required",
      "Name is required",
      "Phone is required",
      "Password is required",
      "Password must be at least 6 characters",
      "Role is required",
      "Employee code already exists",
      "Phone number already exists",
    ];

    if (
      clientErrors.includes(error.message) ||
      error.code === 11000
    ) {
      return res.status(400).json({
        message: error.message,
      });
    }

    res.status(500).json({
      message: "Failed to create user",
      error: error.message,
    });
  }
};

// Update a user
const updateUser = async (req, res) => {
  try {
    if (!mongoose.Types.ObjectId.isValid(req.params.id)) {
      return res.status(400).json({
        message: "Invalid user ID",
      });
    }

    const user = await updateUserService(
      req.params.id,
      req.body
    );

    res.status(200).json(user);
  } catch (error) {
    const clientErrors = [
      "Invalid user ID",
      "User not found",
      "Employee code cannot be empty",
      "Name cannot be empty",
      "Phone cannot be empty",
      "Password cannot be empty",
      "Password must be at least 6 characters",
      "Role cannot be empty",
      "Employee code already exists",
      "Phone number already exists",
    ];

    if (
      clientErrors.includes(error.message) ||
      error.code === 11000
    ) {
      const statusCode =
        error.message === "User not found" ? 404 : 400;

      return res.status(statusCode).json({
        message: error.message,
      });
    }

    res.status(500).json({
      message: "Failed to update user",
      error: error.message,
    });
  }
};

// Delete a user
const deleteUser = async (req, res) => {
  try {
    if (!mongoose.Types.ObjectId.isValid(req.params.id)) {
      return res.status(400).json({
        message: "Invalid user ID",
      });
    }

    const result = await deleteUserService(req.params.id);

    res.status(200).json(result);
  } catch (error) {
    if (error.message === "Invalid user ID") {
      return res.status(400).json({
        message: error.message,
      });
    }

    if (error.message === "User not found") {
      return res.status(404).json({
        message: error.message,
      });
    }

    res.status(500).json({
      message: "Failed to delete user",
      error: error.message,
    });
  }
};

module.exports = {
  getUsers,
  getUserById,
  createUser,
  updateUser,
  deleteUser,
};