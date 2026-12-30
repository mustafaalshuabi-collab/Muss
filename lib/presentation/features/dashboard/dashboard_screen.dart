// ignore_for_file: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:muss/core/errors/failures.dart';
import 'package:muss/core/l10n/app_localizations.dart';
import 'package:muss/core/money/money.dart';
import 'package:muss/core/security/password_hasher.dart';
import 'package:muss/core/storage/storage.dart';
import 'package:muss/core/theme/app_theme.dart';
import 'package:muss/domain/dashboard/dashboard_service.dart';
import 'package:muss/domain/entities/accounting.dart';
import 'package:muss/domain/entities/commerce.dart';
import 'package:muss/domain/entities/organization.dart';
import 'package:muss/presentation/features/dashboard/dashboard_charts.dart';
import 'package:muss/presentation/features/dashboard/dashboard_widgets.dart';
import 'package:muss/presentation/features/dashboard/dashboard_workflows.dart';
import 'package:muss/presentation/features/reports/report_catalog.dart';
import 'package:muss/presentation/features/reports/report_usage.dart';
import 'package:muss/presentation/providers/app_providers.dart';
import 'package:muss/presentation/router/app_router.dart';
import 'package:muss/presentation/widgets/ui_kit.dart';
import 'package:shared_preferences/shared_preferences.dart';

String _isoDate(DateTime date) =>
    '${date.year.toString().padLeft(4, '0')}-'
    '${date.month.toString().padLeft(2, '0')}-'
    '${date.day.toString().padLeft(2, '0')}';

void _openReport(
  BuildContext context,
  DashboardSnapshot snapshot,
  String reportId, {
  bool includeDates = true,
}) {
  final Map<String, String> params = <String, String>{'report': reportId};
  if (includeDates) {
    params['from'] = _isoDate(snapshot.from);
    params['to'] = _isoDate(snapshot.to);
  }
  if (snapshot.filter.branchId != null) {
    params['branch'] = snapshot.filter.branchId!;
  }
  context.go(Uri(path: AppRoutes.reports, queryParameters: params).toString());
}

Future<void> _gotoBranch(
  BuildContext context,
  WidgetRef ref,
  String? branchId,
) async {
  final Organization? org = await ref.read(activeOrganizationProvider.future);
  if (org == null || !context.mounted) return;
  ref.read(dashboardFilterProvider.notifier).setBranch(branchId);
}

String _alertTitle(AppStrings s, AlertType type) => switch (type) {
  AlertType.overdueInvoices => s.alertOverdueInvoices,
  AlertType.upcomingDueDates => s.alertUpcomingDeadlines,
  AlertType.unpaidSupplierBills => s.alertUnpaidSupplierBills,
  AlertType.negativeStock => s.alertNegativeStock,
  AlertType.lowStock => s.alertLowStock,
  AlertType.expiringProducts => s.alertExpiringProducts,
  AlertType.pendingJournals => s.alertPendingJournals,
  AlertType.unbalancedJournals => s.alertUnbalancedJournals,
  AlertType.unreconciledBank => s.alertUnreconciledBank,
  AlertType.periodClosingReminder => s.alertPeriodClosing,
};

IconData _alertIcon(AlertType type) => switch (type) {
  AlertType.overdueInvoices => Icons.receipt_long_outlined,
  AlertType.upcomingDueDates => Icons.event_outlined,
  AlertType.unpaidSupplierBills => Icons.request_quote_outlined,
  AlertType.negativeStock => Icons.error_outline,
  AlertType.lowStock => Icons.inventory_2_outlined,
  AlertType.expiringProducts => Icons.hourglass_bottom_outlined,
  AlertType.pendingJournals => Icons.pending_actions_outlined,
  AlertType.unbalancedJournals => Icons.balance_outlined,
  AlertType.unreconciledBank => Icons.account_balance_outlined,
  AlertType.periodClosingReminder => Icons.date_range_outlined,
};

Color _alertColor(AlertType type) => switch (type) {
  AlertType.negativeStock ||
  AlertType.unbalancedJournals ||
  AlertType.overdueInvoices => AppColors.danger,
  AlertType.upcomingDueDates ||
  AlertType.lowStock ||
  AlertType.expiringProducts => AppColors.amber,
  AlertType.unpaidSupplierBills => AppColors.info,
  AlertType.pendingJournals => AppColors.primaryBlueLight,
  AlertType.unreconciledBank => AppColors.sky,
  AlertType.periodClosingReminder => AppColors.amber,
};

String _alertRoute(AlertType type) => switch (type) {
  AlertType.overdueInvoices => AppRoutes.sales,
  AlertType.upcomingDueDates => AppRoutes.sales,
  AlertType.unpaidSupplierBills => AppRoutes.purchases,
  AlertType.negativeStock ||
  AlertType.lowStock ||
  AlertType.expiringProducts => AppRoutes.inventory,
  AlertType.pendingJournals ||
  AlertType.unbalancedJournals => AppRoutes.journal,
  AlertType.unreconciledBank => AppRoutes.cash,
  AlertType.periodClosingReminder => AppRoutes.settings,
};

class _QuickActionSpec {
  const _QuickActionSpec({
    required this.id,
    required this.label,
    required this.icon,
    required this.color,
    required this.permission,
    required this.run,
  });

  final String id;
  final String label;
  final IconData icon;
  final Color color;
  final String permission;
  final void Function(BuildContext context, WidgetRef ref) run;
}

List<_QuickActionSpec> _quickActions(AppStrings s) => <_QuickActionSpec>[
  _QuickActionSpec(
    id: 'sale',
    label: s.newSalesInvoice,
    icon: Icons.receipt_long_outlined,
    color: AppColors.primaryBlue,
    permission: Permissions.salesCreate,
    run: (BuildContext context, WidgetRef ref) =>
        showNewDocumentWorkflow(context, ref, isSales: true),
  ),
  _QuickActionSpec(
    id: 'quotation',
    label: s.newQuotation,
    icon: Icons.request_quote_outlined,
    color: AppColors.sky,
    permission: Permissions.salesCreate,
    run: (BuildContext context, WidgetRef ref) =>
        showQuotationWorkflow(context, ref),
  ),
  _QuickActionSpec(
    id: 'pos',
    label: s.posScreen,
    icon: Icons.point_of_sale_outlined,
    color: const Color(0xFF0D9488),
    permission: Permissions.salesCreate,
    run: (BuildContext context, WidgetRef ref) => context.go(AppRoutes.pos),
  ),
  _QuickActionSpec(
    id: 'customer',
    label: s.newCustomer,
    icon: Icons.person_add_alt_1_outlined,
    color: AppColors.success,
    permission: Permissions.salesCreate,
    run: (BuildContext context, WidgetRef ref) => showNewContactWorkflow(
      context,
      ref,
      initialKind: ContactKind.customer,
      lockKind: true,
    ),
  ),
  _QuickActionSpec(
    id: 'receipt',
    label: s.customerPayment,
    icon: Icons.call_received_outlined,
    color: AppColors.info,
    permission: Permissions.cashManage,
    run: (BuildContext context, WidgetRef ref) =>
        showPaymentWorkflow(context, ref, kind: PaymentKind.receipt),
  ),
  _QuickActionSpec(
    id: 'expense',
    label: s.newExpense,
    icon: Icons.payments_outlined,
    color: AppColors.amber,
    permission: Permissions.expenseCreate,
    run: (BuildContext context, WidgetRef ref) =>
        showExpenseWorkflow(context, ref),
  ),
  _QuickActionSpec(
    id: 'purchase',
    label: s.newPurchaseInvoice,
    icon: Icons.shopping_bag_outlined,
    color: const Color(0xFF8B5CF6),
    permission: Permissions.purchaseCreate,
    run: (BuildContext context, WidgetRef ref) =>
        showNewDocumentWorkflow(context, ref, isSales: false),
  ),
  _QuickActionSpec(
    id: 'payment',
    label: s.supplierPayment,
    icon: Icons.call_made_outlined,
    color: AppColors.danger,
    permission: Permissions.cashManage,
    run: (BuildContext context, WidgetRef ref) =>
        showPaymentWorkflow(context, ref, kind: PaymentKind.payment),
  ),
  _QuickActionSpec(
    id: 'journal',
    label: s.newJournalEntry,
    icon: Icons.menu_book_outlined,
    color: AppColors.primaryBlueLight,
    permission: Permissions.journalCreate,
    run: (BuildContext context, WidgetRef ref) =>
        showJournalWorkflow(context, ref),
  ),
];

bool _allowed(AppUser? user, String permission) =>
    user == null || user.has(permission);

