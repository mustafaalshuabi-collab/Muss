// ignore_for_file: deprecated_member_use
import 'dart:convert';

/// Failure categories surfaced by the update pipeline with localized copy.
enum UpdateFailureType {
  offline,
  network,
  server,
  integrity,
  storage,
  permission,
  installer,
  metadata,
  play,
  cancelled,
  unknown,
}

/// How a release can be delivered to an installed app.
enum UpdateDistribution { play, direct, both }

/// Installed application identity used for update comparisons.
class InstalledVersion {
  const InstalledVersion({
    required this.versionName,
    required this.versionCode,
  });

  final String versionName;
  final int versionCode;

  @override
  String toString() => '$versionName ($versionCode)';
}

/// One localized block of release notes.
class LocalizedReleaseNotes {
  const LocalizedReleaseNotes({
    required this.summary,
    required this.newFeatures,
    required this.improvements,
    required this.bugFixes,
  });

  final String summary;
  final List<String> newFeatures;
  final List<String> improvements;
  final List<String> bugFixes;

  bool get isEmpty =>
      summary.isEmpty &&
      newFeatures.isEmpty &&
      improvements.isEmpty &&
      bugFixes.isEmpty;

  factory LocalizedReleaseNotes.fromJson(Object? value, String language) {
    final Map<String, Object?> map = _jsonMap(value, 'releaseNotes.$language');
    return LocalizedReleaseNotes(
      summary: _nonEmptyString(map, 'summary', 'releaseNotes.$language'),
      newFeatures: _stringList(
        map,
        'newFeatures',
        'releaseNotes.$language',
      ),
      improvements: _stringList(
        map,
        'improvements',
        'releaseNotes.$language',
      ),
      bugFixes: _stringList(map, 'bugFixes', 'releaseNotes.$language'),
    );
  }
}

/// Bilingual release notes required by the update dialog.
class UpdateReleaseNotes {
  const UpdateReleaseNotes({required this.english, required this.arabic});

  final LocalizedReleaseNotes english;
  final LocalizedReleaseNotes arabic;

  LocalizedReleaseNotes forLanguage(String languageCode) =>
      languageCode == 'ar' ? arabic : english;

  factory UpdateReleaseNotes.fromJson(Object? value) {
    final Map<String, Object?> map = _jsonMap(value, 'releaseNotes');
    return UpdateReleaseNotes(
      english: LocalizedReleaseNotes.fromJson(map['en'], 'en'),
      arabic: LocalizedReleaseNotes.fromJson(map['ar'], 'ar'),
    );
  }
}

/// Verified APK metadata from the signed release pipeline.
class UpdateApk {
  const UpdateApk({
    required this.url,
    required this.sha256,
    required this.sizeBytes,
  });

  final Uri url;
  final String sha256;
  final int sizeBytes;

  factory UpdateApk.fromJson(
    Object? value, {
    required Set<String> allowedHosts,
  }) {
    final Map<String, Object?> map = _jsonMap(value, 'apk');
    final Uri url = _httpsUri(
      map['url'],
      field: 'apk.url',
      allowedHosts: allowedHosts,
    );
    if (!url.path.toLowerCase().endsWith('.apk')) {
      throw const FormatException('apk.url must point to an APK file');
    }
    final String sha256 = _requiredString(map, 'sha256', 'apk').toLowerCase();
    if (!RegExp(r'^[a-f0-9]{64}$').hasMatch(sha256)) {
      throw const FormatException('apk.sha256 must be a SHA-256 hex digest');
    }
    final int size = _positiveInt(map, 'sizeBytes', 'apk');
    return UpdateApk(url: url, sha256: sha256, sizeBytes: size);
  }
}

/// A single release advertised by the update manifest.
class UpdateRelease {
  const UpdateRelease({
    required this.versionName,
    required this.versionCode,
    required this.releaseDate,
    required this.minimumSupportedVersionCode,
    required this.mandatory,
    required this.distribution,
    required this.releaseNotes,
    this.playStoreUrl,
    this.apk,
  });

  final String versionName;
  final int versionCode;
  final DateTime releaseDate;
  final int minimumSupportedVersionCode;
  final bool mandatory;
  final UpdateDistribution distribution;
  final UpdateReleaseNotes releaseNotes;
  final Uri? playStoreUrl;
  final UpdateApk? apk;

  bool get hasPlayStore => playStoreUrl != null;
  bool get hasApk => apk != null;

