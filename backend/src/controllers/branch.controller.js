const mongoose = require("mongoose");

const {
  getAllBranches,
  getBranchById: getBranchByIdService,
  createBranch: createBranchService,
  updateBranch: updateBranchService,
  deleteBranch: deleteBranchService,
} = require("../services/branch.service");

// Get all branches
const getBranches = async (req, res) => {
  try {
    const branches = await getAllBranches();

    res.status(200).json(branches);
  } catch (error) {
    res.status(500).json({
      message: "Failed to fetch branches",
      error: error.message,
    });
  }
};

// Get one branch
const getBranchById = async (req, res) => {
  try {
    if (!mongoose.Types.ObjectId.isValid(req.params.id)) {
      return res.status(400).json({
        message: "Invalid branch ID",
      });
    }

    const branch = await getBranchByIdService(req.params.id);

    res.status(200).json(branch);
  } catch (error) {
    if (error.message === "Invalid branch ID") {
      return res.status(400).json({
        message: error.message,
      });
    }

    if (error.message === "Branch not found") {
      return res.status(404).json({
        message: error.message,
      });
    }

    res.status(500).json({
      message: "Failed to fetch branch",
      error: error.message,
    });
  }
};

// Create a branch
const createBranch = async (req, res) => {
  try {
    const branch = await createBranchService(req.body);

    res.status(201).json(branch);
  } catch (error) {
    const clientErrors = [
      "Branch name is required",
      "Branch code is required",
      "Branch address is required",
      "Branch code already exists",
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
      message: "Failed to create branch",
      error: error.message,
    });
  }
};

// Update a branch
const updateBranch = async (req, res) => {
  try {
    if (!mongoose.Types.ObjectId.isValid(req.params.id)) {
      return res.status(400).json({
        message: "Invalid branch ID",
      });
    }

    const branch = await updateBranchService(
      req.params.id,
      req.body
    );

    res.status(200).json(branch);
  } catch (error) {
    const clientErrors = [
      "Invalid branch ID",
      "Branch not found",
      "Branch name cannot be empty",
      "Branch code cannot be empty",
      "Branch address cannot be empty",
      "Branch code already exists",
    ];

    if (
      clientErrors.includes(error.message) ||
      error.code === 11000
    ) {
      const statusCode =
        error.message === "Branch not found" ? 404 : 400;

      return res.status(statusCode).json({
        message: error.message,
      });
    }

    res.status(500).json({
      message: "Failed to update branch",
      error: error.message,
    });
  }
};

// Delete a branch
const deleteBranch = async (req, res) => {
  try {
    if (!mongoose.Types.ObjectId.isValid(req.params.id)) {
      return res.status(400).json({
        message: "Invalid branch ID",
      });
    }

    const result = await deleteBranchService(req.params.id);

    res.status(200).json(result);
  } catch (error) {
    if (error.message === "Invalid branch ID") {
      return res.status(400).json({
        message: error.message,
      });
    }

    if (error.message === "Branch not found") {
      return res.status(404).json({
        message: error.message,
      });
    }

    if (
      error.message ===
      "Branch cannot be deleted because business history exists. Deactivate the branch instead."
    ) {
      return res.status(400).json({
        message: error.message,
      });
    }

    res.status(500).json({
      message: "Failed to delete branch",
      error: error.message,
    });
  }
};

module.exports = {
  getBranches,
  getBranchById,
  createBranch,
  updateBranch,
  deleteBranch,
};