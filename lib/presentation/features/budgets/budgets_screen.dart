// ignore_for_file: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:muss/core/errors/failures.dart';
import 'package:muss/core/l10n/app_localizations.dart';
import 'package:muss/core/money/money.dart';
import 'package:muss/core/storage/storage.dart';
import 'package:muss/domain/entities/accounting.dart';
import 'package:muss/domain/entities/budget.dart';
import 'package:muss/domain/entities/organization.dart';
import 'package:muss/presentation/providers/app_providers.dart';
import 'package:muss/presentation/widgets/ui_kit.dart';

class _BudgetRefs {
  const _BudgetRefs({required this.accounts, required this.branches});

  final List<Account> accounts;
  final List<Map<String, Object?>> branches;
}

final _budgetRefsProvider = FutureProvider<_BudgetRefs>((ref) async {
  final Storage storage = await ref.watch(storageProvider.future);
  final Organization? org = await ref.watch(activeOrganizationProvider.future);
  if (org == null) {
    return const _BudgetRefs(
      accounts: <Account>[],
      branches: <Map<String, Object?>>[],
    );
  }
  final List<Account> accounts = await ref
      .read(statementsProvider)
      .accounts(storage, org.id);
  final List<Map<String, Object?>> branches = await storage.query(
    'branches',
    where: 'organization_id = ?',
    whereArgs: <Object?>[org.id],
    orderBy: 'name ASC',
  );
  return _BudgetRefs(accounts: accounts, branches: branches);
});

final _budgetVarianceProvider = FutureProvider<List<BudgetVariance>>((
  ref,
) async {
  final Storage storage = await ref.watch(storageProvider.future);
  final Organization? org = await ref.watch(activeOrganizationProvider.future);
  if (org == null) return const <BudgetVariance>[];
  return ref
      .read(budgetServiceProvider)
      .variance(
        storage,
        organizationId: org.id,
        currency: org.functionalCurrency,
      );
});

