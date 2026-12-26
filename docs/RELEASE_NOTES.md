# MUSS Release Notes

## Release identity and upgrades

- Application id: `com.muss.app` (fixed across every release).
- Every build uses a monotonically increasing `versionCode` (`--build-number` from the CI run), so a new APK installs over an older one as an in-place update and keeps all local data.
- `versionName` follows `version:` in `pubspec.yaml` (currently `0.2.1`).
- Every release from `v0.2.1` onward is signed with the persistent MUSS upload key (`CN=MUSS`, certificate SHA-256 `04c9b913dfcd74c264830bee0baec232bc34833d3130a88944fd6fe33f6aabe8`), provided through repository secrets and verified by CI with `apksigner`. Main and tag builds fail rather than publish a differently signed artifact.
- **Older builds**: `v0.1.0` and `v0.2.0` were debug-signed with ephemeral runner keys. If one of those is installed, remove it once (export a backup from Settings first) and clean-install `v0.2.1`. After that, updates install in place and keep all data.

## How to install

1. Open the latest release under **Releases** (or the newest successful **Android Build** workflow run).
2. Download `app-release.apk` from the release assets (or from the workflow artifact `muss-android-release`).
3. Open the file on the Android device and confirm the update. The existing app and its data are preserved.

## What's included in 0.2.1

- Arabic RTL / English LTR enterprise UI with light and dark themes.
- Offline-first SQLite storage with outbox sync and conflict tracking, plus Supabase/PostgreSQL backend contract with Row Level Security.
- Double-entry accounting core: chart of accounts, journals with draft → approved → posted maker/checker workflow, immutable posted entries with reversal, financial periods, historical FX rates, fixed-precision `Decimal` money.
- Sales, purchases, inventory (FIFO / weighted average valuation), contacts, cash/banking, expenses/revenue, configurable tax engine, payroll, fixed assets, budgets with posted-actual variance.
- 20 filterable reports with PDF/XLSX/CSV export, permission-gated export actions.
- Local PBKDF2-HMAC-SHA256 sign-in with session gate and RBAC, branch/exchange-rate/tax-rate/user administration, audit trail, verified backup and restore.
- Official MUSS logo applied to the Android legacy/adaptive launcher icons, Android 12+ and legacy splash screens, full iOS AppIcon/LaunchImage asset catalogs, and in-app sign-in/app bar.
- Release signing wired to a persistent upload keystore with a CI-enforced certificate fingerprint, eliminating signature-mismatch install failures between builds.
- Reproducible GitHub Actions pipelines for formatting, static analysis, tests, and release APK/AAB signing and publication.
