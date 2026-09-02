const CustomerLedger = require("../models/customerLedger.model");

const createLedgerEntry = async ({
  customerId,
  transactionDate,
  transactionType,
  referenceId,
  debit,
  credit,
  createdBy,
  session,
}) => {
  const ledgerEntry = await CustomerLedger.create(
    [
      {
        customerId,
        transactionDate,
        transactionType,
        referenceId,
        debit,
        credit,
        createdBy,
      },
    ],
    { session }
  );

  return ledgerEntry[0];
};

const getCustomerLedger = async (customerId) => {
  return await CustomerLedger.find({
    customerId,
  }).sort({
    transactionDate: 1,
  });
};

module.exports = {
  createLedgerEntry,
  getCustomerLedger,
};