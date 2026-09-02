const Payment = require("../models/payment.model");

const createPayment = async ({
  paymentData,
  session,
}) => {
  const payment = await Payment.create(
    [paymentData],
    { session }
  );

  return payment[0];
};

const getPaymentsByCustomer = async (customerId) => {
  return await Payment.find({
    customerId,
  }).sort({
    paymentDate: -1,
  });
};

const getPaymentsBySale = async (saleId) => {
  return await Payment.find({
    saleId,
  }).sort({
    paymentDate: -1,
  });
};

module.exports = {
  createPayment,
  getPaymentsByCustomer,
  getPaymentsBySale,
};