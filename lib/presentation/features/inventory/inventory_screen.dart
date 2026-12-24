// ignore_for_file: deprecated_member_use
import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:muss/core/l10n/app_localizations.dart';
import 'package:muss/core/money/money.dart';
import 'package:muss/core/storage/storage.dart';
import 'package:muss/core/utils/id.dart';
import 'package:muss/domain/entities/commerce.dart';
import 'package:muss/domain/entities/organization.dart';
import 'package:muss/presentation/providers/app_providers.dart';
import 'package:muss/presentation/widgets/ui_kit.dart';

class InventoryOverview {
  const InventoryOverview({
    required this.products,
    required this.balances,
    required this.warehouses,
    required this.recentMovements,
    this.currency = 'SAR',
  });

  final List<Product> products;
  final Map<String, Map<String, Object?>> balances;
  final List<Map<String, Object?>> warehouses;
  final List<Map<String, Object?>> recentMovements;
  final String currency;
}

final _inventoryProvider = FutureProvider<InventoryOverview>((ref) async {
  final Storage storage = await ref.watch(storageProvider.future);
  final Organization? org = await ref.watch(activeOrganizationProvider.future);
  if (org == null) {
    return const InventoryOverview(
      products: <Product>[],
      balances: <String, Map<String, Object?>>{},
      warehouses: <Map<String, Object?>>[],
      recentMovements: <Map<String, Object?>>[],
    );
  }
  final List<Map<String, Object?>> productRows = await storage.query(
    'products',
    where: 'organization_id = ?',
    whereArgs: <Object?>[org.id],
    orderBy: 'name ASC',
  );
  final List<Map<String, Object?>> balanceRows = await storage.query(
    'stock_balances',
    where: 'organization_id = ?',
    whereArgs: <Object?>[org.id],
  );
  final List<Map<String, Object?>> warehouses = await storage.query(
    'warehouses',
    where: 'organization_id = ? AND is_active = 1',
    whereArgs: <Object?>[org.id],
  );
  final List<Map<String, Object?>> movements = await storage.query(
    'stock_movements',
    where: 'organization_id = ?',
    whereArgs: <Object?>[org.id],
    orderBy: 'date DESC, created_at DESC',
    limit: 20,
  );
  return InventoryOverview(
    products: productRows.map(Product.fromMap).toList(growable: false),
    balances: <String, Map<String, Object?>>{
      for (final Map<String, Object?> b in balanceRows)
        '${b['product_id']}|${b['warehouse_id']}': b,
    },
    warehouses: warehouses,
    recentMovements: movements,
    currency: org.functionalCurrency,
  );
});

