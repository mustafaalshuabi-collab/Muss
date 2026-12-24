import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:muss/core/errors/failures.dart';
import 'package:muss/data/backup/backup_service.dart';
import 'package:muss/data/remote/backend_client.dart';
import 'package:muss/data/storage/in_memory_storage.dart';
import 'package:muss/data/sync/outbox_service.dart';
import 'package:muss/domain/entities/organization.dart';
import 'package:muss/test/helpers/fixtures.dart';

class _FakeHttpClient extends http.BaseClient {
  _FakeHttpClient(this._responder);

  final http.Response Function(http.BaseRequest request) _responder;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    final http.Response response = _responder(request);
    return http.StreamedResponse(
      Stream<List<int>>.fromIterable(<List<int>>[response.bodyBytes]),
      response.statusCode,
      headers: response.headers,
      request: request,
    );
  }
}

void main() {
  late InMemoryStorage storage;
  const OutboxService outbox = OutboxService(testIds);
  const BackupService backup = BackupService();

  setUp(() async {
    storage = freshStorage();
    await createTestOrganization(storage);
    await outbox.record(
      storage,
      entityType: 'journal_entries',
      entityId: 'entry-1',
      idempotencyKey: 'idem-1',
      operation: 'upsert',
      payload: <String, Object?>{'id': 'entry-1', 'organization_id': 'org-1'},
    );
  });

  BackendClient clientFor(http.Response Function(http.BaseRequest) responder) {
    final BackendClient client = BackendClient(
      baseUrl: 'https://backend.example.supabase.co',
      anonKey: 'public-anon-key',
      httpClient: _FakeHttpClient(responder),
    );
    client.accessToken = 'user-jwt';
    return client;
  }

  group('OutboxService', () {
    test('marks events synced with idempotency header', () async {
      final BackendClient client = clientFor((http.BaseRequest request) {
        expect(request.headers['Idempotency-Key'], 'idem-1');
        expect(request.headers['Authorization'], 'Bearer user-jwt');
        return http.Response('[]', 201);
      });
      expect(await outbox.sync(storage, client), 1);
      final List<OutboxEvent> events = await outbox.events(storage);
      expect(events.single.status, OutboxStatus.synced);
      expect(events.single.attempts, 1);
      client.close();
    });

    test('records explicit conflict without overwriting local data', () async {
      final BackendClient client = clientFor(
        (http.BaseRequest _) => http.Response(
          jsonEncode(<String, Object?>[
            <String, Object?>{'version': 9},
          ]),
          409,
        ),
      );
      expect(await outbox.sync(storage, client), 0);
      final List<OutboxEvent> events = await outbox.events(storage);
      expect(events.single.status, OutboxStatus.conflict);
      expect(events.single.lastError, contains('409'));
      final List<Map<String, Object?>> conflicts = await storage.query(
        'sync_conflicts',
      );
      expect(conflicts, hasLength(1));
      expect(conflicts.single['remote_payload_json'], contains('"version":9'));
      client.close();
    });

    test('retries failed events and recovers stale syncing events', () async {
      final BackendClient failing = clientFor(
        (http.BaseRequest _) => http.Response('error', 500),
      );
      expect(await outbox.sync(storage, failing), 0);
      expect((await outbox.events(storage)).single.status, OutboxStatus.failed);
      failing.close();

      await outbox.retryFailed(storage);
      expect(
        (await outbox.events(storage)).single.status,
        OutboxStatus.pending,
      );

      await storage.update(
        'outbox_events',
        <String, Object?>{'status': 'syncing'},
        where: 'event_id = ?',
        whereArgs: <Object?>[(await outbox.events(storage)).single.eventId],
      );
      expect(await outbox.recoverStaleEvents(storage), 1);
      expect(
        (await outbox.events(storage)).single.status,
        OutboxStatus.pending,
      );
    });
  });

  group('BackupService', () {
    test('exports and restores a checksum-verified snapshot', () async {
      final BackupSnapshot snapshot = await backup.export(storage);
      expect(snapshot.tables['organizations'], hasLength(1));
      final String json = snapshot.toJson();

      await storage.delete(
        'organizations',
        where: '1 = 1',
        whereArgs: const <Object?>[],
      );
      expect(await storage.query('organizations'), isEmpty);

      await backup.restore(storage, json);
      expect(await storage.query('organizations'), hasLength(1));
    });

    test('rejects tampered snapshots and invalid formats', () async {
      final BackupSnapshot snapshot = await backup.export(storage);
      final Map<String, Object?> tampered =
          jsonDecode(snapshot.toJson()) as Map<String, Object?>;
      (tampered['tables'] as Map<String, Object?>)['app_settings'] =
          <Object?>[];
      await expectLater(
        backup.restore(storage, jsonEncode(tampered)),
        throwsA(isA<ValidationFailure>()),
      );
      await expectLater(
        backup.restore(storage, '{"format":"unknown"}'),
        throwsA(isA<ValidationFailure>()),
      );
    });
  });
}
