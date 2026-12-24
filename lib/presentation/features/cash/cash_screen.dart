// ignore_for_file: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:muss/core/l10n/app_localizations.dart';
import 'package:muss/core/money/money.dart';
import 'package:muss/core/storage/storage.dart';
import 'package:muss/core/theme/app_theme.dart';
import 'package:muss/core/utils/id.dart';
import 'package:muss/domain/entities/commerce.dart';
import 'package:muss/domain/entities/organization.dart';
import 'package:muss/presentation/providers/app_providers.dart';
import 'package:muss/presentation/widgets/ui_kit.dart';

class CashOverview {
  const CashOverview({
    required this.accounts,
    required this.balances,
    required this.contacts,
    required this.payments,
  });

  final List<Map<String, Object?>> accounts;
  final Map<String, Money> balances;
  final List<Map<String, Object?>> contacts;
  final List<Map<String, Object?>> payments;
}

final _cashProvider = FutureProvider<CashOverview>((ref) async {
  final Storage storage = await ref.watch(storageProvider.future);
  final Organization? org = await ref.watch(activeOrganizationProvider.future);
  if (org == null) {
    return const CashOverview(
      accounts: <Map<String, Object?>>[],
      balances: <String, Money>{},
      contacts: <Map<String, Object?>>[],
      payments: <Map<String, Object?>>[],
    );
  }
  final String currency = org.functionalCurrency;
  final List<Map<String, Object?>> accounts = await storage.query(
    'cash_accounts',
    where: 'organization_id = ? AND is_active = 1',
    whereArgs: <Object?>[org.id],
    orderBy: 'name ASC',
  );
  final List<Map<String, Object?>> lines = await storage.query(
    'journal_lines',
    where: 'currency = ?',
    whereArgs: <Object?>[currency],
  );
  final Map<String, Money> balances = <String, Money>{
    for (final Map<String, Object?> a in accounts)
      a['account_id'] as String: Money.zero(currency),
  };
  for (final Map<String, Object?> line in lines) {
    final String accountId = line['account_id'] as String;
    if (!balances.containsKey(accountId)) continue;
    balances[accountId] =
        balances[accountId]! +
        moneyFromMap(line, 'debit_base', currency) -
        moneyFromMap(line, 'credit_base', currency);
  }
  final List<Map<String, Object?>> contacts = await storage.query(
    'contacts',
    where: 'organization_id = ? AND is_active = 1',
    whereArgs: <Object?>[org.id],
    orderBy: 'name ASC',
  );
  final List<Map<String, Object?>> payments = await storage.query(
    'payments',
    where: 'organization_id = ?',
    whereArgs: <Object?>[org.id],
    orderBy: 'date DESC, created_at DESC',
    limit: 30,
  );
  return CashOverview(
    accounts: accounts,
    balances: balances,
    contacts: contacts,
    payments: payments,
  );
});