String _docStatus(AppStrings s, String status) => switch (status) {
  'paid' => s.paid,
  'confirmed' => s.confirmed,
  'cancelled' => s.isArabic ? 'ملغي' : 'Cancelled',
  _ => s.draft,
};

String _journalStatus(AppStrings s, String status) => switch (status) {
  'posted' => s.posted,
  'reversed' => s.reversed,
  'approved' => s.approved,
  _ => s.draft,
};

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppStrings s = AppLocalizations.of(context);
    final AsyncValue<DashboardSnapshot?> snapshot = ref.watch(
      dashboardSnapshotProvider,
    );
    return AsyncView<DashboardSnapshot?>(
      value: snapshot,
      onRetry: () => ref.invalidate(dashboardSnapshotProvider),
      builder: (BuildContext context, DashboardSnapshot? data) {
        if (data == null) return _buildInitialSetup(context, ref, s);
        return _buildDashboard(context, ref, s, data);
      },
    );
  }

  Widget _buildInitialSetup(BuildContext context, WidgetRef ref, AppStrings s) {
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
                Center(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(20),
                    child: Image.asset(
                      'assets/images/muss_logo.png',
                      width: 84,
                      height: 84,
                      fit: BoxFit.contain,
                      semanticLabel: s.appName,
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Text(s.initialSetupHint, textAlign: TextAlign.center),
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

  Widget _buildDashboard(
    BuildContext context,
    WidgetRef ref,
    AppStrings s,
    DashboardSnapshot snap,
  ) {
    final bool arabic = AppLocalizations.isArabic(
      Localizations.localeOf(context),
    );
    final String locale = arabic ? 'ar' : 'en';
    final AppUser? user = ref.watch(currentUserProvider);
    final bool compact = MediaQuery.sizeOf(context).width < 640;
    final double gap = compact ? 14 : 18;
    final List<Widget> children = <Widget>[
      _DashboardHeader(snapshot: snap),
      if (snap.isEmpty) ...<Widget>[
        SizedBox(height: gap),
        _EmptyBanner(
          onQuickAction: () =>
              showNewDocumentWorkflow(context, ref, isSales: true),
        ),
      ],
      SizedBox(height: gap),
      _QuickActionsSection(user: user),
      SizedBox(height: gap),
      _KpiGrid(snapshot: snap, locale: locale),
      if (!snap.isEmpty) ...<Widget>[
        SizedBox(height: gap),
        _AnalyticsSection(snapshot: snap, locale: locale),
        SizedBox(height: gap),
        _FinancialPerformanceSection(snapshot: snap, locale: locale),
        SizedBox(height: gap),
        _InsightsSection(snapshot: snap, locale: locale),
        SizedBox(height: gap),
        _AlertsSection(snapshot: snap, locale: locale),
        SizedBox(height: gap),
        _ReportShortcutsSection(snapshot: snap),
        SizedBox(height: gap),
        _RecentActivitySection(snapshot: snap, locale: locale),
        SizedBox(height: gap),
        _InventoryOverviewSection(snapshot: snap, locale: locale),
        SizedBox(height: gap),
        _SalesRankingSection(snapshot: snap, locale: locale),
        SizedBox(height: gap),
        _ComparisonSection(snapshot: snap, locale: locale),
        SizedBox(height: gap),
        _RecentTransactionsSection(snapshot: snap, locale: locale),
      ],
    ];
    return ListView(
      padding: EdgeInsets.fromLTRB(
        compact ? 12 : 20,
        compact ? 12 : 18,
        compact ? 12 : 20,
        compact ? 28 : 36,
      ),
      children: children,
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
      'YER',
      'USD',
      'AED',
      'EUR',
      'GBP',
      'KWD',
    ];
    String baseCurrency = 'YER';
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
                            decoration: InputDecoration(labelText: s.adminName),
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
                            decoration: InputDecoration(labelText: s.password),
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
        ref.invalidate(branchesProvider);
        ref.invalidate(dashboardSnapshotProvider);
        ref.invalidate(authGateProvider);
        bumpDashboardData(ref);
      }
    } catch (error) {
      if (context.mounted) showFailure(context, error);
    }
  }
}

class _EmptyBanner extends StatelessWidget {
  const _EmptyBanner({required this.onQuickAction});

  final VoidCallback onQuickAction;

  @override
  Widget build(BuildContext context) {
    final AppStrings s = AppLocalizations.of(context);
    final ThemeData theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: Theme.of(context).brightness == Brightness.dark
              ? <Color>[AppColors.surfaceDarkAlt, AppColors.surfaceDark]
              : AppColors.softBlueGradient,
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: theme.colorScheme.primary.withValues(alpha: 0.18),
        ),
      ),
      child: LayoutBuilder(
        builder: (BuildContext context, BoxConstraints constraints) {
          final Widget text = Row(
            children: <Widget>[
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: theme.colorScheme.primary.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(
                  Icons.auto_graph_outlined,
                  color: theme.colorScheme.primary,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      s.noDataYet,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(s.noDataHint, style: theme.textTheme.bodySmall),
                  ],
                ),
              ),
            ],
          );
          final Widget button = FilledButton.icon(
            onPressed: onQuickAction,
            icon: const Icon(Icons.add),
            label: Text(s.newSalesInvoice),
          );
          if (constraints.maxWidth < 520) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[text, const SizedBox(height: 12), button],
            );
          }
          return Row(
            children: <Widget>[
              Expanded(child: text),
              const SizedBox(width: 12),
              button,
            ],
          );
        },
      ),
    );
  }
}

class _QuickActionsSection extends ConsumerWidget {
  const _QuickActionsSection({required this.user});

  final AppUser? user;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppStrings s = AppLocalizations.of(context);
    final List<_QuickActionSpec> actions = _quickActions(s);
    return SectionCard(
      title: s.quickAccess,
      subtitle: s.quickActionsHint,
      child: LayoutBuilder(
        builder: (BuildContext context, BoxConstraints constraints) {
          final int columns = (constraints.maxWidth / 200).floor().clamp(1, 5);
          const double spacing = 10;
          final double width =
              (constraints.maxWidth - spacing * (columns - 1)) / columns;
          return Wrap(
            spacing: spacing,
            runSpacing: spacing,
            children: actions
                .map(
                  (_QuickActionSpec action) => SizedBox(
                    width: width,
                    child: QuickActionTile(
                      label: action.label,
                      icon: action.icon,
                      color: action.color,
                      enabled: _allowed(user, action.permission),
                      onTap: () => action.run(context, ref),
                    ),
                  ),
                )
                .toList(),
          );
        },
      ),
    );
  }
}

class _KpiGrid extends StatelessWidget {
  const _KpiGrid({required this.snapshot, required this.locale});

  final DashboardSnapshot snapshot;
  final String locale;

  @override
  Widget build(BuildContext context) {
    final AppStrings s = AppLocalizations.of(context);
    final List<Widget> cards = <Widget>[
      KpiCard(
        label: s.totalSales,
        metric: snapshot.kpi(KpiId.sales),
        icon: Icons.receipt_long_outlined,
        accent: AppColors.primaryBlue,
        locale: locale,
        onTap: () => _openReport(context, snapshot, 'revenue_by_account'),
      ),
      KpiCard(
        label: s.customerPayments,
        metric: snapshot.kpi(KpiId.customerPayment),
        icon: Icons.call_received_outlined,
        accent: AppColors.info,
        locale: locale,
        onTap: () => context.go(AppRoutes.cash),
      ),
      KpiCard(
        label: s.netProfitLabel,
        metric: snapshot.kpi(KpiId.netProfit),
        icon: Icons.account_balance_outlined,
        accent: snapshot.kpi(KpiId.netProfit).current.isNegative
            ? AppColors.danger
            : AppColors.success,
        locale: locale,
        onTap: () => _openReport(context, snapshot, 'income_statement'),
      ),
      KpiCard(
        label: s.totalPurchases,
        metric: snapshot.kpi(KpiId.purchases),
        icon: Icons.shopping_bag_outlined,
        accent: AppColors.sky,
        locale: locale,
        onTap: () => context.go(AppRoutes.purchases),
      ),
      KpiCard(
        label: s.totalExpensesLabel,
        metric: snapshot.kpi(KpiId.expenses),
        icon: Icons.trending_down_outlined,
        accent: AppColors.amber,
        locale: locale,
        onTap: () => _openReport(context, snapshot, 'expenses_by_account'),
      ),
      KpiCard(
        label: s.cashAndBankBalances,
        metric: snapshot.kpi(KpiId.cash),
        icon: Icons.account_balance_wallet_outlined,
        accent: AppColors.primaryBlueLight,
        locale: locale,
        onTap: () => _openReport(
          context,
          snapshot,
          'cash_bank_summary',
          includeDates: false,
        ),
      ),
    ];
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final double minWidth = constraints.maxWidth < 560 ? 156 : 205;
        final int columns = (constraints.maxWidth / minWidth).floor().clamp(
          1,
          4,
        );
        return GridView.count(
          crossAxisCount: columns,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
          mainAxisExtent: columns == 1 ? 148 : 154,
          children: cards,
        );
      },
    );
  }
}

