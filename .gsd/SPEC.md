# SPEC.md — Project Specification

> **Status**: `FINALIZED`
>
> ⚠️ **Planning Lock**: Requirements are finalized. Implementation proceeds under Phase 1 plan.

## Vision
Dipika Cement Depo (MSME-ERP) is an enterprise resource planning system for multi-branch cement and construction material wholesale/retail operations. The system coordinates inventory, multi-branch stock transfers, counter and credit sales, delivery orders, customer khata (ledger) with site-wise billing, labour khata & daily withdrawals, branch daily books (cash register/cash drawer balance tracking), and expense tracking across branches DCD-01 and DCD-02.

---

## Goals (Phase 1)
1. **Module Completion & Responsive Navigation**: Provide dedicated, detailed Flutter screens for all 17 core ERP modules accessible via a responsive desktop sidebar and mobile drawer/navigation.
2. **Defect Remediation in Sales & Invoicing Flow**:
   - Deduplicate customer selector entries by stable backend ID (`_id`).
   - Auto-populate live selling price upon product selection in sale creation.
   - Trace and repair end-to-end sale creation -> sale ID -> sale detail API -> Flutter model -> invoice screen so invoice and sale details display complete, authoritative values.
   - Eliminate pixel overflow and layout errors across mobile, tablet, and desktop viewports.
3. **End-to-End Workflow Completion**: Complete user-facing workflows for Orders & Deliveries, Sales Returns, Customer Payments, Expenses, Labour, Daily Books, Stock Receipts, Stock Transfers, Customer Sites, and Customer Ledgers using existing backend capabilities.
4. **Authoritative Consistency**: Ensure Dashboard, Sales, Sale Detail, Invoice, Customer History, Ledger, Payments, Orders, and Daily Books display consistent backend-authoritative values without client-side divergence.
5. **Business Rule Preservation**: Retain branch-level isolation (DCD-01 / DCD-02 for inventory & daily books), cross-branch customer outstanding balances, cross-branch fulfillment, line-item GST calculations, and payment status lifecycles (paid, partial, pending).

---

## Non-Goals (Out of Scope for Phase 1)
- Architectural rewrite of the backend or database schema from scratch.
- Switching state management frameworks or routing solutions (keep Provider and GoRouter).
- Adding complex external third-party payment gateway or automated SMS/WhatsApp gateway integrations (manual tracking and standard sharing only).
- Offline-first distributed sync engine (system operates as client-server with local session persistence).

---

## Constraints
- **Backend Authoritative**: The backend is the single source of truth for financial totals, taxes, balances, inventory quantities, and ledger transactions. Frontend must never fabricate or independently recalculate conflicting values.
- **Multi-Branch Isolation**:
  - `DCD-01` and `DCD-02` maintain isolated inventory and daily books.
  - Staff users can operate across branches.
  - Customer outstanding balances are consolidated company-wide across branches.
  - A sale in one branch can be fulfilled by another branch when specified.
- **GST & Payment Rules**:
  - GST is specified per product line.
  - GST-inclusive pricing is reverse-calculated accurately and stored with sale historical records.
  - Cash sales require immediate full payment.
  - Credit and COD allow partial or pending payments with ledger updates.
- **Incremental & Compatible**: Changes must not break existing database collections, existing working endpoints, or existing passing tests.

---

## Success Criteria
- [ ] Customer dropdown in Create Sale and Customer screens exhibits zero duplicate entries for distinct customers.
- [ ] Selecting a product immediately populates its authoritative selling price and computes line totals accurately.
- [ ] Creating a sale and tapping "See Invoice" / viewing Sale Detail renders exact line items, tax breakdowns, totals, payment status, and customer details directly from backend data.
- [ ] Dedicated screens and navigation exist for all 17 modules: Dashboard, Sales, Orders/Deliveries, Sales Returns, Customers, Customer Sites, Customer Ledger, Receive Payment, Products, Inventory, Purchases, Suppliers, Stock Receipts, Stock Transfers, Expenses, Labour, Daily Books.
- [ ] No layout overflow errors on standard screen sizes (desktop, tablet, mobile).
- [ ] All 17 existing Flutter tests pass without regressions, and new tests validate fixed flows.
- [ ] Zero lint warnings from `flutter analyze` in modified code.

---

## Core ERP Modules & Dedicated Screens

| Module | Route / Screen | Key Functional Capabilities |
|--------|----------------|-----------------------------|
| 1. Dashboard | `/` (`DashboardScreen`) | Key KPIs, today's cash & sales, low stock alerts, quick actions |
| 2. Sales & Invoices | `/sales` (`SalesListScreen`, `SaleDetailScreen`, `CreateSaleScreen`) | POS checkout, invoice listing, view detailed invoice, cancel/print |
| 3. Orders & Deliveries | `/orders` (`OrdersScreen`) | Customer order booking, delivery scheduling, order-to-sale fulfillment |
| 4. Sales Returns | `/sales-returns` (`SalesReturnScreen`) | Invoice-linked returns, stock restoration, customer credit/refund |
| 5. Customers | `/customers` (`CustomerListScreen`, `CustomerDetailScreen`) | Customer registry, credit limits, phone, balance |
| 6. Customer Sites | `/customer-sites` (`CustomerSitesScreen` / dedicated view) | Site creation, site-wise delivery tagging and ledger filtering |
| 7. Customer Ledger | `/customer-ledger` (`CustomerLedgerScreen`) | Double-entry khata debit/credit history, closing balance |
| 8. Receive Payment | `/payments` (`ReceivePaymentScreen` / modal workflow) | Record cash/UPI/bank receipts against customer ledger |
| 9. Products | `/products` (`ProductListScreen`) | Product catalog, unit definitions (bags/tons/pieces), GST rates, prices |
| 10. Inventory | `/inventory` (`InventoryScreen`) | Branch-wise stock, reserve stock, available stock, alerts |
| 11. Purchases | `/purchases` (`PurchasesScreen`) | Inward purchase bills from suppliers |
| 12. Suppliers | `/suppliers` (`SuppliersScreen`) | Vendor khata and supplier contact registry |
| 13. Stock Receipts | `/stock-receipts` (`StockReceiptsScreen`) | Factory/supplier inbound stock receipts |
| 14. Stock Transfers | `/stock-transfers` (`StockTransfersScreen`) | Branch-to-branch stock transfers (DCD-01 <-> DCD-02) |
| 15. Expenses | `/expenses` (`ExpensesScreen`) | Daily operational overheads, category, payment mode |
| 16. Labour | `/labour` (`LabourScreen`) | Worker roster, daily pay, wage advances, withdrawal logs |
| 17. Daily Books | `/daily-books` (`DailyBooksScreen`) | Branch cash drawer daily register, collections, closing balance |

---

*Last updated: 2026-10-04*
