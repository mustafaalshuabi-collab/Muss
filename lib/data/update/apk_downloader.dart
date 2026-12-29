// ignore_for_file: deprecated_member_use
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:http/http.dart' as http;
import 'package:muss/data/update/update_config.dart';
import 'package:muss/domain/update/update_models.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

class DownloadCancelToken {
  bool _cancelled = false;

  bool get isCancelled => _cancelled;

  void cancel() => _cancelled = true;
}

class ApkDownloadException implements Exception {
  const ApkDownloadException(this.type, this.message);

  final UpdateFailureType type;
  final String message;

  @override
  String toString() => 'ApkDownloadException($type): $message';
}

class DownloadedApk {
  const DownloadedApk({
    required this.path,
    required this.sizeBytes,
    required this.sha256,
  });

  final String path;
  final int sizeBytes;
  final String sha256;
}

abstract interface class ApkDownloader {
  Future<DownloadedApk> download({
    required UpdateRelease release,
    required String fileName,
    required void Function(double? progress) onProgress,
    DownloadCancelToken? cancelToken,
  });
}

/// Resumable HTTPS APK downloader. Partial files are kept beside a sidecar
/// descriptor so interrupted downloads continue with an HTTP Range request.
/// A completed file is only exposed after its exact size and SHA-256 match the
/// verified release manifest.
class HttpApkDownloader implements ApkDownloader {
  HttpApkDownloader({
    required http.Client client,
    required UpdateConfig config,
    Future<Directory> Function()? directoryProvider,
  }) : _client = client,
       _config = config,
       _directoryProvider = directoryProvider ?? getApplicationSupportDirectory;

  static const int _maxRedirects = 5;

  final http.Client _client;
  final UpdateConfig _config;
  final Future<Directory> Function() _directoryProvider;

