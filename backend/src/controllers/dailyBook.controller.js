const DailyBook = require("../models/dailyBook.model");

const getDailyBooks = async (req, res) => {
  try {
    const dailyBooks = await DailyBook.find();

    res.status(200).json(dailyBooks);
  } catch (error) {
    res.status(500).json({
      message: "Failed to fetch daily books",
      error: error.message,
    });
  }
};

const getDailyBookById = async (req, res) => {
  try {
    const dailyBook = await DailyBook.findById(req.params.id);

    if (!dailyBook) {
      return res.status(404).json({
        message: "Daily book not found",
      });
    }

    res.status(200).json(dailyBook);
  } catch (error) {
    res.status(500).json({
      message: "Failed to fetch daily book",
      error: error.message,
    });
  }
};

const getDailyBooksByBranch = async (req, res) => {
  try {
    const dailyBooks = await DailyBook.find({
      branchId: req.params.branchId,
    }).sort({
      bookDate: -1,
    });

    res.status(200).json(dailyBooks);
  } catch (error) {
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