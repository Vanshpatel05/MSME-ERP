const Branch = require("../models/branch.model");

// Get all branches
const getBranches = async (req, res) => {
  try {
    const branches = await Branch.find();

    res.status(200).json(branches);
  } catch (error) {
    res.status(500).json({
      message: "Failed to fetch branches",
      error: error.message,
    });
  }
};

// Get one branch by ID
const getBranchById = async (req, res) => {
  try {
    const branch = await Branch.findById(req.params.id);

    if (!branch) {
      return res.status(404).json({
        message: "Branch not found",
      });
    }

    res.status(200).json(branch);
  } catch (error) {
    res.status(500).json({
      message: "Failed to fetch branch",
      error: error.message,
    });
  }
};

// Create a branch
const createBranch = async (req, res) => {
  try {
    const branch = await Branch.create(req.body);

    res.status(201).json(branch);
  } catch (error) {
    res.status(500).json({
      message: "Failed to create branch",
      error: error.message,
    });
  }
};

// Update a branch
const updateBranch = async (req, res) => {
  try {
    const branch = await Branch.findByIdAndUpdate(
      req.params.id,
      req.body,
      {
        new: true,
        runValidators: true,
      }
    );

    if (!branch) {
      return res.status(404).json({
        message: "Branch not found",
      });
    }

    res.status(200).json(branch);
  } catch (error) {
    res.status(500).json({
      message: "Failed to update branch",
      error: error.message,
    });
  }
};

// Delete a branch
const deleteBranch = async (req, res) => {
  try {
    const branch = await Branch.findByIdAndDelete(req.params.id);

    if (!branch) {
      return res.status(404).json({
        message: "Branch not found",
      });
    }

    res.status(200).json({
      message: "Branch deleted successfully",
    });
  } catch (error) {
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