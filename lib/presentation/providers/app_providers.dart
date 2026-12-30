// ignore_for_file: deprecated_member_use
import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:muss/core/l10n/app_localizations.dart';
import 'package:muss/core/storage/storage.dart';
import 'package:muss/core/utils/id.dart';
import 'package:muss/data/auth/auth_service.dart';
import 'package:muss/data/auth/local_auth_service.dart';
import 'package:muss/data/backup/backup_service.dart';
import 'package:muss/data/remote/backend_client.dart';
import 'package:muss/data/storage/sqlite_storage.dart';
import 'package:muss/data/sync/outbox_service.dart';
import 'package:muss/domain/accounting/financial_statements.dart';
import 'package:muss/domain/accounting/inventory_service.dart';
import 'package:muss/domain/accounting/journal_engine.dart';
import 'package:muss/domain/accounting/tax_engine.dart';
import 'package:muss/domain/dashboard/dashboard_service.dart';
import 'package:muss/domain/entities/accounting.dart';
import 'package:muss/domain/entities/commerce.dart';
import 'package:muss/domain/entities/organization.dart';
import 'package:muss/domain/services/budget_service.dart';
import 'package:muss/domain/services/document_service.dart';
import 'package:muss/domain/services/expense_service.dart';
import 'package:muss/domain/services/extended_service.dart';
import 'package:muss/domain/services/fixed_asset_service.dart';
import 'package:muss/domain/services/payment_service.dart';
import 'package:muss/domain/services/payroll_service.dart';
import 'package:muss/domain/services/setup_service.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

final idGeneratorProvider = Provider<IdGenerator>((_) => const IdGenerator());

final storageProvider = FutureProvider<Storage>((ref) async {
  final Directory directory = await getApplicationDocumentsDirectory();
  final SqliteStorage storage = await SqliteStorage.open(directory.path);
  ref.onDispose(() => unawaited(storage.close()));
  return storage;
});

final outboxProvider = Provider<OutboxService>(
  (ref) => OutboxService(ref.watch(idGeneratorProvider)),
);

final journalEngineProvider = Provider<JournalEngine>(
  (ref) => JournalEngine(
    ref.watch(idGeneratorProvider),
    recorder: ref.watch(outboxProvider),
  ),
);

final inventoryServiceProvider = Provider<InventoryService>(
  (ref) => InventoryService(ref.watch(idGeneratorProvider)),
);

final documentServiceProvider = Provider<DocumentService>(
  (ref) => DocumentService(
    ref.watch(idGeneratorProvider),
    journalEngine: ref.watch(journalEngineProvider),
    inventoryService: ref.watch(inventoryServiceProvider),
    recorder: ref.watch(outboxProvider),
  ),
);

final paymentServiceProvider = Provider<PaymentService>(
  (ref) => PaymentService(
    ref.watch(idGeneratorProvider),
    journalEngine: ref.watch(journalEngineProvider),
    recorder: ref.watch(outboxProvider),
  ),
);

final expenseServiceProvider = Provider<ExpenseService>(
  (ref) => ExpenseService(
    ref.watch(idGeneratorProvider),
    journalEngine: ref.watch(journalEngineProvider),
  ),
);
final extendedServiceProvider = Provider<ExtendedService>(
  (ref) => ExtendedService(
    ref.watch(idGeneratorProvider),
    journalEngine: ref.watch(journalEngineProvider),
    inventoryService: ref.watch(inventoryServiceProvider),
    statements: ref.watch(statementsProvider),
  ),
);


/// Bumped after any local mutation so feature lists and the dashboard refresh.
class DataRevisionNotifier extends Notifier<int> {
  @override
  int build() => 0;

  void bump() => state = state + 1;
}

final dataRevisionProvider = NotifierProvider<DataRevisionNotifier, int>(
  DataRevisionNotifier.new,
);

final payrollServiceProvider = Provider<PayrollService>(
  (ref) => PayrollService(
    ref.watch(idGeneratorProvider),
    journalEngine: ref.watch(journalEngineProvider),
  ),
);

final fixedAssetServiceProvider = Provider<FixedAssetService>(
  (ref) => FixedAssetService(
    ref.watch(idGeneratorProvider),
    journalEngine: ref.watch(journalEngineProvider),
  ),
);

final setupServiceProvider = Provider<SetupService>(
  (ref) => SetupService(ref.watch(idGeneratorProvider)),
);

final taxEngineProvider = Provider<TaxEngine>((_) => const TaxEngine());

final statementsProvider = Provider<FinancialStatementService>(
  (_) => const FinancialStatementService(),
);

final dashboardServiceProvider = Provider<DashboardService>(
  (ref) => DashboardService(ref.watch(statementsProvider)),
);

