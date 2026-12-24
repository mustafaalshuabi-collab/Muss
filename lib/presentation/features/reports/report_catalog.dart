import 'package:flutter/material.dart';
import 'package:muss/core/l10n/app_localizations.dart';
import 'package:muss/core/money/money.dart';
import 'package:muss/core/storage/storage.dart';
import 'package:muss/domain/accounting/financial_statements.dart';
import 'package:muss/domain/entities/accounting.dart';

/// A rendered report table, produced exclusively from posted journal lines.
class ReportTable {
  const ReportTable({
    required this.title,
    required this.headers,
    required this.rows,
    this.totals = const <String>[],
  });

  final String title;
  final List<String> headers;
  final List<List<String>> rows;
  final List<String> totals;

  String toCsv() {
    final StringBuffer buffer = StringBuffer();
    buffer.writeln(_csvLine(<String>[title]));
    buffer.writeln(_csvLine(headers));
    for (final List<String> row in rows) {
      buffer.writeln(_csvLine(row));
    }
    if (totals.isNotEmpty) buffer.writeln(_csvLine(totals));
    return buffer.toString();
  }

  static String _csvLine(List<String> cells) =>
      cells.map((String c) => '"${c.replaceAll('"', '""')}"').join(',');
}

class ReportSpec {
  const ReportSpec(this.id, this.label);

