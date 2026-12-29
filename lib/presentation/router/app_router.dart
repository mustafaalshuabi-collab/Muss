// ignore_for_file: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:muss/domain/entities/organization.dart';
import 'package:muss/presentation/features/accounts/accounts_screen.dart';
import 'package:muss/presentation/features/assets/assets_screen.dart';
import 'package:muss/presentation/features/budgets/budgets_screen.dart';
import 'package:muss/presentation/features/cash/cash_screen.dart';
import 'package:muss/presentation/features/contacts/contacts_screen.dart';
import 'package:muss/presentation/features/dashboard/dashboard_screen.dart';
import 'package:muss/presentation/features/documents/documents_screen.dart';
import 'package:muss/presentation/features/inventory/inventory_screen.dart';
import 'package:muss/presentation/features/journal/journal_screen.dart';
import 'package:muss/presentation/features/payroll/payroll_screen.dart';
import 'package:muss/presentation/features/reports/reports_screen.dart';
import 'package:muss/presentation/features/settings/settings_screen.dart';
import 'package:muss/presentation/providers/app_providers.dart';
import 'package:muss/presentation/providers/update_providers.dart';
import 'package:muss/presentation/shell/app_shell.dart';

abstract final class AppRoutes {
  static const String dashboard = '/';
  static const String accounts = '/accounts';
  static const String journal = '/journal';
  static const String sales = '/sales';
  static const String purchases = '/purchases';
  static const String inventory = '/inventory';
  static const String contacts = '/contacts';
  static const String cash = '/cash';
  static const String reports = '/reports';
  static const String payroll = '/payroll';
  static const String assets = '/assets';
  static const String budgets = '/budgets';
  static const String settings = '/settings';

  static const List<String> all = <String>[
    dashboard,
    accounts,
    journal,
    sales,
    purchases,
    inventory,
    contacts,
    cash,
    reports,
    payroll,
    assets,
    budgets,
    settings,
  ];
}

/// Permission required to view each route. `null` means always accessible.
String? requiredPermission(String path) => switch (path) {
  AppRoutes.dashboard => Permissions.dashboardView,
  AppRoutes.accounts => Permissions.accountView,
  AppRoutes.journal => Permissions.journalView,
  AppRoutes.sales => Permissions.salesView,
  AppRoutes.purchases => Permissions.purchaseView,
  AppRoutes.inventory => Permissions.inventoryView,
  AppRoutes.contacts => Permissions.salesView,
  AppRoutes.cash => Permissions.cashView,
  AppRoutes.reports => Permissions.reportsView,
  AppRoutes.payroll => Permissions.payrollManage,
  AppRoutes.assets => Permissions.assetManage,
  AppRoutes.budgets => Permissions.reportsView,
  AppRoutes.settings => Permissions.settingsManage,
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

GoRouter createAppRouter(
  Ref ref, {
  GlobalKey<NavigatorState>? navigatorKey,
}) {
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
          GoRoute(
            path: AppRoutes.accounts,
            builder: (_, _) => const AccountsScreen(),
          ),
          GoRoute(
            path: AppRoutes.journal,
            builder: (_, _) => const JournalScreen(),
          ),
          GoRoute(
            path: AppRoutes.sales,
            builder: (_, _) => const DocumentsScreen(kind: 'sales'),
          ),
          GoRoute(
            path: AppRoutes.purchases,
            builder: (_, _) => const DocumentsScreen(kind: 'purchase'),
          ),
          GoRoute(
            path: AppRoutes.inventory,
            builder: (_, _) => const InventoryScreen(),
          ),
          GoRoute(
            path: AppRoutes.contacts,
            builder: (_, _) => const ContactsScreen(),
          ),
          GoRoute(path: AppRoutes.cash, builder: (_, _) => const CashScreen()),
          GoRoute(
            path: AppRoutes.reports,
            builder: (_, _) => const ReportsScreen(),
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
            path: AppRoutes.budgets,
            builder: (_, _) => const BudgetsScreen(),
          ),
          GoRoute(
            path: AppRoutes.settings,
            builder: (_, _) => const SettingsScreen(),
          ),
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
