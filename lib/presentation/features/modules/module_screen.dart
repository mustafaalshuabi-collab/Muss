// ignore_for_file: deprecated_member_use
import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:muss/core/l10n/app_localizations.dart';
import 'package:muss/core/money/money.dart';
import 'package:muss/core/storage/storage.dart';
import 'package:muss/core/utils/id.dart';
import 'package:muss/domain/entities/organization.dart';
import 'package:muss/presentation/providers/app_providers.dart';
import 'package:muss/presentation/widgets/ui_kit.dart';

enum ModuleFieldType { text, multiline, number, money, date, boolean, select }

class ModuleFieldOption {
  const ModuleFieldOption(this.value, this.label, {this.labelAr});

  final String value;
  final String label;
  final String? labelAr;

  String localized(AppStrings s) =>
      s.isArabic ? (labelAr ?? label) : label;
}

class ModuleField {
  const ModuleField({
    required this.key,
    required this.label,
    this.type = ModuleFieldType.text,
    this.required = false,
    this.lookupTable,
    this.lookupWhere,
    this.lookupLabel = 'name',
    this.options = const <ModuleFieldOption>[],
    this.defaultValue,
    this.editable = true,
  });

  final String key;
  final String Function(AppStrings s) label;
  final ModuleFieldType type;
  final bool required;
  final String? lookupTable;
  final String? lookupWhere;
  final String lookupLabel;
  final List<ModuleFieldOption> options;
  final Object? defaultValue;
  final bool editable;
}

class ModuleAction {
  const ModuleAction({
    required this.label,
    required this.icon,
    required this.run,
  });

  final String Function(AppStrings s) label;
  final IconData icon;
  final Future<void> Function(
    BuildContext context,
    WidgetRef ref,
    Map<String, Object?>? row,
  )
  run;
}

class ModuleDefinition {
  const ModuleDefinition({
    required this.id,
    required this.table,
    required this.title,
    required this.icon,
    required this.titleField,
    required this.fields,
    this.subtitleFields = const <String>[],
    this.amountField,
    this.statusField,
    this.extraWhere,
    this.orderBy = 'rowid DESC',
    this.searchFields = const <String>[],
    this.defaults = const <String, Object?>{},
    this.canCreate = true,
    this.canEdit = true,
    this.canDelete = true,
    this.permissionView = Permissions.inventoryView,
    this.permissionManage = Permissions.inventoryManage,
    this.subtitle,
    this.onCreate,
    this.onEdit,
    this.actions = const <ModuleAction>[],
    this.addLabel,
    this.addIcon = Icons.add,
  });

  final String id;
  final String table;
  final String Function(AppStrings s) title;
  final String? Function(AppStrings s)? subtitle;
  final IconData icon;
  final String titleField;
  final List<ModuleField> fields;
  final List<String> subtitleFields;
  final String? amountField;
  final String? statusField;
  final String? extraWhere;
  final String orderBy;
  final List<String> searchFields;
  final Map<String, Object?> defaults;
  final bool canCreate;
  final bool canEdit;
  final bool canDelete;
  final String permissionView;
  final String permissionManage;
  final Future<void> Function(BuildContext context, WidgetRef ref)? onCreate;
  final Future<void> Function(
    BuildContext context,
    WidgetRef ref,
    Map<String, Object?> row,
  )?
  onEdit;
  final List<ModuleAction> actions;
  final String Function(AppStrings s)? addLabel;
  final IconData addIcon;

  ModuleField? fieldByKey(String key) {
    for (final ModuleField f in fields) {
      if (f.key == key) return f;
    }
    return null;
  }

  @override
  bool operator ==(Object other) => other is ModuleDefinition && other.id == id;

  @override
  int get hashCode => id.hashCode;
}

class ModuleDefinitionData {
  const ModuleDefinitionData({
    required this.definition,
    required this.rows,
    required this.lookups,
    required this.currency,
  });

  final ModuleDefinition definition;
  final List<Map<String, Object?>> rows;
  final Map<String, Map<String, String>> lookups;
  final String currency;
}

