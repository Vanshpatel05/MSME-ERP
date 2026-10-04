---
phase: 1
plan: 1
wave: 1
gap_closure: false
---

# Plan 1.1: Responsive Navigation & Dedicated ERP Module Architecture

## Objective
Establish complete, dedicated navigation and routing for all 17 core ERP modules across Dipika Cement Depo. Ensure every major business domain has its own focused Flutter screen and route rather than grouping unrelated operations into generic screens. Implement a responsive desktop sidebar and mobile drawer navigation structure.

## Context
- .gsd/SPEC.md
- .gsd/DECISIONS.md
- .gsd/ARCHITECTURE.md
- `frontend/lib/widgets/app_sidebar.dart`
- `frontend/lib/widgets/responsive_scaffold.dart`
- `frontend/lib/routing/app_router.dart`

## Tasks

<task type="auto">
  <name>Expand Navigation Structure for All 17 ERP Modules</name>
  <files>
    frontend/lib/widgets/app_sidebar.dart
    frontend/lib/widgets/responsive_scaffold.dart
  </files>
  <action>
    Update the navigation item definitions and layout in `app_sidebar.dart` and `responsive_scaffold.dart` to support all 17 modules clearly categorized:
    1. Core & Sales:
       - Dashboard (`/dashboard`)
       - Sales & Invoices (`/sales`)
       - Orders & Deliveries (`/orders`)
       - Sales Returns (`/sales-returns`)
    2. Customer Khata & CRM:
       - Customers (`/customers`)
       - Customer Sites (`/customer-sites`)
       - Customer Ledger (`/customer-ledger`)
       - Receive Payment (`/payments/receive`)
    3. Products & Stock:
       - Products (`/products`)
       - Inventory (`/inventory`)
       - Stock Receipts (`/stock-receipts`)
       - Stock Transfers (`/stock-transfers`)
    4. Purchases & Vendors:
       - Purchases (`/purchases`)
       - Suppliers (`/suppliers`)
    5. Operations & Books:
       - Expenses (`/expenses`)
       - Labour (`/labour`)
       - Daily Books (`/daily-books`)

    Ensure the mobile drawer mirrors this complete list with responsive scrolling, active route highlighting, and smooth collapsible sections.
    AVOID: Combining distinct workflows (like Suppliers into Purchases or Customer Ledger into generic tabs) because the user requires dedicated screens.
    USE: Clean grouped sections with icons matching Material Design conventions.
  </action>
  <verify>
    flutter analyze lib/widgets/app_sidebar.dart lib/widgets/responsive_scaffold.dart
  </verify>
  <done>
    `app_sidebar.dart` and `responsive_scaffold.dart` define and render all 17 modules with zero syntax/lint errors.
  </done>
</task>

<task type="auto">
  <name>Create Dedicated Screen Views & Register Routes</name>
  <files>
    frontend/lib/screens/customers/customer_sites_screen.dart
    frontend/lib/screens/customers/customer_ledger_screen.dart
    frontend/lib/screens/customers/receive_payment_screen.dart
    frontend/lib/screens/suppliers/suppliers_screen.dart
    frontend/lib/routing/app_router.dart
  </files>
  <action>
    1. Create dedicated screens for modules currently missing standalone screens:
       - `CustomerSitesScreen` (`/customer-sites`): Dedicated site management across all customers with filter by customer, active sites list, and site creation.
       - `CustomerLedgerScreen` (`/customer-ledger`): Dedicated khata view with customer selection, date range filtering, debit/credit entries, and running balance.
       - `ReceivePaymentScreen` (`/payments/receive`): Dedicated payment collection screen with customer selector, outstanding balance display, payment mode (Cash, UPI, Bank), and ledger posting.
       - `SuppliersScreen` (`/suppliers`): Dedicated vendor registry with supplier contact, outstanding balance, and purchase history.
    2. Register all new routes in `frontend/lib/routing/app_router.dart` with authentication guards.
    AVOID: Creating stub placeholder screens with fake data.
    USE: Existing repositories (`CustomerRepository`, `PaymentRepository`, `OperationsRepository`) and providers to fetch authoritative backend data.
  </action>
  <verify>
    flutter test test/responsive_layout_test.dart
  </verify>
  <done>
    All 17 routes resolve in `app_router.dart`, and screens render properly within `ResponsiveScaffold`.
  </done>
</task>

## Must-Haves
After all tasks complete, verify:
- [ ] All 17 ERP modules are present in the desktop sidebar and mobile drawer.
- [ ] Dedicated screens exist for Customer Sites, Customer Ledger, Receive Payment, and Suppliers.
- [ ] GoRouter contains matching route definitions for all 17 modules.

## Success Criteria
- [ ] All tasks verified passing.
- [ ] No regression in existing Flutter tests.
