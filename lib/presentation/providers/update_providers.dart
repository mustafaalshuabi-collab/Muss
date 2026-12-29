// ignore_for_file: deprecated_member_use
import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:muss/data/update/apk_downloader.dart';
import 'package:muss/data/update/installed_version_source.dart';
import 'package:muss/data/update/update_config.dart';
import 'package:muss/data/update/update_metadata_client.dart';
import 'package:muss/data/update/update_platform.dart';
import 'package:muss/data/update/update_store.dart';
import 'package:muss/domain/update/update_models.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum UpdatePhase {
  idle,
  checking,
  upToDate,
  available,
  downloading,
  readyToInstall,
  installing,
  awaitingInstall,
  failed,
  checkFailed,
}

enum UpdateCheckResult {
  skipped,
  noUpdate,
  updateAvailable,
  suppressed,
  error,
  busy,
}

class UpdateState {
  const UpdateState({
    this.phase = UpdatePhase.idle,
    this.release,
    this.mandatory = false,
    this.progress,
    this.error,
    this.promptId = 0,
    this.playDownloaded = false,
    this.pendingApkPath,
    this.requiresPermission = false,
  });

  final UpdatePhase phase;
  final UpdateRelease? release;
  final bool mandatory;
  final double? progress;
  final UpdateFailureType? error;
  final int promptId;
  final bool playDownloaded;
  final String? pendingApkPath;
  final bool requiresPermission;

  bool get hasActiveFlow =>
      phase == UpdatePhase.downloading ||
      phase == UpdatePhase.readyToInstall ||
      phase == UpdatePhase.installing ||
      phase == UpdatePhase.awaitingInstall;

  UpdateState copyWith({
    UpdatePhase? phase,
    UpdateRelease? release,
    bool clearRelease = false,
    bool? mandatory,
    double? progress,
    bool clearProgress = false,
    UpdateFailureType? error,
    bool clearError = false,
    int? promptId,
    bool? playDownloaded,
    String? pendingApkPath,
    bool clearPendingApkPath = false,
    bool? requiresPermission,
  }) {
    return UpdateState(
      phase: phase ?? this.phase,
      release: clearRelease ? null : (release ?? this.release),
      mandatory: mandatory ?? this.mandatory,
      progress: clearProgress ? null : (progress ?? this.progress),
      error: clearError ? null : (error ?? this.error),
      promptId: promptId ?? this.promptId,
      playDownloaded: playDownloaded ?? this.playDownloaded,
      pendingApkPath: clearPendingApkPath
          ? null
          : (pendingApkPath ?? this.pendingApkPath),
      requiresPermission: requiresPermission ?? this.requiresPermission,
    );
  }
}

final updateConfigProvider = Provider<UpdateConfig>(
  (_) => const UpdateConfig(),
);

final updateNavigatorKeyProvider = Provider<GlobalKey<NavigatorState>>(
  (_) => GlobalKey<NavigatorState>(),
);

final updateHttpClientProvider = Provider<http.Client>((ref) {
  final http.Client client = http.Client();
  ref.onDispose(client.close);
  return client;
});

final updateMetadataSourceProvider = Provider<UpdateMetadataSource>((ref) {
  return HttpUpdateMetadataSource(
    client: ref.watch(updateHttpClientProvider),
    config: ref.watch(updateConfigProvider),
  );
});

final installedVersionSourceProvider = Provider<InstalledVersionSource>(
  (_) => const PackageInfoInstalledVersionSource(),
);

final installedVersionProvider = FutureProvider<InstalledVersion>(
  (ref) => ref.watch(installedVersionSourceProvider).read(),
);

final updatePlatformProvider = Provider<UpdatePlatform>(
  (_) => const AndroidUpdatePlatform(),
);

final updateStoreProvider = FutureProvider<UpdateStore>((ref) async {
  return SharedPreferencesUpdateStore(await SharedPreferences.getInstance());
});

final apkDownloaderProvider = Provider<ApkDownloader>((ref) {
  return HttpApkDownloader(
    client: ref.watch(updateHttpClientProvider),
    config: ref.watch(updateConfigProvider),
  );
});

final nowProvider = Provider<DateTime Function()>(
  (_) =>
      () => DateTime.now().toUtc(),
);

