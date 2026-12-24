import 'dart:convert';

import 'package:muss/core/events/event_recorder.dart';
import 'package:muss/core/storage/storage.dart';
import 'package:muss/core/utils/id.dart';
import 'package:muss/data/remote/backend_client.dart';
import 'package:muss/domain/entities/organization.dart';

/// Durable outbox queue with idempotency keys and explicit conflict detection.
/// Financial rows are never silently overwritten on version conflicts.
class OutboxService implements EventRecorder {
  const OutboxService(this._ids);

  final IdGenerator _ids;

  @override
  Future<void> record(
    StorageExecutor tx, {
    required String entityType,
    required String entityId,
    required String idempotencyKey,
    required String operation,
    required Map<String, Object?> payload,
  }) async {
    final DateTime now = DateTime.now().toUtc();
    await tx.insert('outbox_events', <String, Object?>{
      'event_id': _ids.newId(),
      'idempotency_key': idempotencyKey,
      'entity_type': entityType,
      'entity_id': entityId,
      'operation': operation,
      'payload_json': jsonEncode(payload),
      'status': OutboxStatus.pending.name,
      'attempts': 0,
      'last_error': '',
      'created_at': now.toIso8601String(),
      'updated_at': now.toIso8601String(),
    });
  }

  /// Recovers events left in `syncing` by a previous interrupted run.
  Future<int> recoverStaleEvents(Storage tx) async {
    return tx.update(
      'outbox_events',
      <String, Object?>{
        'status': OutboxStatus.pending.name,
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      },
      where: 'status = ?',
      whereArgs: <Object?>[OutboxStatus.syncing.name],
    );
  }

  Future<List<OutboxEvent>> events(
    StorageExecutor tx, {
    OutboxStatus? status,
    int limit = 200,
  }) async {
    final List<Map<String, Object?>> rows = await tx.query(
      'outbox_events',
      where: status == null ? null : 'status = ?',
      whereArgs: status == null ? null : <Object?>[status.name],
      orderBy: 'created_at ASC',
      limit: limit,
    );
    return rows.map(OutboxEvent.fromMap).toList(growable: false);
  }

  /// Sends pending events oldest-first. Returns the number of events synced;
  /// conflicts and failures remain in the queue for explicit handling.
  Future<int> sync(
    Storage tx,
    BackendClient client, {
    int maxEvents = 50,
  }) async {
    await recoverStaleEvents(tx);
    final List<OutboxEvent> pending = await events(
      tx,
      status: OutboxStatus.pending,
      limit: maxEvents,
    );
    int synced = 0;
    for (final OutboxEvent event in pending) {
      await tx.update(
        'outbox_events',
        <String, Object?>{'status': OutboxStatus.syncing.name},
        where: 'event_id = ?',
        whereArgs: <Object?>[event.eventId],
      );
      try {
        final Map<String, Object?> payload =
            jsonDecode(event.payloadJson) as Map<String, Object?>;
        await client.upsert(
          table: event.entityType,
          payload: payload,
          idempotencyKey: event.idempotencyKey,
        );
        await tx.update(
          'outbox_events',
          <String, Object?>{
            'status': OutboxStatus.synced.name,
            'attempts': event.attempts + 1,
            'last_error': '',
            'updated_at': DateTime.now().toUtc().toIso8601String(),
          },
          where: 'event_id = ?',
          whereArgs: <Object?>[event.eventId],
        );
        synced++;
      } on BackendConflictException catch (error) {
        await tx.transaction((StorageExecutor inner) async {
          await inner.update(
            'outbox_events',
            <String, Object?>{
              'status': OutboxStatus.conflict.name,
              'attempts': event.attempts + 1,
              'last_error': error.message,
              'updated_at': DateTime.now().toUtc().toIso8601String(),
            },
            where: 'event_id = ?',
            whereArgs: <Object?>[event.eventId],
          );
          await inner.insert('sync_conflicts', <String, Object?>{
            'id': _ids.newId(),
            'event_id': event.eventId,
            'local_payload_json': event.payloadJson,
            'remote_payload_json': jsonEncode(
              error.remotePayload ?? <String, Object?>{},
            ),
            'reason': error.message,
          });
        });
      } on BackendException catch (error) {
        await tx.update(
          'outbox_events',
          <String, Object?>{
            'status': OutboxStatus.failed.name,
            'attempts': event.attempts + 1,
            'last_error': error.message,
            'updated_at': DateTime.now().toUtc().toIso8601String(),
          },
          where: 'event_id = ?',
          whereArgs: <Object?>[event.eventId],
        );
      }
    }
    return synced;
  }

  Future<void> retryFailed(Storage tx) async {
    await tx.update(
      'outbox_events',
      <String, Object?>{
        'status': OutboxStatus.pending.name,
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      },
      where: 'status = ?',
      whereArgs: <Object?>[OutboxStatus.failed.name],
    );
  }
}
