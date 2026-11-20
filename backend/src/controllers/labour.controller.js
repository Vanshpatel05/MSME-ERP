const labourService = require("../services/labour.service");

// Get all labour
const getLabours = async (req, res, next) => {
  try {
    const labours = await labourService.getLabours();

    return res.status(200).json({
      success: true,
      data: labours,
    });
  } catch (error) {
    next(error);
  }
};

// Get one labour
const getLabourById = async (req, res, next) => {
  try {
    const labour = await labourService.getLabourById(req.params.id);

    return res.status(200).json({
      success: true,
      data: labour,
    });
  } catch (error) {
    next(error);
  }
};

// Get labour belonging to a branch
const getLabourByBranch = async (req, res, next) => {
  try {
    const labours = await labourService.getLaboursByBranch(
      req.params.branchId
    );

    return res.status(200).json({
      success: true,
      data: labours,
    });
  } catch (error) {
    next(error);
  }
};

// Create labour
const createLabour = async (req, res, next) => {
  try {
    const labour = await labourService.createLabour(req.body);

    return res.status(201).json({
      success: true,
      data: labour,
    });
  } catch (error) {
    next(error);
  }
};

// Update labour
const updateLabour = async (req, res, next) => {
  try {
    const labour = await labourService.updateLabour(
      req.params.id,
      req.body
    );

    return res.status(200).json({
      success: true,
      data: labour,
    });
  } catch (error) {
    next(error);
  }
};

// Delete labour
const deleteLabour = async (req, res, next) => {
  try {
    const result = await labourService.deleteLabour(req.params.id);

    return res.status(200).json({
      success: true,
      message: "Labour deleted successfully",
      data: result,
    });
  } catch (error) {
    next(error);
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
