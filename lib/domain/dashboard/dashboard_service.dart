import 'package:decimal/decimal.dart';
import 'package:muss/core/money/money.dart';
import 'package:muss/core/storage/storage.dart';
import 'package:muss/domain/accounting/chart_of_accounts.dart';
import 'package:muss/domain/accounting/financial_statements.dart';
import 'package:muss/domain/entities/accounting.dart';
import 'package:muss/domain/entities/commerce.dart';
import 'package:muss/domain/entities/organization.dart';

enum DashboardPeriodPreset { thisMonth, last30Days, thisQuarter, thisYear }

enum ChartRange { week, month, quarter, year }

enum KpiId {
  sales,
  customerPayment,
  purchases,
  revenue,
  expenses,
  netProfit,
  cash,
  receivables,
  payables,
  inventory,
}

enum AlertType {
  overdueInvoices,
  upcomingDueDates,
  unpaidSupplierBills,
  negativeStock,
  lowStock,
  expiringProducts,
  pendingJournals,
  unbalancedJournals,
  unreconciledBank,
  periodClosingReminder,
}

class DashboardFilter {
  const DashboardFilter({
    this.preset = DashboardPeriodPreset.thisMonth,
    this.branchId,
    this.warehouseId,
    this.fiscalPeriodId,
    this.chartRange = ChartRange.month,
  });

  final DashboardPeriodPreset preset;
  final String? branchId;
  final String? warehouseId;
  final String? fiscalPeriodId;
  final ChartRange chartRange;
}

class DashboardWindow {
  const DashboardWindow({required this.from, required this.to});

  final DateTime from;
  final DateTime to;

  int get days => to.difference(from).inDays + 1;

  bool contains(DateTime date) {
    final DateTime day = DateTime(date.year, date.month, date.day);
    return !day.isBefore(from) && !day.isAfter(to);
  }
}

class KpiMetric {
  const KpiMetric({
    required this.id,
    required this.current,
    required this.previous,
    required this.changePercent,
    required this.positiveIsGood,
  });

  final KpiId id;
  final Money current;
  final Money previous;
  final Decimal? changePercent;
  final bool positiveIsGood;

  bool get isIncrease => current > previous;
  bool get isDecrease => current < previous;
  bool get isFavorable {
    if (current == previous) return true;
    return positiveIsGood ? current > previous : current < previous;
  }

  KpiMetric copyWith({Money? current, Money? previous}) => KpiMetric(
    id: id,
    current: current ?? this.current,
    previous: previous ?? this.previous,
    changePercent: changePercent,
    positiveIsGood: positiveIsGood,
  );
}

class ChartPoint {
  const ChartPoint({
    required this.label,
    required this.start,
    required this.end,
    required this.revenue,
    required this.expenses,
    required this.netProfit,
    required this.sales,
    required this.purchases,
    required this.cashIn,
    required this.cashOut,
  });

  final String label;
  final DateTime start;
  final DateTime end;
  final Money revenue;
  final Money expenses;
  final Money netProfit;
  final Money sales;
  final Money purchases;
  final Money cashIn;
  final Money cashOut;

  Money get cashNet => cashIn - cashOut;
}

class ExpenseSlice {
  const ExpenseSlice({
    required this.accountId,
    required this.accountCode,
    required this.accountName,
    required this.amount,
  });

  final String accountId;
  final String accountCode;
  final String accountName;
  final Money amount;
}

class RecentDocumentRow {
  const RecentDocumentRow({
    required this.id,
    required this.number,
    required this.contactName,
    required this.date,
    required this.total,
    required this.status,
    required this.kind,
  });

  final String id;
  final String number;
  final String contactName;
  final DateTime date;
  final Money total;
  final String status;
  final DocumentKind kind;
}

class RecentPaymentRow {
  const RecentPaymentRow({
    required this.id,
    required this.kind,
    required this.contactName,
    required this.methodName,
    required this.date,
    required this.amount,
    required this.reference,
  });

  final String id;
  final PaymentKind kind;
  final String contactName;
  final String methodName;
  final DateTime date;
  final Money amount;
  final String reference;
}

class RecentJournalRow {
  const RecentJournalRow({
    required this.id,
    required this.number,
    required this.description,
    required this.date,
    required this.totalDebit,
    required this.totalCredit,
    required this.status,
  });

  final String id;
  final String number;
  final String description;
  final DateTime date;
  final Money totalDebit;
  final Money totalCredit;
  final String status;
}

class InventoryValuationRow {
  const InventoryValuationRow({
    required this.productId,
    required this.sku,
    required this.name,
    required this.quantity,
    required this.unitCost,
    required this.value,
  });

  final String productId;
  final String sku;
  final String name;
  final Decimal quantity;
  final Money unitCost;
  final Money value;
}

class LowStockItem {
  const LowStockItem({
    required this.productId,
    required this.sku,
    required this.name,
    required this.quantity,
    required this.reorderLevel,
  });

  final String productId;
  final String sku;
  final String name;
  final Decimal quantity;
  final Decimal reorderLevel;
}

class ProductSalesRow {
  const ProductSalesRow({
    required this.productId,
    required this.sku,
    required this.name,
    required this.quantity,
    required this.sales,
  });

  final String productId;
  final String sku;
  final String name;
  final Decimal quantity;
  final Money sales;
}

class CustomerSalesRow {
  const CustomerSalesRow({
    required this.contactId,
    required this.name,
    required this.invoices,
    required this.total,
  });

  final String contactId;
  final String name;
  final int invoices;
  final Money total;
}

class ComparisonRow {
  const ComparisonRow({
    required this.label,
    required this.start,
    required this.end,
    required this.revenue,
    required this.expenses,
    required this.netProfit,
    required this.sales,
    required this.purchases,
  });

  final String label;
  final DateTime start;
  final DateTime end;
  final Money revenue;
  final Money expenses;
  final Money netProfit;
  final Money sales;
  final Money purchases;
}

class DashboardInsights {
  const DashboardInsights({
    required this.totalAssets,
    required this.totalLiabilities,
    required this.totalEquity,
    required this.netWorkingCapital,
    required this.customerBalances,
    required this.supplierBalances,
    required this.cashPosition,
    required this.periodProfit,
    required this.trialBalanceBalanced,
    required this.trialBalanceDifference,
  });

  final Money totalAssets;
  final Money totalLiabilities;
  final Money totalEquity;
  final Money netWorkingCapital;
  final Money customerBalances;
  final Money supplierBalances;
  final Money cashPosition;
  final Money periodProfit;
  final bool trialBalanceBalanced;
  final Money trialBalanceDifference;
}

class DashboardAlert {
  const DashboardAlert({required this.type, required this.count, this.amount});

  final AlertType type;
  final int count;
  final Money? amount;

  String get key => '${type.name}:$count';
}

enum DashboardSearchKind { document, contact, product, account, journal }

class DashboardSearchResult {
  const DashboardSearchResult({
    required this.kind,
    required this.id,
    required this.title,
    required this.subtitle,
    required this.route,
  });

  final DashboardSearchKind kind;
  final String id;
  final String title;
  final String subtitle;
  final String route;
}

