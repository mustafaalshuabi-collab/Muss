// ignore_for_file: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:muss/core/l10n/app_localizations.dart';
import 'package:muss/core/money/money.dart';
import 'package:muss/core/storage/storage.dart';
import 'package:muss/domain/entities/organization.dart';
import 'package:muss/domain/entities/payroll_assets.dart';
import 'package:muss/presentation/providers/app_providers.dart';
import 'package:muss/presentation/widgets/ui_kit.dart';

class AssetsOverview {
  const AssetsOverview({required this.assets, required this.cashAccounts});

  final List<FixedAsset> assets;
  final List<Map<String, Object?>> cashAccounts;
}

final _assetsProvider = FutureProvider<AssetsOverview>((ref) async {
  final Storage storage = await ref.watch(storageProvider.future);
  final Organization? org = await ref.watch(activeOrganizationProvider.future);
  if (org == null) {
    return const AssetsOverview(
      assets: <FixedAsset>[],
      cashAccounts: <Map<String, Object?>>[],
    );
  }
  final List<Map<String, Object?>> rows = await storage.query(
    'fixed_assets',
    where: 'organization_id = ?',
    whereArgs: <Object?>[org.id],
    orderBy: 'code ASC',
  );
  final List<Map<String, Object?>> cash = await storage.query(
    'cash_accounts',
    where: 'organization_id = ? AND is_active = 1',
    whereArgs: <Object?>[org.id],
  );
  return AssetsOverview(
    assets: rows.map(FixedAsset.fromMap).toList(growable: false),
    cashAccounts: cash,
  );
});

