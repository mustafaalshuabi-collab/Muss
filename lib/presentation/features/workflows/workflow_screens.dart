// ignore_for_file: deprecated_member_use
import 'dart:convert';

import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:muss/core/errors/failures.dart';
import 'package:muss/core/l10n/app_localizations.dart';
import 'package:muss/core/money/money.dart';
import 'package:muss/core/security/password_hasher.dart';
import 'package:muss/core/storage/storage.dart';
import 'package:muss/core/utils/id.dart';
import 'package:muss/data/storage/sqlite_storage.dart';
import 'package:muss/domain/entities/accounting.dart';
import 'package:muss/domain/entities/commerce.dart';
import 'package:muss/domain/entities/organization.dart';
import 'package:muss/domain/update/update_models.dart';
import 'package:muss/presentation/features/dashboard/dashboard_workflows.dart';
import 'package:muss/presentation/features/modules/module_definitions.dart';
import 'package:muss/presentation/features/modules/module_screen.dart';
import 'package:muss/presentation/features/workflows/workflow_dialogs.dart';
import 'package:muss/presentation/providers/app_providers.dart';
import 'package:muss/presentation/providers/update_providers.dart';
import 'package:muss/presentation/widgets/ui_kit.dart';
import 'package:url_launcher/url_launcher.dart';

String _day(DateTime date) =>
    '${date.year.toString().padLeft(4, '0')}-'
    '${date.month.toString().padLeft(2, '0')}-'
    '${date.day.toString().padLeft(2, '0')}';

Future<void> _audit(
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

// ---------------------------------------------------------------------------
// Customer and supplier statements
// ---------------------------------------------------------------------------

class StatementLine {
  const StatementLine({
    required this.date,
    required this.description,
    required this.debit,
    required this.credit,
    required this.balance,
  });

  final DateTime date;
  final String description;
  final Money debit;
  final Money credit;
  final Money balance;
}

class ContactStatement {
  const ContactStatement({
    required this.contactId,
    required this.name,
    required this.lines,
    required this.closingBalance,
  });

  final String contactId;
  final String name;
  final List<StatementLine> lines;
  final Money closingBalance;
}

class StatementsData {
  const StatementsData({required this.statements, required this.currency});

  final List<ContactStatement> statements;
  final String currency;
}

final statementsProvider = FutureProvider.family<StatementsData, bool>((
  ref,
  isSupplier,
) async {
  final Storage storage = await ref.watch(storageProvider.future);
  final Organization? org = await ref.watch(activeOrganizationProvider.future);
  ref.watch(dataRevisionProvider);
  if (org == null) {
    return StatementsData(
      statements: const <ContactStatement>[],
      currency: defaultCurrencyCode,
    );
  }
  final String currency = org.functionalCurrency;
  final Money zero = Money.zero(currency);
  final String kind = isSupplier
      ? ContactKind.supplier.name
      : ContactKind.customer.name;
  final List<Map<String, Object?>> contacts = await storage.query(
    'contacts',
    where: 'organization_id = ? AND kind = ?',
    whereArgs: <Object?>[org.id, kind],
    orderBy: 'name ASC',
  );
  final List<Map<String, Object?>> documents = await storage.query(
    'documents',
    where: 'organization_id = ?',
    whereArgs: <Object?>[org.id],
  );
  final List<Map<String, Object?>> payments = await storage.query(
    'payments',
    where: 'organization_id = ?',
    whereArgs: <Object?>[org.id],
  );
  final List<ContactStatement> statements = <ContactStatement>[];
  for (final Map<String, Object?> contact in contacts) {
    final String contactId = contact['id'] as String;
    final List<_RawStatementRow> raw = <_RawStatementRow>[];
    final Money? opening = Money.tryParse(
      (contact['opening_balance'] as String?) ?? '',
      currency,
    );
    if (opening != null && !opening.isZero) {
      raw.add(
        _RawStatementRow(
          date: DateTime(2000),
          description: AppLocalizations.isArabic(ref.read(localeProvider))
              ? 'رصيد افتتاحي'
              : 'Opening balance',
          debit: isSupplier ? zero : opening,
          credit: isSupplier ? opening : zero,
        ),
      );
    }
    for (final Map<String, Object?> doc in documents) {
      if (doc['contact_id'] != contactId) continue;
      if (doc['status'] == DocumentStatus.cancelled.name) continue;
      final String docKind = (doc['kind'] as String?) ?? '';
      final Money total =
          Money.tryParse(doc['total'] as String?, currency) ?? zero;
      final DateTime? date = DateTime.tryParse((doc['date'] as String?) ?? '');
      if (date == null) continue;
      final String number = (doc['number'] as String?) ?? '';
      if (!isSupplier &&
          (docKind == DocumentKind.salesInvoice.code ||
              docKind == DocumentKind.creditNote.code)) {
        final bool isInvoice = docKind == DocumentKind.salesInvoice.code;
        raw.add(
          _RawStatementRow(
            date: date,
            description: isInvoice ? 'Invoice $number' : 'Credit note $number',
            debit: isInvoice ? total : zero,
            credit: isInvoice ? zero : total,
          ),
        );
      } else if (isSupplier &&
          (docKind == DocumentKind.purchaseBill.code ||
              docKind == DocumentKind.debitNote.code)) {
        final bool isBill = docKind == DocumentKind.purchaseBill.code;
        raw.add(
          _RawStatementRow(
            date: date,
            description: isBill ? 'Bill $number' : 'Debit note $number',
            debit: isBill ? zero : total,
            credit: isBill ? total : zero,
          ),
        );
      }
    }
    for (final Map<String, Object?> payment in payments) {
      if (payment['contact_id'] != contactId) continue;
      final String paymentKind = (payment['kind'] as String?) ?? '';
      final bool receipt = paymentKind == PaymentKind.receipt.name;
      if (isSupplier == receipt) continue;
      final Money amount =
          Money.tryParse(payment['amount'] as String?, currency) ?? zero;
      final DateTime? date = DateTime.tryParse(
        (payment['date'] as String?) ?? '',
      );
      if (date == null) continue;
      raw.add(
        _RawStatementRow(
          date: date,
          description:
              '${receipt ? 'Receipt' : 'Payment'} ${(payment['reference'] as String?) ?? ''}',
          debit: isSupplier ? amount : zero,
          credit: isSupplier ? zero : amount,
        ),
      );
    }
    raw.sort((_RawStatementRow a, _RawStatementRow b) {
      final int cmp = a.date.compareTo(b.date);
      return cmp;
    });
    Money running = zero;
    final List<StatementLine> lines = <StatementLine>[];
    for (final _RawStatementRow row in raw) {
      if (isSupplier) {
        running = running + row.credit - row.debit;
      } else {
        running = running + row.debit - row.credit;
      }
      lines.add(
        StatementLine(
          date: row.date,
          description: row.description,
          debit: row.debit,
          credit: row.credit,
          balance: running,
        ),
      );
    }
    statements.add(
      ContactStatement(
        contactId: contactId,
        name: (contact['name'] as String?) ?? '',
        lines: lines,
        closingBalance: running,
      ),
    );
  }
  return StatementsData(statements: statements, currency: currency);
});

class _RawStatementRow {
  const _RawStatementRow({
    required this.date,
    required this.description,
    required this.debit,
    required this.credit,
  });

  final DateTime date;
  final String description;
  final Money debit;
  final Money credit;
}

class StatementsScreen extends ConsumerStatefulWidget {
  const StatementsScreen({super.key, required this.isSupplier});

  final bool isSupplier;

  @override
  ConsumerState<StatementsScreen> createState() => _StatementsScreenState();
}

class _StatementsScreenState extends ConsumerState<StatementsScreen> {
  String? _selectedId;

  @override
  Widget build(BuildContext context) {
    final AppStrings s = AppLocalizations.of(context);
    final bool arabic = AppLocalizations.isArabic(
      Localizations.localeOf(context),
    );
    final String locale = arabic ? 'ar' : 'en';
    final AsyncValue<StatementsData> value = ref.watch(
      statementsProvider(widget.isSupplier),
    );
    return AsyncView<StatementsData>(
      value: value,
      onRetry: () => ref.invalidate(statementsProvider(widget.isSupplier)),
      builder: (BuildContext context, StatementsData data) {
        if (data.statements.isEmpty) {
          return EmptyState(
            title: s.noDataYet,
            message: widget.isSupplier ? s.noSuppliersHint : s.noCustomersHint,
            icon: Icons.people_outline,
          );
        }
        final ContactStatement selected = data.statements.firstWhere(
          (ContactStatement c) =>
              c.contactId == (_selectedId ?? data.statements.first.contactId),
          orElse: () => data.statements.first,
        );
        return ListView(
          padding: const EdgeInsets.all(18),
          children: <Widget>[
            Text(
              widget.isSupplier ? s.supplierStatements : s.customerStatements,
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 4),
            Text(
              s.contactStatementNote,
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 14),
            SectionCard(
              title: widget.isSupplier ? s.selectSupplier : s.selectCustomer,
              child: DropdownButtonFormField<String>(
                initialValue: selected.contactId,
                isExpanded: true,
                decoration: InputDecoration(
                  labelText: widget.isSupplier ? s.supplier : s.customer,
                ),
                items: data.statements
                    .map(
                      (ContactStatement c) => DropdownMenuItem<String>(
                        value: c.contactId,
                        child: Text(
                          '${c.name} · ${c.closingBalance.format(locale: locale)}',
                        ),
                      ),
                    )
                    .toList(),
                onChanged: (String? v) => setState(() => _selectedId = v),
              ),
            ),
            const SizedBox(height: 14),
            SectionCard(
              title: selected.name,
              trailing: MoneyText(
                amount: selected.closingBalance,
                locale: locale,
              ),
              child: selected.lines.isEmpty
                  ? EmptyState(title: s.noStatementData)
                  : SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: DataTable(
                        columns: <DataColumn>[
                          DataColumn(label: Text(s.date)),
                          DataColumn(label: Text(s.description)),
                          DataColumn(label: Text(s.debit)),
                          DataColumn(label: Text(s.credit)),
                          DataColumn(label: Text(s.runningBalance)),
                        ],
                        rows: selected.lines
                            .map(
                              (StatementLine line) => DataRow(
                                cells: <DataCell>[
                                  DataCell(Text(formatDate(line.date, locale))),
                                  DataCell(Text(line.description)),
                                  DataCell(
                                    Text(line.debit.format(locale: locale)),
                                  ),
                                  DataCell(
                                    Text(line.credit.format(locale: locale)),
                                  ),
                                  DataCell(
                                    Text(line.balance.format(locale: locale)),
                                  ),
                                ],
                              ),
                            )
                            .toList(),
                      ),
                    ),
            ),
          ],
        );
      },
    );
  }
}

