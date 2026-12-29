import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:muss/data/backup/backup_service.dart';
import 'package:muss/data/storage/schema.dart';
import 'package:muss/data/storage/sqlite_storage.dart';
import 'package:muss/domain/accounting/chart_of_accounts.dart';
import 'package:muss/domain/accounting/financial_statements.dart';
import 'package:muss/domain/entities/organization.dart';
import 'package:muss/domain/services/setup_service.dart';

import '../helpers/fixtures.dart';

import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  test(
    'SQLite schema, FK constraints, postings and backup round-trip',
    () async {
      final Directory temp = await Directory.systemTemp.createTemp(
        'muss_sqlite_',
      );
      addTearDown(() => temp.delete(recursive: true));
      final SqliteStorage storage = await SqliteStorage.open(temp.path);
      addTearDown(storage.close);

      expect(await storage.tableNames(), contains('journal_entries'));
      expect(
        (await storage.query('currencies')).length,
        greaterThanOrEqualTo(11),
      );
      expect(DatabaseSchema.version, 2);

      final Organization org = await const SetupService(testIds)
          .createOrganization(storage, name: 'SQLite Co', baseCurrency: 'SAR');
      expect(await storage.query('accounts'), isNotEmpty);

      await postSimpleJournal(
        storage,
        organizationId: org.id,
        debitAccountId: acc(org.id, StandardChartOfAccounts.cash),
        creditAccountId: acc(org.id, StandardChartOfAccounts.ownersCapital),
        amount: money('2500.00'),
      );
      final TrialBalance tb = await const FinancialStatementService()
          .trialBalance(storage, org.id, const ReportFilter(currency: 'SAR'));
      expect(tb.isBalanced, isTrue);
      expect(tb.totalDebit, money('2500.00'));

      // Foreign keys are enforced on the real SQLite engine.
      await expectLater(
        storage.insert('journal_lines', <String, Object?>{
          'id': 'orphan-line',
          'journal_entry_id': 'does-not-exist',
          'account_id': acc(org.id, StandardChartOfAccounts.cash),
          'debit': '1.00',
          'credit': '0.00',
          'debit_base': '1.00',
          'credit_base': '0.00',
          'memo': '',
          'line_no': 99,
          'currency': 'SAR',
        }),
        throwsA(anything),
      );

      const BackupService backup = BackupService();
      final BackupSnapshot snapshot = await backup.export(
        storage,
        checkpoint: storage.checkpoint,
      );
      await storage.checkpoint();
      await backup.restore(storage, snapshot.toJson());
      expect((await storage.query('journal_entries')).length, 1);
      expect(
        (await const FinancialStatementService().trialBalance(
          storage,
          org.id,
          const ReportFilter(currency: 'SAR'),
        )).isBalanced,
        isTrue,
      );
    },
  );


  test(
    'v1 database upgrades additively and preserves existing accounting data',
    () async {
      final Directory temp = await Directory.systemTemp.createTemp(
        'muss_sqlite_migration_',
      );
      addTearDown(() => temp.delete(recursive: true));
      final String path = '${temp.path}/legacy.sqlite';
      final List<String> v1Statements = DatabaseSchema.statements.map((
        String statement,
      ) {
        return statement
            .replaceAll("      reorder_level TEXT NOT NULL DEFAULT '5',\n", '')
            .replaceAll(
              '      reference_id TEXT,\n      expiry_date TEXT\n',
              '      reference_id TEXT\n',
            );
      }).toList();

      final Database legacy = await databaseFactory.openDatabase(
        path,
        options: OpenDatabaseOptions(
          version: 1,
          onCreate: (Database db, int version) async {
            for (final String statement in v1Statements) {
              await db.execute(statement);
            }
          },
        ),
      );
      await legacy.insert('organizations', <String, Object?>{
        'id': 'org-legacy',
        'name': 'Legacy Accounting Co',
        'base_currency': 'SAR',
        'functional_currency': 'SAR',
        'created_at': '2026-01-01T00:00:00.000Z',
      });
      await legacy.insert('products', <String, Object?>{
        'id': 'product-legacy',
        'organization_id': 'org-legacy',
        'sku': 'LEGACY-1',
        'name': 'Legacy Widget',
      });
      await legacy.insert('warehouses', <String, Object?>{
        'id': 'warehouse-legacy',
        'organization_id': 'org-legacy',
        'name': 'Main Warehouse',
        'code': 'MAIN',
      });
      await legacy.insert('stock_lots', <String, Object?>{
        'id': 'lot-legacy',
        'organization_id': 'org-legacy',
        'warehouse_id': 'warehouse-legacy',
        'product_id': 'product-legacy',
        'received_date': '2026-01-02',
        'quantity_remaining': '7',
        'unit_cost': '12.50',
        'reference_id': 'bill-legacy',
      });
      await legacy.insert('journal_entries', <String, Object?>{
        'id': 'journal-legacy',
        'organization_id': 'org-legacy',
        'number': 'JE-0001',
        'date': '2026-01-03',
        'description': 'Posted opening entry',
        'status': 'posted',
        'currency': 'SAR',
        'created_by': 'admin',
        'created_at': '2026-01-03T00:00:00.000Z',
      });
      await legacy.close();

      final SqliteStorage storage = await SqliteStorage.open(
        temp.path,
        name: 'legacy.sqlite',
      );
      addTearDown(storage.close);

      final List<Map<String, Object?>> versionRows = await storage.rawQuery(
        'PRAGMA user_version',
      );
      expect(versionRows.single['user_version'], 2);

      final List<Map<String, Object?>> products = await storage.query(
        'products',
      );
      expect(products, hasLength(1));
      expect(products.single['sku'], 'LEGACY-1');
      expect(products.single['name'], 'Legacy Widget');
      expect(products.single['reorder_level'], '5');

      final List<Map<String, Object?>> lots = await storage.query(
        'stock_lots',
      );
      expect(lots, hasLength(1));
      expect(lots.single['quantity_remaining'], '7');
      expect(lots.single['unit_cost'], '12.50');
      expect(lots.single['reference_id'], 'bill-legacy');
      expect(lots.single['expiry_date'], isNull);

      final List<Map<String, Object?>> journals = await storage.query(
        'journal_entries',
      );
      expect(journals, hasLength(1));
      expect(journals.single['number'], 'JE-0001');
      expect(journals.single['description'], 'Posted opening entry');
      expect(journals.single['status'], 'posted');

      await storage.update(
        'products',
        <String, Object?>{'reorder_level': '12'},
        where: 'id = ?',
        whereArgs: <Object?>['product-legacy'],
      );
      expect(
        (await storage.query('products')).single['reorder_level'],
        '12',
      );
    },
  );
}