final updateControllerProvider =
    NotifierProvider<UpdateController, UpdateState>(UpdateController.new);

class UpdateController extends Notifier<UpdateState> {
  bool _checking = false;
  bool _downloadInFlight = false;
  DownloadCancelToken? _downloadToken;
  int _promptCounter = 0;

  @override
  UpdateState build() => const UpdateState();

  UpdateConfig get _config => ref.read(updateConfigProvider);
  DateTime _now() => ref.read(nowProvider)();
  Future<UpdateStore> _store() => ref.read(updateStoreProvider.future);

  bool _isActiveFlow(UpdatePhase phase) =>
      phase == UpdatePhase.downloading ||
      phase == UpdatePhase.readyToInstall ||
      phase == UpdatePhase.installing ||
      phase == UpdatePhase.awaitingInstall;

  Future<void> onAppLaunch() async {
    await _recoverDownloadedPlayUpdate();
    await checkForUpdate(manual: false);
  }

  Future<void> onAppResume() async {
    if (state.phase == UpdatePhase.awaitingInstall) {
      final UpdateRelease? release = state.release;
      bool updated = false;
      if (release != null) {
        try {
          final InstalledVersion installed = await ref
              .read(installedVersionSourceProvider)
              .read();
          updated = installed.versionCode >= release.versionCode;
        } on Exception {
          updated = false;
        }
      }
      if (updated) {
        state = const UpdateState(phase: UpdatePhase.upToDate);
        await checkForUpdate(manual: false);
        return;
      }
      state = const UpdateState(phase: UpdatePhase.idle);
    } else if (state.phase == UpdatePhase.readyToInstall &&
        state.pendingApkPath != null &&
        state.requiresPermission) {
      await _launchDownloadedApk();
      if (state.phase == UpdatePhase.awaitingInstall) return;
    }
    await _recoverDownloadedPlayUpdate();
    await checkForUpdate(manual: false);
  }

  Future<UpdateCheckResult> checkForUpdate({required bool manual}) async {
    if (_checking || _isActiveFlow(state.phase)) {
      return UpdateCheckResult.busy;
    }
    if (!manual &&
        state.phase != UpdatePhase.idle &&
        state.phase != UpdatePhase.upToDate &&
        state.phase != UpdatePhase.checkFailed) {
      return UpdateCheckResult.skipped;
    }
    _checking = true;
    if (manual) {
      state = state.copyWith(
        phase: UpdatePhase.checking,
        clearError: true,
        clearProgress: true,
        clearPendingApkPath: true,
        requiresPermission: false,
        playDownloaded: false,
      );
    }
    try {
      final UpdateStore store = await _store();
      final DateTime now = _now();
      final DateTime? lastCheck = await store.lastCheckAt();
      if (!manual &&
          lastCheck != null &&
          !now.isBefore(lastCheck) &&
          now.difference(lastCheck) < _config.checkInterval) {
        return UpdateCheckResult.skipped;
      }
      final InstalledVersion installed = await ref
          .read(installedVersionSourceProvider)
          .read();
      final UpdateManifest manifest = await ref
          .read(updateMetadataSourceProvider)
          .fetch();
      await store.setLastCheckAt(now);
      final UpdateRelease release = manifest.release;
      if (!release.isNewerThan(installed)) {
        state = state.copyWith(
          phase: UpdatePhase.upToDate,
          clearRelease: true,
          clearError: true,
          clearProgress: true,
          clearPendingApkPath: true,
          mandatory: false,
          playDownloaded: false,
          requiresPermission: false,
        );
        return UpdateCheckResult.noUpdate;
      }
      final bool mandatory = release.isMandatoryFor(installed);
      if (!manual) {
        final DateTime? snoozeUntil = await store.snoozeUntil(
          release.versionCode,
        );
        if (snoozeUntil != null && now.isBefore(snoozeUntil)) {
          return UpdateCheckResult.suppressed;
        }
        final int? notifiedCode = await store.lastNotifiedVersionCode();
        final DateTime? notifiedAt = await store.lastNotifiedAt();
        if (notifiedCode == release.versionCode &&
            notifiedAt != null &&
            now.isBefore(notifiedAt.add(_config.dedupWindow))) {
          return UpdateCheckResult.suppressed;
        }
      }
      await store.markNotified(release.versionCode, now);
      _promptCounter++;
      state = UpdateState(
        phase: UpdatePhase.available,
        release: release,
        mandatory: mandatory,
        promptId: _promptCounter,
      );
      return UpdateCheckResult.updateAvailable;
    } on UpdateMetadataException catch (error) {
      return _handleCheckError(error.type, manual);
    } on Exception {
      return _handleCheckError(UpdateFailureType.unknown, manual);
    } finally {
      _checking = false;
    }
  }