  final String id;
  final String Function(AppStrings s) label;
}

/// Twenty filterable, exportable reports. Every figure is derived from posted
/// journal lines via [FinancialStatementService]; no hardcoded values exist.
final List<ReportSpec> reportCatalog = <ReportSpec>[
  ReportSpec('trial_balance', (s) => s.trialBalance),
  ReportSpec('income_statement', (s) => s.incomeStatement),
  ReportSpec('balance_sheet', (s) => s.balanceSheet),
  ReportSpec('cash_flow', (s) => s.cashFlow),
  ReportSpec('general_ledger', (s) => s.generalLedger),
  ReportSpec('financial_ratios', (s) => s.financialRatios),
  ReportSpec('ar_aging', (s) => s.receivables),
  ReportSpec('ap_aging', (s) => s.payables),
  ReportSpec('revenue_by_account', (s) => s.totalRevenue),
  ReportSpec('expenses_by_account', (s) => s.totalExpenses),
  ReportSpec('cost_of_sales', (s) => s.costOfSales),
  ReportSpec('cash_bank_summary', (s) => s.cashBalance),
  ReportSpec('fixed_assets_ledger', (s) => s.assets),
  ReportSpec('payroll_expense', (s) => s.payroll),
  ReportSpec('tax_summary', (s) => s.taxRate),
  ReportSpec('journal_listing', (s) => s.journal),
  ReportSpec('balance_sheet_detail', (s) => s.totalAssets),
  ReportSpec('equity_movement', (s) => s.totalEquity),
  ReportSpec('monthly_revenue', (s) => s.overview),
  ReportSpec('trial_balance_by_type', (s) => s.balanced),
];

Future<ReportTable> buildReportTable({
  required String reportId,
  required FinancialStatementService statements,
  required StorageExecutor tx,
  required String organizationId,
  required ReportFilter filter,
  required AppStrings strings,
  required String locale,
}) async {
  final String currency = filter.currency;
  final Money zero = Money.zero(currency);
  String f(Money money) => money.format(locale: locale);
  String title(String id) => reportCatalog
      .firstWhere(
        (ReportSpec r) => r.id == id,
        orElse: () => reportCatalog.first,
      )
      .label(strings);

  final List<Account> accounts = await statements.accounts(tx, organizationId);
  final Map<String, Account> accountById = <String, Account>{
    for (final Account a in accounts) a.id: a,
  };

  switch (reportId) {
    case 'trial_balance':
      final TrialBalance tb = await statements.trialBalance(
        tx,
        organizationId,
        filter,
      );
      return ReportTable(
        title: title(reportId),
        headers: <String>[
          strings.code,
          strings.name,
          strings.debit,
          strings.credit,
          strings.balance,
        ],
        rows: tb.rows
            .map(
              (TrialBalanceRow r) => <String>[
                r.account.code,
                r.account.name,
                f(r.debit),
                f(r.credit),
                f(r.net),
              ],
            )
            .toList(),
        totals: <String>[
          '',
          strings.total,
          f(tb.totalDebit),
          f(tb.totalCredit),
          tb.isBalanced ? strings.balanced : strings.unbalanced,
        ],
      );

    case 'income_statement':
      final IncomeStatement inc = await statements.incomeStatement(
        tx,
        organizationId,
        filter,
      );
      return ReportTable(
        title: title(reportId),
        headers: <String>[strings.code, strings.name, strings.amount],
        rows: <List<String>>[
          ...inc.revenue.map(
            (TrialBalanceRow r) => <String>[
              r.account.code,
              r.account.name,
              f(r.net),
            ],
          ),
          ...inc.costOfSales.map(
            (TrialBalanceRow r) => <String>[
              r.account.code,
              r.account.name,
              f(r.net),
            ],
          ),
          ...inc.expenses.map(
            (TrialBalanceRow r) => <String>[
              r.account.code,
              r.account.name,
              f(r.net),
            ],
          ),
        ],
        totals: <String>[
          '',
          '${strings.totalRevenue} / ${strings.grossProfit} / ${strings.netIncome}',
          '${f(inc.totalRevenue)} / ${f(inc.grossProfit)} / ${f(inc.netIncome)}',
        ],
      );

    case 'balance_sheet':
      final BalanceSheet bs = await statements.balanceSheet(
        tx,
        organizationId,
        filter,
      );
      return ReportTable(
        title: title(reportId),
        headers: <String>[strings.code, strings.name, strings.amount],
        rows: <List<String>>[
          ...bs.assets.map(
            (TrialBalanceRow r) => <String>[
              r.account.code,
              r.account.name,
              f(r.net),
            ],
          ),
          ...bs.liabilities.map(
            (TrialBalanceRow r) => <String>[
              r.account.code,
              r.account.name,
              f(r.net),
            ],
          ),
          ...bs.equity.map(
            (TrialBalanceRow r) => <String>[
              r.account.code,
              r.account.name,
              f(r.net),
            ],
          ),
        ],
        totals: <String>[
          '',
          '${strings.totalAssets} / ${strings.liabilitiesAndEquity}',
          '${f(bs.totalAssets)} / ${f(bs.totalLiabilitiesAndEquity)}',
        ],
      );

    case 'cash_flow':
      final CashFlowStatement cf = await statements.cashFlowStatement(
        tx,
        organizationId,
        filter,
      );
      return ReportTable(
        title: title(reportId),
        headers: <String>[strings.description, strings.amount],
        rows: <List<String>>[
          <String>[strings.operatingActivities, f(cf.operating)],
          <String>[strings.investingActivities, f(cf.investing)],
          <String>[strings.financingActivities, f(cf.financing)],
          <String>[strings.closingCash, f(cf.closingCash)],
        ],
      );

    case 'general_ledger':
      final List<LedgerLine> lines = await statements.accountLedger(
        tx,
        organizationId,
        filter.accountId ?? accounts.first.id,
        filter,
      );
      return ReportTable(
        title: title(reportId),
        headers: <String>[
          strings.date,
          strings.reference,
          strings.description,
          strings.debit,
          strings.credit,
          strings.balance,
        ],
        rows: lines
            .map(
              (LedgerLine l) => <String>[
                l.date.toIso8601String().substring(0, 10),
                l.journalNumber,
                l.description,
                f(l.debit),
                f(l.credit),
                f(l.runningBalance),
              ],
            )
            .toList(),
      );

    case 'financial_ratios':
      final FinancialRatios r = await statements.ratios(
        tx,
        organizationId,
        filter,
      );
      return ReportTable(
        title: title(reportId),
        headers: <String>[strings.name, strings.amount],
        rows: <List<String>>[
          <String>[strings.currentRatio, r.currentRatio],
          <String>[strings.debtToEquity, r.debtToEquity],
          <String>[strings.grossMargin, r.grossMarginPercent],
          <String>[strings.netMargin, r.netMarginPercent],
          <String>[strings.returnOnAssets, r.returnOnAssetsPercent],
        ],
      );

    case 'ar_aging':
    case 'ap_aging':
      final bool isAr = reportId == 'ar_aging';
      final String subType = isAr ? 'receivable' : 'payable';
      final DateTime now = DateTime.now();
      final List<PostedLine> lines = await statements.postedLines(
        tx,
        filter,
        organizationId,
      );
      final Map<String, Money> byAge = <String, Money>{
        '0-30': zero,
        '31-60': zero,
        '61-90': zero,
        '90+': zero,
      };
      for (final PostedLine line in lines) {
        final Account? a = accountById[line.accountId];
        if (a == null || a.subType != subType) continue;
        final int days = now.difference(line.date).inDays;
        final String bucket = days <= 30
            ? '0-30'
            : days <= 60
            ? '31-60'
            : days <= 90
            ? '61-90'
            : '90+';
        final Money delta = line.debit - line.credit;
        byAge[bucket] = byAge[bucket]! + (isAr ? delta : delta.negate());
      }
      return ReportTable(
        title: title(reportId),
        headers: <String>[strings.period, strings.amount],
        rows: byAge.entries
            .map((MapEntry<String, Money> e) => <String>[e.key, f(e.value)])
            .toList(),
      );

    case 'revenue_by_account':
    case 'expenses_by_account':
    case 'cost_of_sales':
      final IncomeStatement inc = await statements.incomeStatement(
        tx,
        organizationId,
        filter,
      );
      final List<TrialBalanceRow> rows = switch (reportId) {
        'revenue_by_account' => inc.revenue,
        'expenses_by_account' => inc.expenses,
        _ => inc.costOfSales,
      };
      return ReportTable(
        title: title(reportId),
        headers: <String>[
          strings.code,
          strings.name,
          strings.debit,
          strings.credit,
          strings.balance,
        ],
        rows: rows
            .map(
              (TrialBalanceRow r) => <String>[
                r.account.code,
                r.account.name,
                f(r.debit),
                f(r.credit),
                f(r.net),
              ],
            )
            .toList(),
      );

    case 'cash_bank_summary':
      final TrialBalance tb = await statements.trialBalance(
        tx,
        organizationId,
        filter,
      );
      final List<TrialBalanceRow> cashRows = tb.rows
          .where(
            (TrialBalanceRow r) =>
                r.account.subType == 'cash' || r.account.subType == 'bank',
          )
          .toList();
      return ReportTable(
        title: title(reportId),
        headers: <String>[strings.code, strings.name, strings.balance],
        rows: cashRows
            .map(
              (TrialBalanceRow r) => <String>[
                r.account.code,
                r.account.name,
                f(r.net),
              ],
            )
            .toList(),
        totals: <String>[
          '',
          strings.total,
          f(
            cashRows.fold<Money>(
              zero,
              (Money sum, TrialBalanceRow r) => sum + r.net,
            ),
          ),
        ],
      );

    case 'fixed_assets_ledger':
    case 'payroll_expense':
    case 'tax_summary':
    case 'equity_movement':
      final bool Function(Account a) predicate = switch (reportId) {
        'fixed_assets_ledger' => (
          Account a,
        ) => a.subType == 'fixed_asset' || a.subType == 'contra_asset',
        'payroll_expense' => (Account a) => a.subType == 'payroll',
        'tax_summary' => (Account a) => a.subType == 'tax',
        _ => (Account a) => a.type == AccountType.equity,
      };
      final TrialBalance tb = await statements.trialBalance(
        tx,
        organizationId,
        filter,
      );
      final List<TrialBalanceRow> matches = tb.rows
          .where((TrialBalanceRow r) => predicate(r.account))
          .toList();
      return ReportTable(
        title: title(reportId),
        headers: <String>[
          strings.code,
          strings.name,
          strings.debit,
          strings.credit,
          strings.balance,
        ],
        rows: matches
            .map(
              (TrialBalanceRow r) => <String>[
                r.account.code,
                r.account.name,
                f(r.debit),
                f(r.credit),
                f(r.net),
              ],
            )
            .toList(),
      );

    case 'journal_listing':
      final List<PostedLine> lines = await statements.postedLines(
        tx,
        filter,
        organizationId,
      );
      return ReportTable(
        title: title(reportId),
        headers: <String>[
          strings.date,
          strings.reference,
          strings.description,
          strings.account,
          strings.debit,
          strings.credit,
        ],
        rows: lines
            .map(
              (PostedLine l) => <String>[
                l.date.toIso8601String().substring(0, 10),
                l.journalNumber,
                l.description,
                accountById[l.accountId]?.code ?? l.accountId,
                f(l.debit),
                f(l.credit),
              ],
            )
            .toList(),
      );

    case 'balance_sheet_detail':
      final TrialBalance tb = await statements.trialBalance(
        tx,
        organizationId,
        filter,
      );
      return ReportTable(
        title: title(reportId),
        headers: <String>[
          strings.code,
          strings.name,
          strings.accountType,
          strings.balance,
        ],
        rows: tb.rows
            .map(
              (TrialBalanceRow r) => <String>[
                r.account.code,
                r.account.name,
                r.account.type.name,
                f(r.net),
              ],
            )
            .toList(),
      );

    case 'monthly_revenue':
      final List<PostedLine> lines = await statements.postedLines(
        tx,
        filter,
        organizationId,
      );
      final DateTime now = DateTime.now();
      final Map<String, Money> byMonth = <String, Money>{};
      for (final PostedLine l in lines) {
        final Account? a = accountById[l.accountId];
        if (a == null || a.type != AccountType.revenue) continue;
        final String key =
            '${l.date.year}-${l.date.month.toString().padLeft(2, '0')}';
        byMonth[key] = (byMonth[key] ?? zero) + (l.credit - l.debit);
      }
      final List<List<String>> rows = <List<String>>[];
      for (int offset = 11; offset >= 0; offset--) {
        final DateTime m = DateTime(now.year, now.month - offset, 1);
        final String key = '${m.year}-${m.month.toString().padLeft(2, '0')}';
        rows.add(<String>[key, f(byMonth[key] ?? zero)]);
      }
      return ReportTable(
        title: title(reportId),
        headers: <String>[strings.period, strings.amount],
        rows: rows,
      );

    case 'trial_balance_by_type':
      final TrialBalance tb = await statements.trialBalance(
        tx,
        organizationId,
        filter,
      );
      final Map<AccountType, Money> byType = <AccountType, Money>{
        for (final AccountType t in AccountType.values) t: zero,
      };
      for (final TrialBalanceRow r in tb.rows) {
        byType[r.account.type] = byType[r.account.type]! + r.net;
      }
      return ReportTable(
        title: title(reportId),
        headers: <String>[strings.accountType, strings.balance],
        rows: byType.entries
            .map(
              (MapEntry<AccountType, Money> e) => <String>[
                e.key.name,
                f(e.value),
              ],
            )
            .toList(),
      );

    default:
      return ReportTable(
        title: title(reportId),
        headers: <String>[strings.name],
        rows: const <List<String>>[],
      );
  }
}
