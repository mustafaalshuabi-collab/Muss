import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:muss/core/money/money.dart';
import 'package:muss/data/backup/backup_service.dart';
import 'package:muss/data/storage/schema.dart';
import 'package:muss/data/storage/sqlite_storage.dart';
import 'package:muss/domain/accounting/chart_of_accounts.dart';
import 'package:muss/domain/accounting/financial_statements.dart';
import 'package:muss/domain/entities/organization.dart';
import 'package:muss/domain/services/setup_service.dart';
import 'package:muss/test/helpers/fixtures.dart';
import 'package:sqflite/sqflite.dart';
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
      expect(DatabaseSchema.version, 1);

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
          .trialBalance(storage, org.id, ReportFilter(currency: 'SAR'));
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
          ReportFilter(currency: 'SAR'),
        )).isBalanced,
        isTrue,
      );
    },
  );
}
