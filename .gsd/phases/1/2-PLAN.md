---
phase: 1
plan: 2
wave: 2
depends_on:
  - 1
gap_closure: false
---

# Plan 1.2: Sales, Invoicing & Critical Bug Remediation

## Objective
Fix critical user-facing defects in sales and invoicing:
1. Eliminate duplicate entries in the customer selector by identifying and fixing the root cause with deduplication on stable backend customer ID (`_id`).
2. Fix product selection so live selling prices auto-populate reliably from backend product data into price controllers and recalculate line totals and GST accurately.
3. Trace and repair the end-to-end sale creation -> sale ID -> sale detail API -> Flutter model -> invoice flow so the "See Invoice" screen renders authoritative line items, taxes, totals, and payment status without zero or incomplete values.

## Context
- .gsd/SPEC.md
- .gsd/DECISIONS.md
- `frontend/lib/screens/sales/create_sale_screen.dart`
- `frontend/lib/screens/sales/sale_detail_screen.dart`
- `frontend/lib/repositories/sale_repository.dart`
- `frontend/lib/models/sale_model.dart`
- `frontend/lib/models/sale_item_model.dart`
- `backend/src/controllers/sale.controller.js`
- `backend/src/services/sale.service.js`

## Tasks

<task type="auto">
  <name>Deduplicate Customer Selection & Auto-Populate Live Product Prices</name>
  <files>
    frontend/lib/screens/sales/create_sale_screen.dart
    frontend/lib/providers/customer_provider.dart
    frontend/lib/repositories/customer_repository.dart
  </files>
  <action>
    1. Customer Deduplication:
       - Audit `_loadCustomers()` and `_filteredCustomers` in `create_sale_screen.dart` and `loadCustomers()` in `CustomerProvider`.
       - Enforce unique deduplication by MongoDB `_id` / `id` (e.g. `final seen = <String>{}; final deduplicated = list.where((c) => seen.add(c.id)).toList();`).
       - Ensure dropdown and suggestion list tiles show clean, deduplicated customer records.
    2. Live Product Price Auto-Population:
       - In `create_sale_screen.dart`, inspect `_selectProduct(Map<String, dynamic> product)`.
       - Ensure `_productSellingPrice` correctly decodes Decimal128 maps (`$numberDecimal`), strings, and numbers from backend product data.
       - Immediately update `_priceController.text` with the formatted selling price upon selection.
       - Ensure line total and reverse-calculated GST breakdown update in real time when product is selected and when quantity is altered.
    AVOID: Relying on raw string parsing without checking `$numberDecimal` structure.
    USE: Consistent decimal handling via `DecimalUtils` and authoritative product fields.
  </action>
  <verify>
    flutter test test/models_test.dart
  </verify>
  <done>
    Customer dropdown exhibits zero duplicate entries, and selecting any product immediately fills the price field with the backend's active selling price.
  </done>
</task>

<task type="auto">
  <name>Trace & Fix Complete Sale Creation -> Sale ID -> Sale Detail -> Invoice Flow</name>
  <files>
    frontend/lib/screens/sales/create_sale_screen.dart
    frontend/lib/screens/sales/sale_detail_screen.dart
    frontend/lib/repositories/sale_repository.dart
    frontend/lib/models/sale_model.dart
    backend/src/controllers/sale.controller.js
  </files>
  <action>
    1. Sale Creation Dialog & Navigation:
       - In `create_sale_screen.dart`, extract `createdSale['_id']` (or `sale['id']`) from the backend response `result['sale']`.
       - Update `_showSaleCreatedDialog` to include a prominent "View Invoice" / "See Invoice" button that navigates directly to `/sales/$saleId` (using `context.go('/sales/$saleId')`).
    2. Backend Controller & Repositories Verification:
       - Verify `backend/src/controllers/sale.controller.js` `getSaleById` returns populated `sale`, `saleItems` (with populated `productId`), `payments`, `paidAmount`, and `outstandingAmount`.
       - In `SaleRepository.getSaleById`, ensure `SaleModel.fromJson` and `copyWithDetails` accurately parse line items (`SaleItemModel.fromJson`), payment history (`PaymentModel.fromJson`), `subtotal`, `taxableAmount`, `cgstAmount`, `sgstAmount`, `igstAmount`, `totalAmount`, `paidAmount`, and `outstandingAmount`.
    3. Sale Detail / Printable Invoice Screen:
       - In `sale_detail_screen.dart`, ensure `_buildInvoiceHeader`, `_buildItemsTable`, and `_buildFinancialSummary` display exact backend values rather than zero or fallback placeholders.
       - Ensure customer name, customer phone, billing site, selling branch, and fulfillment branch are clearly rendered on the invoice.
    AVOID: Recomputing totals in Flutter that disagree with backend stored financial figures.
    USE: Backend-authoritative values passed through `SaleModel`.
  </action>
  <verify>
    flutter test test/models_test.dart
  </verify>
  <done>
    Creating a sale allows clicking "View Invoice", leading to `SaleDetailScreen` which renders complete line items, tax breakdowns, totals, payment status, and customer details directly from backend data.
  </done>
</task>

## Must-Haves
After all tasks complete, verify:
- [ ] Zero duplicate customers appear in customer search or dropdowns.
- [ ] Product selection instantly populates live selling price into the price field.
- [ ] Sale creation dialog provides direct "View Invoice" navigation to the created sale ID.
- [ ] Invoice detail screen displays non-zero, backend-authoritative subtotals, taxes, and line items.

## Success Criteria
- [ ] All tasks verified passing.
- [ ] Existing model serialization tests pass.