Future<List<Map<String, Object?>>> _loadLookup(
  Storage storage,
  String organizationId,
  ModuleField field,
) async {
  final String table = field.lookupTable!;
  String where = 'organization_id = ?';
  if (field.lookupWhere != null && field.lookupWhere!.isNotEmpty) {
    where = '$where AND ${field.lookupWhere}';
  }
  final List<Map<String, Object?>> rows = await storage.query(
    table,
    where: where,
    whereArgs: <Object?>[organizationId],
    orderBy: '${field.lookupLabel} ASC',
  );
  return rows;
}

final moduleDataProvider =
    FutureProvider.family<ModuleDefinitionData, ModuleDefinition>((
      ref,
      ModuleDefinition definition,
    ) async {
      final Storage storage = await ref.watch(storageProvider.future);
      final Organization? org = await ref.watch(
        activeOrganizationProvider.future,
      );
      ref.watch(dataRevisionProvider);
      if (org == null) {
        return ModuleDefinitionData(
          definition: definition,
          rows: const <Map<String, Object?>>[],
          lookups: const <String, Map<String, String>>{},
          currency: defaultCurrencyCode,
        );
      }
      final String where = definition.extraWhere == null
          ? 'organization_id = ?'
          : 'organization_id = ? AND ${definition.extraWhere}';
      final List<Map<String, Object?>> rows = await storage.query(
        definition.table,
        where: where,
        whereArgs: <Object?>[org.id],
        orderBy: definition.orderBy,
      );
      final Map<String, Map<String, String>> lookups =
          <String, Map<String, String>>{};
      for (final ModuleField field in definition.fields) {
        if (field.lookupTable == null) continue;
        final List<Map<String, Object?>> lookupRows = await _loadLookup(
          storage,
          org.id,
          field,
        );
        lookups[field.key] = <String, String>{
          for (final Map<String, Object?> row in lookupRows)
            row['id'] as String:
                '${(row[field.lookupLabel] as String?) ?? ''}'
                '${row['code'] != null && (row['code'] as String).isNotEmpty && field.lookupLabel == 'name' ? ' · ${row['code']}' : ''}',
        };
      }
      return ModuleDefinitionData(
        definition: definition,
        rows: rows,
        lookups: lookups,
        currency: org.functionalCurrency,
      );
    });

String _displayValue(
  ModuleDefinitionData data,
  ModuleField? field,
  Object? value,
  String locale,
  AppStrings s,
) {
  if (value == null) return '';
  if (field?.type == ModuleFieldType.boolean) {
    return value == 1 || value == true ? s.yes : s.no;
  }
  if (field?.lookupTable != null) {
    final String? mapped = data.lookups[field!.key]?[value.toString()];
    return mapped ?? value.toString();
  }
  if (field?.type == ModuleFieldType.money) {
    final Money? money = Money.tryParse(value.toString(), data.currency);
    return money?.format(locale: locale) ?? value.toString();
  }
  if (field?.type == ModuleFieldType.select && field!.options.isNotEmpty) {
    for (final ModuleFieldOption option in field.options) {
      if (option.value == value.toString()) return option.localized(s);
    }
  }
  return value.toString();
}

class ModuleScreen extends ConsumerStatefulWidget {
  const ModuleScreen({super.key, required this.definition});

  final ModuleDefinition definition;

  @override
  ConsumerState<ModuleScreen> createState() => _ModuleScreenState();
}

class _ModuleScreenState extends ConsumerState<ModuleScreen> {
  String _search = '';

