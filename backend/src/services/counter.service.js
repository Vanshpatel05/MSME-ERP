const Counter = require("../models/counter.model");

const getNextInvoiceNumber = async (session) => {
  const counter = await Counter.findOneAndUpdate(
    { _id: "invoice" },
    { $inc: { sequenceValue: 1 } },
    {
      new: true,
      upsert: true,
      session,
    }
  );

  const sequenceNumber = counter.sequenceValue;

  return `DCD-INV-${String(sequenceNumber).padStart(6, "0")}`;
};

module.exports = {
  getNextInvoiceNumber,
};
