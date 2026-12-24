
import 'package:decimal/decimal.dart';
import 'package:muss/core/money/money.dart';
import 'package:muss/core/storage/storage.dart';
import 'package:muss/domain/entities/accounting.dart';
class ReportFilter {
  const ReportFilter({
    this.fromDate,
    this.toDate,
    this.branchId,
    this.accountId,
    this.currency = 'SAR',
  });

  final DateTime? fromDate;
  final DateTime? toDate;
  final String? branchId;
  final String? accountId;
  final String currency;
}

class TrialBalanceRow {
  const TrialBalanceRow({
    required this.account,
    required this.debit,
    required this.credit,
  });

  final Account account;
  final Money debit;
  final Money credit;

  Money get net => account.type.isDebitNormal ? debit - credit : credit - debit;
}

class TrialBalance {
  const TrialBalance({required this.rows, required this.currency});

  final List<TrialBalanceRow> rows;
  final String currency;

  Money get totalDebit => rows.fold<Money>(
    Money.zero(currency),
    (Money sum, TrialBalanceRow r) => sum + r.debit,
  );

  Money get totalCredit => rows.fold<Money>(
    Money.zero(currency),
    (Money sum, TrialBalanceRow r) => sum + r.credit,
  );

  bool get isBalanced => totalDebit == totalCredit;
}

class IncomeStatement {
  const IncomeStatement({
    required this.revenue,
    required this.costOfSales,
    required this.expenses,
    required this.currency,
  });

  final List<TrialBalanceRow> revenue;
  final List<TrialBalanceRow> costOfSales;
  final List<TrialBalanceRow> expenses;
  final String currency;

  Money total(List<TrialBalanceRow> rows) => rows.fold<Money>(
    Money.zero(currency),
    (Money sum, TrialBalanceRow r) => sum + r.net,
  );

  Money get totalRevenue => total(revenue);
  Money get totalCostOfSales => total(costOfSales);
  Money get totalExpenses => total(expenses);
  Money get grossProfit => totalRevenue - totalCostOfSales;
  Money get netIncome => grossProfit - totalExpenses;
}

class BalanceSheet {
  const BalanceSheet({
    required this.assets,
    required this.liabilities,
    required this.equity,
    required this.currentPeriodNetIncome,
    required this.currency,
  });

  final List<TrialBalanceRow> assets;
  final List<TrialBalanceRow> liabilities;
  final List<TrialBalanceRow> equity;
  final Money currentPeriodNetIncome;
  final String currency;

  Money total(List<TrialBalanceRow> rows) => rows.fold<Money>(
    Money.zero(currency),
    (Money sum, TrialBalanceRow r) => sum + r.net,
  );

  Money get totalAssets => total(assets);
  Money get totalLiabilities => total(liabilities);
  Money get totalEquity => total(equity) + currentPeriodNetIncome;
  Money get totalLiabilitiesAndEquity => totalLiabilities + totalEquity;
  bool get isBalanced => totalAssets == totalLiabilitiesAndEquity;
}

class CashFlowStatement {
  const CashFlowStatement({
    required this.operating,
    required this.investing,
    required this.financing,
    required this.openingCash,
    required this.currency,
  });

  final Money operating;
  final Money investing;
  final Money financing;
  final Money openingCash;
  final String currency;

  Money get netChange => operating + investing + financing;
  Money get closingCash => openingCash + netChange;
}

class LedgerLine {
  const LedgerLine({
    required this.journalId,
    required this.journalNumber,
    required this.date,
    required this.description,
    required this.debit,
    required this.credit,
    required this.runningBalance,
  });

  final String journalId;
  final String journalNumber;
  final DateTime date;
  final String description;
  final Money debit;
  final Money credit;
  final Money runningBalance;
}

class FinancialRatios {
  const FinancialRatios({
    required this.currentRatio,
    required this.quickRatio,
    required this.grossMarginPercent,
    required this.netMarginPercent,
    required this.debtToEquity,
    required this.returnOnAssetsPercent,
  });