// ---------------------------------------------------------------------------
// Opening balances
// ---------------------------------------------------------------------------

class _OpeningBalanceRow {
  const _OpeningBalanceRow({
    required this.id,
    required this.accountName,
    required this.accountCode,
    required this.periodName,
    required this.debit,
    required this.credit,
    required this.posted,
  });

  final String id;
  final String accountName;
  final String accountCode;
  final String periodName;
  final Money debit;
  final Money credit;
  final bool posted;
}

class _OpeningBalancesData {
  const _OpeningBalancesData({
    required this.accounts,
    required this.periods,
    required this.rows,
    required this.currency,
  });

  final List<Map<String, Object?>> accounts;
  final List<Map<String, Object?>> periods;
  final List<_OpeningBalanceRow> rows;
  final String currency;
}

final _openingBalancesProvider = FutureProvider<_OpeningBalancesData>((
  ref,
) async {
  final Storage storage = await ref.watch(storageProvider.future);
  final Organization? org = await ref.watch(activeOrganizationProvider.future);
  ref.watch(dataRevisionProvider);
  if (org == null) {
    return const _OpeningBalancesData(
      accounts: <Map<String, Object?>>[],
      periods: <Map<String, Object?>>[],
      rows: <_OpeningBalanceRow>[],
      currency: defaultCurrencyCode,
    );
  }
  final String currency = org.functionalCurrency;
  final List<Map<String, Object?>> accounts = await storage.query(
    'accounts',
    where: 'organization_id = ? AND is_postable = 1',
    whereArgs: <Object?>[org.id],
    orderBy: 'code ASC',
  );
  final List<Map<String, Object?>> periods = await storage.query(
    'financial_periods',
    where: 'organization_id = ?',
    whereArgs: <Object?>[org.id],
    orderBy: 'start_date DESC',
  );
  final List<Map<String, Object?>> balances = await storage.query(
    'opening_balances',
    where: 'organization_id = ?',
    whereArgs: <Object?>[org.id],
    orderBy: 'updated_at DESC',
  );
  final Map<String, Map<String, Object?>> accountById =
      <String, Map<String, Object?>>{
        for (final Map<String, Object?> a in accounts) a['id'] as String: a,
      };
  final Map<String, Map<String, Object?>> periodById =
      <String, Map<String, Object?>>{
        for (final Map<String, Object?> p in periods) p['id'] as String: p,
      };
  final List<_OpeningBalanceRow> rows = balances
      .map((Map<String, Object?> b) {
        final Map<String, Object?>? account =
            accountById[b['account_id'] as String];
        final Map<String, Object?>? period =
            periodById[b['period_id'] as String?];
        return _OpeningBalanceRow(
          id: b['id'] as String,
          accountName: (account?['name'] as String?) ?? '',
          accountCode: (account?['code'] as String?) ?? '',
          periodName: (period?['name'] as String?) ?? '',
          debit:
              Money.tryParse(b['debit'] as String?, currency) ??
              Money.zero(currency),
          credit:
              Money.tryParse(b['credit'] as String?, currency) ??
              Money.zero(currency),
          posted: b['journal_entry_id'] != null,
        );
      })
      .toList(growable: false);
  return _OpeningBalancesData(
    accounts: accounts,
    periods: periods,
    rows: rows,
    currency: currency,
  );
});

