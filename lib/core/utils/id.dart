import 'package:uuid/uuid.dart';

/// Generates RFC 4122 v4 identifiers for records and idempotency keys.
/// Client-generated UUIDs allow safe offline creation and duplicate detection.
class IdGenerator {
  const IdGenerator();

  static const Uuid _uuid = Uuid();

  String newId() => _uuid.v4();

  String idempotencyKey(String entityType, String entityId, String operation) =>
      '$entityType:$entityId:$operation';
}
