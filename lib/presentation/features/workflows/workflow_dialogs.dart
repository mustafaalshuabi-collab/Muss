// ignore_for_file: deprecated_member_use
import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:muss/core/errors/failures.dart';
import 'package:muss/core/l10n/app_localizations.dart';
import 'package:muss/core/money/money.dart';
import 'package:muss/core/storage/storage.dart';
import 'package:muss/domain/entities/organization.dart';
import 'package:muss/presentation/features/dashboard/dashboard_workflows.dart';
import 'package:muss/presentation/providers/app_providers.dart';
import 'package:muss/presentation/widgets/ui_kit.dart';

String _skuLabel(Map<String, Object?> row) =>
    '${(row['sku'] as String?) ?? ''} · ${(row['name'] as String?) ?? ''}';

String _nameLabel(Map<String, Object?> row) =>
    (row['name'] as String?) ?? (row['id'] as String?) ?? '';

String _todayText() => DateTime.now().toIso8601String().substring(0, 10);

Widget _dateButton(
  BuildContext context,
  DateTime date,
  Future<void> Function(DateTime) onPicked,
) {
  final AppStrings s = AppLocalizations.of(context);
  final String locale =
      AppLocalizations.isArabic(Localizations.localeOf(context)) ? 'ar' : 'en';
  return OutlinedButton.icon(
    onPressed: () async {
      final DateTime? picked = await showDatePicker(
        context: context,
        initialDate: date,
        firstDate: DateTime(2000),
        lastDate: DateTime(2100),
      );
      if (picked != null) await onPicked(picked);
    },
    icon: const Icon(Icons.calendar_today_outlined),
    label: Text('${s.date}: ${formatDate(date, locale)}'),
  );
}

Widget _lookupDropdown({
  required String label,
  required String? value,
  required List<Map<String, Object?>> rows,
  required ValueChanged<String?> onChanged,
  String Function(Map<String, Object?>)? labelOf,
}) {
  return DropdownButtonFormField<String>(
    initialValue: value,
    isExpanded: true,
    decoration: InputDecoration(labelText: label),
    items: rows
        .map(
          (Map<String, Object?> row) => DropdownMenuItem<String>(
            value: row['id'] as String,
            child: Text(
              (labelOf ?? _nameLabel)(row),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        )
        .toList(),
    onChanged: onChanged,
  );
}

Future<void> showStockTransferDialog(
  BuildContext context,
  WidgetRef ref,
) async {
  final AppStrings s = AppLocalizations.of(context);
  if (!ensurePermission(context, ref, Permissions.inventoryManage)) return;
  final Organization? org = await ref.read(activeOrganizationProvider.future);
  if (org == null || !context.mounted) return;
  final Storage storage = await ref.read(storageProvider.future);
  final List<Map<String, Object?>> warehouses = await storage.query(
    'warehouses',
    where: 'organization_id = ? AND is_active = 1',
    whereArgs: <Object?>[org.id],
    orderBy: 'name ASC',
  );
  final List<Map<String, Object?>> products = await storage.query(
    'products',
    where: 'organization_id = ? AND is_active = 1',
    whereArgs: <Object?>[org.id],
    orderBy: 'name ASC',
  );
  if (!context.mounted) return;
  if (warehouses.length < 2) {
    showFailure(context, Exception(s.noWarehousesHint));
    return;
  }
  if (products.isEmpty) {
    showFailure(context, Exception(s.noProducts));
    return;
  }
  String fromId = warehouses[0]['id'] as String;
  String toId = warehouses[1]['id'] as String;
  String productId = products[0]['id'] as String;
  DateTime date = DateTime.now();
  final TextEditingController quantity = TextEditingController(text: '1');
  final TextEditingController notes = TextEditingController();
  final bool? ok = await showDialog<bool>(
    context: context,
    builder: (BuildContext ctx) => StatefulBuilder(
      builder: (BuildContext ctx, StateSetter setDialogState) => AlertDialog(
        title: Text(s.stockTransfer),
        content: SizedBox(
          width: 460,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Text(
                  s.stockTransferHint,
                  style: Theme.of(ctx).textTheme.bodySmall,
                ),
                const SizedBox(height: 10),
                _lookupDropdown(
                  label: s.fromWarehouse,
                  value: fromId,
                  rows: warehouses,
                  onChanged: (String? v) =>
                      setDialogState(() => fromId = v ?? fromId),
                ),
                const SizedBox(height: 10),
                _lookupDropdown(
                  label: s.toWarehouse,
                  value: toId,
                  rows: warehouses,
                  onChanged: (String? v) =>
                      setDialogState(() => toId = v ?? toId),
                ),
                const SizedBox(height: 10),
                _lookupDropdown(
                  label: s.product,
                  value: productId,
                  rows: products,
                  labelOf: _skuLabel,
                  onChanged: (String? v) =>
                      setDialogState(() => productId = v ?? productId),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: quantity,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: InputDecoration(labelText: s.transferQuantity),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: notes,
                  decoration: InputDecoration(labelText: s.notes),
                ),
                const SizedBox(height: 10),
                _dateButton(
                  ctx,
                  date,
                  (DateTime picked) async =>
                      setDialogState(() => date = picked),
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
            child: Text(s.saveAndPost),
          ),
        ],
      ),
    ),
  );
  if (ok != true || !context.mounted) {
    quantity.dispose();
    notes.dispose();
    return;
  }
  final Decimal? qty = Decimal.tryParse(quantity.text.trim());
  final String noteText = notes.text.trim();
  quantity.dispose();
  notes.dispose();
  if (qty == null || qty <= Decimal.zero) {
    showFailure(context, Exception(s.invalidValue));
    return;
  }
  try {
    final AppUser? user = ref.read(currentUserProvider);
    await storage.transaction((StorageExecutor tx) async {
      await ref
          .read(extendedServiceProvider)
          .postStockTransfer(
            tx,
            organization: org,
            fromWarehouseId: fromId,
            toWarehouseId: toId,
            productId: productId,
            quantity: qty,
            date: date,
            notes: noteText,
            actorId: user?.id ?? '',
          );
    });
    if (!context.mounted) return;
    bumpDashboardData(ref);
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(s.transferWorkflowSaved)));
  } catch (error) {
    if (context.mounted) showFailure(context, error);
  }
}

