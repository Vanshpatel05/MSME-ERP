---
milestone: Core MSME-ERP Foundation & Stabilization
version: 1.0.0
updated: 2026-10-04T22:54:00+05:30
---

# Roadmap

> **Current Phase:** Phase 1 — Core MSME-ERP Foundation & Workflow Stabilization  
> **Status:** ready for execution  

## Must-Haves (from SPEC & Business Rules)

- [ ] Dedicated screens and responsive navigation (desktop sidebar + mobile drawer) for all 17 ERP modules.
- [ ] Customer selector deduplicated by stable ID without duplicate entries.
- [ ] Product selection auto-populates live selling price and handles GST calculation correctly.
- [ ] Sale creation -> Sale Detail / Invoice flow renders 100% authoritative line items, taxes, totals, and payment status.
- [ ] Orders & Deliveries workflow follows existing DCD model (Sale creates Order, Order tracks delivery status).
- [ ] Stock transfers require genuine backend acceptance (source dispatch -> destination accept -> completed).
- [ ] Daily books display backend-authoritative branch figures for DCD-01 and DCD-02 without unrequested workflows.
- [ ] Zero layout overflows across desktop, tablet, and phone screen widths.
- [ ] Multi-branch isolation (`DCD-01` and `DCD-02`) preserved with consolidated customer ledger.
- [ ] All Flutter tests passing with clean static analysis.

---

## Phases

### Phase 1: Core MSME-ERP Foundation & Workflow Stabilization
**Status:** 🔄 Ready for Execution  
**Objective:** Complete all 17 dedicated module screens, fix reported functional issues in sales and customer flows, ensure backend-authoritative consistency, and eliminate UI overflows following existing DCD business rules.  
**Requirements:** SPEC.md Goals 1 through 5, DECISION-001, DECISION-002.

**Plans:**
- [ ] **Plan 1.1: Responsive Navigation & Dedicated ERP Module Architecture** (Wave 1)
  - Expand sidebar and drawer navigation for all 17 modules.
  - Create dedicated screens for Customer Sites, Customer Ledger, Receive Payment, and Suppliers.
- [ ] **Plan 1.2: Sales, Invoicing & Critical Bug Remediation** (Wave 2, depends on 1.1)
  - Deduplicate customer selector entries by stable `_id`.
  - Fix product selection selling price auto-population and GST line totals.
  - Fix Sale Creation -> Sale ID -> Sale Detail API -> Model -> Invoice flow.
- [ ] **Plan 1.3: Core Module Workflows & Backend Consistency** (Wave 2, depends on 1.1)
  - Orders & Deliveries follows existing Sale -> Order model (tracking & mark delivered).
  - Implement smallest backend change for real Stock Transfer acceptance (`status: pending` -> destination accepts -> `completed`).
  - Daily books display branch-authoritative totals for DCD-01 and DCD-02.
  - Expense notes schema patch and payment reference/notes support.
- [ ] **Plan 1.4: Responsive Polish, Overflow Resolution & Verification** (Wave 3, depends on 1.2, 1.3)
  - Eliminate layout overflows on narrow viewports.
  - Resolve 20 Flutter static analysis warnings/lints.
  - Comprehensive empirical verification across desktop, tablet, and mobile with automated tests including stock transfer acceptance.

---

## Progress Summary

| Phase | Status | Plans | Complete |
|-------|--------|-------|----------|
| 1. Core ERP Foundation | 🔄 Ready | 0/4 | 0% |

---

## Timeline

| Phase | Started | Completed | Duration |
|-------|---------|-----------|----------|
| Phase 1 | 2026-10-04 | — | — |
