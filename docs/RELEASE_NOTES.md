# MUSS Release Notes

## Release identity and upgrades

- Application id: `com.muss.app` (fixed across every release).
- Every build uses a monotonically increasing `versionCode` (`--build-number` from the CI run), so a new APK installs over an older one as an in-place update and keeps all local data.
- `versionName` follows `version:` in `pubspec.yaml` (currently `0.2.0`).
- Install over an existing copy requires the same signing key. Configure the `MUSS_KEYSTORE_BASE64`, `MUSS_KEYSTORE_PASSWORD`, `MUSS_KEY_ALIAS`, and `MUSS_KEY_PASSWORD` repository secrets; builds without them are debug-signed for testing only.

## How to install

1. Open the latest release under **Releases** (or the newest successful **Android Build** workflow run).
2. Download `app-release.apk` from the release assets (or from the workflow artifact `muss-android-release`).
3. Open the file on the Android device and confirm the update. The existing app and its data are preserved.

## What's included in 0.2.0

- Arabic RTL / English LTR enterprise UI with light and dark themes.
- Offline-first SQLite storage with outbox sync and conflict tracking, plus Supabase/PostgreSQL backend contract with Row Level Security.
- Double-entry accounting core: chart of accounts, journals with draft → approved → posted maker/checker workflow, immutable posted entries with reversal, financial periods, historical FX rates, fixed-precision `Decimal` money.
- Sales, purchases, inventory (FIFO / weighted average valuation), contacts, cash/banking, expenses/revenue, configurable tax engine, payroll, fixed assets, budgets with posted-actual variance.
- 20 filterable reports with PDF/XLSX/CSV export, permission-gated export actions.
- Local PBKDF2-HMAC-SHA256 sign-in with session gate and RBAC, branch/exchange-rate/tax-rate/user administration, audit trail, verified backup and restore.
- Official MUSS logo applied to the Android legacy/adaptive launcher icons, Android 12+ and legacy splash screens, full iOS AppIcon/LaunchImage asset catalogs, and in-app sign-in/app bar.
- Reproducible GitHub Actions pipelines for formatting, static analysis, tests, and release APK/AAB signing and publication.