class OpeningBalancesScreen extends ConsumerWidget {
  const OpeningBalancesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppStrings s = AppLocalizations.of(context);
    final bool arabic = AppLocalizations.isArabic(
      Localizations.localeOf(context),
    );
    final String locale = arabic ? 'ar' : 'en';
    final AsyncValue<_OpeningBalancesData> value = ref.watch(
      _openingBalancesProvider,
    );
    return AsyncView<_OpeningBalancesData>(
      value: value,
      onRetry: () => ref.invalidate(_openingBalancesProvider),
      builder: (BuildContext context, _OpeningBalancesData data) {
        final Money zero = Money.zero(data.currency);
        Money totalDebit = zero;
        Money totalCredit = zero;
        for (final _OpeningBalanceRow row in data.rows) {
          if (row.posted) continue;
          totalDebit += row.debit;
          totalCredit += row.credit;
        }
        final bool balanced = totalDebit == totalCredit;
        final bool hasUnposted = data.rows.any(
          (_OpeningBalanceRow r) => !r.posted,
        );
        return ListView(
          padding: const EdgeInsets.all(18),
          children: <Widget>[
            Row(
              children: <Widget>[
                Expanded(
                  child: Text(
                    s.openingBalances,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),
                FilledButton.icon(
                  onPressed: () => _stage(context, ref, data),
                  icon: const Icon(Icons.add),
                  label: Text(s.addRecord),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              s.openingBalanceHint,
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 14),
            responsiveGrid(
              context: context,
              children: <Widget>[
                MetricCard(
                  label: s.debit,
                  value: totalDebit.format(locale: locale),
                  icon: Icons.call_received_outlined,
                ),
                MetricCard(
                  label: s.credit,
                  value: totalCredit.format(locale: locale),
                  icon: Icons.call_made_outlined,
                ),
                MetricCard(
                  label: s.balance,
                  value: balanced ? s.balanced : s.unbalanced,
                  icon: balanced
                      ? Icons.check_circle_outline
                      : Icons.warning_amber,
                ),
              ],
            ),
            const SizedBox(height: 14),
            if (hasUnposted) ...<Widget>[
              Align(
                alignment: AlignmentDirectional.centerEnd,
                child: FilledButton.icon(
                  onPressed: balanced ? () => _post(context, ref) : null,
                  icon: const Icon(Icons.post_add_outlined),
                  label: Text(s.postOpeningBalances),
                ),
              ),
              if (!balanced)
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(
                    s.openingBalanceUnbalanced,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                ),
              const SizedBox(height: 10),
            ],
            SectionCard(
              title: s.openingBalances,
              child: data.rows.isEmpty
                  ? EmptyState(title: s.noOpeningBalances)
                  : Column(
                      children: data.rows
                          .map(
                            (_OpeningBalanceRow row) => ListTile(
                              dense: true,
                              leading: Icon(
                                row.posted
                                    ? Icons.lock_outline
                                    : Icons.edit_note_outlined,
                              ),
                              title: Text(
                                '${row.accountCode} · ${row.accountName}',
                              ),
                              subtitle: Text(
                                <String>[
                                  if (row.periodName.isNotEmpty) row.periodName,
                                  '${s.debit}: ${row.debit.format(locale: locale)}',
                                  '${s.credit}: ${row.credit.format(locale: locale)}',
                                ].join(' · '),
                              ),
                              trailing: row.posted
                                  ? Text(s.posted)
                                  : IconButton(
                                      tooltip: s.delete,
                                      icon: const Icon(Icons.delete_outline),
                                      onPressed: () =>
                                          _delete(context, ref, row),
                                    ),
                            ),
                          )
                          .toList(),
                    ),
            ),
          ],
        );
      },
    );
  }

  static Future<void> _stage(
    BuildContext context,
    WidgetRef ref,
    _OpeningBalancesData data,
  ) async {
    final AppStrings s = AppLocalizations.of(context);
    if (!ensurePermission(context, ref, Permissions.accountManage)) return;
    final Organization? org = await ref.read(activeOrganizationProvider.future);
    if (org == null || !context.mounted) return;
    if (data.accounts.isEmpty) {
      showFailure(context, s.noDataHint);
      return;
    }
    String accountId = data.accounts.first['id'] as String;
    String? periodId;
    final TextEditingController debit = TextEditingController(text: '0.00');
    final TextEditingController credit = TextEditingController(text: '0.00');
    final bool? ok = await showDialog<bool>(
      context: context,
      builder: (BuildContext ctx) => StatefulBuilder(
        builder: (BuildContext ctx, StateSetter setDialogState) => AlertDialog(
          title: Text(s.addRecord),
          content: SizedBox(
            width: 460,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  DropdownButtonFormField<String>(
                    initialValue: accountId,
                    isExpanded: true,
                    decoration: InputDecoration(labelText: s.account),
                    items: data.accounts
                        .map(
                          (Map<String, Object?> a) => DropdownMenuItem<String>(
                            value: a['id'] as String,
                            child: Text(
                              '${a['code']} · ${a['name']}',
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        )
                        .toList(),
                    onChanged: (String? v) =>
                        setDialogState(() => accountId = v ?? accountId),
                  ),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<String?>(
                    initialValue: periodId,
                    isExpanded: true,
                    decoration: InputDecoration(labelText: s.period),
                    items: <DropdownMenuItem<String?>>[
                      DropdownMenuItem<String?>(
                        value: null,
                        child: Text(s.allPeriods),
                      ),
                      ...data.periods.map(
                        (Map<String, Object?> p) => DropdownMenuItem<String?>(
                          value: p['id'] as String,
                          child: Text((p['name'] as String?) ?? ''),
                        ),
                      ),
                    ],
                    onChanged: (String? v) =>
                        setDialogState(() => periodId = v),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: debit,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: InputDecoration(
                      labelText: '${s.debit} (${data.currency})',
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: credit,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: InputDecoration(
                      labelText: '${s.credit} (${data.currency})',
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
      debit.dispose();
      credit.dispose();
      return;
    }
    final Money debitMoney =
        Money.tryParse(debit.text.trim(), data.currency) ??
        Money.zero(data.currency);
    final Money creditMoney =
        Money.tryParse(credit.text.trim(), data.currency) ??
        Money.zero(data.currency);
    debit.dispose();
    credit.dispose();
    if (debitMoney.isNegative ||
        creditMoney.isNegative ||
        (debitMoney.isPositive && creditMoney.isPositive) ||
        (!debitMoney.isPositive && !creditMoney.isPositive)) {
      showFailure(context, Exception(s.invalidAmount));
      return;
    }
    try {
      final Storage storage = await ref.read(storageProvider.future);
      await storage.transaction((StorageExecutor tx) async {
        await ref
            .read(extendedServiceProvider)
            .stageOpeningBalance(
              tx,
              organizationId: org.id,
              accountId: accountId,
              periodId: periodId,
              debit: debitMoney,
              credit: creditMoney,
            );
        await _audit(
          tx,
          ref,
          org.id,
          'opening_balance.stage',
          'opening_balance',
          accountId,
        );
      });
      if (!context.mounted) return;
      ref.read(dataRevisionProvider.notifier).bump();
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(s.openingBalanceSaved)));
    } catch (error) {
      if (context.mounted) showFailure(context, error);
    }
  }

  static Future<void> _delete(
    BuildContext context,
    WidgetRef ref,
    _OpeningBalanceRow row,
  ) async {
    final AppStrings s = AppLocalizations.of(context);
    if (!ensurePermission(context, ref, Permissions.accountManage)) return;
    final Organization? org = await ref.read(activeOrganizationProvider.future);
    if (org == null || !context.mounted) return;
    final bool ok = await confirmAction(
      context,
      title: s.deleteRecord,
      message: s.deleteConfirm,
    );
    if (!ok || !context.mounted) return;
    try {
      final Storage storage = await ref.read(storageProvider.future);
      await storage.transaction((StorageExecutor tx) async {
        await ref
            .read(extendedServiceProvider)
            .deleteOpeningBalance(tx, organizationId: org.id, id: row.id);
      });
      if (context.mounted) ref.read(dataRevisionProvider.notifier).bump();
    } catch (error) {
      if (context.mounted) showFailure(context, error);
    }
  }

  static Future<void> _post(BuildContext context, WidgetRef ref) async {
    final AppStrings s = AppLocalizations.of(context);
    if (!ensurePermission(context, ref, Permissions.journalPost)) return;
    final Organization? org = await ref.read(activeOrganizationProvider.future);
    if (org == null || !context.mounted) return;
    final bool ok = await confirmAction(
      context,
      title: s.postOpeningBalances,
      message: s.openingBalanceHint,
    );
    if (!ok || !context.mounted) return;
    try {
      final Storage storage = await ref.read(storageProvider.future);
      final String actorId = ref.read(currentUserProvider)?.id ?? '';
      await storage.transaction((StorageExecutor tx) async {
        await ref
            .read(extendedServiceProvider)
            .postOpeningBalances(
              tx,
              organization: org,
              date: DateTime.now(),
              actorId: actorId,
            );
      });
      if (!context.mounted) return;
      ref.read(dataRevisionProvider.notifier).bump();
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(s.openingBalancesPosted)));
    } catch (error) {
      if (context.mounted) showFailure(context, error);
    }
  }
}

// ---------------------------------------------------------------------------
// Fiscal periods and closing entries
// ---------------------------------------------------------------------------

final ModuleDefinition fiscalPeriodsDefinition = ModuleDefinition(
  id: 'fiscal_periods',
  table: 'financial_periods',
  title: (AppStrings s) => s.fiscalPeriods,
  icon: Icons.date_range_outlined,
  titleField: 'name',
  subtitleFields: const <String>['start_date', 'end_date', 'status'],
  searchFields: const <String>['name', 'status'],
  orderBy: 'start_date DESC',
  fields: <ModuleField>[
    ModuleField(
      key: 'name',
      label: (AppStrings s) => s.periodName,
      required: true,
    ),
    ModuleField(
      key: 'start_date',
      label: (AppStrings s) => s.periodStart,
      type: ModuleFieldType.date,
      required: true,
    ),
    ModuleField(
      key: 'end_date',
      label: (AppStrings s) => s.periodEnd,
      type: ModuleFieldType.date,
      required: true,
    ),
    ModuleField(
      key: 'status',
      label: (AppStrings s) => s.status,
      type: ModuleFieldType.select,
      options: const <ModuleFieldOption>[
        ModuleFieldOption('open', 'Open', labelAr: 'مفتوح'),
        ModuleFieldOption('closed', 'Closed', labelAr: 'مغلق'),
      ],
    ),
  ],
  defaults: const <String, Object?>{'status': 'open'},
  canDelete: false,
  actions: <ModuleAction>[
    ModuleAction(
      label: (AppStrings s) => s.closePeriodLabel,
      icon: Icons.lock_outline,
      run: (BuildContext context, WidgetRef ref, Map<String, Object?>? row) =>
          _togglePeriod(context, ref, row, close: true),
    ),
    ModuleAction(
      label: (AppStrings s) => s.openPeriod,
      icon: Icons.lock_open_outlined,
      run: (BuildContext context, WidgetRef ref, Map<String, Object?>? row) =>
          _togglePeriod(context, ref, row, close: false),
    ),
  ],
  permissionView: Permissions.accountView,
  permissionManage: Permissions.settingsManage,
);

Future<void> _togglePeriod(
  BuildContext context,
  WidgetRef ref,
  Map<String, Object?>? row, {
  required bool close,
}) async {
  if (row == null) return;
  final AppStrings s = AppLocalizations.of(context);
  if (!ensurePermission(context, ref, Permissions.settingsManage)) return;
  final Organization? org = await ref.read(activeOrganizationProvider.future);
  if (org == null || !context.mounted) return;
  if ((row['status'] as String?) == (close ? 'closed' : 'open')) return;
  final bool? confirmed = await showDialog<bool>(
    context: context,
    builder: (BuildContext ctx) => AlertDialog(
      title: Text(close ? s.closePeriodLabel : s.openPeriod),
      content: Text(close ? s.confirmClosePeriod : s.confirmReopenPeriod),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.pop(ctx, false),
          child: Text(s.cancel),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(ctx, true),
          child: Text(s.confirm),
        ),
      ],
    ),
  );
  if (confirmed != true || !context.mounted) return;
  try {
    final Storage storage = await ref.read(storageProvider.future);
    final String actorId = ref.read(currentUserProvider)?.id ?? '';
    if (close) {
      await ref
          .read(setupServiceProvider)
          .closePeriod(
            storage,
            organizationId: org.id,
            periodId: row['id'] as String,
            actorId: actorId,
          );
    } else {
      await ref
          .read(setupServiceProvider)
          .reopenPeriod(
            storage,
            organizationId: org.id,
            periodId: row['id'] as String,
            actorId: actorId,
          );
    }
    if (!context.mounted) return;
    ref.read(dataRevisionProvider.notifier).bump();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(close ? s.closePeriodSuccess : s.periodReopened)),
    );
  } catch (error) {
    if (context.mounted) showFailure(context, error);
  }
}

final ModuleDefinition closingEntriesDefinition = ModuleDefinition(
  id: 'closing_entries',
  table: 'financial_periods',
  title: (AppStrings s) => s.closingEntries,
  subtitle: (AppStrings s) => s.closingEntryNote,
  icon: Icons.account_balance_outlined,
  titleField: 'name',
  subtitleFields: const <String>['start_date', 'end_date', 'status'],
  searchFields: const <String>['name', 'status'],
  orderBy: 'start_date DESC',
  fields: <ModuleField>[
    ModuleField(key: 'name', label: (AppStrings s) => s.periodName),
    ModuleField(
      key: 'start_date',
      label: (AppStrings s) => s.periodStart,
      type: ModuleFieldType.date,
    ),
    ModuleField(
      key: 'end_date',
      label: (AppStrings s) => s.periodEnd,
      type: ModuleFieldType.date,
    ),
    ModuleField(key: 'status', label: (AppStrings s) => s.status),
  ],
  canCreate: false,
  canEdit: false,
  canDelete: false,
  actions: <ModuleAction>[
    ModuleAction(
      label: (AppStrings s) => s.postClosingEntry,
      icon: Icons.post_add_outlined,
      run:
          (
            BuildContext context,
            WidgetRef ref,
            Map<String, Object?>? row,
          ) async {
            if (row == null) return;
            final AppStrings s = AppLocalizations.of(context);
            if (!ensurePermission(context, ref, Permissions.journalPost))
              return;
            final Organization? org = await ref.read(
              activeOrganizationProvider.future,
            );
            if (org == null || !context.mounted) return;
            try {
              final Storage storage = await ref.read(storageProvider.future);
              final String actorId = ref.read(currentUserProvider)?.id ?? '';
              final JournalEntry? journal = await storage.transaction(
                (StorageExecutor tx) => ref
                    .read(extendedServiceProvider)
                    .postClosingEntry(
                      tx,
                      organization: org,
                      period: row,
                      actorId: actorId,
                    ),
              );
              if (!context.mounted) return;
              ref.read(dataRevisionProvider.notifier).bump();
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    journal == null ? s.noClosingBalance : s.closingEntryPosted,
                  ),
                ),
              );
            } catch (error) {
              if (context.mounted) showFailure(context, error);
            }
          },
    ),
  ],
  permissionView: Permissions.accountView,
  permissionManage: Permissions.journalPost,
);

// ---------------------------------------------------------------------------
// Roles, permissions matrix and cashiers
// ---------------------------------------------------------------------------

final _rolesProvider = FutureProvider<List<Map<String, Object?>>>((ref) async {
  final Storage storage = await ref.watch(storageProvider.future);
  final Organization? org = await ref.watch(activeOrganizationProvider.future);
  ref.watch(dataRevisionProvider);
  if (org == null) return const <Map<String, Object?>>[];
  return storage.query(
    'roles',
    where: 'organization_id = ?',
    whereArgs: <Object?>[org.id],
    orderBy: 'is_system DESC, name ASC',
  );
});

Set<String> _decodePermissions(Object? raw) {
  if (raw is String && raw.isNotEmpty) {
    try {
      final Object? decoded = jsonDecode(raw);
      if (decoded is List<Object?>) {
        return decoded.whereType<String>().toSet();
      }
    } on FormatException {
      return <String>{};
    }
  }
  return <String>{};
}

