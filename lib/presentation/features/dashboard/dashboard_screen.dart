// ignore_for_file: deprecated_member_use
import 'package:decimal/decimal.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:muss/core/l10n/app_localizations.dart';
import 'package:muss/core/errors/failures.dart';
import 'package:muss/core/money/money.dart';
import 'package:muss/core/security/password_hasher.dart';
import 'package:muss/core/storage/storage.dart';
import 'package:muss/core/theme/app_theme.dart';
import 'package:muss/domain/accounting/chart_of_accounts.dart';
import 'package:muss/domain/accounting/financial_statements.dart';
import 'package:muss/domain/entities/accounting.dart';
import 'package:muss/domain/entities/commerce.dart';
import 'package:muss/domain/entities/organization.dart';
import 'package:muss/presentation/providers/app_providers.dart';
import 'package:muss/presentation/widgets/ui_kit.dart';

class DashboardData {
  const DashboardData({
    required this.organization,
    required this.revenue,
    required this.expenses,
    required this.netIncome,
    required this.totalAssets,
    required this.cashBalance,
    required this.receivables,
    required this.payables,
    required this.inventoryValue,
    required this.postedJournals,
    required this.openDocuments,
    required this.monthlyRevenue,
    required this.balanced,
  });

  final Organization? organization;
  final Money revenue;
  final Money expenses;
  final Money netIncome;
  final Money totalAssets;
  final Money cashBalance;
  final Money receivables;
  final Money payables;
  final Money inventoryValue;
  final int postedJournals;
  final int openDocuments;
  final List<Money> monthlyRevenue;
  final bool balanced;
}