class CashScreen extends ConsumerWidget {
  const CashScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppStrings s = AppLocalizations.of(context);
    final String locale =
        AppLocalizations.isArabic(Localizations.localeOf(context))
        ? 'ar'
        : 'en';
    final AsyncValue<CashOverview> overview = ref.watch(_cashProvider);
    return AsyncView<CashOverview>(
      value: overview,
      onRetry: () => ref.invalidate(_cashProvider),
      builder: (BuildContext context, CashOverview data) => ListView(
        padding: const EdgeInsets.all(18),
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  s.cash,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ),
              FilledButton.icon(
                onPressed: () => _recordPayment(context, ref, data),
                icon: const Icon(Icons.add),
                label: Text(s.receipt),
              ),
            ],
          ),
          const SizedBox(height: 14),
          responsiveGrid(
            context: context,
            children: data.accounts
                .map(
                  (Map<String, Object?> a) => MetricCard(
                    label: a['name'] as String,
                    value:
                        (data.balances[a['account_id'] as String] ??
                                Money.zero('SAR'))
                            .format(locale: locale),
                    subtitle: (a['kind'] as String?) ?? '',
                    icon: a['kind'] == 'bank'
                        ? Icons.account_balance_outlined
                        : Icons.account_balance_wallet_outlined,
                  ),
                )
                .toList(),
          ),
          const SizedBox(height: 18),
          SectionCard(
            title: s.payment,
            child: data.payments.isEmpty
                ? EmptyState(title: s.noDataYet, message: s.noDataHint)
                : Column(
                    children: data.payments
                        .map(
                          (Map<String, Object?> p) => ListTile(
                            dense: true,
                            leading: Icon(
                              p['kind'] == 'receipt'
                                  ? Icons.call_received_outlined
                                  : Icons.call_made_outlined,
                              color: p['kind'] == 'receipt'
                                  ? AppColors.success
                                  : AppColors.danger,
                            ),
                            title: Text(
                              p['kind'] == 'receipt' ? s.receipt : s.payment,
                            ),
                            subtitle: Text((p['date'] as String?) ?? ''),
                            trailing: MoneyText(
                              amount: Money.parse(
                                p['amount'] as String,
                                (p['currency'] as String?) ?? 'SAR',
                              ),
                              locale: locale,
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

  static Future<void> _recordPayment(
    BuildContext context,
    WidgetRef ref,
    CashOverview data,
  ) async {
    final AppStrings s = AppLocalizations.of(context);
    final Organization? org = await ref.read(activeOrganizationProvider.future);
    if (org == null || !context.mounted) return;
    if (data.accounts.isEmpty || data.contacts.isEmpty) {
      showFailure(context, s.noDataHint);
      return;
    }
    PaymentKind kind = PaymentKind.receipt;
    String? cashId = data.accounts.first['id'] as String;
    String? contactId = data.contacts.first['id'] as String;
    final TextEditingController amount = TextEditingController(text: '0.00');
    final TextEditingController reference = TextEditingController();
    final bool ok =
        await showDialog<bool>(
          context: context,
          builder: (BuildContext ctx) => StatefulBuilder(
            builder: (BuildContext ctx, StateSetter setDialogState) =>
                AlertDialog(
                  title: Text(s.cash),
                  content: SingleChildScrollView(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        SegmentedButton<PaymentKind>(
                          segments: <ButtonSegment<PaymentKind>>[
                            ButtonSegment<PaymentKind>(
                              value: PaymentKind.receipt,
                              label: Text(s.receipt),
                            ),
                            ButtonSegment<PaymentKind>(
                              value: PaymentKind.payment,
                              label: Text(s.payment),
                            ),
                          ],
                          selected: <PaymentKind>{kind},
                          onSelectionChanged: (Set<PaymentKind> v) =>
                              setDialogState(() => kind = v.first),
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          controller: amount,
                          decoration: InputDecoration(labelText: s.amount),
                          keyboardType: TextInputType.number,
                        ),
                        const SizedBox(height: 10),
                        DropdownButtonFormField<String>(
                          initialValue: contactId,
                          isExpanded: true,
                          decoration: InputDecoration(labelText: s.contacts),
                          items: data.contacts
                              .map(
                                (Map<String, Object?> c) =>
                                    DropdownMenuItem<String>(
                                      value: c['id'] as String,
                                      child: Text(c['name'] as String),
                                    ),
                              )
                              .toList(),
                          onChanged: (String? v) =>
                              setDialogState(() => contactId = v),
                        ),
                        const SizedBox(height: 10),
                        DropdownButtonFormField<String>(
                          initialValue: cashId,
                          isExpanded: true,
                          decoration: InputDecoration(labelText: s.cash),
                          items: data.accounts
                              .map(
                                (Map<String, Object?> a) =>
                                    DropdownMenuItem<String>(
                                      value: a['id'] as String,
                                      child: Text(a['name'] as String),
                                    ),
                              )
                              .toList(),
                          onChanged: (String? v) =>
                              setDialogState(() => cashId = v),
                        ),
                        const SizedBox(height: 10),
                        TextField(
                          controller: reference,
                          decoration: InputDecoration(labelText: s.reference),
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
        ) ??
        false;
    if (!ok || !context.mounted || cashId == null || contactId == null) return;
    try {
      final AppUser? user = ref.read(currentUserProvider);
      final Storage storage = await ref.read(storageProvider.future);
      await storage.transaction((StorageExecutor tx) async {
        await ref
            .read(paymentServiceProvider)
            .record(
              tx,
              organizationId: org.id,
              kind: kind,
              contactId: contactId!,
              date: DateTime.now(),
              amount: Money.parse(amount.text.trim(), org.functionalCurrency),
              cashAccountId: cashId!,
              currency: org.functionalCurrency,
              reference: reference.text.trim(),
              idempotencyKey: const IdGenerator().newId(),
              createdBy: user?.id ?? '',
            );
      });
      if (context.mounted) ref.invalidate(_cashProvider);
    } catch (error) {
      if (context.mounted) showFailure(context, error);
    }
  }
}