class DashboardFilterNotifier extends Notifier<DashboardFilter> {
  @override
  DashboardFilter build() => const DashboardFilter();

  void setPreset(DashboardPeriodPreset preset) => state = DashboardFilter(
    preset: preset,
    branchId: state.branchId,
    warehouseId: state.warehouseId,
    fiscalPeriodId: state.fiscalPeriodId,
    chartRange: state.chartRange,
  );

  void setBranch(String? branchId) => state = DashboardFilter(
    preset: state.preset,
    branchId: branchId,
    warehouseId: state.warehouseId,
    fiscalPeriodId: state.fiscalPeriodId,
    chartRange: state.chartRange,
  );

  void setWarehouse(String? warehouseId) => state = DashboardFilter(
    preset: state.preset,
    branchId: state.branchId,
    warehouseId: warehouseId,
    fiscalPeriodId: state.fiscalPeriodId,
    chartRange: state.chartRange,
  );

  void setFiscalPeriod(String? fiscalPeriodId) => state = DashboardFilter(
    preset: state.preset,
    branchId: state.branchId,
    warehouseId: state.warehouseId,
    fiscalPeriodId: fiscalPeriodId,
    chartRange: state.chartRange,
  );

  void setChartRange(ChartRange range) => state = DashboardFilter(
    preset: state.preset,
    branchId: state.branchId,
    warehouseId: state.warehouseId,
    fiscalPeriodId: state.fiscalPeriodId,
    chartRange: range,
  );
}

final dashboardFilterProvider =
    NotifierProvider<DashboardFilterNotifier, DashboardFilter>(
      DashboardFilterNotifier.new,
    );

final dashboardSnapshotProvider = FutureProvider<DashboardSnapshot?>((
  ref,
) async {
  final Storage storage = await ref.watch(storageProvider.future);
  final Organization? org = await ref.watch(activeOrganizationProvider.future);
  if (org == null) return null;
  // Any local mutation bumps this revision so dashboard figures refresh.
  ref.watch(dataRevisionProvider);
  final DashboardFilter filter = ref.watch(dashboardFilterProvider);
  return ref
      .watch(dashboardServiceProvider)
      .build(storage, organization: org, filter: filter);
});

final dashboardSearchProvider =
    FutureProvider.family<List<DashboardSearchResult>, String>((
      ref,
      query,
    ) async {
      if (query.trim().length < 2) return const <DashboardSearchResult>[];
      final Storage storage = await ref.watch(storageProvider.future);
      final Organization? org = await ref.watch(
        activeOrganizationProvider.future,
      );
      if (org == null) return const <DashboardSearchResult>[];
      return ref
          .read(dashboardServiceProvider)
          .search(storage, organization: org, query: query);
    });

final branchesProvider = FutureProvider<List<Branch>>((ref) async {
  final Storage storage = await ref.watch(storageProvider.future);
  final Organization? org = await ref.watch(activeOrganizationProvider.future);
  if (org == null) return const <Branch>[];
  final List<Map<String, Object?>> rows = await storage.query(
    'branches',
    where: 'organization_id = ? AND is_active = 1',
    whereArgs: <Object?>[org.id],
    orderBy: 'name ASC',
  );
  return rows.map(Branch.fromMap).toList(growable: false);
});

final warehousesProvider = FutureProvider<List<Warehouse>>((ref) async {
  final Storage storage = await ref.watch(storageProvider.future);
  final Organization? org = await ref.watch(activeOrganizationProvider.future);
  if (org == null) return const <Warehouse>[];
  ref.watch(dataRevisionProvider);
  final List<Map<String, Object?>> rows = await storage.query(
    'warehouses',
    where: 'organization_id = ? AND is_active = 1',
    whereArgs: <Object?>[org.id],
    orderBy: 'name ASC',
  );
  return rows.map(Warehouse.fromMap).toList(growable: false);
});

final financialPeriodsProvider = FutureProvider<List<FinancialPeriod>>((
  ref,
) async {
  final Storage storage = await ref.watch(storageProvider.future);
  final Organization? org = await ref.watch(activeOrganizationProvider.future);
  if (org == null) return const <FinancialPeriod>[];
  ref.watch(dataRevisionProvider);
  final List<Map<String, Object?>> rows = await storage.query(
    'financial_periods',
    where: 'organization_id = ?',
    whereArgs: <Object?>[org.id],
    orderBy: 'start_date DESC',
  );
  return rows.map(FinancialPeriod.fromMap).toList(growable: false);
});

final budgetServiceProvider = Provider<BudgetService>(
  (ref) => BudgetService(
    ref.watch(idGeneratorProvider),
    ref.watch(statementsProvider),
  ),
);

final backupServiceProvider = Provider<BackupService>(
  (_) => const BackupService(),
);