class _AnalyticsSection extends ConsumerWidget {
  const _AnalyticsSection({required this.snapshot, required this.locale});

  final DashboardSnapshot snapshot;
  final String locale;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppStrings s = AppLocalizations.of(context);
    final ChartRange range = snapshot.filter.chartRange;
    final Widget toggle = SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: SegmentedButton<ChartRange>(
        showSelectedIcon: false,
        segments: <ButtonSegment<ChartRange>>[
          ButtonSegment<ChartRange>(
            value: ChartRange.week,
            label: Text(s.weekly),
          ),
          ButtonSegment<ChartRange>(
            value: ChartRange.month,
            label: Text(s.monthly),
          ),
          ButtonSegment<ChartRange>(
            value: ChartRange.quarter,
            label: Text(s.quarterly),
          ),
          ButtonSegment<ChartRange>(
            value: ChartRange.year,
            label: Text(s.yearly),
          ),
        ],
        selected: <ChartRange>{range},
        onSelectionChanged: (Set<ChartRange> value) {
          ref.read(dashboardFilterProvider.notifier).setChartRange(value.first);
        },
      ),
    );
    final List<Widget> charts = <Widget>[
      _ChartCard(
        title: s.revenueVsExpenses,
        icon: Icons.show_chart,
        color: AppColors.primaryBlue,
        child: RevenueExpenseChart(
          points: snapshot.chartPoints,
          locale: locale,
          currency: snapshot.currency,
        ),
      ),
      _ChartCard(
        title: s.salesPerformance,
        icon: Icons.bar_chart_outlined,
        color: AppColors.sky,
        child: SalesPerformanceChart(
          points: snapshot.chartPoints,
          locale: locale,
          currency: snapshot.currency,
        ),
      ),
      _ChartCard(
        title: s.profitLossTrend,
        icon: Icons.trending_up_outlined,
        color: snapshot.kpi(KpiId.netProfit).current.isNegative
            ? AppColors.danger
            : AppColors.success,
        child: ProfitTrendChart(
          points: snapshot.chartPoints,
          locale: locale,
          currency: snapshot.currency,
        ),
      ),
      _ChartCard(
        title: s.cashFlowAnalysis,
        icon: Icons.account_balance_wallet_outlined,
        color: AppColors.primaryBlueLight,
        child: CashFlowChart(
          points: snapshot.chartPoints,
          locale: locale,
          currency: snapshot.currency,
        ),
      ),
      _ChartCard(
        title: s.salesVsPurchases,
        icon: Icons.compare_arrows_outlined,
        color: AppColors.teal,
        child: SalesPurchasesChart(
          points: snapshot.chartPoints,
          locale: locale,
          currency: snapshot.currency,
        ),
      ),
      _ChartCard(
        title: s.expenseBreakdown,
        icon: Icons.pie_chart_outline,
        color: AppColors.amber,
        child: ExpenseBreakdownChart(
          slices: snapshot.expenseBreakdown,
          locale: locale,
          currency: snapshot.currency,
        ),
      ),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        LayoutBuilder(
          builder: (BuildContext context, BoxConstraints constraints) {
            final bool narrow = constraints.maxWidth < 680;
            final Widget heading = Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  s.analytics,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 4),
                Text(
                  s.analyticsSubtitle,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            );
            if (narrow) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[heading, const SizedBox(height: 10), toggle],
              );
            }
            return Row(
              children: <Widget>[
                Expanded(child: heading),
                const SizedBox(width: 12),
                toggle,
              ],
            );
          },
        ),
        const SizedBox(height: 12),
        LayoutBuilder(
          builder: (BuildContext context, BoxConstraints constraints) {
            final bool two = constraints.maxWidth >= 760;
            final double width = two
                ? (constraints.maxWidth - 14) / 2
                : constraints.maxWidth;
            return Wrap(
              spacing: 14,
              runSpacing: 14,
              children: charts
                  .map((Widget chart) => SizedBox(width: width, child: chart))
                  .toList(),
            );
          },
        ),
      ],
    );
  }
}

class _ChartCard extends StatelessWidget {
  const _ChartCard({
    required this.title,
    required this.icon,
    required this.color,
    required this.child,
  });

  final String title;
  final IconData icon;
  final Color color;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Row(
              children: <Widget>[
                Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(icon, size: 17, color: color),
                ),
                const SizedBox(width: 9),
                Expanded(
                  child: Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            SizedBox(height: 230, child: child),
          ],
        ),
      ),
    );
  }
}

class _InsightsSection extends StatelessWidget {
  const _InsightsSection({required this.snapshot, required this.locale});

  final DashboardSnapshot snapshot;
  final String locale;

