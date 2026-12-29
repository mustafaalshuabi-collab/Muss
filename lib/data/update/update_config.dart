// ignore_for_file: deprecated_member_use

/// Immutable client configuration for update checks and secure downloads.
class UpdateConfig {
  const UpdateConfig({
    this.manifestUrl =
        'https://raw.githubusercontent.com/mustafaalshuabi-collab/Muss/updates/latest.json',
    this.packageId = 'com.muss.app',
    this.checkInterval = const Duration(hours: 6),
    this.dedupWindow = const Duration(hours: 24),
    this.snoozeDuration = const Duration(hours: 24),
    this.metadataTimeout = const Duration(seconds: 15),
    this.downloadTimeout = const Duration(seconds: 30),
    this.maxMetadataBytes = 256 * 1024,
  });

  /// Public HTTPS endpoint written by the release workflow's `updates` branch.
  final String manifestUrl;
  final String packageId;
  final Duration checkInterval;
  final Duration dedupWindow;
  final Duration snoozeDuration;
  final Duration metadataTimeout;
  final Duration downloadTimeout;
  final int maxMetadataBytes;

  Uri get manifestUri => Uri.parse(manifestUrl);

  /// GitHub-hosted release and manifest origins trusted by the client.
  static const Set<String> trustedHosts = <String>{
    'github.com',
    'api.github.com',
    'raw.githubusercontent.com',
    'objects.githubusercontent.com',
    'release-assets.githubusercontent.com',
    'github-releases.githubusercontent.com',
    'play.google.com',
  };

  Set<String> get allowedMetadataHosts => <String>{
    ...trustedHosts,
    manifestUri.host.toLowerCase(),
  };

  Set<String> get allowedDownloadHosts => <String>{
    ...trustedHosts,
    manifestUri.host.toLowerCase(),
  };
}
