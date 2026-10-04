# DECISIONS.md — Architecture Decision Records

> **Purpose**: Log significant technical decisions and their rationale.

---

## [DECISION-001] Phase 1 Scope: Core MSME-ERP Foundation & Workflow Stabilization

**Date**: 2026-10-04  
**Status**: Accepted  

### Context
Dipika Cement Depo is a multi-branch brownfield MSME-ERP codebase (Node.js/Express/Mongoose backend and Flutter frontend). Certain critical functional issues exist (duplicate customer dropdown entries, product selection not populating selling price, incomplete/zero values in Sale Detail/Invoice, responsive overflows on mobile/tablet screens). Furthermore, while underlying backend APIs and models exist, several business modules lack dedicated frontend navigation and screens.

### Decision
Phase 1 will focus on completing and stabilizing core MSME-ERP business modules and end-to-end workflows without rewriting the existing architecture.
1. **Preserve Architecture**: Keep Node.js/Express/Mongoose backend, MongoDB data model, Flutter structure, authentication, and existing working APIs.
2. **Backend Authoritative**: Backend remains the single source of truth for inventory, financials, payments, ledger entries, and daily books. No client-side recalculations that override backend authoritative values.
3. **Dedicated Screen Navigation**: Provide dedicated, detailed Flutter screens for all 17 core modules (Dashboard, Sales, Orders/Deliveries, Sales Returns, Customers, Customer Sites, Customer Ledger, Receive Payment, Products, Inventory, Purchases, Suppliers, Stock Receipts, Stock Transfers, Expenses, Labour, Daily Books) with responsive desktop sidebar and mobile drawer.
4. **Fix Root Causes**:
   - Customer dropdown deduplication by stable MongoDB `_id`.
   - Live selling price auto-population from backend product entity on selection.
   - Trace and fix end-to-end Sale Creation -> Sale ID -> Sale Detail API -> Model -> Invoice screen flow to display authoritative line items, taxes, totals, and payment status.
   - Resolve layout overflows using proper Flutter flex/constraints.
5. **Multi-Branch & Business Rule Continuity**:
   - Maintain strict `DCD-01` and `DCD-02` branch boundaries for stock and daily books while allowing staff multi-branch access.
   - Maintain company-wide common customer outstanding balance.
   - Preserve per-item GST calculation, credit/COD rules, and branch fulfillment.

### Rationale
Stabilizing existing functionality and completing the user interface for already implemented backend APIs yields the highest immediate business value, prevents architectural fragmentation, and protects against financial/inventory discrepancies.

---

## [DECISION-002] Alignment with Existing DCD Business Rules (Orders, Transfers, Daily Books, Contracts)

**Date**: 2026-10-04  
**Status**: Accepted  

### Context
Pre-execution review required ensuring no deviation from established business rules in Dipika Cement Depo.

### Decision
1. **Orders & Deliveries Model**:
   - In DCD, **Sales create Orders/Deliveries** (when delivery address/charges are specified).
   - Do NOT introduce an independent Order -> Sale workflow or create duplicate sales.
   - Orders screen provides delivery address tracking, delivery status updates (`pending` -> `in_progress` -> `delivered`), and marking deliveries complete (`/orders/:id/deliver`).
2. **Stock Transfer Acceptance Lifecycle**:
   - Stock transfers require two-step acceptance: Source branch dispatch (`status: pending`) -> Destination branch accepts (`status: completed`).
   - Smallest necessary backend change: Add `status` to `StockTransfer` schema, deduct stock from source on dispatch without immediately adding to destination, and add `POST /api/stock-transfers/:id/accept` endpoint so destination branch acceptance commits inward stock. Do not fake acceptance in Flutter.
3. **Daily Books**:
   - Strictly branch-specific for `DCD-01` and `DCD-02`.
   - Render backend-calculated balances directly from `DailyBook`. Do not introduce unrequested drawer reconciliations, manager sign-offs, or new accounting workflows.
4. **Payment & Expense Contracts**:
   - Payment model and service already support `referenceNumber` and `notes`. Ensure Flutter maps to them.
   - Expense model & service lacked `notes`. Smallest change: add optional `notes` field in `Expense` schema and service.
5. **Rule Preservation**:
   - No new arbitrary business rules; preserve existing pricing, GST per product line, and branch isolation.

---

*Last updated: 2026-10-04*
