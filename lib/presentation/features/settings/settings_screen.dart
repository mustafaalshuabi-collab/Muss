// ignore_for_file: deprecated_member_use
import 'dart:io';

import 'package:decimal/decimal.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:muss/core/errors/failures.dart';
import 'package:muss/core/l10n/app_localizations.dart';
import 'package:muss/core/security/password_hasher.dart';
import 'package:muss/core/storage/storage.dart';
import 'package:muss/core/theme/app_theme.dart';
import 'package:muss/core/utils/id.dart';
import 'package:muss/data/backup/backup_service.dart';
import 'package:muss/data/remote/backend_client.dart';
import 'package:muss/data/storage/sqlite_storage.dart';
import 'package:muss/data/sync/outbox_service.dart';
import 'package:muss/domain/entities/organization.dart';
import 'package:muss/domain/services/setup_service.dart';
import 'package:muss/domain/update/update_models.dart';
import 'package:muss/presentation/features/update/update_error_text.dart';
import 'package:muss/presentation/providers/app_providers.dart';
import 'package:muss/presentation/providers/update_providers.dart';
import 'package:muss/presentation/widgets/ui_kit.dart';
import 'package:path_provider/path_provider.dart';

class SettingsOverview {
  const SettingsOverview({
    required this.organizations,
    required this.activeOrganization,
    required this.periods,
    required this.branches,
    required this.taxRates,
    required this.exchangeRates,
    required this.currencies,
    required this.users,
    required this.outbox,
    required this.conflicts,
    required this.auditLogs,
  });

  final List<Organization> organizations;
  final Organization? activeOrganization;
  final List<Map<String, Object?>> periods;
  final List<Map<String, Object?>> branches;
  final List<Map<String, Object?>> taxRates;
  final List<Map<String, Object?>> exchangeRates;
  final List<Map<String, Object?>> currencies;
  final List<Map<String, Object?>> users;
  final List<OutboxEvent> outbox;
  final List<Map<String, Object?>> conflicts;
  final List<Map<String, Object?>> auditLogs;
}

final _settingsProvider = FutureProvider<SettingsOverview>((ref) async {
  final Storage storage = await ref.watch(storageProvider.future);
  final Organization? active = await ref.watch(
    activeOrganizationProvider.future,
  );
  final SetupService setup = ref.watch(setupServiceProvider);
  final OutboxService outbox = ref.watch(outboxProvider);
  final List<Organization> orgs = await setup.organizations(storage);
  final String? orgId = active?.id;
  final List<Map<String, Object?>> periods = orgId == null
      ? const <Map<String, Object?>>[]
      : await storage.query(
          'financial_periods',
          where: 'organization_id = ?',
          whereArgs: <Object?>[orgId],
          orderBy: 'start_date DESC',
        );
  final List<Map<String, Object?>> branches = orgId == null
      ? const <Map<String, Object?>>[]
      : await storage.query(
          'branches',
          where: 'organization_id = ?',
          whereArgs: <Object?>[orgId],
          orderBy: 'name ASC',
        );
  final List<Map<String, Object?>> taxRates = orgId == null
      ? const <Map<String, Object?>>[]
      : await storage.query(
          'tax_rates',
          where: 'organization_id = ?',
          whereArgs: <Object?>[orgId],
          orderBy: 'rate ASC',
        );
  final List<Map<String, Object?>> exchangeRates = orgId == null
      ? const <Map<String, Object?>>[]
      : await storage.query(
          'exchange_rates',
          where: 'organization_id = ?',
          whereArgs: <Object?>[orgId],
          orderBy: 'effective_date DESC',
        );
  final List<Map<String, Object?>> currencies = await storage.query(
    'currencies',
    where: 'is_active = 1',
    orderBy: 'code ASC',
  );
  final List<Map<String, Object?>> users = orgId == null
      ? const <Map<String, Object?>>[]
      : await storage.query(
          'users',
          where: 'organization_id = ?',
          whereArgs: <Object?>[orgId],
        );
  final List<Map<String, Object?>> conflicts = await storage.query(
    'sync_conflicts',
    orderBy: 'reason ASC',
    limit: 50,
  );
  final List<Map<String, Object?>> audit = orgId == null
      ? const <Map<String, Object?>>[]
      : await storage.query(
          'audit_logs',
          where: 'organization_id = ?',
          whereArgs: <Object?>[orgId],
          orderBy: 'created_at DESC',
          limit: 40,
        );
  return SettingsOverview(
    organizations: orgs,
    activeOrganization: active,
    periods: periods,
    branches: branches,
    taxRates: taxRates,
    exchangeRates: exchangeRates,
    currencies: currencies,
    users: users,
    outbox: await outbox.events(storage),
    conflicts: conflicts,
    auditLogs: audit,
  );
});

