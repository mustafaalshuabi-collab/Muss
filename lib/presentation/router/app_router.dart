// ignore_for_file: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:muss/core/l10n/app_localizations.dart';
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
import 'package:muss/presentation/features/modules/module_definitions.dart';
import 'package:muss/presentation/features/modules/module_screen.dart';
import 'package:muss/presentation/features/payroll/payroll_screen.dart';
import 'package:muss/presentation/features/pos/pos_screen.dart';
import 'package:muss/presentation/features/reports/reports_screen.dart';
import 'package:muss/presentation/features/settings/settings_screen.dart';
import 'package:muss/presentation/features/templates/templates_screen.dart';
import 'package:muss/presentation/features/warehouses/warehouses_screen.dart';
import 'package:muss/presentation/features/workflows/workflow_screens.dart';
import 'package:muss/presentation/providers/app_providers.dart';
import 'package:muss/presentation/providers/update_providers.dart';
import 'package:muss/presentation/shell/app_shell.dart';

abstract final class AppRoutes {
  // Dashboard
  static const String dashboard = '/';
  static const String businessOverview = '/business-overview';

  // Sales
  static const String sales = '/sales';
  static const String salesReturns = '/sales/returns';
  static const String quotations = '/sales/quotations';
  static const String salesOrders = '/sales/orders';
  static const String customers = '/customers';
  static const String customerPayments = '/customer-payments';
  static const String customerStatements = '/sales/customer-statements';

  // POS
  static const String pos = '/pos';
  static const String posSessions = '/pos/sessions';
  static const String posDevices = '/pos/devices';
  static const String posCashiers = '/pos/cashiers';

  // Inventory
  static const String inventory = '/inventory';
  static const String productCategories = '/inventory/categories';
  static const String brands = '/inventory/brands';
  static const String units = '/inventory/units';
  static const String warehouses = '/inventory/warehouses';
  static const String stockTransfers = '/inventory/transfers';
  static const String stockAdjustments = '/inventory/adjustments';
  static const String stocktaking = '/inventory/stocktaking';
  static const String stockMovements = '/inventory/movements';
  static const String barcodeManagement = '/inventory/barcodes';
  static const String lowStock = '/inventory/low-stock';
  static const String expiryTracking = '/inventory/expiry';

  // Purchases
  static const String purchases = '/purchases';
  static const String purchaseReturns = '/purchases/returns';
  static const String suppliers = '/suppliers';
  static const String supplierPayments = '/purchases/payments';
  static const String purchaseOrders = '/purchases/orders';
  static const String goodsReceipts = '/purchases/goods-receipts';

  // Finance
  static const String financeExpenses = '/finance/expenses';
  static const String financeIncome = '/finance/income';
  static const String paymentVouchers = '/finance/payment-vouchers';
  static const String receiptVouchers = '/finance/receipt-vouchers';
  static const String cashboxes = '/finance/cashboxes';
  static const String bankAccounts = '/finance/bank-accounts';
  static const String financialTransfers = '/finance/transfers';
  static const String financeCashFlow = '/finance/cash-flow';

  // Accounting
  static const String accounting = '/accounting';
  static const String accounts = '/accounts';
  static const String accountingChart = '/accounting/chart';
  static const String journal = '/journal';
  static const String accountingJournal = '/accounting/journal';
  static const String generalLedger = '/general-ledger';
  static const String accountingLedger = '/accounting/general-ledger';
  static const String trialBalance = '/accounting/trial-balance';
  static const String accountStatements = '/accounting/statements';
  static const String costCenters = '/cost-centers';
  static const String accountingCostCenters = '/accounting/cost-centers';
  static const String fiscalPeriods = '/accounting/periods';
  static const String openingBalances = '/accounting/opening-balances';
  static const String closingEntries = '/accounting/closing-entries';
  static const String budgets = '/budgets';

  // HR
  static const String payroll = '/payroll';
  static const String employees = '/employees';
  static const String hrEmployees = '/hr/employees';
  static const String hrContracts = '/hr/contracts';
  static const String hrPayroll = '/hr/payroll';
  static const String salaryTransactions = '/hr/salary-transactions';
  static const String attendance = '/hr/attendance';
  static const String leaves = '/hr/leaves';
  static const String employeeLoans = '/hr/loans';
  static const String employeeAdvances = '/hr/advances';
  static const String departments = '/hr/departments';