  @override
  Widget build(BuildContext context) {
    final AppStrings s = AppLocalizations.of(context);
    final DashboardInsights insights = snapshot.insights;
    final List<Widget> tiles = <Widget>[
      InsightTile(
        label: s.totalAssetsLabel,
        value: insights.totalAssets.format(locale: locale),
        icon: Icons.account_balance_outlined,
        color: AppColors.primaryBlue,
        onTap: () => _openReport(
          context,
          snapshot,
          'balance_sheet',
          includeDates: false,
        ),
      ),
      InsightTile(
        label: s.totalLiabilitiesLabel,
        value: insights.totalLiabilities.format(locale: locale),
        icon: Icons.credit_card_outlined,
        color: AppColors.danger,
        onTap: () => _openReport(
          context,
          snapshot,
          'balance_sheet',
          includeDates: false,
        ),
      ),
      InsightTile(
        label: s.totalEquityLabel,
        value: insights.totalEquity.format(locale: locale),
        icon: Icons.savings_outlined,
        color: AppColors.success,
        onTap: () => _openReport(
          context,
          snapshot,
          'equity_movement',
          includeDates: false,
        ),
      ),
      InsightTile(
        label: s.netWorkingCapital,
        value: insights.netWorkingCapital.format(locale: locale),
        icon: Icons.swap_horiz_outlined,
        color: insights.netWorkingCapital.isNegative
            ? AppColors.danger
            : AppColors.sky,
        onTap: () => _openReport(
          context,
          snapshot,
          'financial_ratios',
          includeDates: false,
        ),
      ),
      InsightTile(
        label: s.outstandingCustomerBalances,
        value: insights.customerBalances.format(locale: locale),
        icon: Icons.call_received_outlined,
        color: AppColors.info,
        onTap: () =>
            _openReport(context, snapshot, 'ar_aging', includeDates: false),
      ),
      InsightTile(
        label: s.outstandingSupplierBalances,
        value: insights.supplierBalances.format(locale: locale),
        icon: Icons.call_made_outlined,
        color: AppColors.amber,
        onTap: () =>
            _openReport(context, snapshot, 'ap_aging', includeDates: false),
      ),
      InsightTile(
        label: s.cashPosition,
        value: insights.cashPosition.format(locale: locale),
        icon: Icons.account_balance_wallet_outlined,
        color: AppColors.primaryBlueLight,
        onTap: () => _openReport(
          context,
          snapshot,
          'cash_bank_summary',
          includeDates: false,
        ),
      ),
      InsightTile(
        label: s.currentPeriodProfit,
        value: insights.periodProfit.format(locale: locale),
        icon: Icons.trending_up_outlined,
        color: insights.periodProfit.isNegative
            ? AppColors.danger
            : AppColors.success,
        onTap: () => _openReport(context, snapshot, 'income_statement'),
      ),
    ];
    final Color tbColor = insights.trialBalanceBalanced
        ? AppColors.success
        : AppColors.danger;
    return SectionCard(
      title: s.financialIndicators,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          LayoutBuilder(
            builder: (BuildContext context, BoxConstraints constraints) {
              final int columns = (constraints.maxWidth / 240).floor().clamp(
                1,
                3,
              );
              const double spacing = 10;
              final double width =
                  (constraints.maxWidth - spacing * (columns - 1)) / columns;
              return Wrap(
                spacing: spacing,
                runSpacing: spacing,
                children: tiles
                    .map((Widget tile) => SizedBox(width: width, child: tile))
                    .toList(),
              );
            },
          ),
          const SizedBox(height: 12),
          Material(
            color: tbColor.withValues(alpha: 0.09),
            borderRadius: BorderRadius.circular(14),
            child: InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: () => _openReport(
                context,
                snapshot,
                'trial_balance',
                includeDates: false,
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
                child: Row(
                  children: <Widget>[
                    Icon(
                      insights.trialBalanceBalanced
                          ? Icons.verified_outlined
                          : Icons.warning_amber_outlined,
                      color: tbColor,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        s.trialBalanceStatus,
                        style: Theme.of(context).textTheme.bodyMedium
                            ?.copyWith(fontWeight: FontWeight.w700),
                      ),
                    ),
                    StatusPill(
                      label: insights.trialBalanceBalanced
                          ? s.balanced
                          : '${s.unbalanced} · ${s.differenceLabel}: '
                                '${insights.trialBalanceDifference.format(locale: locale)}',
                      color: tbColor,
                      icon: insights.trialBalanceBalanced
                          ? Icons.check_circle_outline
                          : Icons.error_outline,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _AlertsSection extends StatelessWidget {
  const _AlertsSection({required this.snapshot, required this.locale});

  final DashboardSnapshot snapshot;
  final String locale;

  @override
  Widget build(BuildContext context) {
    final AppStrings s = AppLocalizations.of(context);
    return SectionCard(
      title: s.smartAlerts,
      subtitle: snapshot.alerts.isEmpty
          ? s.allClear
          : '${snapshot.alerts.length} · ${s.notificationsHint}',
      child: snapshot.alerts.isEmpty
          ? Row(
              children: <Widget>[
                const Icon(
                  Icons.check_circle_outline,
                  color: AppColors.success,
                ),
                const SizedBox(width: 10),
                Expanded(child: Text(s.allClear)),
              ],
            )
          : LayoutBuilder(
              builder: (BuildContext context, BoxConstraints constraints) {
                final int columns = (constraints.maxWidth / 340).floor().clamp(
                  1,
                  2,
                );
                const double spacing = 12;
                final double width =
                    (constraints.maxWidth - spacing * (columns - 1)) / columns;
                return Wrap(
                  spacing: spacing,
                  runSpacing: spacing,
                  children: snapshot.alerts
                      .map(
                        (DashboardAlert alert) => SizedBox(
                          width: width,
                          child: AlertTile(
                            title: _alertTitle(s, alert.type),
                            subtitle: alert.amount == null
                                ? s.alertTapHint
                                : alert.amount!.format(locale: locale),
                            countLabel: '${alert.count} ${s.alertCountSuffix}',
                            icon: _alertIcon(alert.type),
                            severityColor: _alertColor(alert.type),
                            onTap: () => context.go(_alertRoute(alert.type)),
                          ),
                        ),
                      )
                      .toList(),
                );
              },
            ),
    );
  }
}

String _percentText(Money numerator, Money denominator) {
  if (!denominator.isPositive) return '—';
  final double value =
      numerator.amount.toDouble() / denominator.amount.toDouble() * 100;
  return '${value.toStringAsFixed(1)}%';
}

class _FinancialPerformanceSection extends StatelessWidget {
  const _FinancialPerformanceSection({
    required this.snapshot,
    required this.locale,
  });

  final DashboardSnapshot snapshot;
  final String locale;

  @override
  Widget build(BuildContext context) {
    final AppStrings s = AppLocalizations.of(context);
    final Money revenue = snapshot.kpi(KpiId.revenue).current;
    final Money expenses = snapshot.kpi(KpiId.expenses).current;
    final Money netProfit = snapshot.kpi(KpiId.netProfit).current;
    final Money customerPayments = snapshot.kpi(KpiId.customerPayment).current;
    final KpiMetric salesMetric = snapshot.kpi(KpiId.sales);
    final String status = netProfit.isPositive
        ? s.profitablePeriod
        : netProfit.isNegative
        ? s.lossPeriod
        : s.breakEvenPeriod;
    final Color statusColor = netProfit.isNegative
        ? AppColors.danger
        : netProfit.isPositive
        ? AppColors.success
        : AppColors.mutedLight;
    final String salesTrend = salesMetric.changePercent == null
        ? (salesMetric.previous.isZero && !salesMetric.current.isZero
              ? s.newLabel
              : s.noPreviousData)
        : '${salesMetric.isIncrease ? s.trendUp : s.trendDown} '
              '${salesMetric.changePercent!.abs().toStringAsFixed(1)}%';
    ExpenseSlice? topExpense;
    for (final ExpenseSlice slice in snapshot.expenseBreakdown) {
      if (topExpense == null || slice.amount > topExpense.amount) {
        topExpense = slice;
      }
    }
    final String topExpenseText = topExpense == null
        ? s.performanceTopExpenseEmpty
        : '${topExpense.accountName} · '
              '${topExpense.amount.format(locale: locale)}';
    final List<Widget> tiles = <Widget>[
      InsightTile(
        label: s.totalRevenueLabel,
        value: revenue.format(locale: locale),
        icon: Icons.trending_up_outlined,
        color: AppColors.success,
        onTap: () => _openReport(context, snapshot, 'income_statement'),
      ),
      InsightTile(
        label: s.totalExpensesLabel,
        value: expenses.format(locale: locale),
        icon: Icons.trending_down_outlined,
        color: AppColors.amber,
        onTap: () => _openReport(context, snapshot, 'expenses_by_account'),
      ),
      InsightTile(
        label: s.netProfitLabel,
        value: netProfit.format(locale: locale),
        icon: Icons.account_balance_outlined,
        color: netProfit.isNegative ? AppColors.danger : AppColors.success,
        onTap: () => _openReport(context, snapshot, 'income_statement'),
      ),
      InsightTile(
        label: s.netProfitMargin,
        value: _percentText(netProfit, revenue),
        icon: Icons.percent_outlined,
        color: AppColors.primaryBlue,
        onTap: () => _openReport(
          context,
          snapshot,
          'financial_ratios',
          includeDates: false,
        ),
      ),
      Tooltip(
        message: s.performanceCollectionsNote,
        child: InsightTile(
          label: s.collectionRatio,
          value: _percentText(customerPayments, revenue),
          icon: Icons.call_received_outlined,
          color: AppColors.info,
          onTap: () => _openReport(context, snapshot, 'cash_flow'),
        ),
      ),
      InsightTile(
        label: s.topExpenseCategory,
        value: topExpenseText,
        icon: Icons.pie_chart_outline,
        color: AppColors.amber,
        onTap: () => _openReport(context, snapshot, 'expenses_by_account'),
      ),
      InsightTile(
        label: s.performanceSalesTrend,
        value: salesTrend,
        icon: salesMetric.isIncrease
            ? Icons.trending_up_outlined
            : Icons.trending_flat_outlined,
        color: salesMetric.isFavorable ? AppColors.success : AppColors.danger,
        onTap: () => _openReport(context, snapshot, 'revenue_by_account'),
      ),
      Tooltip(
        message: s.performanceReceivablesNote,
        child: InsightTile(
          label: s.outstandingCustomerBalances,
          value: snapshot.insights.customerBalances.format(locale: locale),
          icon: Icons.call_received_outlined,
          color: AppColors.info,
          onTap: () =>
              _openReport(context, snapshot, 'ar_aging', includeDates: false),
        ),
      ),
      Tooltip(
        message: s.performancePayablesNote,
        child: InsightTile(
          label: s.outstandingSupplierBalances,
          value: snapshot.insights.supplierBalances.format(locale: locale),
          icon: Icons.call_made_outlined,
          color: AppColors.danger,
          onTap: () =>
              _openReport(context, snapshot, 'ap_aging', includeDates: false),
        ),
      ),
    ];
    return SectionCard(
      title: s.financialPerformanceSummary,
      subtitle: s.financialPerformanceHint,
      trailing: StatusPill(
        label: status,
        color: statusColor,
        icon: netProfit.isNegative
            ? Icons.trending_down_outlined
            : Icons.verified_outlined,
      ),
      child: LayoutBuilder(
        builder: (BuildContext context, BoxConstraints constraints) {
          final int columns = (constraints.maxWidth / 250).floor().clamp(1, 3);
          const double spacing = 10;
          final double width =
              (constraints.maxWidth - spacing * (columns - 1)) / columns;
          return Wrap(
            spacing: spacing,
            runSpacing: spacing,
            children: tiles
                .map((Widget tile) => SizedBox(width: width, child: tile))
                .toList(),
          );
        },
      ),
    );
  }
}

class _ReportShortcutsSection extends ConsumerWidget {
  const _ReportShortcutsSection({required this.snapshot});

  final DashboardSnapshot snapshot;

  static const List<String> _defaultIds = <String>[
    'income_statement',
    'trial_balance',
    'cash_flow',
    'ar_aging',
    'ap_aging',
    'cash_bank_summary',
  ];

  static IconData _iconFor(String id) => switch (id) {
    'income_statement' => Icons.receipt_long_outlined,
    'trial_balance' => Icons.balance_outlined,
    'balance_sheet' => Icons.account_balance_outlined,
    'cash_flow' => Icons.waterfall_chart_outlined,
    'cash_bank_summary' => Icons.account_balance_wallet_outlined,
    'ar_aging' => Icons.call_received_outlined,
    'ap_aging' => Icons.call_made_outlined,
    'expenses_by_account' => Icons.trending_down_outlined,
    'revenue_by_account' => Icons.trending_up_outlined,
    'financial_ratios' => Icons.percent_outlined,
    _ => Icons.bar_chart_outlined,
  };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppStrings s = AppLocalizations.of(context);
    final Map<String, int> usage =
        ref.watch(reportUsageProvider).value ?? const <String, int>{};
    final Map<String, ReportSpec> catalog = <String, ReportSpec>{
      for (final ReportSpec spec in reportCatalog) spec.id: spec,
    };
    final List<MapEntry<String, int>> sortedByUsage =
        usage.entries
            .where(
              (MapEntry<String, int> e) =>
                  e.value > 0 && catalog.containsKey(e.key),
            )
            .toList()
          ..sort(
            (MapEntry<String, int> a, MapEntry<String, int> b) =>
                b.value.compareTo(a.value),
          );
    final List<String> ids = <String>[];
    for (final String id in <String>[
      ...sortedByUsage.map((MapEntry<String, int> e) => e.key),
      ..._defaultIds,
      ...reportCatalog.map((ReportSpec spec) => spec.id),
    ]) {
      if (!catalog.containsKey(id) || ids.contains(id)) continue;
      ids.add(id);
      if (ids.length == 6) break;
    }
    bool includeDatesFor(String id) => !const <String>{
      'ar_aging',
      'ap_aging',
      'cash_bank_summary',
      'balance_sheet',
      'trial_balance',
    }.contains(id);
    final List<Widget> tiles = ids
        .map((String id) {
          final ReportSpec spec = catalog[id]!;
          const Color color = AppColors.primaryBlue;
          return Material(
            color: Theme.of(context).colorScheme.surface,
            borderRadius: BorderRadius.circular(14),
            child: InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: () => _openReport(
                context,
                snapshot,
                id,
                includeDates: includeDatesFor(id),
              ),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: Theme.of(context).dividerColor),
                ),
                child: Row(
                  children: <Widget>[
                    Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: color.withValues(alpha: 0.11),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(_iconFor(id), size: 18, color: color),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        spec.label(s),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.bodyMedium
                            ?.copyWith(fontWeight: FontWeight.w700),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Icon(
                      Icons.arrow_forward_ios_rounded,
                      size: 14,
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ],
                ),
              ),
            ),
          );
        })
        .toList(growable: false);
    return SectionCard(
      title: s.frequentlyUsedReports,
      subtitle: s.reportShortcutsHint,
      trailing: TextButton(
        onPressed: () => context.go(AppRoutes.reports),
        child: Text(s.viewAllReports),
      ),
      child: LayoutBuilder(
        builder: (BuildContext context, BoxConstraints constraints) {
          final int columns = (constraints.maxWidth / 250).floor().clamp(1, 3);
          const double spacing = 10;
          final double width =
              (constraints.maxWidth - spacing * (columns - 1)) / columns;
          return Wrap(
            spacing: spacing,
            runSpacing: spacing,
            children: tiles
                .map((Widget tile) => SizedBox(width: width, child: tile))
                .toList(),
          );
        },
      ),
    );
  }
}

class _RecentActivitySection extends StatelessWidget {
  const _RecentActivitySection({required this.snapshot, required this.locale});

  final DashboardSnapshot snapshot;
  final String locale;

  @override
  Widget build(BuildContext context) {
    final AppStrings s = AppLocalizations.of(context);
    final List<Widget> cards = <Widget>[
      DashboardTableCard(
        title: s.recentSalesInvoices,
        icon: Icons.receipt_long_outlined,
        columns: <String>[
          s.invoiceNumber,
          s.customer,
          s.date,
          s.amount,
          s.status,
        ],
        rows: snapshot.recentSales
            .map(
              (RecentDocumentRow row) => <String>[
                row.number,
                row.contactName,
                formatDate(row.date, locale),
                row.total.format(locale: locale),
                _docStatus(s, row.status),
              ],
            )
            .toList(),
        emptyMessage: s.noRecentActivity,
        viewAllLabel: s.viewAll,
        onViewAll: () => context.go(AppRoutes.sales),
      ),
      DashboardTableCard(
        title: s.recentPurchaseInvoices,
        icon: Icons.shopping_bag_outlined,
        columns: <String>[
          s.supplier,
          s.invoiceNumber,
          s.date,
          s.amount,
          s.status,
        ],
        rows: snapshot.recentPurchases
            .map(
              (RecentDocumentRow row) => <String>[
                row.contactName,
                row.number,
                formatDate(row.date, locale),
                row.total.format(locale: locale),
                _docStatus(s, row.status),
              ],
            )
            .toList(),
        emptyMessage: s.noRecentActivity,
        viewAllLabel: s.viewAll,
        onViewAll: () => context.go(AppRoutes.purchases),
      ),
      DashboardTableCard(
        title: s.recentCustomerPayments,
        icon: Icons.call_received_outlined,
        columns: <String>[
          s.customer,
          s.paymentMethod,
          s.date,
          s.amount,
          s.reference,
        ],
        rows: snapshot.recentCustomerPayments
            .map(
              (RecentPaymentRow row) => <String>[
                row.contactName,
                row.methodName,
                formatDate(row.date, locale),
                row.amount.format(locale: locale),
                row.reference,
              ],
            )
            .toList(),
        emptyMessage: s.noRecentActivity,
        viewAllLabel: s.viewAll,
        onViewAll: () => context.go(AppRoutes.cash),
      ),
      DashboardTableCard(
        title: s.recentJournalEntries,
        icon: Icons.menu_book_outlined,
        columns: <String>[
          s.reference,
          s.description,
          s.date,
          s.debit,
          s.credit,
          s.status,
        ],
        rows: snapshot.recentJournals
            .map(
              (RecentJournalRow row) => <String>[
                row.number,
                row.description,
                formatDate(row.date, locale),
                row.totalDebit.format(locale: locale),
                row.totalCredit.format(locale: locale),
                _journalStatus(s, row.status),
              ],
            )
            .toList(),
        emptyMessage: s.noRecentActivity,
        viewAllLabel: s.viewAll,
        onViewAll: () => context.go(AppRoutes.journal),
      ),
    ];
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final bool two = constraints.maxWidth >= 980;
        final double width = two
            ? (constraints.maxWidth - 14) / 2
            : constraints.maxWidth;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Text(s.overview, style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 12),
            Wrap(
              spacing: 14,
              runSpacing: 14,
              children: cards
                  .map((Widget card) => SizedBox(width: width, child: card))
                  .toList(),
            ),
          ],
        );
      },
    );
  }
}