  final String currentRatio;
  final String quickRatio;
  final String grossMarginPercent;
  final String netMarginPercent;
  final String debtToEquity;
  final String returnOnAssetsPercent;
}

/// Projects financial statements strictly from posted journal lines.
/// No dashboard counters or hardcoded figures are used.
class FinancialStatementService {
  const FinancialStatementService();

  Future<List<Account>> accounts(
    StorageExecutor tx,
    String organizationId,
  ) async {
    final List<Map<String, Object?>> rows = await tx.query(
      'accounts',
      where: 'organization_id = ?',
      whereArgs: <Object?>[organizationId],
      orderBy: 'code ASC',
    );
    return rows.map(Account.fromMap).toList(growable: false);
  }

  /// Returns all posted journal lines matching [filter], including account
  /// metadata and journal headers, ordered by date.
  Future<List<PostedLine>> postedLines(
    StorageExecutor tx,
    ReportFilter filter,
    String organizationId,
  ) async {
    final List<String> clauses = <String>[
      'j.organization_id = ?',
      "j.status = 'posted'",
    ];
    final List<Object?> args = <Object?>[organizationId];
    if (filter.fromDate != null) {
      clauses.add('j.date >= ?');
      args.add(_dateText(filter.fromDate!));
    }
    if (filter.toDate != null) {
      clauses.add('j.date <= ?');
      args.add(_dateText(filter.toDate!));
    }
    if (filter.branchId != null) {
      clauses.add('j.branch_id = ?');
      args.add(filter.branchId);
    }
    if (filter.accountId != null) {
      clauses.add('l.account_id = ?');
      args.add(filter.accountId);
    }
    final String query =
        '''
      SELECT j.id AS journal_id, j.number AS journal_number, j.date AS journal_date,
             j.description AS journal_description, j.branch_id AS journal_branch_id,
             l.account_id AS line_account_id, l.debit_base AS line_debit_base,
             l.credit_base AS line_credit_base
      FROM journal_lines AS l INNER JOIN journal_entries AS j ON l.journal_entry_id = j.id
      WHERE ${clauses.join(' AND ')}
      ORDER BY j.date ASC, j.number ASC, l.line_no ASC
    ''';
    final List<Map<String, Object?>> rows = await tx.rawQuery(query, args);
    return rows
        .map((Map<String, Object?> r) {
          return PostedLine(
            journalId: r['journal_id'] as String,
            journalNumber: r['journal_number'] as String,
            date: DateTime.parse(r['journal_date'] as String),
            description: (r['journal_description'] as String?) ?? '',
            branchId: r['journal_branch_id'] as String?,
            accountId: r['line_account_id'] as String,
            debit: moneyFromMap(r, 'line_debit_base', filter.currency),
            credit: moneyFromMap(r, 'line_credit_base', filter.currency),
          );
        })
        .toList(growable: false);
  }

  Future<TrialBalance> trialBalance(
    StorageExecutor tx,
    String organizationId,
    ReportFilter filter,
  ) async {
    final List<Account> allAccounts = await accounts(tx, organizationId);
    final Map<String, Account> byId = <String, Account>{
      for (final Account a in allAccounts) a.id: a,
    };
    final List<PostedLine> lines = await postedLines(
      tx,
      filter,
      organizationId,
    );
    final Map<String, Money> debit = <String, Money>{};
    final Map<String, Money> credit = <String, Money>{};
    Money zero() => Money.zero(filter.currency);

    for (final Account a in allAccounts) {
      if (filter.accountId != null && a.id != filter.accountId) continue;
      final Money? opening = a.openingBalance;
      if (opening != null && opening != Money.zero(opening.currency)) {
        final Money converted = opening.currency == filter.currency
            ? opening
            : Money.fromDecimal(opening.amount, filter.currency);
        if (a.type.isDebitNormal) {
          debit[a.id] = converted >= Money.zero(filter.currency)
              ? converted
              : zero();
          credit[a.id] = converted < Money.zero(filter.currency)
              ? -converted
              : zero();
        } else {
          credit[a.id] = converted >= Money.zero(filter.currency)
              ? converted
              : zero();
          debit[a.id] = converted < Money.zero(filter.currency)
              ? -converted
              : zero();
        }
      }
    }
    for (final PostedLine line in lines) {
      debit[line.accountId] = (debit[line.accountId] ?? zero()) + line.debit;
      credit[line.accountId] = (credit[line.accountId] ?? zero()) + line.credit;
    }

    final List<TrialBalanceRow> rows = <TrialBalanceRow>[];
    for (final Account a in allAccounts) {
      if (filter.accountId != null && a.id != filter.accountId) continue;
      final Money d = debit[a.id] ?? zero();
      final Money c = credit[a.id] ?? zero();
      if (d != zero() || c != zero()) {
        rows.add(TrialBalanceRow(account: a, debit: d, credit: c));
      }
    }
    return TrialBalance(rows: rows, currency: filter.currency);
  }

