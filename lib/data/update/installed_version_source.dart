// ignore_for_file: deprecated_member_use
import 'package:muss/domain/update/update_models.dart';
import 'package:package_info_plus/package_info_plus.dart';

abstract interface class InstalledVersionSource {
  Future<InstalledVersion> read();
}

class PackageInfoInstalledVersionSource implements InstalledVersionSource {
  const PackageInfoInstalledVersionSource();

  @override
  Future<InstalledVersion> read() async {
    final PackageInfo info = await PackageInfo.fromPlatform();
    final int? code = int.tryParse(info.buildNumber.trim());
    if (code == null || code < 0) {
      throw FormatException(
        'Invalid installed build number: ${info.buildNumber}',
      );
    }
    return InstalledVersion(versionName: info.version, versionCode: code);
  }
}
