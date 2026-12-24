import 'package:muss/core/storage/storage.dart';

/// Deterministic in-memory [Storage] for unit/widget tests. Transactions are
/// isolated with a copy-on-write snapshot and rolled back on any exception.
class InMemoryStorage implements Storage {
  InMemoryStorage() : _tables = <String, List<Map<String, Object?>>>{};

  InMemoryStorage._(this._tables);

  final Map<String, List<Map<String, Object?>>> _tables;

  List<Map<String, Object?>> _table(String name) =>
      _tables.putIfAbsent(name, () => <Map<String, Object?>>[]);

  @override
  Future<List<Map<String, Object?>>> query(
    String table, {
    String? where,
    List<Object?>? whereArgs,
    String? orderBy,
    int? limit,
  }) async {
    List<Map<String, Object?>> rows = List<Map<String, Object?>>.from(
      _table(table)
          .map((Map<String, Object?> r) => Map<String, Object?>.from(r)),
    );
    if (where != null && where.trim().isNotEmpty) {
      final List<_Predicate> predicates = _parseWhere(
        where,
        whereArgs ?? const <Object?>[],
      );
      for (final _Predicate predicate in predicates) {
        rows = rows.where((Map<String, Object?> row) {
          final Object? actual = row[predicate.column];
          return _evaluate(actual, predicate);
        }).toList();
      }
    }
    if (orderBy != null && orderBy.trim().isNotEmpty) {
      final List<List<String>> terms = orderBy
          .split(',')
          .map((String term) => term.trim().split(RegExp(r'\s+')))
          .toList();
      rows.sort((Map<String, Object?> a, Map<String, Object?> b) {
        for (final List<String> parts in terms) {
          final String column = parts[0];
          final bool descending =
              parts.length > 1 && parts[1].toUpperCase() == 'DESC';
          final int cmp = _compare(a[column], b[column]);
          if (cmp != 0) return descending ? -cmp : cmp;
        }
        return 0;
      });
    }
    if (limit != null) {
      rows = rows.take(limit).toList();
    }
    return rows;
  }

  /// Supports the subset of SQL SELECT used by joined ledger projections:
  /// aliased columns, one INNER JOIN with an equality ON condition, AND
  /// predicates, and a single ORDER BY term. Intended for deterministic tests.
  @override
  Future<List<Map<String, Object?>>> rawQuery(
    String sql, [
    List<Object?>? arguments,
  ]) async {
    final RegExp selectPattern = RegExp(
      r'^\s*SELECT\s+(.+?)\s+FROM\s+(.+?)\s*(?:WHERE\s+(.+?))?\s*(?:ORDER\s+BY\s+(.+?))?\s*;?\s*$',
      caseSensitive: false,
      dotAll: true,
    );
    final RegExpMatch? match = selectPattern.firstMatch(sql);
    if (match == null) {
      throw ArgumentError('Unsupported in-memory rawQuery: $sql');
    }
    final String selectList = match.group(1)!;
    final String fromClause = match.group(2)!;
    final String? where = match.group(3);
    final String? orderBy = match.group(4);
    final List<Object?> args = arguments ?? const <Object?>[];

    final RegExp joinPattern = RegExp(
      r'^(.+?)\s+INNER\s+JOIN\s+(.+?)\s+ON\s+(\w+)\.(\w+)\s*=\s*(\w+)\.(\w+)\s*$',
      caseSensitive: false,
      dotAll: true,
    );
    final RegExpMatch? join = joinPattern.firstMatch(fromClause);
    final Map<String, String> aliasToTable = <String, String>{};
    if (join != null) {
      final RegExp aliasPattern = RegExp(
        r'^(\w+)(?:\s+(?:AS\s+)?(\w+))?$',
        caseSensitive: false,
      );
      final RegExpMatch left = aliasPattern.firstMatch(join.group(1)!.trim())!;
      final RegExpMatch right = aliasPattern.firstMatch(join.group(2)!.trim())!;
      aliasToTable[left.group(2) ?? left.group(1)!] = left.group(1)!;
      aliasToTable[right.group(2) ?? right.group(1)!] = right.group(1)!;
      final String leftAlias = join.group(3)!;
      final String leftCol = join.group(4)!;
      final String rightAlias = join.group(5)!;
      final String rightCol = join.group(6)!;
      final List<Map<String, Object?>> joined = <Map<String, Object?>>[];
      for (final Map<String, Object?> l in _table(aliasToTable[leftAlias]!)) {
        for (final Map<String, Object?> r in _table(
          aliasToTable[rightAlias]!,
        )) {
          if (l[leftCol] == r[rightCol]) {
            joined.add(<String, Object?>{
              '$leftAlias.$leftCol': l[leftCol],
              for (final MapEntry<String, Object?> e in l.entries)
                '$leftAlias.${e.key}': e.value,
              for (final MapEntry<String, Object?> e in r.entries)
                '$rightAlias.${e.key}': e.value,
            });
          }
        }
      }
      return _finishRawQuery(joined, selectList, where, orderBy, args);
    }

    final RegExp singlePattern = RegExp(
      r'^(\w+)(?:\s+(?:AS\s+)?(\w+))?$',
      caseSensitive: false,
    );
    final RegExpMatch single = singlePattern.firstMatch(fromClause.trim())!;
    final String table = single.group(1)!;
    final String alias = single.group(2) ?? table;
    aliasToTable[alias] = table;
    final List<Map<String, Object?>> rows = _table(table)
        .map((Map<String, Object?> r) {
          return <String, Object?>{
            for (final MapEntry<String, Object?> e in r.entries)
              '$alias.${e.key}': e.value,
          };
        })
        .toList();
    return _finishRawQuery(rows, selectList, where, orderBy, args);
  }

