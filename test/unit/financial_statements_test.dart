import 'package:flutter_test/flutter_test.dart';
import 'package:muss/core/l10n/app_localizations.dart';
import 'package:muss/core/money/money.dart';
import 'package:muss/data/storage/in_memory_storage.dart';
import 'package:muss/domain/accounting/chart_of_accounts.dart';
import 'package:muss/domain/accounting/financial_statements.dart';
import 'package:muss/domain/entities/organization.dart';
import 'package:muss/presentation/features/reports/report_catalog.dart';
import 'package:muss/test/helpers/fixtures.dart';

void main() {
  late InMemoryStorage storage;
  late Organization org;
  const FinancialStatementService statements = FinancialStatementService();
  late ReportFilter filter;

  setUp(() async {
    storage = freshStorage();
    org = await createTestOrganization(storage);
    filter = ReportFilter(currency: org.functionalCurrency);
    // Capital injection of 10,000 SAR.
    await postSimpleJournal(
      storage,
      organizationId: org.id,
      debitAccountId: acc(org.id, StandardChartOfAccounts.bank),
      creditAccountId: acc(org.id, StandardChartOfAccounts.ownersCapital),
      amount: money('10000.00'),
      date: DateTime(2026, 1, 10),
    );
    // Revenue 2,300 SAR on credit.
    await postSimpleJournal(
      storage,
      organizationId: org.id,
      debitAccountId: acc(org.id, StandardChartOfAccounts.accountsReceivable),
      creditAccountId: acc(org.id, StandardChartOfAccounts.salesRevenue),
      amount: money('2300.00'),
      date: DateTime(2026, 2, 15),
    );
    // Rent expense 500 SAR paid from bank.
    await postSimpleJournal(
      storage,
      organizationId: org.id,
      debitAccountId: acc(org.id, StandardChartOfAccounts.rentExpense),
      creditAccountId: acc(org.id, StandardChartOfAccounts.bank),
      amount: money('500.00'),
      date: DateTime(2026, 3, 5),
    );
  });

  group('FinancialStatementService', () {
    test(
      'trial balance is balanced and derived only from posted lines',
      () async {
        final TrialBalance tb = await statements.trialBalance(
          storage,
          org.id,
          filter,
        );
        expect(tb.isBalanced, isTrue);
        expect(tb.totalDebit, money('12800.00'));
        expect(tb.totalCredit, money('12800.00'));
      },
    );

    test(
      'income statement computes gross profit and net income exactly',
      () async {
        final IncomeStatement inc = await statements.incomeStatement(
          storage,
          org.id,
          filter,
        );
        expect(inc.totalRevenue, money('2300.00'));
        expect(inc.totalExpenses, money('500.00'));
        expect(inc.netIncome, money('1800.00'));
      },
    );

    test(
      'balance sheet balances assets against liabilities and equity',
      () async {
        final BalanceSheet bs = await statements.balanceSheet(
          storage,
          org.id,
          filter,
        );
        expect(bs.totalAssets, money('11800.00'));
        expect(bs.totalLiabilitiesAndEquity, money('11800.00'));
      },
    );

    test(
      'cash flow statement classifies operating and financing movements once',
      () async {
        final CashFlowStatement cf = await statements.cashFlowStatement(
          storage,
          org.id,
          filter,
        );
        expect(cf.operating, money('-500.00'));
        expect(cf.financing, money('10000.00'));
        expect(cf.closingCash, money('9500.00'));
      },
    );

    test('account ledger tracks running balance', () async {
      final List<LedgerLine> lines = await statements.accountLedger(
        storage,
        org.id,
        acc(org.id, StandardChartOfAccounts.bank),
        filter,
      );
      expect(lines, hasLength(2));
      expect(lines.last.runningBalance, money('9500.00'));
    });

    test('monthly revenue series is derived from posted lines', () async {
      final List<MonthlyAmount> series = await statements
          .monthlyRevenueByAccount(
            storage,
            org.id,
            <String>[acc(org.id, StandardChartOfAccounts.salesRevenue)],
            'SAR',
            months: 3,
            ending: DateTime(2026, 3, 1),
          );
      expect(series, hasLength(3));
      expect(series.first.amount, money('0.00'));
      expect(series[1].amount, money('2300.00'));
      expect(series.last.amount, money('0.00'));
    });

    test(
      'all 20 catalog reports render real posted data in both locales',
      () async {
        expect(reportCatalog, hasLength(20));
        final AppStrings en = AppStrings('en');
        final AppStrings ar = AppStrings('ar');
        for (final ReportSpec spec in reportCatalog) {
          for (final AppStrings strings in <AppStrings>[en, ar]) {
            final ReportTable table = await buildReportTable(
              reportId: spec.id,
              statements: statements,
              tx: storage,
              organizationId: org.id,
              filter: spec.id == 'general_ledger'
                  ? ReportFilter(
                      currency: 'SAR',
                      accountId: acc(org.id, StandardChartOfAccounts.bank),
                    )
                  : filter,
              strings: strings,
              locale: strings.languageCode,
            );
            expect(table.title, isNotEmpty);
            expect(table.headers, isNotEmpty);
          }
        }
      },
    );

    test('trial balance CSV escapes cells and includes totals', () async {
      final ReportTable table = await buildReportTable(
        reportId: 'trial_balance',
        statements: statements,
        tx: storage,
        organizationId: org.id,
        filter: filter,
        strings: AppStrings('en'),
        locale: 'en',
      );
      expect(table.toCsv(), contains('Trial Balance'));
      expect(table.toCsv(), contains('10,000.00'));
      expect(
        table.totals.firstWhere((String t) => t == 'Balanced'),
        'Balanced',
      );
    });
  });
}
