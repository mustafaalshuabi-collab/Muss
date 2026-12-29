# MUSS

Offline-first, double-entry accounting and business management system built with Flutter. Arabic (RTL) and English (LTR), light/dark, phone/tablet responsive.

> All compilation, static analysis, tests, and Android release builds are executed on GitHub-hosted runners via GitHub Actions. No local Flutter SDK or device debugging is required.

## Capabilities

- **Core accounting**: configurable chart of accounts, immutable posted journals with reversal workflow, strict debit = credit validation, period locking, historical FX conversion, fixed-precision `Decimal` money (never floating point).
- **Commerce**: sales invoices/quotations/orders/credit notes, purchase bills/orders/debit notes, configurable inclusive/exclusive tax, customer/supplier contacts, receipts and payments with document allocation.
- **Inventory**: goods/services, warehouses, opening stock, FIFO and weighted-average valuation, append-only stock movements and automatic COGS postings.
- **Payroll & fixed assets**: employee records, configurable salary components, payslips and payroll journals, asset register, straight-line/declining-balance depreciation and disposal gain/loss.
- **Reporting**: 20 filterable, statement-derived reports with CSV, XLSX, and PDF export. All figures come from posted journal lines — no hardcoded dashboard values.
- **Budgets & approvals**: account budgets with posted-actual variance; journal maker/approver/poster workflow; posted entries remain immutable with reversal-only correction.
- **Multi-tenant administration**: multiple organizations/branches/currencies/exchange rates/periods, PBKDF2-HMAC-SHA256 local sign-in plus Supabase Auth, roles and granular permissions, complete audit trail, verified JSON backup/restore.
- **Offline-first sync**: SQLite (WAL, foreign keys, versioned migrations), durable outbox with idempotency keys, explicit version-conflict detection (no silent overwrite), retry and stale-event recovery. Supabase/PostgREST-compatible backend with user JWT and server-side RLS only.
- **Automatic updates**: validated HTTPS update manifest checks on launch/resume with a bilingual dialog, Google Play flexible/immediate in-app updates for Play installs, resumable SHA-256-verified direct APK updates through the Android system installer for sideloaded installs, and an App Updates section in Settings.

## Architecture

Feature-first Clean Architecture:

```
lib/
  core/        money, errors, storage port, events, theme, localization
  data/        SQLite/in-memory storage, sync outbox, auth, backup, exports, REST client
  domain/      entities, accounting engine, tax/inventory/statement services, domain services
  presentation/ Riverpod 3 providers, GoRouter, responsive shell, UI kit, feature screens
```

Key documents:

- [Architecture](docs/ARCHITECTURE.md)
- [Database Schema](docs/DATABASE_SCHEMA.md)
- [Security & RLS](docs/SECURITY.md)
- [Automatic Updates & Versioning](docs/UPDATES.md)
- [Backend Setup](docs/BACKEND_SETUP.md)
- [Backup & Restore](docs/BACKUP_RESTORE.md)
- [Roadmap](docs/ROADMAP.md)
- [Reference App Notes](docs/REFERENCE_APP_NOTES.md)

## Branding and app icon

The official MUSS logo (`assets/images/muss_logo.png`, byte-identical to the supplied artwork) is applied consistently:

- **Android launcher**: legacy `mipmap-*` icons plus adaptive icons (`mipmap-anydpi-v26/ic_launcher.xml`, `ic_launcher_round.xml`) with the artwork inside the adaptive safe zone on a color-matched navy background.
- **Android splash**: dark-navy `launch_background` (API 21+) and Android 12+ `windowSplashScreenBackground` / `windowSplashScreenAnimatedIcon` in `values-v31` and `values-night-v31`.
- **iOS**: full opaque `AppIcon.appiconset` set, `LaunchImage.imageset`, and `LaunchScreen.storyboard` under `ios/Runner/Assets.xcassets` / `ios/Runner/Base.lproj`.
- **In-app**: the original artwork is bundled via `pubspec.yaml` and shown on the sign-in screen and shell app bar.

## Toolchain

- Flutter `3.50.4` / Dart `3.14.4`
- Riverpod `3`, GoRouter, `decimal`, `sqflite`, `pdf`, `printing`, `excel`, `fl_chart`
- No code generation: all JSON/entity mappers are hand-written and typed

## Validation via GitHub Actions