class _InventoryOverviewSection extends StatelessWidget {
  const _InventoryOverviewSection({
    required this.snapshot,
    required this.locale,
  });

  final DashboardSnapshot snapshot;
  final String locale;

  @override
  Widget build(BuildContext context) {
    final AppStrings s = AppLocalizations.of(context);
    final List<Widget> cards = <Widget>[
      DashboardTableCard(
        title: s.inventoryValuation,
        icon: Icons.warehouse_outlined,
        columns: <String>[
          s.product,
          s.sku,
          s.quantity,
          s.unitCost,
          s.value,
        ],
        rows: snapshot.inventoryValuation
            .take(8)
            .map(
              (InventoryValuationRow row) => <String>[
                row.name,
                row.sku,
                row.quantity.toString(),
                row.unitCost.format(locale: locale),
                row.value.format(locale: locale),
              ],
            )
            .toList(),
        emptyMessage: s.noRecords,
        viewAllLabel: s.viewAll,
        onViewAll: () => context.go(AppRoutes.inventory),
      ),
      DashboardTableCard(
        title: s.lowStockAlerts,
        icon: Icons.warning_amber_outlined,
        columns: <String>[s.product, s.sku, s.quantity, s.reorderLevel],
        rows: snapshot.lowStockItems
            .take(8)
            .map(
              (LowStockItem row) => <String>[
                row.name,
                row.sku,
                row.quantity.toString(),
                row.reorderLevel.toString(),
              ],
            )
            .toList(),
        emptyMessage: s.allClearStock,
        viewAllLabel: s.viewAll,
        onViewAll: () => context.go(AppRoutes.lowStock),
      ),
    ];
    return _ResponsiveCardGrid(cards: cards);
  }
}