  @override
  Future<DownloadedApk> download({
    required UpdateRelease release,
    required String fileName,
    required void Function(double? progress) onProgress,
    DownloadCancelToken? cancelToken,
  }) async {
    final UpdateApk? apk = release.apk;
    if (apk == null) {
      throw const ApkDownloadException(
        UpdateFailureType.metadata,
        'This release does not expose a direct APK',
      );
    }
    if (!RegExp(r'^[A-Za-z0-9._-]+$').hasMatch(fileName) ||
        !fileName.endsWith('.apk')) {
      throw const ApkDownloadException(
        UpdateFailureType.storage,
        'Invalid update file name',
      );
    }
    if (!_isTrusted(apk.url)) {
      throw const ApkDownloadException(
        UpdateFailureType.metadata,
        'Refused untrusted APK download URL',
      );
    }
    final Directory root;
    try {
      root = await _directoryProvider();
    } on FileSystemException catch (error) {
      throw ApkDownloadException(
        UpdateFailureType.storage,
        'Could not resolve update storage: ${error.message}',
      );
    }
    final Directory updatesDir = Directory(p.join(root.path, 'updates'));
    final File finalFile = File(p.join(updatesDir.path, fileName));
    final File partFile = File('${finalFile.path}.part');
    final File metaFile = File('${finalFile.path}.meta.json');
    try {
      await updatesDir.create(recursive: true);
      if (await finalFile.exists()) {
        final _FileDigest digest = await _digestFile(finalFile);
        if (digest.size == apk.sizeBytes && digest.sha256 == apk.sha256) {
          progress(1);
          return DownloadedApk(
            path: finalFile.path,
            sizeBytes: digest.size,
            sha256: digest.sha256,
          );
        }
        await _deleteIfExists(finalFile);
      }
      await _preparePartial(
        partFile: partFile,
        metaFile: metaFile,
        apk: apk,
      );
    } on FileSystemException catch (error) {
      throw ApkDownloadException(
        UpdateFailureType.storage,
        'Could not prepare update storage: ${error.message}',
      );
    }

    bool restartedAfterRangeMismatch = false;
    while (true) {
      if (cancelToken?.isCancelled ?? false) {
        throw const ApkDownloadException(
          UpdateFailureType.cancelled,
          'Update download canceled',
        );
      }
      final int existingLength = await partFile.exists()
          ? await partFile.length()
          : 0;
      if (existingLength > apk.sizeBytes) {
        await _deletePartial(partFile, metaFile);
        continue;
      }
      if (existingLength == apk.sizeBytes && existingLength > 0) {
        try {
          return await _finalize(
            partFile: partFile,
            metaFile: metaFile,
            finalFile: finalFile,
            apk: apk,
            progress: progress,
          );
        } on ApkDownloadException catch (error) {
          if (error.type == UpdateFailureType.integrity &&
              !restartedAfterRangeMismatch) {
            restartedAfterRangeMismatch = true;
            await _writeMeta(metaFile, apk);
            continue;
          }
          rethrow;
        }
      }
      if (existingLength > 0) {
        progress(
          (existingLength / apk.sizeBytes).clamp(0.0, 0.999),
        );
      } else {
        progress(0);
      }
      final http.StreamedResponse response = await _sendFollowingRedirects(
        apk.url,
        rangeStart: existingLength,
      );
      if (response.statusCode == 416 && !restartedAfterRangeMismatch) {
        await response.stream.drain<void>();
        restartedAfterRangeMismatch = true;
        await _deletePartial(partFile, metaFile);
        await _writeMeta(metaFile, apk);
        continue;
      }
      final bool append = existingLength > 0 && response.statusCode == 206;
      if (response.statusCode != 200 && response.statusCode != 206) {
        await response.stream.drain<void>();
        throw ApkDownloadException(
          UpdateFailureType.server,
          'Update server returned HTTP ${response.statusCode}',
        );
      }
      if (append) {
        final String? contentRange = response.headers['content-range'];
        if (contentRange == null ||
            !contentRange.toLowerCase().startsWith(
              'bytes $existingLength-',
            )) {
          await response.stream.drain<void>();
          restartedAfterRangeMismatch = true;
          await _deletePartial(partFile, metaFile);
          await _writeMeta(metaFile, apk);
          continue;
        }
      }
      final int startOffset = append ? existingLength : 0;
      int received = startOffset;
      final IOSink sink = partFile.openWrite(
        mode: append ? FileMode.append : FileMode.write,
      );
      try {
        await for (final List<int> chunk in response.stream.timeout(
          _config.downloadTimeout,
        )) {
          if (cancelToken?.isCancelled ?? false) {
            throw const ApkDownloadException(
              UpdateFailureType.cancelled,
              'Update download canceled',
            );
          }
          received += chunk.length;
          if (received > apk.sizeBytes) {
            throw const ApkDownloadException(
              UpdateFailureType.integrity,
              'Update server sent more bytes than the verified APK size',
            );
          }
          sink.add(chunk);
          progress((received / apk.sizeBytes).clamp(0.0, 0.999));
        }
        await sink.flush();
      } on SocketException catch (error) {
        throw ApkDownloadException(
          UpdateFailureType.offline,
          'Download interrupted: ${error.message}',
        );
      } on TimeoutException {
        throw const ApkDownloadException(
          UpdateFailureType.network,
          'Update download timed out; it can be resumed',
        );
      } on http.ClientException catch (error) {
        throw ApkDownloadException(
          UpdateFailureType.network,
          'Download interrupted: ${error.message}',
        );
      } on ApkDownloadException {
        rethrow;
      } on FileSystemException catch (error) {
        throw ApkDownloadException(
          UpdateFailureType.storage,
          'Could not write update file: ${error.message}',
        );
      } on IOException catch (error) {
        throw ApkDownloadException(
          UpdateFailureType.network,
          'Download interrupted: ${error.message}',
        );
      } finally {
        await sink.close();
      }
      final int actualLength = await partFile.length();
      if (received != apk.sizeBytes || actualLength != apk.sizeBytes) {
        if (actualLength < apk.sizeBytes) {
          throw const ApkDownloadException(
            UpdateFailureType.network,
            'Update download ended early; it can be resumed',
          );
        }
        await _deletePartial(partFile, metaFile);
        throw const ApkDownloadException(
          UpdateFailureType.integrity,
          'Downloaded APK size does not match the verified size',
        );
      }
      try {
        return await _finalize(
          partFile: partFile,
          metaFile: metaFile,
          finalFile: finalFile,
          apk: apk,
          progress: progress,
        );
      } on ApkDownloadException catch (error) {
        if (error.type == UpdateFailureType.integrity &&
            !restartedAfterRangeMismatch) {
          restartedAfterRangeMismatch = true;
          await _writeMeta(metaFile, apk);
          continue;
        }
        rethrow;
      }
    }
  }