  // Reports
  static const String reports = '/reports';
  static const String reportsSales = '/reports/sales';
  static const String reportsPurchases = '/reports/purchases';
  static const String reportsAccounting = '/reports/accounting';
  static const String reportsFinancial = '/reports/financial';
  static const String reportsCustomers = '/reports/customers';
  static const String reportsSuppliers = '/reports/suppliers';
  static const String reportsInventory = '/reports/inventory';
  static const String reportsProfitLoss = '/reports/profit-loss';
  static const String reportsBalanceSheet = '/reports/balance-sheet';
  static const String reportsCashFlow = '/reports/cash-flow';
  static const String reportsTax = '/reports/tax';
  static const String reportsHr = '/reports/hr';
  static const String reportsCustom = '/reports/custom';

  // Users & permissions
  static const String users = '/users';
  static const String roles = '/users/roles';
  static const String permissions = '/users/permissions';
  static const String activityLogs = '/users/activity';
  static const String loginHistory = '/users/login-history';

  // Branches
  static const String branches = '/branches';
  static const String branchTransfers = '/branches/transfers';
  static const String branchPerformance = '/branches/performance';

  // Templates
  static const String templates = '/templates';
  static const String templatesGeneral = '/templates/general';
  static const String templatesInvoice = '/templates/invoice';
  static const String templatesFinancial = '/templates/financial';
  static const String templatesInventory = '/templates/inventory';
  static const String templatesHr = '/templates/hr';

  // Settings
  static const String settings = '/settings';
  static const String settingsGeneral = '/settings/general';
  static const String settingsSales = '/settings/sales';
  static const String settingsPos = '/settings/pos';
  static const String settingsPurchase = '/settings/purchase';
  static const String settingsInventory = '/settings/inventory';
  static const String settingsCustomer = '/settings/customer';
  static const String settingsSupplier = '/settings/supplier';
  static const String settingsAccounting = '/settings/accounting';
  static const String settingsFinance = '/settings/finance';
  static const String settingsHr = '/settings/hr';
  static const String settingsTaxes = '/settings/taxes';
  static const String settingsPaymentMethods = '/settings/payment-methods';
  static const String settingsCustomFields = '/settings/custom-fields';
  static const String settingsElectronicInvoicing =
      '/settings/electronic-invoicing';
  static const String settingsImport = '/settings/import';
  static const String settingsExport = '/settings/export';
  static const String settingsApi = '/settings/api';
  static const String settingsPrinter = '/settings/printer';
  static const String settingsBackup = '/settings/backup';
  static const String settingsNotifications = '/settings/notifications';
  static const String settingsLanguage = '/settings/language';
  static const String settingsAppearance = '/settings/appearance';

  // Misc
  static const String assets = '/assets';
  static const String contacts = '/contacts';
  static const String cash = '/cash';
  static const String expenses = '/expenses';
  static const String help = '/help';
  static const String whatsNew = '/whats-new';
  static const String support = '/support';

  static const List<String> all = <String>[
    dashboard,
    businessOverview,
    sales,
    salesReturns,
    quotations,
    salesOrders,
    customers,
    customerPayments,
    customerStatements,
    pos,
    posSessions,
    posDevices,
    posCashiers,
    inventory,
    productCategories,
    brands,
    units,
    warehouses,
    stockTransfers,
    stockAdjustments,
    stocktaking,
    stockMovements,
    barcodeManagement,
    lowStock,
    expiryTracking,
    purchases,
    purchaseReturns,
    suppliers,
    supplierPayments,
    purchaseOrders,
    goodsReceipts,
    financeExpenses,
    financeIncome,
    paymentVouchers,
    receiptVouchers,
    cashboxes,
    bankAccounts,
    financialTransfers,
    financeCashFlow,
    accounting,
    accounts,
    accountingChart,
    journal,
    accountingJournal,
    generalLedger,
    accountingLedger,
    trialBalance,
    accountStatements,
    costCenters,
    accountingCostCenters,
    fiscalPeriods,
    openingBalances,
    closingEntries,
    budgets,
    payroll,
    employees,
    hrEmployees,
    hrContracts,
    hrPayroll,
    salaryTransactions,
    attendance,
    leaves,
    employeeLoans,
    employeeAdvances,
    departments,
    reports,
    reportsSales,
    reportsPurchases,
    reportsAccounting,
    reportsFinancial,
    reportsCustomers,
    reportsSuppliers,
    reportsInventory,
    reportsProfitLoss,
    reportsBalanceSheet,
    reportsCashFlow,
    reportsTax,
    reportsHr,
    reportsCustom,
    users,
    roles,
    permissions,
    activityLogs,
    loginHistory,
    branches,
    branchTransfers,
    branchPerformance,
    templates,
    templatesGeneral,
    templatesInvoice,
    templatesFinancial,
    templatesInventory,
    templatesHr,
    settings,
    settingsGeneral,
    settingsSales,
    settingsPos,
    settingsPurchase,
    settingsInventory,
    settingsCustomer,
    settingsSupplier,
    settingsAccounting,
    settingsFinance,
    settingsHr,
    settingsTaxes,
    settingsPaymentMethods,
    settingsCustomFields,
    settingsElectronicInvoicing,
    settingsImport,
    settingsExport,
    settingsApi,
    settingsPrinter,
    settingsBackup,
    settingsNotifications,
    settingsLanguage,
    settingsAppearance,
    assets,
    contacts,
    cash,
    expenses,
    help,
    whatsNew,
    support,
  ];
}