  Future<IncomeStatement> incomeStatement(
    StorageExecutor tx,
    String organizationId,
    ReportFilter filter,
  ) async {
    final TrialBalance tb = await trialBalance(tx, organizationId, filter);
    final List<TrialBalanceRow> revenue = tb.rows
        .where((TrialBalanceRow r) => r.account.type == AccountType.revenue)
        .toList();
    final List<TrialBalanceRow> cogs = tb.rows
        .where((TrialBalanceRow r) => r.account.type == AccountType.cogs)
        .toList();
    final List<TrialBalanceRow> expenses = tb.rows
        .where((TrialBalanceRow r) => r.account.type == AccountType.expense)
        .toList();
    return IncomeStatement(
      revenue: revenue,
      costOfSales: cogs,
      expenses: expenses,
      currency: filter.currency,
    );
  }

  Future<BalanceSheet> balanceSheet(
    StorageExecutor tx,
    String organizationId,
    ReportFilter asOf,
  ) async {
    // Balance sheet is cumulative as of `toDate`, not restricted by fromDate.
    final ReportFilter cumulative = ReportFilter(
      toDate: asOf.toDate,
      branchId: asOf.branchId,
      currency: asOf.currency,
    );
    final TrialBalance tb = await trialBalance(tx, organizationId, cumulative);
    final IncomeStatement income = await incomeStatement(
      tx,
      organizationId,
      cumulative,
    );
    return BalanceSheet(
      assets: tb.rows
          .where((TrialBalanceRow r) => r.account.type == AccountType.asset)
          .toList(),
      liabilities: tb.rows
          .where((TrialBalanceRow r) => r.account.type == AccountType.liability)
          .toList(),
      equity: tb.rows
          .where((TrialBalanceRow r) => r.account.type == AccountType.equity)
          .toList(),
      currentPeriodNetIncome: income.netIncome,
      currency: asOf.currency,
    );
  }

