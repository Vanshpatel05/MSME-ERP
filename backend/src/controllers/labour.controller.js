const Labour = require("../models/labour.model");

// Get all labour
const getLabours = async (req, res) => {
  try {
    const labours = await Labour.find();

    res.status(200).json(labours);
  } catch (error) {
    res.status(500).json({
      message: "Failed to fetch labour",
      error: error.message,
    });
  }
};

// Get one labour
const getLabourById = async (req, res) => {
  try {
    const labour = await Labour.findById(req.params.id);

    if (!labour) {
      return res.status(404).json({
        message: "Labour not found",
      });
    }

    res.status(200).json(labour);
  } catch (error) {
    res.status(500).json({
      message: "Failed to fetch labour",
      error: error.message,
    });
  }
};

// Get labour belonging to a branch
const getLabourByBranch = async (req, res) => {
  try {
    const labours = await Labour.find({
      branchId: req.params.branchId,
    });

    res.status(200).json(labours);
  } catch (error) {
    res.status(500).json({
      message: "Failed to fetch branch labour",
      error: error.message,
    });
  }
};

// Create labour
const createLabour = async (req, res) => {
  try {
    const labour = await Labour.create(req.body);

    res.status(201).json(labour);
  } catch (error) {
    res.status(500).json({
      message: "Failed to create labour",
      error: error.message,
    });
  }
};

// Update labour
const updateLabour = async (req, res) => {
  try {
    const labour = await Labour.findByIdAndUpdate(
      req.params.id,
      req.body,
      {
        new: true,
        runValidators: true,
      }
    );

    if (!labour) {
      return res.status(404).json({
        message: "Labour not found",
      });
    }

    res.status(200).json(labour);
  } catch (error) {
    res.status(500).json({
      message: "Failed to update labour",
      error: error.message,
    });
  }
};

// Delete labour
const deleteLabour = async (req, res) => {
  try {
    const labour = await Labour.findByIdAndDelete(req.params.id);

    if (!labour) {
      return res.status(404).json({
        message: "Labour not found",
      });
    }

    res.status(200).json({
      message: "Labour deleted successfully",
    });
  } catch (error) {
    res.status(500).json({
      message: "Failed to delete labour",
      error: error.message,
    });
  }
};

module.exports = {
  getLabours,
  getLabourById,
  getLabourByBranch,
  createLabour,
  updateLabour,
  deleteLabour,
};