final dashboardDataProvider = FutureProvider<DashboardData>((ref) async {
  final Storage storage = await ref.watch(storageProvider.future);
  final Organization? org = await ref.watch(activeOrganizationProvider.future);
  final FinancialStatementService statements = ref.watch(statementsProvider);
  if (org == null) {
    final Money zero = Money.zero('SAR');
    return DashboardData(
      organization: null,
      revenue: zero,
      expenses: zero,
      netIncome: zero,
      totalAssets: zero,
      cashBalance: zero,
      receivables: zero,
      payables: zero,
      inventoryValue: zero,
      postedJournals: 0,
      openDocuments: 0,
      monthlyRevenue: const <Money>[],
      balanced: true,
    );
  }
  final String currency = org.functionalCurrency;
  final Money zero = Money.zero(currency);
  final ReportFilter filter = ReportFilter(currency: currency);
  final TrialBalance tb = await statements.trialBalance(
    storage,
    org.id,
    filter,
  );
  final IncomeStatement income = await statements.incomeStatement(
    storage,
    org.id,
    filter,
  );
  final BalanceSheet balance = await statements.balanceSheet(
    storage,
    org.id,
    filter,
  );

  Money sumByAccount(String code, {bool debitNormal = true}) {
    final String id = StandardChartOfAccounts.idFor(org.id, code);
    for (final TrialBalanceRow row in tb.rows) {
      if (row.account.id == id) {
        return debitNormal ? row.debit - row.credit : row.credit - row.debit;
      }
    }
    return zero;
  }

  final List<Map<String, Object?>> cashRows = await storage.query(
    'cash_accounts',
    where: 'organization_id = ?',
    whereArgs: <Object?>[org.id],
  );
  Money cashBalance = zero;
  for (final Map<String, Object?> cash in cashRows) {
    cashBalance += sumByAccount(cash['account_id'] as String);
  }

  final List<Map<String, Object?>> stockRows = await storage.query(
    'stock_balances',
    where: 'organization_id = ?',
    whereArgs: <Object?>[org.id],
  );
  Money inventoryValue = zero;
  for (final Map<String, Object?> stock in stockRows) {
    final Decimal qty =
        Decimal.tryParse((stock['quantity'] as String?) ?? '0') ?? Decimal.zero;
    inventoryValue += moneyFromMap(stock, 'average_cost', currency) * qty;
  }

  final List<Map<String, Object?>> journalRows = await storage.query(
    'journal_entries',
    where: 'organization_id = ? AND status = ?',
    whereArgs: <Object?>[org.id, JournalStatus.posted.name],
  );
  final List<Map<String, Object?>> docRows = await storage.query(
    'documents',
    where: 'organization_id = ? AND status IN (?, ?)',
    whereArgs: <Object?>[
      org.id,
      DocumentStatus.draft.name,
      DocumentStatus.confirmed.name,
    ],
  );

  // Monthly revenue from posted journal lines belonging to revenue accounts.
  final List<String> revenueIds = tb.rows
      .where((TrialBalanceRow r) => r.account.type == AccountType.revenue)
      .map((TrialBalanceRow r) => r.account.id)
      .toList();
  final List<Money> monthly = <Money>[for (int i = 0; i < 6; i++) zero];
  if (revenueIds.isNotEmpty) {
    final DateTime now = DateTime.now();
    final List<MonthlyAmount> projected = await statements
        .monthlyRevenueByAccount(
          storage,
          org.id,
          revenueIds,
          currency,
          months: 6,
          ending: DateTime(now.year, now.month + 1, 0),
        );
    for (int i = 0; i < projected.length && i < monthly.length; i++) {
      monthly[i] = projected[i].amount;
    }
  }

  return DashboardData(
    organization: org,
    revenue: income.totalRevenue,
    expenses: income.totalExpenses,
    netIncome: income.netIncome,
    totalAssets: balance.totalAssets,
    cashBalance: cashBalance,
    receivables: sumByAccount(StandardChartOfAccounts.accountsReceivable),
    payables: sumByAccount(
      StandardChartOfAccounts.accountsPayable,
      debitNormal: false,
    ),
    inventoryValue: inventoryValue,
    postedJournals: journalRows.length,
    openDocuments: docRows.length,
    monthlyRevenue: monthly,
    balanced: tb.isBalanced,
  );
});

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppStrings s = AppLocalizations.of(context);
    final String locale =
        AppLocalizations.isArabic(Localizations.localeOf(context))
        ? 'ar'
        : 'en';
    final AsyncValue<DashboardData> data = ref.watch(dashboardDataProvider);
    return AsyncView<DashboardData>(
      value: data,
      onRetry: () => ref.invalidate(dashboardDataProvider),
      builder: (BuildContext context, DashboardData d) {
        if (d.organization == null) {
          return Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 520),
                child: SectionCard(
                  title: s.initialSetup,
                  subtitle: s.appName,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      Text(s.initialSetupHint),
                      const SizedBox(height: 20),
                      FilledButton.icon(
                        onPressed: () => _showCreateOrganization(context, ref),
                        icon: const Icon(Icons.add_business_outlined),
                        label: Text(s.createOrganization),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        }
        final bool empty = d.postedJournals == 0 && d.openDocuments == 0;
        return ListView(
          padding: const EdgeInsets.all(18),
          children: <Widget>[
            Wrap(
              spacing: 12,
              runSpacing: 12,
              children: <Widget>[
                _chip(
                  Icons.storefront_outlined,
                  d.organization!.name,
                  s.organization,
                ),
                _chip(
                  Icons.payments_outlined,
                  d.organization!.functionalCurrency,
                  s.currency,
                ),
                _chip(
                  d.balanced
                      ? Icons.check_circle_outline
                      : Icons.warning_amber_outlined,
                  d.balanced ? s.balanced : s.unbalanced,
                  s.trialBalance,
                  color: d.balanced ? AppColors.success : AppColors.danger,
                ),
                _chip(Icons.cloud_off_outlined, s.offlineReady, s.cloudSync),
              ],
            ),
            const SizedBox(height: 18),
            responsiveGrid(
              context: context,
              children: <Widget>[
                MetricCard(
                  label: s.totalRevenue,
                  value: d.revenue.format(locale: locale),
                  icon: Icons.trending_up,
                  color: AppColors.teal,
                ),
                MetricCard(
                  label: s.netIncome,
                  value: d.netIncome.format(locale: locale),
                  icon: Icons.account_balance_outlined,
                  color: d.netIncome.isNegative
                      ? AppColors.danger
                      : AppColors.success,
                ),
                MetricCard(
                  label: s.cashBalance,
                  value: d.cashBalance.format(locale: locale),
                  icon: Icons.account_balance_wallet_outlined,
                ),
                MetricCard(
                  label: s.totalAssets,
                  value: d.totalAssets.format(locale: locale),
                  icon: Icons.business_outlined,
                ),
                MetricCard(
                  label: s.receivables,
                  value: d.receivables.format(locale: locale),
                  icon: Icons.call_received_outlined,
                  color: AppColors.amber,
                ),
                MetricCard(
                  label: s.payables,
                  value: d.payables.format(locale: locale),
                  icon: Icons.call_made_outlined,
                  color: AppColors.danger,
                ),
                MetricCard(
                  label: s.inventoryValue,
                  value: d.inventoryValue.format(locale: locale),
                  icon: Icons.inventory_2_outlined,
                ),
                MetricCard(
                  label: s.postedJournals,
                  value: d.postedJournals.toString(),
                  icon: Icons.book_outlined,
                ),
              ],
            ),
            const SizedBox(height: 18),
            if (empty)
              SectionCard(
                title: s.overview,
                child: EmptyState(title: s.noDataYet, message: s.noDataHint),
              )
            else ...<Widget>[
              SectionCard(
                title: s.totalRevenue,
                subtitle: s.overview,
                child: SizedBox(
                  height: 180,
                  child: _RevenueChart(values: d.monthlyRevenue),
                ),
              ),
              const SizedBox(height: 18),
              SectionCard(
                title: s.incomeStatement,
                child: Column(
                  children: <Widget>[
                    _SummaryRow(
                      label: s.totalRevenue,
                      amount: d.revenue,
                      locale: locale,
                    ),
                    _SummaryRow(
                      label: s.totalExpenses,
                      amount: d.expenses,
                      locale: locale,
                    ),
                    const Divider(),
                    _SummaryRow(
                      label: s.netIncome,
                      amount: d.netIncome,
                      locale: locale,
                      bold: true,
                    ),
                  ],
                ),
              ),
            ],
          ],
        );
      },
    );
  }

  static Widget _chip(
    IconData icon,
    String label,
    String caption, {
    Color? color,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: color == null
            ? Colors.white.withValues(alpha: 0.9)
            : color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(icon, size: 17, color: color ?? AppColors.navyLight),
          const SizedBox(width: 7),
          Flexible(
            child: Text.rich(
              TextSpan(
                children: <InlineSpan>[
                  TextSpan(
                    text: label,
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 13,
                    ),
                  ),
                  TextSpan(
                    text: '  $caption',
                    style: const TextStyle(fontSize: 11, color: Colors.grey),
                  ),
                ],
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }

  static Future<void> _showCreateOrganization(
    BuildContext context,
    WidgetRef ref,
  ) async {
    final AppStrings s = AppLocalizations.of(context);
    final TextEditingController nameController = TextEditingController();
    final TextEditingController adminNameController = TextEditingController(
      text: 'Administrator',
    );
    final TextEditingController emailController = TextEditingController(
      text: 'admin@muss.local',
    );
    final TextEditingController passwordController = TextEditingController();
    const List<String> currencies = <String>[
      'SAR',
      'USD',
      'AED',
      'EUR',
      'GBP',
      'KWD',
    ];
    String baseCurrency = 'SAR';
    final int year = DateTime.now().year;
    final bool created =
        await showDialog<bool>(
          context: context,
          builder: (BuildContext dialogContext) => StatefulBuilder(
            builder: (BuildContext dialogContext, StateSetter setDialogState) =>
                AlertDialog(
                  title: Text(s.createOrganization),
                  content: SizedBox(
                    width: 440,
                    child: SingleChildScrollView(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          TextField(
                            controller: nameController,
                            decoration: InputDecoration(labelText: s.name),
                            autofocus: true,
                          ),
                          const SizedBox(height: 10),
                          DropdownButtonFormField<String>(
                            initialValue: baseCurrency,
                            decoration: InputDecoration(
                              labelText: s.baseCurrency,
                            ),
                            items: currencies
                                .map(
                                  (String c) => DropdownMenuItem<String>(
                                    value: c,
                                    child: Text(c),
                                  ),
                                )
                                .toList(),
                            onChanged: (String? v) => setDialogState(
                              () => baseCurrency = v ?? baseCurrency,
                            ),
                          ),
                          const SizedBox(height: 10),
                          TextField(
                            controller: adminNameController,
                            decoration: InputDecoration(
                              labelText: s.adminName,
                            ),
                          ),
                          const SizedBox(height: 10),
                          TextField(
                            controller: emailController,
                            decoration: InputDecoration(labelText: s.email),
                            keyboardType: TextInputType.emailAddress,
                          ),
                          const SizedBox(height: 10),
                          TextField(
                            controller: passwordController,
                            decoration: InputDecoration(
                              labelText: s.password,
                            ),
                            obscureText: true,
                          ),
                        ],
                      ),
                    ),
                  ),
                  actions: <Widget>[
                    TextButton(
                      onPressed: () => Navigator.of(dialogContext).pop(false),
                      child: Text(s.cancel),
                    ),
                    FilledButton(
                      onPressed: () => Navigator.of(dialogContext).pop(true),
                      child: Text(s.create),
                    ),
                  ],
                ),
          ),
        ) ??
        false;
    if (!created || !context.mounted) return;
    if (nameController.text.trim().isEmpty ||
        emailController.text.trim().isEmpty ||
        passwordController.text.length < 6) {
      showFailure(
        context,
        const ValidationFailure(
          'Organization name, email and a password of at least 6 characters are required',
        ),
      );
      return;
    }
    try {
      final Storage storage = await ref.read(storageProvider.future);
      final String email = emailController.text.trim().toLowerCase();
      final Organization created = await ref
          .read(setupServiceProvider)
          .createOrganization(
            storage,
            name: nameController.text.trim(),
            baseCurrency: baseCurrency,
            adminEmail: email,
            adminDisplayName: adminNameController.text.trim().isEmpty
                ? 'Administrator'
                : adminNameController.text.trim(),
            passwordHash: PasswordHasher.hash(passwordController.text),
            fiscalYear: year,
          );
      final List<Map<String, Object?>> users = await storage.query(
        'users',
        where: 'organization_id = ? AND email = ?',
        whereArgs: <Object?>[created.id, email],
        limit: 1,
      );
      if (users.isNotEmpty) {
        final AppUser admin = AppUser.fromMap(users.first);
        await ref.read(localAuthServiceProvider).persistSession(admin.id);
        ref.read(currentUserProvider.notifier).setUser(admin);
      }
      if (context.mounted) {
        ref.invalidate(organizationsProvider);
        ref.invalidate(activeOrganizationProvider);
        ref.invalidate(dashboardDataProvider);
        ref.invalidate(authGateProvider);
      }
    } catch (error) {
      if (context.mounted) showFailure(context, error);
    }
  }
}