class RolesScreen extends ConsumerWidget {
  const RolesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppStrings s = AppLocalizations.of(context);
    final AsyncValue<List<Map<String, Object?>>> roles = ref.watch(
      _rolesProvider,
    );
    return AsyncView<List<Map<String, Object?>>>(
      value: roles,
      onRetry: () => ref.invalidate(_rolesProvider),
      builder: (BuildContext context, List<Map<String, Object?>> data) => ListView(
        padding: const EdgeInsets.all(18),
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  s.roles,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ),
              FilledButton.icon(
                onPressed: () => _editRole(context, ref, null),
                icon: const Icon(Icons.add),
                label: Text(s.addRole),
              ),
            ],
          ),
          const SizedBox(height: 14),
          if (data.isEmpty)
            Card(
              child: EmptyState(
                title: s.noRoles,
                message: s.rolePermissions,
                icon: Icons.admin_panel_settings_outlined,
              ),
            )
          else
            Card(
              child: Column(
                children: data
                    .map(
                      (Map<String, Object?> role) => ListTile(
                        leading: const Icon(
                          Icons.admin_panel_settings_outlined,
                        ),
                        title: Text((role['name'] as String?) ?? ''),
                        subtitle: Text(
                          '${s.permissions}: ${_decodePermissions(role['permissions_json']).length}',
                        ),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: <Widget>[
                            if ((role['is_system'] as int?) == 1)
                              Padding(
                                padding: const EdgeInsetsDirectional.only(
                                  end: 8,
                                ),
                                child: Text(
                                  s.systemRoles,
                                  style: Theme.of(context).textTheme.bodySmall,
                                ),
                              ),
                            IconButton(
                              tooltip: s.edit,
                              icon: const Icon(Icons.edit_outlined),
                              onPressed: () => _editRole(context, ref, role),
                            ),
                            if ((role['is_system'] as int?) != 1)
                              IconButton(
                                tooltip: s.delete,
                                icon: const Icon(Icons.delete_outline),
                                onPressed: () =>
                                    _deleteRole(context, ref, role),
                              ),
                          ],
                        ),
                      ),
                    )
                    .toList(),
              ),
            ),
        ],
      ),
    );
  }

  static Future<void> _editRole(
    BuildContext context,
    WidgetRef ref,
    Map<String, Object?>? existing,
  ) async {
    final AppStrings s = AppLocalizations.of(context);
    if (!ensurePermission(context, ref, Permissions.settingsManage)) return;
    final Organization? org = await ref.read(activeOrganizationProvider.future);
    if (org == null || !context.mounted) return;
    final TextEditingController name = TextEditingController(
      text: (existing?['name'] as String?) ?? '',
    );
    final Set<String> selected = _decodePermissions(
      existing?['permissions_json'],
    );
    final List<String> all = Permissions.all.toList()..sort();
    final bool? ok = await showDialog<bool>(
      context: context,
      builder: (BuildContext ctx) => StatefulBuilder(
        builder: (BuildContext ctx, StateSetter setDialogState) => AlertDialog(
          title: Text(existing == null ? s.addRole : s.edit),
          content: SizedBox(
            width: 540,
            height: 480,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                TextField(
                  controller: name,
                  decoration: InputDecoration(labelText: s.roleName),
                ),
                const SizedBox(height: 10),
                Row(
                  children: <Widget>[
                    TextButton(
                      onPressed: () => setDialogState(() {
                        selected
                          ..clear()
                          ..addAll(all);
                      }),
                      child: Text(s.selectAll),
                    ),
                    TextButton(
                      onPressed: () => setDialogState(selected.clear),
                      child: Text(s.clearAll),
                    ),
                  ],
                ),
                Expanded(
                  child: ListView(
                    children: all
                        .map(
                          (String permission) => CheckboxListTile(
                            dense: true,
                            contentPadding: EdgeInsets.zero,
                            title: Text(permission),
                            value: selected.contains(permission),
                            onChanged: (bool? value) => setDialogState(() {
                              if (value == true) {
                                selected.add(permission);
                              } else {
                                selected.remove(permission);
                              }
                            }),
                          ),
                        )
                        .toList(),
                  ),
                ),
              ],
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
      name.dispose();
      return;
    }
    final String roleName = name.text.trim();
    name.dispose();
    if (roleName.isEmpty) {
      showFailure(context, Exception(s.roleNameRequired));
      return;
    }
    try {
      final Storage storage = await ref.read(storageProvider.future);
      await storage.transaction((StorageExecutor tx) async {
        final Map<String, Object?> values = <String, Object?>{
          'name': roleName,
          'permissions_json': jsonEncode(selected.toList()..sort()),
        };
        String id;
        if (existing == null) {
          id = const IdGenerator().newId();
          await tx.insert('roles', <String, Object?>{
            'id': id,
            'organization_id': org.id,
            ...values,
            'is_system': 0,
          });
        } else {
          id = existing['id'] as String;
          await tx.update(
            'roles',
            values,
            where: 'id = ? AND organization_id = ?',
            whereArgs: <Object?>[id, org.id],
          );
        }
        await _audit(tx, ref, org.id, 'role.save', 'role', id);
      });
      if (!context.mounted) return;
      ref.read(dataRevisionProvider.notifier).bump();
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(s.roleSaved)));
    } catch (error) {
      if (context.mounted) showFailure(context, error);
    }
  }

  static Future<void> _deleteRole(
    BuildContext context,
    WidgetRef ref,
    Map<String, Object?> role,
  ) async {
    final AppStrings s = AppLocalizations.of(context);
    if (!ensurePermission(context, ref, Permissions.settingsManage)) return;
    final Organization? org = await ref.read(activeOrganizationProvider.future);
    if (org == null || !context.mounted) return;
    final bool ok = await confirmAction(
      context,
      title: s.deleteRecord,
      message: s.deleteConfirm,
    );
    if (!ok || !context.mounted) return;
    try {
      final Storage storage = await ref.read(storageProvider.future);
      await storage.transaction((StorageExecutor tx) async {
        await tx.delete(
          'roles',
          where: 'id = ? AND organization_id = ? AND is_system = 0',
          whereArgs: <Object?>[role['id'], org.id],
        );
        await _audit(
          tx,
          ref,
          org.id,
          'role.delete',
          'role',
          role['id'] as String,
        );
      });
      if (context.mounted) ref.read(dataRevisionProvider.notifier).bump();
    } catch (error) {
      if (context.mounted) showFailure(context, error);
    }
  }
}

class PermissionsMatrixScreen extends ConsumerWidget {
  const PermissionsMatrixScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppStrings s = AppLocalizations.of(context);
    final AsyncValue<List<Map<String, Object?>>> roles = ref.watch(
      _rolesProvider,
    );
    return AsyncView<List<Map<String, Object?>>>(
      value: roles,
      onRetry: () => ref.invalidate(_rolesProvider),
      builder: (BuildContext context, List<Map<String, Object?>> data) {
        if (data.isEmpty) {
          return EmptyState(
            title: s.noRoles,
            message: s.rolePermissions,
            icon: Icons.verified_user_outlined,
          );
        }
        final List<AppRole> systemRoles = AppRole.values
            .where((AppRole r) => r != AppRole.custom)
            .toList();
        return ListView(
          padding: const EdgeInsets.all(18),
          children: <Widget>[
            Text(s.permissions, style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 14),
            SectionCard(
              title: s.systemRoles,
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: DataTable(
                  columns: <DataColumn>[
                    DataColumn(label: Text(s.permissions)),
                    ...systemRoles.map(
                      (AppRole r) => DataColumn(label: Text(r.name)),
                    ),
                  ],
                  rows: (Permissions.all.toList()..sort())
                      .map(
                        (String permission) => DataRow(
                          cells: <DataCell>[
                            DataCell(Text(permission)),
                            ...systemRoles.map(
                              (AppRole r) => DataCell(
                                Icon(
                                  r.defaultPermissions.contains(permission)
                                      ? Icons.check
                                      : Icons.close,
                                  size: 18,
                                ),
                              ),
                            ),
                          ],
                        ),
                      )
                      .toList(),
                ),
              ),
            ),
            const SizedBox(height: 14),
            SectionCard(
              title: s.customRoles,
              child: Column(
                children: data
                    .where(
                      (Map<String, Object?> r) => (r['is_system'] as int?) != 1,
                    )
                    .map(
                      (Map<String, Object?> role) => ListTile(
                        dense: true,
                        title: Text((role['name'] as String?) ?? ''),
                        subtitle: Text(
                          (_decodePermissions(
                            role['permissions_json'],
                          ).toList()..sort()).join(', '),
                        ),
                      ),
                    )
                    .toList(),
              ),
            ),
          ],
        );
      },
    );
  }
}

final _cashiersProvider = FutureProvider<List<Map<String, Object?>>>((
  ref,
) async {
  final Storage storage = await ref.watch(storageProvider.future);
  final Organization? org = await ref.watch(activeOrganizationProvider.future);
  ref.watch(dataRevisionProvider);
  if (org == null) return const <Map<String, Object?>>[];
  return storage.query(
    'users',
    where: 'organization_id = ? AND role = ?',
    whereArgs: <Object?>[org.id, AppRole.cashier.name],
    orderBy: 'display_name ASC',
  );
});