class _SalesRankingSection extends StatelessWidget {
  const _SalesRankingSection({
    required this.snapshot,
    required this.locale,
  });

  final DashboardSnapshot snapshot;
  final String locale;

  @override
  Widget build(BuildContext context) {
    final AppStrings s = AppLocalizations.of(context);
    final List<Widget> cards = <Widget>[
      DashboardTableCard(
        title: s.topSellingProducts,
        icon: Icons.leaderboard_outlined,
        columns: <String>[s.product, s.sku, s.quantitySold, s.salesValue],
        rows: snapshot.topSellingProducts
            .take(8)
            .map(
              (ProductSalesRow row) => <String>[
                row.name,
                row.sku,
                row.quantity.toString(),
                row.sales.format(locale: locale),
              ],
            )
            .toList(),
        emptyMessage: s.noSalesYet,
        viewAllLabel: s.viewAll,
        onViewAll: () => _openReport(context, snapshot, 'sales_report'),
      ),
      DashboardTableCard(
        title: s.bestCustomers,
        icon: Icons.emoji_events_outlined,
        columns: <String>[s.customer, s.invoicesCount, s.totalSpent],
        rows: snapshot.bestCustomers
            .take(8)
            .map(
              (CustomerSalesRow row) => <String>[
                row.name,
                row.invoices.toString(),
                row.total.format(locale: locale),
              ],
            )
            .toList(),
        emptyMessage: s.noCustomersYet,
        viewAllLabel: s.viewAll,
        onViewAll: () => _openReport(context, snapshot, 'customer_balances'),
      ),
    ];
    return _ResponsiveCardGrid(cards: cards);
  }
}

class _ComparisonSection extends StatelessWidget {
  const _ComparisonSection({
    required this.snapshot,
    required this.locale,
  });

  final DashboardSnapshot snapshot;
  final String locale;

  List<List<String>> rowsFor(List<ComparisonRow> rows) => rows
      .map(
        (ComparisonRow row) => <String>[
          row.label,
          row.revenue.format(locale: locale),
          row.expenses.format(locale: locale),
          row.netProfit.format(locale: locale),
          row.purchases.format(locale: locale),
        ],
      )
      .toList();

  @override
  Widget build(BuildContext context) {
    final AppStrings s = AppLocalizations.of(context);
    final List<String> columns = <String>[
      s.period,
      s.revenueShort,
      s.expensesShort,
      s.netProfitShort,
      s.purchases,
    ];
    final List<Widget> cards = <Widget>[
      DashboardTableCard(
        title: s.monthlyComparison,
        icon: Icons.calendar_month_outlined,
        columns: columns,
        rows: rowsFor(snapshot.monthlyComparison),
        emptyMessage: s.noRecentActivity,
        viewAllLabel: s.viewAll,
        onViewAll: () => _openReport(context, snapshot, 'income_statement'),
      ),
      DashboardTableCard(
        title: s.yearlyComparison,
        icon: Icons.calendar_today_outlined,
        columns: columns,
        rows: rowsFor(snapshot.yearlyComparison),
        emptyMessage: s.noRecentActivity,
        viewAllLabel: s.viewAll,
        onViewAll: () => _openReport(context, snapshot, 'income_statement'),
      ),
    ];
    return _ResponsiveCardGrid(cards: cards);
  }
}

class _RecentTransactionsSection extends StatelessWidget {
  const _RecentTransactionsSection({
    required this.snapshot,
    required this.locale,
  });

  final DashboardSnapshot snapshot;
  final String locale;

  @override
  Widget build(BuildContext context) {
    final AppStrings s = AppLocalizations.of(context);
    return DashboardTableCard(
      title: s.recentTransactions,
      icon: Icons.swap_horiz_outlined,
      columns: <String>[
        s.reference,
        s.customer,
        s.date,
        s.amount,
        s.status,
      ],
      rows: snapshot.recentTransactions
          .map(
            (RecentDocumentRow row) => <String>[
              row.number,
              row.contactName,
              formatDate(row.date, locale),
              row.total.format(locale: locale),
              _docStatus(s, row.status),
            ],
          )
          .toList(),
      emptyMessage: s.noRecentActivity,
      viewAllLabel: s.viewAll,
      onViewAll: () => context.go(AppRoutes.sales),
    );
  }
}

class _ResponsiveCardGrid extends StatelessWidget {
  const _ResponsiveCardGrid({required this.cards});

  final List<Widget> cards;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final bool two = constraints.maxWidth >= 980;
        final double width = two
            ? (constraints.maxWidth - 14) / 2
            : constraints.maxWidth;
        return Wrap(
          spacing: 14,
          runSpacing: 14,
          children: cards
              .map((Widget card) => SizedBox(width: width, child: card))
              .toList(),
        );
      },
    );
  }
}

class _DashboardHeader extends ConsumerStatefulWidget {
  const _DashboardHeader({required this.snapshot});

  final DashboardSnapshot snapshot;

  @override
  ConsumerState<_DashboardHeader> createState() => _DashboardHeaderState();
}

class _DashboardHeaderState extends ConsumerState<_DashboardHeader> {
  static const String _readPrefsKey = 'muss_read_notification_keys';
  Set<String> _readKeys = <String>{};

  @override
  void initState() {
    super.initState();
    _loadReadKeys();
  }

  Future<void> _loadReadKeys() async {
    try {
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      final Set<String> stored =
          (prefs.getStringList(_readPrefsKey) ?? const <String>[]).toSet();
      if (mounted) setState(() => _readKeys = stored);
    } on Exception {
      // Read markers are a convenience; ignore corrupt local preferences.
    }
  }

  Future<void> _saveReadKeys() async {
    try {
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      await prefs.setStringList(_readPrefsKey, _readKeys.toList());
    } on Exception {
      // Read markers remain in memory if persistence is unavailable.
    }
  }

  Future<void> _markRead(String key) async {
    if (_readKeys.contains(key)) return;
    setState(() => _readKeys.add(key));
    await _saveReadKeys();
  }

  Future<void> _markAllRead(List<DashboardAlert> alerts) async {
    setState(() {
      _readKeys.addAll(alerts.map((DashboardAlert a) => a.key));
    });
    await _saveReadKeys();
  }

