// ignore_for_file: deprecated_member_use
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:muss/data/update/apk_downloader.dart';
import 'package:muss/data/update/update_metadata_client.dart';
import 'package:muss/data/update/update_platform.dart';
import 'package:muss/domain/update/update_models.dart';
import 'package:muss/presentation/providers/update_providers.dart';

import '../helpers/update_fixtures.dart';

class _Harness {
  _Harness({
    UpdateManifest? manifest,
    InstalledVersion installed = const InstalledVersion(
      versionName: '0.2.1',
      versionCode: 40,
    ),
  }) : store = FakeUpdateStore(),
       installed = FakeInstalledVersionSource(installed),
       metadata = FakeMetadataSource(manifest ?? testManifest()),
       platform = FakeUpdatePlatform(),
       downloader = FakeApkDownloader() {
    now = DateTime.utc(2026, 12, 29, 10);
    container = ProviderContainer(
      overrides: <Override>[
        updateStoreProvider.overrideWith((Ref ref) async => store),
        installedVersionSourceProvider.overrideWithValue(this.installed),
        updateMetadataSourceProvider.overrideWithValue(metadata),
        updatePlatformProvider.overrideWithValue(platform),
        apkDownloaderProvider.overrideWithValue(downloader),
        nowProvider.overrideWith(
          (Ref ref) =>
              () => now,
        ),
      ],
    );
  }

  final FakeUpdateStore store;
  final FakeInstalledVersionSource installed;
  final FakeMetadataSource metadata;
  final FakeUpdatePlatform platform;
  final FakeApkDownloader downloader;
  late DateTime now;
  late ProviderContainer container;

  UpdateController get controller =>
      container.read(updateControllerProvider.notifier);

  UpdateState get state => container.read(updateControllerProvider);

  void dispose() => container.dispose();
}

