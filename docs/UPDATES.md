# Automatic Updates and Version Management

MUSS checks for validated releases on launch and when the app resumes. Updates are delivered in place and keep every local organization, journal, document, stock record, balance, user and setting.

## Delivery modes

| Install source | Delivery path |
| --- | --- |
| Installed from Google Play (`com.android.vending`) | Google Play Core In-App Updates through `in_app_update` |
| Sideloaded / direct APK | Verified HTTPS APK download followed by the Android system installer |

Google Play Core in-app updates are only used when the package manager reports that MUSS was installed by Google Play. A sideloaded APK is never assumed to have Play Core support.

### Flexible and immediate Play updates

- Normal releases use a flexible update, which downloads in the background and then asks the user to restart and install.
- Mandatory releases (`mandatory: true` or an installed version below `minimumSupportedVersionCode`) request the immediate Play flow when Play allows it.
- If Play does not know about the update or cannot run the flow, MUSS falls back to the verified direct APK when the release publishes one.
- A Play update downloaded before a process restart is recovered on launch with a fresh `checkForUpdate` call before `completeFlexibleUpdate`.

### Direct APK updates

- The APK is downloaded from the verified manifest URL over HTTPS with redirects restricted to trusted GitHub/Play hosts.
- Partial downloads are stored in app-private support storage under `updates/` with a sidecar descriptor. Interrupted downloads resume with HTTP `Range` requests.
- The completed file must match both the manifest `sizeBytes` and `sha256`. A mismatch deletes the file and shows a localized integrity error.
- Android's package installer validates the APK signature and asks for user confirmation. MUSS never performs a silent install or bypasses Android permission prompts.
- On Android 8+, the app checks `canRequestPackageInstalls` and opens the system "Install unknown apps" settings for MUSS when needed. The user returns to the app and the installer handoff resumes.
- The APK is shared only through the app-private `${applicationId}.updates.fileprovider` (`res/xml/update_file_paths.xml` pointing at `files/updates/`).

## Version metadata

The release workflow publishes the manifest at:

`https://raw.githubusercontent.com/mustafaalshuabi-collab/Muss/updates/latest.json`

The manifest is also attached to each GitHub Release as `update-manifest.json`. Schema version 1:

```json
{
  "schemaVersion": 1,
  "generatedAt": "2026-12-29T10:00:00Z",
  "packageId": "com.muss.app",
  "release": {
    "versionName": "0.3.0",
    "versionCode": 41,
    "releaseDate": "2026-12-29",
    "minimumSupportedVersionCode": 29,
    "mandatory": false,
    "distribution": "direct",
    "apk": {
      "url": "https://github.com/mustafaalshuabi-collab/Muss/releases/download/v0.3.0/app-release.apk",
      "sha256": "…64 lowercase hex characters…",
      "sizeBytes": 12345678
    },
    "releaseNotes": {
      "en": {"summary": "…", "newFeatures": ["…"], "improvements": ["…"], "bugFixes": ["…"]},
      "ar": {"summary": "…", "newFeatures": ["…"], "improvements": ["…"], "bugFixes": ["…"]}
    }
  }
}
```

When a real Google Play listing exists, add `playStoreUrl` to the release notes JSON. The workflow then publishes `distribution: "both"` with the Play Store URL and the APK; `distribution: "play"` is supported by the parser when only `playStoreUrl` is present.

### Metadata validation rules

The client rejects the manifest before using it if any of these checks fail:

- HTTPS on a trusted allowlisted host, default port, no user info or fragment.
- JSON object, `schemaVersion == 1`, valid `generatedAt`, and `packageId == com.muss.app`.
- Semantic `versionName`, positive `versionCode`, `YYYY-MM-DD` release date.
- `0 <= minimumSupportedVersionCode <= versionCode`.
- `distribution` matches the published destinations (`direct`, `play`, or `both`).
- APK URL is HTTPS on a trusted host, ends in `.apk`, has a 64-character SHA-256 and a positive size.
- Play Store URL is HTTPS on `play.google.com`, points to `/store/apps/details`, and targets `id=com.muss.app`.
- Bilingual `releaseNotes.en` and `releaseNotes.ar` are present.
- Metadata is capped at 256 KiB; redirects are followed manually and revalidated at every hop.

## Comparison, deduplication and snoozing

- An update is newer only when `release.versionCode > installed.versionCode`; downgrades are never offered.
- Mandatory means `release.mandatory` is true or the installed `versionCode` is below `minimumSupportedVersionCode`.
- Automatic checks run at most once every 6 hours (launch and resume). Manual **Check for Updates** in Settings bypasses the interval.
- The same release code is not shown again within 24 hours, and **Remind Me Later** snoozes that release for 24 hours.
- The update dialog is shown once per notification through a root navigator prompt id, so overlapping resume/launch events do not stack dialogs.
- The English title is exactly **A New MUSS Update Is Available!** and the Arabic dialog is localized and right-to-left. It shows current/latest versions, what's new, feature/improvement/bug-fix sections, **Update** and **Remind Me Later** (hidden for mandatory updates).
- Offline or server failures show a localized message without blocking normal app use. Manual check errors are shown in Settings and in the dialog.

## Data preservation and migrations

- Package identity stays `com.muss.app` and releases use the persistent MUSS upload key, so Android installs new releases in place.
- `versionCode` comes from `pubspec.yaml` (`version: X.Y.Z+CODE`); the release workflow rejects tags that do not match `v<versionName>` and rejects versions not greater than the published manifest.
- SQLite migrations are additive and transactional. Schema v2 adds `products.reorder_level` (default `'5'`) and `stock_lots.expiry_date` without deleting or rewriting posted journals, documents, stock movements, balances or settings.
- Users never need to uninstall, recreate an account/company, restore a backup manually, or re-enter data after updating.

## Release automation

`.github/workflows/android-build.yml` on tag `v*`:

1. Validates `pubspec.yaml` version, `release/notes/<version>.json`, tag match and monotonic version code against the existing manifest.
2. Runs the complete unit/widget test suite.
3. Decodes the persistent keystore from GitHub Secrets and builds signed `app-release.apk` and `app-release.aab`.
4. Verifies the signing certificate fingerprint, package id, version and icon.
5. Generates `update-manifest.json`, `release-notes.md`, and `app-release.apk.sha256`.
6. Publishes all artifacts to the GitHub Release and commits `latest.json` to the `updates` branch.

To cut a release:

1. Bump `version: X.Y.Z+CODE` in `pubspec.yaml` (higher `CODE`).
2. Add `release/notes/X.Y.Z.json` with matching `versionName`, `versionCode`, release date, mandatory flag, optional `playStoreUrl`, and bilingual notes.
3. Commit to `main`, wait for green CI, then tag `vX.Y.Z` and push the tag.