class _UpdateSettingsCard extends ConsumerWidget {
  const _UpdateSettingsCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppStrings s = AppLocalizations.of(context);
    final AsyncValue<InstalledVersion> installed = ref.watch(
      installedVersionProvider,
    );
    final UpdateState update = ref.watch(updateControllerProvider);
    final bool checking = update.phase == UpdatePhase.checking;
    final String versionText = installed.when(
      data: (InstalledVersion value) =>
          '${value.versionName} (${value.versionCode})',
      loading: () => '…',
      error: (Object _, StackTrace _) => s.notConfigured,
    );
    String? status;
    if (checking) {
      status = s.checkingForUpdates;
    } else if (update.phase == UpdatePhase.upToDate) {
      status = s.upToDate;
    } else if (update.phase == UpdatePhase.checkFailed &&
        update.error != null) {
      status = updateFailureMessage(s, update.error!);
    } else if (update.phase == UpdatePhase.available) {
      status = s.updateAvailableTitle;
    }
    return SectionCard(
      title: s.appUpdates,
      subtitle: '${s.installedVersion}: $versionText',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          if (status != null) ...<Widget>[
            Text(
              status,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 10),
          ],
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: FilledButton.icon(
              onPressed: checking
                  ? null
                  : () async {
                      await _checkForUpdates(context, ref);
                    },
              icon: checking
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.system_update_alt_rounded),
              label: Text(
                checking ? s.checkingForUpdates : s.checkForUpdates,
              ),
            ),
          ),
        ],
      ),
    );
  }

  static Future<void> _checkForUpdates(
    BuildContext context,
    WidgetRef ref,
  ) async {
    final AppStrings s = AppLocalizations.of(context);
    final UpdateCheckResult result = await ref
        .read(updateControllerProvider.notifier)
        .checkForUpdate(manual: true);
    if (!context.mounted) return;
    String? message;
    switch (result) {
      case UpdateCheckResult.noUpdate:
        message = s.upToDate;
      case UpdateCheckResult.error:
        final UpdateFailureType type =
            ref.read(updateControllerProvider).error ??
            UpdateFailureType.unknown;
        message = updateFailureMessage(s, type);
      case UpdateCheckResult.busy:
        message = s.checkingForUpdates;
      case UpdateCheckResult.skipped:
      case UpdateCheckResult.updateAvailable:
      case UpdateCheckResult.suppressed:
        message = null;
    }
    if (message != null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(message)));
    }
  }
}

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppStrings s = AppLocalizations.of(context);
    final Locale locale = ref.watch(localeProvider);
    final ThemeMode themeMode = ref.watch(themeModeProvider);
    final AsyncValue<SettingsOverview> overview = ref.watch(_settingsProvider);
    final AsyncValue<BackendConfig?> backend = ref.watch(backendConfigProvider);

    return AsyncView<SettingsOverview>(
      value: overview,
      onRetry: () => ref.invalidate(_settingsProvider),
      builder: (BuildContext context, SettingsOverview data) => ListView(
        padding: const EdgeInsets.all(18),
        children: <Widget>[
          Text(s.settings, style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 14),
          SectionCard(
            title: s.language,
            child: SegmentedButton<Locale>(
              segments: <ButtonSegment<Locale>>[
                ButtonSegment<Locale>(
                  value: AppLocalizations.arabic,
                  label: Text(s.arabic),
                ),
                ButtonSegment<Locale>(
                  value: AppLocalizations.english,
                  label: Text(s.english),
                ),
              ],
              selected: <Locale>{locale},
              onSelectionChanged: (Set<Locale> v) =>
                  ref.read(localeProvider.notifier).setLocale(v.first),
            ),
          ),
          const SizedBox(height: 14),
          SectionCard(
            title: s.darkMode,
            child: SegmentedButton<ThemeMode>(
              segments: <ButtonSegment<ThemeMode>>[
                ButtonSegment<ThemeMode>(
                  value: ThemeMode.system,
                  label: Text(s.system),
                ),
                ButtonSegment<ThemeMode>(
                  value: ThemeMode.light,
                  label: Text(s.lightMode),
                ),
                ButtonSegment<ThemeMode>(
                  value: ThemeMode.dark,
                  label: Text(s.darkMode),
                ),
              ],
              selected: <ThemeMode>{themeMode},
              onSelectionChanged: (Set<ThemeMode> v) =>
                  ref.read(themeModeProvider.notifier).setThemeMode(v.first),
            ),
          ),
          const SizedBox(height: 14),
          const _UpdateSettingsCard(),
          const SizedBox(height: 14),
          SectionCard(
            title: s.organizations,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                if (data.organizations.isEmpty)
                  EmptyState(title: s.noDataYet, message: s.initialSetupHint)
                else
                  DropdownButtonFormField<String>(
                    initialValue: data.activeOrganization?.id,
                    isExpanded: true,
                    decoration: InputDecoration(
                      labelText: s.switchOrganization,
                    ),
                    items: data.organizations
                        .map(
                          (Organization o) => DropdownMenuItem<String>(
                            value: o.id,
                            child: Text('${o.name} (${o.functionalCurrency})'),
                          ),
                        )
                        .toList(),
                    onChanged: (String? v) async {
                      if (v == null) return;
                      try {
                        final Storage storage = await ref.read(
                          storageProvider.future,
                        );
                        await ref
                            .read(setupServiceProvider)
                            .setActiveOrganization(storage, v);
                        await ref.read(localAuthServiceProvider).signOut();
                        ref.read(currentUserProvider.notifier).setUser(null);
                        ref.invalidate(activeOrganizationProvider);
                        ref.invalidate(_settingsProvider);
                        ref.invalidate(authGateProvider);
                      } catch (error) {
                        if (context.mounted) showFailure(context, error);
                      }
                    },
                  ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          SectionCard(
            title: s.periods,
            child: data.periods.isEmpty
                ? EmptyState(title: s.noDataYet)
                : Column(
                    children: data.periods
                        .map(
                          (Map<String, Object?> p) => ListTile(
                            dense: true,
                            title: Text(p['name'] as String),
                            subtitle: Text(
                              '${p['start_date']} — ${p['end_date']}',
                            ),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: <Widget>[
                                Text(p['status'] as String),
                                IconButton(
                                  icon: const Icon(
                                    Icons.lock_open_outlined,
                                    size: 20,
                                  ),
                                  tooltip: p['status'] == 'open'
                                      ? s.closePeriod
                                      : s.openPeriod,
                                  onPressed: () => _togglePeriod(
                                    context,
                                    ref,
                                    p,
                                    isOpen: p['status'] == 'open',
                                  ),
                                ),
                              ],
                            ),
                          ),
                        )
                        .toList(),
                  ),
          ),
          const SizedBox(height: 14),
          SectionCard(
            title: s.branches,
            trailing: IconButton(
              icon: const Icon(Icons.add),
              tooltip: s.addBranch,
              onPressed: () => _addBranch(context, ref),
            ),
            child: data.branches.isEmpty
                ? EmptyState(title: s.noDataYet)
                : Column(
                    children: data.branches
                        .map(
                          (Map<String, Object?> b) => ListTile(
                            dense: true,
                            title: Text((b['name'] as String?) ?? ''),
                            subtitle: Text((b['code'] as String?) ?? ''),
                          ),
                        )
                        .toList(),
                  ),
          ),
          const SizedBox(height: 14),
          SectionCard(
            title: s.exchangeRates,
            trailing: IconButton(
              icon: const Icon(Icons.add),
              tooltip: s.addExchangeRate,
              onPressed: () => _addExchangeRate(context, ref, data.currencies),
            ),
            child: data.exchangeRates.isEmpty
                ? EmptyState(title: s.noDataYet)
                : Column(
                    children: data.exchangeRates
                        .map(
                          (Map<String, Object?> r) => ListTile(
                            dense: true,
                            title: Text(
                              '1 ${r['from_currency']} = ${r['rate']} ${r['to_currency']}',
                            ),
                            subtitle: Text(
                              (r['effective_date'] as String?) ?? '',
                            ),
                          ),
                        )
                        .toList(),
                  ),
          ),
          const SizedBox(height: 14),
          SectionCard(
            title: s.taxRates,
            trailing: IconButton(
              icon: const Icon(Icons.add),
              tooltip: s.add,
              onPressed: () => _addTaxRate(context, ref),
            ),
            child: data.taxRates.isEmpty
                ? EmptyState(title: s.noDataYet)
                : Column(
                    children: data.taxRates
                        .map(
                          (Map<String, Object?> t) => ListTile(
                            dense: true,
                            title: Text('${t['name']} · ${t['rate']}%'),
                            subtitle: Text(
                              (t['is_inclusive'] as int?) == 1
                                  ? s.inclusive
                                  : s.exclusive,
                            ),
                          ),
                        )
                        .toList(),
                  ),
          ),
          const SizedBox(height: 14),
          SectionCard(
            title: s.usersPermissions,
            trailing: IconButton(
              icon: const Icon(Icons.person_add_alt_1_outlined),
              tooltip: s.addUser,
              onPressed: () => _addUser(context, ref),
            ),
            child: data.users.isEmpty
                ? EmptyState(title: s.noDataYet)
                : Column(
                    children: data.users
                        .map(
                          (Map<String, Object?> u) => ListTile(
                            dense: true,
                            title: Text(u['display_name'] as String),
                            subtitle: Text('${u['email']} · ${u['role']}'),
                          ),
                        )
                        .toList(),
                  ),
          ),
          const SizedBox(height: 14),
          SectionCard(
            title: s.syncQueue,
            subtitle: backend.value == null ? s.notConfigured : s.cloudSync,
            trailing: Wrap(
              spacing: 6,
              children: <Widget>[
                IconButton(
                  icon: const Icon(Icons.settings_input_component_outlined),
                  tooltip: s.cloudSync,
                  onPressed: () => _configureBackend(context, ref),
                ),
                IconButton(
                  icon: const Icon(Icons.sync),
                  tooltip: s.syncNow,
                  onPressed: () => _syncNow(context, ref),
                ),
                IconButton(
                  icon: const Icon(Icons.replay_outlined),
                  tooltip: s.retry,
                  onPressed: () => _retryFailed(context, ref),
                ),
              ],
            ),
            child: data.outbox.isEmpty
                ? EmptyState(title: s.noDataYet, message: s.offlineReady)
                : Column(
                    children: data.outbox
                        .map(
                          (OutboxEvent e) => ListTile(
                            dense: true,
                            title: Text(
                              '${e.entityType} · ${e.eventId.substring(0, 8)}',
                            ),
                            subtitle: Text(
                              '${e.status.name} · ${s.reference}: ${e.idempotencyKey}',
                            ),
                            trailing: e.lastError.isEmpty
                                ? null
                                : const Icon(
                                    Icons.error_outline,
                                    color: AppColors.danger,
                                  ),
                          ),
                        )
                        .toList(),
                  ),
          ),
          const SizedBox(height: 14),
          SectionCard(
            title: s.conflict,
            child: data.conflicts.isEmpty
                ? EmptyState(title: s.noConflicts)
                : Column(
                    children: data.conflicts
                        .map(
                          (Map<String, Object?> c) => ListTile(
                            dense: true,
                            title: Text(c['event_id'] as String),
                            subtitle: Text(c['reason'] as String),
                          ),
                        )
                        .toList(),
                  ),
          ),
          const SizedBox(height: 14),
          SectionCard(
            title: s.backup,
            child: Wrap(
              spacing: 10,
              runSpacing: 10,
              children: <Widget>[
                FilledButton.icon(
                  onPressed: () => _exportBackup(context, ref),
                  icon: const Icon(Icons.download_outlined),
                  label: Text(s.exportBackup),
                ),
                OutlinedButton.icon(
                  onPressed: () => _importBackup(context, ref),
                  icon: const Icon(Icons.upload_file_outlined),
                  label: Text(s.importBackup),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          SectionCard(
            title: s.auditLog,
            child: data.auditLogs.isEmpty
                ? EmptyState(title: s.noDataYet)
                : Column(
                    children: data.auditLogs
                        .map(
                          (Map<String, Object?> a) => ListTile(
                            dense: true,
                            title: Text('${a['action']} · ${a['entity_type']}'),
                            subtitle: Text((a['created_at'] as String?) ?? ''),
                          ),
                        )
                        .toList(),
                  ),
          ),
        ],
      ),
    );
  }

  static Future<void> _addBranch(BuildContext context, WidgetRef ref) async {
    final AppStrings s = AppLocalizations.of(context);
    final Organization? org = await ref.read(activeOrganizationProvider.future);
    if (org == null || !context.mounted) return;
    final TextEditingController name = TextEditingController();
    final TextEditingController code = TextEditingController();
    final bool ok =
        await showDialog<bool>(
          context: context,
          builder: (BuildContext ctx) => AlertDialog(
            title: Text(s.addBranch),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                TextField(
                  controller: name,
                  decoration: InputDecoration(labelText: s.name),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: code,
                  decoration: InputDecoration(labelText: s.code),
                ),
              ],
            ),
            actions: <Widget>[
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: Text(s.cancel),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: Text(s.save),
              ),
            ],
          ),
        ) ??
        false;
    if (!ok || !context.mounted || name.text.trim().isEmpty) return;
    try {
      final Storage storage = await ref.read(storageProvider.future);
      final String id = const IdGenerator().newId();
      await storage.transaction((StorageExecutor tx) async {
        await tx.insert('branches', <String, Object?>{
          'id': id,
          'organization_id': org.id,
          'name': name.text.trim(),
          'code': code.text.trim(),
          'is_active': 1,
        });
        await _writeAudit(tx, ref, org.id, 'branch.create', 'branch', id);
      });
      if (context.mounted) ref.invalidate(_settingsProvider);
    } catch (error) {
      if (context.mounted) showFailure(context, error);
    }
  }

  static Future<void> _addExchangeRate(
    BuildContext context,
    WidgetRef ref,
    List<Map<String, Object?>> currencies,
  ) async {
    final AppStrings s = AppLocalizations.of(context);
    final Organization? org = await ref.read(activeOrganizationProvider.future);
    if (org == null || !context.mounted) return;
    if (currencies.length < 2) return;
    String from = org.functionalCurrency;
    if (!currencies.any((Map<String, Object?> c) => c['code'] == from)) {
      from = currencies.first['code'] as String;
    }
    String to =
        currencies.firstWhere(
              (Map<String, Object?> c) => c['code'] != from,
              orElse: () => currencies.first,
            )['code']
            as String;
    final TextEditingController rate = TextEditingController();
    DateTime effective = DateTime.now();
    final bool ok =
        await showDialog<bool>(
          context: context,
          builder: (BuildContext ctx) => StatefulBuilder(
            builder: (BuildContext ctx, StateSetter setDialogState) =>
                AlertDialog(
                  title: Text(s.addExchangeRate),
                  content: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      DropdownButtonFormField<String>(
                        initialValue: from,
                        decoration: InputDecoration(labelText: s.from),
                        items: currencies
                            .map(
                              (Map<String, Object?> c) =>
                                  DropdownMenuItem<String>(
                                    value: c['code'] as String,
                                    child: Text(c['code'] as String),
                                  ),
                            )
                            .toList(),
                        onChanged: (String? v) =>
                            setDialogState(() => from = v ?? from),
                      ),
                      const SizedBox(height: 10),
                      DropdownButtonFormField<String>(
                        initialValue: to,
                        decoration: InputDecoration(labelText: s.to),
                        items: currencies
                            .map(
                              (Map<String, Object?> c) =>
                                  DropdownMenuItem<String>(
                                    value: c['code'] as String,
                                    child: Text(c['code'] as String),
                                  ),
                            )
                            .toList(),
                        onChanged: (String? v) =>
                            setDialogState(() => to = v ?? to),
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        controller: rate,
                        decoration: InputDecoration(labelText: s.rate),
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                      ),
                      const SizedBox(height: 10),
                      OutlinedButton.icon(
                        onPressed: () async {
                          final DateTime? picked = await showDatePicker(
                            context: ctx,
                            initialDate: effective,
                            firstDate: DateTime(2000),
                            lastDate: DateTime(2100),
                          );
                          if (picked != null) {
                            setDialogState(() => effective = picked);
                          }
                        },
                        icon: const Icon(Icons.event),
                        label: Text(formatDate(effective, s.languageCode)),
                      ),
                    ],
                  ),
                  actions: <Widget>[
                    TextButton(
                      onPressed: () => Navigator.pop(ctx, false),
                      child: Text(s.cancel),
                    ),
                    FilledButton(
                      onPressed: () => Navigator.pop(ctx, true),
                      child: Text(s.save),
                    ),
                  ],
                ),
          ),
        ) ??
        false;
    if (!ok || !context.mounted) return;
    final Decimal? parsed = Decimal.tryParse(rate.text.trim());
    if (from == to || parsed == null || parsed <= Decimal.zero) {
      showFailure(context, const ValidationFailure('Invalid exchange rate'));
      return;
    }
    try {
      final Storage storage = await ref.read(storageProvider.future);
      final String id = const IdGenerator().newId();
      await storage.transaction((StorageExecutor tx) async {
        await tx.insert('exchange_rates', <String, Object?>{
          'id': id,
          'organization_id': org.id,
          'from_currency': from,
          'to_currency': to,
          'rate': parsed.toString(),
          'effective_date': effective.toIso8601String().substring(0, 10),
        });
        await _writeAudit(
          tx,
          ref,
          org.id,
          'exchange_rate.create',
          'exchange_rate',
          id,
        );
      });
      if (context.mounted) ref.invalidate(_settingsProvider);
    } catch (error) {
      if (context.mounted) showFailure(context, error);
    }
  }

  static Future<void> _addUser(BuildContext context, WidgetRef ref) async {
    final AppStrings s = AppLocalizations.of(context);
    final Organization? org = await ref.read(activeOrganizationProvider.future);
    if (org == null || !context.mounted) return;
    final TextEditingController name = TextEditingController();
    final TextEditingController email = TextEditingController();
    final TextEditingController password = TextEditingController();
    AppRole role = AppRole.accountant;
    final List<AppRole> roles = AppRole.values
        .where((AppRole r) => r != AppRole.custom)
        .toList();
    final bool ok =
        await showDialog<bool>(
          context: context,
          builder: (BuildContext ctx) => StatefulBuilder(
            builder: (BuildContext ctx, StateSetter setDialogState) =>
                AlertDialog(
                  title: Text(s.addUser),
                  content: SizedBox(
                    width: 420,
                    child: SingleChildScrollView(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          TextField(
                            controller: name,
                            decoration: InputDecoration(labelText: s.name),
                          ),
                          const SizedBox(height: 10),
                          TextField(
                            controller: email,
                            decoration: InputDecoration(labelText: s.email),
                            keyboardType: TextInputType.emailAddress,
                          ),
                          const SizedBox(height: 10),
                          TextField(
                            controller: password,
                            decoration: InputDecoration(labelText: s.password),
                            obscureText: true,
                          ),
                          const SizedBox(height: 10),
                          DropdownButtonFormField<AppRole>(
                            initialValue: role,
                            decoration: InputDecoration(labelText: s.role),
                            items: roles
                                .map(
                                  (AppRole r) => DropdownMenuItem<AppRole>(
                                    value: r,
                                    child: Text(r.name),
                                  ),
                                )
                                .toList(),
                            onChanged: (AppRole? v) =>
                                setDialogState(() => role = v ?? role),
                          ),
                        ],
                      ),
                    ),
                  ),
                  actions: <Widget>[
                    TextButton(
                      onPressed: () => Navigator.pop(ctx, false),
                      child: Text(s.cancel),
                    ),
                    FilledButton(
                      onPressed: () => Navigator.pop(ctx, true),
                      child: Text(s.save),
                    ),
                  ],
                ),
          ),
        ) ??
        false;
    if (!ok || !context.mounted) return;
    if (name.text.trim().isEmpty ||
        email.text.trim().isEmpty ||
        password.text.length < 6) {
      showFailure(
        context,
        const ValidationFailure(
          'Name, email and a password of at least 6 characters are required',
        ),
      );
      return;
    }
    try {
      final Storage storage = await ref.read(storageProvider.future);
      final String id = const IdGenerator().newId();
      await storage.transaction((StorageExecutor tx) async {
        await tx.insert('users', <String, Object?>{
          'id': id,
          'organization_id': org.id,
          'email': email.text.trim().toLowerCase(),
          'display_name': name.text.trim(),
          'role': role.name,
          'permissions_json': '[]',
          'password_hash': PasswordHasher.hash(password.text),
          'is_active': 1,
          'created_at': DateTime.now().toUtc().toIso8601String(),
        });
        await _writeAudit(tx, ref, org.id, 'user.create', 'user', id);
      });
      if (context.mounted) ref.invalidate(_settingsProvider);
    } catch (error) {
      if (context.mounted) showFailure(context, error);
    }
  }

  static Future<void> _writeAudit(
    StorageExecutor tx,
    WidgetRef ref,
    String organizationId,
    String action,
    String entityType,
    String entityId,
  ) async {
    await tx.insert('audit_logs', <String, Object?>{
      'id': const IdGenerator().newId(),
      'organization_id': organizationId,
      'actor_user_id': ref.read(currentUserProvider)?.id ?? '',
      'action': action,
      'entity_type': entityType,
      'entity_id': entityId,
      'before_json': '',
      'after_json': '',
      'created_at': DateTime.now().toUtc().toIso8601String(),
    });
  }

  static Future<void> _togglePeriod(
    BuildContext context,
    WidgetRef ref,
    Map<String, Object?> period, {
    required bool isOpen,
  }) async {
    final AppStrings s = AppLocalizations.of(context);
    final Organization? org = await ref.read(activeOrganizationProvider.future);
    if (org == null || !context.mounted) return;
    if (!await confirmAction(
      context,
      title: isOpen ? s.closePeriod : s.openPeriod,
      message: '${period['name']}',
    )) {
      return;
    }
    try {
      final Storage storage = await ref.read(storageProvider.future);
      final SetupService setup = ref.read(setupServiceProvider);
      if (isOpen) {
        await setup.closePeriod(
          storage,
          organizationId: org.id,
          periodId: period['id'] as String,
          actorId: ref.read(currentUserProvider)?.id ?? '',
        );
      } else {
        await setup.reopenPeriod(
          storage,
          organizationId: org.id,
          periodId: period['id'] as String,
          actorId: ref.read(currentUserProvider)?.id ?? '',
        );
      }
      if (context.mounted) ref.invalidate(_settingsProvider);
    } catch (error) {
      if (context.mounted) showFailure(context, error);
    }
  }

  static Future<void> _addTaxRate(BuildContext context, WidgetRef ref) async {
    final AppStrings s = AppLocalizations.of(context);
    final Organization? org = await ref.read(activeOrganizationProvider.future);
    if (org == null || !context.mounted) return;
    final TextEditingController name = TextEditingController();
    final TextEditingController rate = TextEditingController(text: '0');
    bool inclusive = false;
    final bool ok =
        await showDialog<bool>(
          context: context,
          builder: (BuildContext ctx) => StatefulBuilder(
            builder: (BuildContext ctx, StateSetter setDialogState) =>
                AlertDialog(
                  title: Text(s.taxRates),
                  content: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      TextField(
                        controller: name,
                        decoration: InputDecoration(labelText: s.name),
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        controller: rate,
                        decoration: InputDecoration(labelText: s.taxRate),
                        keyboardType: TextInputType.number,
                      ),
                      CheckboxListTile(
                        value: inclusive,
                        title: Text(s.amount),
                        onChanged: (bool? v) =>
                            setDialogState(() => inclusive = v ?? false),
                      ),
                    ],
                  ),
                  actions: <Widget>[
                    TextButton(
                      onPressed: () => Navigator.pop(ctx, false),
                      child: Text(s.cancel),
                    ),
                    FilledButton(
                      onPressed: () => Navigator.pop(ctx, true),
                      child: Text(s.save),
                    ),
                  ],
                ),
          ),
        ) ??
        false;
    if (!ok || !context.mounted || name.text.trim().isEmpty) return;
    try {
      final Storage storage = await ref.read(storageProvider.future);
      await storage.transaction((StorageExecutor tx) async {
        await tx.insert('tax_rates', <String, Object?>{
          'id': const IdGenerator().newId(),
          'organization_id': org.id,
          'name': name.text.trim(),
          'rate': rate.text.trim(),
          'is_inclusive': inclusive ? 1 : 0,
          'is_active': 1,
          'jurisdiction': '',
        });
      });
      if (context.mounted) ref.invalidate(_settingsProvider);
    } catch (error) {
      if (context.mounted) showFailure(context, error);
    }
  }

  static Future<void> _configureBackend(
    BuildContext context,
    WidgetRef ref,
  ) async {
    final AppStrings s = AppLocalizations.of(context);
    final FlutterSecureStorage storage = ref.read(secureStorageProvider);
    final BackendConfig? current = await ref.read(backendConfigProvider.future);
    if (!context.mounted) return;
    final TextEditingController url = TextEditingController(
      text: current?.baseUrl ?? '',
    );
    final TextEditingController key = TextEditingController(
      text: current?.anonKey ?? '',
    );
    final bool ok =
        await showDialog<bool>(
          context: context,
          builder: (BuildContext ctx) => AlertDialog(
            title: Text(s.cloudSync),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                TextField(
                  controller: url,
                  decoration: const InputDecoration(labelText: 'HTTPS URL'),
                  keyboardType: TextInputType.url,
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: key,
                  decoration: const InputDecoration(
                    labelText: 'Publishable / anon key',
                  ),
                  obscureText: true,
                ),
              ],
            ),
            actions: <Widget>[
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: Text(s.cancel),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: Text(s.save),
              ),
            ],
          ),
        ) ??
        false;
    if (!ok || !context.mounted) return;
    try {
      if (url.text.trim().isEmpty || key.text.trim().isEmpty) {
        await storage.delete(key: 'muss_backend_url');
        await storage.delete(key: 'muss_anon_key');
      } else {
        BackendClient(
          baseUrl: url.text.trim(),
          anonKey: key.text.trim(),
        ).close();
        await storage.write(key: 'muss_backend_url', value: url.text.trim());
        await storage.write(key: 'muss_anon_key', value: key.text.trim());
      }
      ref.invalidate(backendConfigProvider);
    } catch (error) {
      if (context.mounted) showFailure(context, error);
    }
  }

  static Future<void> _syncNow(BuildContext context, WidgetRef ref) async {
    final AppStrings s = AppLocalizations.of(context);
    try {
      final BackendClient? client = await createConfiguredBackend(ref);
      if (client == null) {
        throw ValidationFailure(s.notConfigured);
      }
      final Storage storage = await ref.read(storageProvider.future);
      final int count = await ref.read(outboxProvider).sync(storage, client);
      client.close();
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('${s.synced}: $count')));
      }
      if (context.mounted) ref.invalidate(_settingsProvider);
    } catch (error) {
      if (context.mounted) showFailure(context, error);
    }
  }

  static Future<void> _retryFailed(BuildContext context, WidgetRef ref) async {
    try {
      final Storage storage = await ref.read(storageProvider.future);
      await ref.read(outboxProvider).retryFailed(storage);
      if (context.mounted) ref.invalidate(_settingsProvider);
    } catch (error) {
      if (context.mounted) showFailure(context, error);
    }
  }

  static Future<void> _exportBackup(BuildContext context, WidgetRef ref) async {
    final AppStrings s = AppLocalizations.of(context);
    try {
      final Storage storage = await ref.read(storageProvider.future);
      final BackupSnapshot snapshot = await ref
          .read(backupServiceProvider)
          .export(
            storage,
            checkpoint: storage is SqliteStorage ? storage.checkpoint : null,
          );
      final Directory dir = await getApplicationDocumentsDirectory();
      final File file = File(
        '${dir.path}/muss-backup-${DateTime.now().millisecondsSinceEpoch}.json',
      );
      await file.writeAsString(snapshot.toJson());
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('${s.exportBackup}: ${file.path}')),
        );
      }
    } catch (error) {
      if (context.mounted) showFailure(context, error);
    }
  }

  static Future<void> _importBackup(BuildContext context, WidgetRef ref) async {
    final AppStrings s = AppLocalizations.of(context);
    if (!await confirmAction(
      context,
      title: s.restore,
      message: s.importBackupWarning,
      destructive: true,
    )) {
      return;
    }
    try {
      final PlatformFile? picked = await FilePicker.pickFile(
        type: FileType.custom,
        allowedExtensions: <String>['json'],
      );
      if (picked == null || picked.path == null) return;
      final String content = await File(picked.path!).readAsString();
      final Storage storage = await ref.read(storageProvider.future);
      await ref.read(backupServiceProvider).restore(storage, content);
      if (context.mounted) ref.invalidate(_settingsProvider);
    } catch (error) {
      if (context.mounted) showFailure(context, error);
    }
  }
}
