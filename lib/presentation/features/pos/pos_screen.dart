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
import 'package:muss/domain/services/document_service.dart';
import 'package:muss/presentation/features/dashboard/dashboard_workflows.dart';
import 'package:muss/presentation/features/workflows/workflow_dialogs.dart';
import 'package:muss/presentation/providers/app_providers.dart';
import 'package:muss/presentation/widgets/ui_kit.dart';

class PosData {
  const PosData({
    required this.customers,
    required this.products,
    required this.warehouses,
    required this.currency,
    this.sessions = const <Map<String, Object?>>[],
  });

  final List<Contact> customers;
  final List<Product> products;
  final List<Map<String, Object?>> warehouses;
  final List<Map<String, Object?>> sessions;
  final String currency;
}

final posDataProvider = FutureProvider<PosData>((ref) async {
  final Storage storage = await ref.watch(storageProvider.future);
  final Organization? org = await ref.watch(activeOrganizationProvider.future);
  ref.watch(dataRevisionProvider);
  if (org == null) {
    return const PosData(
      customers: <Contact>[],
      products: <Product>[],
      warehouses: <Map<String, Object?>>[],
      currency: 'YER',
    );
  }
  final List<Map<String, Object?>> customerRows = await storage.query(
    'contacts',
    where: 'organization_id = ? AND kind = ? AND is_active = 1',
    whereArgs: <Object?>[org.id, ContactKind.customer.name],
    orderBy: 'name ASC',
  );
  final List<Map<String, Object?>> productRows = await storage.query(
    'products',
    where: 'organization_id = ? AND is_active = 1',
    whereArgs: <Object?>[org.id],
    orderBy: 'name ASC',
  );
  final List<Map<String, Object?>> warehouseRows = await storage.query(
    'warehouses',
    where: 'organization_id = ? AND is_active = 1',
    whereArgs: <Object?>[org.id],
    orderBy: 'name ASC',
  );
  final List<Map<String, Object?>> sessionRows = await storage.query(
    'pos_sessions',
    where: "organization_id = ? AND status = 'open'",
    whereArgs: <Object?>[org.id],
    orderBy: 'opened_at DESC',
  );
  return PosData(
    customers: customerRows.map(Contact.fromMap).toList(growable: false),
    products: productRows.map(Product.fromMap).toList(growable: false),
    warehouses: warehouseRows,
    sessions: sessionRows,
    currency: org.functionalCurrency,
  );
});

class _PosCartLine {
  _PosCartLine({required this.product});

  final Product product;
  int quantity = 1;
}

class PosScreen extends ConsumerStatefulWidget {
  const PosScreen({super.key});

  @override
  ConsumerState<PosScreen> createState() => _PosScreenState();
}

class _PosScreenState extends ConsumerState<PosScreen> {
  final List<_PosCartLine> _cart = <_PosCartLine>[];
  String? _customerId;
  String? _warehouseId;
  String? _sessionId;
  bool _busy = false;

  void _addToCart(Product product) {
    setState(() {
      for (final _PosCartLine line in _cart) {
        if (line.product.id == product.id) {
          line.quantity++;
          return;
        }
      }
      _cart.add(_PosCartLine(product: product));
    });
  }

  void _decrement(_PosCartLine line) {
    setState(() {
      if (line.quantity <= 1) {
        _cart.remove(line);
      } else {
        line.quantity--;
      }
    });
  }

  Money _subtotal(String currency) {
    Money total = Money.zero(currency);
    for (final _PosCartLine line in _cart) {
      final Money price = line.product.salePrice ?? Money.zero(currency);
      total += price * Decimal.fromInt(line.quantity);
    }
    return total;
  }