class InventoryScreen extends ConsumerWidget {
  const InventoryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppStrings s = AppLocalizations.of(context);
    final String locale =
        AppLocalizations.isArabic(Localizations.localeOf(context))
        ? 'ar'
        : 'en';
    final AsyncValue<InventoryOverview> overview = ref.watch(
      _inventoryProvider,
    );
    return AsyncView<InventoryOverview>(
      value: overview,
      onRetry: () => ref.invalidate(_inventoryProvider),
      builder: (BuildContext context, InventoryOverview data) => ListView(
        padding: const EdgeInsets.all(18),
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  s.inventory,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ),
              FilledButton.icon(
                onPressed: () => _addProduct(context, ref, data.warehouses),
                icon: const Icon(Icons.add),
                label: Text(s.product),
              ),
            ],
          ),
          const SizedBox(height: 14),
          if (data.products.isEmpty)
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
                        Expanded(
                          child: Text(
                            s.product,
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ),
                        SizedBox(
                          width: 110,
                          child: Text(
                            s.quantity,
                            textAlign: TextAlign.end,
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ),
                        SizedBox(
                          width: 130,
                          child: Text(
                            s.balance,
                            textAlign: TextAlign.end,
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ),
                        const SizedBox(width: 40),
                      ],
                    ),
                  ),
                  const Divider(height: 1),
                  ...data.products.map((Product product) {
                    String totalQty = '0';
                    Money totalValue = Money.zero(data.currency);
                    for (final Map<String, Object?> w in data.warehouses) {
                      final Map<String, Object?>? b =
                          data.balances['${product.id}|${w['id']}'];
                      if (b == null) continue;
                      final Decimal qty = Decimal.parse(
                        (b['quantity'] as String?) ?? '0',
                      );
                      totalQty = (Decimal.parse(totalQty) + qty).toString();
                      totalValue +=
                          moneyFromMap(b, 'average_cost', data.currency) * qty;
                    }
                    return ListTile(
                      dense: true,
                      title: Text('${product.sku} · ${product.name}'),
                      subtitle: Text(
                        product.trackInventory ? s.inventory : s.purchases,
                      ),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          SizedBox(
                            width: 80,
                            child: Text(totalQty, textAlign: TextAlign.end),
                          ),
                          SizedBox(
                            width: 120,
                            child: MoneyText(
                              amount: totalValue,
                              locale: locale,
                            ),
                          ),
                          IconButton(
                            icon: const Icon(
                              Icons.add_shopping_cart_outlined,
                              size: 20,
                            ),
                            tooltip: s.stockIn,
                            onPressed: data.warehouses.isEmpty
                                ? null
                                : () => _openingStock(
                                    context,
                                    ref,
                                    product,
                                    data.warehouses,
                                  ),
                          ),
                        ],
                      ),
                    );
                  }),
                ],
              ),
            ),
          if (data.recentMovements.isNotEmpty) ...<Widget>[
            const SizedBox(height: 18),
            SectionCard(
              title: s.stockMovements,
              child: Column(
                children: data.recentMovements
                    .map(
                      (Map<String, Object?> m) => ListTile(
                        dense: true,
                        title: Text(
                          '${m['movement_type']} · ${m['product_id']}',
                        ),
                        subtitle: Text((m['date'] as String?) ?? ''),
                        trailing: Text('${m['quantity']}'),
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

  static Future<void> _addProduct(
    BuildContext context,
    WidgetRef ref,
    List<Map<String, Object?>> warehouses,
  ) async {
    final AppStrings s = AppLocalizations.of(context);
    final Organization? org = await ref.read(activeOrganizationProvider.future);
    if (org == null || !context.mounted) return;
    final TextEditingController sku = TextEditingController();
    final TextEditingController name = TextEditingController();
    final TextEditingController price = TextEditingController(text: '0.00');
    bool trackInventory = true;
    final bool ok =
        await showDialog<bool>(
          context: context,
          builder: (BuildContext ctx) => StatefulBuilder(
            builder: (BuildContext ctx, StateSetter setDialogState) =>
                AlertDialog(
                  title: Text(s.product),
                  content: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      TextField(
                        controller: sku,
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
                        controller: price,
                        decoration: InputDecoration(labelText: s.unitPrice),
                        keyboardType: TextInputType.number,
                      ),
                      const SizedBox(height: 10),
                      CheckboxListTile(
                        value: trackInventory,
                        title: Text(s.inventory),
                        onChanged: (bool? v) =>
                            setDialogState(() => trackInventory = v ?? true),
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
        sku.text.trim().isEmpty ||
        name.text.trim().isEmpty) {
      return;
    }
    try {
      final Storage storage = await ref.read(storageProvider.future);
      final Product product = Product(
        id: const IdGenerator().newId(),
        organizationId: org.id,
        sku: sku.text.trim(),
        name: name.text.trim(),
        salePrice: Money.parse(price.text.trim(), org.functionalCurrency),
        trackInventory: trackInventory,
      );
      await storage.transaction((StorageExecutor tx) async {
        await tx.insert('products', product.toMap());
      });
      if (context.mounted) ref.invalidate(_inventoryProvider);
    } catch (error) {
      if (context.mounted) showFailure(context, error);
    }
  }

  static Future<void> _openingStock(
    BuildContext context,
    WidgetRef ref,
    Product product,
    List<Map<String, Object?>> warehouses,
  ) async {
    final AppStrings s = AppLocalizations.of(context);
    final Organization? org = await ref.read(activeOrganizationProvider.future);
    if (org == null || !context.mounted) return;
    String? warehouseId = warehouses.first['id'] as String;
    final TextEditingController qty = TextEditingController(text: '1');
    final TextEditingController cost = TextEditingController(
      text: product.salePrice?.amount.toStringAsFixed(2) ?? '0.00',
    );
    final bool ok =
        await showDialog<bool>(
          context: context,
          builder: (BuildContext ctx) => AlertDialog(
            title: Text(s.stockIn),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                DropdownButtonFormField<String>(
                  initialValue: warehouseId,
                  isExpanded: true,
                  decoration: InputDecoration(labelText: s.warehouse),
                  items: warehouses
                      .map(
                        (Map<String, Object?> w) => DropdownMenuItem<String>(
                          value: w['id'] as String,
                          child: Text(w['name'] as String),
                        ),
                      )
                      .toList(),
                  onChanged: (String? v) => warehouseId = v,
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: qty,
                  decoration: InputDecoration(labelText: s.quantity),
                  keyboardType: TextInputType.number,
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: cost,
                  decoration: InputDecoration(labelText: s.unitPrice),
                  keyboardType: TextInputType.number,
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
    if (!ok || !context.mounted || warehouseId == null) return;
    try {
      final Storage storage = await ref.read(storageProvider.future);
      await storage.transaction((StorageExecutor tx) async {
        await ref
            .read(inventoryServiceProvider)
            .recordMovement(
              tx,
              organization: org,
              warehouseId: warehouseId!,
              productId: product.id,
              quantity: Decimal.parse(qty.text.trim()),
              unitCost: Money.parse(cost.text.trim(), org.functionalCurrency),
              type: StockMovementType.opening,
              date: DateTime.now(),
              referenceType: 'opening_stock',
            );
      });
      if (context.mounted) ref.invalidate(_inventoryProvider);
    } catch (error) {
      if (context.mounted) showFailure(context, error);
    }
  }
}
