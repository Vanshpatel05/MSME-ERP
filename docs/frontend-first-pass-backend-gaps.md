# Frontend First-Pass Backend Gaps

This note records workflows the frontend does not invent because the current backend contract does not support them.

- **Labour transactions:** the frontend uses `POST /api/labour-transactions` to expose the existing service operation for daily income/deposit and amount-taken entries. The backend service assigns the labour's registered branch and updates `labourWithdrawals` on the branch daily book for withdrawals. No earning-source field is added.
- **Stock transfer acceptance:** `POST /api/stock-transfers` immediately decreases source stock and increases destination stock in one backend transaction. The model has no status field and there is no accept/receive endpoint. The frontend therefore treats creation as an immediate completed move and does not offer an acceptance action.
- **Stock receipt number:** the `StockReceipt` model has no receipt-number field and the read/create endpoints do not return a separate human-readable receipt number. The frontend identifies entries by their date/branch and does not display MongoDB IDs as receipt numbers.
- **Payment reference and notes:** the receive-payment controller accepts `referenceNumber` and `notes`, but the service does not pass them into payment creation and the `Payment` model has no corresponding fields. The frontend does not claim those values are persisted.
- **Expense notes:** the `Expense` model and create route support branch, date, category, amount, and payment mode only. The frontend does not collect notes as if they would be saved.
- **Daily book editing:** daily-book routes are read-only. The frontend displays backend-maintained books and does not implement a separate client-side close/edit workflow.

Sales returns are supported by `GET /api/sales-returns/sale/:saleId/returnable` and `POST /api/sales-returns`; the frontend uses those operations for original-invoice-linked returns and lets the backend apply financial and stock adjustments.
