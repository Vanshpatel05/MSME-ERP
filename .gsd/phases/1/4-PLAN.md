---
phase: 1
plan: 4
wave: 3
depends_on:
  - 2
  - 3
gap_closure: false
---

# Plan 1.4: Responsive Polish, Overflow Resolution & Verification

## Objective
Eliminate all UI overflow errors across mobile, tablet, and desktop viewports, resolve all Flutter static analysis warnings/lints, and verify end-to-end functionality across all 17 ERP modules and both branches (DCD-01 and DCD-02) with automated and empirical evidence, ensuring zero deviation from DCD business rules.

## Context
- .gsd/SPEC.md
- .gsd/DECISIONS.md
- `frontend/lib/core/network/api_client.dart`
- `frontend/lib/screens/dashboard/dashboard_screen.dart`
- `frontend/lib/screens/purchases/purchases_screen.dart`
- `frontend/lib/screens/customers/customer_detail_screen.dart`
- `frontend/lib/screens/products/product_list_screen.dart`
- `frontend/lib/screens/operations/stock_transfers_screen.dart`
- `frontend/lib/models/stock_transfer_model.dart`
- `frontend/test/responsive_layout_test.dart`
- `frontend/test/models_test.dart`
- `frontend/test/core_utils_test.dart`

## Tasks

<task type="auto">
  <name>Eliminate RenderFlex Overflows & Resolve Flutter Analyze Warnings</name>
  <files>
    frontend/lib/core/network/api_client.dart
    frontend/lib/screens/dashboard/dashboard_screen.dart
    frontend/lib/screens/customers/customer_detail_screen.dart
    frontend/lib/screens/operations/expenses_screen.dart
    frontend/lib/screens/operations/labour_screen.dart
    frontend/lib/screens/operations/stock_transfers_screen.dart
    frontend/lib/screens/products/product_list_screen.dart
    frontend/lib/screens/purchases/purchases_screen.dart
  </files>
  <action>
    1. Overflow Resolution:
       - Audit and wrap unconstrained rows and dialog contents with `Flexible`, `Expanded`, `SingleChildScrollView`, or `ResponsiveFieldRow`.
       - Ensure stat cards, table rows, and dialog forms flex cleanly without triggering "A RenderFlex overflowed by ... pixels".
    2. Static Analysis & Lint Cleanup:
       - Fix `lib/core/network/api_client.dart:27` (remove unnecessary non-null assertion `!`).
       - Fix `lib/screens/dashboard/dashboard_screen.dart` (remove unused import `stat_card.dart` and unused `branchProvider` variable).
       - Wrap single-line `if` statements with curly brace blocks across `customer_detail_screen.dart`, `expenses_screen.dart`, `labour_screen.dart`, `stock_transfers_screen.dart`, `product_list_screen.dart`, and `purchases_screen.dart`.
    AVOID: Using `ClipRect` or fixed heights to hide overflow errors.
    USE: Proper Flutter layout constraints (`LayoutBuilder`, flex ratios, `SingleChildScrollView`).
  </action>
  <verify>
    flutter analyze
  </verify>
  <done>
    `flutter analyze` reports zero errors, zero warnings, and clean formatting.
  </done>
</task>

<task type="auto">
  <name>Comprehensive Empirical Verification & Regression Testing</name>
  <files>
    frontend/test/responsive_layout_test.dart
    frontend/test/models_test.dart
    frontend/test/core_utils_test.dart
  </files>
  <action>
    1. Regression Testing:
       - Run all existing tests in `core_utils_test.dart`, `models_test.dart`, and `responsive_layout_test.dart`.
    2. New Empirical Verification Tests:
       - In `models_test.dart`:
         * Test customer deduplication by unique ID.
         * Test `StockTransferModel.fromJson` parsing status (`pending`, `completed`).
         * Test `SaleModel` & `ProductModel` Decimal128 parsing and preservation.
       - In `responsive_layout_test.dart`:
         * Verify mobile drawer and desktop sidebar navigation rendering for all 17 modules at 360x640, 768x1024, and 1440x900 viewport resolutions.
    3. Branch Switching & Flow Verification:
       - Test branch provider toggling between `DCD-01` and `DCD-02` ensuring isolated state handling.
  </action>
  <verify>
    flutter test
  </verify>
  <done>
    100% of Flutter tests pass, confirming responsive layout integrity, model serialization, customer deduplication, stock transfer status handling, and branch isolation.
  </done>
</task>

## Must-Haves
After all tasks complete, verify:
- [ ] `flutter analyze` runs with zero warnings or errors.
- [ ] `flutter test` executes all test suites successfully.
- [ ] Responsive navigation verified across phone, tablet, and desktop dimensions.
- [ ] Stock transfer model and tests reflect pending/completed acceptance lifecycle.

## Success Criteria
- [ ] All tasks verified passing.
- [ ] Empirical proof captured for all test results.
