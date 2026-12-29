// ignore_for_file: deprecated_member_use
import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:muss/core/l10n/app_localizations.dart';
import 'package:muss/core/storage/storage.dart';
import 'package:muss/domain/entities/organization.dart';
import 'package:muss/presentation/features/dashboard/dashboard_workflows.dart';
import 'package:muss/presentation/providers/app_providers.dart';
import 'package:muss/presentation/widgets/ui_kit.dart';

class WarehouseSummary {
  const WarehouseSummary({
    required this.id,
    required this.name,
    required this.code,
    required this.isActive,
    required this.productCount,
    required this.totalQuantity,
  });

  final String id;
  final String name;
  final String code;
  final bool isActive;
  final int productCount;
  final Decimal totalQuantity;
}

final warehousesOverviewProvider = FutureProvider<List<WarehouseSummary>>((
  ref,
) async {
  final Storage storage = await ref.watch(storageProvider.future);
  final Organization? org = await ref.watch(activeOrganizationProvider.future);
  ref.watch(dataRevisionProvider);
  if (org == null) return const <WarehouseSummary>[];
  final List<Map<String, Object?>> rows = await storage.query(
    'warehouses',
    where: 'organization_id = ?',
    whereArgs: <Object?>[org.id],
    orderBy: 'name ASC',
  );
  final List<Map<String, Object?>> balances = await storage.query(
    'stock_balances',
    where: 'organization_id = ?',
    whereArgs: <Object?>[org.id],
  );
  final Map<String, int> counts = <String, int>{};
  final Map<String, Decimal> quantities = <String, Decimal>{};
  for (final Map<String, Object?> row in balances) {
    final String warehouseId = row['warehouse_id'] as String;
    final Decimal quantity =
        Decimal.tryParse((row['quantity'] as String?) ?? '0') ?? Decimal.zero;
    if (!quantity.isZero) {
      counts[warehouseId] = (counts[warehouseId] ?? 0) + 1;
    }
    quantities[warehouseId] =
        (quantities[warehouseId] ?? Decimal.zero) + quantity;
  }
  return rows
      .where((Map<String, Object?> row) => row['is_active'] != 0)
      .map(
        (Map<String, Object?> row) => WarehouseSummary(
          id: row['id'] as String,
          name: (row['name'] as String?) ?? '',
          code: (row['code'] as String?) ?? '',
          isActive: (row['is_active'] as int?) != 0,
          productCount: counts[row['id']] ?? 0,
          totalQuantity: quantities[row['id']] ?? Decimal.zero,
        ),
      )
      .toList(growable: false);
});

class WarehousesScreen extends ConsumerWidget {
  const WarehousesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppStrings s = AppLocalizations.of(context);
    final AsyncValue<List<WarehouseSummary>> warehouses = ref.watch(
      warehousesOverviewProvider,
    );
    return AsyncView<List<WarehouseSummary>>(
      value: warehouses,
      onRetry: () => ref.invalidate(warehousesOverviewProvider),
      builder: (BuildContext context, List<WarehouseSummary> data) =>
          ListView(
            padding: const EdgeInsets.all(18),
            children: <Widget>[
              Wrap(
                spacing: 10,
                runSpacing: 10,
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: <Widget>[
                  Text(
                    s.warehouses,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: <Widget>[
                      OutlinedButton.icon(
                        onPressed: () =>
                            showStockTransferWorkflow(context, ref),
                        icon: const Icon(Icons.swap_horiz_outlined),
                        label: Text(s.stockTransfer),
                      ),
                      FilledButton.icon(
                        onPressed: () =>
                            showNewWarehouseWorkflow(context, ref),
                        icon: const Icon(Icons.add),
                        label: Text(s.addWarehouse),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 14),
              if (data.isEmpty)
                Card(
                  child: EmptyState(
                    title: s.noWarehouses,
                    message: s.noWarehousesHint,
                  ),
                )
              else ...<Widget>[
                SectionCard(
                  title: s.warehouseSummary,
                  child: Wrap(
                    spacing: 12,
                    runSpacing: 12,
                    children: data
                        .map(
                          (WarehouseSummary w) => SizedBox(
                            width: 240,
                            child: Card(
                              margin: EdgeInsets.zero,
                              child: Padding(
                                padding: const EdgeInsets.all(14),
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: <Widget>[
                                    Row(
                                      children: <Widget>[
                                        Icon(
                                          Icons.warehouse_outlined,
                                          color: Theme.of(
                                            context,
                                          ).colorScheme.primary,
                                        ),
                                        const SizedBox(width: 8),
                                        Expanded(
                                          child: Text(
                                            w.name,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                              fontWeight: FontWeight.w800,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 8),
                                    Text(
                                      w.code.isEmpty ? w.id : w.code,
                                      style: Theme.of(
                                        context,
                                      ).textTheme.bodySmall,
                                    ),
                                    const SizedBox(height: 8),
                                    Text(
                                      '${s.product}: ${w.productCount}',
                                      style: Theme.of(
                                        context,
                                      ).textTheme.bodySmall,
                                    ),
                                    Text(
                                      '${s.stockByWarehouse}: ${w.totalQuantity}',
                                      style: Theme.of(
                                        context,
                                      ).textTheme.bodySmall,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        )
                        .toList(),
                  ),
                ),
                const SizedBox(height: 14),
                SectionCard(
                  title: s.stockByWarehouse,
                  child: Column(
                    children: data
                        .map(
                          (WarehouseSummary w) => ListTile(
                            dense: true,
                            leading: const Icon(Icons.warehouse_outlined),
                            title: Text(w.name),
                            subtitle: Text(
                              w.code.isEmpty ? s.warehouse : w.code,
                            ),
                            trailing: Text('${w.totalQuantity}'),
                          ),
                        )
                        .toList(),
                  ),
                ),
              ],
            ],
          ),
    );
  }
}
