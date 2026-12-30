// ignore_for_file: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:muss/core/l10n/app_localizations.dart';
import 'package:muss/core/theme/app_theme.dart';
import 'package:muss/domain/entities/organization.dart';
import 'package:muss/presentation/providers/app_providers.dart';
import 'package:muss/presentation/router/app_router.dart';

class _NavItem {
  const _NavItem(this.path, this.icon, this.label);

  final String path;
  final IconData icon;
  final String Function(AppStrings s) label;
}

class _NavGroup {
  const _NavGroup(this.id, this.icon, this.label, this.items);

  final String id;
  final IconData icon;
  final String Function(AppStrings s) label;
  final List<_NavItem> items;
}

const List<_NavItem> _mobileNav = <_NavItem>[
  _NavItem(AppRoutes.dashboard, Icons.dashboard_outlined, _dashboardLabel),
  _NavItem(AppRoutes.sales, Icons.receipt_long_outlined, _salesLabel),
  _NavItem(AppRoutes.purchases, Icons.shopping_cart_outlined, _purchasesLabel),
  _NavItem(AppRoutes.inventory, Icons.inventory_2_outlined, _inventoryLabel),
  _NavItem(AppRoutes.reports, Icons.bar_chart_outlined, _reportsLabel),
];

String _dashboardLabel(AppStrings s) => s.dashboard;
String _salesLabel(AppStrings s) => s.sales;
String _purchasesLabel(AppStrings s) => s.purchases;
String _inventoryLabel(AppStrings s) => s.inventory;
String _reportsLabel(AppStrings s) => s.reports;