| Workflow | Purpose |
| --- | --- |
| `.github/workflows/ci.yml` | `dart format` check, `flutter analyze --fatal-infos --fatal-warnings`, dependency audit |
| `.github/workflows/tests.yml` | Unit, widget and SQLite integration tests (`flutter test`) |
| `.github/workflows/android-build.yml` | Tests, validates version/tag/notes, builds signed APK/AAB, verifies certificate/package/version, generates release notes + update manifest, publishes release assets and the `updates` branch manifest |
| `.github/workflows/format.yml` | Manual `workflow_dispatch` helper to apply `dart format` on `main` |

Inspect results under the repository's **Actions** tab and download artifacts from the workflow run pages.

## Installing updates over an existing install

Every release keeps the same Android identity and ships an increasing build number, so a new APK installs as an in-place update — your local data stays intact and nothing needs to be uninstalled:

- **Fixed application id**: `com.muss.app` is pinned in `android/app/build.gradle`, `namespace`, and `MainActivity.kt`. CI fails the build if it ever drifts, so Android always treats a new artifact as the same app.
- **Monotonically increasing `versionCode`**: the build number comes from `version: X.Y.Z+CODE` in `pubspec.yaml`. CI refuses tags that do not match `v<versionName>` and refuses a `versionCode` that does not increase over the published `updates` manifest.
- **Stable signature**: Android additionally requires the same signing key. `android/app/build.gradle` loads the release keystore from `android/key.properties` (written at build time from the repository secrets `MUSS_KEYSTORE_BASE64`, `MUSS_KEYSTORE_PASSWORD`, `MUSS_KEY_ALIAS`, and `MUSS_KEY_PASSWORD`). The keystore is a persistent PKCS#12 upload key stored only in GitHub Secrets; nothing secret is committed or bundled in the app.
- **Enforced in CI**: every push, tag, or manual build fails if the signing secrets are missing instead of silently publishing a debug-signed APK. Pull-request verification builds may use debug signing and are not release artifacts. After building, CI runs `apksigner verify --print-certs` and fails unless the APK is signed by `CN=MUSS` with certificate SHA-256 `04c9b913dfcd74c264830bee0baec232bc34833d3130a88944fd6fe33f6aabe8`.
- **One-time note for older CI builds**: releases `v0.1.0` and `v0.2.0` were built before persistent signing was wired up, so they were signed by throwaway runner debug keys. Replacing one of those installs requires a single clean install of `v0.2.1` or later (export a backup from Settings first if needed). Every release from `v0.2.1` onward shares the same upload key and updates in place without uninstalling or losing data.
- `versionName` and `versionCode` come from `version: X.Y.Z+CODE` in `pubspec.yaml`; release notes live in `release/notes/<versionName>.json`.
- **Releases**: pushing a `v*` tag (for example `git tag v0.3.0 && git push origin v0.3.0`) runs tests, validates metadata, builds signed artifacts, publishes a GitHub Release with `app-release.apk`, `app-release.aab`, `update-manifest.json`, `release-notes.md` and `app-release.apk.sha256`, and updates the `updates` branch manifest consumed by the app. See [docs/UPDATES.md](docs/UPDATES.md) and [docs/RELEASE_NOTES.md](docs/RELEASE_NOTES.md).
- **In-app updates**: MUSS checks the manifest on launch/resume and from Settings → App Updates. Play-installed copies use Play Core flexible/immediate flows; sideloaded copies use resumable HTTPS APK downloads verified by SHA-256 and the Android system installer. Existing local data is migrated additively (schema v2) and never deleted.
- **Automatic checks** can be triggered manually in Settings → App Updates; the update dialog appears automatically at most once per release per deduplication window, with Remind Me Later snoozing for 24 hours.

To install manually: download `app-release.apk` from the newest Android Build run or GitHub Release and open it on the device — it upgrades in place and preserves all existing data.

## Security

- Local user passwords are stored as salted PBKDF2-HMAC-SHA256 hashes; password-protected organizations require sign-in and enforce role permissions, and sessions can be signed out from the shell.
- No service-role keys, database passwords, or secrets are bundled in the Flutter app or committed to Git.
- Backend access uses the authenticated user's JWT plus the public publishable/anon key; tenant isolation is enforced by PostgreSQL Row Level Security.
- See [docs/SECURITY.md](docs/SECURITY.md) before deploying a backend.