  @override
  Widget build(BuildContext context) {
    final AppStrings s = AppLocalizations.of(context);
    final bool arabic = AppLocalizations.isArabic(
      Localizations.localeOf(context),
    );
    final String locale = arabic ? 'ar' : 'en';
    final DashboardSnapshot snap = widget.snapshot;
    final Organization? org = snap.organization;
    final AppUser? user = ref.watch(currentUserProvider);
    final List<Branch> branches =
        ref.watch(branchesProvider).value ?? const <Branch>[];
    final List<Warehouse> warehouses =
        ref.watch(warehousesProvider).value ?? const <Warehouse>[];
    final List<FinancialPeriod> fiscalPeriods =
        ref.watch(financialPeriodsProvider).value ?? const <FinancialPeriod>[];
    final ThemeMode themeMode = ref.watch(themeModeProvider);
    final List<DashboardAlert> alerts = snap.alerts;
    final int unread = alerts
        .where((DashboardAlert a) => !_readKeys.contains(a.key))
        .length;
    String branchLabel = s.allBranches;
    if (snap.filter.branchId != null) {
      for (final Branch branch in branches) {
        if (branch.id == snap.filter.branchId) {
          branchLabel = branch.name;
          break;
        }
      }
    }
    String warehouseLabel = s.allWarehouses;
    if (snap.filter.warehouseId != null) {
      for (final Warehouse warehouse in warehouses) {
        if (warehouse.id == snap.filter.warehouseId) {
          warehouseLabel = warehouse.name;
          break;
        }
      }
    }
    String fiscalPeriodLabel = s.allPeriods;
    if (snap.filter.fiscalPeriodId != null) {
      for (final FinancialPeriod period in fiscalPeriods) {
        if (period.id == snap.filter.fiscalPeriodId) {
          fiscalPeriodLabel = period.name;
          break;
        }
      }
    }
    final String periodLabel = switch (snap.filter.preset) {
      DashboardPeriodPreset.thisMonth => s.thisMonth,
      DashboardPeriodPreset.last30Days => s.last30Days,
      DashboardPeriodPreset.thisQuarter => s.thisQuarter,
      DashboardPeriodPreset.thisYear => s.thisYear,
    };
    final String initials = (user?.displayName.trim().isNotEmpty ?? false)
        ? user!.displayName.trim().substring(0, 1)
        : s.appName.substring(0, 1);
    final List<_QuickActionSpec> actions = _quickActions(s);

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: AlignmentDirectional.topStart,
          end: AlignmentDirectional.bottomEnd,
          colors: AppColors.heroGradient,
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: AppColors.primaryBlue.withValues(alpha: 0.25),
            blurRadius: 22,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            children: <Widget>[
              Container(
                width: 44,
                height: 44,
                padding: const EdgeInsets.all(3),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: Image.asset(
                    'assets/images/muss_logo.png',
                    fit: BoxFit.contain,
                    semanticLabel: s.appName,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      s.appName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 0.2,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      org?.name ?? s.dashboardSubtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.86),
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: s.refresh,
                color: Colors.white,
                onPressed: () => ref.invalidate(dashboardSnapshotProvider),
                icon: const Icon(Icons.refresh_rounded),
              ),
              IconButton(
                tooltip: s.globalSearch,
                color: Colors.white,
                onPressed: () => _openSearch(context),
                icon: const Icon(Icons.search_rounded),
              ),
              Badge.count(
                count: unread,
                isLabelVisible: unread > 0,
                backgroundColor: AppColors.amber,
                child: IconButton(
                  tooltip: s.notifications,
                  color: Colors.white,
                  onPressed: () => _showNotifications(context, alerts, unread),
                  icon: const Icon(Icons.notifications_none_rounded),
                ),
              ),
              const SizedBox(width: 2),
              PopupMenuButton<String>(
                tooltip: s.profile,
                icon: CircleAvatar(
                  radius: 17,
                  backgroundColor: Colors.white.withValues(alpha: 0.2),
                  child: Text(
                    initials,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                onSelected: (String value) async {
                  await _handleProfileAction(value);
                },
                itemBuilder: (BuildContext context) => <PopupMenuEntry<String>>[
                  PopupMenuItem<String>(
                    enabled: false,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          user?.displayName ?? s.guest,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        if (user != null)
                          Text(
                            '${user.email} · ${user.role.name}',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                      ],
                    ),
                  ),
                  const PopupMenuDivider(),
                  PopupMenuItem<String>(
                    value: 'settings',
                    child: ListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.settings_outlined),
                      title: Text(s.settings),
                    ),
                  ),
                  PopupMenuItem<String>(
                    value: 'help',
                    child: ListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.help_outline),
                      title: Text(s.helpSupport),
                    ),
                  ),
                  PopupMenuItem<String>(
                    value: 'language',
                    child: ListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.translate),
                      title: Text(s.language),
                    ),
                  ),
                  PopupMenuItem<String>(
                    value: 'theme',
                    child: ListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      leading: Icon(
                        themeMode == ThemeMode.dark
                            ? Icons.light_mode_outlined
                            : Icons.dark_mode_outlined,
                      ),
                      title: Text(
                        themeMode == ThemeMode.dark ? s.lightMode : s.darkMode,
                      ),
                    ),
                  ),
                  if (user != null) ...<PopupMenuEntry<String>>[
                    const PopupMenuDivider(),
                    PopupMenuItem<String>(
                      value: 'signout',
                      child: ListTile(
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        leading: const Icon(Icons.logout),
                        title: Text(s.signOut),
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: <Widget>[
              _HeaderMenuPill<String>(
                icon: Icons.account_tree_outlined,
                label: branchLabel,
                tooltip: s.selectedBranch,
                value: snap.filter.branchId ?? '',
                items: <PopupMenuItem<String>>[
                  PopupMenuItem<String>(value: '', child: Text(s.allBranches)),
                  ...branches.map(
                    (Branch branch) => PopupMenuItem<String>(
                      value: branch.id,
                      child: Text(branch.name),
                    ),
                  ),
                ],
                onSelected: (String value) =>
                    _gotoBranch(context, ref, value.isEmpty ? null : value),
              ),
              _HeaderMenuPill<String>(
                icon: Icons.warehouse_outlined,
                label: warehouseLabel,
                tooltip: s.warehouse,
                value: snap.filter.warehouseId ?? '',
                items: <PopupMenuItem<String>>[
                  PopupMenuItem<String>(
                    value: '',
                    child: Text(s.allWarehouses),
                  ),
                  ...warehouses.map(
                    (Warehouse warehouse) => PopupMenuItem<String>(
                      value: warehouse.id,
                      child: Text(warehouse.name),
                    ),
                  ),
                ],
                onSelected: (String value) => ref
                    .read(dashboardFilterProvider.notifier)
                    .setWarehouse(value.isEmpty ? null : value),
              ),
              _HeaderMenuPill<DashboardPeriodPreset>(
                icon: Icons.event_outlined,
                label: periodLabel,
                tooltip: s.financialPeriod,
                value: snap.filter.preset,
                items: <PopupMenuItem<DashboardPeriodPreset>>[
                  PopupMenuItem<DashboardPeriodPreset>(
                    value: DashboardPeriodPreset.thisMonth,
                    child: Text(s.thisMonth),
                  ),
                  PopupMenuItem<DashboardPeriodPreset>(
                    value: DashboardPeriodPreset.last30Days,
                    child: Text(s.last30Days),
                  ),
                  PopupMenuItem<DashboardPeriodPreset>(
                    value: DashboardPeriodPreset.thisQuarter,
                    child: Text(s.thisQuarter),
                  ),
                  PopupMenuItem<DashboardPeriodPreset>(
                    value: DashboardPeriodPreset.thisYear,
                    child: Text(s.thisYear),
                  ),
                ],
                onSelected: (DashboardPeriodPreset value) =>
                    ref.read(dashboardFilterProvider.notifier).setPreset(value),
              ),
              _HeaderMenuPill<String>(
                icon: Icons.date_range_outlined,
                label: fiscalPeriodLabel,
                tooltip: s.fiscalPeriods,
                value: snap.filter.fiscalPeriodId ?? '',
                items: <PopupMenuItem<String>>[
                  PopupMenuItem<String>(value: '', child: Text(s.allPeriods)),
                  ...fiscalPeriods.map(
                    (FinancialPeriod period) => PopupMenuItem<String>(
                      value: period.id,
                      child: Text(period.name),
                    ),
                  ),
                ],
                onSelected: (String value) => ref
                    .read(dashboardFilterProvider.notifier)
                    .setFiscalPeriod(value.isEmpty ? null : value),
              ),
              PopupMenuButton<String>(
                tooltip: s.quickAccess,
                onSelected: (String id) => _runQuickAction(id),
                itemBuilder: (BuildContext context) => actions
                    .map(
                      (_QuickActionSpec action) => PopupMenuItem<String>(
                        value: action.id,
                        enabled: _allowed(user, action.permission),
                        child: Row(
                          children: <Widget>[
                            Icon(
                              _allowed(user, action.permission)
                                  ? action.icon
                                  : Icons.lock_outline,
                              size: 19,
                              color: _allowed(user, action.permission)
                                  ? action.color
                                  : Theme.of(context).disabledColor,
                            ),
                            const SizedBox(width: 10),
                            Text(action.label),
                          ],
                        ),
                      ),
                    )
                    .toList(),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(30),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.22),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      const Icon(
                        Icons.apps_rounded,
                        size: 17,
                        color: Colors.white,
                      ),
                      const SizedBox(width: 7),
                      Text(
                        s.quickAccess,
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                          fontSize: 12.5,
                        ),
                      ),
                      const SizedBox(width: 2),
                      const Icon(
                        Icons.arrow_drop_down,
                        size: 18,
                        color: Colors.white,
                      ),
                    ],
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 7,
                ),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(30),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    const Icon(
                      Icons.calendar_month_outlined,
                      size: 15,
                      color: Colors.white70,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      '${formatDate(snap.from, locale)} — ${formatDate(snap.to, locale)}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _runQuickAction(String id) {
    final AppStrings s = AppLocalizations.of(context);
    final List<_QuickActionSpec> actions = _quickActions(s);
    for (final _QuickActionSpec action in actions) {
      if (action.id == id) {
        action.run(context, ref);
        return;
      }
    }
  }

  Future<void> _handleProfileAction(String value) async {
    switch (value) {
      case 'settings':
        context.go(AppRoutes.settings);
        return;
      case 'help':
        context.go(AppRoutes.help);
        return;
      case 'language':
        final Locale current = ref.read(localeProvider);
        await ref
            .read(localeProvider.notifier)
            .setLocale(
              AppLocalizations.isArabic(current)
                  ? AppLocalizations.english
                  : AppLocalizations.arabic,
            );
        return;
      case 'theme':
        final ThemeMode current = ref.read(themeModeProvider);
        await ref
            .read(themeModeProvider.notifier)
            .setThemeMode(
              current == ThemeMode.dark ? ThemeMode.light : ThemeMode.dark,
            );
        return;
      case 'signout':
        await ref.read(localAuthServiceProvider).signOut();
        ref.read(currentUserProvider.notifier).setUser(null);
        ref.invalidate(authGateProvider);
        return;
    }
  }

  Future<void> _openSearch(BuildContext context) async {
    await showDialog<void>(
      context: context,
      builder: (BuildContext dialogContext) => const _GlobalSearchDialog(),
    );
  }

  Future<void> _showNotifications(
    BuildContext context,
    List<DashboardAlert> alerts,
    int unread,
  ) async {
    final AppStrings s = AppLocalizations.of(context);
    final String locale =
        AppLocalizations.isArabic(Localizations.localeOf(context))
        ? 'ar'
        : 'en';
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (BuildContext sheetContext) => SafeArea(
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(sheetContext).height * 0.75,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 0, 10, 8),
                child: Row(
                  children: <Widget>[
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            s.notifications,
                            style: Theme.of(sheetContext).textTheme.titleLarge,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            unread == 0
                                ? s.noNotifications
                                : '$unread ${s.unread}',
                            style: Theme.of(sheetContext).textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                    TextButton(
                      onPressed: unread == 0
                          ? null
                          : () async {
                              await _markAllRead(alerts);
                              if (sheetContext.mounted) {
                                Navigator.of(sheetContext).pop();
                              }
                            },
                      child: Text(s.markAllRead),
                    ),
                  ],
                ),
              ),
              if (alerts.isEmpty)
                Padding(
                  padding: const EdgeInsets.all(28),
                  child: Column(
                    children: <Widget>[
                      const Icon(
                        Icons.check_circle_outline,
                        color: AppColors.success,
                        size: 40,
                      ),
                      const SizedBox(height: 10),
                      Text(s.allClear, textAlign: TextAlign.center),
                    ],
                  ),
                )
              else
                Flexible(
                  child: ListView.separated(
                    shrinkWrap: true,
                    padding: const EdgeInsets.fromLTRB(12, 0, 12, 16),
                    itemCount: alerts.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 4),
                    itemBuilder: (BuildContext context, int index) {
                      final DashboardAlert alert = alerts[index];
                      final bool read = _readKeys.contains(alert.key);
                      final Color color = _alertColor(alert.type);
                      return ListTile(
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                        tileColor: read ? null : color.withValues(alpha: 0.07),
                        leading: Stack(
                          clipBehavior: Clip.none,
                          children: <Widget>[
                            Container(
                              width: 38,
                              height: 38,
                              decoration: BoxDecoration(
                                color: color.withValues(alpha: 0.13),
                                borderRadius: BorderRadius.circular(11),
                              ),
                              child: Icon(
                                _alertIcon(alert.type),
                                color: color,
                                size: 20,
                              ),
                            ),
                            if (!read)
                              PositionedDirectional(
                                top: -2,
                                end: -2,
                                child: Container(
                                  width: 10,
                                  height: 10,
                                  decoration: const BoxDecoration(
                                    color: AppColors.danger,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                              ),
                          ],
                        ),
                        title: Text(
                          _alertTitle(s, alert.type),
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        subtitle: Text(
                          alert.amount == null
                              ? '${alert.count} ${s.alertCountSuffix}'
                              : '${alert.count} ${s.alertCountSuffix} · '
                                    '${alert.amount!.format(locale: locale)}',
                        ),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () async {
                          await _markRead(alert.key);
                          if (!sheetContext.mounted) return;
                          Navigator.of(sheetContext).pop();
                          if (context.mounted) {
                            context.go(_alertRoute(alert.type));
                          }
                        },
                      );
                    },
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _HeaderMenuPill<T> extends StatelessWidget {
  const _HeaderMenuPill({
    required this.icon,
    required this.label,
    required this.tooltip,
    required this.value,
    required this.items,
    required this.onSelected,
  });

  final IconData icon;
  final String label;
  final String tooltip;
  final T value;
  final List<PopupMenuEntry<T>> items;
  final ValueChanged<T> onSelected;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: PopupMenuButton<T>(
        initialValue: value,
        tooltip: tooltip,
        onSelected: onSelected,
        itemBuilder: (BuildContext context) => items,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(30),
            border: Border.all(color: Colors.white.withValues(alpha: 0.22)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Icon(icon, size: 16, color: Colors.white),
              const SizedBox(width: 7),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 150),
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                    fontSize: 12.5,
                  ),
                ),
              ),
              const Icon(Icons.arrow_drop_down, size: 18, color: Colors.white),
            ],
          ),
        ),
      ),
    );
  }
}