  List<Map<String, Object?>> _finishRawQuery(
    List<Map<String, Object?>> source,
    String selectList,
    String? where,
    String? orderBy,
    List<Object?> args,
  ) {
    List<Map<String, Object?>> rows = source;
    if (where != null && where.trim().isNotEmpty) {
      for (final _Predicate predicate in _parseWhere(where, args)) {
        rows = rows.where((Map<String, Object?> row) {
          final Object? actual =
              row[predicate.column] ?? row[predicate.column.split('.').last];
          return _evaluate(actual, predicate);
        }).toList();
      }
    }
    if (orderBy != null && orderBy.trim().isNotEmpty) {
      final List<List<String>> terms = orderBy
          .split(',')
          .map((String term) => term.trim().split(RegExp(r'\s+')))
          .toList();
      rows.sort((Map<String, Object?> a, Map<String, Object?> b) {
        for (final List<String> parts in terms) {
          final String column = parts[0];
          final bool descending =
              parts.length > 1 && parts[1].toUpperCase() == 'DESC';
          final int cmp = _compare(
            a[column] ?? a[column.split('.').last],
            b[column] ?? b[column.split('.').last],
          );
          if (cmp != 0) return descending ? -cmp : cmp;
        }
        return 0;
      });
    }
    final List<String> columns = selectList
        .split(',')
        .map((String s) => s.trim())
        .toList();
    return rows
        .map((Map<String, Object?> row) {
          if (columns.length == 1 && columns.first == '*') {
            return Map<String, Object?>.from(row);
          }
          final Map<String, Object?> projected = <String, Object?>{};
          for (final String column in columns) {
            final RegExpMatch? aliased = RegExp(
              r'^(\S+)\s+AS\s+(\S+)$',
              caseSensitive: false,
            ).firstMatch(column);
            if (aliased != null) {
              final String source = aliased.group(1)!;
              projected[aliased.group(2)!] =
                  row[source] ?? row[source.split('.').last];
            } else {
              projected[column.split('.').last] =
                  row[column] ?? row[column.split('.').last];
            }
          }
          return projected;
        })
        .toList(growable: false);
  }

  @override
  Future<int> insert(String table, Map<String, Object?> values) async {
    final List<Map<String, Object?>> rows = _table(table);
    final Map<String, Object?> copy = Map<String, Object?>.from(values);
    // Enforce PRIMARY KEY uniqueness on 'id' and partial unique indexes used
    // by the accounting engine.
    if (copy.containsKey('id') &&
        rows.any((Map<String, Object?> r) => r['id'] == copy['id'])) {
      throw StateError(
        'PRIMARY KEY constraint failed on $table.id: ${copy['id']}',
      );
    }
    if (table == 'journal_entries' &&
        (copy['idempotency_key'] as String?) != null &&
        (copy['idempotency_key'] as String).isNotEmpty &&
        rows.any(
          (Map<String, Object?> r) =>
              r['organization_id'] == copy['organization_id'] &&
              r['idempotency_key'] == copy['idempotency_key'],
        )) {
      throw StateError(
        'UNIQUE constraint failed: journal_entries.idempotency_key',
      );
    }
    if (table == 'outbox_events' &&
        rows.any(
          (Map<String, Object?> r) =>
              r['idempotency_key'] == copy['idempotency_key'],
        )) {
      throw StateError(
        'UNIQUE constraint failed: outbox_events.idempotency_key',
      );
    }
    rows.add(copy);
    return rows.length;
  }

  @override
  Future<int> update(
    String table,
    Map<String, Object?> values, {
    required String where,
    required List<Object?> whereArgs,
  }) async {
    int count = 0;
    for (final Map<String, Object?> row in _table(table)) {
      if (_matches(row, where, whereArgs)) {
        row.addAll(values);
        count++;
      }
    }
    return count;
  }

