---
phase: 1
plan: 3
wave: 2
depends_on:
  - 1
gap_closure: false
---

# Plan 1.3: Core Module Workflows & Backend Consistency

## Objective
Complete and stabilize end-to-end operational workflows across all remaining business modules using existing backend capabilities: Orders & Deliveries, Sales Returns, Receive Payment, Expenses, Labour, Daily Books, and Multi-Branch Logistics (Stock Receipts & Transfers). Ensure backend-authoritative values are consistently reflected across both branches `DCD-01` and `DCD-02`.

## Context
- .gsd/SPEC.md
- .gsd/DECISIONS.md
- .gsd/ARCHITECTURE.md
- `docs/frontend-first-pass-backend-gaps.md`
- `frontend/lib/screens/orders/orders_screen.dart`
- `frontend/lib/screens/sales/sales_return_screen.dart`
- `frontend/lib/screens/operations/daily_books_screen.dart`
- `frontend/lib/screens/operations/expenses_screen.dart`
- `frontend/lib/screens/operations/labour_screen.dart`
- `frontend/lib/screens/operations/stock_transfers_screen.dart`
- `frontend/lib/screens/operations/stock_receipts_screen.dart`
- `backend/src/models/payment.model.js`
- `backend/src/services/payment.service.js`
- `backend/src/models/expense.model.js`

## Tasks

<task type="auto">
  <name>Complete Orders & Delivery, Sales Returns, and Payment Persistence Workflows</name>
  <files>
    frontend/lib/screens/orders/orders_screen.dart
    frontend/lib/screens/sales/sales_return_screen.dart
    backend/src/models/payment.model.js
    backend/src/services/payment.service.js
    frontend/lib/screens/customers/receive_payment_screen.dart
  </files>
  <action>
    1. Orders & Deliveries:
       - Ensure `orders_screen.dart` supports filtering by branch (`DCD-01` / `DCD-02`), viewing order items, and executing delivery transition to sale via `POST /api/orders/:id/deliver`.
       - Update order status chip transitions (Pending -> In Progress -> Delivered).
    2. Sales Returns:
       - In `sales_return_screen.dart`: query `GET /api/sales-returns/sale/:saleId/returnable` to populate original invoice line items and maximum allowable return quantities.
       - Allow cashier to input return quantities, calculate refund/credit, and submit to `POST /api/sales-returns`.
    3. Payment Contract & Persistence:
       - Update `backend/src/models/payment.model.js` and `backend/src/services/payment.service.js` so that `referenceNumber` and `notes` passed from the controller are persisted onto the Payment document.
       - Ensure `receive_payment_screen.dart` records customer payments against the ledger with reference numbers, notes, and payment mode (Cash, UPI, Bank).
    AVOID: Altering the core payment schema types or bypassing the transaction session.
    USE: Existing Mongoose session and existing `createPayment` service functions.
  </action>
  <verify>
    node -e "const p = require('./backend/src/models/payment.model'); console.log('Payment schema verified');"
  </verify>
  <done>
    Orders can be delivered, sales returns query returnable limits and post cleanly, and payments persist reference numbers and notes.
  </done>
</task>

<task type="auto">
  <name>Complete Daily Books, Labour, Expenses, and Multi-Branch Logistics Workflows</name>
  <files>
    frontend/lib/screens/operations/daily_books_screen.dart
    frontend/lib/screens/operations/expenses_screen.dart
    frontend/lib/screens/operations/labour_screen.dart
    frontend/lib/screens/operations/stock_transfers_screen.dart
    frontend/lib/screens/operations/stock_receipts_screen.dart
    backend/src/models/expense.model.js
  </files>
  <action>
    1. Daily Books Reconciliations:
       - Ensure `daily_books_screen.dart` strictly filters by active branch (`DCD-01` vs `DCD-02`).
       - Display backend-authoritative opening balance, cash sales, collections, expenses, refunds, labour withdrawals, and closing balance.
    2. Expense Tracking & Notes Support:
       - In `backend/src/models/expense.model.js`: add optional `notes: { type: String, trim: true }` field to support expense memos.
       - In `expenses_screen.dart`: add notes text input field and persist it with branch, category, amount, and payment mode.
    3. Labour & Logistics:
       - Ensure `labour_screen.dart` handles worker roster, daily pay logging, and amount withdrawals.
       - In `stock_transfers_screen.dart`: validate source branch has sufficient stock, select destination branch (`DCD-01` <-> `DCD-02`), and submit transfer.
       - In `stock_receipts_screen.dart`: display receipts by date and branch, recording inward stock from factory/suppliers.
    AVOID: Inventing fake client-side balance calculations for daily books.
    USE: Backend-calculated balances and daily book entries.
  </action>
  <verify>
    node -e "const exp = require('./backend/src/models/expense.model'); console.log('Expense schema verified');"
  </verify>
  <done>
    Daily books display accurate branch drawer balances, expenses support notes, and stock transfers cleanly move stock between DCD-01 and DCD-02.
  </done>
</task>

## Must-Haves
After all tasks complete, verify:
- [ ] Order delivery workflow executes and links to sale.
- [ ] Sales return respects returnable item limits.
- [ ] Payments record reference numbers and notes in MongoDB.
- [ ] Expenses record category, amount, payment mode, and optional notes.
- [ ] Daily books reflect backend-authoritative totals for DCD-01 and DCD-02.

## Success Criteria
- [ ] All tasks verified passing.
- [ ] No regression in backend startup or frontend operations.
