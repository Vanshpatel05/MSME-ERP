const DailyBook = require("../models/dailyBook.model");

const getOrCreateDailyBook = async ({
  branchId,
  bookDate,
  session,
}) => {
  let dailyBook = await DailyBook.findOne({
    branchId,
    bookDate,
  }).session(session);

  if (!dailyBook) {
    dailyBook = await DailyBook.create(
      [
        {
          branchId,
          bookDate,
          cashSales: 0,
          creditSales: 0,
          cashReceived: 0,
          upiReceived: 0,
          bankReceived: 0,
          otherReceived: 0,
          totalSales: 0,
          totalCollections: 0,
          totalExpenses: 0,
          closingBalance: 0,
          status: "open",
        },
      ],
      { session }
    );

    dailyBook = dailyBook[0];
  }

  return dailyBook;
};

const updateDailyBook = async ({
  branchId,
  bookDate,
  updates,
  session,
}) => {
  const dailyBook = await getOrCreateDailyBook({
    branchId,
    bookDate,
    session,
  });

  Object.keys(updates).forEach((key) => {
    dailyBook[key] = updates[key];
  });

  dailyBook.updatedAt = new Date();

  await dailyBook.save({ session });

  return dailyBook;
};

module.exports = {
  getOrCreateDailyBook,
  updateDailyBook,
};