Future<void> showStockAdjustmentDialog(
  BuildContext context,
  WidgetRef ref,
) async {
  final AppStrings s = AppLocalizations.of(context);
  if (!ensurePermission(context, ref, Permissions.inventoryManage)) return;
  final Organization? org = await ref.read(activeOrganizationProvider.future);
  if (org == null || !context.mounted) return;
  final Storage storage = await ref.read(storageProvider.future);
  final List<Map<String, Object?>> warehouses = await storage.query(
    'warehouses',
    where: 'organization_id = ? AND is_active = 1',
    whereArgs: <Object?>[org.id],
    orderBy: 'name ASC',
  );
  final List<Map<String, Object?>> products = await storage.query(
    'products',
    where: 'organization_id = ? AND is_active = 1',
    whereArgs: <Object?>[org.id],
    orderBy: 'name ASC',
  );
  if (!context.mounted) return;
  if (warehouses.isEmpty) {
    showFailure(context, Exception(s.noWarehousesHint));
    return;
  }
  if (products.isEmpty) {
    showFailure(context, Exception(s.noProducts));
    return;
  }
  String warehouseId = warehouses[0]['id'] as String;
  String productId = products[0]['id'] as String;
  DateTime date = DateTime.now();
  final TextEditingController qty = TextEditingController(text: '1');
  final TextEditingController cost = TextEditingController(
    text: (products[0]['purchase_price'] as String?) ?? '0.00',
  );
  final TextEditingController reason = TextEditingController();
  final TextEditingController notes = TextEditingController();
  final bool? ok = await showDialog<bool>(
    context: context,
    builder: (BuildContext ctx) => StatefulBuilder(
      builder: (BuildContext ctx, StateSetter setDialogState) => AlertDialog(
        title: Text(s.stockAdjustments),
        content: SizedBox(
          width: 460,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Text(
                  s.stockAdjustmentHint,
                  style: Theme.of(ctx).textTheme.bodySmall,
                ),
                const SizedBox(height: 10),
                _lookupDropdown(
                  label: s.warehouse,
                  value: warehouseId,
                  rows: warehouses,
                  onChanged: (String? v) =>
                      setDialogState(() => warehouseId = v ?? warehouseId),
                ),
                const SizedBox(height: 10),
                _lookupDropdown(
                  label: s.product,
                  value: productId,
                  rows: products,
                  labelOf: _skuLabel,
                  onChanged: (String? v) => setDialogState(() {
                    productId = v ?? productId;
                    for (final Map<String, Object?> p in products) {
                      if (p['id'] == productId) {
                        final String? price = p['purchase_price'] as String?;
                        if (price != null && price.isNotEmpty) {
                          cost.text = price;
                        }
                      }
                    }
                  }),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: qty,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                    signed: true,
                  ),
                  decoration: InputDecoration(labelText: s.quantityChange),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: cost,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: InputDecoration(
                    labelText: '${s.unitCost} (${org.functionalCurrency})',
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: reason,
                  decoration: InputDecoration(labelText: s.reason),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: notes,
                  decoration: InputDecoration(labelText: s.notes),
                ),
                const SizedBox(height: 10),
                _dateButton(
                  ctx,
                  date,
                  (DateTime picked) async =>
                      setDialogState(() => date = picked),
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
            child: Text(s.saveAndPost),
          ),
        ],
      ),
    ),
  );
  if (ok != true || !context.mounted) {
    qty.dispose();
    cost.dispose();
    reason.dispose();
    notes.dispose();
    return;
  }
  final Decimal? change = Decimal.tryParse(qty.text.trim());
  final Money unitCost =
      Money.tryParse(cost.text.trim(), org.functionalCurrency) ??
      Money.zero(org.functionalCurrency);
  final String reasonText = reason.text.trim().isEmpty
      ? s.adjustment
      : reason.text.trim();
  final String notesText = notes.text.trim();
  qty.dispose();
  cost.dispose();
  reason.dispose();
  notes.dispose();
  if (change == null || change == Decimal.zero || unitCost.isNegative) {
    showFailure(context, Exception(s.invalidValue));
    return;
  }
  try {
    final AppUser? user = ref.read(currentUserProvider);
    await storage.transaction((StorageExecutor tx) async {
      await ref
          .read(extendedServiceProvider)
          .postStockAdjustment(
            tx,
            organization: org,
            productId: productId,
            warehouseId: warehouseId,
            quantityChange: change,
            unitCost: unitCost,
            reason: reasonText,
            date: date,
            notes: notesText,
            actorId: user?.id ?? '',
          );
    });
    if (!context.mounted) return;
    bumpDashboardData(ref);
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(s.adjustmentPosted)));
  } catch (error) {
    if (context.mounted) showFailure(context, error);
  }
}

