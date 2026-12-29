// ignore_for_file: deprecated_member_use
import 'dart:convert';

import 'package:muss/data/update/apk_downloader.dart';
import 'package:muss/data/update/installed_version_source.dart';
import 'package:muss/data/update/update_config.dart';
import 'package:muss/data/update/update_metadata_client.dart';
import 'package:muss/data/update/update_platform.dart';
import 'package:muss/data/update/update_store.dart';
import 'package:muss/domain/update/update_models.dart';

class FakeUpdateStore implements UpdateStore {
  DateTime? lastCheck;
  int? notifiedVersionCode;
  DateTime? notifiedAt;
  int? snoozedVersionCode;
  DateTime? snoozeDeadline;

  @override
  Future<DateTime?> lastCheckAt() async => lastCheck;

  @override
  Future<void> setLastCheckAt(DateTime at) async {
    lastCheck = at;
  }

  @override
  Future<int?> lastNotifiedVersionCode() async => notifiedVersionCode;

  @override
  Future<DateTime?> lastNotifiedAt() async => notifiedAt;

  @override
  Future<void> markNotified(int versionCode, DateTime at) async {
    notifiedVersionCode = versionCode;
    notifiedAt = at;
  }

  @override
  Future<DateTime?> snoozeUntil(int versionCode) async {
    if (snoozedVersionCode != versionCode) return null;
    return snoozeDeadline;
  }

  @override
  Future<void> snooze(int versionCode, DateTime until) async {
    snoozedVersionCode = versionCode;
    snoozeDeadline = until;
  }
}

class FakeInstalledVersionSource implements InstalledVersionSource {
  FakeInstalledVersionSource(this.version);

  InstalledVersion version;

  @override
  Future<InstalledVersion> read() async => version;
}

class FakeMetadataSource implements UpdateMetadataSource {
  FakeMetadataSource([this.manifest]);

  UpdateManifest? manifest;
  Object? failure;
  int fetchCount = 0;

  @override
  Future<UpdateManifest> fetch() async {
    fetchCount++;
    final Object? error = failure;
    if (error != null) throw error;
    final UpdateManifest? value = manifest;
    if (value == null) {
      throw const UpdateMetadataException(
        UpdateFailureType.metadata,
        'No fake manifest configured',
      );
    }
    return value;
  }
}

class FakeUpdatePlatform implements UpdatePlatform {
  bool installedFromPlay = false;
  PlayUpdateInfo? playInfo;
  PlayUpdateResult flexibleResult = PlayUpdateResult.success;
  PlayUpdateResult immediateResult = PlayUpdateResult.success;
  PlayUpdateResult completeResult = PlayUpdateResult.success;
  bool canInstall = true;
  InstallLaunchStatus installLaunch = InstallLaunchStatus.started;
  bool storeOpened = true;

  int isPlayCalls = 0;
  int checkPlayCalls = 0;
  int flexibleCalls = 0;
  int immediateCalls = 0;
  int completeCalls = 0;
  int canInstallCalls = 0;
  int permissionSettingsCalls = 0;
  int storeCalls = 0;
  final List<String> installerPaths = <String>[];

  @override
  Future<bool> isInstalledFromPlayStore() async {
    isPlayCalls++;
    return installedFromPlay;
  }

  @override
  Future<PlayUpdateInfo?> checkPlayUpdate() async {
    checkPlayCalls++;
    return playInfo;
  }

  @override
  Future<PlayUpdateResult> startFlexibleUpdate() async {
    flexibleCalls++;
    return flexibleResult;
  }

  @override
  Future<PlayUpdateResult> performImmediateUpdate() async {
    immediateCalls++;
    return immediateResult;
  }

  @override
  Future<PlayUpdateResult> completeFlexibleUpdate() async {
    completeCalls++;
    return completeResult;
  }

  @override
  Future<bool> canRequestPackageInstalls() async {
    canInstallCalls++;
    return canInstall;
  }

  @override
  Future<void> openInstallPermissionSettings() async {
    permissionSettingsCalls++;
  }

  @override
  Future<InstallLaunchStatus> openApkInstaller(String path) async {
    installerPaths.add(path);
    return installLaunch;
  }

  @override
  Future<bool> openStoreUrl(Uri url) async {
    storeCalls++;
    return storeOpened;
  }
}

class FakeApkDownloader implements ApkDownloader {
  Object? failure;
  String? resultPath;
  int calls = 0;
  String? lastFileName;
  UpdateRelease? lastRelease;
  DownloadCancelToken? lastToken;

  @override
  Future<DownloadedApk> download({
    required UpdateRelease release,
    required String fileName,
    required void Function(double? progress) onProgress,
    DownloadCancelToken? cancelToken,
  }) async {
    calls++;
    lastRelease = release;
    lastFileName = fileName;
    lastToken = cancelToken;
    onProgress(0.4);
    final Object? error = failure;
    if (error != null) throw error;
    onProgress(1);
    final UpdateApk? apk = release.apk;
    return DownloadedApk(
      path: resultPath ?? '/tmp/muss-update-${release.versionCode}.apk',
      sizeBytes: apk?.sizeBytes ?? 0,
      sha256: apk?.sha256 ?? '',
    );
  }
}

UpdateManifest testManifest({
  int versionCode = 41,
  String versionName = '0.3.0',
  int minimumSupportedVersionCode = 29,
  bool mandatory = false,
  bool includeApk = true,
  bool includePlayStore = false,
  String? apkUrl,
  String? playStoreUrl,
  String summaryEn = 'Safer updates and improved reliability.',
  String summaryAr = 'تحديثات أكثر أمانًا وموثوقية.',
}) {
  final String sha = 'a' * 64;
  final Map<String, Object?> release = <String, Object?>{
    'versionName': versionName,
    'versionCode': versionCode,
    'releaseDate': '2026-12-29',
    'minimumSupportedVersionCode': minimumSupportedVersionCode,
    'mandatory': mandatory,
    'distribution': includeApk
        ? (includePlayStore ? 'both' : 'direct')
        : 'play',
  };
  if (includePlayStore) {
    release['playStoreUrl'] =
        playStoreUrl ??
        'https://play.google.com/store/apps/details?id=com.muss.app';
  }
  if (includeApk) {
    release['apk'] = <String, Object?>{
      'url':
          apkUrl ??
          'https://github.com/mustafaalshuabi-collab/Muss/releases/download/v$versionName/app-release.apk',
      'sha256': sha,
      'sizeBytes': 123456,
    };
  }
  release['releaseNotes'] = <String, Object?>{
    'en': <String, Object?>{
      'summary': summaryEn,
      'newFeatures': <String>['Automatic update checks'],
      'improvements': <String>['Faster downloads'],
      'bugFixes': <String>['Fixed resume after interruption'],
    },
    'ar': <String, Object?>{
      'summary': summaryAr,
      'newFeatures': <String>['التحقق التلقائي من التحديثات'],
      'improvements': <String>['تنزيلات أسرع'],
      'bugFixes': <String>['إصلاح الاستكمال بعد الانقطاع'],
    },
  };
  return UpdateManifest.parse(
    jsonEncode(<String, Object?>{
      'schemaVersion': 1,
      'generatedAt': '2026-12-29T10:00:00Z',
      'packageId': 'com.muss.app',
      'release': release,
    }),
    expectedPackageId: 'com.muss.app',
    allowedHosts: const UpdateConfig().allowedDownloadHosts,
  );
}