  UpdateCheckResult _handleCheckError(UpdateFailureType type, bool manual) {
    if (manual) {
      state = state.copyWith(
        phase: UpdatePhase.checkFailed,
        clearRelease: true,
        error: type,
        clearProgress: true,
        clearPendingApkPath: true,
        mandatory: false,
        playDownloaded: false,
        requiresPermission: false,
      );
    } else if (state.phase == UpdatePhase.idle ||
        state.phase == UpdatePhase.upToDate ||
        state.phase == UpdatePhase.checkFailed) {
      state = state.copyWith(
        phase: UpdatePhase.idle,
        clearRelease: true,
        error: type,
        clearProgress: true,
        clearPendingApkPath: true,
        mandatory: false,
        playDownloaded: false,
        requiresPermission: false,
      );
    }
    return UpdateCheckResult.error;
  }

  Future<void> _recoverDownloadedPlayUpdate() async {
    if (_checking ||
        _isActiveFlow(state.phase) ||
        state.phase == UpdatePhase.available ||
        state.phase == UpdatePhase.failed) {
      return;
    }
    _checking = true;
    try {
      final UpdatePlatform platform = ref.read(updatePlatformProvider);
      if (!await platform.isInstalledFromPlayStore()) return;
      final PlayUpdateInfo? info = await platform.checkPlayUpdate();
      if (info == null || info.installStatus != PlayInstallStatus.downloaded) {
        return;
      }
      final DateTime now = _now();
      UpdateRelease? release;
      bool mandatory = false;
      try {
        final InstalledVersion installed = await ref
            .read(installedVersionSourceProvider)
            .read();
        final UpdateManifest manifest = await ref
            .read(updateMetadataSourceProvider)
            .fetch();
        if (manifest.release.isNewerThan(installed)) {
          release = manifest.release;
          mandatory = manifest.release.isMandatoryFor(installed);
        } else {
          return;
        }
      } on Exception {
        // Play already downloaded a verified update; offline recovery can
        // still offer the restart prompt without the manifest metadata.
        release = null;
      }
      final UpdateStore store = await _store();
      if (release != null) {
        await store.markNotified(release.versionCode, now);
      }
      _promptCounter++;
      state = UpdateState(
        phase: UpdatePhase.readyToInstall,
        release: release,
        mandatory: mandatory,
        progress: 1,
        promptId: _promptCounter,
        playDownloaded: true,
      );
    } on Exception {
      // Recovery is best-effort; normal update checks still run afterwards.
    } finally {
      _checking = false;
    }
  }

  Future<void> updateNow() async {
    if (_isActiveFlow(state.phase)) return;
    final UpdateRelease? release = state.release;
    if (release == null) return;
    state = state.copyWith(clearError: true, clearProgress: true);
    final UpdatePlatform platform = ref.read(updatePlatformProvider);
    bool installedFromPlay = false;
    try {
      installedFromPlay = await platform.isInstalledFromPlayStore();
    } on Exception {
      installedFromPlay = false;
    }
    if (installedFromPlay && release.hasPlayStore) {
      await _startPlayUpdate(release);
    } else if (release.hasApk) {
      await _startDirectUpdate(release);
    } else if (release.hasPlayStore) {
      await _openExternalStore(release);
    } else {
      state = state.copyWith(
        phase: UpdatePhase.failed,
        error: UpdateFailureType.metadata,
      );
    }
  }

