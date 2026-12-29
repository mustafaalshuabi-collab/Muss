// ignore_for_file: deprecated_member_use
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:muss/data/update/apk_downloader.dart';
import 'package:muss/data/update/update_config.dart';
import 'package:muss/domain/update/update_models.dart';

class _StreamingStubClient extends http.BaseClient {
  _StreamingStubClient(this.handler);

  final Future<http.StreamedResponse> Function(http.BaseRequest request)
  handler;
  final List<http.BaseRequest> requests = <http.BaseRequest>[];

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) {
    requests.add(request);
    return handler(request);
  }
}

Stream<List<int>> _bytes(List<int> data) =>
    Stream<List<int>>.fromIterable(<List<int>>[data]);

Stream<List<int>> _failingAfter(List<int> prefix) async* {
  yield prefix;
  throw http.ClientException('connection closed');
}

UpdateRelease _releaseFor(List<int> expectedBytes, {String? url}) {
  final String hash = sha256.convert(expectedBytes).toString();
  return UpdateRelease.fromJson(
    <String, Object?>{
      'versionName': '0.3.0',
      'versionCode': 41,
      'releaseDate': '2026-12-29',
      'minimumSupportedVersionCode': 29,
      'mandatory': false,
      'distribution': 'direct',
      'apk': <String, Object?>{
        'url': url ?? 'https://github.com/mustafaalshuabi-collab/Muss/releases/download/v0.3.0/app-release.apk',
        'sha256': hash,
        'sizeBytes': expectedBytes.length,
      },
      'releaseNotes': <String, Object?>{
        'en': <String, Object?>{
          'summary': 'Summary',
          'newFeatures': <String>['Feature'],
          'improvements': <String>[],
          'bugFixes': <String>['Fix'],
        },
        'ar': <String, Object?>{
          'summary': 'ملخص',
          'newFeatures': <String>['ميزة'],
          'improvements': <String>[],
          'bugFixes': <String>['إصلاح'],
        },
      },
    },
    allowedHosts: const UpdateConfig().allowedDownloadHosts,
    packageId: 'com.muss.app',
  );
}