Future<void> showStockCountDialog(BuildContext context, WidgetRef ref) async {
  final AppStrings s = AppLocalizations.of(context);
  if (!ensurePermission(context, ref, Permissions.inventoryManage)) return;
  final Organization? org = await ref.read(activeOrganizationProvider.future);
  if (org == null || !context.mounted) return;
  final Storage storage = await ref.read(storageProvider.future);
  final List<Map<String, Object?>> warehouses = await storage.query(
    'warehouses',
    where: 'organization_id = ? AND is_active = 1',
    whereArgs: <Object?>[org.id],
    orderBy: 'name ASC',
  );
  final List<Map<String, Object?>> products = await storage.query(
    'products',
    where: 'organization_id = ? AND is_active = 1',
    whereArgs: <Object?>[org.id],
    orderBy: 'name ASC',
  );
  if (!context.mounted) return;
  if (warehouses.isEmpty) {
    showFailure(context, Exception(s.noWarehousesHint));
    return;
  }
  if (products.isEmpty) {
    showFailure(context, Exception(s.noProducts));
    return;
  }
  String warehouseId = warehouses[0]['id'] as String;
  String productId = products[0]['id'] as String;
  DateTime date = DateTime.now();
  final TextEditingController counted = TextEditingController(text: '0');
  final TextEditingController notes = TextEditingController();
  final bool? ok = await showDialog<bool>(
    context: context,
    builder: (BuildContext ctx) => StatefulBuilder(
      builder: (BuildContext ctx, StateSetter setDialogState) => AlertDialog(
        title: Text(s.stocktaking),
        content: SizedBox(
          width: 460,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Text(
                  s.stockCountHint,
                  style: Theme.of(ctx).textTheme.bodySmall,
                ),
                const SizedBox(height: 10),
                _lookupDropdown(
                  label: s.warehouse,
                  value: warehouseId,
                  rows: warehouses,
                  onChanged: (String? v) =>
                      setDialogState(() => warehouseId = v ?? warehouseId),
                ),
                const SizedBox(height: 10),
                _lookupDropdown(
                  label: s.product,
                  value: productId,
                  rows: products,
                  labelOf: _skuLabel,
                  onChanged: (String? v) =>
                      setDialogState(() => productId = v ?? productId),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: counted,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: InputDecoration(labelText: s.countedQuantity),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: notes,
                  decoration: InputDecoration(labelText: s.notes),
                ),
                const SizedBox(height: 10),
                _dateButton(
                  ctx,
                  date,
                  (DateTime picked) async =>
                      setDialogState(() => date = picked),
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
            child: Text(s.saveAndPost),
          ),
        ],
      ),
    ),
  );
  if (ok != true || !context.mounted) {
    counted.dispose();
    notes.dispose();
    return;
  }
  final Decimal? qty = Decimal.tryParse(counted.text.trim());
  final String notesText = notes.text.trim();
  counted.dispose();
  notes.dispose();
  if (qty == null || qty < Decimal.zero) {
    showFailure(context, Exception(s.invalidValue));
    return;
  }
  try {
    final AppUser? user = ref.read(currentUserProvider);
    bool adjusted = false;
    await storage.transaction((StorageExecutor tx) async {
      adjusted = await ref
          .read(extendedServiceProvider)
          .postStockCount(
            tx,
            organization: org,
            productId: productId,
            warehouseId: warehouseId,
            countedQuantity: qty,
            date: date,
            notes: notesText,
            actorId: user?.id ?? '',
          );
    });
    if (!context.mounted) return;
    bumpDashboardData(ref);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(adjusted ? s.stockCountSaved : s.noDifference)),
    );
  } catch (error) {
    if (context.mounted) showFailure(context, error);
  }
}

