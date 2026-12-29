// ignore_for_file: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:muss/domain/entities/commerce.dart';
import 'package:muss/domain/entities/organization.dart';
import 'package:muss/presentation/features/accounting/accounting_hub_screen.dart';
import 'package:muss/presentation/features/accounts/accounts_screen.dart';
import 'package:muss/presentation/features/assets/assets_screen.dart';
import 'package:muss/presentation/features/budgets/budgets_screen.dart';
import 'package:muss/presentation/features/cash/cash_screen.dart';
import 'package:muss/presentation/features/contacts/contacts_screen.dart';
import 'package:muss/presentation/features/dashboard/dashboard_screen.dart';
import 'package:muss/presentation/features/directory/directory_screens.dart';
import 'package:muss/presentation/features/documents/documents_screen.dart';
import 'package:muss/presentation/features/expenses/expenses_revenue_screen.dart';
import 'package:muss/presentation/features/inventory/inventory_screen.dart';
import 'package:muss/presentation/features/journal/journal_screen.dart';
import 'package:muss/presentation/features/payroll/payroll_screen.dart';
import 'package:muss/presentation/features/pos/pos_screen.dart';
import 'package:muss/presentation/features/reports/reports_screen.dart';
import 'package:muss/presentation/features/settings/settings_screen.dart';
import 'package:muss/presentation/features/templates/templates_screen.dart';
import 'package:muss/presentation/features/warehouses/warehouses_screen.dart';
import 'package:muss/presentation/providers/app_providers.dart';
import 'package:muss/presentation/providers/update_providers.dart';
import 'package:muss/presentation/shell/app_shell.dart';

abstract final class AppRoutes {
  static const String dashboard = '/';
  static const String pos = '/pos';
  static const String sales = '/sales';
  static const String purchases = '/purchases';
  static const String customers = '/customers';
  static const String suppliers = '/suppliers';
  static const String contacts = '/contacts';
  static const String inventory = '/inventory';
  static const String warehouses = '/warehouses';
  static const String cash = '/cash';
  static const String expenses = '/expenses';
  static const String accounting = '/accounting';
  static const String accounts = '/accounts';
  static const String journal = '/journal';
  static const String generalLedger = '/general-ledger';
  static const String reports = '/reports';
  static const String payroll = '/payroll';
  static const String assets = '/assets';
  static const String employees = '/employees';
  static const String budgets = '/budgets';
  static const String costCenters = '/cost-centers';
  static const String branches = '/branches';
  static const String users = '/users';
  static const String templates = '/templates';
  static const String settings = '/settings';
  static const String help = '/help';

  static const List<String> all = <String>[
    dashboard,
    pos,
    sales,
    purchases,
    customers,
    suppliers,
    contacts,
    inventory,
    warehouses,
    cash,
    expenses,
    accounting,
    accounts,
    journal,
    generalLedger,
    reports,
    payroll,
    assets,
    employees,
    budgets,
    costCenters,
    branches,
    users,
    templates,
    settings,
    help,
  ];
}

/// Permission required to view each route. `null` means always accessible.
String? requiredPermission(String path) => switch (path) {
  AppRoutes.dashboard => Permissions.dashboardView,
  AppRoutes.pos => Permissions.salesCreate,
  AppRoutes.sales => Permissions.salesView,
  AppRoutes.purchases => Permissions.purchaseView,
  AppRoutes.customers => Permissions.salesView,
  AppRoutes.suppliers => Permissions.purchaseView,
  AppRoutes.contacts => Permissions.salesView,
  AppRoutes.inventory => Permissions.inventoryView,
  AppRoutes.warehouses => Permissions.inventoryView,
  AppRoutes.cash => Permissions.cashView,
  AppRoutes.expenses => Permissions.cashView,
  AppRoutes.accounting => Permissions.accountView,
  AppRoutes.accounts => Permissions.accountView,
  AppRoutes.journal => Permissions.journalView,
  AppRoutes.generalLedger => Permissions.accountView,
  AppRoutes.reports => Permissions.reportsView,
  AppRoutes.payroll => Permissions.payrollManage,
  AppRoutes.assets => Permissions.assetManage,
  AppRoutes.employees => Permissions.payrollManage,
  AppRoutes.budgets => Permissions.reportsView,
  AppRoutes.costCenters => Permissions.accountView,
  AppRoutes.branches => Permissions.settingsManage,
  AppRoutes.users => Permissions.settingsManage,
  AppRoutes.templates => Permissions.settingsManage,
  AppRoutes.settings => Permissions.settingsManage,
  AppRoutes.help => null,
  _ => null,
};