class _SummaryRow extends StatelessWidget {
  const _SummaryRow({
    required this.label,
    required this.amount,
    required this.locale,
    this.bold = false,
  });

  final String label;
  final Money amount;
  final String locale;
  final bool bold;

  @override
  Widget build(BuildContext context) {
    final TextStyle? style = bold
        ? Theme.of(context).textTheme.titleMedium
              ?.copyWith(fontWeight: FontWeight.w700)
        : Theme.of(context).textTheme.bodyMedium;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: <Widget>[
          Expanded(child: Text(label, style: style)),
          Text(amount.format(locale: locale), style: style),
        ],
      ),
    );
  }
}

class _RevenueChart extends StatelessWidget {
  const _RevenueChart({required this.values});

  final List<Money> values;

  @override
  Widget build(BuildContext context) {
    final double maxY = values.fold<double>(
      1,
      (double prev, Money m) =>
          prev < m.amount.toDouble() ? m.amount.toDouble() : prev,
    );
    final Color color = Theme.of(context).colorScheme.primary;
    return BarChart(
      BarChartData(
        maxY: maxY * 1.15,
        borderData: FlBorderData(show: false),
        gridData: const FlGridData(show: true, drawVerticalLine: false),
        titlesData: const FlTitlesData(
          topTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
          rightTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
          leftTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
        ),
        barGroups: <BarChartGroupData>[
          for (int i = 0; i < values.length; i++)
            BarChartGroupData(
              x: i,
              barRods: <BarChartRodData>[
                BarChartRodData(
                  toY: values[i].amount.toDouble(),
                  color: color,
                  width: 22,
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(6),
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }
}
