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
Complete and stabilize end-to-end operational workflows across core business modules adhering strictly to DCD's existing business rules:
1. **Orders & Deliveries**: Follow the existing DCD model where a Sale creates the Order/Delivery tracking workflow. Do not introduce an independent Order -> Sale creation. Provide delivery tracking, address verification, and delivery completion (`/orders/:id/deliver`).
2. **Stock Transfer Acceptance Lifecycle**: Document the backend contract gap (previously an immediate dual-stock move without status) and implement the smallest necessary backend change: add `status` (`pending`, `completed`), decrease source branch stock on dispatch, and introduce an accept endpoint (`POST /api/stock-transfers/:id/accept`) for the destination branch to receive stock.
3. **Daily Books**: Preserve branch-specific tracking for `DCD-01` and `DCD-02` by displaying backend-authoritative daily book metrics without introducing unrequested reconciliation, manager sign-off, or audit workflows.
4. **Payment & Expense Notes**: Verify existing backend contracts; payment already supports `referenceNumber` and `notes`. Add optional `notes` to `Expense` model and service.

## Context
- .gsd/SPEC.md
- .gsd/DECISIONS.md
- .gsd/ARCHITECTURE.md
- `docs/frontend-first-pass-backend-gaps.md`
- `backend/src/models/order.model.js`
- `backend/src/services/order.service.js`
- `backend/src/models/stockTransfer.model.js`
- `backend/src/services/stockTransfer.service.js`
- `backend/src/controllers/stockTransfer.controller.js`
- `backend/src/routes/stockTransfer.routes.js`
- `backend/src/models/payment.model.js`
- `backend/src/services/payment.service.js`
- `backend/src/models/expense.model.js`
- `backend/src/services/expense.service.js`
- `frontend/lib/screens/orders/orders_screen.dart`
- `frontend/lib/screens/sales/sales_return_screen.dart`
- `frontend/lib/screens/operations/stock_transfers_screen.dart`
- `frontend/lib/screens/operations/daily_books_screen.dart`
- `frontend/lib/screens/operations/expenses_screen.dart`
- `frontend/lib/screens/customers/receive_payment_screen.dart`

## Tasks

<task type="auto">
  <name>Align Orders Delivery Lifecycle & Implement Real Backend Stock Transfer Acceptance</name>
  <files>
    backend/src/models/stockTransfer.model.js
    backend/src/services/stockTransfer.service.js
    backend/src/controllers/stockTransfer.controller.js
    backend/src/routes/stockTransfer.routes.js
    frontend/lib/screens/orders/orders_screen.dart
    frontend/lib/screens/operations/stock_transfers_screen.dart
    frontend/lib/screens/sales/sales_return_screen.dart
  </files>
  <action>
    1. Orders & Deliveries Lifecycle (Existing DCD Model):
       - Respect the existing rule: Sales create Orders when delivery is required (`Order.saleId` is required).
       - In `orders_screen.dart`: display orders created from sales, showing delivery address, delivery charges, customer, linked invoice number, and status (`pending`, `in_progress`, `delivered`).
       - Provide order status updating (`PATCH /api/orders/:id/status`) and delivery completion (`PATCH /api/orders/:id/deliver`).
       - AVOID: Introducing any Order -> Sale creation button or creating duplicate sales.
    2. Stock Transfer Acceptance Lifecycle (Smallest Necessary Backend Change):
       - In `backend/src/models/stockTransfer.model.js`: add `status: { type: String, enum: ['pending', 'completed', 'cancelled'], default: 'pending', required: true }`, plus `acceptedBy: { type: mongoose.Schema.Types.ObjectId, ref: 'User' }` and `acceptedAt: Date`.
       - In `backend/src/services/stockTransfer.service.js`:
         * `createStockTransfer`: decrease stock from source branch, set `status: 'pending'`, but do NOT increase destination stock yet.
         * Add `acceptStockTransfer({ transferId, acceptedBy })`: verify transfer is in `'pending'` status, increase stock in destination branch (`toBranchId`) for all transfer items, and set `status: 'completed'`.
       - In `backend/src/controllers/stockTransfer.controller.js` and `backend/src/routes/stockTransfer.routes.js`: add `POST /:id/accept`.
       - In `stock_transfers_screen.dart`: display transfer status (`Pending` vs `Completed`). When viewing an incoming transfer at destination branch, provide an "Accept Stock" action that triggers `/api/stock-transfers/:id/accept`.
       - AVOID: Faking acceptance in Flutter without backend stock adjustment.
    3. Sales Returns:
       - In `sales_return_screen.dart`: query `GET /api/sales-returns/sale/:saleId/returnable` for authoritative returnable quantities and post verified returns via `POST /api/sales-returns`.
  </action>
  <verify>
    node -e "const st = require('./backend/src/models/stockTransfer.model'); console.log('StockTransfer schema valid');"
  </verify>
  <done>
    Orders follow Sale-originating delivery tracking, stock transfers require destination branch acceptance with atomic stock adjustments, and sales returns enforce returnable bounds.
  </done>
</task>

<task type="auto">
  <name>Preserve Authoritative Daily Books & Enable Expense Notes Persistence</name>
  <files>
    backend/src/models/expense.model.js
    backend/src/services/expense.service.js
    backend/src/controllers/expense.controller.js
    frontend/lib/screens/operations/daily_books_screen.dart
    frontend/lib/screens/operations/expenses_screen.dart
    frontend/lib/screens/customers/receive_payment_screen.dart
  </files>
  <action>
    1. Daily Books (Strictly Branch-Specific, No New Accounting Workflows):
       - In `daily_books_screen.dart`: preserve strict branch filtering for `DCD-01` and `DCD-02`.
       - Display the backend-authoritative daily figures directly from `DailyBook`: opening balance, cash sales, credit sales, cash/UPI/bank collections, refunds, labour withdrawals, expenses, and closing balance.
       - AVOID: Adding manager sign-off, drawer closing wizards, or new accounting reconciliations not present in the backend.
    2. Payment Reference & Notes Verification:
       - `backend/src/models/payment.model.js` and `payment.service.js` already support `referenceNumber` and `notes`. Ensure `receive_payment_screen.dart` supplies these fields when recording collections against customer accounts.
    3. Expense Notes Contract Patch:
       - In `backend/src/models/expense.model.js`: add `notes: { type: String, trim: true }`.
       - In `backend/src/services/expense.service.js`: pass `notes` through in `createExpense` to save expense memos.
       - In `expenses_screen.dart`: provide a notes input field and display saved notes in the expense list.
  </action>
  <verify>
    node -e "const exp = require('./backend/src/models/expense.model'); console.log('Expense schema notes valid');"
  </verify>
  <done>
    Daily books display exact backend branch cash figures, payment reference/notes pass cleanly to existing fields, and expense notes are persisted in MongoDB.
  </done>
</task>

## Must-Haves
After all tasks complete, verify:
- [ ] Orders follow the Sale -> Order delivery model with status updating and mark-delivered.
- [ ] Stock transfer has a real two-step lifecycle (source dispatch -> destination acceptance) with backend stock adjustments.
- [ ] Daily books display backend-authoritative figures per branch without extraneous reconciliation workflows.
- [ ] Expense notes are saved and retrieved in MongoDB.
- [ ] Payment reference and notes are properly recorded.

## Success Criteria
- [ ] All tasks verified passing.
- [ ] No regression in backend or frontend operations.