List<_NavGroup> _navGroups() => <_NavGroup>[
  _NavGroup(
    'overview',
    Icons.space_dashboard_outlined,
    (AppStrings s) => s.dashboard,
    <_NavItem>[
      _NavItem(
        AppRoutes.dashboard,
        Icons.dashboard_outlined,
        (AppStrings s) => s.mainDashboard,
      ),
      _NavItem(
        AppRoutes.businessOverview,
        Icons.analytics_outlined,
        (AppStrings s) => s.businessOverview,
      ),
    ],
  ),
  _NavGroup(
    'sales',
    Icons.trending_up_outlined,
    (AppStrings s) => s.sales,
    <_NavItem>[
      _NavItem(
        AppRoutes.sales,
        Icons.receipt_long_outlined,
        (AppStrings s) => s.salesInvoices,
      ),
      _NavItem(
        AppRoutes.salesReturns,
        Icons.keyboard_return_outlined,
        (AppStrings s) => s.salesReturns,
      ),
      _NavItem(
        AppRoutes.quotations,
        Icons.request_quote_outlined,
        (AppStrings s) => s.quotations,
      ),
      _NavItem(
        AppRoutes.customers,
        Icons.people_outline,
        (AppStrings s) => s.customers,
      ),
      _NavItem(
        AppRoutes.customerPayments,
        Icons.payments_outlined,
        (AppStrings s) => s.customerPayments,
      ),
      _NavItem(
        AppRoutes.customerStatements,
        Icons.receipt_outlined,
        (AppStrings s) => s.customerStatements,
      ),
    ],
  ),
  _NavGroup(
    'pos',
    Icons.point_of_sale_outlined,
    (AppStrings s) => s.posMenu,
    <_NavItem>[
      _NavItem(
        AppRoutes.pos,
        Icons.point_of_sale_outlined,
        (AppStrings s) => s.posScreen,
      ),
      _NavItem(
        AppRoutes.posSessions,
        Icons.pending_actions_outlined,
        (AppStrings s) => s.salesSessions,
      ),
      _NavItem(
        AppRoutes.posDevices,
        Icons.devices_other_outlined,
        (AppStrings s) => s.posDevices,
      ),
      _NavItem(
        AppRoutes.posCashiers,
        Icons.badge_outlined,
        (AppStrings s) => s.cashierManagement,
      ),
    ],
  ),
  _NavGroup(
    'inventory',
    Icons.warehouse_outlined,
    (AppStrings s) => s.inventory,
    <_NavItem>[
      _NavItem(
        AppRoutes.inventory,
        Icons.inventory_2_outlined,
        (AppStrings s) => s.products,
      ),
      _NavItem(
        AppRoutes.productCategories,
        Icons.category_outlined,
        (AppStrings s) => s.categories,
      ),
      _NavItem(
        AppRoutes.brands,
        Icons.sell_outlined,
        (AppStrings s) => s.brands,
      ),
      _NavItem(
        AppRoutes.units,
        Icons.straighten_outlined,
        (AppStrings s) => s.units,
      ),
      _NavItem(
        AppRoutes.warehouses,
        Icons.warehouse_outlined,
        (AppStrings s) => s.warehouses,
      ),
      _NavItem(
        AppRoutes.stockTransfers,
        Icons.swap_horiz_outlined,
        (AppStrings s) => s.stockTransfers,
      ),
      _NavItem(
        AppRoutes.stockAdjustments,
        Icons.tune_outlined,
        (AppStrings s) => s.stockAdjustments,
      ),
      _NavItem(
        AppRoutes.stocktaking,
        Icons.fact_check_outlined,
        (AppStrings s) => s.stocktaking,
      ),
      _NavItem(
        AppRoutes.stockMovements,
        Icons.sync_alt_outlined,
        (AppStrings s) => s.stockMovements,
      ),
      _NavItem(
        AppRoutes.barcodeManagement,
        Icons.qr_code_2_outlined,
        (AppStrings s) => s.barcodeManagement,
      ),
      _NavItem(
        AppRoutes.lowStock,
        Icons.warning_amber_outlined,
        (AppStrings s) => s.lowStockAlerts,
      ),
      _NavItem(
        AppRoutes.expiryTracking,
        Icons.event_available_outlined,
        (AppStrings s) => s.expiryTracking,
      ),
    ],
  ),
  _NavGroup(
    'purchases',
    Icons.shopping_bag_outlined,
    (AppStrings s) => s.purchases,
    <_NavItem>[
      _NavItem(
        AppRoutes.purchases,
        Icons.shopping_cart_outlined,
        (AppStrings s) => s.purchaseInvoices,
      ),
      _NavItem(
        AppRoutes.purchaseReturns,
        Icons.keyboard_return_outlined,
        (AppStrings s) => s.purchaseReturns,
      ),
      _NavItem(
        AppRoutes.suppliers,
        Icons.local_shipping_outlined,
        (AppStrings s) => s.suppliers,
      ),
      _NavItem(
        AppRoutes.supplierPayments,
        Icons.payments_outlined,
        (AppStrings s) => s.supplierPayments,
      ),
      _NavItem(
        AppRoutes.purchaseOrders,
        Icons.assignment_outlined,
        (AppStrings s) => s.purchaseOrders,
      ),
      _NavItem(
        AppRoutes.goodsReceipts,
        Icons.move_to_inbox_outlined,
        (AppStrings s) => s.goodsReceipts,
      ),
    ],
  ),
  _NavGroup(
    'finance',
    Icons.account_balance_wallet_outlined,
    (AppStrings s) => s.finance,
    <_NavItem>[
      _NavItem(
        AppRoutes.financeExpenses,
        Icons.receipt_outlined,
        (AppStrings s) => s.expenses,
      ),
      _NavItem(
        AppRoutes.financeIncome,
        Icons.savings_outlined,
        (AppStrings s) => s.income,
      ),
      _NavItem(
        AppRoutes.paymentVouchers,
        Icons.call_made_outlined,
        (AppStrings s) => s.paymentVouchers,
      ),
      _NavItem(
        AppRoutes.receiptVouchers,
        Icons.call_received_outlined,
        (AppStrings s) => s.receiptVouchers,
      ),
      _NavItem(
        AppRoutes.cashboxes,
        Icons.account_balance_wallet_outlined,
        (AppStrings s) => s.cashboxes,
      ),
      _NavItem(
        AppRoutes.bankAccounts,
        Icons.account_balance_outlined,
        (AppStrings s) => s.bankAccounts,
      ),
      _NavItem(
        AppRoutes.financialTransfers,
        Icons.currency_exchange_outlined,
        (AppStrings s) => s.transfers,
      ),
      _NavItem(
        AppRoutes.financeCashFlow,
        Icons.waterfall_chart_outlined,
        (AppStrings s) => s.cashFlowReport,
      ),
    ],
  ),
  _NavGroup(
    'accounting',
    Icons.calculate_outlined,
    (AppStrings s) => s.accounting,
    <_NavItem>[
      _NavItem(
        AppRoutes.accounts,
        Icons.account_tree_outlined,
        (AppStrings s) => s.chartOfAccounts,
      ),
      _NavItem(
        AppRoutes.journal,
        Icons.book_outlined,
        (AppStrings s) => s.journalEntries,
      ),
      _NavItem(
        AppRoutes.generalLedger,
        Icons.auto_stories_outlined,
        (AppStrings s) => s.generalLedger,
      ),
      _NavItem(
        AppRoutes.trialBalance,
        Icons.balance_outlined,
        (AppStrings s) => s.trialBalance,
      ),
      _NavItem(
        AppRoutes.accountStatements,
        Icons.receipt_long_outlined,
        (AppStrings s) => s.accountStatements,
      ),
      _NavItem(
        AppRoutes.costCenters,
        Icons.center_focus_strong_outlined,
        (AppStrings s) => s.costCenters,
      ),
      _NavItem(
        AppRoutes.fiscalPeriods,
        Icons.date_range_outlined,
        (AppStrings s) => s.fiscalPeriods,
      ),
      _NavItem(
        AppRoutes.openingBalances,
        Icons.login_outlined,
        (AppStrings s) => s.openingBalances,
      ),
      _NavItem(
        AppRoutes.closingEntries,
        Icons.logout_outlined,
        (AppStrings s) => s.closingEntries,
      ),
    ],
  ),
  _NavGroup(
    'hr',
    Icons.groups_outlined,
    (AppStrings s) => s.groupHr,
    <_NavItem>[
      _NavItem(
        AppRoutes.hrEmployees,
        Icons.badge_outlined,
        (AppStrings s) => s.employees,
      ),
      _NavItem(
        AppRoutes.hrContracts,
        Icons.description_outlined,
        (AppStrings s) => s.contracts,
      ),
      _NavItem(
        AppRoutes.hrPayroll,
        Icons.payments_outlined,
        (AppStrings s) => s.payroll,
      ),
      _NavItem(
        AppRoutes.salaryTransactions,
        Icons.receipt_long_outlined,
        (AppStrings s) => s.salaryTransactions,
      ),
      _NavItem(
        AppRoutes.attendance,
        Icons.event_note_outlined,
        (AppStrings s) => s.attendance,
      ),
      _NavItem(
        AppRoutes.leaves,
        Icons.beach_access_outlined,
        (AppStrings s) => s.leaves,
      ),
      _NavItem(
        AppRoutes.employeeLoans,
        Icons.request_quote_outlined,
        (AppStrings s) => s.employeeLoans,
      ),
      _NavItem(
        AppRoutes.employeeAdvances,
        Icons.handshake_outlined,
        (AppStrings s) => s.advances,
      ),
      _NavItem(
        AppRoutes.departments,
        Icons.account_tree_outlined,
        (AppStrings s) => s.departments,
      ),
    ],
  ),
  _NavGroup(
    'reports',
    Icons.bar_chart_outlined,
    (AppStrings s) => s.reports,
    <_NavItem>[
      _NavItem(
        AppRoutes.reportsSales,
        Icons.trending_up_outlined,
        (AppStrings s) => s.salesReports,
      ),
      _NavItem(
        AppRoutes.reportsPurchases,
        Icons.shopping_cart_outlined,
        (AppStrings s) => s.purchaseReports,
      ),
      _NavItem(
        AppRoutes.reportsAccounting,
        Icons.calculate_outlined,
        (AppStrings s) => s.accountingReports,
      ),
      _NavItem(
        AppRoutes.reportsFinancial,
        Icons.account_balance_outlined,
        (AppStrings s) => s.financialReports,
      ),
      _NavItem(
        AppRoutes.reportsCustomers,
        Icons.people_outline,
        (AppStrings s) => s.customerReports,
      ),
      _NavItem(
        AppRoutes.reportsSuppliers,
        Icons.local_shipping_outlined,
        (AppStrings s) => s.supplierReports,
      ),
      _NavItem(
        AppRoutes.reportsInventory,
        Icons.inventory_2_outlined,
        (AppStrings s) => s.inventoryReports,
      ),
      _NavItem(
        AppRoutes.reportsProfitLoss,
        Icons.show_chart_outlined,
        (AppStrings s) => s.profitAndLoss,
      ),
      _NavItem(
        AppRoutes.reportsBalanceSheet,
        Icons.account_balance_wallet_outlined,
        (AppStrings s) => s.balanceSheet,
      ),
      _NavItem(
        AppRoutes.reportsCashFlow,
        Icons.waterfall_chart_outlined,
        (AppStrings s) => s.cashFlowReport,
      ),
      _NavItem(
        AppRoutes.reportsTax,
        Icons.percent_outlined,
        (AppStrings s) => s.taxReports,
      ),
      _NavItem(
        AppRoutes.reportsHr,
        Icons.groups_outlined,
        (AppStrings s) => s.hrReports,
      ),
      _NavItem(
        AppRoutes.reportsCustom,
        Icons.dashboard_customize_outlined,
        (AppStrings s) => s.customReports,
      ),
    ],
  ),
  _NavGroup(
    'users',
    Icons.manage_accounts_outlined,
    (AppStrings s) => s.usersPermissions,
    <_NavItem>[
      _NavItem(
        AppRoutes.users,
        Icons.people_outline,
        (AppStrings s) => s.usersManagement,
      ),
      _NavItem(
        AppRoutes.roles,
        Icons.admin_panel_settings_outlined,
        (AppStrings s) => s.roles,
      ),
      _NavItem(
        AppRoutes.permissions,
        Icons.verified_user_outlined,
        (AppStrings s) => s.permissions,
      ),
      _NavItem(
        AppRoutes.activityLogs,
        Icons.history_outlined,
        (AppStrings s) => s.activityLogs,
      ),
      _NavItem(
        AppRoutes.loginHistory,
        Icons.manage_history_outlined,
        (AppStrings s) => s.loginHistory,
      ),
    ],
  ),
  _NavGroup(
    'branches',
    Icons.account_tree_outlined,
    (AppStrings s) => s.branches,
    <_NavItem>[
      _NavItem(
        AppRoutes.branches,
        Icons.account_tree_outlined,
        (AppStrings s) => s.branchManagement,
      ),
      _NavItem(
        AppRoutes.branchTransfers,
        Icons.compare_arrows_outlined,
        (AppStrings s) => s.branchTransfers,
      ),
      _NavItem(
        AppRoutes.branchPerformance,
        Icons.insights_outlined,
        (AppStrings s) => s.branchPerformance,
      ),
    ],
  ),
  _NavGroup(
    'templates',
    Icons.description_outlined,
    (AppStrings s) => s.templates,
    <_NavItem>[
      _NavItem(
        AppRoutes.templates,
        Icons.description_outlined,
        (AppStrings s) => s.templates,
      ),
      _NavItem(
        AppRoutes.templatesGeneral,
        Icons.article_outlined,
        (AppStrings s) => s.generalTemplates,
      ),
      _NavItem(
        AppRoutes.templatesInvoice,
        Icons.receipt_long_outlined,
        (AppStrings s) => s.invoiceTemplates,
      ),
      _NavItem(
        AppRoutes.templatesFinancial,
        Icons.account_balance_outlined,
        (AppStrings s) => s.financialTemplates,
      ),
      _NavItem(
        AppRoutes.templatesInventory,
        Icons.inventory_2_outlined,
        (AppStrings s) => s.inventoryTemplates,
      ),
      _NavItem(
        AppRoutes.templatesHr,
        Icons.groups_outlined,
        (AppStrings s) => s.hrTemplates,
      ),
    ],
  ),
  _NavGroup(
    'settings',
    Icons.settings_outlined,
    (AppStrings s) => s.settings,
    <_NavItem>[
      _NavItem(
        AppRoutes.settings,
        Icons.settings_applications_outlined,
        (AppStrings s) => s.settings,
      ),
      _NavItem(
        AppRoutes.settingsGeneral,
        Icons.business_outlined,
        (AppStrings s) => s.generalSettings,
      ),
      _NavItem(
        AppRoutes.settingsSales,
        Icons.receipt_long_outlined,
        (AppStrings s) => s.salesSettings,
      ),
      _NavItem(
        AppRoutes.settingsPos,
        Icons.point_of_sale_outlined,
        (AppStrings s) => s.posSettings,
      ),
      _NavItem(
        AppRoutes.settingsPurchase,
        Icons.shopping_cart_outlined,
        (AppStrings s) => s.purchaseSettings,
      ),
      _NavItem(
        AppRoutes.settingsInventory,
        Icons.inventory_2_outlined,
        (AppStrings s) => s.inventorySettings,
      ),
      _NavItem(
        AppRoutes.settingsCustomer,
        Icons.people_outline,
        (AppStrings s) => s.customerSettings,
      ),
      _NavItem(
        AppRoutes.settingsSupplier,
        Icons.local_shipping_outlined,
        (AppStrings s) => s.supplierSettings,
      ),
      _NavItem(
        AppRoutes.settingsAccounting,
        Icons.calculate_outlined,
        (AppStrings s) => s.accountingSettings,
      ),
      _NavItem(
        AppRoutes.settingsFinance,
        Icons.account_balance_wallet_outlined,
        (AppStrings s) => s.financeSettings,
      ),
      _NavItem(
        AppRoutes.settingsHr,
        Icons.groups_outlined,
        (AppStrings s) => s.hrSettings,
      ),
      _NavItem(
        AppRoutes.settingsTaxes,
        Icons.percent_outlined,
        (AppStrings s) => s.taxSettings,
      ),
      _NavItem(
        AppRoutes.settingsPaymentMethods,
        Icons.payments_outlined,
        (AppStrings s) => s.paymentMethods,
      ),
      _NavItem(
        AppRoutes.settingsCustomFields,
        Icons.text_fields_outlined,
        (AppStrings s) => s.customFields,
      ),
      _NavItem(
        AppRoutes.settingsElectronicInvoicing,
        Icons.cloud_upload_outlined,
        (AppStrings s) => s.electronicInvoicing,
      ),
      _NavItem(
        AppRoutes.settingsImport,
        Icons.file_upload_outlined,
        (AppStrings s) => s.importData,
      ),
      _NavItem(
        AppRoutes.settingsExport,
        Icons.file_download_outlined,
        (AppStrings s) => s.exportData,
      ),
      _NavItem(
        AppRoutes.settingsApi,
        Icons.api_outlined,
        (AppStrings s) => s.apiIntegration,
      ),
      _NavItem(
        AppRoutes.settingsPrinter,
        Icons.print_outlined,
        (AppStrings s) => s.printerSettings,
      ),
      _NavItem(
        AppRoutes.settingsBackup,
        Icons.backup_outlined,
        (AppStrings s) => s.backupRestore,
      ),
      _NavItem(
        AppRoutes.settingsNotifications,
        Icons.notifications_outlined,
        (AppStrings s) => s.notificationSettings,
      ),
      _NavItem(
        AppRoutes.settingsLanguage,
        Icons.language_outlined,
        (AppStrings s) => s.languageRegion,
      ),
      _NavItem(
        AppRoutes.settingsAppearance,
        Icons.palette_outlined,
        (AppStrings s) => s.appearanceThemes,
      ),
    ],
  ),
  _NavGroup(
    'whats_new',
    Icons.new_releases_outlined,
    (AppStrings s) => s.whatsNew,
    <_NavItem>[
      _NavItem(
        AppRoutes.whatsNew,
        Icons.new_releases_outlined,
        (AppStrings s) => s.whatsNew,
      ),
    ],
  ),
  _NavGroup(
    'support',
    Icons.support_agent_outlined,
    (AppStrings s) => s.technicalSupport,
    <_NavItem>[
      _NavItem(
        AppRoutes.support,
        Icons.support_agent_outlined,
        (AppStrings s) => s.technicalSupport,
      ),
    ],
  ),
];
bool _allowed(_NavItem item, AppUser? user) {
  final String? permission = requiredPermission(item.path);
  return permission == null || user == null || user.has(permission);
}