  bool isMandatoryFor(InstalledVersion installed) =>
      mandatory || installed.versionCode < minimumSupportedVersionCode;

  bool isNewerThan(InstalledVersion installed) =>
      versionCode > installed.versionCode;

  factory UpdateRelease.fromJson(
    Object? value, {
    required Set<String> allowedHosts,
    required String packageId,
  }) {
    final Map<String, Object?> map = _jsonMap(value, 'release');
    final String versionName = _requiredString(map, 'versionName', 'release');
    if (!RegExp(
      r'^[0-9]+\.[0-9]+\.[0-9]+(?:[-+][0-9A-Za-z.-]+)?$',
    ).hasMatch(versionName)) {
      throw const FormatException('release.versionName is not a semantic version');
    }
    final int versionCode = _positiveInt(map, 'versionCode', 'release');
    final String releaseDateText = _requiredString(
      map,
      'releaseDate',
      'release',
    );
    if (!RegExp(r'^[0-9]{4}-[0-9]{2}-[0-9]{2}$').hasMatch(releaseDateText)) {
      throw const FormatException('release.releaseDate must be YYYY-MM-DD');
    }
    final DateTime? releaseDate = DateTime.tryParse(releaseDateText);
    if (releaseDate == null) {
      throw const FormatException('release.releaseDate is not a valid date');
    }
    final int minimumSupported = _nonNegativeInt(
      map,
      'minimumSupportedVersionCode',
      'release',
    );
    if (minimumSupported > versionCode) {
      throw const FormatException(
        'minimumSupportedVersionCode cannot exceed versionCode',
      );
    }
    final bool mandatory = _requiredBool(map, 'mandatory', 'release');
    final UpdateReleaseNotes notes = UpdateReleaseNotes.fromJson(
      map['releaseNotes'],
    );
    final String? playStoreRaw = _optionalString(map, 'playStoreUrl');
    Uri? playStoreUrl;
    if (playStoreRaw != null && playStoreRaw.isNotEmpty) {
      playStoreUrl = _httpsUri(
        playStoreRaw,
        field: 'release.playStoreUrl',
        allowedHosts: const <String>{'play.google.com'},
      );
      if (playStoreUrl.path != '/store/apps/details' ||
          playStoreUrl.queryParameters['id'] != packageId) {
        throw const FormatException(
          'release.playStoreUrl must open the Play Store listing for this app',
        );
      }
    }
    final Object? apkRaw = map['apk'];
    UpdateApk? apk;
    if (apkRaw != null) {
      apk = UpdateApk.fromJson(apkRaw, allowedHosts: allowedHosts);
    }
    if (playStoreUrl == null && apk == null) {
      throw const FormatException(
        'release must include a Play Store URL or a direct APK',
      );
    }
    final String distributionRaw = _requiredString(
      map,
      'distribution',
      'release',
    );
    final UpdateDistribution distribution;
    switch (distributionRaw) {
      case 'play':
        distribution = UpdateDistribution.play;
      case 'direct':
        distribution = UpdateDistribution.direct;
      case 'both':
        distribution = UpdateDistribution.both;
      default:
        throw const FormatException(
          'release.distribution must be play, direct or both',
        );
    }
    final UpdateDistribution expected = apk != null
        ? (playStoreUrl != null
              ? UpdateDistribution.both
              : UpdateDistribution.direct)
        : UpdateDistribution.play;
    if (distribution != expected) {
      throw const FormatException(
        'release.distribution does not match the published destinations',
      );
    }
    return UpdateRelease(
      versionName: versionName,
      versionCode: versionCode,
      releaseDate: releaseDate,
      minimumSupportedVersionCode: minimumSupported,
      mandatory: mandatory,
      distribution: distribution,
      releaseNotes: notes,
      playStoreUrl: playStoreUrl,
      apk: apk,
    );
  }
}

/// Secure update manifest exposed by the release workflow.
class UpdateManifest {
  const UpdateManifest({
    required this.schemaVersion,
    required this.generatedAt,
    required this.packageId,
    required this.release,
  });

  static const int supportedSchemaVersion = 1;

  final int schemaVersion;
  final DateTime generatedAt;
  final String packageId;
  final UpdateRelease release;

