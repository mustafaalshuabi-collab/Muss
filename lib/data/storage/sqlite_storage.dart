import 'package:path/path.dart' as p;
import 'package:muss/data/storage/schema.dart';
import 'package:muss/data/storage/schema_v3.dart';
import 'package:muss/core/storage/storage.dart';
import 'package:sqflite/sqflite.dart';

/// Production SQLite storage with foreign keys, WAL journaling and migrations.
class SqliteStorage implements Storage {
  SqliteStorage(this._database);

  final Database _database;

  static Future<SqliteStorage> open(
    String directory, {
    String name = 'muss.sqlite',
  }) async {
    final String path = p.join(directory, name);
    final Database database = await openDatabase(
      path,
      version: DatabaseSchema.version,
      onConfigure: (Database db) async {
        await db.execute('PRAGMA foreign_keys = ON;');
        await db.execute('PRAGMA journal_mode = WAL;');
      },
      onCreate: (Database db, int version) async {
        for (final String statement in DatabaseSchema.statements) {
          await db.execute(statement);
        }
        await _seedCurrencies(db);
      },
      onUpgrade: (Database db, int oldVersion, int newVersion) async {
        // Every migration step is additive and transactional: posted journals,
        // documents, stock movements and balances are never deleted or
        // rewritten while upgrading an installed app.
        assert(newVersion >= oldVersion);
        if (oldVersion < 2) {
          for (final String statement in DatabaseSchema.migrationsV2) {
            await db.execute(statement);
          }
        }
        if (oldVersion < 3) {
          for (final String statement in SchemaV3.columnMigrations) {
            final RegExpMatch? match = RegExp(
              r'^ALTER TABLE (\w+) ADD COLUMN (\w+)',
            ).firstMatch(statement);
            if (match != null) {
              final List<Map<String, Object?>> columns = await db.rawQuery(
                'PRAGMA table_info(${match.group(1)})',
              );
              if (columns.any(
                (Map<String, Object?> c) => c['name'] == match.group(2),
              )) {
                continue;
              }
            }
            await db.execute(statement);
          }
          for (final String statement in SchemaV3.objects) {
            await db.execute(statement);
          }
          await _seedCurrencies(db);
        }
      },
    );
    return SqliteStorage(database);
  }

  static Future<void> _seedCurrencies(Database db) async {
    const List<Map<String, Object?>> rows = <Map<String, Object?>>[
      <String, Object?>{
        'code': 'YER',
        'name': 'Yemeni Rial',
        'symbol': 'ر.ي',
        'exponent': 2,
        'is_active': 1,
      },
      <String, Object?>{
        'code': 'SAR',
        'name': 'Saudi Riyal',
        'symbol': 'SAR',
        'exponent': 2,
        'is_active': 1,
      },
      <String, Object?>{
        'code': 'USD',
        'name': 'US Dollar',
        'symbol': '\$',
        'exponent': 2,
        'is_active': 1,
      },
      <String, Object?>{
        'code': 'EUR',
        'name': 'Euro',
        'symbol': '€',
        'exponent': 2,
        'is_active': 1,
      },
      <String, Object?>{
        'code': 'GBP',
        'name': 'Pound Sterling',
        'symbol': '£',
        'exponent': 2,
        'is_active': 1,
      },
      <String, Object?>{
        'code': 'AED',
        'name': 'UAE Dirham',
        'symbol': 'AED',
        'exponent': 2,
        'is_active': 1,
      },
      <String, Object?>{
        'code': 'EGP',
        'name': 'Egyptian Pound',
        'symbol': 'E£',
        'exponent': 2,
        'is_active': 1,
      },
      <String, Object?>{
        'code': 'KWD',
        'name': 'Kuwaiti Dinar',
        'symbol': 'KD',
        'exponent': 3,
        'is_active': 1,
      },
      <String, Object?>{
        'code': 'BHD',
        'name': 'Bahraini Dinar',
        'symbol': 'BD',
        'exponent': 3,
        'is_active': 1,
      },
      <String, Object?>{
        'code': 'OMR',
        'name': 'Omani Rial',
        'symbol': 'RO',
        'exponent': 3,
        'is_active': 1,
      },
      <String, Object?>{
        'code': 'JOD',
        'name': 'Jordanian Dinar',
        'symbol': 'JD',
        'exponent': 3,
        'is_active': 1,
      },
      <String, Object?>{
        'code': 'IQD',
        'name': 'Iraqi Dinar',
        'symbol': 'IQD',
        'exponent': 3,
        'is_active': 1,
      },
    ];
    for (final Map<String, Object?> row in rows) {
      await db.insert(
        'currencies',
        row,
        conflictAlgorithm: ConflictAlgorithm.ignore,
      );
    }
  }

  /// Checkpoints WAL before exporting or replacing the database file.
  Future<void> checkpoint() async {
    await _database.execute('PRAGMA wal_checkpoint(TRUNCATE);');
  }

  Future<List<String>> tableNames() async {
    final List<Map<String, Object?>> rows = await _database.rawQuery(
      "SELECT name FROM sqlite_master WHERE type='table' AND name NOT LIKE 'sqlite_%'",
    );
    return rows.map((Map<String, Object?> r) => r['name'] as String).toList();
  }

  @override
  Future<List<Map<String, Object?>>> query(
    String table, {
    String? where,
    List<Object?>? whereArgs,
    String? orderBy,
    int? limit,
  }) {
    return _database.query(
      table,
      where: where,
      whereArgs: whereArgs,
      orderBy: orderBy,
      limit: limit,
    );
  }

  @override
  Future<List<Map<String, Object?>>> rawQuery(
    String sql, [
    List<Object?>? arguments,
  ]) => _database.rawQuery(sql, arguments);

  @override
  Future<int> insert(String table, Map<String, Object?> values) =>
      _database.insert(table, values);

  @override
  Future<int> update(
    String table,
    Map<String, Object?> values, {
    required String where,
    required List<Object?> whereArgs,
  }) => _database.update(table, values, where: where, whereArgs: whereArgs);

  @override
  Future<int> delete(
    String table, {
    required String where,
    required List<Object?> whereArgs,
  }) => _database.delete(table, where: where, whereArgs: whereArgs);

  @override
  Future<T> transaction<T>(Future<T> Function(StorageExecutor tx) block) async {
    return _database.transaction((Transaction tx) async {
      return block(_SqliteTx(tx));
    });
  }

  @override
  Future<void> close() => _database.close();
}

class _SqliteTx implements StorageExecutor {
  _SqliteTx(this._tx);

  final Transaction _tx;

  @override
  Future<List<Map<String, Object?>>> query(
    String table, {
    String? where,
    List<Object?>? whereArgs,
    String? orderBy,
    int? limit,
  }) => _tx.query(
    table,
    where: where,
    whereArgs: whereArgs,
    orderBy: orderBy,
    limit: limit,
  );

  @override
  Future<List<Map<String, Object?>>> rawQuery(
    String sql, [
    List<Object?>? arguments,
  ]) => _tx.rawQuery(sql, arguments);

  @override
  Future<int> insert(String table, Map<String, Object?> values) =>
      _tx.insert(table, values);

  @override
  Future<int> update(
    String table,
    Map<String, Object?> values, {
    required String where,
    required List<Object?> whereArgs,
  }) => _tx.update(table, values, where: where, whereArgs: whereArgs);

  @override
  Future<int> delete(
    String table, {
    required String where,
    required List<Object?> whereArgs,
  }) => _tx.delete(table, where: where, whereArgs: whereArgs);
}