  Future<void> _startPlayUpdate(UpdateRelease release) async {
    final UpdatePlatform platform = ref.read(updatePlatformProvider);
    final PlayUpdateInfo? info = await platform.checkPlayUpdate();
    if (info == null) {
      await _fallbackAfterPlay(release);
      return;
    }
    if (info.installStatus == PlayInstallStatus.downloaded) {
      state = state.copyWith(
        phase: UpdatePhase.readyToInstall,
        progress: 1,
        playDownloaded: true,
        clearError: true,
        clearPendingApkPath: true,
        requiresPermission: false,
      );
      return;
    }
    final bool playKnowsUpdate =
        info.availability == PlayUpdateAvailability.updateAvailable ||
        info.availability ==
            PlayUpdateAvailability.developerTriggeredUpdateInProgress;
    if (!playKnowsUpdate) {
      await _fallbackAfterPlay(release);
      return;
    }
    final bool wantsImmediate = state.mandatory || !info.flexibleAllowed;
    if (wantsImmediate && info.immediateAllowed) {
      state = state.copyWith(
        phase: UpdatePhase.installing,
        clearError: true,
        clearProgress: true,
        playDownloaded: false,
      );
      final PlayUpdateResult result = await platform.performImmediateUpdate();
      _applyPlayResult(result, release, immediate: true);
      return;
    }
    if (info.flexibleAllowed) {
      state = state.copyWith(
        phase: UpdatePhase.downloading,
        clearError: true,
        clearProgress: true,
        playDownloaded: false,
      );
      final PlayUpdateResult result = await platform.startFlexibleUpdate();
      _applyPlayResult(result, release, immediate: false);
      return;
    }
    if (info.immediateAllowed) {
      state = state.copyWith(
        phase: UpdatePhase.installing,
        clearError: true,
        clearProgress: true,
        playDownloaded: false,
      );
      final PlayUpdateResult result = await platform.performImmediateUpdate();
      _applyPlayResult(result, release, immediate: true);
      return;
    }
    await _fallbackAfterPlay(release);
  }

  void _applyPlayResult(
    PlayUpdateResult result,
    UpdateRelease release, {
    required bool immediate,
  }) {
    switch (result) {
      case PlayUpdateResult.success:
        if (immediate) {
          state = state.copyWith(
            phase: UpdatePhase.awaitingInstall,
            clearError: true,
          );
        } else {
          state = state.copyWith(
            phase: UpdatePhase.readyToInstall,
            progress: 1,
            playDownloaded: true,
            clearError: true,
          );
        }
      case PlayUpdateResult.userDenied:
        state = state.copyWith(
          phase: UpdatePhase.available,
          clearError: true,
          clearProgress: true,
        );
      case PlayUpdateResult.failed:
        unawaited(_fallbackAfterPlay(release));
    }
  }

  Future<void> _fallbackAfterPlay(UpdateRelease release) async {
    if (release.hasApk) {
      await _startDirectUpdate(release);
      return;
    }
    if (release.hasPlayStore) {
      await _openExternalStore(release);
      return;
    }
    state = state.copyWith(
      phase: UpdatePhase.failed,
      error: UpdateFailureType.play,
      clearProgress: true,
      playDownloaded: false,
      requiresPermission: false,
    );
  }

  Future<void> _openExternalStore(UpdateRelease release) async {
    final Uri? url = release.playStoreUrl;
    if (url == null) {
      state = state.copyWith(
        phase: UpdatePhase.failed,
        error: UpdateFailureType.play,
      );
      return;
    }
    final bool opened = await ref
        .read(updatePlatformProvider)
        .openStoreUrl(url);
    if (opened) {
      state = state.copyWith(
        phase: UpdatePhase.awaitingInstall,
        clearError: true,
        clearProgress: true,
      );
    } else {
      state = state.copyWith(
        phase: UpdatePhase.failed,
        error: UpdateFailureType.play,
        clearProgress: true,
        playDownloaded: false,
      );
    }
  }

