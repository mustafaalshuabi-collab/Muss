import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:muss/core/errors/failures.dart';
import 'package:muss/core/storage/storage.dart';
import 'package:muss/data/storage/schema.dart';

class BackupSnapshot {
  const BackupSnapshot({
    required this.schemaVersion,
    required this.createdAt,
    required this.tables,
    required this.checksum,
  });

  final int schemaVersion;
  final String createdAt;
  final Map<String, List<Map<String, Object?>>> tables;
  final String checksum;

  String toJson() => jsonEncode(<String, Object?>{
    'format': 'muss-backup',
    'schema_version': schemaVersion,
    'created_at': createdAt,
    'checksum': checksum,
    'tables': tables,
  });

  factory BackupSnapshot.fromJson(String source) {
    final Object? decoded = jsonDecode(source);
    if (decoded is! Map<String, Object?>) {
      throw const ValidationFailure('Invalid backup format');
    }
    if (decoded['format'] != 'muss-backup') {
      throw const ValidationFailure('Unrecognized backup format');
    }
    final int version = (decoded['schema_version'] as num?)?.toInt() ?? 0;
    if (version != DatabaseSchema.version) {
      throw ValidationFailure(
        'Backup schema version $version is not supported (expected ${DatabaseSchema.version})',
      );
    }
    final String expectedChecksum = decoded['checksum'] as String? ?? '';
    final Map<String, Object?> rawTables =
        decoded['tables'] as Map<String, Object?>? ?? <String, Object?>{};
    final Map<String, List<Map<String, Object?>>> tables =
        <String, List<Map<String, Object?>>>{};
    for (final MapEntry<String, Object?> entry in rawTables.entries) {
      final List<Object?> rows = entry.value as List<Object?>;
      tables[entry.key] = rows
          .map(
            (Object? r) => (r as Map<String, Object?>).map(
              (String key, Object? value) =>
                  MapEntry<String, Object?>(key, value),
            ),
          )
          .toList();
    }
    final String actualChecksum = _computeChecksum(version, tables);
    if (actualChecksum != expectedChecksum) {
      throw const ValidationFailure(
        'Backup checksum mismatch; file may be corrupted',
      );
    }
    return BackupSnapshot(
      schemaVersion: version,
      createdAt: decoded['created_at'] as String? ?? '',
      tables: tables,
      checksum: actualChecksum,
    );
  }

  static String _computeChecksum(
    int version,
    Map<String, List<Map<String, Object?>>> tables,
  ) {
    final List<String> names = tables.keys.toList()..sort();
    final StringBuffer payload = StringBuffer()..write('$version|');
    for (final String name in names) {
      payload.write(name);
      payload.write(':');
      payload.write(jsonEncode(tables[name]));
      payload.write('|');
    }
    return sha256.convert(utf8.encode(payload.toString())).toString();
  }
}

/// Exports and restores versioned, checksum-verified full database snapshots.
class BackupService {
  const BackupService();

  Future<BackupSnapshot> export(
    Storage tx, {
    void Function()? checkpoint,
  }) async {
    if (checkpoint != null) checkpoint();
    final List<String> tableNames = <String>[
      for (final String statement in DatabaseSchema.statements)
        if (statement.trimLeft().startsWith('CREATE TABLE'))
          RegExp(r'CREATE TABLE IF NOT EXISTS (\w+)')
              .firstMatch(statement)!
              .group(1)!,
    ]..sort();
    final Map<String, List<Map<String, Object?>>> tables =
        <String, List<Map<String, Object?>>>{};
    for (final String table in tableNames) {
      tables[table] = await tx.query(table);
    }
    final String createdAt = DateTime.now().toUtc().toIso8601String();
    final String checksum = BackupSnapshot._computeChecksum(
      DatabaseSchema.version,
      tables,
    );
    return BackupSnapshot(
      schemaVersion: DatabaseSchema.version,
      createdAt: createdAt,
      tables: tables,
      checksum: checksum,
    );
  }

  /// Restores a verified snapshot atomically. On any failure the existing
  /// database remains untouched.
  Future<void> restore(Storage tx, String json) async {
    final BackupSnapshot snapshot = BackupSnapshot.fromJson(json);
    await tx.transaction((StorageExecutor inner) async {
      final List<String> tableNames = <String>[
        for (final String statement in DatabaseSchema.statements)
          if (statement.trimLeft().startsWith('CREATE TABLE'))
            RegExp(r'CREATE TABLE IF NOT EXISTS (\w+)')
                .firstMatch(statement)!
                .group(1)!,
      ];
      for (final String table in tableNames.reversed) {
        await inner.delete(table, where: '1 = 1', whereArgs: const <Object?>[]);
      }
      for (final MapEntry<String, List<Map<String, Object?>>> entry
          in snapshot.tables.entries) {
        for (final Map<String, Object?> row in entry.value) {
          await inner.insert(entry.key, row);
        }
      }
    });
  }
}
