import 'package:muss/core/storage/storage.dart';

/// Port for recording durable outbox events inside the same transaction that
/// created or mutated a business record. Implementations live in `data`.
abstract interface class EventRecorder {
  Future<void> record(
    StorageExecutor tx, {
    required String entityType,
    required String entityId,
    required String idempotencyKey,
    required String operation,
    required Map<String, Object?> payload,
  });
}

class NoopEventRecorder implements EventRecorder {
  const NoopEventRecorder();

  @override
  Future<void> record(
    StorageExecutor tx, {
    required String entityType,
    required String entityId,
    required String idempotencyKey,
    required String operation,
    required Map<String, Object?> payload,
  }) async {}
}