  Future<CashFlowStatement> cashFlowStatement(
    StorageExecutor tx,
    String organizationId,
    ReportFilter filter,
  ) async {
    final List<Map<String, Object?>> cashRows = await tx.query(
      'cash_accounts',
      where: 'organization_id = ?',
      whereArgs: <Object?>[organizationId],
    );
    final Set<String> cashAccountIds = cashRows
        .map((Map<String, Object?> r) => r['account_id'] as String)
        .toSet();
    final List<Account> allAccounts = await accounts(tx, organizationId);
    final Map<String, Account> byId = <String, Account>{
      for (final Account a in allAccounts) a.id: a,
    };
    final List<PostedLine> lines = await postedLines(
      tx,
      filter,
      organizationId,
    );
    final Map<String, Money> totals = <String, Money>{
      'operating': Money.zero(filter.currency),
      'investing': Money.zero(filter.currency),
      'financing': Money.zero(filter.currency),
    };
    // Group lines by journal so each cash line is classified by its counter-line.
    final Map<String, List<PostedLine>> byJournal =
        <String, List<PostedLine>>{};
    for (final PostedLine line in lines) {
      byJournal.putIfAbsent(line.journalId, () => <PostedLine>[]).add(line);
    }
    for (final List<PostedLine> group in byJournal.values) {
      // A balanced journal's non-cash net movement is the exact negative of its
      // cash movement; classifying the counter-lines once per journal avoids
      // double-counting cash when a journal has several revenue/tax lines.
      final Map<String, Money> counterByCategory = <String, Money>{
        'operating': Money.zero(filter.currency),
        'investing': Money.zero(filter.currency),
        'financing': Money.zero(filter.currency),
      };
      for (final PostedLine line in group) {
        if (cashAccountIds.contains(line.accountId)) continue;
        final Account? account = byId[line.accountId];
        if (account == null) continue;
        final String category = _classify(account);
        counterByCategory[category] =
            counterByCategory[category]! + (line.debit - line.credit);
      }
      for (final String category in counterByCategory.keys) {
        totals[category] = totals[category]! - counterByCategory[category]!;
      }
    }
    // Opening cash = opening balances of cash accounts + cash movements before fromDate.
    Money opening = Money.zero(filter.currency);
    for (final String cashId in cashAccountIds) {
      final Account? account = byId[cashId];
      if (account?.openingBalance != null) {
        opening += account!.openingBalance!;
      }
    }
    if (filter.fromDate != null) {
      final List<PostedLine> prior = await postedLines(
        tx,
        ReportFilter(
          toDate: filter.fromDate!.subtract(const Duration(days: 1)),
          branchId: filter.branchId,
          currency: filter.currency,
        ),
        organizationId,
      );
      for (final PostedLine line in prior) {
        if (cashAccountIds.contains(line.accountId)) {
          opening += line.debit - line.credit;
        }
      }
    }
    return CashFlowStatement(
      operating: totals['operating']!,
      investing: totals['investing']!,
      financing: totals['financing']!,
      openingCash: opening,
      currency: filter.currency,
    );
  }

  Future<List<LedgerLine>> accountLedger(
    StorageExecutor tx,
    String organizationId,
    String accountId,
    ReportFilter filter,
  ) async {
    final Account? account = await _account(tx, organizationId, accountId);
    if (account == null) return const <LedgerLine>[];
    final List<PostedLine> lines = await postedLines(
      tx,
      ReportFilter(
        fromDate: filter.fromDate,
        toDate: filter.toDate,
        branchId: filter.branchId,
        accountId: accountId,
        currency: filter.currency,
      ),
      organizationId,
    );
    Money balance = account.openingBalance ?? Money.zero(filter.currency);
    final List<LedgerLine> result = <LedgerLine>[];
    for (final PostedLine line in lines) {
      balance = account.type.isDebitNormal
          ? balance + line.debit - line.credit
          : balance + line.credit - line.debit;
      result.add(
        LedgerLine(
          journalId: line.journalId,
          journalNumber: line.journalNumber,
          date: line.date,
          description: line.description,
          debit: line.debit,
          credit: line.credit,
          runningBalance: balance,
        ),
      );
    }
    return result;
  }

  /// Monthly net movement for the given accounts over the [months] months
  /// ending with [ending], oldest month first. Used for trend visualizations.
  Future<List<MonthlyAmount>> monthlyRevenueByAccount(
    StorageExecutor tx,
    String organizationId,
    List<String> accountIds,
    String currency, {
    required int months,
    required DateTime ending,
  }) async {
    final Set<String> ids = accountIds.toSet();
    final List<PostedLine> lines = await postedLines(
      tx,
      ReportFilter(currency: currency),
      organizationId,
    );
    final Map<String, Money> byMonth = <String, Money>{};
    for (final PostedLine line in lines) {
      if (!ids.contains(line.accountId)) continue;
      final String key =
          '${line.date.year}-${line.date.month.toString().padLeft(2, '0')}';
      byMonth[key] =
          (byMonth[key] ?? Money.zero(currency)) + (line.credit - line.debit);
    }
    final List<MonthlyAmount> result = <MonthlyAmount>[];
    for (int offset = months - 1; offset >= 0; offset--) {
      final DateTime month = DateTime(ending.year, ending.month - offset, 1);
      final String key =
          '${month.year}-${month.month.toString().padLeft(2, '0')}';
      result.add(
        MonthlyAmount(
          month: month,
          amount: byMonth[key] ?? Money.zero(currency),
        ),
      );
    }
    return result;
  }