class AppShell extends ConsumerStatefulWidget {
  const AppShell({super.key, required this.location, required this.child});

  final String location;
  final Widget child;

  @override
  ConsumerState<AppShell> createState() => _AppShellState();
}

class _AppShellState extends ConsumerState<AppShell> {
  bool _collapsed = false;
  final Set<String> _expanded = <String>{'overview'};

  @override
  void didUpdateWidget(covariant AppShell oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.location != widget.location) {
      for (final _NavGroup group in _navGroups()) {
        if (group.items.any(
          (_NavItem item) => item.path == widget.location,
        )) {
          _expanded.add(group.id);
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppStrings s = AppLocalizations.of(context);
    final ThemeMode themeMode = ref.watch(themeModeProvider);
    final Locale locale = ref.watch(localeProvider);
    final AppUser? user = ref.read(currentUserProvider);
    final ThemeData theme = Theme.of(context);
    final bool isWide = MediaQuery.sizeOf(context).width >= 900;
    final List<_NavGroup> groups = _navGroups()
        .map(
          (_NavGroup group) => _NavGroup(
            group.id,
            group.icon,
            group.label,
            group.items
                .where((_NavItem item) => _allowed(item, user))
                .toList(growable: false),
          ),
        )
        .where((_NavGroup group) => group.items.isNotEmpty)
        .toList(growable: false);
    final List<_NavItem> allItems = groups
        .expand((_NavGroup group) => group.items)
        .toList(growable: false);
    final List<_NavItem> mobileItems = _mobileNav
        .where((_NavItem item) => _allowed(item, user))
        .toList(growable: false);
    final Set<String> mobilePaths = mobileItems
        .map((_NavItem item) => item.path)
        .toSet();
    final List<_NavItem> moreItems = allItems
        .where((_NavItem item) => !mobilePaths.contains(item.path))
        .toList(growable: false);
    final _NavItem current = allItems.firstWhere(
      (_NavItem item) => item.path == widget.location,
      orElse: () => allItems.isEmpty
          ? const _NavItem(
              AppRoutes.dashboard,
              Icons.dashboard_outlined,
              _dashboardLabel,
            )
          : allItems.first,
    );
    final int railIndex = mobileItems.indexWhere(
      (_NavItem item) => item.path == widget.location,
    );

    return Scaffold(
      drawer: isWide
          ? null
          : Drawer(
              child: SafeArea(
                child: _SidebarBody(
                  groups: groups,
                  currentPath: widget.location,
                  collapsed: false,
                  showCollapse: false,
                  expanded: _expanded,
                  onToggleGroup: (String id) => setState(() {
                    if (_expanded.contains(id)) {
                      _expanded.remove(id);
                    } else {
                      _expanded.add(id);
                    }
                  }),
                  onToggleCollapsed: null,
                  onSelect: (String path) {
                    Navigator.of(context).pop();
                    context.go(path);
                  },
                ),
              ),
            ),
      appBar: AppBar(
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            ClipRRect(
              borderRadius: BorderRadius.circular(7),
              child: Image.asset(
                'assets/images/muss_logo.png',
                width: 28,
                height: 28,
                fit: BoxFit.contain,
                semanticLabel: s.appName,
              ),
            ),
            const SizedBox(width: 10),
            Flexible(
              child: Text(
                '${s.appName} · ${current.label(s)}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        actions: <Widget>[
          if (user != null && isWide)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Center(
                child: Text(
                  '${user.displayName} (${user.role.name})',
                  style: theme.textTheme.bodySmall,
                ),
              ),
            ),
          if (!isWide)
            PopupMenuButton<String>(
              tooltip: s.more,
              icon: const Icon(Icons.more_vert),
              onSelected: (String path) => context.go(path),
              itemBuilder: (BuildContext context) => <PopupMenuEntry<String>>[
                for (final _NavItem item in moreItems)
                  PopupMenuItem<String>(
                    value: item.path,
                    height: 40,
                    child: Row(
                      children: <Widget>[
                        Icon(
                          item.icon,
                          size: 20,
                          color: item.path == widget.location
                              ? theme.colorScheme.primary
                              : null,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            item.label(s),
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontWeight: item.path == widget.location
                                  ? FontWeight.w700
                                  : FontWeight.w500,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          if (user != null)
            IconButton(
              tooltip: s.signOut,
              icon: const Icon(Icons.logout),
              onPressed: () async {
                await ref.read(localAuthServiceProvider).signOut();
                ref.read(currentUserProvider.notifier).setUser(null);
                ref.invalidate(authGateProvider);
              },
            ),
          IconButton(
            tooltip: s.language,
            icon: Icon(
              AppLocalizations.isArabic(locale)
                  ? Icons.language
                  : Icons.translate,
            ),
            onPressed: () {
              final Locale next = AppLocalizations.isArabic(locale)
                  ? AppLocalizations.english
                  : AppLocalizations.arabic;
              ref.read(localeProvider.notifier).setLocale(next);
            },
          ),
          IconButton(
            tooltip: s.darkMode,
            icon: Icon(
              themeMode == ThemeMode.dark ? Icons.light_mode : Icons.dark_mode,
            ),
            onPressed: () {
              final ThemeMode next = themeMode == ThemeMode.dark
                  ? ThemeMode.light
                  : ThemeMode.dark;
              ref.read(themeModeProvider.notifier).setThemeMode(next);
            },
          ),
        ],
      ),
      body: isWide
          ? Row(
              children: <Widget>[
                // Compact primary-module rail complements the grouped sidebar
                // with one-tap access to the most frequent destinations.
                NavigationRail(
                  selectedIndex: railIndex == -1 ? 0 : railIndex,
                  onDestinationSelected: (int index) =>
                      context.go(mobileItems[index].path),
                  labelType: NavigationRailLabelType.none,
                  minWidth: 64,
                  backgroundColor: theme.colorScheme.surface,
                  destinations: mobileItems
                      .map(
                        (_NavItem item) => NavigationRailDestination(
                          icon: Icon(item.icon),
                          selectedIcon: Icon(
                            item.icon,
                            color: AppColors.primaryBlueLight,
                          ),
                          label: Text(item.label(s)),
                        ),
                      )
                      .toList(growable: false),
                ),
                VerticalDivider(width: 1, color: theme.dividerColor),
                AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  curve: Curves.easeOutCubic,
                  width: _collapsed ? 76 : 248,
                  decoration: BoxDecoration(
                    color: theme.colorScheme.surface,
                    border: BorderDirectional(
                      end: BorderSide(color: theme.dividerColor),
                    ),
                  ),
                  child: _SidebarBody(
                    groups: groups,
                    currentPath: widget.location,
                    collapsed: _collapsed,
                    showCollapse: true,
                    expanded: _expanded,
                    onToggleGroup: (String id) => setState(() {
                      if (_expanded.contains(id)) {
                        _expanded.remove(id);
                      } else {
                        _expanded.add(id);
                      }
                    }),
                    onToggleCollapsed: () =>
                        setState(() => _collapsed = !_collapsed),
                    onSelect: (String path) => context.go(path),
                  ),
                ),
                Expanded(child: widget.child),
              ],
            )
          : Column(
              children: <Widget>[
                Expanded(child: widget.child),
                NavigationBar(
                  selectedIndex: railIndex == -1 ? 0 : railIndex,
                  onDestinationSelected: (int index) =>
                      context.go(mobileItems[index].path),
                  destinations: mobileItems
                      .map(
                        (_NavItem item) => NavigationDestination(
                          icon: Icon(item.icon),
                          selectedIcon: Icon(
                            item.icon,
                            color: AppColors.primaryBlueLight,
                          ),
                          label: item.label(s),
                        ),
                      )
                      .toList(growable: false),
                ),
              ],
            ),
    );
  }
}

class _SidebarBody extends StatelessWidget {
  const _SidebarBody({
    required this.groups,
    required this.currentPath,
    required this.collapsed,
    required this.showCollapse,
    required this.expanded,
    required this.onToggleGroup,
    required this.onToggleCollapsed,
    required this.onSelect,
  });

  final List<_NavGroup> groups;
  final String currentPath;
  final bool collapsed;
  final bool showCollapse;
  final Set<String> expanded;
  final void Function(String id) onToggleGroup;
  final VoidCallback? onToggleCollapsed;
  final void Function(String path) onSelect;

  @override
  Widget build(BuildContext context) {
    final AppStrings s = AppLocalizations.of(context);
    final ThemeData theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Padding(
          padding: EdgeInsets.fromLTRB(
            collapsed ? 14 : 18,
            16,
            collapsed ? 14 : 10,
            10,
          ),
          child: Row(
            mainAxisAlignment: collapsed
                ? MainAxisAlignment.center
                : MainAxisAlignment.start,
            children: <Widget>[
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: Image.asset(
                  'assets/images/muss_logo.png',
                  width: 36,
                  height: 36,
                  fit: BoxFit.contain,
                  semanticLabel: s.appName,
                ),
              ),
              if (!collapsed) ...<Widget>[
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        s.appName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w900,
                          color: theme.colorScheme.primary,
                        ),
                      ),
                      Text(
                        s.tagline,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
              ],
              if (showCollapse)
                IconButton(
                  tooltip: collapsed ? s.expandSidebar : s.collapseSidebar,
                  onPressed: onToggleCollapsed,
                  icon: Icon(
                    collapsed
                        ? Icons.keyboard_double_arrow_right
                        : Icons.keyboard_double_arrow_left,
                    size: 20,
                  ),
                ),
            ],
          ),
        ),
        Divider(height: 1, color: theme.dividerColor),
        Expanded(
          child: ListView(
            padding: EdgeInsets.symmetric(
              horizontal: collapsed ? 10 : 12,
              vertical: 10,
            ),
            children: <Widget>[
              for (final _NavGroup group in groups) ...<Widget>[
                if (collapsed)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Column(
                      children: group.items
                          .map(
                            (_NavItem item) => Padding(
                              padding: const EdgeInsets.symmetric(vertical: 2),
                              child: Tooltip(
                                message: item.label(s),
                                child: _SidebarIconButton(
                                  item: item,
                                  selected: item.path == currentPath,
                                  onTap: () => onSelect(item.path),
                                ),
                              ),
                            ),
                          )
                          .toList(growable: false),
                    ),
                  )
                else ...<Widget>[
                  Padding(
                    padding: const EdgeInsets.only(top: 6, bottom: 2),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(8),
                      onTap: () => onToggleGroup(group.id),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 7,
                        ),
                        child: Row(
                          children: <Widget>[
                            Icon(
                              group.icon,
                              size: 16,
                              color: AppColors.mutedLight,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                group.label(s).toUpperCase(),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.labelSmall?.copyWith(
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 0.6,
                                  color: AppColors.mutedLight,
                                ),
                              ),
                            ),
                            Icon(
                              expanded.contains(group.id)
                                  ? Icons.expand_less
                                  : Icons.expand_more,
                              size: 18,
                              color: AppColors.mutedLight,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  if (expanded.contains(group.id))
                    ...group.items.map(
                      (_NavItem item) => Padding(
                        padding: const EdgeInsets.only(bottom: 2),
                        child: _SidebarItemButton(
                          item: item,
                          selected: item.path == currentPath,
                          onTap: () => onSelect(item.path),
                        ),
                      ),
                    ),
                ],
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _SidebarIconButton extends StatelessWidget {
  const _SidebarIconButton({
    required this.item,
    required this.selected,
    required this.onTap,
  });

  final _NavItem item;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Material(
      color: selected
          ? theme.colorScheme.primary.withValues(alpha: 0.12)
          : Colors.transparent,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: SizedBox(
          width: 46,
          height: 42,
          child: Icon(
            item.icon,
            size: 21,
            color: selected
                ? theme.colorScheme.primary
                : theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ),
    );
  }
}

class _SidebarItemButton extends StatelessWidget {
  const _SidebarItemButton({
    required this.item,
    required this.selected,
    required this.onTap,
  });

  final _NavItem item;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final AppStrings s = AppLocalizations.of(context);
    final ThemeData theme = Theme.of(context);
    final Color active = theme.colorScheme.primary;
    return Material(
      color: selected ? active.withValues(alpha: 0.11) : Colors.transparent,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
          child: Row(
            children: <Widget>[
              Icon(
                item.icon,
                size: 19,
                color: selected ? active : theme.colorScheme.onSurfaceVariant,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  item.label(s),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: selected ? FontWeight.w800 : FontWeight.w500,
                    color: selected ? active : theme.colorScheme.onSurface,
                  ),
                ),
              ),
              if (selected)
                Container(
                  width: 6,
                  height: 6,
                  decoration: BoxDecoration(
                    color: active,
                    shape: BoxShape.circle,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