  Future<void> _checkout(PosData data) async {
    final AppStrings s = AppLocalizations.of(context);
    if (!ensurePermission(context, ref, Permissions.salesCreate)) return;
    if (_cart.isEmpty) {
      showFailure(context, Exception(s.emptyCart));
      return;
    }
    final String? customerId =
        _customerId ??
        (data.customers.isEmpty ? null : data.customers.first.id);
    if (customerId == null) {
      showFailure(context, Exception(s.noCustomersHint));
      return;
    }
    final String? sessionId =
        _sessionId ??
        (data.sessions.isEmpty
            ? null
            : data.sessions.first['id'] as String?);
    if (sessionId == null) {
      showFailure(context, Exception(s.sessionRequired));
      return;
    }
    final Organization? org = await ref.read(activeOrganizationProvider.future);
    if (org == null || !mounted) return;
    final String? warehouseId =
        _warehouseId ??
        (data.warehouses.isEmpty
            ? null
            : data.warehouses.first['id'] as String?);
    setState(() => _busy = true);
    try {
      final Storage storage = await ref.read(storageProvider.future);
      final AppUser? user = ref.read(currentUserProvider);
      String? branchId = ref.read(dashboardFilterProvider).branchId;
      if (branchId == null) {
        final List<Map<String, Object?>> branchRows = await storage.query(
          'branches',
          where: 'organization_id = ? AND is_active = 1',
          whereArgs: <Object?>[org.id],
          orderBy: 'name ASC',
          limit: 1,
        );
        if (branchRows.isNotEmpty) {
          branchId = branchRows.first['id'] as String?;
        }
      }
      final String idempotencyKey = const IdGenerator().newId();
      await storage.transaction((StorageExecutor tx) async {
        await ref
            .read(documentServiceProvider)
            .create(
              tx,
              DocumentInput(
                organizationId: org.id,
                kind: DocumentKind.salesInvoice,
                contactId: customerId,
                date: DateTime.now(),
                branchId: branchId,
                warehouseId: warehouseId,
                lines: _cart
                    .map(
                      (_PosCartLine line) => DocumentLineInput(
                        productId: line.product.id,
                        description: line.product.name,
                        quantity: line.quantity.toString(),
                        unitPrice:
                            line.product.salePrice ??
                            Money.zero(org.functionalCurrency),
                        taxRateId: line.product.taxRateId,
                      ),
                    )
                    .toList(growable: false),
                currency: org.functionalCurrency,
                createdBy: user?.id ?? '',
                posSessionId: sessionId,
                idempotencyKey: idempotencyKey,
              ),
            );
      });
      if (!mounted) return;
      setState(() {
        _cart.clear();
        _busy = false;
      });
      bumpDashboardData(ref);
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(s.saveSuccess)));
    } catch (error) {
      if (!mounted) return;
      setState(() => _busy = false);
      showFailure(context, error);
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppStrings s = AppLocalizations.of(context);
    final String locale =
        AppLocalizations.isArabic(Localizations.localeOf(context))
        ? 'ar'
        : 'en';
    final AsyncValue<PosData> asyncData = ref.watch(posDataProvider);
    return AsyncView<PosData>(
      value: asyncData,
      onRetry: () => ref.invalidate(posDataProvider),
      builder: (BuildContext context, PosData data) {
        final String? customerId =
            _customerId ??
            (data.customers.isEmpty ? null : data.customers.first.id);
        final String? warehouseId =
            _warehouseId ??
            (data.warehouses.isEmpty
                ? null
                : data.warehouses.first['id'] as String);
        final Money subtotal = _subtotal(data.currency);
        final String? sessionId =
            _sessionId ??
            (data.sessions.isEmpty
                ? null
                : data.sessions.first['id'] as String?);
        return LayoutBuilder(
          builder: (BuildContext context, BoxConstraints constraints) {
            final bool wide = constraints.maxWidth >= 900;
            final Widget products = SectionCard(
              title: s.product,
              subtitle: s.selectProduct,
              child: data.products.isEmpty
                  ? EmptyState(title: s.noDataYet, message: s.noDataHint)
                  : Wrap(
                      spacing: 10,
                      runSpacing: 10,
                      children: data.products
                          .map(
                            (Product product) => SizedBox(
                              width: 185,
                              child: Card(
                                clipBehavior: Clip.antiAlias,
                                margin: EdgeInsets.zero,
                                child: InkWell(
                                  onTap: () => _addToCart(product),
                                  child: Padding(
                                    padding: const EdgeInsets.all(12),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: <Widget>[
                                        Icon(
                                          product.trackInventory
                                              ? Icons.inventory_2_outlined
                                              : Icons.design_services_outlined,
                                          color: Theme.of(context)
                                              .colorScheme
                                              .primary,
                                        ),
                                        const SizedBox(height: 8),
                                        Text(
                                          product.name,
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          product.salePrice == null
                                              ? product.sku
                                              : product.salePrice!.format(
                                                  locale: locale,
                                                ),
                                          style: Theme.of(context)
                                              .textTheme
                                              .bodySmall,
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          )
                          .toList(),
                    ),
            );
            final Widget cart = SectionCard(
              title: s.cart,
              trailing: Text('${_cart.length}'),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  if (data.sessions.isEmpty)
                    OutlinedButton.icon(
                      onPressed: () =>
                          showOpenPosSessionDialog(context, ref),
                      icon: const Icon(Icons.lock_open_outlined),
                      label: Text(s.openSession),
                    )
                  else ...<Widget>[
                    Row(
                      children: <Widget>[
                        Expanded(
                          child: DropdownButtonFormField<String>(
                            initialValue: sessionId,
                            isExpanded: true,
                            decoration: InputDecoration(
                              labelText: s.salesSessions,
                            ),
                            items: data.sessions
                                .map(
                                  (Map<String, Object?> session) =>
                                      DropdownMenuItem<String>(
                                        value: session['id'] as String,
                                        child: Text(
                                          '${(session['cashier_name'] as String?) ?? ''} · ${(session['terminal_name'] as String?) ?? ''}',
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                )
                                .toList(),
                            onChanged: (String? value) =>
                                setState(() => _sessionId = value),
                          ),
                        ),
                        IconButton(
                          tooltip: s.closeSession,
                          icon: const Icon(Icons.lock_outline),
                          onPressed: () {
                            final Map<String, Object?>? selected =
                                data.sessions
                                    .where(
                                      (Map<String, Object?> item) =>
                                          item['id'] == sessionId,
                                    )
                                    .cast<Map<String, Object?>?>()
                                    .firstWhere(
                                      (Map<String, Object?>? item) =>
                                          item != null,
                                      orElse: () => null,
                                    );
                            if (selected != null) {
                              showClosePosSessionDialog(
                                context,
                                ref,
                                selected,
                              );
                            }
                          },
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      s.cashExpectedNote,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                  const SizedBox(height: 10),
                  DropdownButtonFormField<String>(
                    initialValue: customerId,
                    isExpanded: true,
                    decoration: InputDecoration(labelText: s.customer),
                    items: data.customers
                        .map(
                          (Contact c) => DropdownMenuItem<String>(
                            value: c.id,
                            child: Text(
                              c.name,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        )
                        .toList(),
                    onChanged: (String? value) =>
                        setState(() => _customerId = value),
                  ),
                  if (data.warehouses.isNotEmpty) ...<Widget>[
                    const SizedBox(height: 10),
                    DropdownButtonFormField<String>(
                      initialValue: warehouseId,
                      isExpanded: true,
                      decoration: InputDecoration(labelText: s.warehouse),
                      items: data.warehouses
                          .map(
                            (Map<String, Object?> w) =>
                                DropdownMenuItem<String>(
                                  value: w['id'] as String,
                                  child: Text(
                                    (w['name'] as String?) ?? '',
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                          )
                          .toList(),
                      onChanged: (String? value) =>
                          setState(() => _warehouseId = value),
                    ),
                  ],
                  const SizedBox(height: 12),
                  if (_cart.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 22),
                      child: Text(
                        s.emptyCart,
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    )
                  else
                    ..._cart.map(
                      (_PosCartLine line) => ListTile(
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        title: Text(
                          line.product.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        subtitle: Text(
                          (line.product.salePrice ?? Money.zero(data.currency))
                              .format(locale: locale),
                        ),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: <Widget>[
                            IconButton(
                              tooltip: s.remove,
                              icon: const Icon(
                                Icons.remove_circle_outline,
                                size: 20,
                              ),
                              onPressed: () => _decrement(line),
                            ),
                            Text('${line.quantity}'),
                            IconButton(
                              tooltip: s.add,
                              icon: const Icon(
                                Icons.add_circle_outline,
                                size: 20,
                              ),
                              onPressed: () => _addToCart(line.product),
                            ),
                          ],
                        ),
                      ),
                    ),
                  const Divider(),
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: Text(
                          s.totalAmount,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                      Text(
                        subtotal.format(locale: locale),
                        style: const TextStyle(fontWeight: FontWeight.w800),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  if (data.sessions.isEmpty)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Text(
                        s.sessionRequired,
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.error,
                        ),
                      ),
                    ),
                  FilledButton.icon(
                    onPressed: _busy || _cart.isEmpty || sessionId == null
                        ? null
                        : () => _checkout(data),
                    icon: const Icon(Icons.point_of_sale_outlined),
                    label: Text(s.checkout),
                  ),
                ],
              ),
            );
            return ListView(
              padding: const EdgeInsets.all(18),
              children: <Widget>[
                Text(
                  s.pointOfSale,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 4),
                Text(
                  s.posSubtitle,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: 14),
                if (wide)
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Expanded(flex: 3, child: products),
                      const SizedBox(width: 14),
                      Expanded(flex: 2, child: cart),
                    ],
                  )
                else ...<Widget>[cart, const SizedBox(height: 14), products],
              ],
            );
          },
        );
      },
    );
  }
}
