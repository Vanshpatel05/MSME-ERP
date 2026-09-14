require("dotenv").config();

const express = require("express");
const connectDB = require("./config/db");

const { authenticateToken } = require("./middleware/auth.middleware");

const authRoutes = require("./routes/auth.routes");

const branchRoutes = require("./routes/branch.routes");
const customerRoutes = require("./routes/customer.routes");
const customerLedgerRoutes = require("./routes/customerLedger.routes");
const customerSiteRoutes = require("./routes/customerSite.routes");
const dailyBookRoutes = require("./routes/dailyBook.routes");
const expenseRoutes = require("./routes/expense.routes");
const inventoryRoutes = require("./routes/inventory.routes");
const inventoryTransactionRoutes = require("./routes/inventoryTransaction.routes");
const labourRoutes = require("./routes/labour.routes");
const labourTransactionRoutes = require("./routes/labourTransaction.routes");
const orderRoutes = require("./routes/order.routes");
const orderItemRoutes = require("./routes/orderItem.routes");
const paymentRoutes = require("./routes/payment.routes");
const productRoutes = require("./routes/product.routes");
const purchaseRoutes = require("./routes/purchase.routes");
const purchaseItemRoutes = require("./routes/purchaseItem.routes");
const saleRoutes = require("./routes/sale.routes");
const saleItemRoutes = require("./routes/saleItem.routes");
const salesReturnRoutes = require("./routes/salesReturn.routes");
const stockReceiptRoutes = require("./routes/stockReceipt.routes");
const stockReceiptItemRoutes = require("./routes/stockReceiptItem.routes");
const stockTransferRoutes = require("./routes/stockTransfer.routes");
const stockTransferItemRoutes = require("./routes/stockTransferItem.routes");
const supplierRoutes = require("./routes/supplier.routes");
const userRoutes = require("./routes/user.routes");

const app = express();

app.use(express.json());

const PORT = process.env.PORT || 5000;

connectDB();

app.get("/", (req, res) => {
  res.send("Dipika Cement Depo Backend is running!");
});

// Public authentication route
app.use("/api/auth", authRoutes);

// Everything below this point requires a valid JWT
app.use(authenticateToken);

app.use("/api/branches", branchRoutes);
app.use("/api/customers", customerRoutes);
app.use("/api/customer-ledger", customerLedgerRoutes);
app.use("/api/customer-sites", customerSiteRoutes);
app.use("/api/daily-books", dailyBookRoutes);
app.use("/api/expenses", expenseRoutes);
app.use("/api/inventory", inventoryRoutes);
app.use("/api/inventory-transactions", inventoryTransactionRoutes);
app.use("/api/labour", labourRoutes);
app.use("/api/labour-transactions", labourTransactionRoutes);
app.use("/api/orders", orderRoutes);
app.use("/api/order-items", orderItemRoutes);
app.use("/api/payments", paymentRoutes);
app.use("/api/products", productRoutes);
app.use("/api/purchases", purchaseRoutes);
app.use("/api/purchase-items", purchaseItemRoutes);
app.use("/api/sales", saleRoutes);
app.use("/api/sale-items", saleItemRoutes);
app.use("/api/sales-returns", salesReturnRoutes);
app.use("/api/stock-receipts", stockReceiptRoutes);
app.use("/api/stock-receipt-items", stockReceiptItemRoutes);
app.use("/api/stock-transfers", stockTransferRoutes);
app.use("/api/stock-transfer-items", stockTransferItemRoutes);
app.use("/api/suppliers", supplierRoutes);
app.use("/api/users", userRoutes);

app.listen(PORT, () => {
  console.log(`Server running on port ${PORT}`);
});