void main() {
  group('UpdateController checks', () {
    test(
      'detects a newer release once, then deduplicates and snoozes',
      () async {
        final _Harness h = _Harness();
        addTearDown(h.dispose);

        expect(
          await h.controller.checkForUpdate(manual: false),
          UpdateCheckResult.updateAvailable,
        );
        expect(h.state.phase, UpdatePhase.available);
        expect(h.state.release?.versionCode, 41);
        expect(h.state.mandatory, isFalse);
        expect(h.state.promptId, 1);
        expect(h.store.notifiedVersionCode, 41);
        expect(h.metadata.fetchCount, 1);

        // A second automatic check inside the quiet interval is skipped.
        h.now = h.now.add(const Duration(hours: 1));
        expect(
          await h.controller.checkForUpdate(manual: false),
          UpdateCheckResult.skipped,
        );
        expect(h.metadata.fetchCount, 1);

        // Dismissing snoozes this version for 24 hours.
        await h.controller.remindLater();
        expect(h.state.phase, UpdatePhase.idle);
        expect(h.store.snoozedVersionCode, 41);

        h.now = h.now.add(const Duration(hours: 7));
        expect(
          await h.controller.checkForUpdate(manual: false),
          UpdateCheckResult.suppressed,
        );
        expect(h.metadata.fetchCount, 2);
        expect(h.state.promptId, 1);

        // After the snooze expires the release is offered again.
        h.now = h.now.add(const Duration(hours: 25));
        expect(
          await h.controller.checkForUpdate(manual: false),
          UpdateCheckResult.updateAvailable,
        );
        expect(h.state.promptId, 2);
        expect(h.metadata.fetchCount, 3);
      },
    );

    test('reports no update for an equal or older release', () async {
      final _Harness h = _Harness(
        manifest: testManifest(versionCode: 40, versionName: '0.2.1'),
      );
      addTearDown(h.dispose);

      expect(
        await h.controller.checkForUpdate(manual: true),
        UpdateCheckResult.noUpdate,
      );
      expect(h.state.phase, UpdatePhase.upToDate);
      expect(h.state.release, isNull);
      expect(h.state.error, isNull);
      expect(h.metadata.fetchCount, 1);
    });

    test('does not update Android to a lower versionCode', () async {
      final _Harness h = _Harness(
        manifest: testManifest(versionCode: 39, versionName: '0.2.0'),
        installed: const InstalledVersion(
          versionName: '0.2.1',
          versionCode: 40,
        ),
      );
      addTearDown(h.dispose);

      expect(
        await h.controller.checkForUpdate(manual: false),
        UpdateCheckResult.noUpdate,
      );
      expect(h.state.phase, UpdatePhase.upToDate);
    });

    test(
      'marks releases below minimumSupportedVersionCode as mandatory',
      () async {
        final _Harness h = _Harness(
          manifest: testManifest(minimumSupportedVersionCode: 41),
        );
        addTearDown(h.dispose);

        expect(
          await h.controller.checkForUpdate(manual: false),
          UpdateCheckResult.updateAvailable,
        );
        expect(h.state.mandatory, isTrue);
      },
    );

    test(
      'handles offline metadata errors and retries on the next check',
      () async {
        final _Harness h = _Harness();
        addTearDown(h.dispose);
        h.metadata.failure = const UpdateMetadataException(
          UpdateFailureType.offline,
          'offline',
        );

        expect(
          await h.controller.checkForUpdate(manual: false),
          UpdateCheckResult.error,
        );
        expect(h.state.phase, UpdatePhase.idle);
        expect(h.state.error, UpdateFailureType.offline);
        expect(h.state.promptId, 0);
        expect(h.store.lastCheck, isNull);

        expect(
          await h.controller.checkForUpdate(manual: true),
          UpdateCheckResult.error,
        );
        expect(h.state.phase, UpdatePhase.checkFailed);
        expect(h.state.error, UpdateFailureType.offline);

        h.metadata.failure = null;
        h.metadata.manifest = testManifest();
        expect(
          await h.controller.checkForUpdate(manual: false),
          UpdateCheckResult.updateAvailable,
        );
        expect(h.metadata.fetchCount, 3);
        expect(h.state.phase, UpdatePhase.available);
      },
    );

    test('manual check bypasses interval and snooze suppression', () async {
      final _Harness h = _Harness();
      addTearDown(h.dispose);

      expect(
        await h.controller.checkForUpdate(manual: false),
        UpdateCheckResult.updateAvailable,
      );
      await h.controller.remindLater();
      expect(
        await h.controller.checkForUpdate(manual: true),
        UpdateCheckResult.updateAvailable,
      );
      expect(h.metadata.fetchCount, 2);
      expect(h.state.promptId, 2);
    });
  });

  group('Play Core in-app updates', () {
    test('flexible flow downloads, then completes to restart prompt', () async {
      final _Harness h = _Harness(
        manifest: testManifest(includePlayStore: true),
      );
      addTearDown(h.dispose);
      h.platform
        ..installedFromPlay = true
        ..playInfo = const PlayUpdateInfo(
          availability: PlayUpdateAvailability.updateAvailable,
          installStatus: PlayInstallStatus.unknown,
          immediateAllowed: false,
          flexibleAllowed: true,
          availableVersionCode: 41,
        );

      await h.controller.checkForUpdate(manual: false);
      expect(h.state.phase, UpdatePhase.available);

      await h.controller.updateNow();
      expect(h.platform.flexibleCalls, 1);
      expect(h.platform.immediateCalls, 0);
      expect(h.downloader.calls, 0);
      expect(h.state.phase, UpdatePhase.readyToInstall);
      expect(h.state.playDownloaded, isTrue);

      await h.controller.installReady();
      expect(h.platform.completeCalls, 1);
      expect(h.state.phase, UpdatePhase.awaitingInstall);
      expect(h.state.error, isNull);
    });

    test('mandatory update uses immediate Play flow', () async {
      final _Harness h = _Harness(
        manifest: testManifest(includePlayStore: true, mandatory: true),
      );
      addTearDown(h.dispose);
      h.platform
        ..installedFromPlay = true
        ..playInfo = const PlayUpdateInfo(
          availability: PlayUpdateAvailability.updateAvailable,
          installStatus: PlayInstallStatus.unknown,
          immediateAllowed: true,
          flexibleAllowed: true,
          availableVersionCode: 41,
        );

      await h.controller.checkForUpdate(manual: false);
      expect(h.state.mandatory, isTrue);
      await h.controller.updateNow();
      expect(h.platform.immediateCalls, 1);
      expect(h.platform.flexibleCalls, 0);
      expect(h.state.phase, UpdatePhase.awaitingInstall);
    });

    test('recovers a Play update downloaded before process restart', () async {
      final _Harness h = _Harness(
        manifest: testManifest(includePlayStore: true),
      );
      addTearDown(h.dispose);
      h.platform
        ..installedFromPlay = true
        ..playInfo = const PlayUpdateInfo(
          availability:
              PlayUpdateAvailability.developerTriggeredUpdateInProgress,
          installStatus: PlayInstallStatus.downloaded,
          immediateAllowed: false,
          flexibleAllowed: true,
          availableVersionCode: 41,
        );

      await h.controller.onAppLaunch();
      expect(h.state.phase, UpdatePhase.readyToInstall);
      expect(h.state.playDownloaded, isTrue);
      expect(h.state.promptId, 1);
      expect(h.state.release?.versionCode, 41);
    });

    test('Play failure falls back to the verified direct APK', () async {
      final _Harness h = _Harness(
        manifest: testManifest(includePlayStore: true),
      );
      addTearDown(h.dispose);
      h.platform
        ..installedFromPlay = true
        ..playInfo = const PlayUpdateInfo(
          availability: PlayUpdateAvailability.updateNotAvailable,
          installStatus: PlayInstallStatus.unknown,
          immediateAllowed: false,
          flexibleAllowed: false,
          availableVersionCode: null,
        )
        ..canInstall = true
        ..installLaunch = InstallLaunchStatus.started;

      await h.controller.checkForUpdate(manual: false);
      await h.controller.updateNow();
      expect(h.downloader.calls, 1);
      expect(h.platform.installerPaths, hasLength(1));
      expect(h.state.phase, UpdatePhase.awaitingInstall);
    });
  });

  group('direct APK updates', () {
    test(
      'downloads, requests install permission, then opens installer',
      () async {
        final _Harness h = _Harness();
        addTearDown(h.dispose);
        h.platform
          ..installedFromPlay = false
          ..canInstall = false;

        await h.controller.checkForUpdate(manual: false);
        await h.controller.updateNow();
        expect(h.downloader.calls, 1);
        expect(h.downloader.lastFileName, 'muss-update-41.apk');
        expect(h.state.phase, UpdatePhase.readyToInstall);
        expect(h.state.requiresPermission, isTrue);
        expect(h.state.error, UpdateFailureType.permission);
        expect(h.state.pendingApkPath, contains('muss-update-41.apk'));

        await h.controller.openInstallPermissionSettings();
        expect(h.platform.permissionSettingsCalls, 1);

        h.platform.canInstall = true;
        h.platform.installLaunch = InstallLaunchStatus.started;
        await h.controller.onAppResume();
        expect(h.platform.installerPaths, hasLength(1));
        expect(h.platform.installerPaths.single, h.state.pendingApkPath);
        expect(h.state.phase, UpdatePhase.awaitingInstall);
        expect(h.state.requiresPermission, isFalse);
      },
    );

    test('failed download reports a meaningful error and can retry', () async {
      final _Harness h = _Harness();
      addTearDown(h.dispose);
      h.downloader.failure = const ApkDownloadException(
        UpdateFailureType.integrity,
        'checksum mismatch',
      );

      await h.controller.checkForUpdate(manual: false);
      await h.controller.updateNow();
      expect(h.state.phase, UpdatePhase.failed);
      expect(h.state.error, UpdateFailureType.integrity);
      expect(h.state.release?.versionCode, 41);
      expect(h.state.pendingApkPath, isNull);

      h.downloader.failure = null;
      h.platform.installLaunch = InstallLaunchStatus.started;
      await h.controller.updateNow();
      expect(h.downloader.calls, 2);
      expect(h.state.phase, UpdatePhase.awaitingInstall);
      expect(h.state.error, isNull);
    });

    test(
      'reports offline download errors without losing the release',
      () async {
        final _Harness h = _Harness();
        addTearDown(h.dispose);
        h.downloader.failure = const ApkDownloadException(
          UpdateFailureType.offline,
          'connection dropped',
        );

        await h.controller.checkForUpdate(manual: false);
        await h.controller.updateNow();
        expect(h.state.phase, UpdatePhase.failed);
        expect(h.state.error, UpdateFailureType.offline);
        expect(h.state.release?.versionCode, 41);
      },
    );

    test('installer failure maps to installer error', () async {
      final _Harness h = _Harness();
      addTearDown(h.dispose);
      h.platform
        ..canInstall = true
        ..installLaunch = InstallLaunchStatus.failed;

      await h.controller.checkForUpdate(manual: false);
      await h.controller.updateNow();
      expect(h.state.phase, UpdatePhase.failed);
      expect(h.state.error, UpdateFailureType.installer);
      expect(h.downloader.calls, 1);
    });

    test(
      'resume after in-place install clears prompt and sees latest',
      () async {
        final _Harness h = _Harness();
        addTearDown(h.dispose);
        h.platform.installLaunch = InstallLaunchStatus.started;

        await h.controller.checkForUpdate(manual: false);
        await h.controller.updateNow();
        expect(h.state.phase, UpdatePhase.awaitingInstall);

        h.installed.version = const InstalledVersion(
          versionName: '0.3.0',
          versionCode: 41,
        );
        await h.controller.onAppResume();
        expect(h.state.phase, UpdatePhase.upToDate);
        expect(h.state.release, isNull);
      },
    );
  });
}
