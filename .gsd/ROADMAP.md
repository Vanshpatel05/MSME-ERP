---
milestone: Core MSME-ERP Foundation & Stabilization
version: 1.0.0
updated: 2026-10-04T22:42:00+05:30
---

# Roadmap

> **Current Phase:** Phase 1 — Core MSME-ERP Foundation & Workflow Stabilization  
> **Status:** planning  

## Must-Haves (from SPEC)

- [ ] Dedicated screens and responsive navigation (desktop sidebar + mobile drawer) for all 17 ERP modules.
- [ ] Customer selector deduplicated by stable ID without duplicate entries.
- [ ] Product selection auto-populates live selling price and handles GST calculation correctly.
- [ ] Sale creation -> Sale Detail / Invoice flow renders 100% authoritative line items, taxes, totals, and payment status.
- [ ] Complete end-to-end workflows for Orders, Deliveries, Returns, Payments, Daily Books, Labour, and Logistics.
- [ ] Zero layout overflows across desktop, tablet, and phone screen widths.
- [ ] Multi-branch isolation (`DCD-01` and `DCD-02`) preserved with consolidated customer ledger.
- [ ] All Flutter tests passing with clean static analysis.

---

## Phases

### Phase 1: Core MSME-ERP Foundation & Workflow Stabilization
**Status:** 🔄 In Progress  
**Objective:** Complete all 17 dedicated module screens, fix reported functional issues in sales and customer flows, ensure backend-authoritative consistency, and eliminate UI overflows.  
**Requirements:** SPEC.md Goals 1 through 5.

**Plans:**
- [ ] **Plan 1.1: Responsive Navigation & Dedicated Screen Architecture**
  - Wire desktop sidebar and mobile drawer with all 17 ERP modules.
  - Create dedicated screens for Customer Sites, Customer Ledger, Customer Payments, Suppliers, and ensure clean GoRouter routes.
- [ ] **Plan 1.2: Sales, Invoicing & Critical Bug Remediation**
  - Fix customer dropdown duplication root cause (deduplicate by stable `_id`).
  - Fix product selection selling price population and GST calculations.
  - Trace and fix Sale Creation -> Sale ID -> Sale Detail API -> Model -> Invoice screen flow to display authoritative line items, taxes, and payment status.
- [ ] **Plan 1.3: Module Workflow Completion & Backend Consistency**
  - Complete workflows for Orders & Deliveries, Sales Returns, Receive Payment, Expenses, Labour, Daily Books, Stock Transfers, and Stock Receipts.
  - Ensure consistent backend-authoritative values across Dashboard, Sales, Customer Khata, and Daily Books for both DCD-01 and DCD-02.
- [ ] **Plan 1.4: Responsive Polish, Overflow Resolution & Empirical Verification**
  - Eliminate layout overflows on narrow and tablet viewports.
  - Resolve Flutter analyze warnings and formatting issues.
  - Execute and expand Flutter test suite covering models, utilities, responsive widgets, and end-to-end flows.

---

## Progress Summary

| Phase | Status | Plans | Complete |
|-------|--------|-------|----------|
| 1. Core ERP Foundation | 🔄 Planning | 0/4 | 0% |

---

## Timeline

| Phase | Started | Completed | Duration |
|-------|---------|-----------|----------|
| Phase 1 | 2026-10-04 | — | — |