class _GlobalSearchDialog extends ConsumerStatefulWidget {
  const _GlobalSearchDialog();

  @override
  ConsumerState<_GlobalSearchDialog> createState() =>
      _GlobalSearchDialogState();
}

class _GlobalSearchDialogState extends ConsumerState<_GlobalSearchDialog> {
  final TextEditingController _controller = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final AppStrings s = AppLocalizations.of(context);
    final ThemeData theme = Theme.of(context);
    final bool showResults = _query.trim().length >= 2;
    final AsyncValue<List<DashboardSearchResult>> results = showResults
        ? ref.watch(dashboardSearchProvider(_query.trim()))
        : const AsyncData<List<DashboardSearchResult>>(
            <DashboardSearchResult>[],
          );
    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 32),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 620, maxHeight: 640),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 16, 18, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Row(
                children: <Widget>[
                  Expanded(
                    child: Text(
                      s.globalSearch,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: s.close,
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _controller,
                autofocus: true,
                onChanged: (String value) => setState(() => _query = value),
                decoration: InputDecoration(
                  hintText: s.searchHint,
                  prefixIcon: const Icon(Icons.search),
                  suffixIcon: _query.isEmpty
                      ? null
                      : IconButton(
                          icon: const Icon(Icons.clear, size: 18),
                          onPressed: () {
                            _controller.clear();
                            setState(() => _query = '');
                          },
                        ),
                ),
              ),
              const SizedBox(height: 12),
              Divider(color: theme.dividerColor, height: 1),
              const SizedBox(height: 8),
              Expanded(
                child: !showResults
                    ? Center(
                        child: Text(
                          s.searchTypeToStart,
                          style: theme.textTheme.bodySmall,
                        ),
                      )
                    : results.when(
                        loading: () => const Center(
                          child: Padding(
                            padding: EdgeInsets.all(20),
                            child: CircularProgressIndicator(),
                          ),
                        ),
                        error: (Object error, StackTrace _) =>
                            Center(child: Text(error.toString())),
                        data: (List<DashboardSearchResult> items) {
                          if (items.isEmpty) {
                            return Center(
                              child: Text(
                                s.noSearchResults,
                                style: theme.textTheme.bodySmall,
                              ),
                            );
                          }
                          return ListView.separated(
                            itemCount: items.length,
                            separatorBuilder: (_, _) =>
                                const Divider(height: 1),
                            itemBuilder: (BuildContext context, int index) {
                              final DashboardSearchResult item = items[index];
                              final IconData icon = switch (item.kind) {
                                DashboardSearchKind.document =>
                                  Icons.receipt_long_outlined,
                                DashboardSearchKind.contact =>
                                  Icons.people_outline,
                                DashboardSearchKind.product =>
                                  Icons.inventory_2_outlined,
                                DashboardSearchKind.account =>
                                  Icons.account_tree_outlined,
                                DashboardSearchKind.journal =>
                                  Icons.menu_book_outlined,
                              };
                              return ListTile(
                                leading: Icon(
                                  icon,
                                  color: theme.colorScheme.primary,
                                ),
                                title: Text(
                                  item.title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                subtitle: Text(
                                  item.subtitle,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                trailing: const Icon(Icons.chevron_right),
                                onTap: () {
                                  Navigator.of(context).pop();
                                  context.go(item.route);
                                },
                              );
                            },
                          );
                        },
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
