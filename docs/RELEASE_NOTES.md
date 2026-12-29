# MUSS Release Notes

## Release identity and upgrades

- Application id: `com.muss.app` (fixed across every release).
- Every build uses a monotonically increasing `versionCode` from `pubspec.yaml` (`version: X.Y.Z+CODE`); CI validates the tag against `v<versionName>`, validates `release/notes/<versionName>.json`, and refuses to publish a version code that is not greater than the existing manifest, so a new APK installs over an older one as an in-place update and keeps all local data.
- `versionName` and `versionCode` follow `version: X.Y.Z+CODE` in `pubspec.yaml` (current release `0.4.0+42`).
- Every release from `v0.2.1` onward is signed with the persistent MUSS upload key (`CN=MUSS`, certificate SHA-256 `04c9b913dfcd74c264830bee0baec232bc34833d3130a88944fd6fe33f6aabe8`), provided through repository secrets and verified by CI with `apksigner`. Main and tag builds fail rather than publish a differently signed artifact.
- **Older builds**: `v0.1.0` and `v0.2.0` were debug-signed with ephemeral runner keys. If one of those is installed, remove it once (export a backup from Settings first) and clean-install `v0.2.1`. After that, updates install in place and keep all data.

## How to install

1. Open the latest release under **Releases** (or the newest successful **Android Build** workflow run).
2. Download `app-release.apk` from the release assets (or from the workflow artifact `muss-android-release`).
3. Open the file on the Android device and confirm the update. The existing app and its data are preserved.

## What's included in 0.4.0

- Redesigned MUSS dashboard inspired by professional accounting workspaces: six real GL-derived KPI cards (Total Sales, Customer Payments, Net Profit, Total Purchases, Total Expenses, Cash and Bank Balances), nine quick actions, financial performance summary, frequently used report shortcuts and recent activity tables.
- Interactive analytics charts for sales and profit, revenue vs expenses, cash flow, and sales vs purchases, with period, branch and chart-range filters.
- Smart alerts for overdue invoices, upcoming due dates, unpaid supplier bills, stock levels, expiring lots, pending journals and period closing.
- New POS screen, Expenses & Revenue workflow, Warehouses overview, Accounting hub and directory screens for employees, cost centers, branches and users.
- Persisted document Templates module with live invoice preview, style selection, footer and default terms saved per organization.
- Grouped bilingual sidebar covering 15 professional modules, MUSS blue branding, Arabic RTL and English LTR, light/dark modes and responsive phone/tablet layouts.
- Customer Payments KPI and recent customer payments computed from posted receipts with period and branch filtering.
- POS invoices inherit the selected or default active branch; directory and template write actions enforce permissions; existing update management, signing and data remain unchanged (no schema migration).

## Previous release: 0.3.0

- Automatic update checks on app launch and resume, with a bilingual Arabic/English dialog (English title: “A New MUSS Update Is Available!”), current/latest versions, what's new, new features, improvements, bug fixes, **Update** and **Remind Me Later**.
- Google Play Core in-app updates (`in_app_update`) for copies installed from Google Play: flexible background download with restart/install prompt, immediate flow for mandatory releases, and recovery of a downloaded update after process restart.
- Direct APK updates for sideloaded installs: HTTPS-only trusted-host metadata and downloads, resumable `Range` downloads in app-private storage, SHA-256 and size verification, package-install permission flow, and Android system installer confirmation via an app-private `FileProvider`. MUSS never installs silently.
- Update metadata pipeline publishing `latest.json` to the `updates` branch, `update-manifest.json`, bilingual release notes and APK checksums, with monotonic version-code and tag validation in GitHub Actions.
- Deduplicated update prompts (6-hour check interval, 24-hour notification dedup, 24-hour snooze), offline/error recovery, and manual **Check for Updates** with installed version in Settings → App Updates.
- Additive SQLite schema v2 migration (`products.reorder_level`, `stock_lots.expiry_date`) that preserves all existing organizations, journals, documents, inventory records, balances and settings without uninstalling or manual restore.

## Previous release: 0.2.1

- Arabic RTL / English LTR enterprise UI with light and dark themes.
- Offline-first SQLite storage with outbox sync and conflict tracking, plus Supabase/PostgreSQL backend contract with Row Level Security.
- Double-entry accounting core: chart of accounts, journals with draft → approved → posted maker/checker workflow, immutable posted entries with reversal, financial periods, historical FX rates, fixed-precision `Decimal` money.
- Sales, purchases, inventory (FIFO / weighted average valuation), contacts, cash/banking, expenses/revenue, configurable tax engine, payroll, fixed assets, budgets with posted-actual variance.
- 20 filterable reports with PDF/XLSX/CSV export, permission-gated export actions.
- Local PBKDF2-HMAC-SHA256 sign-in with session gate and RBAC, branch/exchange-rate/tax-rate/user administration, audit trail, verified backup and restore.
- Official MUSS logo applied to the Android legacy/adaptive launcher icons, Android 12+ and legacy splash screens, full iOS AppIcon/LaunchImage asset catalogs, and in-app sign-in/app bar.
- Release signing wired to a persistent upload keystore with a CI-enforced certificate fingerprint, eliminating signature-mismatch install failures between builds.
- Reproducible GitHub Actions pipelines for formatting, static analysis, tests, and release APK/AAB signing and publication.