void main() {
  late Directory temp;
  final UpdateConfig config = const UpdateConfig();

  setUp(() async {
    temp = await Directory.systemTemp.createTemp('muss_apk_download_');
  });

  tearDown(() async {
    if (await temp.exists()) {
      await temp.delete(recursive: true);
    }
  });

  test(
    'resumes an interrupted APK download with Range and verifies SHA-256',
    () async {
      final List<int> payload = utf8.encode('0123456789');
      final UpdateRelease release = _releaseFor(payload);
      final _StreamingStubClient client = _StreamingStubClient((
        http.BaseRequest request,
      ) async {
        final String? range = request.headers['Range'];
        if (range == null) {
          return http.StreamedResponse(
            _failingAfter(payload.sublist(0, 4)),
            200,
            headers: const <String, String>{'content-length': '10'},
            request: request,
          );
        }
        expect(range, 'bytes=4-');
        return http.StreamedResponse(
          _bytes(payload.sublist(4)),
          206,
          headers: const <String, String>{
            'content-range': 'bytes 4-9/10',
            'content-length': '6',
          },
          request: request,
        );
      });
      final HttpApkDownloader downloader = HttpApkDownloader(
        client: client,
        config: config,
        directoryProvider: () async => temp,
      );
      final List<double?> progress = <double?>[];

      await expectLater(
        downloader.download(
          release: release,
          fileName: 'muss-update-41.apk',
          onProgress: progress.add,
        ),
        throwsA(
          isA<ApkDownloadException>().having(
            (ApkDownloadException error) => error.type,
            'type',
            UpdateFailureType.network,
          ),
        ),
      );
      final File partFile = File(
        '${temp.path}/updates/muss-update-41.apk.part',
      );
      expect(await partFile.exists(), isTrue);
      expect(await partFile.length(), 4);

      final DownloadedApk result = await downloader.download(
        release: release,
        fileName: 'muss-update-41.apk',
        onProgress: progress.add,
      );
      expect(client.requests, hasLength(2));
      expect(result.sizeBytes, payload.length);
      expect(result.sha256, release.apk!.sha256);
      expect(result.path, endsWith('updates/muss-update-41.apk'));
      expect(await File(result.path).readAsBytes(), payload);
      expect(await partFile.exists(), isFalse);
      expect(await File('${result.path}.meta.json').exists(), isFalse);
      expect(progress.last, 1);

      // A completed, verified file is reused without another network request.
      final DownloadedApk cached = await downloader.download(
        release: release,
        fileName: 'muss-update-41.apk',
        onProgress: progress.add,
      );
      expect(cached.path, result.path);
      expect(client.requests, hasLength(2));
    },
  );

  test('deletes APK data that fails integrity verification', () async {
    final List<int> expected = utf8.encode('expected!');
    final List<int> tampered = utf8.encode('tampered!');
    final UpdateRelease release = _releaseFor(expected);
    final _StreamingStubClient client = _StreamingStubClient(
      (http.BaseRequest request) async => http.StreamedResponse(
        _bytes(tampered),
        200,
        headers: const <String, String>{'content-length': '9'},
        request: request,
      ),
    );
    final HttpApkDownloader downloader = HttpApkDownloader(
      client: client,
      config: config,
      directoryProvider: () async => temp,
    );

    await expectLater(
      downloader.download(
        release: release,
        fileName: 'muss-update-41.apk',
        onProgress: (double? _) {},
      ),
      throwsA(
        isA<ApkDownloadException>().having(
          (ApkDownloadException error) => error.type,
          'type',
          UpdateFailureType.integrity,
        ),
      ),
    );
    expect(client.requests, hasLength(2));
    expect(
      await File('${temp.path}/updates/muss-update-41.apk').exists(),
      isFalse,
    );
    expect(
      await File('${temp.path}/updates/muss-update-41.apk.part').exists(),
      isFalse,
    );
  });

  test('rejects untrusted download redirects', () async {
    final List<int> payload = utf8.encode('apk');
    final UpdateRelease release = _releaseFor(payload);
    final _StreamingStubClient client = _StreamingStubClient(
      (http.BaseRequest request) async => http.StreamedResponse(
        const Stream<List<int>>.empty(),
        302,
        headers: const <String, String>{
          'location': 'https://evil.example/app-release.apk',
        },
        request: request,
      ),
    );
    final HttpApkDownloader downloader = HttpApkDownloader(
      client: client,
      config: config,
      directoryProvider: () async => temp,
    );

    await expectLater(
      downloader.download(
        release: release,
        fileName: 'muss-update-41.apk',
        onProgress: (double? _) {},
      ),
      throwsA(
        isA<ApkDownloadException>().having(
          (ApkDownloadException error) => error.type,
          'type',
          UpdateFailureType.metadata,
        ),
      ),
    );
  });

  test('reports cancellation without exposing a partial APK', () async {
    final List<int> payload = utf8.encode('0123456789');
    final UpdateRelease release = _releaseFor(payload);
    final _StreamingStubClient client = _StreamingStubClient(
      (http.BaseRequest request) async => http.StreamedResponse(
        _bytes(payload),
        200,
        headers: const <String, String>{'content-length': '10'},
        request: request,
      ),
    );
    final HttpApkDownloader downloader = HttpApkDownloader(
      client: client,
      config: config,
      directoryProvider: () async => temp,
    );
    final DownloadCancelToken token = DownloadCancelToken()..cancel();

    await expectLater(
      downloader.download(
        release: release,
        fileName: 'muss-update-41.apk',
        onProgress: (double? _) {},
        cancelToken: token,
      ),
      throwsA(
        isA<ApkDownloadException>().having(
          (ApkDownloadException error) => error.type,
          'type',
          UpdateFailureType.cancelled,
        ),
      ),
    );
    expect(
      await File('${temp.path}/updates/muss-update-41.apk').exists(),
      isFalse,
    );
  });
}