  factory UpdateManifest.parse(
    String body, {
    required String expectedPackageId,
    required Set<String> allowedHosts,
  }) {
    final Object? decoded;
    try {
      decoded = jsonDecode(body);
    } on FormatException {
      throw const FormatException('Update manifest is not valid JSON');
    }
    final Map<String, Object?> map = _jsonMap(decoded, 'manifest');
    final int schemaVersion = _positiveInt(map, 'schemaVersion', 'manifest');
    if (schemaVersion != supportedSchemaVersion) {
      throw FormatException(
        'Unsupported update manifest schema version: $schemaVersion',
      );
    }
    final String generatedText = _requiredString(
      map,
      'generatedAt',
      'manifest',
    );
    final DateTime? generatedAt = DateTime.tryParse(generatedText);
    if (generatedAt == null) {
      throw const FormatException('manifest.generatedAt is not a valid date');
    }
    final String packageId = _requiredString(map, 'packageId', 'manifest');
    if (packageId != expectedPackageId) {
      throw FormatException(
        'Update manifest targets $packageId instead of $expectedPackageId',
      );
    }
    final UpdateRelease release = UpdateRelease.fromJson(
      map['release'],
      allowedHosts: allowedHosts,
      packageId: packageId,
    );
    return UpdateManifest(
      schemaVersion: schemaVersion,
      generatedAt: generatedAt,
      packageId: packageId,
      release: release,
    );
  }
}

Map<String, Object?> _jsonMap(Object? value, String field) {
  if (value is Map<String, Object?>) return value;
  if (value is Map<Object?, Object?>) {
    final Map<String, Object?> result = <String, Object?>{};
    for (final MapEntry<Object?, Object?> entry in value.entries) {
      final Object? key = entry.key;
      if (key is! String) {
        throw FormatException('$field contains a non-string key');
      }
      result[key] = entry.value;
    }
    return result;
  }
  throw FormatException('$field must be a JSON object');
}

String _requiredString(
  Map<String, Object?> map,
  String key,
  String field,
) {
  final Object? value = map[key];
  if (value is! String || value.trim().isEmpty) {
    throw FormatException('$field.$key must be a non-empty string');
  }
  return value.trim();
}

String? _optionalString(Map<String, Object?> map, String key) {
  final Object? value = map[key];
  if (value == null) return null;
  if (value is! String) {
    throw FormatException('$key must be a string');
  }
  return value.trim();
}

String _nonEmptyString(Map<String, Object?> map, String key, String field) {
  final Object? value = map[key];
  if (value is! String || value.trim().isEmpty) {
    throw FormatException('$field.$key must be a non-empty string');
  }
  return value.trim();
}

List<String> _stringList(
  Map<String, Object?> map,
  String key,
  String field,
) {
  final Object? value = map[key];
  if (value == null) return const <String>[];
  if (value is! List<Object?>) {
    throw FormatException('$field.$key must be a list of strings');
  }
  final List<String> result = <String>[];
  for (final Object? item in value) {
    if (item is! String || item.trim().isEmpty) {
      throw FormatException('$field.$key must contain non-empty strings');
    }
    result.add(item.trim());
  }
  return List<String>.unmodifiable(result);
}

int _positiveInt(Map<String, Object?> map, String key, String field) {
  final int value = _intValue(map[key], '$field.$key');
  if (value <= 0) {
    throw FormatException('$field.$key must be positive');
  }
  return value;
}

int _nonNegativeInt(Map<String, Object?> map, String key, String field) {
  final int value = _intValue(map[key], '$field.$key');
  if (value < 0) {
    throw FormatException('$field.$key cannot be negative');
  }
  return value;
}

int _intValue(Object? value, String field) {
  if (value is int) return value;
  if (value is num && value == value.toInt()) return value.toInt();
  throw FormatException('$field must be an integer');
}

bool _requiredBool(Map<String, Object?> map, String key, String field) {
  final Object? value = map[key];
  if (value is! bool) {
    throw FormatException('$field.$key must be a boolean');
  }
  return value;
}

Uri _httpsUri(
  Object? value, {
  required String field,
  required Set<String> allowedHosts,
}) {
  if (value is! String || value.trim().isEmpty) {
    throw FormatException('$field must be an HTTPS URL');
  }
  final Uri? uri = Uri.tryParse(value.trim());
  if (uri == null ||
      uri.scheme != 'https' ||
      uri.host.isEmpty ||
      uri.userInfo.isNotEmpty ||
      uri.hasFragment ||
      (uri.hasPort && uri.port != 443)) {
    throw FormatException('$field must use HTTPS');
  }
  if (!allowedHosts.contains(uri.host.toLowerCase())) {
    throw FormatException('$field host is not trusted: ${uri.host}');
  }
  return uri;
}