class DashboardSnapshot {
  const DashboardSnapshot({
    required this.organization,
    required this.filter,
    required this.from,
    required this.to,
    required this.previousFrom,
    required this.previousTo,
    required this.currency,
    required this.kpis,
    required this.chartPoints,
    required this.expenseBreakdown,
    required this.recentSales,
    required this.recentPurchases,
    required this.recentPayments,
    required this.recentCustomerPayments,
    required this.recentJournals,
    required this.insights,
    required this.alerts,
    required this.postedJournals,
    required this.openDocuments,
    this.inventoryValuation = const <InventoryValuationRow>[],
    this.lowStockItems = const <LowStockItem>[],
    this.recentTransactions = const <RecentDocumentRow>[],
    this.topSellingProducts = const <ProductSalesRow>[],
    this.bestCustomers = const <CustomerSalesRow>[],
    this.monthlyComparison = const <ComparisonRow>[],
    this.yearlyComparison = const <ComparisonRow>[],
  });

  final Organization? organization;
  final DashboardFilter filter;
  final DateTime from;
  final DateTime to;
  final DateTime previousFrom;
  final DateTime previousTo;
  final String currency;
  final Map<KpiId, KpiMetric> kpis;
  final List<ChartPoint> chartPoints;
  final List<ExpenseSlice> expenseBreakdown;
  final List<RecentDocumentRow> recentSales;
  final List<RecentDocumentRow> recentPurchases;
  final List<RecentPaymentRow> recentPayments;
  final List<RecentPaymentRow> recentCustomerPayments;
  final List<RecentJournalRow> recentJournals;
  final DashboardInsights insights;
  final List<DashboardAlert> alerts;
  final int postedJournals;
  final int openDocuments;
  final List<InventoryValuationRow> inventoryValuation;
  final List<LowStockItem> lowStockItems;
  final List<RecentDocumentRow> recentTransactions;
  final List<ProductSalesRow> topSellingProducts;
  final List<CustomerSalesRow> bestCustomers;
  final List<ComparisonRow> monthlyComparison;
  final List<ComparisonRow> yearlyComparison;

  bool get isEmpty => postedJournals == 0 && openDocuments == 0;

  KpiMetric kpi(KpiId id) => kpis[id]!;
}

/// Computes every dashboard figure from persisted local records. Income and
/// expense measures come from posted GL lines; balance measures are cumulative
/// through the period end; purchase figures come from persisted bills.
class DashboardService {
  const DashboardService([
    this._statements = const FinancialStatementService(),
  ]);

  final FinancialStatementService _statements;

  static DateTime dateOnly(DateTime date) =>
      DateTime(date.year, date.month, date.day);

  static DashboardWindow periodWindow(
    DashboardPeriodPreset preset,
    DateTime now,
  ) {
    final DateTime today = dateOnly(now);
    switch (preset) {
      case DashboardPeriodPreset.thisMonth:
        return DashboardWindow(
          from: DateTime(today.year, today.month, 1),
          to: today,
        );
      case DashboardPeriodPreset.last30Days:
        return DashboardWindow(
          from: today.subtract(const Duration(days: 29)),
          to: today,
        );
      case DashboardPeriodPreset.thisQuarter:
        final int startMonth = ((today.month - 1) ~/ 3) * 3 + 1;
        return DashboardWindow(
          from: DateTime(today.year, startMonth, 1),
          to: today,
        );
      case DashboardPeriodPreset.thisYear:
        return DashboardWindow(from: DateTime(today.year, 1, 1), to: today);
    }
  }

  static DashboardWindow previousWindow(DashboardWindow current) {
    final DateTime previousTo = current.from.subtract(const Duration(days: 1));
    final DateTime previousFrom = previousTo.subtract(
      Duration(days: current.days - 1),
    );
    return DashboardWindow(
      from: dateOnly(previousFrom),
      to: dateOnly(previousTo),
    );
  }

  static List<ChartBucket> chartBuckets(ChartRange range, DateTime now) {
    final DateTime today = dateOnly(now);
    final List<ChartBucket> buckets = <ChartBucket>[];
    switch (range) {
      case ChartRange.week:
        for (int offset = 6; offset >= 0; offset--) {
          final DateTime day = today.subtract(Duration(days: offset));
          buckets.add(
            ChartBucket(
              start: day,
              end: day,
              label:
                  '${day.day.toString().padLeft(2, '0')}/${day.month.toString().padLeft(2, '0')}',
            ),
          );
        }
        break;
      case ChartRange.month:
        for (int offset = 5; offset >= 0; offset--) {
          final DateTime start = DateTime(today.year, today.month - offset, 1);
          final DateTime naturalEnd = DateTime(start.year, start.month + 1, 0);
          buckets.add(
            ChartBucket(
              start: start,
              end: offset == 0
                  ? (today.isBefore(naturalEnd) ? today : naturalEnd)
                  : naturalEnd,
              label: '${start.year}-${start.month.toString().padLeft(2, '0')}',
            ),
          );
        }
        break;
      case ChartRange.quarter:
        final int currentQuarterStart = ((today.month - 1) ~/ 3) * 3 + 1;
        for (int offset = 3; offset >= 0; offset--) {
          final DateTime start = DateTime(
            today.year,
            currentQuarterStart - offset * 3,
            1,
          );
          final DateTime naturalEnd = DateTime(start.year, start.month + 3, 0);
          final int quarter = ((start.month - 1) ~/ 3) + 1;
          buckets.add(
            ChartBucket(
              start: start,
              end: offset == 0
                  ? (today.isBefore(naturalEnd) ? today : naturalEnd)
                  : naturalEnd,
              label: 'Q$quarter ${start.year}',
            ),
          );
        }
        break;
      case ChartRange.year:
        for (int offset = 4; offset >= 0; offset--) {
          final DateTime start = DateTime(today.year - offset, 1, 1);
          final DateTime naturalEnd = DateTime(today.year - offset, 12, 31);
          buckets.add(
            ChartBucket(
              start: start,
              end: offset == 0
                  ? (today.isBefore(naturalEnd) ? today : naturalEnd)
                  : naturalEnd,
              label: '${start.year}',
            ),
          );
        }
        break;
    }
    return buckets;
  }