Future<void> showGoodsReceiptDialog(BuildContext context, WidgetRef ref) async {
  final AppStrings s = AppLocalizations.of(context);
  if (!ensurePermission(context, ref, Permissions.inventoryManage)) return;
  final Organization? org = await ref.read(activeOrganizationProvider.future);
  if (org == null || !context.mounted) return;
  final Storage storage = await ref.read(storageProvider.future);
  final List<Map<String, Object?>> warehouses = await storage.query(
    'warehouses',
    where: 'organization_id = ? AND is_active = 1',
    whereArgs: <Object?>[org.id],
    orderBy: 'name ASC',
  );
  final List<Map<String, Object?>> products = await storage.query(
    'products',
    where: 'organization_id = ? AND is_active = 1',
    whereArgs: <Object?>[org.id],
    orderBy: 'name ASC',
  );
  final List<Map<String, Object?>> suppliers = await storage.query(
    'contacts',
    where: 'organization_id = ? AND kind = ? AND is_active = 1',
    whereArgs: <Object?>[org.id, ContactKind.supplier.name],
    orderBy: 'name ASC',
  );
  if (!context.mounted) return;
  if (warehouses.isEmpty || products.isEmpty || suppliers.isEmpty) {
    showFailure(context, Exception(s.noDataHint));
    return;
  }
  String warehouseId = warehouses[0]['id'] as String;
  String productId = products[0]['id'] as String;
  String supplierId = suppliers[0]['id'] as String;
  DateTime date = DateTime.now();
  final TextEditingController qty = TextEditingController(text: '1');
  final TextEditingController cost = TextEditingController(
    text: (products[0]['purchase_price'] as String?) ?? '0.00',
  );
  final TextEditingController notes = TextEditingController();
  final bool? ok = await showDialog<bool>(
    context: context,
    builder: (BuildContext ctx) => StatefulBuilder(
      builder: (BuildContext ctx, StateSetter setDialogState) => AlertDialog(
        title: Text(s.goodsReceipts),
        content: SizedBox(
          width: 460,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Text(
                  s.goodsReceiptHint,
                  style: Theme.of(ctx).textTheme.bodySmall,
                ),
                const SizedBox(height: 10),
                _lookupDropdown(
                  label: s.supplier,
                  value: supplierId,
                  rows: suppliers,
                  onChanged: (String? v) =>
                      setDialogState(() => supplierId = v ?? supplierId),
                ),
                const SizedBox(height: 10),
                _lookupDropdown(
                  label: s.warehouse,
                  value: warehouseId,
                  rows: warehouses,
                  onChanged: (String? v) =>
                      setDialogState(() => warehouseId = v ?? warehouseId),
                ),
                const SizedBox(height: 10),
                _lookupDropdown(
                  label: s.product,
                  value: productId,
                  rows: products,
                  labelOf: _skuLabel,
                  onChanged: (String? v) => setDialogState(() {
                    productId = v ?? productId;
                    for (final Map<String, Object?> p in products) {
                      if (p['id'] == productId) {
                        final String? price = p['purchase_price'] as String?;
                        if (price != null && price.isNotEmpty) {
                          cost.text = price;
                        }
                      }
                    }
                  }),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: qty,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: InputDecoration(labelText: s.quantity),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: cost,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: InputDecoration(
                    labelText: '${s.unitCost} (${org.functionalCurrency})',
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: notes,
                  decoration: InputDecoration(labelText: s.notes),
                ),
                const SizedBox(height: 10),
                _dateButton(
                  ctx,
                  date,
                  (DateTime picked) async =>
                      setDialogState(() => date = picked),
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
            child: Text(s.saveAndPost),
          ),
        ],
      ),
    ),
  );
  if (ok != true || !context.mounted) {
    qty.dispose();
    cost.dispose();
    notes.dispose();
    return;
  }
  final Decimal? quantity = Decimal.tryParse(qty.text.trim());
  final Money unitCost =
      Money.tryParse(cost.text.trim(), org.functionalCurrency) ??
      Money.zero(org.functionalCurrency);
  final String noteText = notes.text.trim();
  qty.dispose();
  cost.dispose();
  notes.dispose();
  if (quantity == null || quantity <= Decimal.zero || unitCost.isNegative) {
    showFailure(context, Exception(s.invalidValue));
    return;
  }
  try {
    final AppUser? user = ref.read(currentUserProvider);
    await storage.transaction((StorageExecutor tx) async {
      await ref
          .read(extendedServiceProvider)
          .postGoodsReceipt(
            tx,
            organization: org,
            supplierId: supplierId,
            warehouseId: warehouseId,
            productId: productId,
            quantity: quantity,
            unitCost: unitCost,
            date: date,
            notes: noteText,
            actorId: user?.id ?? '',
          );
    });
    if (!context.mounted) return;
    bumpDashboardData(ref);
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(s.saveSuccess)));
  } catch (error) {
    if (context.mounted) showFailure(context, error);
  }
}