class BudgetsScreen extends ConsumerWidget {
  const BudgetsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppStrings s = AppLocalizations.of(context);
    final String locale =
        AppLocalizations.isArabic(Localizations.localeOf(context))
        ? 'ar'
        : 'en';
    final AsyncValue<List<BudgetVariance>> values = ref.watch(
      _budgetVarianceProvider,
    );
    return AsyncView<List<BudgetVariance>>(
      value: values,
      onRetry: () => ref.invalidate(_budgetVarianceProvider),
      builder: (BuildContext context, List<BudgetVariance> data) => ListView(
        padding: const EdgeInsets.all(18),
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  s.budgets,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ),
              FilledButton.icon(
                onPressed: () => _create(context, ref),
                icon: const Icon(Icons.add),
                label: Text(s.newBudget),
              ),
            ],
          ),
          const SizedBox(height: 14),
          if (data.isEmpty)
            Card(
              child: EmptyState(
                title: s.noDataYet,
                message: s.budgetHint,
                icon: Icons.savings_outlined,
              ),
            )
          else
            for (final BudgetVariance item in data) ...<Widget>[
              SectionCard(
                title: item.budget.name,
                subtitle:
                    '${formatDate(item.budget.periodStart, locale)} — ${formatDate(item.budget.periodEnd, locale)}',
                trailing: IconButton(
                  tooltip: s.delete,
                  icon: const Icon(Icons.delete_outline),
                  onPressed: () => _delete(context, ref, item.budget),
                ),
                child: Column(
                  children: <Widget>[
                    _AmountRow(
                      label: s.budget,
                      amount: item.budget.amount,
                      locale: locale,
                    ),
                    _AmountRow(
                      label: s.actual,
                      amount: item.actual,
                      locale: locale,
                    ),
                    const Divider(),
                    _AmountRow(
                      label: s.variance,
                      amount: item.variance,
                      locale: locale,
                      bold: true,
                      color: item.variance.isNegative
                          ? const Color(0xFF1B8A5A)
                          : const Color(0xFFB54708),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
            ],
        ],
      ),
    );
  }

  static Future<void> _create(BuildContext context, WidgetRef ref) async {
    final AppStrings s = AppLocalizations.of(context);
    final Organization? org = await ref.read(activeOrganizationProvider.future);
    if (org == null || !context.mounted) return;
    final _BudgetRefs refs = await ref.read(_budgetRefsProvider.future);
    if (!context.mounted || refs.accounts.isEmpty) return;
    final List<Account> postable = refs.accounts
        .where((Account a) => a.isPostable && a.isActive)
        .toList();
    if (postable.isEmpty) return;
    final TextEditingController name = TextEditingController();
    final TextEditingController amount = TextEditingController();
    final DateTime now = DateTime.now();
    DateTime start = DateTime(now.year, 1, 1);
    DateTime end = DateTime(now.year, 12, 31);
    String accountId = postable.first.id;
    String? branchId;
    final bool? ok = await showDialog<bool>(
      context: context,
      builder: (BuildContext ctx) => StatefulBuilder(
        builder: (BuildContext ctx, StateSetter setDialogState) =>
            AlertDialog(
              title: Text(s.newBudget),
              content: SizedBox(
                width: 480,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      TextField(
                        controller: name,
                        decoration: InputDecoration(labelText: s.name),
                      ),
                      const SizedBox(height: 10),
                      DropdownButtonFormField<String>(
                        initialValue: accountId,
                        isExpanded: true,
                        decoration: InputDecoration(labelText: s.account),
                        items: postable
                            .map(
                              (Account a) => DropdownMenuItem<String>(
                                value: a.id,
                                child: Text('${a.code} · ${a.name}'),
                              ),
                            )
                            .toList(),
                        onChanged: (String? v) => setDialogState(
                          () => accountId = v ?? accountId,
                        ),
                      ),
                      const SizedBox(height: 10),
                      DropdownButtonFormField<String?>(
                        initialValue: branchId,
                        isExpanded: true,
                        decoration: InputDecoration(labelText: s.branch),
                        items: <DropdownMenuItem<String?>>[
                          DropdownMenuItem<String?>(
                            value: null,
                            child: Text(s.allBranches),
                          ),
                          ...refs.branches.map(
                            (Map<String, Object?> b) =>
                                DropdownMenuItem<String?>(
                                  value: b['id'] as String,
                                  child: Text((b['name'] as String?) ?? ''),
                                ),
                          ),
                        ],
                        onChanged: (String? v) =>
                            setDialogState(() => branchId = v),
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        controller: amount,
                        decoration: InputDecoration(
                          labelText: '${s.amount} (${org.functionalCurrency})',
                        ),
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: <Widget>[
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: () async {
                                final DateTime? picked = await showDatePicker(
                                  context: ctx,
                                  initialDate: start,
                                  firstDate: DateTime(2000),
                                  lastDate: DateTime(2100),
                                );
                                if (picked != null) {
                                  setDialogState(() => start = picked);
                                }
                              },
                              icon: const Icon(Icons.event),
                              label: Text(formatDate(start, s.languageCode)),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: () async {
                                final DateTime? picked = await showDatePicker(
                                  context: ctx,
                                  initialDate: end,
                                  firstDate: DateTime(2000),
                                  lastDate: DateTime(2100),
                                );
                                if (picked != null) {
                                  setDialogState(() => end = picked);
                                }
                              },
                              icon: const Icon(Icons.event),
                              label: Text(formatDate(end, s.languageCode)),
                            ),
                          ),
                        ],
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
    if (ok != true || !context.mounted) return;
    final Money? parsed = Money.tryParse(
      amount.text.trim(),
      org.functionalCurrency,
    );
    if (parsed == null) {
      showFailure(context, const ValidationFailure('Invalid budget amount'));
      return;
    }
    try {
      final Storage storage = await ref.read(storageProvider.future);
      await storage.transaction((StorageExecutor tx) async {
        await ref
            .read(budgetServiceProvider)
            .create(
              tx,
              organizationId: org.id,
              name: name.text,
              periodStart: start,
              periodEnd: end,
              accountId: accountId,
              amount: parsed,
              branchId: branchId,
              actorId: ref.read(currentUserProvider)?.id ?? '',
            );
      });
      if (context.mounted) ref.invalidate(_budgetVarianceProvider);
    } catch (error) {
      if (context.mounted) showFailure(context, error);
    }
  }

  static Future<void> _delete(
    BuildContext context,
    WidgetRef ref,
    Budget budget,
  ) async {
    final AppStrings s = AppLocalizations.of(context);
    final Organization? org = await ref.read(activeOrganizationProvider.future);
    if (org == null || !context.mounted) return;
    if (!await confirmAction(
      context,
      title: s.delete,
      message: budget.name,
      destructive: true,
    )) {
      return;
    }
    try {
      final Storage storage = await ref.read(storageProvider.future);
      await storage.transaction((StorageExecutor tx) async {
        await ref
            .read(budgetServiceProvider)
            .delete(
              tx,
              organizationId: org.id,
              budgetId: budget.id,
              actorId: ref.read(currentUserProvider)?.id ?? '',
            );
      });
      if (context.mounted) ref.invalidate(_budgetVarianceProvider);
    } catch (error) {
      if (context.mounted) showFailure(context, error);
    }
  }
}

class _AmountRow extends StatelessWidget {
  const _AmountRow({
    required this.label,
    required this.amount,
    required this.locale,
    this.bold = false,
    this.color,
  });

  final String label;
  final Money amount;
  final String locale;
  final bool bold;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final TextStyle? style = TextStyle(
      fontWeight: bold ? FontWeight.w700 : FontWeight.w500,
      color: color,
    );
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: <Widget>[
          Expanded(child: Text(label, style: style)),
          MoneyText(amount: amount, locale: locale, style: style),
        ],
      ),
    );
  }
}
