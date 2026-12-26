# Security Model

## Secrets policy

- **Never** commit API keys, service-role keys, database passwords, signing keystores, or OAuth client secrets to Git.
- Client configuration contains only non-secret values: backend URL, organization display settings, and public OAuth client ID if applicable.
- Android release signing uses a persistent PKCS#12 upload keystore decoded at build time from GitHub Actions Secrets (`MUSS_KEYSTORE_BASE64`, `MUSS_KEYSTORE_PASSWORD`, `MUSS_KEY_ALIAS`, `MUSS_KEY_PASSWORD`) into `android/app/upload-keystore.p12`, with `android/key.properties` generated only inside the runner workspace. Both files are git-ignored and never committed.
- Certificate SHA-256 fingerprint `04c9b913dfcd74c264830bee0baec232bc34833d3130a88944fd6fe33f6aabe8` (`CN=MUSS`) is enforced by `apksigner verify --print-certs` on every non-PR build, so all published APKs/AABs share one signature and can update each other in place. Missing secrets fail release builds; only pull-request verification builds may fall back to debug signing and they are never published as releases.
- Add `.env`, `*.jks`, `*.keystore`, `local.properties`, `google-services.json`, and `*.p12` to `.gitignore`.

## Authentication

- Local-first: an administrator creates the first local organization and account offline with a password of at least 6 characters, stored only as a salted PBKDF2-HMAC-SHA256 hash. Once password-protected users exist, the app presents a sign-in gate before the shell; sessions can be signed out from the top bar.
- Cloud mode: Supabase Auth (email/password or OAuth). The client receives a short-lived user JWT and refresh token, stored in `flutter_secure_storage` (Android Keystore-backed).
- Sessions are tracked with hashed tokens; logged-out or revoked sessions cannot access local sensitive data when a passcode/PIN is enabled.

## Authorization

Roles (extensible): `admin`, `accountant`, `cashier`, `salesperson`, `inventory_manager`, `auditor`, plus custom roles defined as permission sets.

Permissions are granular: `<resource>.<view|create|edit|approve|post|export|delete|reversal>`.

Important invariants:
- Auditors have read + export only.
- Cashiers cannot post manual journals or edit posted financial records.
- Posted journal entries are immutable for every role; corrections require a linked reversing journal with `journal.reversal` permission.
- Server-side RLS is authoritative; client checks exist to prevent accidental invalid actions, not as a security boundary.

## Data protection

- TLS required for all backend communication (`https://` only; cleartext disabled in `AndroidManifest.xml` for release).
- SQLite database lives in the app-private directory; no world-readable storage.
- Sensitive exported reports require `reports.export` permission and explicit user confirmation.
- Audit log records actor, action, entity, before/after snapshots, and timestamp; append-only in application code.

## Vulnerability handling

- Pin dependencies in `pubspec.yaml`; CI runs `dart pub audit` when available and records output.
- Report suspected vulnerabilities privately to the repository owner before public disclosure.