  Future<http.StreamedResponse> _sendFollowingRedirects(
    Uri initial, {
    required int rangeStart,
  }) async {
    Uri current = initial;
    for (int redirect = 0; redirect <= _maxRedirects; redirect++) {
      if (!_isTrusted(current)) {
        throw const ApkDownloadException(
          UpdateFailureType.metadata,
          'Refused untrusted APK download redirect',
        );
      }
      final http.Request request = http.Request('GET', current)
        ..followRedirects = false
        ..headers['Accept'] = 'application/octet-stream';
      if (rangeStart > 0) {
        request.headers['Range'] = 'bytes=$rangeStart-';
      }
      final http.StreamedResponse response;
      try {
        response = await _client.send(request).timeout(_config.downloadTimeout);
      } on SocketException catch (error) {
        throw ApkDownloadException(
          UpdateFailureType.offline,
          'No network connection: ${error.message}',
        );
      } on TimeoutException {
        throw const ApkDownloadException(
          UpdateFailureType.network,
          'Update download timed out; it can be resumed',
        );
      } on http.ClientException catch (error) {
        throw ApkDownloadException(
          UpdateFailureType.network,
          'Could not reach update server: ${error.message}',
        );
      }
      if (response.isRedirect ||
          (response.statusCode >= 300 && response.statusCode < 400)) {
        final String? location = response.headers['location'];
        await response.stream.drain<void>();
        if (location == null || location.trim().isEmpty) {
          throw const ApkDownloadException(
            UpdateFailureType.server,
            'Update server returned a redirect without a location',
          );
        }
        final Uri? next = Uri.tryParse(location);
        if (next == null) {
          throw const ApkDownloadException(
            UpdateFailureType.metadata,
            'Update server returned an invalid redirect',
          );
        }
        current = current.resolveUri(next);
        continue;
      }
      return response;
    }
    throw const ApkDownloadException(
      UpdateFailureType.metadata,
      'Too many redirects while downloading the update',
    );
  }

  Future<void> _preparePartial({
    required File partFile,
    required File metaFile,
    required UpdateApk apk,
  }) async {
    if (await partFile.exists()) {
      if (await metaFile.exists()) {
        try {
          final Object? decoded = jsonDecode(await metaFile.readAsString());
          if (decoded is Map<String, Object?> &&
              decoded['url'] == apk.url.toString() &&
              decoded['sha256'] == apk.sha256 &&
              decoded['sizeBytes'] == apk.sizeBytes) {
            return;
          }
        } on FormatException {
          // Stale or corrupt sidecar: restart the partial download.
        }
      }
      await _deletePartial(partFile, metaFile);
    }
    await _writeMeta(metaFile, apk);
  }

  Future<void> _writeMeta(File metaFile, UpdateApk apk) async {
    try {
      await metaFile.writeAsString(
        jsonEncode(<String, Object?>{
          'url': apk.url.toString(),
          'sha256': apk.sha256,
          'sizeBytes': apk.sizeBytes,
        }),
        flush: true,
      );
    } on FileSystemException catch (error) {
      throw ApkDownloadException(
        UpdateFailureType.storage,
        'Could not persist update metadata: ${error.message}',
      );
    }
  }

  Future<DownloadedApk> _finalize({
    required File partFile,
    required File metaFile,
    required File finalFile,
    required UpdateApk apk,
    required void Function(double? progress) progress,
  }) async {
    final _FileDigest digest = await _digestFile(partFile);
    if (digest.size != apk.sizeBytes || digest.sha256 != apk.sha256) {
      await _deletePartial(partFile, metaFile);
      throw const ApkDownloadException(
        UpdateFailureType.integrity,
        'Downloaded APK failed SHA-256 or size verification',
      );
    }
    try {
      if (await finalFile.exists()) {
        await _deleteIfExists(finalFile);
      }
      await partFile.rename(finalFile.path);
      await _deleteIfExists(metaFile);
    } on FileSystemException catch (error) {
      throw ApkDownloadException(
        UpdateFailureType.storage,
        'Could not finalize update file: ${error.message}',
      );
    }
    progress(1);
    return DownloadedApk(
      path: finalFile.path,
      sizeBytes: digest.size,
      sha256: digest.sha256,
    );
  }

  Future<_FileDigest> _digestFile(File file) async {
    try {
      final int size = await file.length();
      final Digest digest = await sha256.bind(file.openRead()).first;
      return _FileDigest(size: size, sha256: digest.toString());
    } on FileSystemException catch (error) {
      throw ApkDownloadException(
        UpdateFailureType.storage,
        'Could not read update file: ${error.message}',
      );
    }
  }

  Future<void> _deletePartial(File partFile, File metaFile) async {
    await _deleteIfExists(partFile);
    await _deleteIfExists(metaFile);
  }

  Future<void> _deleteIfExists(File file) async {
    if (await file.exists()) {
      await file.delete();
    }
  }

  bool _isTrusted(Uri uri) {
    return uri.scheme == 'https' &&
        uri.host.isNotEmpty &&
        (!uri.hasPort || uri.port == 443) &&
        uri.userInfo.isEmpty &&
        _config.allowedDownloadHosts.contains(uri.host.toLowerCase());
  }
}

class _FileDigest {
  const _FileDigest({required this.size, required this.sha256});

  final int size;
  final String sha256;
}