/// Permission required to view each route. `null` means always accessible.
String? requiredPermission(String path) {
  if (path == AppRoutes.dashboard ||
      path == AppRoutes.businessOverview ||
      path == AppRoutes.whatsNew ||
      path == AppRoutes.support ||
      path == AppRoutes.help) {
    return null;
  }
  if (path == AppRoutes.pos || path.startsWith('/pos/')) {
    return Permissions.salesCreate;
  }
  if (path == AppRoutes.sales ||
      path.startsWith('/sales/') ||
      path == AppRoutes.customers ||
      path == AppRoutes.customerPayments) {
    return Permissions.salesView;
  }
  if (path == AppRoutes.purchases ||
      path.startsWith('/purchases/') ||
      path == AppRoutes.suppliers) {
    return Permissions.purchaseView;
  }
  if (path == AppRoutes.inventory ||
      path.startsWith('/inventory/') ||
      path == AppRoutes.warehouses) {
    return Permissions.inventoryView;
  }
  if (path == AppRoutes.cash ||
      path == AppRoutes.expenses ||
      path.startsWith('/finance/')) {
    return Permissions.cashView;
  }
  if (path == AppRoutes.accounting ||
      path.startsWith('/accounting/') ||
      path == AppRoutes.accounts ||
      path == AppRoutes.journal ||
      path == AppRoutes.generalLedger ||
      path == AppRoutes.costCenters ||
      path == AppRoutes.budgets) {
    return path == AppRoutes.journal || path == AppRoutes.accountingJournal
        ? Permissions.journalView
        : Permissions.accountView;
  }
  if (path == AppRoutes.payroll ||
      path == AppRoutes.employees ||
      path.startsWith('/hr/')) {
    return Permissions.payrollManage;
  }
  if (path == AppRoutes.reports || path.startsWith('/reports/')) {
    return Permissions.reportsView;
  }
  if (path == AppRoutes.users ||
      path.startsWith('/users/') ||
      path == AppRoutes.branches ||
      path.startsWith('/branches/') ||
      path == AppRoutes.templates ||
      path.startsWith('/templates/') ||
      path == AppRoutes.settings ||
      path.startsWith('/settings/')) {
    return Permissions.settingsManage;
  }
  if (path == AppRoutes.assets) return Permissions.assetManage;
  if (path == AppRoutes.contacts) return Permissions.salesView;
  return null;
}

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

GoRoute _route(String path, Widget Function() builder) =>
    GoRoute(path: path, builder: (_, _) => builder());

GoRoute _reportRoute(String path, String category) => GoRoute(
  path: path,
  builder: (_, _) => ReportsScreen(initialCategory: category),
);

GoRoute _settingsRoute(String path, String category) => GoRoute(
  path: path,
  builder: (_, _) => SettingsCategoryScreen(category: category),
);