class AssetsScreen extends ConsumerWidget {
  const AssetsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppStrings s = AppLocalizations.of(context);
    final String locale =
        AppLocalizations.isArabic(Localizations.localeOf(context))
        ? 'ar'
        : 'en';
    final AsyncValue<AssetsOverview> overview = ref.watch(_assetsProvider);
    return AsyncView<AssetsOverview>(
      value: overview,
      onRetry: () => ref.invalidate(_assetsProvider),
      builder: (BuildContext context, AssetsOverview data) => ListView(
        padding: const EdgeInsets.all(18),
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  s.assets,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ),
              FilledButton.icon(
                onPressed: data.cashAccounts.isEmpty
                    ? null
                    : () => _registerAsset(context, ref, data.cashAccounts),
                icon: const Icon(Icons.add),
                label: Text(s.add),
              ),
            ],
          ),
          const SizedBox(height: 14),
          if (data.assets.isEmpty)
            Card(
              child: EmptyState(title: s.noDataYet, message: s.noDataHint),
            )
          else
            Card(
              child: Column(
                children: data.assets
                    .map(
                      (FixedAsset a) => ListTile(
                        dense: true,
                        title: Text('${a.code} · ${a.name}'),
                        subtitle: Text(
                          '${a.status} · ${s.depreciation}: ${a.accumulatedDepreciation?.format(locale: locale) ?? ''}',
                        ),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: <Widget>[
                            SizedBox(
                              width: 100,
                              child: MoneyText(
                                amount: a.bookValue,
                                locale: locale,
                              ),
                            ),
                            if (a.status == 'active') ...<Widget>[
                              IconButton(
                                icon: const Icon(Icons.event_repeat, size: 20),
                                tooltip: s.depreciation,
                                onPressed: () =>
                                    _postDepreciation(context, ref, a),
                              ),
                              IconButton(
                                icon: const Icon(Icons.sell_outlined, size: 20),
                                tooltip: s.dispose,
                                onPressed: () => _dispose(
                                  context,
                                  ref,
                                  a,
                                  data.cashAccounts,
                                ),
                              ),
                            ],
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

  static Future<void> _registerAsset(
    BuildContext context,
    WidgetRef ref,
    List<Map<String, Object?>> cashAccounts,
  ) async {
    final AppStrings s = AppLocalizations.of(context);
    final Organization? org = await ref.read(activeOrganizationProvider.future);
    if (org == null || !context.mounted) return;
    String? cashId = cashAccounts.first['id'] as String;
    final TextEditingController code = TextEditingController();
    final TextEditingController name = TextEditingController();
    final TextEditingController cost = TextEditingController(text: '0.00');
    final TextEditingController life = TextEditingController(text: '60');
    final bool ok =
        await showDialog<bool>(
          context: context,
          builder: (BuildContext ctx) => AlertDialog(
            title: Text(s.assets),
            content: SingleChildScrollView(
              child: Column(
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
                  TextField(
                    controller: cost,
                    decoration: InputDecoration(labelText: s.acquisitionCost),
                    keyboardType: TextInputType.number,
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: life,
                    decoration: InputDecoration(labelText: s.usefulLifeMonths),
                    keyboardType: TextInputType.number,
                  ),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<String>(
                    initialValue: cashId,
                    isExpanded: true,
                    decoration: InputDecoration(labelText: s.cash),
                    items: cashAccounts
                        .map(
                          (Map<String, Object?> a) => DropdownMenuItem<String>(
                            value: a['id'] as String,
                            child: Text(a['name'] as String),
                          ),
                        )
                        .toList(),
                    onChanged: (String? v) => cashId = v,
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
        ) ??
        false;
    if (!ok || !context.mounted || cashId == null || code.text.trim().isEmpty) {
      return;
    }
    try {
      final AppUser? user = ref.read(currentUserProvider);
      final Storage storage = await ref.read(storageProvider.future);
      await storage.transaction((StorageExecutor tx) async {
        await ref
            .read(fixedAssetServiceProvider)
            .register(
              tx,
              organizationId: org.id,
              code: code.text.trim(),
              name: name.text.trim().isEmpty
                  ? code.text.trim()
                  : name.text.trim(),
              category: s.assets,
              acquisitionDate: DateTime.now(),
              cost: Money.parse(cost.text.trim(), org.functionalCurrency),
              paidFromCashAccountId: cashId!,
              usefulLifeMonths: int.tryParse(life.text.trim()) ?? 60,
              actorId: user?.id ?? '',
            );
      });
      if (context.mounted) ref.invalidate(_assetsProvider);
    } catch (error) {
      if (context.mounted) showFailure(context, error);
    }
  }

  static Future<void> _postDepreciation(
    BuildContext context,
    WidgetRef ref,
    FixedAsset asset,
  ) async {
    final AppStrings s = AppLocalizations.of(context);
    final Organization? org = await ref.read(activeOrganizationProvider.future);
    if (org == null || !context.mounted) return;
    final int periodNumber =
        (DateTime.now().year - asset.acquisitionDate.year) * 12 +
        (DateTime.now().month - asset.acquisitionDate.month) +
        1;
    final bool ok = await confirmAction(
      context,
      title: s.depreciation,
      message: '${asset.code} · ${s.depreciation}',
    );
    if (!ok || !context.mounted) return;
    try {
      final AppUser? user = ref.read(currentUserProvider);
      final Storage storage = await ref.read(storageProvider.future);
      await storage.transaction((StorageExecutor tx) async {
        await ref
            .read(fixedAssetServiceProvider)
            .postDepreciation(
              tx,
              organizationId: org.id,
              assetId: asset.id,
              periodDate: DateTime.now(),
              periodNumber: periodNumber < 1 ? 1 : periodNumber,
              actorId: user?.id ?? '',
            );
      });
      if (context.mounted) ref.invalidate(_assetsProvider);
    } catch (error) {
      if (context.mounted) showFailure(context, error);
    }
  }

  static Future<void> _dispose(
    BuildContext context,
    WidgetRef ref,
    FixedAsset asset,
    List<Map<String, Object?>> cashAccounts,
  ) async {
    final AppStrings s = AppLocalizations.of(context);
    final Organization? org = await ref.read(activeOrganizationProvider.future);
    if (org == null || !context.mounted) return;
    String? cashId = cashAccounts.first['id'] as String;
    final TextEditingController proceeds = TextEditingController(
      text: asset.bookValue.amount.toStringAsFixed(2),
    );
    final bool ok =
        await showDialog<bool>(
          context: context,
          builder: (BuildContext ctx) => AlertDialog(
            title: Text(s.dispose),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                TextField(
                  controller: proceeds,
                  decoration: InputDecoration(labelText: s.amount),
                  keyboardType: TextInputType.number,
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  initialValue: cashId,
                  isExpanded: true,
                  decoration: InputDecoration(labelText: s.cash),
                  items: cashAccounts
                      .map(
                        (Map<String, Object?> a) => DropdownMenuItem<String>(
                          value: a['id'] as String,
                          child: Text(a['name'] as String),
                        ),
                      )
                      .toList(),
                  onChanged: (String? v) => cashId = v,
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
                child: Text(s.confirm),
              ),
            ],
          ),
        ) ??
        false;
    if (!ok || !context.mounted || cashId == null) return;
    try {
      final AppUser? user = ref.read(currentUserProvider);
      final Storage storage = await ref.read(storageProvider.future);
      await storage.transaction((StorageExecutor tx) async {
        await ref
            .read(fixedAssetServiceProvider)
            .dispose(
              tx,
              organizationId: org.id,
              assetId: asset.id,
              disposalDate: DateTime.now(),
              proceeds: Money.parse(
                proceeds.text.trim(),
                asset.acquisitionCost.currency,
              ),
              proceedsCashAccountId: cashId!,
              actorId: user?.id ?? '',
            );
      });
      if (context.mounted) ref.invalidate(_assetsProvider);
    } catch (error) {
      if (context.mounted) showFailure(context, error);
    }
  }
}
