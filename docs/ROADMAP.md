# MUSS Implementation Roadmap

Progress is verified exclusively through GitHub Actions (`.github/workflows/`). No compilation, tests, or debugging are executed on the user's physical device.

## Phase 1 — Discovery and planning (complete)

- [x] Inspect existing repository (`main`, initial commit with README only).
- [x] Review reference application's public Play Store listing and documented capabilities (see `REFERENCE_APP_NOTES.md`).
- [x] Choose pinned stack: Flutter 3.50.4 / Dart 3.14.4, Riverpod 3.5.0, GoRouter 18.2.1, decimal 3.2.7, sqflite 2.4.8.
- [x] Document architecture, database schema, security model, backup/restore, backend integration contract.
- [x] Create CI workflows: `ci.yml`, `tests.yml`, `android-build.yml`.
- [x] Bootstrap Android platform scaffolding and application shell.

## Phase 2 — Foundation (in progress)

- [x] Design system (light/dark, colors, typography, responsive shell).
- [x] English LTR + Arabic RTL localization.
- [x] GoRouter with permission-aware routes.
- [x] Versioned SQLite schema with foreign keys, indexes, and transaction helper.
- [x] Core `Money` / `Decimal` arithmetic and failure/result types.
- [x] Verify `flutter analyze`, `dart format`, unit + widget tests, APK and AAB in CI.

## Phase 3 — Core accounting

- [x] Chart of accounts (standard hierarchy, opening balances, account statements).
- [x] Journal engine (validation, balanced postings, immutability, reversal, approval workflow).
- [x] Financial periods (open/close, posting lock).
- [x] Budgets with posted-actual variance and branch/date filters on reports.
- [x] Maker/approver/poster journal workflow with draft, approved and posted states.
- [x] Trial balance, income statement, balance sheet, cash flow, journal & ledger reports, financial ratios.
- [x] Comprehensive report filters (period, branch, account) + CSV/XLSX/PDF exports.
- [ ] Backlog: recurring journal templates.

## Phase 4 — Business operations

- [x] Customers & suppliers (profiles, balances, statements, credit limits).
- [x] Sales documents (invoices, quotations, sales orders, credit notes, returns, payments & partial payments, PDF).
- [x] Purchase documents (bills, orders, debit notes, returns, supplier payments).
- [x] Inventory (products, categories, warehouses, stock movements, FIFO / weighted average, low-stock alerts, negative-stock guard).
- [x] Cash & banking (cash/bank accounts, receipts, payments, transfers, reconciliation).
- [x] Expenses & income categories with automatic journal posting.
- [ ] Pending: full document lifecycle (delivery notes, approvals, attachments, expiry/batch tracking).

## Phase 5 — Advanced features

- [x] Configurable inclusive/exclusive tax engine with input/output tax reports.
- [x] Payroll (employees, salary components, payslips, payroll journals, advances).
- [x] Fixed assets (registration, straight-line / declining-balance depreciation, disposal, schedules).
- [x] Branch, exchange-rate, tax-rate and user/role administration in Settings.
- [x] Multi-company, multi-branch, multi-warehouse, cost centers, projects, currencies & historical FX rates.
- [ ] Backlog: document attachments storage, recurring transaction scheduler.

## Phase 6 — Quality assurance

- [x] Accounting correctness tests (debit/credit invariants, tax math, invoice -> ledger -> reports reconciliation).
- [x] Inventory valuation tests (FIFO, weighted average, negative-stock guard).
- [x] Immutability, idempotency, permission, and offline sync tests.
- [x] Database integrity tests (foreign keys, cascades, migrations).
- [x] Widget tests for localization, RTL, navigation, dashboard.
- [ ] Pending: emulator integration test job once stabilized.
- [x] Official MUSS artwork applied to Android adaptive/legacy launcher icons, splash screens, iOS asset catalog, and in-app branding.

## Phase 7 — Release

- [x] Signing hooks via GitHub Secrets (`MUSS_KEYSTORE_*`, debug-signed fallback when secrets absent).
- [x] Versioned APK + AAB artifacts published on GitHub Actions.
- [x] Release notes and deployment guide (`docs/RELEASE_NOTES.md`); tag builds (`v*`) publish a GitHub Release with versioned APK and AAB.

## Definition of done (per release candidate)

- `flutter format --set-exit-if-changed` passes.
- `flutter analyze` passes with zero issues.
- Unit, widget, and enabled integration tests pass with published logs.
- `flutter build apk --release` and `flutter build appbundle --release` succeed.
- No secrets in Git; dependency and license check clean.
- Downloadable artifacts exist on the workflow run.