  Future<void> _startDirectUpdate(UpdateRelease release) async {
    final DownloadCancelToken token = DownloadCancelToken();
    _downloadToken = token;
    _downloadInFlight = true;
    state = state.copyWith(
      phase: UpdatePhase.downloading,
      progress: 0,
      clearError: true,
      playDownloaded: false,
      clearPendingApkPath: true,
      requiresPermission: false,
    );
    try {
      final DownloadedApk downloaded = await ref
          .read(apkDownloaderProvider)
          .download(
            release: release,
            fileName: 'muss-update-${release.versionCode}.apk',
            onProgress: (double? value) {
              if (_downloadToken != token ||
                  state.phase != UpdatePhase.downloading) {
                return;
              }
              state = state.copyWith(progress: value);
            },
            cancelToken: token,
          );
      if (token.isCancelled || _downloadToken != token) return;
      _downloadToken = null;
      _downloadInFlight = false;
      state = state.copyWith(
        phase: UpdatePhase.readyToInstall,
        progress: 1,
        pendingApkPath: downloaded.path,
        playDownloaded: false,
        requiresPermission: false,
        clearError: true,
      );
      await _launchDownloadedApk();
    } on ApkDownloadException catch (error) {
      _downloadInFlight = false;
      if (_downloadToken == token) _downloadToken = null;
      if (error.type == UpdateFailureType.cancelled || token.isCancelled) {
        if (state.phase == UpdatePhase.downloading) {
          state = state.copyWith(
            phase: UpdatePhase.available,
            clearProgress: true,
            clearError: true,
          );
        }
        return;
      }
      state = state.copyWith(
        phase: UpdatePhase.failed,
        error: error.type,
        clearProgress: true,
        clearPendingApkPath: true,
        requiresPermission: false,
      );
    } on Exception {
      _downloadInFlight = false;
      if (_downloadToken == token) _downloadToken = null;
      if (token.isCancelled) {
        if (state.phase == UpdatePhase.downloading) {
          state = state.copyWith(
            phase: UpdatePhase.available,
            clearProgress: true,
            clearError: true,
          );
        }
        return;
      }
      state = state.copyWith(
        phase: UpdatePhase.failed,
        error: UpdateFailureType.unknown,
        clearProgress: true,
        clearPendingApkPath: true,
        requiresPermission: false,
      );
    }
  }

  Future<void> _launchDownloadedApk() async {
    final String? path = state.pendingApkPath;
    if (path == null) return;
    final UpdatePlatform platform = ref.read(updatePlatformProvider);
    final bool canInstall = await platform.canRequestPackageInstalls();
    if (!canInstall) {
      state = state.copyWith(
        phase: UpdatePhase.readyToInstall,
        error: UpdateFailureType.permission,
        requiresPermission: true,
      );
      return;
    }
    final InstallLaunchStatus status = await platform.openApkInstaller(path);
    switch (status) {
      case InstallLaunchStatus.started:
        state = state.copyWith(
          phase: UpdatePhase.awaitingInstall,
          clearError: true,
          requiresPermission: false,
        );
      case InstallLaunchStatus.permissionRequired:
        state = state.copyWith(
          phase: UpdatePhase.readyToInstall,
          error: UpdateFailureType.permission,
          requiresPermission: true,
        );
      case InstallLaunchStatus.failed:
        state = state.copyWith(
          phase: UpdatePhase.failed,
          error: UpdateFailureType.installer,
          requiresPermission: false,
        );
    }
  }

  Future<void> installReady() async {
    if (_downloadInFlight || state.phase == UpdatePhase.installing) return;
    if (state.playDownloaded) {
      state = state.copyWith(phase: UpdatePhase.installing, clearError: true);
      final PlayUpdateResult result = await ref
          .read(updatePlatformProvider)
          .completeFlexibleUpdate();
      switch (result) {
        case PlayUpdateResult.success:
          state = state.copyWith(
            phase: UpdatePhase.awaitingInstall,
            clearError: true,
          );
        case PlayUpdateResult.userDenied:
        case PlayUpdateResult.failed:
          state = state.copyWith(
            phase: UpdatePhase.failed,
            error: UpdateFailureType.play,
            clearError: false,
          );
      }
      return;
    }
    await _launchDownloadedApk();
  }

  void cancelDownload() {
    final DownloadCancelToken? token = _downloadToken;
    if (token != null) {
      token.cancel();
    }
  }

  Future<void> remindLater() async {
    final UpdateRelease? release = state.release;
    if (_downloadToken != null) {
      _downloadToken!.cancel();
      _downloadToken = null;
    }
    if (release != null) {
      try {
        final UpdateStore store = await _store();
        await store.snooze(
          release.versionCode,
          _now().add(_config.snoozeDuration),
        );
      } on Exception {
        // Snooze persistence failures must not block dismissing the dialog.
      }
    }
    state = UpdateState(promptId: state.promptId);
  }

  Future<void> openInstallPermissionSettings() async {
    await ref.read(updatePlatformProvider).openInstallPermissionSettings();
  }
}
