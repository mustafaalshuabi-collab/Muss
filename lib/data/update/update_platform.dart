// ignore_for_file: deprecated_member_use
import 'package:flutter/services.dart';
import 'package:in_app_update/in_app_update.dart';
import 'package:url_launcher/url_launcher.dart';

enum PlayInstallStatus {
  unknown,
  pending,
  downloading,
  installing,
  installed,
  failed,
  canceled,
  downloaded,
}

enum PlayUpdateAvailability {
  unknown,
  updateNotAvailable,
  updateAvailable,
  developerTriggeredUpdateInProgress,
}

enum PlayUpdateResult { success, userDenied, failed }

enum InstallLaunchStatus { started, permissionRequired, failed }

class PlayUpdateInfo {
  const PlayUpdateInfo({
    required this.availability,
    required this.installStatus,
    required this.immediateAllowed,
    required this.flexibleAllowed,
    required this.availableVersionCode,
  });

  final PlayUpdateAvailability availability;
  final PlayInstallStatus installStatus;
  final bool immediateAllowed;
  final bool flexibleAllowed;
  final int? availableVersionCode;
}

abstract interface class UpdatePlatform {
  Future<bool> isInstalledFromPlayStore();
  Future<PlayUpdateInfo?> checkPlayUpdate();
  Future<PlayUpdateResult> startFlexibleUpdate();
  Future<PlayUpdateResult> performImmediateUpdate();
  Future<PlayUpdateResult> completeFlexibleUpdate();
  Future<bool> canRequestPackageInstalls();
  Future<void> openInstallPermissionSettings();
  Future<InstallLaunchStatus> openApkInstaller(String path);
  Future<bool> openStoreUrl(Uri url);
}

/// Android bridge combining Play Core In-App Updates with a native
/// FileProvider/system-installer handoff for direct APK releases.
class AndroidUpdatePlatform implements UpdatePlatform {
  const AndroidUpdatePlatform();

  static const MethodChannel _channel = MethodChannel('com.muss.app/update');

  @override
  Future<bool> isInstalledFromPlayStore() async {
    try {
      return await _channel.invokeMethod<bool>('isInstalledFromPlayStore') ??
          false;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }

  @override
  Future<PlayUpdateInfo?> checkPlayUpdate() async {
    try {
      final AppUpdateInfo info = await InAppUpdate.checkForUpdate();
      return PlayUpdateInfo(
        availability: _mapAvailability(info.updateAvailability),
        installStatus: _mapInstallStatus(info.installStatus),
        immediateAllowed: info.immediateUpdateAllowed,
        flexibleAllowed: info.flexibleUpdateAllowed,
        availableVersionCode: info.availableVersionCode,
      );
    } on MissingPluginException {
      return null;
    } on PlatformException {
      return null;
    }
  }

  @override
  Future<PlayUpdateResult> startFlexibleUpdate() async {
    try {
      return _mapResult(await InAppUpdate.startFlexibleUpdate());
    } on MissingPluginException {
      return PlayUpdateResult.failed;
    } on PlatformException catch (error) {
      if (error.code == 'USER_DENIED_UPDATE') {
        return PlayUpdateResult.userDenied;
      }
      return PlayUpdateResult.failed;
    }
  }

  @override
  Future<PlayUpdateResult> performImmediateUpdate() async {
    try {
      return _mapResult(await InAppUpdate.performImmediateUpdate());
    } on MissingPluginException {
      return PlayUpdateResult.failed;
    } on PlatformException catch (error) {
      if (error.code == 'USER_DENIED_UPDATE') {
        return PlayUpdateResult.userDenied;
      }
      return PlayUpdateResult.failed;
    }
  }

  @override
  Future<PlayUpdateResult> completeFlexibleUpdate() async {
    try {
      // Re-initialize the Play Core manager/AppUpdateInfo after a process
      // restart before asking Play to complete the downloaded update.
      final AppUpdateInfo info = await InAppUpdate.checkForUpdate();
      if (_mapInstallStatus(info.installStatus) !=
          PlayInstallStatus.downloaded) {
        return PlayUpdateResult.failed;
      }
      await InAppUpdate.completeFlexibleUpdate();
      return PlayUpdateResult.success;
    } on MissingPluginException {
      return PlayUpdateResult.failed;
    } on PlatformException {
      return PlayUpdateResult.failed;
    }
  }

  @override
  Future<bool> canRequestPackageInstalls() async {
    try {
      return await _channel.invokeMethod<bool>(
            'canRequestPackageInstalls',
          ) ??
          false;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }

  @override
  Future<void> openInstallPermissionSettings() async {
    try {
      await _channel.invokeMethod<void>('openInstallPermissionSettings');
    } on MissingPluginException {
      return;
    } on PlatformException {
      return;
    }
  }

  @override
  Future<InstallLaunchStatus> openApkInstaller(String path) async {
    try {
      final Map<Object?, Object?>? result = await _channel
          .invokeMethod<Map<Object?, Object?>>(
            'openApkInstaller',
            <String, Object?>{'path': path},
          );
      switch (result?['status']) {
        case 'started':
          return InstallLaunchStatus.started;
        case 'permissionRequired':
          return InstallLaunchStatus.permissionRequired;
        default:
          return InstallLaunchStatus.failed;
      }
    } on MissingPluginException {
      return InstallLaunchStatus.failed;
    } on PlatformException {
      return InstallLaunchStatus.failed;
    }
  }

  @override
  Future<bool> openStoreUrl(Uri url) async {
    if (url.scheme != 'https' || url.host != 'play.google.com') {
      return false;
    }
    try {
      return await launchUrl(url, mode: LaunchMode.externalApplication);
    } on PlatformException {
      return false;
    }
  }

  PlayUpdateAvailability _mapAvailability(UpdateAvailability value) {
    switch (value) {
      case UpdateAvailability.unknown:
        return PlayUpdateAvailability.unknown;
      case UpdateAvailability.updateNotAvailable:
        return PlayUpdateAvailability.updateNotAvailable;
      case UpdateAvailability.updateAvailable:
        return PlayUpdateAvailability.updateAvailable;
      case UpdateAvailability.developerTriggeredUpdateInProgress:
        return PlayUpdateAvailability.developerTriggeredUpdateInProgress;
    }
  }

  PlayInstallStatus _mapInstallStatus(InstallStatus value) {
    switch (value) {
      case InstallStatus.unknown:
        return PlayInstallStatus.unknown;
      case InstallStatus.pending:
        return PlayInstallStatus.pending;
      case InstallStatus.downloading:
        return PlayInstallStatus.downloading;
      case InstallStatus.installing:
        return PlayInstallStatus.installing;
      case InstallStatus.installed:
        return PlayInstallStatus.installed;
      case InstallStatus.failed:
        return PlayInstallStatus.failed;
      case InstallStatus.canceled:
        return PlayInstallStatus.canceled;
      case InstallStatus.downloaded:
        return PlayInstallStatus.downloaded;
    }
  }

  PlayUpdateResult _mapResult(AppUpdateResult value) {
    switch (value) {
      case AppUpdateResult.success:
        return PlayUpdateResult.success;
      case AppUpdateResult.userDeniedUpdate:
        return PlayUpdateResult.userDenied;
      case AppUpdateResult.inAppUpdateFailed:
        return PlayUpdateResult.failed;
    }
  }
}