class CashierManagementScreen extends ConsumerWidget {
  const CashierManagementScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppStrings s = AppLocalizations.of(context);
    final AsyncValue<List<Map<String, Object?>>> cashiers = ref.watch(
      _cashiersProvider,
    );
    return AsyncView<List<Map<String, Object?>>>(
      value: cashiers,
      onRetry: () => ref.invalidate(_cashiersProvider),
      builder: (BuildContext context, List<Map<String, Object?>> data) =>
          ListView(
            padding: const EdgeInsets.all(18),
            children: <Widget>[
              Row(
                children: <Widget>[
                  Expanded(
                    child: Text(
                      s.cashierManagement,
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                  ),
                  FilledButton.icon(
                    onPressed: () => _addCashier(context, ref),
                    icon: const Icon(Icons.person_add_alt_1_outlined),
                    label: Text(s.addUser),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Card(
                child: data.isEmpty
                    ? EmptyState(title: s.noUsers, message: s.noDataHint)
                    : Column(
                        children: data
                            .map(
                              (Map<String, Object?> user) => ListTile(
                                leading: const Icon(
                                  Icons.point_of_sale_outlined,
                                ),
                                title: Text(
                                  (user['display_name'] as String?) ?? '',
                                ),
                                subtitle: Text(
                                  (user['email'] as String?) ?? '',
                                ),
                                trailing:
                                    ((user['is_active'] as int?) ?? 1) != 0
                                    ? Text(s.active)
                                    : Text(s.inactive),
                              ),
                            )
                            .toList(),
                      ),
              ),
            ],
          ),
    );
  }

  static Future<void> _addCashier(BuildContext context, WidgetRef ref) async {
    final AppStrings s = AppLocalizations.of(context);
    if (!ensurePermission(context, ref, Permissions.settingsManage)) return;
    final Organization? org = await ref.read(activeOrganizationProvider.future);
    if (org == null || !context.mounted) return;
    final TextEditingController name = TextEditingController();
    final TextEditingController email = TextEditingController();
    final TextEditingController password = TextEditingController();
    final bool? ok = await showDialog<bool>(
      context: context,
      builder: (BuildContext ctx) => AlertDialog(
        title: Text(s.addUser),
        content: SizedBox(
          width: 420,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              TextField(
                controller: name,
                decoration: InputDecoration(labelText: s.userName),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: email,
                keyboardType: TextInputType.emailAddress,
                decoration: InputDecoration(labelText: s.email),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: password,
                obscureText: true,
                decoration: InputDecoration(labelText: s.password),
              ),
            ],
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
    );
    if (ok != true || !context.mounted) {
      name.dispose();
      email.dispose();
      password.dispose();
      return;
    }
    if (name.text.trim().isEmpty ||
        email.text.trim().isEmpty ||
        password.text.length < 6) {
      name.dispose();
      email.dispose();
      password.dispose();
      showFailure(context, Exception(s.invalidValue));
      return;
    }
    final String displayName = name.text.trim();
    final String userEmail = email.text.trim().toLowerCase();
    final String pass = password.text;
    name.dispose();
    email.dispose();
    password.dispose();
    try {
      final Storage storage = await ref.read(storageProvider.future);
      await storage.transaction((StorageExecutor tx) async {
        final String id = const IdGenerator().newId();
        await tx.insert('users', <String, Object?>{
          'id': id,
          'organization_id': org.id,
          'email': userEmail,
          'display_name': displayName,
          'role': AppRole.cashier.name,
          'permissions_json': '[]',
          'password_hash': PasswordHasher.hash(pass),
          'is_active': 1,
          'created_at': DateTime.now().toUtc().toIso8601String(),
        });
        await _audit(tx, ref, org.id, 'user.create', 'user', id);
      });
      if (!context.mounted) return;
      ref.read(dataRevisionProvider.notifier).bump();
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(s.userSaved)));
    } catch (error) {
      if (context.mounted) showFailure(context, error);
    }
  }
}

// ---------------------------------------------------------------------------
// Branch performance and low stock
// ---------------------------------------------------------------------------

class _BranchMetric {
  const _BranchMetric({
    required this.id,
    required this.name,
    required this.code,
    required this.sales,
    required this.purchases,
    required this.invoices,
    required this.receipts,
  });

  final String id;
  final String name;
  final String code;
  final Money sales;
  final Money purchases;
  final int invoices;
  final Money receipts;
}

class _BranchPerformanceData {
  const _BranchPerformanceData({
    required this.branches,
    required this.currency,
  });

  final List<_BranchMetric> branches;
  final String currency;
}

final _branchPerformanceProvider = FutureProvider<_BranchPerformanceData>((
  ref,
) async {
  final Storage storage = await ref.watch(storageProvider.future);
  final Organization? org = await ref.watch(activeOrganizationProvider.future);
  ref.watch(dataRevisionProvider);
  if (org == null) {
    return const _BranchPerformanceData(
      branches: <_BranchMetric>[],
      currency: defaultCurrencyCode,
    );
  }
  final String currency = org.functionalCurrency;
  final Money zero = Money.zero(currency);
  final List<Map<String, Object?>> branches = await storage.query(
    'branches',
    where: 'organization_id = ?',
    whereArgs: <Object?>[org.id],
    orderBy: 'name ASC',
  );
  final List<Map<String, Object?>> documents = await storage.query(
    'documents',
    where: 'organization_id = ?',
    whereArgs: <Object?>[org.id],
  );
  final List<_BranchMetric> result = <_BranchMetric>[];
  for (final Map<String, Object?> branch in branches) {
    final String branchId = branch['id'] as String;
    Money sales = zero;
    Money purchases = zero;
    Money receipts = zero;
    int invoices = 0;
    for (final Map<String, Object?> doc in documents) {
      if (doc['branch_id'] != branchId) continue;
      if (doc['status'] == DocumentStatus.cancelled.name) continue;
      final Money total =
          Money.tryParse(doc['total'] as String?, currency) ?? zero;
      final Money paid =
          Money.tryParse(doc['amount_paid'] as String?, currency) ?? zero;
      final String kind = (doc['kind'] as String?) ?? '';
      if (kind == DocumentKind.salesInvoice.code ||
          kind == DocumentKind.creditNote.code) {
        final bool invoice = kind == DocumentKind.salesInvoice.code;
        sales = invoice ? sales + total : sales - total;
        receipts += paid;
        invoices++;
      } else if (kind == DocumentKind.purchaseBill.code ||
          kind == DocumentKind.debitNote.code) {
        final bool bill = kind == DocumentKind.purchaseBill.code;
        purchases = bill ? purchases + total : purchases - total;
      }
    }
    result.add(
      _BranchMetric(
        id: branchId,
        name: (branch['name'] as String?) ?? '',
        code: (branch['code'] as String?) ?? '',
        sales: sales,
        purchases: purchases,
        invoices: invoices,
        receipts: receipts,
      ),
    );
  }
  return _BranchPerformanceData(branches: result, currency: currency);
});

class BranchPerformanceScreen extends ConsumerWidget {
  const BranchPerformanceScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppStrings s = AppLocalizations.of(context);
    final bool arabic = AppLocalizations.isArabic(
      Localizations.localeOf(context),
    );
    final String locale = arabic ? 'ar' : 'en';
    final AsyncValue<_BranchPerformanceData> value = ref.watch(
      _branchPerformanceProvider,
    );
    return AsyncView<_BranchPerformanceData>(
      value: value,
      onRetry: () => ref.invalidate(_branchPerformanceProvider),
      builder: (BuildContext context, _BranchPerformanceData data) {
        if (data.branches.isEmpty) {
          return EmptyState(
            title: s.noBranches,
            message: s.noDataHint,
            icon: Icons.account_tree_outlined,
          );
        }
        return ListView(
          padding: const EdgeInsets.all(18),
          children: <Widget>[
            Text(
              s.branchPerformance,
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 4),
            Text(
              s.performanceNote,
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 14),
            SectionCard(
              title: s.performanceSalesTrend,
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: DataTable(
                  columns: <DataColumn>[
                    DataColumn(label: Text(s.branch)),
                    DataColumn(label: Text(s.sales)),
                    DataColumn(label: Text(s.purchases)),
                    DataColumn(label: Text(s.receipts)),
                    DataColumn(label: Text(s.invoicesCount)),
                  ],
                  rows: data.branches
                      .map(
                        (_BranchMetric b) => DataRow(
                          cells: <DataCell>[
                            DataCell(
                              Text(
                                b.code.isEmpty
                                    ? b.name
                                    : '${b.name} · ${b.code}',
                              ),
                            ),
                            DataCell(Text(b.sales.format(locale: locale))),
                            DataCell(Text(b.purchases.format(locale: locale))),
                            DataCell(Text(b.receipts.format(locale: locale))),
                            DataCell(Text('${b.invoices}')),
                          ],
                        ),
                      )
                      .toList(),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _LowStockItem {
  const _LowStockItem({
    required this.name,
    required this.sku,
    required this.quantity,
    required this.reorderLevel,
  });

  final String name;
  final String sku;
  final Decimal quantity;
  final Decimal reorderLevel;
}

class _LowStockData {
  const _LowStockData({required this.items, required this.warehouses});

  final List<_LowStockItem> items;
  final List<Map<String, Object?>> warehouses;
}

final _lowStockProvider = FutureProvider<_LowStockData>((ref) async {
  final Storage storage = await ref.watch(storageProvider.future);
  final Organization? org = await ref.watch(activeOrganizationProvider.future);
  ref.watch(dataRevisionProvider);
  if (org == null) {
    return const _LowStockData(
      items: <_LowStockItem>[],
      warehouses: <Map<String, Object?>>[],
    );
  }
  final List<Map<String, Object?>> products = await storage.query(
    'products',
    where: 'organization_id = ? AND is_active = 1 AND track_inventory = 1',
    whereArgs: <Object?>[org.id],
    orderBy: 'name ASC',
  );
  final List<Map<String, Object?>> balances = await storage.query(
    'stock_balances',
    where: 'organization_id = ?',
    whereArgs: <Object?>[org.id],
  );
  final List<Map<String, Object?>> warehouses = await storage.query(
    'warehouses',
    where: 'organization_id = ? AND is_active = 1',
    whereArgs: <Object?>[org.id],
    orderBy: 'name ASC',
  );
  final Map<String, Decimal> quantities = <String, Decimal>{};
  for (final Map<String, Object?> b in balances) {
    final String productId = b['product_id'] as String;
    final Decimal quantity =
        Decimal.tryParse((b['quantity'] as String?) ?? '0') ?? Decimal.zero;
    quantities[productId] = (quantities[productId] ?? Decimal.zero) + quantity;
  }
  final List<_LowStockItem> items = <_LowStockItem>[];
  for (final Map<String, Object?> p in products) {
    final String id = p['id'] as String;
    final Decimal quantity = quantities[id] ?? Decimal.zero;
    final Decimal reorder =
        Decimal.tryParse((p['reorder_level'] as String?) ?? '5') ??
        Decimal.fromInt(5);
    if (quantity <= reorder) {
      items.add(
        _LowStockItem(
          name: (p['name'] as String?) ?? '',
          sku: (p['sku'] as String?) ?? '',
          quantity: quantity,
          reorderLevel: reorder,
        ),
      );
    }
  }
  items.sort(
    (_LowStockItem a, _LowStockItem b) => a.quantity.compareTo(b.quantity),
  );
  return _LowStockData(items: items, warehouses: warehouses);
});

class LowStockScreen extends ConsumerWidget {
  const LowStockScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppStrings s = AppLocalizations.of(context);
    final AsyncValue<_LowStockData> value = ref.watch(_lowStockProvider);
    return AsyncView<_LowStockData>(
      value: value,
      onRetry: () => ref.invalidate(_lowStockProvider),
      builder: (BuildContext context, _LowStockData data) => ListView(
        padding: const EdgeInsets.all(18),
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  s.lowStockAlerts,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ),
              FilledButton.icon(
                onPressed: () => showStockAdjustmentDialog(context, ref),
                icon: const Icon(Icons.tune_outlined),
                label: Text(s.stockAdjustments),
              ),
            ],
          ),
          const SizedBox(height: 14),
          if (data.items.isEmpty)
            Card(
              child: EmptyState(
                title: s.lowStockItems,
                message: s.noDataYet,
                icon: Icons.inventory_2_outlined,
              ),
            )
          else
            Card(
              child: Column(
                children: data.items
                    .map(
                      (_LowStockItem item) => ListTile(
                        leading: Icon(
                          item.quantity <= Decimal.zero
                              ? Icons.error_outline
                              : Icons.warning_amber_outlined,
                          color: item.quantity <= Decimal.zero
                              ? Theme.of(context).colorScheme.error
                              : Colors.orange,
                        ),
                        title: Text(item.name),
                        subtitle: Text(
                          '${item.sku} · ${s.reorderLevel}: ${item.reorderLevel}',
                        ),
                        trailing: Text(
                          '${s.quantity}: ${item.quantity}',
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                    )
                    .toList(),
              ),
            ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Settings categories
// ---------------------------------------------------------------------------

class _SettingDef {
  const _SettingDef(
    this.key,
    this.label, {
    this.isBool = false,
    this.options = const <ModuleFieldOption>[],
  });

  final String key;
  final String Function(AppStrings s) label;
  final bool isBool;
  final List<ModuleFieldOption> options;
}

List<_SettingDef> _settingsSchema(String category) {
  switch (category) {
    case 'general':
      return <_SettingDef>[
        _SettingDef('organization_name', (AppStrings s) => s.organizationName),
        _SettingDef('tax_number', (AppStrings s) => s.taxNumber),
        _SettingDef('phone', (AppStrings s) => s.phone),
        _SettingDef('email', (AppStrings s) => s.email),
        _SettingDef('default_currency', (AppStrings s) => s.defaultCurrency),
      ];
    case 'sales':
      return <_SettingDef>[
        _SettingDef('invoice_prefix', (AppStrings s) => s.invoicePrefix),
        _SettingDef('default_tax', (AppStrings s) => s.defaultTaxLabel),
        _SettingDef('payment_terms', (AppStrings s) => s.paymentTermsLabel),
        _SettingDef(
          'default_warehouse',
          (AppStrings s) => s.defaultWarehouseLabel,
        ),
        _SettingDef('auto_post', (AppStrings s) => s.autoPost, isBool: true),
      ];
    case 'pos':
      return <_SettingDef>[
        _SettingDef('default_customer', (AppStrings s) => s.posDefaultCustomer),
        _SettingDef(
          'auto_print',
          (AppStrings s) => s.posAutoPrint,
          isBool: true,
        ),
        _SettingDef('receipt_footer', (AppStrings s) => s.receiptFooter),
        _SettingDef(
          'default_warehouse',
          (AppStrings s) => s.defaultWarehouseLabel,
        ),
      ];
    case 'purchase':
      return <_SettingDef>[
        _SettingDef('default_tax', (AppStrings s) => s.defaultTaxLabel),
        _SettingDef('payment_terms', (AppStrings s) => s.paymentTermsLabel),
        _SettingDef('auto_post', (AppStrings s) => s.autoPost, isBool: true),
      ];
    case 'inventory':
      return <_SettingDef>[
        _SettingDef(
          'allow_negative',
          (AppStrings s) => s.allowNegative,
          isBool: true,
        ),
        _SettingDef(
          'low_stock_threshold',
          (AppStrings s) => s.lowStockThresholdLabel,
        ),
        _SettingDef(
          'default_warehouse',
          (AppStrings s) => s.defaultWarehouseLabel,
        ),
      ];
    case 'customer':
      return <_SettingDef>[
        _SettingDef('credit_limit', (AppStrings s) => s.creditLimitLabel),
        _SettingDef('payment_terms', (AppStrings s) => s.paymentTermsLabel),
        _SettingDef('due_days', (AppStrings s) => s.dueDaysLabel),
      ];
    case 'supplier':
      return <_SettingDef>[
        _SettingDef('payment_terms', (AppStrings s) => s.paymentTermsLabel),
        _SettingDef('credit_limit', (AppStrings s) => s.creditLimitLabel),
        _SettingDef('due_days', (AppStrings s) => s.dueDaysLabel),
      ];
    case 'accounting':
      return <_SettingDef>[
        _SettingDef('fiscal_year_start', (AppStrings s) => s.fiscalYearStart),
        _SettingDef('default_currency', (AppStrings s) => s.defaultCurrency),
        _SettingDef('auto_post', (AppStrings s) => s.autoPost, isBool: true),
      ];
    case 'finance':
      return <_SettingDef>[
        _SettingDef(
          'default_cash_account',
          (AppStrings s) => s.defaultCashAccount,
        ),
        _SettingDef('decimal_places', (AppStrings s) => s.decimalPlacesLabel),
      ];
    case 'hr':
      return <_SettingDef>[
        _SettingDef('payroll_day', (AppStrings s) => s.payrollDay),
        _SettingDef('annual_leave_days', (AppStrings s) => s.annualLeaveDays),
        _SettingDef('working_hours', (AppStrings s) => s.workingHours),
      ];
    case 'electronic_invoicing':
      return <_SettingDef>[
        _SettingDef(
          'enabled',
          (AppStrings s) => s.eInvoiceEnabled,
          isBool: true,
        ),
        _SettingDef('environment', (AppStrings s) => s.eInvoiceEnvironment),
        _SettingDef('endpoint', (AppStrings s) => s.eInvoiceEndpoint),
        _SettingDef('certificate', (AppStrings s) => s.eInvoiceCertificate),
      ];
    case 'api_integration':
      return <_SettingDef>[
        _SettingDef('server_url', (AppStrings s) => s.apiServerUrl),
        _SettingDef('anon_key', (AppStrings s) => s.apiAnonKey),
      ];
    case 'printer':
      return <_SettingDef>[
        _SettingDef('default_printer', (AppStrings s) => s.defaultPrinter),
        _SettingDef('paper_size', (AppStrings s) => s.paperSize),
        _SettingDef('copies', (AppStrings s) => s.copies),
        _SettingDef('auto_print', (AppStrings s) => s.autoPrint, isBool: true),
      ];
    case 'notifications':
      return <_SettingDef>[
        _SettingDef(
          'daily_summary',
          (AppStrings s) => s.dailySummary,
          isBool: true,
        ),
        _SettingDef('overdue', (AppStrings s) => s.overdueNotif, isBool: true),
        _SettingDef('expiry', (AppStrings s) => s.expiryNotif, isBool: true),
        _SettingDef(
          'low_stock',
          (AppStrings s) => s.lowStockNotif,
          isBool: true,
        ),
      ];
    case 'language':
      return <_SettingDef>[
        _SettingDef('date_format', (AppStrings s) => s.dateFormatLabel),
        _SettingDef('number_locale', (AppStrings s) => s.numberLocaleLabel),
        _SettingDef('decimal_places', (AppStrings s) => s.decimalPlacesLabel),
        _SettingDef('timezone', (AppStrings s) => s.timezoneLabel),
      ];
    case 'appearance':
      return <_SettingDef>[
        _SettingDef('accent_color', (AppStrings s) => s.accentColor),
      ];
    default:
      return const <_SettingDef>[];
  }
}

String _settingsCategoryTitle(String category, AppStrings s) =>
    switch (category) {
      'general' => s.generalSettings,
      'sales' => s.salesSettings,
      'pos' => s.posSettings,
      'purchase' => s.purchaseSettings,
      'inventory' => s.inventorySettings,
      'customer' => s.customerSettings,
      'supplier' => s.supplierSettings,
      'accounting' => s.accountingSettings,
      'finance' => s.financeSettings,
      'hr' => s.hrSettings,
      'taxes' => s.taxSettings,
      'payment_methods' => s.paymentMethods,
      'custom_fields' => s.customFields,
      'electronic_invoicing' => s.electronicInvoicing,
      'import' => s.importLabel,
      'export' => s.exportLabel,
      'api_integration' => s.apiIntegration,
      'printer' => s.printerSettings,
      'backup_restore' => s.backupRestore,
      'notifications' => s.notificationSettings,
      'language' => s.languageRegion,
      'appearance' => s.appearanceThemes,
      _ => s.settings,
    };

final _appSettingsMapProvider = FutureProvider<Map<String, String>>((
  ref,
) async {
  final Storage storage = await ref.watch(storageProvider.future);
  ref.watch(dataRevisionProvider);
  final List<Map<String, Object?>> rows = await storage.query('app_settings');
  return <String, String>{
    for (final Map<String, Object?> row in rows)
      row['key'] as String: (row['value'] as String?) ?? '',
  };
});

class SettingsCategoryScreen extends ConsumerStatefulWidget {
  const SettingsCategoryScreen({super.key, required this.category});

  final String category;

  @override
  ConsumerState<SettingsCategoryScreen> createState() =>
      _SettingsCategoryScreenState();
}

class _SettingsCategoryScreenState
    extends ConsumerState<SettingsCategoryScreen> {
  final Map<String, TextEditingController> _controllers =
      <String, TextEditingController>{};
  final Map<String, bool> _booleans = <String, bool>{};
  bool _initialized = false;

  @override
  void dispose() {
    for (final TextEditingController c in _controllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  void _init(Map<String, String> values) {
    if (_initialized) return;
    _initialized = true;
    for (final _SettingDef field in _settingsSchema(widget.category)) {
      final String stored =
          values['muss_setting_${widget.category}_${field.key}'] ?? '';
      if (field.isBool) {
        _booleans[field.key] = stored == '1' || stored == 'true';
      } else {
        _controllers[field.key] = TextEditingController(text: stored);
      }
    }
  }

  Future<void> _save() async {
    final AppStrings s = AppLocalizations.of(context);
    if (!ensurePermission(context, ref, Permissions.settingsManage)) return;
    try {
      final Storage storage = await ref.read(storageProvider.future);
      final Map<String, String> toSave = <String, String>{};
      for (final _SettingDef field in _settingsSchema(widget.category)) {
        final String key = 'muss_setting_${widget.category}_${field.key}';
        toSave[key] = field.isBool
            ? ((_booleans[field.key] ?? false) ? '1' : '0')
            : (_controllers[field.key]?.text.trim() ?? '');
      }
      await storage.transaction((StorageExecutor tx) async {
        for (final MapEntry<String, String> entry in toSave.entries) {
          final int updated = await tx.update(
            'app_settings',
            <String, Object?>{'value': entry.value},
            where: 'key = ?',
            whereArgs: <Object?>[entry.key],
          );
          if (updated == 0) {
            await tx.insert('app_settings', <String, Object?>{
              'key': entry.key,
              'value': entry.value,
            });
          }
        }
      });
      if (!mounted) return;
      ref.read(dataRevisionProvider.notifier).bump();
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(s.settingsCategorySaved)));
    } catch (error) {
      if (mounted) showFailure(context, error);
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppStrings s = AppLocalizations.of(context);
    final String category = widget.category;
    if (category == 'payment_methods') {
      return const ModuleScreen(definition: paymentMethodsDefinition);
    }
    if (category == 'custom_fields') {
      return const ModuleScreen(definition: customFieldsDefinition);
    }
    if (category == 'taxes') {
      return const ModuleScreen(definition: taxRatesDefinition);
    }
    final AsyncValue<Map<String, String>> settings = ref.watch(
      _appSettingsMapProvider,
    );
    return AsyncView<Map<String, String>>(
      value: settings,
      onRetry: () => ref.invalidate(_appSettingsMapProvider),
      builder: (BuildContext context, Map<String, String> data) {
        _init(data);
        final List<_SettingDef> schema = _settingsSchema(category);
        return ListView(
          padding: const EdgeInsets.all(18),
          children: <Widget>[
            Row(
              children: <Widget>[
                Expanded(
                  child: Text(
                    _settingsCategoryTitle(category, s),
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),
                if (category == 'api_integration' ||
                    category == 'backup_restore')
                  OutlinedButton.icon(
                    onPressed: () => context.go('/settings'),
                    icon: const Icon(Icons.open_in_new),
                    label: Text(s.openFullSettings),
                  ),
              ],
            ),
            const SizedBox(height: 14),
            if (category == 'appearance') ...<Widget>[
              SectionCard(
                title: s.darkMode,
                child: SegmentedButton<ThemeMode>(
                  segments: <ButtonSegment<ThemeMode>>[
                    ButtonSegment<ThemeMode>(
                      value: ThemeMode.system,
                      label: Text(s.systemTheme),
                    ),
                    ButtonSegment<ThemeMode>(
                      value: ThemeMode.light,
                      label: Text(s.lightTheme),
                    ),
                    ButtonSegment<ThemeMode>(
                      value: ThemeMode.dark,
                      label: Text(s.darkTheme),
                    ),
                  ],
                  selected: <ThemeMode>{ref.watch(themeModeProvider)},
                  onSelectionChanged: (Set<ThemeMode> value) async {
                    await ref
                        .read(themeModeProvider.notifier)
                        .setThemeMode(value.first);
                    if (context.mounted) {
                      ScaffoldMessenger.of(context)
                          .showSnackBar(SnackBar(content: Text(s.themeSaved)));
                    }
                  },
                ),
              ),
              const SizedBox(height: 14),
            ],
            if (category == 'language' || category == 'appearance') ...<Widget>[
              SectionCard(
                title: s.appLanguage,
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
                  selected: <Locale>{ref.watch(localeProvider)},
                  onSelectionChanged: (Set<Locale> value) async {
                    await ref
                        .read(localeProvider.notifier)
                        .setLocale(value.first);
                    if (context.mounted) {
                      ScaffoldMessenger.of(context)
                          .showSnackBar(SnackBar(content: Text(s.localeSaved)));
                    }
                  },
                ),
              ),
              const SizedBox(height: 14),
            ],
            if (category == 'import' || category == 'export')
              _ImportExportPanel(category: category),
            if (category == 'backup_restore')
              SectionCard(
                title: s.backup,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    Text(s.backupHint),
                    const SizedBox(height: 10),
                    Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: FilledButton.icon(
                        onPressed: () => context.go('/settings'),
                        icon: const Icon(Icons.backup_outlined),
                        label: Text(s.backupNow),
                      ),
                    ),
                  ],
                ),
              ),
            if (category == 'printer')
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Text(s.printerNote),
              ),
            if (category == 'notifications')
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Text(s.notificationsNote),
              ),
            if (category == 'electronic_invoicing')
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Text(s.eInvoiceNote),
              ),
            if (category == 'api_integration')
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Text(s.integrationHint),
              ),
            if (schema.isNotEmpty)
              SectionCard(
                title: s.moduleSettings,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    for (final _SettingDef field in schema)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: field.isBool
                            ? SwitchListTile(
                                contentPadding: EdgeInsets.zero,
                                title: Text(field.label(s)),
                                value: _booleans[field.key] ?? false,
                                onChanged: (bool value) => setState(
                                  () => _booleans[field.key] = value,
                                ),
                              )
                            : TextField(
                                controller: _controllers[field.key],
                                decoration: InputDecoration(
                                  labelText: field.label(s),
                                ),
                              ),
                      ),
                    Align(
                      alignment: AlignmentDirectional.centerEnd,
                      child: FilledButton.icon(
                        onPressed: _save,
                        icon: const Icon(Icons.save_outlined),
                        label: Text(s.saveSettings),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        );
      },
    );
  }
}

class _ImportExportPanel extends ConsumerWidget {
  const _ImportExportPanel({required this.category});

  final String category;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppStrings s = AppLocalizations.of(context);
    final bool isExport = category == 'export';
    return SectionCard(
      title: isExport ? s.exportLabel : s.importLabel,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Text(isExport ? s.exportHint : s.importHint),
          const SizedBox(height: 12),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: <Widget>[
              OutlinedButton.icon(
                onPressed: () => context.go('/contacts'),
                icon: const Icon(Icons.people_outline),
                label: Text(s.contacts),
              ),
              OutlinedButton.icon(
                onPressed: () => context.go('/inventory'),
                icon: const Icon(Icons.inventory_2_outlined),
                label: Text(s.products),
              ),
              OutlinedButton.icon(
                onPressed: () => context.go('/reports'),
                icon: const Icon(Icons.table_view_outlined),
                label: Text(s.financialReports),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// What's New and Technical Support
// ---------------------------------------------------------------------------

class WhatsNewScreen extends ConsumerWidget {
  const WhatsNewScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppStrings s = AppLocalizations.of(context);
    final Locale locale = ref.watch(localeProvider);
    final UpdateState state = ref.watch(updateControllerProvider);
    final AsyncValue<InstalledVersion> installedValue = ref.watch(
      installedVersionProvider,
    );
    final String installed = installedValue.when(
      data: (InstalledVersion value) => value.toString(),
      loading: () => s.loading,
      error: (Object _, StackTrace _) => s.notAvailable,
    );
    final UpdateRelease? release = state.release;
    final LocalizedReleaseNotes? notes = release?.releaseNotes.forLanguage(
      locale.languageCode,
    );
    return ListView(
      padding: const EdgeInsets.all(18),
      children: <Widget>[
        Row(
          children: <Widget>[
            Expanded(
              child: Text(
                s.whatsNew,
                style: Theme.of(context).textTheme.titleLarge,
              ),
            ),
            FilledButton.icon(
              onPressed: () async {
                await ref
                    .read(updateControllerProvider.notifier)
                    .checkForUpdate(manual: true);
                if (!context.mounted) return;
                final UpdateState next = ref.read(updateControllerProvider);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      next.release != null
                          ? s.updateAvailableTitle
                          : s.upToDate,
                    ),
                  ),
                );
              },
              icon: const Icon(Icons.system_update_alt),
              label: Text(s.checkUpdateAgain),
            ),
          ],
        ),
        const SizedBox(height: 14),
        SectionCard(
          title: s.versionLabel,
          child: ListTile(
            dense: true,
            leading: const Icon(Icons.info_outline),
            title: Text(installed),
            subtitle: Text(s.appVersionLabel),
          ),
        ),
        const SizedBox(height: 14),
        SectionCard(
          title: s.currentReleaseNotes,
          child: notes == null || notes.isEmpty
              ? EmptyState(
                  title: s.noReleaseNotes,
                  message: s.newInVersion,
                  icon: Icons.new_releases_outlined,
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    if (release != null)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Text(
                          '${s.versionLabel} ${release.versionName} · ${formatDate(release.releaseDate, locale.languageCode)}',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                      ),
                    if (notes.summary.isNotEmpty) ...<Widget>[
                      Text(notes.summary),
                      const SizedBox(height: 10),
                    ],
                    if (notes.newFeatures.isNotEmpty) ...<Widget>[
                      Text(
                        s.newFeatures,
                        style: const TextStyle(fontWeight: FontWeight.w800),
                      ),
                      ...notes.newFeatures.map(
                        (String item) => Padding(
                          padding: const EdgeInsets.symmetric(vertical: 2),
                          child: Text('• $item'),
                        ),
                      ),
                      const SizedBox(height: 8),
                    ],
                    if (notes.improvements.isNotEmpty) ...<Widget>[
                      Text(
                        s.improvements,
                        style: const TextStyle(fontWeight: FontWeight.w800),
                      ),
                      ...notes.improvements.map(
                        (String item) => Padding(
                          padding: const EdgeInsets.symmetric(vertical: 2),
                          child: Text('• $item'),
                        ),
                      ),
                      const SizedBox(height: 8),
                    ],
                    if (notes.bugFixes.isNotEmpty) ...<Widget>[
                      Text(
                        s.bugFixes,
                        style: const TextStyle(fontWeight: FontWeight.w800),
                      ),
                      ...notes.bugFixes.map(
                        (String item) => Padding(
                          padding: const EdgeInsets.symmetric(vertical: 2),
                          child: Text('• $item'),
                        ),
                      ),
                    ],
                  ],
                ),
        ),
        const SizedBox(height: 14),
        SectionCard(title: s.aboutMuss, child: Text(s.aboutText)),
      ],
    );
  }
}

class _DiagnosticsData {
  const _DiagnosticsData({
    required this.integrityOk,
    required this.integrityMessage,
    required this.counts,
  });

  final bool integrityOk;
  final String integrityMessage;
  final Map<String, int> counts;
}

final _diagnosticsProvider = FutureProvider<_DiagnosticsData>((ref) async {
  final Storage storage = await ref.watch(storageProvider.future);
  final Organization? org = await ref.watch(activeOrganizationProvider.future);
  bool integrityOk = true;
  String message = 'ok';
  if (storage is SQLiteStorage) {
    try {
      final List<Map<String, Object?>> rows = await storage.rawQuery(
        'PRAGMA integrity_check',
      );
      if (rows.isNotEmpty) {
        message = rows.first.values.first?.toString() ?? 'ok';
        integrityOk = message.toLowerCase() == 'ok';
      }
    } on Exception catch (error) {
      integrityOk = false;
      message = '$error';
    }
  }
  const List<String> tables = <String>[
    'products',
    'contacts',
    'documents',
    'journal_entries',
    'stock_movements',
    'users',
    'roles',
  ];
  final Map<String, int> counts = <String, int>{};
  for (final String table in tables) {
    final List<Map<String, Object?>> rows = await storage.query(
      table,
      where: org == null ? null : 'organization_id = ?',
      whereArgs: org == null ? null : <Object?>[org.id],
    );
    counts[table] = rows.length;
  }
  return _DiagnosticsData(
    integrityOk: integrityOk,
    integrityMessage: message,
    counts: counts,
  );
});

class TechnicalSupportScreen extends ConsumerWidget {
  const TechnicalSupportScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppStrings s = AppLocalizations.of(context);
    final AsyncValue<_DiagnosticsData> diagnostics = ref.watch(
      _diagnosticsProvider,
    );
    final AsyncValue<InstalledVersion> installedValue = ref.watch(
      installedVersionProvider,
    );
    final String version = installedValue.when(
      data: (InstalledVersion value) => value.toString(),
      loading: () => s.loading,
      error: (Object _, StackTrace _) => s.notAvailable,
    );
    return ListView(
      padding: const EdgeInsets.all(18),
      children: <Widget>[
        Text(s.technicalSupport, style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 4),
        Text(
          s.supportContactHint,
          style: Theme.of(context).textTheme.bodySmall,
        ),
        const SizedBox(height: 14),
        SectionCard(
          title: s.aboutMuss,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Text(s.aboutText),
              const SizedBox(height: 12),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: <Widget>[
                  OutlinedButton.icon(
                    onPressed: () =>
                        launchUrl(Uri(scheme: 'mailto', path: s.supportEmail)),
                    icon: const Icon(Icons.email_outlined),
                    label: Text(s.emailSupport),
                  ),
                  OutlinedButton.icon(
                    onPressed: () => launchUrl(
                      Uri.parse(
                        'https://github.com/mustafaalshuabi-collab/Muss',
                      ),
                      mode: LaunchMode.externalApplication,
                    ),
                    icon: const Icon(Icons.open_in_new),
                    label: Text(s.documentation),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        AsyncView<_DiagnosticsData>(
          value: diagnostics,
          onRetry: () => ref.invalidate(_diagnosticsProvider),
          builder: (BuildContext context, _DiagnosticsData data) {
            final String report = <String>[
              'MUSS ${s.technicalSupport}',
              '${s.appVersionLabel}: $version',
              '${s.databaseVersion}: 3',
              '${s.platformLabel}: ${Theme.of(context).platform.name}',
              '${s.databaseIntegrity}: ${data.integrityMessage}',
              for (final MapEntry<String, int> e in data.counts.entries)
                '${e.key}: ${e.value}',
            ].join('\n');
            return SectionCard(
              title: s.systemDiagnostics,
              trailing: IconButton(
                tooltip: s.copyDiagnostics,
                icon: const Icon(Icons.copy_outlined),
                onPressed: () async {
                  await Clipboard.setData(ClipboardData(text: report));
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text(s.diagnosticsCopied)),
                    );
                  }
                },
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  ListTile(
                    dense: true,
                    leading: const Icon(Icons.apps_outlined),
                    title: Text(s.appVersionLabel),
                    trailing: Text(version),
                  ),
                  ListTile(
                    dense: true,
                    leading: const Icon(Icons.storage_outlined),
                    title: Text(s.databaseVersion),
                    trailing: const Text('3'),
                  ),
                  ListTile(
                    dense: true,
                    leading: Icon(
                      data.integrityOk
                          ? Icons.verified_outlined
                          : Icons.error_outline,
                    ),
                    title: Text(s.databaseIntegrity),
                    subtitle: Text(data.integrityMessage),
                    trailing: Text(data.integrityOk ? s.integrityOk : s.failed),
                  ),
                  const Divider(),
                  for (final MapEntry<String, int> entry in data.counts.entries)
                    ListTile(
                      dense: true,
                      title: Text(entry.key),
                      trailing: Text('${entry.value}'),
                    ),
                  const SizedBox(height: 8),
                  Text(s.diagnosticsHint),
                ],
              ),
            );
          },
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Barcode management
// ---------------------------------------------------------------------------

final _barcodeProductsProvider = FutureProvider<List<Map<String, Object?>>>((
  ref,
) async {
  final Storage storage = await ref.watch(storageProvider.future);
  final Organization? org = await ref.watch(activeOrganizationProvider.future);
  ref.watch(dataRevisionProvider);
  if (org == null) return const <Map<String, Object?>>[];
  return storage.query(
    'products',
    where: 'organization_id = ? AND is_active = 1',
    whereArgs: <Object?>[org.id],
    orderBy: 'name ASC',
  );
});

class BarcodeManagementScreen extends ConsumerStatefulWidget {
  const BarcodeManagementScreen({super.key});

  @override
  ConsumerState<BarcodeManagementScreen> createState() =>
      _BarcodeManagementScreenState();
}

class _BarcodeManagementScreenState
    extends ConsumerState<BarcodeManagementScreen> {
  String _search = '';

  Future<void> _edit(Map<String, Object?> product) async {
    final AppStrings s = AppLocalizations.of(context);
    if (!ensurePermission(context, ref, Permissions.inventoryManage)) return;
    final Organization? org = await ref.read(activeOrganizationProvider.future);
    if (org == null || !mounted) return;
    final TextEditingController sku = TextEditingController(
      text: (product['sku'] as String?) ?? '',
    );
    final TextEditingController barcode = TextEditingController(
      text: (product['barcode'] as String?) ?? '',
    );
    final bool? ok = await showDialog<bool>(
      context: context,
      builder: (BuildContext ctx) => AlertDialog(
        title: Text((product['name'] as String?) ?? s.barcodeManagement),
        content: SizedBox(
          width: 420,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              TextField(
                controller: sku,
                decoration: InputDecoration(labelText: s.sku),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: barcode,
                decoration: InputDecoration(labelText: s.barcode),
              ),
            ],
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
    );
    final String skuValue = sku.text.trim();
    final String barcodeValue = barcode.text.trim();
    sku.dispose();
    barcode.dispose();
    if (ok != true || !context.mounted) return;
    if (skuValue.isEmpty) {
      showFailure(context, Exception(s.requiredFields));
      return;
    }
    try {
      final Storage storage = await ref.read(storageProvider.future);
      await storage.transaction((StorageExecutor tx) async {
        await tx.update(
          'products',
          <String, Object?>{'sku': skuValue, 'barcode': barcodeValue},
          where: 'id = ? AND organization_id = ?',
          whereArgs: <Object?>[product['id'], org.id],
        );
        await _audit(
          tx,
          ref,
          org.id,
          'barcode.update',
          'product',
          product['id'] as String,
        );
      });
      if (!context.mounted) return;
      ref.read(dataRevisionProvider.notifier).bump();
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(s.barcodeSaved)));
    } catch (error) {
      if (context.mounted) showFailure(context, error);
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppStrings s = AppLocalizations.of(context);
    final AsyncValue<List<Map<String, Object?>>> products = ref.watch(
      _barcodeProductsProvider,
    );
    return AsyncView<List<Map<String, Object?>>>(
      value: products,
      onRetry: () => ref.invalidate(_barcodeProductsProvider),
      builder: (BuildContext context, List<Map<String, Object?>> data) {
        final String query = _search.trim().toLowerCase();
        final List<Map<String, Object?>> filtered = query.isEmpty
            ? data
            : data.where((Map<String, Object?> p) {
                final String haystack =
                    '${p['name']} ${p['sku']} ${p['barcode']}'.toLowerCase();
                return haystack.contains(query);
              }).toList();
        final List<Map<String, Object?>> missing = data
            .where(
              (Map<String, Object?> p) =>
                  ((p['barcode'] as String?) ?? '').trim().isEmpty,
            )
            .toList();
        return ListView(
          padding: const EdgeInsets.all(18),
          children: <Widget>[
            Text(
              s.barcodeManagement,
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 4),
            Text(
              '${s.productsWithoutBarcode}: ${missing.length}',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 14),
            TextField(
              onChanged: (String value) => setState(() => _search = value),
              decoration: InputDecoration(
                prefixIcon: const Icon(Icons.search),
                labelText: s.search,
              ),
            ),
            const SizedBox(height: 14),
            if (filtered.isEmpty)
              Card(
                child: EmptyState(
                  title: s.noProducts,
                  message: s.noDataHint,
                  icon: Icons.qr_code_2_outlined,
                ),
              )
            else
              Card(
                child: Column(
                  children: filtered
                      .map(
                        (Map<String, Object?> p) => ListTile(
                          leading: Icon(
                            ((p['barcode'] as String?) ?? '').isEmpty
                                ? Icons.qr_code_2_outlined
                                : Icons.qr_code_scanner_outlined,
                          ),
                          title: Text((p['name'] as String?) ?? ''),
                          subtitle: Text(
                            '${s.sku}: ${(p['sku'] as String?) ?? ''} · ${s.barcode}: ${((p['barcode'] as String?) ?? '').isEmpty ? '—' : p['barcode']}',
                          ),
                          trailing: IconButton(
                            tooltip: s.saveBarcode,
                            icon: const Icon(Icons.edit_outlined),
                            onPressed: () => _edit(p),
                          ),
                        ),
                      )
                      .toList(),
                ),
              ),
          ],
        );
      },
    );
  }
}