  Future<DashboardSnapshot> build(
    StorageExecutor tx, {
    required Organization organization,
    DashboardFilter filter = const DashboardFilter(),
    DateTime? now,
  }) async {
    final DateTime today = dateOnly(now ?? DateTime.now());
    final String currency = organization.functionalCurrency;
    final Money zero = Money.zero(currency);
    final List<Map<String, Object?>> periods = await tx.query(
      'financial_periods',
      where: 'organization_id = ?',
      whereArgs: <Object?>[organization.id],
    );
    DashboardWindow period = periodWindow(filter.preset, today);
    if (filter.fiscalPeriodId != null) {
      for (final Map<String, Object?> row in periods) {
        if (row['id'] != filter.fiscalPeriodId) continue;
        final DateTime? start = _parseDate(row['start_date']);
        final DateTime? end = _parseDate(row['end_date']);
        if (start != null && end != null && !end.isBefore(start)) {
          period = DashboardWindow(from: start, to: end);
        }
        break;
      }
    }
    final DashboardWindow previous = previousWindow(period);
    final ReportFilter periodFilter = ReportFilter(
      fromDate: period.from,
      toDate: period.to,
      branchId: filter.branchId,
      currency: currency,
    );
    final ReportFilter previousFilter = ReportFilter(
      fromDate: previous.from,
      toDate: previous.to,
      branchId: filter.branchId,
      currency: currency,
    );
    final ReportFilter cumulativeFilter = ReportFilter(
      toDate: period.to,
      branchId: filter.branchId,
      currency: currency,
    );
    final ReportFilter previousCumulativeFilter = ReportFilter(
      toDate: previous.to,
      branchId: filter.branchId,
      currency: currency,
    );

    // Posted GL projections for the current and comparison periods.
    final IncomeStatement income = await _statements.incomeStatement(
      tx,
      organization.id,
      periodFilter,
    );
    final IncomeStatement previousIncome = await _statements.incomeStatement(
      tx,
      organization.id,
      previousFilter,
    );
    final TrialBalance cumulativeTb = await _statements.trialBalance(
      tx,
      organization.id,
      cumulativeFilter,
    );
    final TrialBalance previousCumulativeTb = await _statements.trialBalance(
      tx,
      organization.id,
      previousCumulativeFilter,
    );
    final BalanceSheet balance = await _statements.balanceSheet(
      tx,
      organization.id,
      periodFilter,
    );

    // Operational documents, contacts, cash accounts and journals.
    final List<Map<String, Object?>> contactRows = await tx.query(
      'contacts',
      where: 'organization_id = ?',
      whereArgs: <Object?>[organization.id],
    );
    final Map<String, String> contactNames = <String, String>{
      for (final Map<String, Object?> row in contactRows)
        row['id'] as String: (row['name'] as String?) ?? '',
    };
    final List<Map<String, Object?>> cashRows = await tx.query(
      'cash_accounts',
      where: 'organization_id = ?',
      whereArgs: <Object?>[organization.id],
    );
    final List<Map<String, Object?>> warehouseRows = await tx.query(
      'warehouses',
      where: 'organization_id = ?',
      whereArgs: <Object?>[organization.id],
    );
    final Map<String, String?> warehouseBranches = <String, String?>{
      for (final Map<String, Object?> row in warehouseRows)
        row['id'] as String: row['branch_id'] as String?,
    };
    final Map<String, String> cashNames = <String, String>{
      for (final Map<String, Object?> row in cashRows)
        row['id'] as String: (row['name'] as String?) ?? '',
    };
    final Set<String> cashGlIds = cashRows
        .map((Map<String, Object?> row) => row['account_id'] as String)
        .toSet();
    final List<Map<String, Object?>> allDocs = await tx.query(
      'documents',
      where: 'organization_id = ?',
      whereArgs: <Object?>[organization.id],
      orderBy: 'date DESC, created_at DESC',
    );
    final List<Map<String, Object?>> allJournals = await tx.query(
      'journal_entries',
      where: 'organization_id = ?',
      whereArgs: <Object?>[organization.id],
      orderBy: 'date DESC, number DESC',
    );
    final List<Map<String, Object?>> allLines = await tx.query('journal_lines');
    final Map<String, List<Map<String, Object?>>> linesByJournal =
        <String, List<Map<String, Object?>>>{};
    final Set<String> journalIds = allJournals
        .map((Map<String, Object?> row) => row['id'] as String)
        .toSet();
    for (final Map<String, Object?> line in allLines) {
      final String? entryId = line['journal_entry_id'] as String?;
      if (entryId == null || !journalIds.contains(entryId)) continue;
      linesByJournal
          .putIfAbsent(entryId, () => <Map<String, Object?>>[])
          .add(line);
    }
    final Map<String, String?> documentBranchById = <String, String?>{
      for (final Map<String, Object?> row in allDocs)
        row['id'] as String: row['branch_id'] as String?,
    };
    final Map<String, String?> journalBranchById = <String, String?>{
      for (final Map<String, Object?> row in allJournals)
        row['id'] as String: row['branch_id'] as String?,
    };
    final List<Map<String, Object?>> paymentRows = await tx.query(
      'payments',
      where: 'organization_id = ?',
      whereArgs: <Object?>[organization.id],
      orderBy: 'date DESC, created_at DESC',
    );
    bool matchesWarehouse(Map<String, Object?> row) {
      if (filter.warehouseId == null) return true;
      return (row['warehouse_id'] as String?) == filter.warehouseId;
    }

    bool matchesDocumentFilters(Map<String, Object?> row) {
      if (!_matchesBranch(row, filter.branchId)) return false;
      return matchesWarehouse(row);
    }

    bool paymentMatchesBranch(Map<String, Object?> row) {
      if (filter.branchId == null) return true;
      final String? documentId = row['document_id'] as String?;
      final String? journalId = row['journal_entry_id'] as String?;
      final String? branch =
          (documentId == null ? null : documentBranchById[documentId]) ??
          (journalId == null ? null : journalBranchById[journalId]);
      return branch == filter.branchId;
    }

    Money customerPaymentsBetween(DateTime from, DateTime to) {
      Money total = zero;
      for (final Map<String, Object?> row in paymentRows) {
        if (row['kind'] != PaymentKind.receipt.name) continue;
        final Payment payment = Payment.fromMap(row);
        final DateTime day = dateOnly(payment.date);
        if (day.isBefore(from) || day.isAfter(to)) continue;
        if (!paymentMatchesBranch(row)) continue;
        total += payment.currency == currency
            ? payment.amount
            : Money.fromDecimal(payment.amount.amount, currency);
      }
      return total;
    }

    Money salesFromIncome(IncomeStatement statement) {
      return statement.revenue
          .where((TrialBalanceRow row) => row.account.subType != 'other')
          .fold<Money>(zero, (Money sum, TrialBalanceRow row) => sum + row.net);
    }

    Money purchasesBetween(DateTime from, DateTime to) {
      Money total = zero;
      for (final Map<String, Object?> row in allDocs) {
        final String kind = (row['kind'] as String?) ?? '';
        if (kind != DocumentKind.purchaseBill.code &&
            kind != DocumentKind.debitNote.code) {
          continue;
        }
        final String status = (row['status'] as String?) ?? '';
        if (status == DocumentStatus.draft.name ||
            status == DocumentStatus.cancelled.name) {
          continue;
        }
        final DateTime? date = _parseDate(row['date']);
        if (date == null) continue;
        final DateTime day = dateOnly(date);
        if (day.isBefore(from) || day.isAfter(to)) continue;
        if (!matchesDocumentFilters(row)) continue;
        final Money subtotal =
            Money.tryParse(row['subtotal'] as String?, currency) ?? zero;
        if (kind == DocumentKind.purchaseBill.code) {
          total += subtotal;
        } else {
          total -= subtotal;
        }
      }
      return total;
    }

    Money cashBalanceIn(TrialBalance tb) {
      Money total = zero;
      for (final TrialBalanceRow row in tb.rows) {
        if (!cashGlIds.contains(row.account.id)) continue;
        total += row.debit - row.credit;
      }
      return total;
    }

    Money accountBalanceIn(
      TrialBalance tb,
      String code, {
      required bool debitNormal,
    }) {
      final String id = StandardChartOfAccounts.idFor(organization.id, code);
      for (final TrialBalanceRow row in tb.rows) {
        if (row.account.id != id) continue;
        return debitNormal ? row.debit - row.credit : row.credit - row.debit;
      }
      return zero;
    }

    final Money sales = salesFromIncome(income);
    final Money previousSales = salesFromIncome(previousIncome);
    final Money revenue = income.totalRevenue;
    final Money previousRevenue = previousIncome.totalRevenue;
    final Money expenses = income.totalCostOfSales + income.totalExpenses;
    final Money previousExpenses =
        previousIncome.totalCostOfSales + previousIncome.totalExpenses;
    final Money netProfit = income.netIncome;
    final Money previousNetProfit = previousIncome.netIncome;
    final Money purchases = purchasesBetween(period.from, period.to);
    final Money previousPurchases = purchasesBetween(
      previous.from,
      previous.to,
    );
    final Money customerPayments = customerPaymentsBetween(
      period.from,
      period.to,
    );
    final Money previousCustomerPayments = customerPaymentsBetween(
      previous.from,
      previous.to,
    );
    final Money cash = cashBalanceIn(cumulativeTb);
    final Money previousCash = cashBalanceIn(previousCumulativeTb);
    final Money receivables = accountBalanceIn(
      cumulativeTb,
      StandardChartOfAccounts.accountsReceivable,
      debitNormal: true,
    );
    final Money previousReceivables = accountBalanceIn(
      previousCumulativeTb,
      StandardChartOfAccounts.accountsReceivable,
      debitNormal: true,
    );
    final Money payables = accountBalanceIn(
      cumulativeTb,
      StandardChartOfAccounts.accountsPayable,
      debitNormal: false,
    );
    final Money previousPayables = accountBalanceIn(
      previousCumulativeTb,
      StandardChartOfAccounts.accountsPayable,
      debitNormal: false,
    );
    final Money inventory = accountBalanceIn(
      cumulativeTb,
      StandardChartOfAccounts.inventory,
      debitNormal: true,
    );
    final Money previousInventory = accountBalanceIn(
      previousCumulativeTb,
      StandardChartOfAccounts.inventory,
      debitNormal: true,
    );

    final Map<KpiId, KpiMetric> kpis = <KpiId, KpiMetric>{
      KpiId.sales: _metric(
        KpiId.sales,
        sales,
        previousSales,
        positiveIsGood: true,
      ),
      KpiId.customerPayment: _metric(
        KpiId.customerPayment,
        customerPayments,
        previousCustomerPayments,
        positiveIsGood: true,
      ),
      KpiId.purchases: _metric(
        KpiId.purchases,
        purchases,
        previousPurchases,
        positiveIsGood: false,
      ),
      KpiId.revenue: _metric(
        KpiId.revenue,
        revenue,
        previousRevenue,
        positiveIsGood: true,
      ),
      KpiId.expenses: _metric(
        KpiId.expenses,
        expenses,
        previousExpenses,
        positiveIsGood: false,
      ),
      KpiId.netProfit: _metric(
        KpiId.netProfit,
        netProfit,
        previousNetProfit,
        positiveIsGood: true,
      ),
      KpiId.cash: _metric(KpiId.cash, cash, previousCash, positiveIsGood: true),
      KpiId.receivables: _metric(
        KpiId.receivables,
        receivables,
        previousReceivables,
        positiveIsGood: false,
      ),
      KpiId.payables: _metric(
        KpiId.payables,
        payables,
        previousPayables,
        positiveIsGood: false,
      ),
      KpiId.inventory: _metric(
        KpiId.inventory,
        inventory,
        previousInventory,
        positiveIsGood: true,
      ),
    };

    // Working capital from the cumulative balance sheet.
    Money currentAssets = zero;
    for (final TrialBalanceRow row in balance.assets) {
      final String subType = row.account.subType;
      if (subType == 'fixed_asset' ||
          subType == 'contra_asset' ||
          subType == 'non_current' ||
          subType == 'header') {
        continue;
      }
      currentAssets += row.net;
    }
    Money currentLiabilities = zero;
    for (final TrialBalanceRow row in balance.liabilities) {
      if (row.account.subType == 'header' ||
          row.account.subType == 'non_current') {
        continue;
      }
      currentLiabilities += row.net;
    }
    final Money trialDifference =
        (cumulativeTb.totalDebit - cumulativeTb.totalCredit).abs();
    final DashboardInsights insights = DashboardInsights(
      totalAssets: balance.totalAssets,
      totalLiabilities: balance.totalLiabilities,
      totalEquity: balance.totalEquity,
      netWorkingCapital: currentAssets - currentLiabilities,
      customerBalances: receivables,
      supplierBalances: payables,
      cashPosition: cash,
      periodProfit: netProfit,
      trialBalanceBalanced: cumulativeTb.isBalanced,
      trialBalanceDifference: trialDifference,
    );

    // Analytics series across the selected chart range.
    final List<ChartBucket> buckets = chartBuckets(filter.chartRange, today);
    final int count = buckets.length;
    final List<Money> seriesRevenue = List<Money>.filled(count, zero);
    final List<Money> seriesExpenses = List<Money>.filled(count, zero);
    final List<Money> seriesSales = List<Money>.filled(count, zero);
    final List<Money> seriesPurchases = List<Money>.filled(count, zero);
    final List<Money> seriesCashIn = List<Money>.filled(count, zero);
    final List<Money> seriesCashOut = List<Money>.filled(count, zero);
    if (buckets.isNotEmpty) {
      final DateTime chartFrom = buckets.first.start;
      final DateTime chartTo = buckets.last.end;
      final List<PostedLine> chartLines = await _statements.postedLines(
        tx,
        ReportFilter(
          fromDate: chartFrom,
          toDate: chartTo,
          branchId: filter.branchId,
          currency: currency,
        ),
        organization.id,
      );
      final List<Account> accounts = await _statements.accounts(
        tx,
        organization.id,
      );
      final Map<String, Account> accountById = <String, Account>{
        for (final Account account in accounts) account.id: account,
      };
      int bucketIndex(DateTime date) {
        final DateTime day = dateOnly(date);
        for (int i = 0; i < buckets.length; i++) {
          if (!day.isBefore(buckets[i].start) && !day.isAfter(buckets[i].end)) {
            return i;
          }
        }
        return -1;
      }

      for (final PostedLine line in chartLines) {
        final int index = bucketIndex(line.date);
        if (index < 0) continue;
        final Account? account = accountById[line.accountId];
        if (account == null) continue;
        if (account.type == AccountType.revenue) {
          final Money movement = line.credit - line.debit;
          seriesRevenue[index] += movement;
          if (account.subType != 'other') seriesSales[index] += movement;
        } else if (account.type == AccountType.cogs ||
            account.type == AccountType.expense) {
          seriesExpenses[index] += line.debit - line.credit;
        }
        if (cashGlIds.contains(line.accountId)) {
          seriesCashIn[index] += line.debit;
          seriesCashOut[index] += line.credit;
        }
      }
      for (final Map<String, Object?> row in allDocs) {
        final String kind = (row['kind'] as String?) ?? '';
        if (kind != DocumentKind.purchaseBill.code &&
            kind != DocumentKind.debitNote.code) {
          continue;
        }
        final String status = (row['status'] as String?) ?? '';
        if (status == DocumentStatus.draft.name ||
            status == DocumentStatus.cancelled.name) {
          continue;
        }
        final DateTime? date = _parseDate(row['date']);
        if (date == null) continue;
        final int index = bucketIndex(date);
        if (index < 0) continue;
        if (!matchesDocumentFilters(row)) continue;
        final Money subtotal =
            Money.tryParse(row['subtotal'] as String?, currency) ?? zero;
        if (kind == DocumentKind.purchaseBill.code) {
          seriesPurchases[index] += subtotal;
        } else {
          seriesPurchases[index] -= subtotal;
        }
      }
    }
    final List<ChartPoint> chartPoints = <ChartPoint>[
      for (int i = 0; i < count; i++)
        ChartPoint(
          label: buckets[i].label,
          start: buckets[i].start,
          end: buckets[i].end,
          revenue: seriesRevenue[i],
          expenses: seriesExpenses[i],
          netProfit: seriesRevenue[i] - seriesExpenses[i],
          sales: seriesSales[i],
          purchases: seriesPurchases[i],
          cashIn: seriesCashIn[i],
          cashOut: seriesCashOut[i],
        ),
    ];

    final List<ExpenseSlice> expenseBreakdown = <ExpenseSlice>[];
    for (final TrialBalanceRow row in <TrialBalanceRow>[
      ...income.costOfSales,
      ...income.expenses,
    ]) {
      if (!row.net.isPositive) continue;
      expenseBreakdown.add(
        ExpenseSlice(
          accountId: row.account.id,
          accountCode: row.account.code,
          accountName: row.account.name,
          amount: row.net,
        ),
      );
    }
    expenseBreakdown.sort(
      (ExpenseSlice a, ExpenseSlice b) =>
          b.amount.amount.compareTo(a.amount.amount),
    );

    // Recent activity lists.
    List<RecentDocumentRow> recentDocuments(DocumentKind kind) {
      final List<RecentDocumentRow> result = <RecentDocumentRow>[];
      for (final Map<String, Object?> row in allDocs) {
        if ((row['kind'] as String?) != kind.code) continue;
        final BusinessDocument document = BusinessDocument.fromMap(
          row,
          lines: const <DocumentLine>[],
        );
        if (!matchesDocumentFilters(row)) continue;
        result.add(
          RecentDocumentRow(
            id: document.id,
            number: document.number,
            contactName: contactNames[document.contactId] ?? document.contactId,
            date: document.date,
            total: document.total ?? zero,
            status: document.status.name,
            kind: kind,
          ),
        );
        if (result.length >= 8) break;
      }
      return result;
    }

    RecentPaymentRow paymentRow(Map<String, Object?> row) {
      final Payment payment = Payment.fromMap(row);
      return RecentPaymentRow(
        id: payment.id,
        kind: payment.kind,
        contactName: contactNames[payment.contactId] ?? payment.contactId,
        methodName: cashNames[payment.cashAccountId] ?? '',
        date: payment.date,
        amount: payment.amount,
        reference: payment.reference,
      );
    }

    final List<RecentPaymentRow> recentPayments = paymentRows
        .where(paymentMatchesBranch)
        .take(8)
        .map(paymentRow)
        .toList(growable: false);
    final List<RecentPaymentRow> recentCustomerPayments = paymentRows
        .where(
          (Map<String, Object?> row) =>
              row['kind'] == PaymentKind.receipt.name &&
              paymentMatchesBranch(row),
        )
        .take(8)
        .map(paymentRow)
        .toList(growable: false);

    final List<RecentJournalRow> recentJournals = <RecentJournalRow>[];
    for (final Map<String, Object?> row in allJournals) {
      final String id = row['id'] as String;
      final List<Map<String, Object?>> lines =
          linesByJournal[id] ?? const <Map<String, Object?>>[];
      final String status = (row['status'] as String?) ?? 'draft';
      final DateTime date =
          _parseDate(row['date']) ?? DateTime.fromMillisecondsSinceEpoch(0);
      if (filter.branchId != null) {
        final String? branchId = row['branch_id'] as String?;
        if (branchId != null && branchId != filter.branchId) continue;
      }
      Money totalDebit = zero;
      Money totalCredit = zero;
      for (final Map<String, Object?> line in lines) {
        totalDebit += moneyFromMap(line, 'debit_base', currency);
        totalCredit += moneyFromMap(line, 'credit_base', currency);
      }
      recentJournals.add(
        RecentJournalRow(
          id: id,
          number: (row['number'] as String?) ?? '',
          description: (row['description'] as String?) ?? '',
          date: date,
          totalDebit: totalDebit,
          totalCredit: totalCredit,
          status: status,
        ),
      );
      if (recentJournals.length >= 8) break;
    }

    // Smart alerts from persisted operational and accounting records.
    final List<DashboardAlert> alerts = <DashboardAlert>[];
    int overdueInvoices = 0;
    Money overdueAmount = zero;
    int upcomingDeadlines = 0;
    Money upcomingAmount = zero;
    int unpaidSupplierBills = 0;
    Money unpaidSupplierAmount = zero;
    int openDocuments = 0;
    for (final Map<String, Object?> row in allDocs) {
      final String status = (row['status'] as String?) ?? '';
      if (status == DocumentStatus.draft.name) openDocuments++;
      if (status == DocumentStatus.confirmed.name) openDocuments++;
      if (!matchesDocumentFilters(row)) continue;
      if (status == DocumentStatus.cancelled.name) continue;
      final String kind = (row['kind'] as String?) ?? '';
      final Money total =
          Money.tryParse(row['total'] as String?, currency) ?? zero;
      final Money paid =
          Money.tryParse(row['amount_paid'] as String?, currency) ?? zero;
      final Money outstanding = total - paid;
      final DateTime? dueDate = _parseDate(row['due_date']);
      if (kind == DocumentKind.salesInvoice.code &&
          status != DocumentStatus.draft.name &&
          outstanding.isPositive &&
          dueDate != null &&
          dueDate.isBefore(today)) {
        overdueInvoices++;
        overdueAmount += outstanding;
      }
      if (kind == DocumentKind.purchaseBill.code &&
          status != DocumentStatus.draft.name &&
          outstanding.isPositive) {
        unpaidSupplierBills++;
        unpaidSupplierAmount += outstanding;
      }
      if ((kind == DocumentKind.salesInvoice.code ||
              kind == DocumentKind.purchaseBill.code) &&
          status != DocumentStatus.draft.name &&
          outstanding.isPositive &&
          dueDate != null &&
          !dueDate.isBefore(today) &&
          !dueDate.isAfter(today.add(const Duration(days: 7)))) {
        upcomingDeadlines++;
        upcomingAmount += outstanding;
      }
    }
    if (overdueInvoices > 0) {
      alerts.add(
        DashboardAlert(
          type: AlertType.overdueInvoices,
          count: overdueInvoices,
          amount: overdueAmount,
        ),
      );
    }
    if (upcomingDeadlines > 0) {
      alerts.add(
        DashboardAlert(
          type: AlertType.upcomingDueDates,
          count: upcomingDeadlines,
          amount: upcomingAmount,
        ),
      );
    }
    if (unpaidSupplierBills > 0) {
      alerts.add(
        DashboardAlert(
          type: AlertType.unpaidSupplierBills,
          count: unpaidSupplierBills,
          amount: unpaidSupplierAmount,
        ),
      );
    }

    final List<Map<String, Object?>> stockRows = await tx.query(
      'stock_balances',
      where: 'organization_id = ?',
      whereArgs: <Object?>[organization.id],
    );
    final List<Map<String, Object?>> productRows = await tx.query(
      'products',
      where: 'organization_id = ?',
      whereArgs: <Object?>[organization.id],
    );
    final Map<String, Product> productsById = <String, Product>{
      for (final Map<String, Object?> row in productRows)
        row['id'] as String: Product.fromMap(row),
    };
    bool stockMatchesFilters(Map<String, Object?> row) {
      final String? warehouseId = row['warehouse_id'] as String?;
      if (filter.warehouseId != null && warehouseId != filter.warehouseId) {
        return false;
      }
      if (filter.branchId != null && warehouseId != null) {
        final String? branch = warehouseBranches[warehouseId];
        if (branch != null && branch != filter.branchId) return false;
      }
      return true;
    }

    final Map<String, Decimal> stockTotals = <String, Decimal>{};
    final Map<String, Decimal> stockValues = <String, Decimal>{};
    final Set<String> negativeProducts = <String>{};
    for (final Map<String, Object?> row in stockRows) {
      if (!stockMatchesFilters(row)) continue;
      final String productId = row['product_id'] as String;
      final Decimal quantity =
          Decimal.tryParse((row['quantity'] as String?) ?? '0') ?? Decimal.zero;
      final Decimal averageCost =
          Decimal.tryParse((row['average_cost'] as String?) ?? '0') ??
          Decimal.zero;
      stockTotals[productId] =
          (stockTotals[productId] ?? Decimal.zero) + quantity;
      stockValues[productId] =
          (stockValues[productId] ?? Decimal.zero) + (quantity * averageCost);
      if (quantity < Decimal.zero) negativeProducts.add(productId);
    }
    int lowStock = 0;
    for (final MapEntry<String, Decimal> entry in stockTotals.entries) {
      final Product? product = productsById[entry.key];
      if (product == null || !product.trackInventory) continue;
      final Decimal reorder =
          Decimal.tryParse(product.reorderLevel) ?? Decimal.fromInt(5);
      if (entry.value >= Decimal.zero && entry.value <= reorder) lowStock++;
    }
    if (negativeProducts.isNotEmpty) {
      alerts.add(
        DashboardAlert(
          type: AlertType.negativeStock,
          count: negativeProducts.length,
        ),
      );
    }
    if (lowStock > 0) {
      alerts.add(DashboardAlert(type: AlertType.lowStock, count: lowStock));
    }

    final List<Map<String, Object?>> lots = await tx.query(
      'stock_lots',
      where: 'organization_id = ?',
      whereArgs: <Object?>[organization.id],
    );
    final DateTime expiryHorizon = today.add(const Duration(days: 30));
    int expiringProducts = 0;
    for (final Map<String, Object?> lot in lots) {
      final Decimal remaining =
          Decimal.tryParse((lot['quantity_remaining'] as String?) ?? '0') ??
          Decimal.zero;
      if (remaining <= Decimal.zero) continue;
      final DateTime? expiry = _parseDate(lot['expiry_date']);
      if (expiry == null) continue;
      final DateTime day = dateOnly(expiry);
      if (!day.isAfter(expiryHorizon)) expiringProducts++;
    }
    if (expiringProducts > 0) {
      alerts.add(
        DashboardAlert(
          type: AlertType.expiringProducts,
          count: expiringProducts,
        ),
      );
    }

    int pendingJournals = 0;
    int unbalancedJournals = 0;
    for (final Map<String, Object?> row in allJournals) {
      final String status = (row['status'] as String?) ?? 'draft';
      if (status == JournalStatus.draft.name ||
          status == JournalStatus.approved.name) {
        pendingJournals++;
      } else if (status == JournalStatus.posted.name) {
        final List<Map<String, Object?>> lines =
            linesByJournal[row['id'] as String] ??
            const <Map<String, Object?>>[];
        Money debit = zero;
        Money credit = zero;
        for (final Map<String, Object?> line in lines) {
          debit += moneyFromMap(line, 'debit_base', currency);
          credit += moneyFromMap(line, 'credit_base', currency);
        }
        if (debit != credit) unbalancedJournals++;
      }
    }
    if (pendingJournals > 0) {
      alerts.add(
        DashboardAlert(type: AlertType.pendingJournals, count: pendingJournals),
      );
    }
    if (unbalancedJournals > 0) {
      alerts.add(
        DashboardAlert(
          type: AlertType.unbalancedJournals,
          count: unbalancedJournals,
        ),
      );
    }

    final List<Map<String, Object?>> reconciliations = await tx.query(
      'bank_reconciliations',
      where: 'organization_id = ?',
      whereArgs: <Object?>[organization.id],
    );
    final int unreconciledBank = reconciliations
        .where((Map<String, Object?> row) => row['status'] != 'completed')
        .length;
    if (unreconciledBank > 0) {
      alerts.add(
        DashboardAlert(
          type: AlertType.unreconciledBank,
          count: unreconciledBank,
        ),
      );
    }

    final DateTime closingHorizon = today.add(const Duration(days: 15));
    int closingPeriods = 0;
    for (final Map<String, Object?> period in periods) {
      if ((period['status'] as String?) != PeriodStatus.open.name) continue;
      final DateTime? endDate = _parseDate(period['end_date']);
      if (endDate == null) continue;
      if (!endDate.isAfter(closingHorizon)) closingPeriods++;
    }
    if (closingPeriods > 0) {
      alerts.add(
        DashboardAlert(
          type: AlertType.periodClosingReminder,
          count: closingPeriods,
        ),
      );
    }

    final int postedJournals = allJournals
        .where(
          (Map<String, Object?> row) =>
              (row['status'] as String?) == JournalStatus.posted.name,
        )
        .length;

    // Inventory valuation and low-stock detail cards.
    final List<InventoryValuationRow> inventoryValuation =
        <InventoryValuationRow>[];
    final List<LowStockItem> lowStockItems = <LowStockItem>[];
    for (final MapEntry<String, Decimal> entry in stockTotals.entries) {
      final Product? product = productsById[entry.key];
      if (product == null || !product.trackInventory) continue;
      final Decimal quantity = entry.value;
      final Decimal totalValue = stockValues[entry.key] ?? Decimal.zero;
      final Decimal unitCost = quantity == Decimal.zero
          ? Decimal.zero
          : divideDecimal(totalValue, quantity, scale: 4);
      inventoryValuation.add(
        InventoryValuationRow(
          productId: product.id,
          sku: product.sku,
          name: product.name,
          quantity: quantity,
          unitCost: Money.fromDecimal(unitCost, currency),
          value: Money.fromDecimal(totalValue, currency),
        ),
      );
      final Decimal reorder =
          Decimal.tryParse(product.reorderLevel) ?? Decimal.fromInt(5);
      if (quantity <= reorder) {
        lowStockItems.add(
          LowStockItem(
            productId: product.id,
            sku: product.sku,
            name: product.name,
            quantity: quantity,
            reorderLevel: reorder,
          ),
        );
      }
    }
    inventoryValuation.sort(
      (InventoryValuationRow a, InventoryValuationRow b) =>
          b.value.amount.compareTo(a.value.amount),
    );
    lowStockItems.sort(
      (LowStockItem a, LowStockItem b) => a.quantity.compareTo(b.quantity),
    );

    // Combined recent document stream across all kinds.
    DocumentKind? documentKindOf(String code) {
      for (final DocumentKind kind in DocumentKind.values) {
        if (kind.code == code) return kind;
      }
      return null;
    }

    final List<RecentDocumentRow> recentTransactions = <RecentDocumentRow>[];
    for (final Map<String, Object?> row in allDocs) {
      if (!matchesDocumentFilters(row)) continue;
      final DocumentKind? kind = documentKindOf((row['kind'] as String?) ?? '');
      if (kind == null) continue;
      final BusinessDocument document = BusinessDocument.fromMap(
        row,
        lines: const <DocumentLine>[],
      );
      recentTransactions.add(
        RecentDocumentRow(
          id: document.id,
          number: document.number,
          contactName: contactNames[document.contactId] ?? document.contactId,
          date: document.date,
          total: document.total ?? zero,
          status: document.status.name,
          kind: kind,
        ),
      );
      if (recentTransactions.length >= 10) break;
    }

    // Top-selling products and best customers from posted sales documents.
    final List<Map<String, Object?>> docLineRows = await tx.query(
      'document_lines',
    );
    final Map<String, List<Map<String, Object?>>> linesByDocument =
        <String, List<Map<String, Object?>>>{};
    for (final Map<String, Object?> line in docLineRows) {
      final String? documentId = line['document_id'] as String?;
      if (documentId == null) continue;
      linesByDocument
          .putIfAbsent(documentId, () => <Map<String, Object?>>[])
          .add(line);
    }
    final Map<String, Decimal> soldQtyByProduct = <String, Decimal>{};
    final Map<String, Money> salesByProduct = <String, Money>{};
    final Map<String, String> productDescription = <String, String>{};
    final Map<String, int> invoiceCountByContact = <String, int>{};
    final Map<String, Money> salesByContact = <String, Money>{};
    for (final Map<String, Object?> row in allDocs) {
      if (!matchesDocumentFilters(row)) continue;
      final String status = (row['status'] as String?) ?? '';
      if (status == DocumentStatus.draft.name ||
          status == DocumentStatus.cancelled.name) {
        continue;
      }
      final String kind = (row['kind'] as String?) ?? '';
      final bool isSale = kind == DocumentKind.salesInvoice.code;
      final bool isReturn = kind == DocumentKind.creditNote.code;
      if (!isSale && !isReturn) continue;
      final DateTime? date = _parseDate(row['date']);
      if (date == null) continue;
      if (date.isBefore(period.from) || date.isAfter(period.to)) continue;
      final String contactId = row['contact_id'] as String;
      final Money total =
          Money.tryParse(row['total'] as String?, currency) ?? zero;
      final String documentId = row['id'] as String;
      if (isSale) {
        invoiceCountByContact[contactId] =
            (invoiceCountByContact[contactId] ?? 0) + 1;
        salesByContact[contactId] = (salesByContact[contactId] ?? zero) + total;
      } else {
        salesByContact[contactId] = (salesByContact[contactId] ?? zero) - total;
      }
      for (final Map<String, Object?> line
          in linesByDocument[documentId] ?? const <Map<String, Object?>>[]) {
        final String? productId = line['product_id'] as String?;
        if (productId == null) continue;
        final Decimal qty =
            Decimal.tryParse((line['quantity'] as String?) ?? '0') ??
            Decimal.zero;
        final Money unitPrice =
            Money.tryParse(line['unit_price'] as String?, currency) ?? zero;
        final Money lineTotal =
            Money.tryParse(line['line_total'] as String?, currency) ??
            (unitPrice * qty);
        final int sign = isReturn ? -1 : 1;
        soldQtyByProduct[productId] =
            (soldQtyByProduct[productId] ?? Decimal.zero) +
            (qty * Decimal.fromInt(sign));
        salesByProduct[productId] =
            (salesByProduct[productId] ?? zero) +
            (lineTotal * Decimal.fromInt(sign));
        productDescription.putIfAbsent(
          productId,
          () => (line['description'] as String?) ?? '',
        );
      }
    }
    final List<ProductSalesRow> topSellingProducts = <ProductSalesRow>[];
    for (final MapEntry<String, Decimal> entry in soldQtyByProduct.entries) {
      final Product? product = productsById[entry.key];
      topSellingProducts.add(
        ProductSalesRow(
          productId: entry.key,
          sku: product?.sku ?? '',
          name:
              product?.name ??
              (productDescription[entry.key]?.isNotEmpty ?? false
                  ? productDescription[entry.key]!
                  : entry.key),
          quantity: entry.value,
          sales: salesByProduct[entry.key] ?? zero,
        ),
      );
    }
    topSellingProducts.sort(
      (ProductSalesRow a, ProductSalesRow b) =>
          b.sales.amount.compareTo(a.sales.amount),
    );
    final List<CustomerSalesRow> bestCustomers = <CustomerSalesRow>[];
    for (final MapEntry<String, Money> entry in salesByContact.entries) {
      bestCustomers.add(
        CustomerSalesRow(
          contactId: entry.key,
          name: contactNames[entry.key] ?? entry.key,
          invoices: invoiceCountByContact[entry.key] ?? 0,
          total: entry.value,
        ),
      );
    }
    bestCustomers.sort(
      (CustomerSalesRow a, CustomerSalesRow b) =>
          b.total.amount.compareTo(a.total.amount),
    );

    // Monthly and yearly comparison series computed from posted journals.
    List<ChartBucket> comparisonBuckets({
      required int count,
      required bool yearly,
    }) {
      final DateTime anchor = period.to;
      final List<ChartBucket> result = <ChartBucket>[];
      for (int offset = count - 1; offset >= 0; offset--) {
        if (yearly) {
          final int year = anchor.year - offset;
          result.add(
            ChartBucket(
              start: DateTime(year, 1, 1),
              end: DateTime(year, 12, 31),
              label: '$year',
            ),
          );
        } else {
          final DateTime start = DateTime(
            anchor.year,
            anchor.month - offset,
            1,
          );
          final DateTime end = DateTime(start.year, start.month + 1, 0);
          result.add(
            ChartBucket(
              start: start,
              end: end,
              label: '${start.year}-${start.month.toString().padLeft(2, '0')}',
            ),
          );
        }
      }
      return result;
    }

    Future<List<ComparisonRow>> buildComparisons(
      List<ChartBucket> buckets,
    ) async {
      if (buckets.isEmpty) return const <ComparisonRow>[];
      final int bucketCount = buckets.length;
      final List<Money> rev = List<Money>.filled(bucketCount, zero);
      final List<Money> exp = List<Money>.filled(bucketCount, zero);
      final List<Money> sal = List<Money>.filled(bucketCount, zero);
      final List<Money> pur = List<Money>.filled(bucketCount, zero);
      int bucketIndex(DateTime date) {
        final DateTime day = dateOnly(date);
        for (int i = 0; i < buckets.length; i++) {
          if (!day.isBefore(buckets[i].start) && !day.isAfter(buckets[i].end)) {
            return i;
          }
        }
        return -1;
      }

      final List<PostedLine> lines = await _statements.postedLines(
        tx,
        ReportFilter(
          fromDate: buckets.first.start,
          toDate: buckets.last.end,
          branchId: filter.branchId,
          currency: currency,
        ),
        organization.id,
      );
      final List<Account> accounts = await _statements.accounts(
        tx,
        organization.id,
      );
      final Map<String, Account> accountById = <String, Account>{
        for (final Account account in accounts) account.id: account,
      };
      for (final PostedLine line in lines) {
        final int index = bucketIndex(line.date);
        if (index < 0) continue;
        final Account? account = accountById[line.accountId];
        if (account == null) continue;
        if (account.type == AccountType.revenue) {
          final Money movement = line.credit - line.debit;
          rev[index] += movement;
          if (account.subType != 'other') sal[index] += movement;
        } else if (account.type == AccountType.cogs ||
            account.type == AccountType.expense) {
          exp[index] += line.debit - line.credit;
        }
      }
      for (final Map<String, Object?> row in allDocs) {
        if (!matchesDocumentFilters(row)) continue;
        final String kind = (row['kind'] as String?) ?? '';
        if (kind != DocumentKind.purchaseBill.code &&
            kind != DocumentKind.debitNote.code) {
          continue;
        }
        final String status = (row['status'] as String?) ?? '';
        if (status == DocumentStatus.draft.name ||
            status == DocumentStatus.cancelled.name) {
          continue;
        }
        final DateTime? date = _parseDate(row['date']);
        if (date == null) continue;
        final int index = bucketIndex(date);
        if (index < 0) continue;
        final Money subtotal =
            Money.tryParse(row['subtotal'] as String?, currency) ?? zero;
        if (kind == DocumentKind.purchaseBill.code) {
          pur[index] += subtotal;
        } else {
          pur[index] -= subtotal;
        }
      }
      return <ComparisonRow>[
        for (int i = 0; i < bucketCount; i++)
          ComparisonRow(
            label: buckets[i].label,
            start: buckets[i].start,
            end: buckets[i].end,
            revenue: rev[i],
            expenses: exp[i],
            netProfit: rev[i] - exp[i],
            sales: sal[i],
            purchases: pur[i],
          ),
      ];
    }

    final List<ComparisonRow> monthlyComparison = await buildComparisons(
      comparisonBuckets(count: 6, yearly: false),
    );
    final List<ComparisonRow> yearlyComparison = await buildComparisons(
      comparisonBuckets(count: 3, yearly: true),
    );

    return DashboardSnapshot(
      organization: organization,
      filter: filter,
      from: period.from,
      to: period.to,
      previousFrom: previous.from,
      previousTo: previous.to,
      currency: currency,
      kpis: kpis,
      chartPoints: chartPoints,
      expenseBreakdown: expenseBreakdown,
      recentSales: recentDocuments(DocumentKind.salesInvoice),
      recentPurchases: recentDocuments(DocumentKind.purchaseBill),
      recentPayments: recentPayments,
      recentCustomerPayments: recentCustomerPayments,
      recentJournals: recentJournals,
      insights: insights,
      alerts: alerts,
      postedJournals: postedJournals,
      openDocuments: openDocuments,
      inventoryValuation: inventoryValuation,
      lowStockItems: lowStockItems,
      recentTransactions: recentTransactions,
      topSellingProducts: topSellingProducts,
      bestCustomers: bestCustomers,
      monthlyComparison: monthlyComparison,
      yearlyComparison: yearlyComparison,
    );
  }