Future<void> showFinancialTransferDialog(
  BuildContext context,
  WidgetRef ref,
) async {
  final AppStrings s = AppLocalizations.of(context);
  if (!ensurePermission(context, ref, Permissions.cashManage)) return;
  final Organization? org = await ref.read(activeOrganizationProvider.future);
  if (org == null || !context.mounted) return;
  final Storage storage = await ref.read(storageProvider.future);
  final List<Map<String, Object?>> accounts = await storage.query(
    'cash_accounts',
    where: 'organization_id = ? AND is_active = 1',
    whereArgs: <Object?>[org.id],
    orderBy: 'name ASC',
  );
  if (!context.mounted) return;
  if (accounts.length < 2) {
    showFailure(context, Exception(s.noCashAccount));
    return;
  }
  String fromId = accounts[0]['id'] as String;
  String toId = accounts[1]['id'] as String;
  DateTime date = DateTime.now();
  final TextEditingController amount = TextEditingController(text: '0.00');
  final TextEditingController description = TextEditingController();
  final bool? ok = await showDialog<bool>(
    context: context,
    builder: (BuildContext ctx) => StatefulBuilder(
      builder: (BuildContext ctx, StateSetter setDialogState) => AlertDialog(
        title: Text(s.transferBetweenAccounts),
        content: SizedBox(
          width: 460,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Text(s.transferHint, style: Theme.of(ctx).textTheme.bodySmall),
                const SizedBox(height: 10),
                _lookupDropdown(
                  label: s.fromAccount,
                  value: fromId,
                  rows: accounts,
                  onChanged: (String? v) =>
                      setDialogState(() => fromId = v ?? fromId),
                ),
                const SizedBox(height: 10),
                _lookupDropdown(
                  label: s.toAccount,
                  value: toId,
                  rows: accounts,
                  onChanged: (String? v) =>
                      setDialogState(() => toId = v ?? toId),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: amount,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: InputDecoration(
                    labelText: '${s.amount} (${org.functionalCurrency})',
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: description,
                  decoration: InputDecoration(labelText: s.description),
                ),
                const SizedBox(height: 10),
                _dateButton(
                  ctx,
                  date,
                  (DateTime picked) async =>
                      setDialogState(() => date = picked),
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
            child: Text(s.saveAndPost),
          ),
        ],
      ),
    ),
  );
  if (ok != true || !context.mounted) {
    amount.dispose();
    description.dispose();
    return;
  }
  final Money? money = Money.tryParse(
    amount.text.trim(),
    org.functionalCurrency,
  );
  final String desc = description.text.trim();
  amount.dispose();
  description.dispose();
  if (money == null || !money.isPositive || fromId == toId) {
    showFailure(
      context,
      Exception(fromId == toId ? s.sameAccountError : s.invalidAmount),
    );
    return;
  }
  try {
    final AppUser? user = ref.read(currentUserProvider);
    await storage.transaction((StorageExecutor tx) async {
      await ref
          .read(extendedServiceProvider)
          .postFinancialTransfer(
            tx,
            organization: org,
            fromCashAccountId: fromId,
            toCashAccountId: toId,
            amount: money,
            date: date,
            description: desc,
            actorId: user?.id ?? '',
          );
    });
    if (!context.mounted) return;
    bumpDashboardData(ref);
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(s.transferCompleted)));
  } catch (error) {
    if (context.mounted) showFailure(context, error);
  }
}

