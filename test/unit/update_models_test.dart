// ignore_for_file: deprecated_member_use
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:muss/data/update/update_config.dart';
import 'package:muss/data/update/update_metadata_client.dart';
import 'package:muss/domain/update/update_models.dart';

import '../helpers/update_fixtures.dart';

class _StubClient extends http.BaseClient {
  _StubClient(this.handler);

  final Future<http.StreamedResponse> Function(http.BaseRequest request)
  handler;
  final List<http.BaseRequest> requests = <http.BaseRequest>[];

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) {
    requests.add(request);
    return handler(request);
  }
}

http.StreamedResponse _response(
  String body, {
  int statusCode = 200,
  Map<String, String> headers = const <String, String>{},
}) {
  final List<int> bytes = utf8.encode(body);
  return http.StreamedResponse(
    Stream<List<int>>.fromIterable(<List<int>>[bytes]),
    statusCode,
    headers: headers,
  );
}

void main() {
  group('update manifest validation', () {
    test('parses a signed direct release with bilingual notes', () {
      final UpdateManifest manifest = testManifest();
      final UpdateRelease release = manifest.release;
      expect(manifest.schemaVersion, 1);
      expect(manifest.packageId, 'com.muss.app');
      expect(release.versionName, '0.3.0');
      expect(release.versionCode, 41);
      expect(release.distribution, UpdateDistribution.direct);
      expect(release.hasApk, isTrue);
      expect(release.hasPlayStore, isFalse);
      expect(release.releaseNotes.english.summary, contains('Safer updates'));
      expect(release.releaseNotes.arabic.bugFixes, isNotEmpty);
      expect(
        release.isNewerThan(
          const InstalledVersion(versionName: '0.2.1', versionCode: 40),
        ),
        isTrue,
      );
      expect(
        release.isNewerThan(
          const InstalledVersion(versionName: '0.3.0', versionCode: 41),
        ),
        isFalse,
      );
      expect(
        release.isMandatoryFor(
          const InstalledVersion(versionName: '0.2.1', versionCode: 28),
        ),
        isTrue,
      );
      expect(
        release.isMandatoryFor(
          const InstalledVersion(versionName: '0.2.1', versionCode: 40),
        ),
        isFalse,
      );
    });

    test('rejects insecure, untrusted and mismatched metadata', () {
      const UpdateConfig config = UpdateConfig();
      final Map<String, Object?> valid =
          jsonDecode(
                jsonEncode(<String, Object?>{
                  'schemaVersion': 1,
                  'generatedAt': '2026-12-29T10:00:00Z',
                  'packageId': 'com.muss.app',
                  'release': <String, Object?>{
                    'versionName': '0.3.0',
                    'versionCode': 41,
                    'releaseDate': '2026-12-29',
                    'minimumSupportedVersionCode': 29,
                    'mandatory': false,
                    'distribution': 'direct',
                    'apk': <String, Object?>{
                      'url':
                          'https://github.com/mustafaalshuabi-collab/Muss/releases/download/v0.3.0/app-release.apk',
                      'sha256': 'a' * 64,
                      'sizeBytes': 123456,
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
                }),
              )
              as Map<String, Object?>;

      UpdateManifest parse(Map<String, Object?> json) => UpdateManifest.parse(
        jsonEncode(json),
        expectedPackageId: 'com.muss.app',
        allowedHosts: config.allowedDownloadHosts,
      );

      expect(parse(valid).release.versionCode, 41);

      final Map<String, Object?> wrongPackage = jsonDecode(
        jsonEncode(valid),
      ) as Map<String, Object?>;
      wrongPackage['packageId'] = 'com.evil.app';
      expect(() => parse(wrongPackage), throwsFormatException);

      final Map<String, Object?> httpUrl = jsonDecode(
        jsonEncode(valid),
      ) as Map<String, Object?>;
      ((httpUrl['release']! as Map<String, Object?>)['apk']!
              as Map<String, Object?>)['url'] =
          'http://github.com/mustafaalshuabi-collab/Muss/app.apk';
      expect(() => parse(httpUrl), throwsFormatException);

      final Map<String, Object?> hostileHost = jsonDecode(
        jsonEncode(valid),
      ) as Map<String, Object?>;
      ((hostileHost['release']! as Map<String, Object?>)['apk']!
              as Map<String, Object?>)['url'] =
          'https://evil.example/app.apk';
      expect(() => parse(hostileHost), throwsFormatException);

      final Map<String, Object?> badHash = jsonDecode(
        jsonEncode(valid),
      ) as Map<String, Object?>;
      ((badHash['release']! as Map<String, Object?>)['apk']!
              as Map<String, Object?>)['sha256'] = 'not-a-sha';
      expect(() => parse(badHash), throwsFormatException);

      final Map<String, Object?> mismatchedDistribution = jsonDecode(
        jsonEncode(valid),
      ) as Map<String, Object?>;
      (mismatchedDistribution['release']!
              as Map<String, Object?>)['distribution'] =
          'both';
      expect(() => parse(mismatchedDistribution), throwsFormatException);

      final Map<String, Object?> wrongPlayPackage = jsonDecode(
        jsonEncode(valid),
      ) as Map<String, Object?>;
      (wrongPlayPackage['release']! as Map<String, Object?>)
        ..['distribution'] = 'play'
        ..remove('apk')
        ..['playStoreUrl'] =
            'https://play.google.com/store/apps/details?id=com.other.app';
      expect(() => parse(wrongPlayPackage), throwsFormatException);
    });
  });

  group('HttpUpdateMetadataSource', () {
    const UpdateConfig config = UpdateConfig();

    test('fetches and validates a trusted manifest over HTTPS', () async {
      final _StubClient client = _StubClient(
        (http.BaseRequest request) async => _response(
          jsonEncode(<String, Object?>{
            'schemaVersion': 1,
            'generatedAt': '2026-12-29T10:00:00Z',
            'packageId': 'com.muss.app',
            'release': <String, Object?>{
              'versionName': '0.3.0',
              'versionCode': 41,
              'releaseDate': '2026-12-29',
              'minimumSupportedVersionCode': 29,
              'mandatory': false,
              'distribution': 'direct',
              'apk': <String, Object?>{
                'url':
                    'https://github.com/mustafaalshuabi-collab/Muss/releases/download/v0.3.0/app-release.apk',
                'sha256': 'b' * 64,
                'sizeBytes': 123456,
              },
              'releaseNotes': <String, Object?>{
                'en': <String, Object?>{
                  'summary': 'Summary',
                  'newFeatures': <String>['Feature'],
                  'improvements': <String>[],
                  'bugFixes': <String>[],
                },
                'ar': <String, Object?>{
                  'summary': 'ملخص',
                  'newFeatures': <String>['ميزة'],
                  'improvements': <String>[],
                  'bugFixes': <String>[],
                },
              },
            },
          }),
        ),
      );
      final HttpUpdateMetadataSource source = HttpUpdateMetadataSource(
        client: client,
        config: config,
      );
      final UpdateManifest manifest = await source.fetch();
      expect(manifest.release.versionCode, 41);
      expect(client.requests.single.url.host, 'raw.githubusercontent.com');
    });

    test('maps offline, server, size and untrusted redirect failures', () async {
      Future<UpdateMetadataException> failureFor(
        Future<http.StreamedResponse> Function(http.BaseRequest request)
        handler, {
        UpdateConfig sourceConfig = config,
      }) async {
        final HttpUpdateMetadataSource source = HttpUpdateMetadataSource(
          client: _StubClient(handler),
          config: sourceConfig,
        );
        try {
          await source.fetch();
          fail('Expected metadata failure');
        } on UpdateMetadataException catch (error) {
          return error;
        }
      }

      final UpdateMetadataException offline = await failureFor(
        (http.BaseRequest request) => Future<http.StreamedResponse>.error(
          const SocketException('offline'),
        ),
      );
      expect(offline.type, UpdateFailureType.offline);

      final UpdateMetadataException server = await failureFor(
        (http.BaseRequest request) async =>
            _response('unavailable', statusCode: 503),
      );
      expect(server.type, UpdateFailureType.server);

      final UpdateMetadataException tooLarge = await failureFor(
        (http.BaseRequest request) async => _response('x' * 512),
        sourceConfig: const UpdateConfig(maxMetadataBytes: 64),
      );
      expect(tooLarge.type, UpdateFailureType.metadata);

      final UpdateMetadataException hostileRedirect = await failureFor(
        (http.BaseRequest request) async => _response(
          '',
          statusCode: 302,
          headers: const <String, String>{
            'location': 'https://evil.example/latest.json',
          },
        ),
      );
      expect(hostileRedirect.type, UpdateFailureType.metadata);

      final UpdateMetadataException timeout = await failureFor(
        (http.BaseRequest request) => Completer<http.StreamedResponse>()
            .future
            .timeout(const Duration(milliseconds: 5)),
      );
      expect(timeout.type, isNot(UpdateFailureType.unknown));
    });
  });
}