final secureStorageProvider = Provider<FlutterSecureStorage>(
  (_) => const FlutterSecureStorage(),
);

final localAuthServiceProvider = Provider<LocalAuthService>(
  (_) => const LocalAuthService(),
);

class BackendConfig {
  const BackendConfig({required this.baseUrl, required this.anonKey});

  final String baseUrl;
  final String anonKey;
}

final backendConfigProvider = FutureProvider<BackendConfig?>((ref) async {
  final FlutterSecureStorage storage = ref.watch(secureStorageProvider);
  final String? url = await storage.read(key: 'muss_backend_url');
  final String? key = await storage.read(key: 'muss_anon_key');
  if (url == null || url.trim().isEmpty || key == null || key.trim().isEmpty) {
    return null;
  }
  return BackendConfig(baseUrl: url.trim(), anonKey: key.trim());
});

Future<BackendClient?> createConfiguredBackend(WidgetRef ref) async {
  final BackendConfig? config = await ref.read(backendConfigProvider.future);
  if (config == null) return null;
  final BackendClient client = BackendClient(
    baseUrl: config.baseUrl,
    anonKey: config.anonKey,
  );
  final AuthService auth = AuthService(
    baseUrl: config.baseUrl,
    anonKey: config.anonKey,
    secureStorage: ref.read(secureStorageProvider),
  );
  client.accessToken = (await auth.restoreSession())?.accessToken;
  return client;
}

final organizationsProvider = FutureProvider<List<Organization>>((ref) async {
  final Storage storage = await ref.watch(storageProvider.future);
  return ref.watch(setupServiceProvider).organizations(storage);
});

final activeOrganizationProvider = FutureProvider<Organization?>((ref) async {
  final Storage storage = await ref.watch(storageProvider.future);
  final SetupService setup = ref.watch(setupServiceProvider);
  final String? activeId = await setup.activeOrganizationId(storage);
  final List<Organization> all = await setup.organizations(storage);
  if (activeId != null) {
    for (final Organization org in all) {
      if (org.id == activeId) return org;
    }
  }
  return all.isEmpty ? null : all.first;
});

/// Returns true when the active organization has password-protected users
/// and no valid persisted local session exists.
final authGateProvider = FutureProvider<bool>((ref) async {
  final Storage storage = await ref.watch(storageProvider.future);
  final Organization? org = await ref.watch(activeOrganizationProvider.future);
  if (org == null) return false;
  final LocalAuthService auth = ref.watch(localAuthServiceProvider);
  if (!await auth.requiresSignIn(storage, org.id)) return false;
  final AppUser? restored = await auth.restoreSession(storage, org);
  return restored == null;
});

class CurrentUserNotifier extends Notifier<AppUser?> {
  @override
  AppUser? build() {
    unawaited(_restore());
    return null;
  }

  Future<void> _restore() async {
    try {
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      final String? stored = prefs.getString(LocalAuthService.sessionKey);
      if (stored == null || stored.isEmpty) return;
      final Storage storage = await ref.read(storageProvider.future);
      final Organization? org = await ref.read(
        activeOrganizationProvider.future,
      );
      final AppUser? user = await ref
          .read(localAuthServiceProvider)
          .restoreSession(storage, org);
      if (user != null) state = user;
    } on Exception {
      // A corrupt or stale persisted session is treated as signed out.
    }
  }

  void setUser(AppUser? user) => state = user;
}

final currentUserProvider = NotifierProvider<CurrentUserNotifier, AppUser?>(
  CurrentUserNotifier.new,
);

class LocaleNotifier extends Notifier<Locale> {
  static const String _prefKey = 'muss_locale';

  @override
  Locale build() {
    unawaited(_load());
    return AppLocalizations.arabic;
  }

  Future<void> _load() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final String? code = prefs.getString(_prefKey);
    if (code != null && (code == 'en' || code == 'ar')) {
      state = Locale(code);
    }
  }

  Future<void> setLocale(Locale locale) async {
    state = locale;
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.setString(_prefKey, locale.languageCode);
  }
}

final localeProvider = NotifierProvider<LocaleNotifier, Locale>(
  LocaleNotifier.new,
);

class ThemeModeNotifier extends Notifier<ThemeMode> {
  static const String _prefKey = 'muss_theme_mode';

  @override
  ThemeMode build() {
    unawaited(_load());
    return ThemeMode.system;
  }

  Future<void> _load() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final String? value = prefs.getString(_prefKey);
    if (value != null) {
      state = ThemeMode.values.firstWhere(
        (ThemeMode m) => m.name == value,
        orElse: () => ThemeMode.system,
      );
    }
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    state = mode;
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.setString(_prefKey, mode.name);
  }
}

final themeModeProvider = NotifierProvider<ThemeModeNotifier, ThemeMode>(
  ThemeModeNotifier.new,
);