Future<void> showOpenPosSessionDialog(
  BuildContext context,
  WidgetRef ref,
) async {
  final AppStrings s = AppLocalizations.of(context);
  if (!ensurePermission(context, ref, Permissions.salesCreate)) return;
  final Organization? org = await ref.read(activeOrganizationProvider.future);
  if (org == null || !context.mounted) return;
  final Storage storage = await ref.read(storageProvider.future);
  final List<Map<String, Object?>> branches = await storage.query(
    'branches',
    where: 'organization_id = ? AND is_active = 1',
    whereArgs: <Object?>[org.id],
    orderBy: 'name ASC',
  );
  final AppUser? user = ref.read(currentUserProvider);
  final TextEditingController cashier = TextEditingController(
    text: user?.displayName ?? '',
  );
  final TextEditingController terminal = TextEditingController(text: 'POS-1');
  final TextEditingController opening = TextEditingController(text: '0.00');
  String? branchId = ref.read(dashboardFilterProvider).branchId;
  if (branchId != null &&
      !branches.any((Map<String, Object?> b) => b['id'] == branchId)) {
    branchId = null;
  }
  if (!context.mounted) return;
  final bool? ok = await showDialog<bool>(
    context: context,
    builder: (BuildContext ctx) => StatefulBuilder(
      builder: (BuildContext ctx, StateSetter setDialogState) => AlertDialog(
        title: Text(s.openSession),
        content: SizedBox(
          width: 440,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                TextField(
                  controller: cashier,
                  decoration: InputDecoration(labelText: s.cashierName),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: terminal,
                  decoration: InputDecoration(labelText: s.terminalName),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: opening,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: InputDecoration(
                    labelText:
                        '${s.openingBalance} (${org.functionalCurrency})',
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
                    ...branches.map(
                      (Map<String, Object?> b) => DropdownMenuItem<String?>(
                        value: b['id'] as String,
                        child: Text((b['name'] as String?) ?? ''),
                      ),
                    ),
                  ],
                  onChanged: (String? v) => setDialogState(() => branchId = v),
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
            child: Text(s.openSession),
          ),
        ],
      ),
    ),
  );
  if (ok != true || !context.mounted) {
    cashier.dispose();
    terminal.dispose();
    opening.dispose();
    return;
  }
  if (cashier.text.trim().isEmpty || terminal.text.trim().isEmpty) {
    cashier.dispose();
    terminal.dispose();
    opening.dispose();
    showFailure(context, Exception(s.requiredFields));
    return;
  }
  final Money balance =
      Money.tryParse(opening.text.trim(), org.functionalCurrency) ??
      Money.zero(org.functionalCurrency);
  final String cashierName = cashier.text.trim();
  final String terminalName = terminal.text.trim();
  cashier.dispose();
  terminal.dispose();
  opening.dispose();
  if (balance.isNegative) {
    showFailure(context, Exception(s.invalidAmount));
    return;
  }
  try {
    await storage.transaction((StorageExecutor tx) async {
      await ref
          .read(extendedServiceProvider)
          .openPosSession(
            tx,
            organization: org,
            cashierName: cashierName,
            terminalName: terminalName,
            openingBalance: balance,
            branchId: branchId,
            actorId: user?.id ?? '',
          );
    });
    if (!context.mounted) return;
    bumpDashboardData(ref);
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(s.sessionOpened)));
  } catch (error) {
    if (context.mounted) showFailure(context, error);
  }
}

