import 'package:decimal/decimal.dart';
import 'package:muss/core/l10n/app_localizations.dart';
import 'package:muss/core/money/money.dart';
import 'package:muss/core/storage/storage.dart';
import 'package:muss/domain/accounting/financial_statements.dart';
import 'package:muss/domain/entities/accounting.dart';
import 'package:muss/domain/entities/commerce.dart';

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
  const ReportSpec(this.id, this.label, {this.category = 'financial'});

  final String id;
  final String Function(AppStrings s) label;
  final String category;
}

/// Filterable, exportable financial and operational reports. Financial figures
/// are derived from posted journal lines via [FinancialStatementService];
/// operational reports read the persisted business tables.
final List<ReportSpec> reportCatalog = <ReportSpec>[
  ReportSpec('trial_balance', (s) => s.trialBalance, category: 'accounting'),
  ReportSpec('income_statement', (s) => s.incomeStatement),
  ReportSpec('balance_sheet', (s) => s.balanceSheet),
  ReportSpec('cash_flow', (s) => s.cashFlow),
  ReportSpec(
    'general_ledger',
    (s) => s.generalLedger,
    category: 'accounting',
  ),
  ReportSpec('financial_ratios', (s) => s.financialRatios),
  ReportSpec('ar_aging', (s) => s.receivables, category: 'customers'),
  ReportSpec('ap_aging', (s) => s.payables, category: 'suppliers'),
  ReportSpec('revenue_by_account', (s) => s.totalRevenue, category: 'sales'),
  ReportSpec(
    'expenses_by_account',
    (s) => s.totalExpenses,
    category: 'purchase',
  ),
  ReportSpec('cost_of_sales', (s) => s.costOfSales, category: 'purchase'),
  ReportSpec('cash_bank_summary', (s) => s.cashBalance),
  ReportSpec('fixed_assets_ledger', (s) => s.assets),
  ReportSpec('payroll_expense', (s) => s.payroll, category: 'hr'),
  ReportSpec('tax_summary', (s) => s.taxRate, category: 'tax'),
  ReportSpec('journal_listing', (s) => s.journal, category: 'accounting'),
  ReportSpec(
    'balance_sheet_detail',
    (s) => s.totalAssets,
    category: 'accounting',
  ),
  ReportSpec(
    'equity_movement',
    (s) => s.totalEquity,
    category: 'accounting',
  ),
  ReportSpec('monthly_revenue', (s) => s.overview, category: 'sales'),
  ReportSpec(
    'trial_balance_by_type',
    (s) => s.balanced,
    category: 'accounting',
  ),
  // Operational reports (persisted business tables).
  ReportSpec('sales_report', (s) => s.salesReportTitle, category: 'sales'),
  ReportSpec(
    'purchase_report',
    (s) => s.purchaseReportTitle,
    category: 'purchase',
  ),
  ReportSpec(
    'customer_balances',
    (s) => s.customerBalancesReport,
    category: 'customers',
  ),
  ReportSpec(
    'supplier_balances',
    (s) => s.supplierBalancesReport,
    category: 'suppliers',
  ),
  ReportSpec(
    'inventory_valuation',
    (s) => s.inventoryValuationReport,
    category: 'inventory',
  ),
  ReportSpec(
    'low_stock_report',
    (s) => s.lowStockReport,
    category: 'inventory',
  ),
  ReportSpec(
    'stock_movements_report',
    (s) => s.stockMovementsReport,
    category: 'inventory',
  ),
  ReportSpec('tax_report', (s) => s.taxReportTitle, category: 'tax'),
  ReportSpec('hr_report', (s) => s.hrReportTitle, category: 'hr'),
  ReportSpec('attendance_summary', (s) => s.attendanceSummary, category: 'hr'),
  ReportSpec('loans_summary', (s) => s.loansSummary, category: 'hr'),
  ReportSpec('payroll_summary', (s) => s.payrollSummary, category: 'hr'),
  ReportSpec('custom_report', (s) => s.customReportTitle, category: 'custom'),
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

  Future<Map<String, String>> nameLookup(String table) async {
    final List<Map<String, Object?>> rows = await tx.query(
      table,
      where: 'organization_id = ?',
      whereArgs: <Object?>[organizationId],
    );
    return <String, String>{
      for (final Map<String, Object?> r in rows)
        r['id'] as String: ((r['name'] as String?) ?? ''),
    };
  }

  bool inDateRange(String? raw) {
    final DateTime? d = raw == null ? null : DateTime.tryParse(raw);
    if (d == null) return filter.fromDate == null && filter.toDate == null;
    if (filter.fromDate != null && d.isBefore(filter.fromDate!)) return false;
    if (filter.toDate != null && d.isAfter(filter.toDate!)) return false;
    return true;
  }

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

    case 'sales_report':
    case 'purchase_report':
      final bool isSales = reportId == 'sales_report';
      final Map<String, String> contacts = await nameLookup('contacts');
      final List<Map<String, Object?>> docs = await tx.query(
        'documents',
        where: 'organization_id = ?',
        whereArgs: <Object?>[organizationId],
        orderBy: 'date DESC, number DESC',
      );
      final Set<String> kinds = isSales
          ? <String>{
              DocumentKind.salesInvoice.code,
              DocumentKind.creditNote.code,
            }
          : <String>{
              DocumentKind.purchaseBill.code,
              DocumentKind.debitNote.code,
            };
      final List<List<String>> rows = <List<String>>[];
      Money netTotal = zero;
      Money paidTotal = zero;
      Money dueTotal = zero;
      for (final Map<String, Object?> doc in docs) {
        final String kind = (doc['kind'] as String?) ?? '';
        if (!kinds.contains(kind)) continue;
        if (!inDateRange(doc['date'] as String?)) continue;
        if (filter.branchId != null && doc['branch_id'] != filter.branchId) {
          continue;
        }
        if (doc['status'] == 'cancelled') continue;
        final bool isReturn =
            kind == DocumentKind.creditNote.code ||
            kind == DocumentKind.debitNote.code;
        final Money total = Money.tryParse(
              doc['total'] as String?,
              currency,
            ) ??
            zero;
        final Money paid = Money.tryParse(
              doc['amount_paid'] as String?,
              currency,
            ) ??
            zero;
        final Money outstanding = Money.tryParse(
              doc['total'] as String?,
              currency,
            ) ==
            null
            ? zero
            : Money.fromDecimal(
                (Money.tryParse(doc['total'] as String?, currency) ?? zero)
                        .amount -
                    paid.amount,
                currency,
              );
        final Money signed = isReturn ? -total : total;
        netTotal += signed;
        paidTotal += paid;
        if (!isReturn) dueTotal += outstanding;
        rows.add(<String>[
          (doc['date'] as String?) ?? '',
          (doc['number'] as String?) ?? '',
          contacts[doc['contact_id']] ?? '',
          isReturn
              ? (isSales ? strings.creditNote : strings.debitNote)
              : (isSales ? strings.invoice : strings.bill),
          f(signed),
          f(paid),
          f(isReturn ? zero : outstanding),
        ]);
      }
      return ReportTable(
        title: title(reportId),
        headers: <String>[
          strings.date,
          strings.documentNumber,
          isSales ? strings.customer : strings.supplier,
          strings.type,
          strings.total,
          strings.paidAmount,
          strings.remainingAmount,
        ],
        rows: rows,
        totals: <String>[
          '',
          strings.total,
          '',
          '',
          f(netTotal),
          f(paidTotal),
          f(dueTotal),
        ],
      );

    case 'customer_balances':
    case 'supplier_balances':
      final bool isCustomer = reportId == 'customer_balances';
      final String kind = isCustomer
          ? ContactKind.customer.name
          : ContactKind.supplier.name;
      final List<Map<String, Object?>> contacts = await tx.query(
        'contacts',
        where: 'organization_id = ? AND kind = ?',
        whereArgs: <Object?>[organizationId, kind],
        orderBy: 'name ASC',
      );
      final List<Map<String, Object?>> docs = await tx.query(
        'documents',
        where: 'organization_id = ?',
        whereArgs: <Object?>[organizationId],
      );
      final Map<String, Money> balances = <String, Money>{};
      for (final Map<String, Object?> contact in contacts) {
        final String id = contact['id'] as String;
        Money balance = Money.tryParse(
              contact['opening_balance'] as String?,
              currency,
            ) ??
            zero;
        for (final Map<String, Object?> doc in docs) {
          if (doc['contact_id'] != id) continue;
          if (!inDateRange(doc['date'] as String?)) continue;
          if (doc['status'] == 'cancelled') continue;
          final String docKind = (doc['kind'] as String?) ?? '';
          if (isCustomer) {
            if (docKind != DocumentKind.salesInvoice.code &&
                docKind != DocumentKind.creditNote.code) {
              continue;
            }
            final Money total = Money.tryParse(
                  doc['total'] as String?,
                  currency,
                ) ??
                zero;
            balance += docKind == DocumentKind.salesInvoice.code
                ? total
                : -total;
          } else {
            if (docKind != DocumentKind.purchaseBill.code &&
                docKind != DocumentKind.debitNote.code) {
              continue;
            }
            final Money total = Money.tryParse(
                  doc['total'] as String?,
                  currency,
                ) ??
                zero;
            balance += docKind == DocumentKind.purchaseBill.code
                ? total
                : -total;
          }
        }
        for (final Map<String, Object?> payment in await tx.query(
          'payments',
          where: 'organization_id = ? AND contact_id = ?',
          whereArgs: <Object?>[organizationId, id],
        )) {
          if (!inDateRange(payment['date'] as String?)) continue;
          final Money amount = Money.tryParse(
                payment['amount'] as String?,
                currency,
              ) ??
              zero;
          final bool isReceipt =
              payment['kind'] == PaymentKind.receipt.name;
          if (isCustomer) {
            balance += isReceipt ? -amount : amount;
          } else {
            balance += isReceipt ? amount : -amount;
          }
        }
        balances[id] = balance;
      }
      final Map<String, String> nameById = <String, String>{
        for (final Map<String, Object?> c in contacts)
          c['id'] as String: (c['name'] as String?) ?? '',
      };
      final Map<String, String> phoneById = <String, String>{
        for (final Map<String, Object?> c in contacts)
          c['id'] as String: (c['phone'] as String?) ?? '',
      };
      Money totalBalance = zero;
      final List<List<String>> rows = <List<String>>[];
      for (final MapEntry<String, Money> entry in balances.entries) {
        totalBalance += entry.value;
        rows.add(<String>[
          nameById[entry.key] ?? '',
          phoneById[entry.key] ?? '',
          f(entry.value),
        ]);
      }
      return ReportTable(
        title: title(reportId),
        headers: <String>[strings.name, strings.phone, strings.balance],
        rows: rows,
        totals: <String>[strings.total, '', f(totalBalance)],
      );

    case 'inventory_valuation':
    case 'low_stock_report':
      final Map<String, String> products = await nameLookup('products');
      final Map<String, String> warehouses = await nameLookup('warehouses');
      final List<Map<String, Object?>> balances = await tx.query(
        'stock_balances',
        where: 'organization_id = ?',
        whereArgs: <Object?>[organizationId],
      );
      if (reportId == 'inventory_valuation') {
        Money totalValue = zero;
        final List<List<String>> rows = <List<String>>[];
        for (final Map<String, Object?> b in balances) {
          final Decimal qty =
              Decimal.tryParse((b['quantity'] as String?) ?? '0') ??
              Decimal.zero;
          final Money cost = Money.tryParse(
                b['average_cost'] as String?,
                currency,
              ) ??
              zero;
          final Money value = cost * qty;
          totalValue += value;
          rows.add(<String>[
            products[b['product_id']] ?? '',
            warehouses[b['warehouse_id']] ?? '',
            qty.toString(),
            f(cost),
            f(value),
          ]);
        }
        return ReportTable(
          title: title(reportId),
          headers: <String>[
            strings.product,
            strings.warehouse,
            strings.quantity,
            strings.unitCost,
            strings.balance,
          ],
          rows: rows,
          totals: <String>['', '', '', strings.total, f(totalValue)],
        );
      }
      final List<Map<String, Object?>> productRows = await tx.query(
        'products',
        where: 'organization_id = ? AND is_active = 1 AND track_inventory = 1',
        whereArgs: <Object?>[organizationId],
        orderBy: 'name ASC',
      );
      final Map<String, Decimal> quantities = <String, Decimal>{};
      for (final Map<String, Object?> b in balances) {
        final String productId = b['product_id'] as String;
        quantities[productId] =
            (quantities[productId] ?? Decimal.zero) +
            (Decimal.tryParse((b['quantity'] as String?) ?? '0') ??
                Decimal.zero);
      }
      final List<List<String>> rows = <List<String>>[];
      for (final Map<String, Object?> p in productRows) {
        final String id = p['id'] as String;
        final Decimal qty = quantities[id] ?? Decimal.zero;
        final Decimal reorder =
            Decimal.tryParse((p['reorder_level'] as String?) ?? '5') ??
            Decimal.fromInt(5);
        if (qty > reorder) continue;
        rows.add(<String>[
          (p['name'] as String?) ?? '',
          (p['sku'] as String?) ?? '',
          qty.toString(),
          reorder.toString(),
        ]);
      }
      return ReportTable(
        title: title(reportId),
        headers: <String>[
          strings.product,
          strings.sku,
          strings.quantity,
          strings.reorderLevel,
        ],
        rows: rows,
      );

    case 'stock_movements_report':
      final Map<String, String> products = await nameLookup('products');
      final Map<String, String> warehouses = await nameLookup('warehouses');
      final List<Map<String, Object?>> movements = await tx.query(
        'stock_movements',
        where: 'organization_id = ?',
        whereArgs: <Object?>[organizationId],
        orderBy: 'date DESC, created_at DESC',
      );
      final List<List<String>> rows = <List<String>>[];
      for (final Map<String, Object?> m in movements) {
        if (!inDateRange(m['date'] as String?)) continue;
        final Money cost = Money.tryParse(
              m['unit_cost'] as String?,
              currency,
            ) ??
            zero;
        final Money totalCost = Money.tryParse(
              m['total_cost'] as String?,
              currency,
            ) ??
            zero;
        rows.add(<String>[
          (m['date'] as String?) ?? '',
          products[m['product_id']] ?? '',
          warehouses[m['warehouse_id']] ?? '',
          (m['movement_type'] as String?) ?? '',
          (m['quantity'] as String?) ?? '0',
          f(cost),
          f(totalCost),
        ]);
      }
      return ReportTable(
        title: title(reportId),
        headers: <String>[
          strings.date,
          strings.product,
          strings.warehouse,
          strings.movementType,
          strings.quantity,
          strings.unitCost,
          strings.totalCost,
        ],
        rows: rows,
      );

    case 'tax_report':
      final TrialBalance tb = await statements.trialBalance(
        tx,
        organizationId,
        filter,
      );
      final List<TrialBalanceRow> taxRows = tb.rows
          .where(
            (TrialBalanceRow r) =>
                r.account.subType == 'tax' ||
                r.account.code == '2140' ||
                r.account.code == '2150',
          )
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
        rows: taxRows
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

    case 'hr_report':
      final List<Map<String, Object?>> employees = await tx.query(
        'employees',
        where: 'organization_id = ?',
        whereArgs: <Object?>[organizationId],
        orderBy: 'name ASC',
      );
      return ReportTable(
        title: title(reportId),
        headers: <String>[
          strings.code,
          strings.name,
          strings.department,
          strings.salary,
          strings.status,
        ],
        rows: employees
            .map(
              (Map<String, Object?> e) => <String>[
                (e['code'] as String?) ?? '',
                (e['name'] as String?) ?? '',
                (e['department'] as String?) ?? '',
                f(Money.tryParse(e['basic_salary'] as String?, currency) ?? zero),
                ((e['is_active'] as int?) ?? 1) != 0
                    ? strings.active
                    : strings.inactive,
              ],
            )
            .toList(),
      );

    case 'attendance_summary':
      final List<Map<String, Object?>> records = await tx.query(
        'attendance_records',
        where: 'organization_id = ?',
        whereArgs: <Object?>[organizationId],
      );
      final Map<String, int> counts = <String, int>{};
      for (final Map<String, Object?> record in records) {
        if (!inDateRange(record['date'] as String?)) continue;
        final String status = (record['status'] as String?) ?? 'present';
        counts[status] = (counts[status] ?? 0) + 1;
      }
      return ReportTable(
        title: title(reportId),
        headers: <String>[strings.status, strings.recordsCount],
        rows: counts.entries
            .map(
              (MapEntry<String, int> e) => <String>[
                e.key,
                e.value.toString(),
              ],
            )
            .toList(),
      );

    case 'loans_summary':
      final Map<String, String> employees = await nameLookup('employees');
      final List<Map<String, Object?>> loans = await tx.query(
        'employee_loans',
        where: 'organization_id = ?',
        whereArgs: <Object?>[organizationId],
        orderBy: 'date DESC',
      );
      final List<Map<String, Object?>> advances = await tx.query(
        'employee_advances',
        where: 'organization_id = ?',
        whereArgs: <Object?>[organizationId],
        orderBy: 'date DESC',
      );
      final List<List<String>> rows = <List<String>>[];
      for (final Map<String, Object?> loan in loans) {
        if (!inDateRange(loan['date'] as String?)) continue;
        rows.add(<String>[
          employees[loan['employee_id']] ?? '',
          strings.employeeLoans,
          (loan['date'] as String?) ?? '',
          f(Money.tryParse(loan['amount'] as String?, currency) ?? zero),
          f(Money.tryParse(loan['remaining'] as String?, currency) ?? zero),
          (loan['status'] as String?) ?? '',
        ]);
      }
      for (final Map<String, Object?> advance in advances) {
        if (!inDateRange(advance['date'] as String?)) continue;
        rows.add(<String>[
          employees[advance['employee_id']] ?? '',
          strings.advances,
          (advance['date'] as String?) ?? '',
          f(Money.tryParse(advance['amount'] as String?, currency) ?? zero),
          f(Money.tryParse(advance['remaining'] as String?, currency) ?? zero),
          (advance['status'] as String?) ?? '',
        ]);
      }
      return ReportTable(
        title: title(reportId),
        headers: <String>[
          strings.employee,
          strings.type,
          strings.date,
          strings.amount,
          strings.remainingAmount,
          strings.status,
        ],
        rows: rows,
      );

    case 'payroll_summary':
      final List<Map<String, Object?>> runs = await tx.query(
        'payroll_runs',
        where: 'organization_id = ?',
        whereArgs: <Object?>[organizationId],
        orderBy: 'start_date DESC',
      );
      return ReportTable(
        title: title(reportId),
        headers: <String>[
          strings.period,
          strings.grossPay,
          strings.deductions,
          strings.netPay,
          strings.status,
        ],
        rows: runs
            .map(
              (Map<String, Object?> r) => <String>[
                (r['period_name'] as String?) ?? '',
                f(Money.tryParse(r['total_gross'] as String?, currency) ?? zero),
                f(
                  Money.tryParse(r['total_deductions'] as String?, currency) ??
                      zero,
                ),
                f(Money.tryParse(r['total_net'] as String?, currency) ?? zero),
                (r['status'] as String?) ?? '',
              ],
            )
            .toList(),
      );

    case 'custom_report':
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
      );

    default:
      return ReportTable(
        title: title(reportId),
        headers: <String>[strings.name],
        rows: const <List<String>>[],
      );
  }
}
