// ignore_for_file: deprecated_member_use
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:http/http.dart' as http;
import 'package:muss/data/update/update_config.dart';
import 'package:muss/domain/update/update_models.dart';

abstract interface class UpdateMetadataSource {
  Future<UpdateManifest> fetch();
}

class UpdateMetadataException implements Exception {
  const UpdateMetadataException(this.type, this.message);

  final UpdateFailureType type;
  final String message;

  @override
  String toString() => 'UpdateMetadataException($type): $message';
}

/// Fetches and validates the public manifest over HTTPS with manual redirect
/// validation so a redirect can never downgrade transport or escape trusted
/// GitHub origins.
class HttpUpdateMetadataSource implements UpdateMetadataSource {
  HttpUpdateMetadataSource({
    required http.Client client,
    required UpdateConfig config,
  }) : _client = client,
       _config = config;

  static const int _maxRedirects = 5;

  final http.Client _client;
  final UpdateConfig _config;

  @override
  Future<UpdateManifest> fetch() async {
    final Uri uri = _config.manifestUri;
    if (!_isTrusted(uri, _config.allowedMetadataHosts)) {
      throw const UpdateMetadataException(
        UpdateFailureType.metadata,
        'Update manifest URL must use HTTPS on a trusted host',
      );
    }
    try {
      final Uint8List bytes = await _downloadManifestBytes(uri);
      final String body = utf8.decode(bytes);
      return UpdateManifest.parse(
        body,
        expectedPackageId: _config.packageId,
        allowedHosts: _config.allowedDownloadHosts,
      );
    } on UpdateMetadataException {
      rethrow;
    } on FormatException catch (error) {
      throw UpdateMetadataException(
        UpdateFailureType.metadata,
        'Update manifest failed validation: ${error.message}',
      );
    } on SocketException catch (error) {
      throw UpdateMetadataException(
        UpdateFailureType.offline,
        'No network connection: ${error.message}',
      );
    } on TimeoutException {
      throw const UpdateMetadataException(
        UpdateFailureType.network,
        'Update server timed out',
      );
    } on http.ClientException catch (error) {
      throw UpdateMetadataException(
        UpdateFailureType.network,
        'Could not reach update server: ${error.message}',
      );
    } on HandshakeException catch (error) {
      throw UpdateMetadataException(
        UpdateFailureType.metadata,
        'TLS validation failed: ${error.message}',
      );
    }
  }

  Future<Uint8List> _downloadManifestBytes(Uri initial) async {
    Uri current = initial;
    for (int redirect = 0; redirect <= _maxRedirects; redirect++) {
      if (!_isTrusted(current, _config.allowedMetadataHosts)) {
        throw const UpdateMetadataException(
          UpdateFailureType.metadata,
          'Refused untrusted update manifest redirect',
        );
      }
      final http.Request request = http.Request('GET', current)
        ..followRedirects = false
        ..headers['Accept'] = 'application/json';
      final http.StreamedResponse response = await _client
          .send(request)
          .timeout(_config.metadataTimeout);
      if (response.isRedirect ||
          (response.statusCode >= 300 && response.statusCode < 400)) {
        final String? location = response.headers['location'];
        await response.stream.drain<void>();
        if (location == null || location.trim().isEmpty) {
          throw const UpdateMetadataException(
            UpdateFailureType.server,
            'Update server returned a redirect without a location',
          );
        }
        final Uri? next = Uri.tryParse(location);
        if (next == null) {
          throw const UpdateMetadataException(
            UpdateFailureType.metadata,
            'Update server returned an invalid redirect',
          );
        }
        current = current.resolveUri(next);
        continue;
      }
      if (response.statusCode != 200) {
        await response.stream.drain<void>();
        throw UpdateMetadataException(
          UpdateFailureType.server,
          'Update server returned HTTP ${response.statusCode}',
        );
      }
      final BytesBuilder builder = BytesBuilder(copy: false);
      int total = 0;
      try {
        await for (final List<int> chunk in response.stream.timeout(
          _config.metadataTimeout,
        )) {
          total += chunk.length;
          if (total > _config.maxMetadataBytes) {
            throw const UpdateMetadataException(
              UpdateFailureType.metadata,
              'Update manifest is larger than allowed',
            );
          }
          builder.add(chunk);
        }
      } on TimeoutException {
        throw const UpdateMetadataException(
          UpdateFailureType.network,
          'Update server timed out',
        );
      }
      return builder.takeBytes();
    }
    throw const UpdateMetadataException(
      UpdateFailureType.metadata,
      'Too many redirects while fetching update manifest',
    );
  }

  bool _isTrusted(Uri uri, Set<String> allowedHosts) {
    return uri.scheme == 'https' &&
        uri.host.isNotEmpty &&
        (!uri.hasPort || uri.port == 443) &&
        uri.userInfo.isEmpty &&
        allowedHosts.contains(uri.host.toLowerCase());
  }
}