Future<void> showClosePosSessionDialog(
  BuildContext context,
  WidgetRef ref,
  Map<String, Object?> session,
) async {
  final AppStrings s = AppLocalizations.of(context);
  if (!ensurePermission(context, ref, Permissions.salesCreate)) return;
  if ((session['status'] as String?) != 'open') {
    showFailure(context, Exception(s.sessionClosedHint));
    return;
  }
  final Organization? org = await ref.read(activeOrganizationProvider.future);
  if (org == null || !context.mounted) return;
  final TextEditingController counted = TextEditingController(
    text: (session['opening_balance'] as String?) ?? '0.00',
  );
  final TextEditingController notes = TextEditingController();
  final bool? ok = await showDialog<bool>(
    context: context,
    builder: (BuildContext ctx) => AlertDialog(
      title: Text(s.closeSession),
      content: SizedBox(
        width: 420,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Text(
                s.sessionClosedHint,
                style: Theme.of(ctx).textTheme.bodySmall,
              ),
              const SizedBox(height: 10),
              Text(
                s.cashExpectedNote,
                style: Theme.of(ctx).textTheme.bodySmall,
              ),
              const SizedBox(height: 10),
              TextField(
                controller: counted,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: InputDecoration(
                  labelText: '${s.countedCash} (${org.functionalCurrency})',
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: notes,
                decoration: InputDecoration(labelText: s.notes),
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
          child: Text(s.closeSession),
        ),
      ],
    ),
  );
  if (ok != true || !context.mounted) {
    counted.dispose();
    notes.dispose();
    return;
  }
  final Money cash =
      Money.tryParse(counted.text.trim(), org.functionalCurrency) ??
      Money.zero(org.functionalCurrency);
  final String noteText = notes.text.trim();
  counted.dispose();
  notes.dispose();
  if (cash.isNegative) {
    showFailure(context, Exception(s.invalidAmount));
    return;
  }
  try {
    final Storage storage = await ref.read(storageProvider.future);
    final AppUser? user = ref.read(currentUserProvider);
    final String locale =
        AppLocalizations.isArabic(Localizations.localeOf(context))
        ? 'ar'
        : 'en';
    late Map<String, Object?> closed;
    await storage.transaction((StorageExecutor tx) async {
      closed = await ref
          .read(extendedServiceProvider)
          .closePosSession(
            tx,
            organization: org,
            sessionId: session['id'] as String,
            countedCash: cash,
            notes: noteText,
            actorId: user?.id ?? '',
          );
    });
    if (!context.mounted) return;
    bumpDashboardData(ref);
    final Money expected =
        Money.tryParse(
          closed['expected_cash'] as String?,
          org.functionalCurrency,
        ) ??
        Money.zero(org.functionalCurrency);
    final Money countedMoney =
        Money.tryParse(
          closed['counted_cash'] as String?,
          org.functionalCurrency,
        ) ??
        Money.zero(org.functionalCurrency);
    final Money difference = countedMoney - expected;
    await showDialog<void>(
      context: context,
      builder: (BuildContext ctx) => AlertDialog(
        title: Text(s.sessionSummary),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Text('${s.expectedCash}: ${expected.format(locale: locale)}'),
            const SizedBox(height: 4),
            Text('${s.countedCash}: ${countedMoney.format(locale: locale)}'),
            const SizedBox(height: 4),
            Text('${s.differenceLabel}: ${difference.format(locale: locale)}'),
          ],
        ),
        actions: <Widget>[
          FilledButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(s.close),
          ),
        ],
      ),
    );
    if (context.mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(s.sessionClosed)));
    }
  } catch (error) {
    if (context.mounted) showFailure(context, error);
  }
}
