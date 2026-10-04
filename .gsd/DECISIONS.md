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

### Consequences
- Requires targeted, incremental fixes to existing controllers, services, repositories, and screens.
- Any backend contract gaps must be documented first and patched with minimal, non-breaking schema/route adjustments.

---

*Last updated: 2026-10-04*
