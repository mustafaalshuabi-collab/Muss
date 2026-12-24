/// Storage port owned by the domain/core layer. Implementations live in `data`.
/// All writes within a [Storage.transaction] are atomic: any exception rolls
/// back the entire unit of work.
abstract interface class StorageExecutor {
  Future<List<Map<String, Object?>>> query(
    String table, {
    String? where,
    List<Object?>? whereArgs,
    String? orderBy,
    int? limit,
  });

  /// Executes a read-only SQL query with explicit column aliases. Used for
  /// joined ledger projections where column names must not collide.
  Future<List<Map<String, Object?>>> rawQuery(
    String sql, [
    List<Object?>? arguments,
  ]);

  Future<int> insert(String table, Map<String, Object?> values);

  Future<int> update(
    String table,
    Map<String, Object?> values, {
    required String where,
    required List<Object?> whereArgs,
  });

  Future<int> delete(
    String table, {
    required String where,
    required List<Object?> whereArgs,
  });
}

abstract interface class Storage extends StorageExecutor {
  Future<T> transaction<T>(Future<T> Function(StorageExecutor tx) block);
  Future<void> close();
}