  @override
  Widget build(BuildContext context) {
    final AppStrings s = AppLocalizations.of(context);
    final String locale = AppLocalizations.isArabic(
      Localizations.localeOf(context),
    )
        ? 'ar'
        : 'en';
    final AppUser? user = ref.watch(currentUserProvider);
    final ModuleDefinition def = widget.definition;
    final bool canView =
        user == null || user.has(def.permissionView) || user.has(def.permissionManage);
    if (!canView) {
      return Center(child: EmptyState(title: s.noPermission));
    }
    final bool canManage = user == null || user.has(def.permissionManage);
    final AsyncValue<ModuleDefinitionData> value = ref.watch(
      moduleDataProvider(def),
    );
    return AsyncView<ModuleDefinitionData>(
      value: value,
      onRetry: () => ref.invalidate(moduleDataProvider(def)),
      builder: (BuildContext context, ModuleDefinitionData data) {
        final String needle = _search.trim().toLowerCase();
        final List<Map<String, Object?>> rows = needle.isEmpty
            ? data.rows
            : data.rows.where((Map<String, Object?> row) {
                final Iterable<String> fields = def.searchFields.isEmpty
                    ? def.fields.map((ModuleField f) => f.key)
                    : def.searchFields;
                return fields.any(
                  (String key) => _displayValue(
                    data,
                    def.fieldByKey(key),
                    row[key],
                    locale,
                    s,
                  ).toLowerCase().contains(needle),
                );
              }).toList(growable: false);
        return Scaffold(
          floatingActionButton: canManage && def.canCreate
              ? FloatingActionButton.extended(
                  onPressed: () => _startAction(context, data, null, add: true),
                  icon: Icon(def.addIcon),
                  label: Text((def.addLabel ?? ((AppStrings _) => s.addRecord))(s)),
                )
              : null,
          body: ListView(
            padding: const EdgeInsets.fromLTRB(18, 18, 18, 96),
            children: <Widget>[
              Row(
                children: <Widget>[
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: Theme.of(
                        context,
                      ).colorScheme.primary.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      def.icon,
                      color: Theme.of(context).colorScheme.primary,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          def.title(s),
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                        if (def.subtitle != null)
                          Text(
                            def.subtitle!(s),
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                      ],
                    ),
                  ),
                  Text(
                    '${rows.length} ${s.totalRecords}',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
              const SizedBox(height: 14),
              TextField(
                onChanged: (String v) => setState(() => _search = v),
                decoration: InputDecoration(
                  prefixIcon: const Icon(Icons.search),
                  hintText: s.searchRecords,
                ),
              ),
              const SizedBox(height: 14),
              if (rows.isEmpty)
                Card(
                  child: EmptyState(
                    title: s.noRecords,
                    message: s.noRecordsHint,
                    icon: def.icon,
                  ),
                )
              else
                Card(
                  child: Column(
                    children: <Widget>[
                      for (int i = 0; i < rows.length; i++) ...<Widget>[
                        _buildRow(
                          context,
                          data,
                          rows[i],
                          locale,
                          s,
                          canManage,
                        ),
                        if (i != rows.length - 1)
                          const Divider(height: 1, indent: 16, endIndent: 16),
                      ],
                    ],
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildRow(
    BuildContext context,
    ModuleDefinitionData data,
    Map<String, Object?> row,
    String locale,
    AppStrings s,
    bool canManage,
  ) {
    final ModuleDefinition def = data.definition;
    final List<String> subtitle = <String>[];
    for (final String key in def.subtitleFields) {
      final String value = _displayValue(
        data,
        def.fieldByKey(key),
        row[key],
        locale,
        s,
      );
      if (value.trim().isNotEmpty) subtitle.add(value);
    }
    final ModuleField? statusField = def.statusField == null
        ? null
        : def.fieldByKey(def.statusField!);
    final String status = statusField == null
        ? ''
        : _displayValue(data, statusField, row[statusField.key], locale, s);
    final ModuleField? amountField = def.amountField == null
        ? null
        : def.fieldByKey(def.amountField!);
    Money? amount;
    if (amountField != null) {
      final Object? raw = row[amountField.key];
      if (raw != null) {
        amount =
            Money.tryParse(raw.toString(), data.currency) ??
            Money.tryParse(raw.toString(), defaultCurrencyCode);
      }
    }
    final Widget trailing = Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: <Widget>[
            if (amount != null)
              MoneyText(amount: amount, locale: locale)
            else if (status.isNotEmpty)
              Text(
                status,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  fontWeight: FontWeight.w600,
                  color: Theme.of(context).colorScheme.primary,
                ),
              ),
          ],
        ),
        if (canManage && (def.canEdit || def.canDelete || def.actions.isNotEmpty))
          PopupMenuButton<String>(
            tooltip: s.actions,
            onSelected: (String action) => _handleAction(
              context,
              data,
              row,
              action,
            ),
            itemBuilder: (BuildContext context) => <PopupMenuEntry<String>>[
              for (final ModuleAction item in def.actions)
                PopupMenuItem<String>(
                  value: item.label(s),
                  child: ListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(item.icon),
                    title: Text(item.label(s)),
                  ),
                ),
              if (def.canEdit)
                PopupMenuItem<String>(
                  value: 'edit',
                  child: ListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.edit_outlined),
                    title: Text(s.editRecord),
                  ),
                ),
              if (def.canDelete)
                PopupMenuItem<String>(
                  value: 'delete',
                  child: ListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(
                      Icons.delete_outline,
                      color: Colors.red,
                    ),
                    title: Text(s.deleteRecord),
                  ),
                ),
            ],
          ),
      ],
    );
    return ListTile(
      leading: CircleAvatar(
        backgroundColor: Theme.of(
          context,
        ).colorScheme.primary.withValues(alpha: 0.1),
        child: Icon(
          def.icon,
          size: 19,
          color: Theme.of(context).colorScheme.primary,
        ),
      ),
      title: Text(
        _displayValue(
          data,
          def.fieldByKey(def.titleField),
          row[def.titleField],
          locale,
          s,
        ),
        style: const TextStyle(fontWeight: FontWeight.w700),
      ),
      subtitle: subtitle.isEmpty ? null : Text(subtitle.join(' · ')),
      trailing: trailing,
    );
  }

  Future<void> _handleAction(
    BuildContext context,
    ModuleDefinitionData data,
    Map<String, Object?> row,
    String action,
  ) async {
    if (action == 'edit') {
      await _startAction(context, data, row);
    } else if (action == 'delete') {
      await _delete(context, data, row);
    } else {
      for (final ModuleAction item in data.definition.actions) {
        if (item.label(AppLocalizations.of(context)) == action) {
          await item.run(context, ref, row);
          if (!context.mounted) return;
          ref.invalidate(moduleDataProvider(data.definition));
          ref.read(dataRevisionProvider.notifier).bump();
          return;
        }
      }
    }
  }

  Future<void> _startAction(
    BuildContext context,
    ModuleDefinitionData data,
    Map<String, Object?>? row, {
    bool add = false,
  }) async {
    final ModuleDefinition def = data.definition;
    if (add && def.onCreate != null) {
      await def.onCreate!(context, ref);
      if (!context.mounted) return;
      ref.invalidate(moduleDataProvider(def));
      ref.read(dataRevisionProvider.notifier).bump();
      return;
    }
    if (!add && row != null && def.onEdit != null) {
      await def.onEdit!(context, ref, row);
      if (!context.mounted) return;
      ref.invalidate(moduleDataProvider(def));
      ref.read(dataRevisionProvider.notifier).bump();
      return;
    }
    await _openEditor(context, data, row);
  }

  Future<void> _openEditor(
    BuildContext context,
    ModuleDefinitionData data,
    Map<String, Object?>? existing,
  ) async {
    final AppStrings s = AppLocalizations.of(context);
    final Organization? org = await ref.read(activeOrganizationProvider.future);
    if (org == null || !context.mounted) return;
    final ModuleDefinition def = data.definition;
    final Map<String, TextEditingController> controllers =
        <String, TextEditingController>{};
    final Map<String, bool> booleans = <String, bool>{};
    final Map<String, String?> selects = <String, String?>{};
    for (final ModuleField field in def.fields) {
      final Object? raw = existing != null
          ? existing[field.key]
          : (def.defaults[field.key] ?? field.defaultValue);
      if (field.type == ModuleFieldType.boolean) {
        booleans[field.key] = raw == 1 || raw == true;
      } else if (field.type == ModuleFieldType.select ||
          field.lookupTable != null) {
        selects[field.key] = raw?.toString();
      } else {
        String initial = raw?.toString() ?? '';
        if (field.type == ModuleFieldType.date && initial.length >= 10) {
          initial = initial.substring(0, 10);
        }
        controllers[field.key] = TextEditingController(text: initial);
      }
    }
    final bool? ok = await showDialog<bool>(
      context: context,
      builder: (BuildContext ctx) => StatefulBuilder(
        builder: (BuildContext ctx, StateSetter setDialogState) =>
            AlertDialog(
              title: Text(
                existing == null
                    ? '${s.addRecord} · ${def.title(s)}'
                    : '${s.editRecord} · ${def.title(s)}',
              ),
              content: SizedBox(
                width: 520,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      for (final ModuleField field in def.fields)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: _buildField(
                            ctx,
                            data,
                            field,
                            existing,
                            controllers,
                            booleans,
                            selects,
                            setDialogState,
                          ),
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
    );
    if (ok != true || !context.mounted) {
      for (final TextEditingController c in controllers.values) {
        c.dispose();
      }
      return;
    }
    final Map<String, Object?> values = <String, Object?>{};
    for (final ModuleField field in def.fields) {
      if (field.type == ModuleFieldType.boolean) {
        values[field.key] = (booleans[field.key] ?? false) ? 1 : 0;
        continue;
      }
      final Object? rawValue = field.type == ModuleFieldType.select ||
              field.lookupTable != null
          ? selects[field.key]
          : controllers[field.key]!.text.trim();
      final String text = rawValue?.toString().trim() ?? '';
      if (text.isEmpty) {
        if (field.required) {
          if (context.mounted) showFailure(context, s.requiredFields);
          return;
        }
        if (field.type == ModuleFieldType.text ||
            field.type == ModuleFieldType.multiline) {
          values[field.key] = '';
        } else if (field.type == ModuleFieldType.date) {
          values[field.key] = null;
        }
        continue;
      }
      if ((field.type == ModuleFieldType.number ||
              field.type == ModuleFieldType.money) &&
          Decimal.tryParse(text) == null) {
        if (context.mounted) showFailure(context, s.invalidValue);
        return;
      }
      values[field.key] = text;
    }
    for (final TextEditingController c in controllers.values) {
      c.dispose();
    }
    try {
      final Storage storage = await ref.read(storageProvider.future);
      await storage.transaction((StorageExecutor tx) async {
        final String id =
            existing?['id'] as String? ?? const IdGenerator().newId();
        if (existing == null) {
          await tx.insert(def.table, <String, Object?>{
            ...def.defaults,
            ...values,
            'id': id,
            'organization_id': org.id,
            if (def.table == 'shared_templates')
              'created_at': DateTime.now().toUtc().toIso8601String(),
            if (def.table == 'shared_templates')
              'updated_at': DateTime.now().toUtc().toIso8601String(),
          });
        } else {
          await tx.update(
            def.table,
            <String, Object?>{
              ...values,
              if (def.table == 'shared_templates')
                'updated_at': DateTime.now().toUtc().toIso8601String(),
            },
            where: 'id = ? AND organization_id = ?',
            whereArgs: <Object?>[id, org.id],
          );
        }
        await tx.insert('audit_logs', <String, Object?>{
          'id': const IdGenerator().newId(),
          'organization_id': org.id,
          'actor_user_id': ref.read(currentUserProvider)?.id ?? '',
          'action': existing == null ? 'create' : 'update',
          'entity_type': def.table,
          'entity_id': id,
          'before_json': existing == null ? '' : _rowSummary(existing),
          'after_json': _valuesSummary(values),
          'created_at': DateTime.now().toUtc().toIso8601String(),
        });
      });
      if (!context.mounted) return;
      ref.read(dataRevisionProvider.notifier).bump();
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(s.savedSuccessfully)));
    } catch (error) {
      if (context.mounted) showFailure(context, error);
    }
  }

  Widget _buildField(
    BuildContext ctx,
    ModuleDefinitionData data,
    ModuleField field,
    Map<String, Object?>? existing,
    Map<String, TextEditingController> controllers,
    Map<String, bool> booleans,
    Map<String, String?> selects,
    StateSetter setDialogState,
  ) {
    final AppStrings s = AppLocalizations.of(ctx);
    if (!field.editable && existing != null) {
      return InputDecorator(
        decoration: InputDecoration(labelText: field.label(s)),
        child: Text(existing[field.key]?.toString() ?? ''),
      );
    }
    if (field.type == ModuleFieldType.boolean) {
      return SwitchListTile(
        contentPadding: EdgeInsets.zero,
        title: Text(field.label(s)),
        value: booleans[field.key] ?? false,
        onChanged: (bool v) => setDialogState(() => booleans[field.key] = v),
      );
    }
    if (field.lookupTable != null) {
      final Map<String, String> lookup = data.lookups[field.key] ?? const {};
      String? current = selects[field.key];
      if (current != null && !lookup.containsKey(current)) current = null;
      return DropdownButtonFormField<String?>(
        initialValue: current,
        isExpanded: true,
        decoration: InputDecoration(labelText: field.label(s)),
        items: <DropdownMenuItem<String?>>[
          if (!field.required)
            DropdownMenuItem<String?>(value: null, child: Text(s.selectOption)),
          ...lookup.entries.map(
            (MapEntry<String, String> e) => DropdownMenuItem<String?>(
              value: e.key,
              child: Text(e.value, overflow: TextOverflow.ellipsis),
            ),
          ),
        ],
        onChanged: (String? v) => setDialogState(() => selects[field.key] = v),
      );
    }
    if (field.type == ModuleFieldType.select) {
      return DropdownButtonFormField<String?>(
        initialValue: selects[field.key],
        isExpanded: true,
        decoration: InputDecoration(labelText: field.label(s)),
        items: <DropdownMenuItem<String?>>[
          if (!field.required)
            DropdownMenuItem<String?>(value: null, child: Text(s.selectOption)),
          ...field.options.map(
            (ModuleFieldOption o) => DropdownMenuItem<String?>(
              value: o.value,
              child: Text(o.localized(s)),
            ),
          ),
        ],
        onChanged: (String? v) => setDialogState(() => selects[field.key] = v),
      );
    }
    if (field.type == ModuleFieldType.date) {
      final TextEditingController controller = controllers[field.key]!;
      return TextFormField(
        controller: controller,
        readOnly: true,
        decoration: InputDecoration(
          labelText: field.label(s),
          suffixIcon: const Icon(Icons.calendar_today_outlined),
        ),
        onTap: () async {
          final DateTime? initial = DateTime.tryParse(controller.text);
          final DateTime? picked = await showDatePicker(
            context: ctx,
            initialDate: initial ?? DateTime.now(),
            firstDate: DateTime(2000),
            lastDate: DateTime(2100),
          );
          if (picked != null) {
            controller.text = picked.toIso8601String().substring(0, 10);
          }
        },
      );
    }
    if (field.type == ModuleFieldType.multiline) {
      return TextField(
        controller: controllers[field.key],
        maxLines: 3,
        decoration: InputDecoration(labelText: field.label(s)),
      );
    }
    return TextField(
      controller: controllers[field.key],
      keyboardType:
          field.type == ModuleFieldType.number ||
              field.type == ModuleFieldType.money
          ? const TextInputType.numberWithOptions(decimal: true)
          : TextInputType.text,
      decoration: InputDecoration(
        labelText: field.label(s),
        hintText: field.type == ModuleFieldType.money
            ? data.currency
            : null,
      ),
    );
  }

  Future<void> _delete(
    BuildContext context,
    ModuleDefinitionData data,
    Map<String, Object?> row,
  ) async {
    final AppStrings s = AppLocalizations.of(context);
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext ctx) => AlertDialog(
        title: Text(s.deleteRecord),
        content: Text(s.deleteConfirm),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(s.cancel),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(s.deleteRecord),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    try {
      final Storage storage = await ref.read(storageProvider.future);
      final Organization? org = await ref.read(
        activeOrganizationProvider.future,
      );
      if (org == null) return;
      await storage.transaction((StorageExecutor tx) async {
        await tx.delete(
          data.definition.table,
          where: 'id = ? AND organization_id = ?',
          whereArgs: <Object?>[row['id'], org.id],
        );
        await tx.insert('audit_logs', <String, Object?>{
          'id': const IdGenerator().newId(),
          'organization_id': org.id,
          'actor_user_id': ref.read(currentUserProvider)?.id ?? '',
          'action': 'delete',
          'entity_type': data.definition.table,
          'entity_id': row['id'],
          'before_json': _rowSummary(row),
          'after_json': '',
          'created_at': DateTime.now().toUtc().toIso8601String(),
        });
      });
      if (!context.mounted) return;
      ref.read(dataRevisionProvider.notifier).bump();
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(s.deletedSuccessfully)));
    } catch (error) {
      if (context.mounted) showFailure(context, error);
    }
  }

  static String _rowSummary(Map<String, Object?> row) {
    final Map<String, Object?> copy = Map<String, Object?>.from(row);
    return copy.entries
        .take(12)
        .map((MapEntry<String, Object?> e) => '${e.key}=${e.value}')
        .join('; ');
  }

  static String _valuesSummary(Map<String, Object?> values) {
    return values.entries
        .map((MapEntry<String, Object?> e) => '${e.key}=${e.value}')
        .join('; ');
  }
}
