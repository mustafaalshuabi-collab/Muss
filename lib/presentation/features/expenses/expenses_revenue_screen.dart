// ignore_for_file: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:muss/core/l10n/app_localizations.dart';
import 'package:muss/core/money/money.dart';
import 'package:muss/core/storage/storage.dart';
import 'package:muss/domain/entities/organization.dart';
import 'package:muss/presentation/features/dashboard/dashboard_workflows.dart';
import 'package:muss/presentation/providers/app_providers.dart';
import 'package:muss/presentation/widgets/ui_kit.dart';

class OperatingEntry {
  const OperatingEntry({
    required this.id,
    required this.isRevenue,
    required this.description,
    required this.reference,
    required this.date,
    required this.amount,
  });

  final String id;
  final bool isRevenue;
  final String description;
  final String reference;
  final DateTime date;
  final Money amount;
}

final operatingEntriesProvider = FutureProvider<List<OperatingEntry>>((
  ref,
) async {
  final Storage storage = await ref.watch(storageProvider.future);
  final Organization? org = await ref.watch(activeOrganizationProvider.future);
  ref.watch(dataRevisionProvider);
  if (org == null) return const <OperatingEntry>[];
  final String currency = org.functionalCurrency;
  final List<Map<String, Object?>> entries = await storage.query(
    'journal_entries',
    where:
        "organization_id = ? AND status = 'posted' AND reference_type IN ('expense', 'income')",
    whereArgs: <Object?>[org.id],
    orderBy: 'date DESC, number DESC',
    limit: 100,
  );
  final List<OperatingEntry> result = <OperatingEntry>[];
  for (final Map<String, Object?> entry in entries) {
    final List<Map<String, Object?>> lines = await storage.query(
      'journal_lines',
      where: 'journal_entry_id = ?',
      whereArgs: <Object?>[entry['id']],
      orderBy: 'line_no ASC',
    );
    Money amount = Money.zero(currency);
    for (final Map<String, Object?> line in lines) {
      amount += moneyFromMap(line, 'debit_base', currency);
    }
    result.add(
      OperatingEntry(
        id: entry['id'] as String,
        isRevenue: entry['reference_type'] == 'income',
        description: (entry['description'] as String?) ?? '',
        reference: (entry['reference_id'] as String?) ?? '',
        date: DateTime.parse(entry['date'] as String),
        amount: amount,
      ),
    );
  }
  return result;
});

class ExpensesRevenueScreen extends ConsumerStatefulWidget {
  const ExpensesRevenueScreen({super.key});

  @override
  ConsumerState<ExpensesRevenueScreen> createState() =>
      _ExpensesRevenueScreenState();
}

class _ExpensesRevenueScreenState extends ConsumerState<ExpensesRevenueScreen> {
  String _filter = 'all';

  @override
  Widget build(BuildContext context) {
    final AppStrings s = AppLocalizations.of(context);
    final String locale = AppLocalizations.isArabic(
      Localizations.localeOf(context),
    )
        ? 'ar'
        : 'en';
    final AsyncValue<List<OperatingEntry>> asyncEntries = ref.watch(
      operatingEntriesProvider,
    );
    return AsyncView<List<OperatingEntry>>(
      value: asyncEntries,
      onRetry: () => ref.invalidate(operatingEntriesProvider),
      builder: (BuildContext context, List<OperatingEntry> entries) {
        final List<OperatingEntry> filtered = entries
            .where(
              (OperatingEntry e) =>
                  _filter == 'all' ||
                  (_filter == 'expense' && !e.isRevenue) ||
                  (_filter == 'revenue' && e.isRevenue),
            )
            .toList();
        final List<OperatingEntry> expenses = filtered
            .where((OperatingEntry e) => !e.isRevenue)
            .toList();
        final List<OperatingEntry> revenues = filtered
            .where((OperatingEntry e) => e.isRevenue)
            .toList();
        return ListView(
          padding: const EdgeInsets.all(18),
          children: <Widget>[
            Wrap(
              spacing: 10,
              runSpacing: 10,
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: <Widget>[
                Text(
                  s.expensesAndRevenue,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: <Widget>[
                    OutlinedButton.icon(
                      onPressed: () => showExpenseWorkflow(
                        context,
                        ref,
                        isRevenue: true,
                      ),
                      icon: const Icon(Icons.trending_up_outlined),
                      label: Text(s.addRevenue),
                    ),
                    FilledButton.icon(
                      onPressed: () => showExpenseWorkflow(context, ref),
                      icon: const Icon(Icons.payments_outlined),
                      label: Text(s.addExpense),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 12),
            SegmentedButton<String>(
              segments: <ButtonSegment<String>>[
                ButtonSegment<String>(value: 'all', label: Text(s.overview)),
                ButtonSegment<String>(
                  value: 'expense',
                  label: Text(s.expenseAccounts),
                ),
                ButtonSegment<String>(
                  value: 'revenue',
                  label: Text(s.revenueAccounts),
                ),
              ],
              selected: <String>{_filter},
              onSelectionChanged: (Set<String> value) =>
                  setState(() => _filter = value.first),
            ),
            const SizedBox(height: 14),
            SectionCard(
              title: s.recentExpenses,
              child: expenses.isEmpty
                  ? EmptyState(title: s.noExpenses, message: s.noDataHint)
                  : Column(
                      children: expenses
                          .map(
                            (OperatingEntry e) => ListTile(
                              dense: true,
                              leading: const Icon(Icons.payments_outlined),
                              title: Text(e.description),
                              subtitle: Text(
                                '${formatDate(e.date, locale)}'
                                '${e.reference.isEmpty ? '' : ' · ${e.reference}'}',
                              ),
                              trailing: MoneyText(
                                amount: e.amount,
                                locale: locale,
                              ),
                            ),
                          )
                          .toList(),
                    ),
            ),
            const SizedBox(height: 14),
            SectionCard(
              title: s.addRevenue,
              child: revenues.isEmpty
                  ? EmptyState(title: s.noDataYet, message: s.noDataHint)
                  : Column(
                      children: revenues
                          .map(
                            (OperatingEntry e) => ListTile(
                              dense: true,
                              leading: const Icon(Icons.trending_up_outlined),
                              title: Text(e.description),
                              subtitle: Text(
                                '${formatDate(e.date, locale)}'
                                '${e.reference.isEmpty ? '' : ' · ${e.reference}'}',
                              ),
                              trailing: MoneyText(
                                amount: e.amount,
                                locale: locale,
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
