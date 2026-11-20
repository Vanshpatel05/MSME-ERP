const mongoose = require("mongoose");

const {
  getDailyBooks: getDailyBooksService,
  getDailyBookById: getDailyBookByIdService,
  getDailyBooksByBranch: getDailyBooksByBranchService,
} = require("../services/dailyBook.service");

// --------------------------------------------------
// GET ALL DAILY BOOKS
// --------------------------------------------------

const getDailyBooks = async (req, res) => {
  try {
    const dailyBooks = await getDailyBooksService(req.query);

    res.status(200).json(dailyBooks);
  } catch (error) {
    res.status(500).json({
      message: "Failed to fetch daily books",
      error: error.message,
    });
  }
};

// --------------------------------------------------
// GET DAILY BOOK BY ID
// --------------------------------------------------

const getDailyBookById = async (req, res) => {
  try {
    if (!mongoose.Types.ObjectId.isValid(req.params.id)) {
      return res.status(400).json({
        message: "Invalid daily book ID",
      });
    }

    const dailyBook =
      await getDailyBookByIdService(req.params.id);

    res.status(200).json(dailyBook);
  } catch (error) {
    if (error.message === "Daily book not found") {
      return res.status(404).json({
        message: error.message,
      });
    }

    if (error.message === "Invalid daily book ID") {
      return res.status(400).json({
        message: error.message,
      });
    }

    res.status(500).json({
      message: "Failed to fetch daily book",
      error: error.message,
    });
  }
};

// --------------------------------------------------
// GET DAILY BOOKS BY BRANCH
// --------------------------------------------------

const getDailyBooksByBranch = async (req, res) => {
  try {
    if (!mongoose.Types.ObjectId.isValid(req.params.branchId)) {
      return res.status(400).json({
        message: "Invalid branch ID",
      });
    }

    const dailyBooks =
      await getDailyBooksByBranchService(
        req.params.branchId
      );

    res.status(200).json(dailyBooks);
  } catch (error) {
    if (
      error.message === "Invalid branch ID" ||
      error.message === "Branch not found"
    ) {
      return res.status(400).json({
        message: error.message,
      });
    }

    res.status(500).json({
      message: "Failed to fetch branch daily books",
      error: error.message,
    });
  }
};

module.exports = {
  getDailyBooks,
  getDailyBookById,
  getDailyBooksByBranch,
};