  @override
  Future<int> delete(
    String table, {
    required String where,
    required List<Object?> whereArgs,
  }) async {
    final List<Map<String, Object?>> rows = _table(table);
    final int before = rows.length;
    rows.removeWhere(
      (Map<String, Object?> row) => _matches(row, where, whereArgs),
    );
    return before - rows.length;
  }

  @override
  Future<T> transaction<T>(Future<T> Function(StorageExecutor tx) block) async {
    final Map<String, List<Map<String, Object?>>> workingTables =
        <String, List<Map<String, Object?>>>{
          for (final MapEntry<String, List<Map<String, Object?>>> entry
              in _tables.entries)
            entry.key: entry.value
                .map((Map<String, Object?> r) => Map<String, Object?>.from(r))
                .toList(),
        };
    final InMemoryStorage working = InMemoryStorage._(workingTables);
    final T result = await block(working);
    _tables
      ..clear()
      ..addAll(working._tables);
    return result;
  }

  @override
  Future<void> close() async {}

  bool _matches(
    Map<String, Object?> row,
    String where,
    List<Object?> whereArgs,
  ) {
    for (final _Predicate predicate in _parseWhere(where, whereArgs)) {
      final Object? actual =
          row[predicate.column] ?? row[predicate.column.split('.').last];
      if (!_evaluate(actual, predicate)) return false;
    }
    return true;
  }

  static List<_Predicate> _parseWhere(String where, List<Object?> args) {
    final List<_Predicate> predicates = <_Predicate>[];
    int argIndex = 0;
    for (final String rawClause in where.split(' AND ')) {
      final String clause = rawClause.trim();
      if (clause == '1 = 1' || clause.isEmpty) continue;
      final RegExpMatch? parsed = RegExp(
        r'^(\S+)\s+(=|!=|<>|<=|>=|<|>|LIKE|IN)\s+(.+)$',
        caseSensitive: false,
      ).firstMatch(clause);
      if (parsed == null) {
        throw ArgumentError('Unsupported in-memory predicate: $clause');
      }
      final String column = parsed.group(1)!;
      final String op = parsed.group(2)!.toUpperCase();
      final String rhs = parsed.group(3)!.trim();
      if (op == 'IN') {
        if (!rhs.startsWith('(') || !rhs.endsWith(')')) {
          throw ArgumentError('Invalid IN predicate: $clause');
        }
        final List<String> items = rhs
            .substring(1, rhs.length - 1)
            .split(',')
            .map((String s) => s.trim())
            .toList();
        final List<Object?> values = <Object?>[
          for (final String item in items)
            item == '?'
                ? _literal(item, args, argIndex++, clause)
                : _literal(item, args, 0, clause),
        ];
        predicates.add(_Predicate(column, op, null, values));
        continue;
      }
      final Object? expected = rhs == '?'
          ? _literal(rhs, args, argIndex++, clause)
          : _literal(rhs, args, 0, clause);
      predicates.add(_Predicate(column, op, expected));
    }
    return predicates;
  }

  static Object? _literal(
    String rhs,
    List<Object?> args,
    int index,
    String clause,
  ) {
    if (rhs == '?') {
      if (index >= args.length) {
        throw ArgumentError('Missing argument for predicate: $clause');
      }
      return args[index];
    }
    if (rhs.length >= 2 && rhs.startsWith("'") && rhs.endsWith("'")) {
      return rhs.substring(1, rhs.length - 1);
    }
    return num.tryParse(rhs) ?? rhs;
  }

  static bool _evaluate(Object? actual, _Predicate p) => switch (p.op) {
    'IN' => p.inValues!.contains(actual),
    '=' => actual == p.expected,
    '!=' || '<>' => actual != p.expected,
    'LIKE' => _likeMatch(actual, p.expected),
    '<' => _compare(actual, p.expected) < 0,
    '<=' => _compare(actual, p.expected) <= 0,
    '>' => _compare(actual, p.expected) > 0,
    '>=' => _compare(actual, p.expected) >= 0,
    _ => throw ArgumentError('Unsupported operator: ${p.op}'),
  };

  static bool _likeMatch(Object? actual, Object? expected) {
    if (actual == null || expected == null) return false;
    final String pattern = expected.toString().replaceAll('%', '.*');
    return RegExp(
      '^$pattern\$',
      caseSensitive: false,
    ).hasMatch(actual.toString());
  }

  static int _compare(Object? a, Object? b) {
    if (a == null && b == null) return 0;
    if (a == null) return -1;
    if (b == null) return 1;
    if (a is num && b is num) return a.compareTo(b);
    return a.toString().compareTo(b.toString());
  }
}

class _Predicate {
  const _Predicate(this.column, this.op, this.expected, [this.inValues]);

  final String column;
  final String op;
  final Object? expected;
  final List<Object?>? inValues;
}