GoRouter createAppRouter(Ref ref, {GlobalKey<NavigatorState>? navigatorKey}) {
  return GoRouter(
    navigatorKey: navigatorKey,
    initialLocation: AppRoutes.dashboard,
    routes: <RouteBase>[
      ShellRoute(
        builder: (BuildContext context, GoRouterState state, Widget child) =>
            AppShell(location: state.matchedLocation, child: child),
        routes: <GoRoute>[
          _route(AppRoutes.dashboard, () => const DashboardScreen()),
          _route(AppRoutes.businessOverview, () => const DashboardScreen()),

          // Sales
          _route(
            AppRoutes.sales,
            () => const DocumentsScreen(kind: 'sales'),
          ),
          _route(
            AppRoutes.salesReturns,
            () => const DocumentsScreen(kind: 'sales_return'),
          ),
          _route(
            AppRoutes.quotations,
            () => const DocumentsScreen(kind: 'quotation'),
          ),
          _route(
            AppRoutes.salesOrders,
            () => const DocumentsScreen(kind: 'sales_order'),
          ),
          _route(
            AppRoutes.customers,
            () => const ContactsScreen(kindFilter: ContactKind.customer),
          ),
          _route(
            AppRoutes.customerPayments,
            () => const ModuleScreen(definition: customerPaymentsDefinition),
          ),
          _route(
            AppRoutes.customerStatements,
            () => const StatementsScreen(isSupplier: false),
          ),

          // POS
          _route(AppRoutes.pos, () => const PosScreen()),
          _route(
            AppRoutes.posSessions,
            () => const ModuleScreen(definition: posSessionsDefinition),
          ),
          _route(
            AppRoutes.posDevices,
            () => const ModuleScreen(definition: posDevicesDefinition),
          ),
          _route(AppRoutes.posCashiers, () => const CashierManagementScreen()),

          // Inventory
          _route(AppRoutes.inventory, () => const InventoryScreen()),
          _route(
            AppRoutes.productCategories,
            () => const ModuleScreen(definition: categoriesDefinition),
          ),
          _route(
            AppRoutes.brands,
            () => const ModuleScreen(definition: brandsDefinition),
          ),
          _route(
            AppRoutes.units,
            () => const ModuleScreen(definition: unitsDefinition),
          ),
          _route(AppRoutes.warehouses, () => const WarehousesScreen()),
          _route(
            AppRoutes.stockTransfers,
            () => const ModuleScreen(definition: stockTransfersDefinition),
          ),
          _route(
            AppRoutes.stockAdjustments,
            () => const ModuleScreen(definition: stockAdjustmentsDefinition),
          ),
          _route(
            AppRoutes.stocktaking,
            () => const ModuleScreen(definition: stockCountsDefinition),
          ),
          _route(
            AppRoutes.stockMovements,
            () => const ModuleScreen(definition: stockMovementsDefinition),
          ),
          _route(
            AppRoutes.barcodeManagement,
            () => const BarcodeManagementScreen(),
          ),
          _route(AppRoutes.lowStock, () => const LowStockScreen()),
          _route(
            AppRoutes.expiryTracking,
            () => const ModuleScreen(definition: stockLotsDefinition),
          ),

          // Purchases
          _route(
            AppRoutes.purchases,
            () => const DocumentsScreen(kind: 'purchase'),
          ),
          _route(
            AppRoutes.purchaseReturns,
            () => const DocumentsScreen(kind: 'purchase_return'),
          ),
          _route(
            AppRoutes.suppliers,
            () => const ContactsScreen(kindFilter: ContactKind.supplier),
          ),
          _route(
            AppRoutes.supplierPayments,
            () => const ModuleScreen(definition: supplierPaymentsDefinition),
          ),
          _route(
            AppRoutes.purchaseOrders,
            () => const DocumentsScreen(kind: 'purchase_order'),
          ),
          _route(
            AppRoutes.goodsReceipts,
            () => const ModuleScreen(definition: goodsReceiptsDefinition),
          ),

          // Finance
          _route(
            AppRoutes.financeExpenses,
            () => const ExpensesRevenueScreen(),
          ),
          _route(AppRoutes.financeIncome, () => const ExpensesRevenueScreen()),
          _route(
            AppRoutes.paymentVouchers,
            () => ModuleScreen(
              definition: voucherPaymentsDefinition(false),
            ),
          ),
          _route(
            AppRoutes.receiptVouchers,
            () => ModuleScreen(definition: voucherPaymentsDefinition(true)),
          ),
          _route(
            AppRoutes.cashboxes,
            () => const ModuleScreen(definition: cashboxesDefinition),
          ),
          _route(
            AppRoutes.bankAccounts,
            () => const ModuleScreen(definition: bankAccountsDefinition),
          ),
          _route(
            AppRoutes.financialTransfers,
            () => const ModuleScreen(definition: financialTransfersDefinition),
          ),
          _route(
            AppRoutes.financeCashFlow,
            () => const ReportsScreen(initialReportId: 'cash_flow'),
          ),
          _route(AppRoutes.cash, () => const CashScreen()),
          _route(AppRoutes.expenses, () => const ExpensesRevenueScreen()),

          // Accounting
          _route(AppRoutes.accounting, () => const AccountingHubScreen()),
          _route(AppRoutes.accounts, () => const AccountsScreen()),
          _route(AppRoutes.accountingChart, () => const AccountsScreen()),
          _route(AppRoutes.journal, () => const JournalScreen()),
          _route(AppRoutes.accountingJournal, () => const JournalScreen()),
          _route(
            AppRoutes.generalLedger,
            () => const ReportsScreen(initialReportId: 'general_ledger'),
          ),
          _route(
            AppRoutes.accountingLedger,
            () => const ReportsScreen(initialReportId: 'general_ledger'),
          ),
          _route(
            AppRoutes.trialBalance,
            () => const ReportsScreen(initialReportId: 'trial_balance'),
          ),
          _route(
            AppRoutes.accountStatements,
            () => const ReportsScreen(initialReportId: 'general_ledger'),
          ),
          _route(AppRoutes.costCenters, () => const CostCentersScreen()),
          _route(
            AppRoutes.accountingCostCenters,
            () => const CostCentersScreen(),
          ),
          _route(
            AppRoutes.fiscalPeriods,
            () => const ModuleScreen(definition: fiscalPeriodsDefinition),
          ),
          _route(
            AppRoutes.openingBalances,
            () => const OpeningBalancesScreen(),
          ),
          _route(
            AppRoutes.closingEntries,
            () => const ModuleScreen(definition: closingEntriesDefinition),
          ),
          _route(AppRoutes.budgets, () => const BudgetsScreen()),

          // HR
          _route(AppRoutes.payroll, () => const PayrollScreen()),
          _route(AppRoutes.employees, () => const EmployeesScreen()),
          _route(AppRoutes.hrEmployees, () => const EmployeesScreen()),
          _route(
            AppRoutes.hrContracts,
            () => const ModuleScreen(definition: hrContractsDefinition),
          ),
          _route(AppRoutes.hrPayroll, () => const PayrollScreen()),
          _route(
            AppRoutes.salaryTransactions,
            () => const ModuleScreen(definition: payslipsDefinition),
          ),
          _route(
            AppRoutes.attendance,
            () => const ModuleScreen(definition: attendanceDefinition),
          ),
          _route(
            AppRoutes.leaves,
            () => const ModuleScreen(definition: leavesDefinition),
          ),
          _route(
            AppRoutes.employeeLoans,
            () => const ModuleScreen(definition: employeeLoansDefinition),
          ),
          _route(
            AppRoutes.employeeAdvances,
            () => const ModuleScreen(definition: employeeAdvancesDefinition),
          ),
          _route(
            AppRoutes.departments,
            () => const ModuleScreen(definition: departmentsDefinition),
          ),

          // Reports
          GoRoute(
            path: AppRoutes.reports,
            builder: (BuildContext context, GoRouterState state) {
              final Map<String, String> query = state.uri.queryParameters;
              return ReportsScreen(
                initialReportId: query['report'],
                initialFrom: _parseDate(query['from']),
                initialTo: _parseDate(query['to']),
                initialBranchId: query['branch'],
                initialCategory: query['category'],
              );
            },
          ),
          _reportRoute(AppRoutes.reportsSales, 'sales'),
          _reportRoute(AppRoutes.reportsPurchases, 'purchase'),
          _reportRoute(AppRoutes.reportsAccounting, 'accounting'),
          _reportRoute(AppRoutes.reportsFinancial, 'financial'),
          _reportRoute(AppRoutes.reportsCustomers, 'customers'),
          _reportRoute(AppRoutes.reportsSuppliers, 'suppliers'),
          _reportRoute(AppRoutes.reportsInventory, 'inventory'),
          _route(
            AppRoutes.reportsProfitLoss,
            () => const ReportsScreen(initialReportId: 'income_statement'),
          ),
          _route(
            AppRoutes.reportsBalanceSheet,
            () => const ReportsScreen(initialReportId: 'balance_sheet'),
          ),
          _route(
            AppRoutes.reportsCashFlow,
            () => const ReportsScreen(initialReportId: 'cash_flow'),
          ),
          _reportRoute(AppRoutes.reportsTax, 'tax'),
          _reportRoute(AppRoutes.reportsHr, 'hr'),
          _reportRoute(AppRoutes.reportsCustom, 'custom'),

          // Users & permissions
          _route(AppRoutes.users, () => const UsersPermissionsScreen()),
          _route(AppRoutes.roles, () => const RolesScreen()),
          _route(AppRoutes.permissions, () => const PermissionsMatrixScreen()),
          _route(
            AppRoutes.activityLogs,
            () => const ModuleScreen(definition: auditLogsDefinition),
          ),
          _route(
            AppRoutes.loginHistory,
            () => const ModuleScreen(definition: loginHistoryDefinition),
          ),

          // Branches
          _route(AppRoutes.branches, () => const BranchesScreen()),
          _route(
            AppRoutes.branchTransfers,
            () => const ModuleScreen(definition: branchTransfersDefinition),
          ),
          _route(
            AppRoutes.branchPerformance,
            () => const BranchPerformanceScreen(),
          ),

          // Templates
          _route(AppRoutes.templates, () => const TemplatesScreen()),
          _route(
            AppRoutes.templatesGeneral,
            () => ModuleScreen(
              definition: templateCategoryDefinition(
                'general',
                (AppStrings s) => s.generalTemplates,
              ),
            ),
          ),
          _route(
            AppRoutes.templatesInvoice,
            () => ModuleScreen(
              definition: templateCategoryDefinition(
                'invoice',
                (AppStrings s) => s.invoiceTemplates,
              ),
            ),
          ),
          _route(
            AppRoutes.templatesFinancial,
            () => ModuleScreen(
              definition: templateCategoryDefinition(
                'financial',
                (AppStrings s) => s.financialTemplates,
              ),
            ),
          ),
          _route(
            AppRoutes.templatesInventory,
            () => ModuleScreen(
              definition: templateCategoryDefinition(
                'inventory',
                (AppStrings s) => s.inventoryTemplates,
              ),
            ),
          ),
          _route(
            AppRoutes.templatesHr,
            () => ModuleScreen(
              definition: templateCategoryDefinition(
                'hr',
                (AppStrings s) => s.hrTemplates,
              ),
            ),
          ),

          // Settings
          _route(AppRoutes.settings, () => const SettingsScreen()),
          _settingsRoute(AppRoutes.settingsGeneral, 'general'),
          _settingsRoute(AppRoutes.settingsSales, 'sales'),
          _settingsRoute(AppRoutes.settingsPos, 'pos'),
          _settingsRoute(AppRoutes.settingsPurchase, 'purchase'),
          _settingsRoute(AppRoutes.settingsInventory, 'inventory'),
          _settingsRoute(AppRoutes.settingsCustomer, 'customer'),
          _settingsRoute(AppRoutes.settingsSupplier, 'supplier'),
          _settingsRoute(AppRoutes.settingsAccounting, 'accounting'),
          _settingsRoute(AppRoutes.settingsFinance, 'finance'),
          _settingsRoute(AppRoutes.settingsHr, 'hr'),
          _settingsRoute(AppRoutes.settingsTaxes, 'taxes'),
          _settingsRoute(AppRoutes.settingsPaymentMethods, 'payment_methods'),
          _settingsRoute(AppRoutes.settingsCustomFields, 'custom_fields'),
          _settingsRoute(
            AppRoutes.settingsElectronicInvoicing,
            'electronic_invoicing',
          ),
          _settingsRoute(AppRoutes.settingsImport, 'import'),
          _settingsRoute(AppRoutes.settingsExport, 'export'),
          _settingsRoute(AppRoutes.settingsApi, 'api_integration'),
          _settingsRoute(AppRoutes.settingsPrinter, 'printer'),
          _settingsRoute(AppRoutes.settingsBackup, 'backup_restore'),
          _settingsRoute(AppRoutes.settingsNotifications, 'notifications'),
          _settingsRoute(AppRoutes.settingsLanguage, 'language'),
          _settingsRoute(AppRoutes.settingsAppearance, 'appearance'),

          // Misc
          _route(AppRoutes.assets, () => const AssetsScreen()),
          _route(AppRoutes.contacts, () => const ContactsScreen()),
          _route(AppRoutes.help, () => const HelpScreen()),
          _route(AppRoutes.whatsNew, () => const WhatsNewScreen()),
          _route(AppRoutes.support, () => const TechnicalSupportScreen()),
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
