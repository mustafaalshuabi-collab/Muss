import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:muss/core/errors/failures.dart';
import 'package:muss/core/l10n/app_localizations.dart';
import 'package:muss/core/money/money.dart';
import 'package:muss/core/storage/storage.dart';
import 'package:muss/core/utils/id.dart';
import 'package:muss/domain/accounting/financial_statements.dart';
import 'package:muss/domain/entities/accounting.dart';
import 'package:muss/domain/entities/organization.dart';
import 'package:muss/presentation/providers/app_providers.dart';
import 'package:muss/presentation/widgets/ui_kit.dart';

final _accountsProvider = FutureProvider<List<TrialBalanceRow>>((ref) async {
  final Storage storage = await ref.watch(storageProvider.future);
  final Organization? org = await ref.watch(activeOrganizationProvider.future);
  if (org == null) return const <TrialBalanceRow>[];
  final TrialBalance tb = await ref
      .watch(statementsProvider)
      .trialBalance(
        storage,
        org.id,
        ReportFilter(currency: org.functionalCurrency),
      );
  return tb.rows;
});

class AccountsScreen extends ConsumerStatefulWidget {
  const AccountsScreen({super.key});

  @override
  ConsumerState<AccountsScreen> createState() => _AccountsScreenState();
}

class _AccountsScreenState extends ConsumerState<AccountsScreen> {
  final TextEditingController _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final AppStrings s = AppLocalizations.of(context);
    final String locale =
        AppLocalizations.isArabic(Localizations.localeOf(context))
        ? 'ar'
        : 'en';
    final AsyncValue<List<TrialBalanceRow>> rows = ref.watch(_accountsProvider);
    return AsyncView<List<TrialBalanceRow>>(
      value: rows,
      onRetry: () => ref.invalidate(_accountsProvider),
      builder: (BuildContext context, List<TrialBalanceRow> data) {
        final String query = _search.text.trim().toLowerCase();
        final List<TrialBalanceRow> filtered = data.where((TrialBalanceRow r) {
          return query.isEmpty ||
              r.account.code.toLowerCase().contains(query) ||
              r.account.name.toLowerCase().contains(query);
        }).toList();
        return ListView(
          padding: const EdgeInsets.all(18),
          children: <Widget>[
            Row(
              children: <Widget>[
                Expanded(
                  child: TextField(
                    controller: _search,
                    onChanged: (_) => setState(() {}),
                    decoration: InputDecoration(
                      hintText: s.search,
                      prefixIcon: const Icon(Icons.search),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                FilledButton.icon(
                  onPressed: () => _addAccount(context),
                  icon: const Icon(Icons.add),
                  label: Text(s.add),
                ),
              ],
            ),
            const SizedBox(height: 16),
            if (filtered.isEmpty)
              Card(
                child: EmptyState(title: s.noDataYet, message: s.noDataHint),
              )
            else
              Card(
                child: Column(
                  children: <Widget>[
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                      child: Row(
                        children: <Widget>[
                          SizedBox(
                            width: 56,
                            child: Text(
                              s.code,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          Expanded(
                            child: Text(
                              s.name,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          SizedBox(
                            width: 110,
                            child: Text(
                              s.debit,
                              textAlign: TextAlign.end,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          SizedBox(
                            width: 110,
                            child: Text(
                              s.credit,
                              textAlign: TextAlign.end,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          IconButton(
                            icon: const Icon(Icons.history, size: 20),
                            tooltip: s.generalLedger,
                            onPressed: () =>
                                _showLedger(context, filtered.first.account.id),
                          ),
                        ],
                      ),
                    ),
                    const Divider(height: 1),
                    ...filtered.map(
                      (TrialBalanceRow r) => ListTile(
                        dense: true,
                        onTap: () => _showLedger(context, r.account.id),
                        leading: SizedBox(
                          width: 40,
                          child: Text(r.account.code),
                        ),
                        title: Text(r.account.name),
                        subtitle: Text(r.account.type.name),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: <Widget>[
                            SizedBox(
                              width: 100,
                              child: MoneyText(amount: r.debit, locale: locale),
                            ),
                            SizedBox(
                              width: 100,
                              child: MoneyText(
                                amount: r.credit,
                                locale: locale,
                              ),
                            ),
                          ],
                        ),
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

  Future<void> _addAccount(BuildContext context) async {
    final AppStrings s = AppLocalizations.of(context);
    final Organization? org = await ref.read(activeOrganizationProvider.future);
    if (org == null || !context.mounted) return;
    final TextEditingController code = TextEditingController();
    final TextEditingController name = TextEditingController();
    AccountType type = AccountType.expense;
    final bool ok =
        await showDialog<bool>(
          context: context,
          builder: (BuildContext ctx) => StatefulBuilder(
            builder: (BuildContext ctx, StateSetter setDialogState) =>
                AlertDialog(
                  title: Text(s.accounts),
                  content: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      TextField(
                        controller: code,
                        decoration: InputDecoration(labelText: s.code),
                        autofocus: true,
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        controller: name,
                        decoration: InputDecoration(labelText: s.name),
                      ),
                      const SizedBox(height: 10),
                      DropdownButtonFormField<AccountType>(
                        initialValue: type,
                        decoration: InputDecoration(labelText: s.type),
                        items: AccountType.values
                            .map(
                              (AccountType t) => DropdownMenuItem<AccountType>(
                                value: t,
                                child: Text(t.name),
                              ),
                            )
                            .toList(),
                        onChanged: (AccountType? v) => setDialogState(
                          () => type = v ?? AccountType.expense,
                        ),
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
    if (!ok ||
        !context.mounted ||
        code.text.trim().isEmpty ||
        name.text.trim().isEmpty)
      return;
    try {
      final Storage storage = await ref.read(storageProvider.future);
      await storage.transaction((StorageExecutor tx) async {
        await tx.insert(
          'accounts',
          Account(
            id: const IdGenerator().newId(),
            organizationId: org.id,
            code: code.text.trim(),
            name: name.text.trim(),
            type: type,
            currency: org.functionalCurrency,
          ).toMap(),
        );
      });
      if (context.mounted) ref.invalidate(_accountsProvider);
    } on Exception catch (error) {
      if (context.mounted) showFailure(context, error);
    }
  }

  Future<void> _showLedger(BuildContext context, String accountId) async {
    final AppStrings s = AppLocalizations.of(context);
    final Organization? org = await ref.read(activeOrganizationProvider.future);
    if (org == null || !context.mounted) return;
    final Storage storage = await ref.read(storageProvider.future);
    final List<LedgerLine> lines = await ref
        .read(statementsProvider)
        .accountLedger(
          storage,
          org.id,
          accountId,
          ReportFilter(currency: org.functionalCurrency),
        );
    final String locale =
        AppLocalizations.isArabic(Localizations.localeOf(context))
        ? 'ar'
        : 'en';
    if (!context.mounted) return;
    await showDialog<void>(
      context: context,
      builder: (BuildContext ctx) => AlertDialog(
        title: Text(s.generalLedger),
        content: SizedBox(
          width: 560,
          child: lines.isEmpty
              ? EmptyState(title: s.noDataYet)
              : SingleChildScrollView(
                  child: Column(
                    children: lines
                        .map(
                          (LedgerLine l) => ListTile(
                            dense: true,
                            title: Text(
                              '${l.journalNumber} · ${l.description}',
                            ),
                            subtitle: Text(formatDate(l.date, locale)),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: <Widget>[
                                SizedBox(
                                  width: 90,
                                  child: MoneyText(
                                    amount: l.debit,
                                    locale: locale,
                                  ),
                                ),
                                SizedBox(
                                  width: 90,
                                  child: MoneyText(
                                    amount: l.credit,
                                    locale: locale,
                                  ),
                                ),
                                SizedBox(
                                  width: 90,
                                  child: MoneyText(
                                    amount: l.runningBalance,
                                    locale: locale,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        )
                        .toList(),
                  ),
                ),
        ),
        actions: <Widget>[
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text(s.close)),
        ],
      ),
    );
  }
}