  Future<FinancialRatios> ratios(
    StorageExecutor tx,
    String organizationId,
    ReportFilter filter,
  ) async {
    final BalanceSheet bs = await balanceSheet(tx, organizationId, filter);
    final IncomeStatement income = await incomeStatement(
      tx,
      organizationId,
      filter,
    );
    final Money currentAssets = bs.assets.fold<Money>(
      Money.zero(filter.currency),
      (Money sum, TrialBalanceRow r) =>
          r.account.subType == 'current' ? sum + r.net : sum,
    );
    final Money inventory = bs.assets.fold<Money>(
      Money.zero(filter.currency),
      (Money sum, TrialBalanceRow r) =>
          r.account.subType == 'inventory' ? sum + r.net : sum,
    );
    final Money currentLiabilities = bs.liabilities.fold<Money>(
      Money.zero(filter.currency),
      (Money sum, TrialBalanceRow r) =>
          r.account.subType == 'current' ? sum + r.net : sum,
    );
    return FinancialRatios(
      currentRatio: _ratio(currentAssets, currentLiabilities),
      quickRatio: _ratio(currentAssets - inventory, currentLiabilities),
      grossMarginPercent: _percent(income.grossProfit, income.totalRevenue),
      netMarginPercent: _percent(income.netIncome, income.totalRevenue),
      debtToEquity: _ratio(bs.totalLiabilities, bs.totalEquity),
      returnOnAssetsPercent: _percent(income.netIncome, bs.totalAssets),
    );
  }

  String _ratio(Money numerator, Money denominator) {
    if (denominator.isZero) return '—';
    return divideDecimal(
      numerator.amount,
      denominator.amount,
      scale: 2,
    ).toStringAsFixed(2);
  }

  String _percent(Money numerator, Money denominator) {
    if (denominator.isZero) return '—';
    return percentDecimal(
      numerator.amount,
      Decimal.fromInt(100),
      scale: 2,
    ).toStringAsFixed(2);
  }

  String _classify(Account counter) {
    if (counter.type.isIncomeStatement) return 'operating';
    return switch (counter.subType) {
      'receivable' ||
      'payable' ||
      'tax' ||
      'inventory' ||
      'current' => 'operating',
      'fixed_asset' || 'contra_asset' => 'investing',
      'capital' || 'retained' || 'payroll' => 'financing',
      _ => counter.type == AccountType.asset ? 'investing' : 'financing',
    };
  }

  Future<Account?> _account(
    StorageExecutor tx,
    String organizationId,
    String id,
  ) async {
    final List<Map<String, Object?>> rows = await tx.query(
      'accounts',
      where: 'organization_id = ? AND id = ?',
      whereArgs: <Object?>[organizationId, id],
      limit: 1,
    );
    return rows.isEmpty ? null : Account.fromMap(rows.first);
  }

  static String _dateText(DateTime date) =>
      date.toIso8601String().substring(0, 10);
}

class MonthlyAmount {
  const MonthlyAmount({required this.month, required this.amount});

  final DateTime month;
  final Money amount;
}

class PostedLine {
  const PostedLine({
    required this.journalId,
    required this.journalNumber,
    required this.date,
    required this.description,
    required this.branchId,
    required this.accountId,
    required this.debit,
    required this.credit,
  });

  final String journalId;
  final String journalNumber;
  final DateTime date;
  final String description;
  final String? branchId;
  final String accountId;
  final Money debit;
  final Money credit;
}
