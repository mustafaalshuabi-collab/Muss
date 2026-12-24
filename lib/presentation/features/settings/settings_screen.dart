// ignore_for_file: deprecated_member_use
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:muss/core/errors/failures.dart';
import 'package:muss/core/l10n/app_localizations.dart';
import 'package:muss/core/storage/storage.dart';
import 'package:muss/core/theme/app_theme.dart';
import 'package:muss/core/utils/id.dart';
import 'package:muss/data/backup/backup_service.dart';
import 'package:muss/data/remote/backend_client.dart';
import 'package:muss/data/storage/sqlite_storage.dart';
import 'package:muss/data/sync/outbox_service.dart';
import 'package:muss/domain/entities/organization.dart';
import 'package:muss/domain/services/setup_service.dart';
import 'package:muss/presentation/providers/app_providers.dart';
import 'package:muss/presentation/widgets/ui_kit.dart';
import 'package:path_provider/path_provider.dart';

class SettingsOverview {
  const SettingsOverview({
    required this.organizations,
    required this.activeOrganization,
    required this.periods,
    required this.taxRates,
    required this.users,
    required this.outbox,
    required this.conflicts,
    required this.auditLogs,
  });

  final List<Organization> organizations;
  final Organization? activeOrganization;
  final List<Map<String, Object?>> periods;
  final List<Map<String, Object?>> taxRates;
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
  final List<Map<String, Object?>> taxRates = orgId == null
      ? const <Map<String, Object?>>[]
      : await storage.query(
          'tax_rates',
          where: 'organization_id = ?',
          whereArgs: <Object?>[orgId],
          orderBy: 'rate ASC',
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
    taxRates: taxRates,
    users: users,
    outbox: await outbox.events(storage),
    conflicts: conflicts,
    auditLogs: audit,
  );
});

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
                        ref.invalidate(activeOrganizationProvider);
                        ref.invalidate(_settingsProvider);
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