  /// Searches persisted operational and accounting records for the global
  /// header search. Results carry the target route for instant navigation.
  Future<List<DashboardSearchResult>> search(
    StorageExecutor tx, {
    required Organization organization,
    required String query,
  }) async {
    final String needle = query.trim().toLowerCase();
    if (needle.length < 2) return const <DashboardSearchResult>[];
    final String currency = organization.functionalCurrency;
    final List<DashboardSearchResult> results = <DashboardSearchResult>[];

    final List<Map<String, Object?>> contacts = await tx.query(
      'contacts',
      where: 'organization_id = ?',
      whereArgs: <Object?>[organization.id],
      orderBy: 'name ASC',
    );
    final Map<String, String> contactNames = <String, String>{
      for (final Map<String, Object?> row in contacts)
        row['id'] as String: (row['name'] as String?) ?? '',
    };
    for (final Map<String, Object?> row in contacts) {
      final Contact contact = Contact.fromMap(row);
      final String haystack =
          '${contact.name} ${contact.code} ${contact.phone} ${contact.email}'
              .toLowerCase();
      if (!haystack.contains(needle)) continue;
      results.add(
        DashboardSearchResult(
          kind: DashboardSearchKind.contact,
          id: contact.id,
          title: contact.name,
          subtitle: contact.code.isEmpty ? contact.kind.name : contact.code,
          route:
              '/${contact.kind == ContactKind.customer ? 'customers' : 'suppliers'}',
        ),
      );
    }

    final List<Map<String, Object?>> documents = await tx.query(
      'documents',
      where: 'organization_id = ?',
      whereArgs: <Object?>[organization.id],
      orderBy: 'date DESC, number DESC',
    );
    for (final Map<String, Object?> row in documents) {
      final BusinessDocument document = BusinessDocument.fromMap(
        row,
        lines: const <DocumentLine>[],
      );
      final String contact = contactNames[document.contactId] ?? '';
      final String haystack = '${document.number} $contact ${document.notes}'
          .toLowerCase();
      if (!haystack.contains(needle)) continue;
      final bool sales = document.kind.isSales;
      results.add(
        DashboardSearchResult(
          kind: DashboardSearchKind.document,
          id: document.id,
          title: '${document.number} · $contact',
          subtitle:
              '${(document.total ?? Money.zero(currency)).format(locale: 'en')} · ${document.status.name}',
          route: sales ? '/sales' : '/purchases',
        ),
      );
    }

    final List<Map<String, Object?>> products = await tx.query(
      'products',
      where: 'organization_id = ?',
      whereArgs: <Object?>[organization.id],
      orderBy: 'name ASC',
    );
    for (final Map<String, Object?> row in products) {
      final Product product = Product.fromMap(row);
      final String haystack =
          '${product.sku} ${product.name} ${product.barcode}'.toLowerCase();
      if (!haystack.contains(needle)) continue;
      results.add(
        DashboardSearchResult(
          kind: DashboardSearchKind.product,
          id: product.id,
          title: product.name,
          subtitle: product.sku,
          route: '/inventory',
        ),
      );
    }

    final List<Account> accounts = await _statements.accounts(
      tx,
      organization.id,
    );
    for (final Account account in accounts) {
      if (!account.isPostable) continue;
      final String haystack = '${account.code} ${account.name}'.toLowerCase();
      if (!haystack.contains(needle)) continue;
      results.add(
        DashboardSearchResult(
          kind: DashboardSearchKind.account,
          id: account.id,
          title: '${account.code} · ${account.name}',
          subtitle: account.type.name,
          route: '/accounts',
        ),
      );
    }

    final List<Map<String, Object?>> journals = await tx.query(
      'journal_entries',
      where: 'organization_id = ?',
      whereArgs: <Object?>[organization.id],
      orderBy: 'date DESC, number DESC',
    );
    for (final Map<String, Object?> row in journals) {
      final String number = (row['number'] as String?) ?? '';
      final String description = (row['description'] as String?) ?? '';
      final String haystack = '$number $description'.toLowerCase();
      if (!haystack.contains(needle)) continue;
      results.add(
        DashboardSearchResult(
          kind: DashboardSearchKind.journal,
          id: row['id'] as String,
          title: '$number · $description',
          subtitle: (row['status'] as String?) ?? '',
          route: '/journal',
        ),
      );
    }

    return results.take(30).toList(growable: false);
  }

  static KpiMetric _metric(
    KpiId id,
    Money current,
    Money previous, {
    required bool positiveIsGood,
  }) {
    Decimal? changePercent;
    if (!previous.isZero) {
      final Decimal delta = current.amount - previous.amount;
      changePercent =
          divideDecimal(delta, previous.amount.abs(), scale: 2) *
          Decimal.fromInt(100);
    }
    return KpiMetric(
      id: id,
      current: current,
      previous: previous,
      changePercent: changePercent,
      positiveIsGood: positiveIsGood,
    );
  }

  static bool _matchesBranch(Map<String, Object?> row, String? branchId) {
    if (branchId == null) return true;
    return (row['branch_id'] as String?) == branchId;
  }

  static DateTime? _parseDate(Object? value) {
    if (value is! String || value.trim().isEmpty) return null;
    try {
      final DateTime parsed = DateTime.parse(value);
      return dateOnly(parsed);
    } on FormatException {
      return null;
    }
  }
}

class ChartBucket {
  const ChartBucket({
    required this.start,
    required this.end,
    required this.label,
  });

  final DateTime start;
  final DateTime end;
  final String label;
}