final appRouterProvider = Provider<GoRouter>((ref) {
  // Rebuild the router when the authenticated user changes so route guards
  // re-evaluate immediately.
  ref.watch(currentUserProvider);
  return createAppRouter(
    ref,
    navigatorKey: ref.watch(updateNavigatorKeyProvider),
  );
});

DateTime? _parseDate(String? raw) {
  if (raw == null || raw.isEmpty) return null;
  return DateTime.tryParse(raw);
}

GoRouter createAppRouter(Ref ref, {GlobalKey<NavigatorState>? navigatorKey}) {
  return GoRouter(
    navigatorKey: navigatorKey,
    initialLocation: AppRoutes.dashboard,
    routes: <RouteBase>[
      ShellRoute(
        builder: (BuildContext context, GoRouterState state, Widget child) =>
            AppShell(location: state.matchedLocation, child: child),
        routes: <GoRoute>[
          GoRoute(
            path: AppRoutes.dashboard,
            builder: (_, _) => const DashboardScreen(),
          ),
          GoRoute(path: AppRoutes.pos, builder: (_, _) => const PosScreen()),
          GoRoute(
            path: AppRoutes.sales,
            builder: (_, _) => const DocumentsScreen(kind: 'sales'),
          ),
          GoRoute(
            path: AppRoutes.purchases,
            builder: (_, _) => const DocumentsScreen(kind: 'purchase'),
          ),
          GoRoute(
            path: AppRoutes.customers,
            builder: (_, _) =>
                const ContactsScreen(kindFilter: ContactKind.customer),
          ),
          GoRoute(
            path: AppRoutes.suppliers,
            builder: (_, _) =>
                const ContactsScreen(kindFilter: ContactKind.supplier),
          ),
          GoRoute(
            path: AppRoutes.contacts,
            builder: (_, _) => const ContactsScreen(),
          ),
          GoRoute(
            path: AppRoutes.inventory,
            builder: (_, _) => const InventoryScreen(),
          ),
          GoRoute(
            path: AppRoutes.warehouses,
            builder: (_, _) => const WarehousesScreen(),
          ),
          GoRoute(path: AppRoutes.cash, builder: (_, _) => const CashScreen()),
          GoRoute(
            path: AppRoutes.expenses,
            builder: (_, _) => const ExpensesRevenueScreen(),
          ),
          GoRoute(
            path: AppRoutes.accounting,
            builder: (_, _) => const AccountingHubScreen(),
          ),
          GoRoute(
            path: AppRoutes.accounts,
            builder: (_, _) => const AccountsScreen(),
          ),
          GoRoute(
            path: AppRoutes.journal,
            builder: (_, _) => const JournalScreen(),
          ),
          GoRoute(
            path: AppRoutes.generalLedger,
            builder: (_, _) =>
                const ReportsScreen(initialReportId: 'general_ledger'),
          ),
          GoRoute(
            path: AppRoutes.reports,
            builder: (BuildContext context, GoRouterState state) {
              final Map<String, String> query = state.uri.queryParameters;
              return ReportsScreen(
                initialReportId: query['report'],
                initialFrom: _parseDate(query['from']),
                initialTo: _parseDate(query['to']),
                initialBranchId: query['branch'],
              );
            },
          ),
          GoRoute(
            path: AppRoutes.payroll,
            builder: (_, _) => const PayrollScreen(),
          ),
          GoRoute(
            path: AppRoutes.assets,
            builder: (_, _) => const AssetsScreen(),
          ),
          GoRoute(
            path: AppRoutes.employees,
            builder: (_, _) => const EmployeesScreen(),
          ),
          GoRoute(
            path: AppRoutes.budgets,
            builder: (_, _) => const BudgetsScreen(),
          ),
          GoRoute(
            path: AppRoutes.costCenters,
            builder: (_, _) => const CostCentersScreen(),
          ),
          GoRoute(
            path: AppRoutes.branches,
            builder: (_, _) => const BranchesScreen(),
          ),
          GoRoute(
            path: AppRoutes.users,
            builder: (_, _) => const UsersPermissionsScreen(),
          ),
          GoRoute(
            path: AppRoutes.templates,
            builder: (_, _) => const TemplatesScreen(),
          ),
          GoRoute(
            path: AppRoutes.settings,
            builder: (_, _) => const SettingsScreen(),
          ),
          GoRoute(path: AppRoutes.help, builder: (_, _) => const HelpScreen()),
        ],
      ),
    ],
    redirect: (BuildContext context, GoRouterState state) {
      final AppUser? user = ref.read(currentUserProvider);
      final String? permission = requiredPermission(state.matchedLocation);
      if (user != null && permission != null && !user.has(permission)) {
        return AppRoutes.dashboard;
      }
      return null;
    },
  );
}
