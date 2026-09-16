require("dotenv").config();

const express = require("express");
const helmet = require("helmet");
const cors = require("cors");
const rateLimit = require("express-rate-limit");

const connectDB = require("./config/db");

const authRoutes = require("./routes/auth.routes");
const authenticateToken = require("./middleware/auth.middleware");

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
const PORT = process.env.PORT || 5000;

/*
|--------------------------------------------------------------------------
| Security Middleware
|--------------------------------------------------------------------------
*/

// Adds common security-related HTTP headers.
app.use(helmet());

// Allow cross-origin requests.
// Flutter mobile/desktop development does not require a specific browser
// origin, so we keep this permissive for now.
app.use(
  cors({
    origin: true,
  })
);

// Limit JSON request size to prevent unnecessarily large payloads.
app.use(express.json({ limit: "1mb" }));

/*
|--------------------------------------------------------------------------
| Public Routes
|--------------------------------------------------------------------------
*/

app.get("/", (req, res) => {
  res.status(200).json({
    success: true,
    message: "Dipika Cement Depo Backend is running!",
  });
});

/*
|--------------------------------------------------------------------------
| Authentication
|--------------------------------------------------------------------------
*/

// Login-specific rate limiter.
// This protects the login endpoint from repeated brute-force attempts.
const loginLimiter = rateLimit({
  windowMs: 15 * 60 * 1000,
  limit: 20,
  standardHeaders: "draft-7",
  legacyHeaders: false,
  message: {
    success: false,
    message: "Too many login attempts. Please try again later.",
  },
});

app.use("/api/auth/login", loginLimiter);
app.use("/api/auth", authRoutes);

/*
|--------------------------------------------------------------------------
| Protected Routes
|--------------------------------------------------------------------------
*/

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

/*
|--------------------------------------------------------------------------
| 404 Handler
|--------------------------------------------------------------------------
*/

app.use((req, res) => {
  res.status(404).json({
    success: false,
    message: `Route not found: ${req.method} ${req.originalUrl}`,
  });
});

/*
|--------------------------------------------------------------------------
| Global Error Handler
|--------------------------------------------------------------------------
*/

app.use((error, req, res, next) => {
  console.error("Unhandled server error:", error);

  // Invalid JSON body
  if (
    error instanceof SyntaxError &&
    error.status === 400 &&
    "body" in error
  ) {
    return res.status(400).json({
      success: false,
      message: "Invalid JSON request body",
    });
  }

  // JSON payload too large
  if (error.type === "entity.too.large") {
    return res.status(413).json({
      success: false,
      message: "Request body is too large",
    });
  }

  const statusCode = error.statusCode || error.status || 500;

  return res.status(statusCode).json({
    success: false,
    message:
      statusCode === 500
        ? "Internal server error"
        : error.message || "Request failed",
  });
});

/*
|--------------------------------------------------------------------------
| Server Startup
|--------------------------------------------------------------------------
*/

let server;

async function startServer() {
  try {
    await connectDB();

    server = app.listen(PORT, () => {
      console.log(`Server running on port ${PORT}`);
    });
  } catch (error) {
    console.error("Failed to start server:", error);
    process.exit(1);
  }
}

/*
|--------------------------------------------------------------------------
| Graceful Shutdown
|--------------------------------------------------------------------------
*/

function shutdown(signal) {
  console.log(`${signal} received. Shutting down server...`);

  if (!server) {
    process.exit(0);
    return;
  }

  server.close(() => {
    console.log("HTTP server closed.");
    process.exit(0);
  });
}

process.on("SIGINT", () => shutdown("SIGINT"));
process.on("SIGTERM", () => shutdown("SIGTERM"));

startServer();