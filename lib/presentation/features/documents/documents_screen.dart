// ignore_for_file: deprecated_member_use
import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:muss/core/errors/failures.dart';
import 'package:muss/core/l10n/app_localizations.dart';
import 'package:muss/core/money/money.dart';
import 'package:muss/core/storage/storage.dart';
import 'package:muss/core/theme/app_theme.dart';
import 'package:muss/core/utils/id.dart';
import 'package:muss/domain/entities/commerce.dart';
import 'package:muss/domain/entities/organization.dart';
import 'package:muss/domain/services/document_service.dart';
import 'package:muss/presentation/providers/app_providers.dart';
import 'package:muss/presentation/widgets/ui_kit.dart';

DocumentKind _documentKindFor(String kind) => switch (kind) {
  'sales' => DocumentKind.salesInvoice,
  'sales_return' => DocumentKind.creditNote,
  'quotation' => DocumentKind.quotation,
  'sales_order' => DocumentKind.salesOrder,
  'purchase' => DocumentKind.purchaseBill,
  'purchase_return' => DocumentKind.debitNote,
  'purchase_order' => DocumentKind.purchaseOrder,
  _ => DocumentKind.salesInvoice,
};

String _kindForDocument(DocumentKind kind) => switch (kind) {
  DocumentKind.salesInvoice => 'sales',
  DocumentKind.creditNote => 'sales_return',
  DocumentKind.quotation => 'quotation',
  DocumentKind.salesOrder => 'sales_order',
  DocumentKind.purchaseBill => 'purchase',
  DocumentKind.debitNote => 'purchase_return',
  DocumentKind.purchaseOrder => 'purchase_order',
};

final _documentsProvider =
    FutureProvider.family<List<BusinessDocument>, String>((ref, kind) async {
      final Storage storage = await ref.watch(storageProvider.future);
      final Organization? org = await ref.watch(
        activeOrganizationProvider.future,
      );
      ref.watch(dataRevisionProvider);
      if (org == null) return const <BusinessDocument>[];
      return ref
          .watch(documentServiceProvider)
          .list(storage, org.id, kind: _documentKindFor(kind));
    });

final _contactNamesProvider = FutureProvider<Map<String, String>>((ref) async {
  final Storage storage = await ref.watch(storageProvider.future);
  final Organization? org = await ref.watch(activeOrganizationProvider.future);
  if (org == null) return const <String, String>{};
  final List<Map<String, Object?>> rows = await storage.query(
    'contacts',
    where: 'organization_id = ?',
    whereArgs: <Object?>[org.id],
  );
  return <String, String>{
    for (final Map<String, Object?> row in rows)
      row['id'] as String: row['name'] as String,
  };
});

/// Sales invoices and purchase bills backed by [DocumentService].
class DocumentsScreen extends ConsumerWidget {
  const DocumentsScreen({super.key, required this.kind});

  final String kind;

  DocumentKind get _docKind => _documentKindFor(kind);

  bool get _isSales => _docKind.isSales;

  bool get _isReturn =>
      _docKind == DocumentKind.creditNote ||
      _docKind == DocumentKind.debitNote;

  String _addLabel(AppStrings s) => switch (_docKind) {
    DocumentKind.salesInvoice => s.newSalesInvoice,
    DocumentKind.creditNote => s.salesReturns,
    DocumentKind.quotation => s.newQuotation,
    DocumentKind.salesOrder => s.quotations,
    DocumentKind.purchaseBill => s.newPurchaseInvoice,
    DocumentKind.debitNote => s.purchaseReturns,
    DocumentKind.purchaseOrder => s.purchaseOrders,
  };

  IconData get _kindIcon => switch (_docKind) {
    DocumentKind.quotation ||
    DocumentKind.salesOrder ||
    DocumentKind.purchaseOrder => Icons.request_quote_outlined,
    DocumentKind.creditNote ||
    DocumentKind.debitNote => Icons.keyboard_return_outlined,
    _ => _isSales
        ? Icons.receipt_long_outlined
        : Icons.shopping_cart_outlined,
  };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppStrings s = AppLocalizations.of(context);
    final String locale =
        AppLocalizations.isArabic(Localizations.localeOf(context))
        ? 'ar'
        : 'en';
    final AsyncValue<List<BusinessDocument>> docs = ref.watch(
      _documentsProvider(kind),
    );
    final AsyncValue<Map<String, String>> contactNames = ref.watch(
      _contactNamesProvider,
    );
    return AsyncView<List<BusinessDocument>>(
      value: docs,
      onRetry: () => ref.invalidate(_documentsProvider(kind)),
      builder: (BuildContext context, List<BusinessDocument> data) => Scaffold(
        floatingActionButton: FloatingActionButton.extended(
          onPressed: () => _createDocumentImpl(context, ref, isSales: _isSales),
          icon: const Icon(Icons.add),
          label: Text(_addLabel(s)),
        ),
        body: data.isEmpty
            ? EmptyState(
                title: s.noDataYet,
                message: s.noDataHint,
                icon: _kindIcon,
              )
            : ListView.separated(
                padding: const EdgeInsets.fromLTRB(18, 18, 18, 96),
                itemCount: data.length,
                separatorBuilder: (_, _) => const SizedBox(height: 12),
                itemBuilder: (BuildContext context, int index) {
                  final BusinessDocument doc = data[index];
                  return Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: <Widget>[
                          Row(
                            children: <Widget>[
                              Expanded(
                                child: Text(
                                  '${doc.number} · ${contactNames.value?[doc.contactId] ?? doc.contactId}',
                                  style: Theme.of(context).textTheme.titleMedium
                                      ?.copyWith(fontWeight: FontWeight.w700),
                                ),
                              ),
                              _StatusChip(
                                status: doc.status.name,
                                locale: locale,
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text(formatDate(doc.date, locale)),
                          const SizedBox(height: 10),
                          ...doc.lines.map(
                            (DocumentLine line) => Padding(
                              padding: const EdgeInsets.symmetric(vertical: 2),
                              child: Row(
                                children: <Widget>[
                                  Expanded(
                                    child: Text(
                                      '${line.quantity} × ${line.description}',
                                    ),
                                  ),
                                  Text(
                                    (line.lineTotal ??
                                            line.unitPrice *
                                                (Decimal.tryParse(
                                                      line.quantity,
                                                    ) ??
                                                    Decimal.zero))
                                        .format(locale: locale),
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
                                  '${s.total}: ${doc.total?.format(locale: locale) ?? ''}',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                              Expanded(
                                child: Text(
                                  '${s.outstanding}: ${doc.outstanding.format(locale: locale)}',
                                  textAlign: TextAlign.end,
                                ),
                              ),
                            ],
                          ),
                          if ((doc.kind == DocumentKind.salesInvoice ||
                                  doc.kind == DocumentKind.purchaseBill) &&
                              doc.outstanding.isPositive &&
                              doc.status != DocumentStatus.cancelled)
                            Align(
                              alignment: AlignmentDirectional.centerEnd,
                              child: TextButton.icon(
                                onPressed: () =>
                                    _recordPayment(context, ref, doc),
                                icon: const Icon(Icons.payments_outlined),
                                label: Text(
                                  doc.kind.isSales ? s.receipt : s.payment,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  );
                },
              ),
      ),
    );
  }

  static String _docTitle(AppStrings s, bool isSales) =>
      isSales ? s.invoice : s.bill;

  Future<void> _createDocumentImpl(
    BuildContext context,
    WidgetRef ref, {
    required bool isSales,
  }) async {
    final AppStrings s = AppLocalizations.of(context);
    final Organization? org = await ref.read(activeOrganizationProvider.future);
    if (org == null || !context.mounted) return;
    final Storage storage = await ref.read(storageProvider.future);
    final String contactKind = isSales
        ? ContactKind.customer.name
        : ContactKind.supplier.name;
    final List<Map<String, Object?>> contactRows = await storage.query(
      'contacts',
      where: 'organization_id = ? AND kind = ? AND is_active = 1',
      whereArgs: <Object?>[org.id, contactKind],
      orderBy: 'name ASC',
    );
    final List<Map<String, Object?>> productRows = await storage.query(
      'products',
      where: 'organization_id = ? AND is_active = 1',
      whereArgs: <Object?>[org.id],
      orderBy: 'name ASC',
    );
    final List<Map<String, Object?>> taxRows = await storage.query(
      'tax_rates',
      where: 'organization_id = ? AND is_active = 1',
      whereArgs: <Object?>[org.id],
      orderBy: 'rate ASC',
    );
    final List<Map<String, Object?>> warehouseRows = await storage.query(
      'warehouses',
      where: 'organization_id = ? AND is_active = 1',
      whereArgs: <Object?>[org.id],
    );
    if (!context.mounted) return;
    if (contactRows.isEmpty) {
      showFailure(context, s.noDataHint);
      return;
    }
    String? contactId = contactRows.first['id'] as String;
    String? warehouseId = warehouseRows.isEmpty
        ? null
        : warehouseRows.first['id'] as String;
    final List<_DocLineDraft> lineDrafts = <_DocLineDraft>[
      _DocLineDraft(products: productRows, taxes: taxRows),
    ];

    final bool ok =
        await showDialog<bool>(
          context: context,
          builder: (BuildContext ctx) => StatefulBuilder(
            builder: (BuildContext ctx, StateSetter setDialogState) => AlertDialog(
              title: Text(_docTitle(s, _isSales)),
              content: SizedBox(
                width: 760,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      DropdownButtonFormField<String>(
                        initialValue: contactId,
                        isExpanded: true,
                        decoration: InputDecoration(
                          labelText: isSales ? s.customer : s.supplier,
                        ),
                        items: contactRows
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
                      if (warehouseId != null) ...<Widget>[
                        const SizedBox(height: 10),
                        DropdownButtonFormField<String>(
                          initialValue: warehouseId,
                          isExpanded: true,
                          decoration: InputDecoration(labelText: s.warehouse),
                          items: warehouseRows
                              .map(
                                (Map<String, Object?> w) =>
                                    DropdownMenuItem<String>(
                                      value: w['id'] as String,
                                      child: Text(w['name'] as String),
                                    ),
                              )
                              .toList(),
                          onChanged: (String? v) =>
                              setDialogState(() => warehouseId = v),
                        ),
                      ],
                      const SizedBox(height: 14),
                      ...lineDrafts.asMap().entries.map(
                        (MapEntry<int, _DocLineDraft> entry) => Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: <Widget>[
                              Row(
                                children: <Widget>[
                                  Expanded(
                                    child: DropdownButtonFormField<String?>(
                                      initialValue: entry.value.productId,
                                      isExpanded: true,
                                      decoration: InputDecoration(
                                        labelText: s.product,
                                      ),
                                      items: <DropdownMenuItem<String?>>[
                                        const DropdownMenuItem<String?>(
                                          value: null,
                                          child: Text('—'),
                                        ),
                                        ...productRows.map(
                                          (Map<String, Object?> p) =>
                                              DropdownMenuItem<String?>(
                                                value: p['id'] as String,
                                                child: Text(
                                                  '${p['sku']} · ${p['name']}',
                                                ),
                                              ),
                                        ),
                                      ],
                                      onChanged: (String? v) => setDialogState(() {
                                        entry.value.productId = v;
                                        if (v != null) {
                                          for (final Map<String, Object?> p
                                              in productRows) {
                                            if (p['id'] == v) {
                                              entry.value.description.text =
                                                  p['name'] as String;
                                              final String? price =
                                                  (isSales
                                                          ? p['sale_price']
                                                          : p['purchase_price'])
                                                      as String?;
                                              if (price != null) {
                                                entry.value.unitPrice.text =
                                                    price;
                                              }
                                              entry.value.taxRateId =
                                                  p['tax_rate_id'] as String?;
                                            }
                                          }
                                        }
                                      }),
                                    ),
                                  ),
                                  IconButton(
                                    icon: const Icon(
                                      Icons.remove_circle_outline,
                                    ),
                                    onPressed: lineDrafts.length == 1
                                        ? null
                                        : () => setDialogState(
                                            () =>
                                                lineDrafts.removeAt(entry.key),
                                          ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              TextField(
                                controller: entry.value.description,
                                decoration: InputDecoration(
                                  labelText: s.description,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Row(
                                children: <Widget>[
                                  SizedBox(
                                    width: 92,
                                    child: TextField(
                                      controller: entry.value.quantity,
                                      decoration: InputDecoration(
                                        labelText: s.quantity,
                                      ),
                                      keyboardType: TextInputType.number,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: TextField(
                                      controller: entry.value.unitPrice,
                                      decoration: InputDecoration(
                                        labelText: s.unitPrice,
                                      ),
                                      keyboardType: TextInputType.number,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  SizedBox(
                                    width: 92,
                                    child: TextField(
                                      controller: entry.value.discount,
                                      decoration: const InputDecoration(
                                        labelText: '%',
                                      ),
                                      keyboardType: TextInputType.number,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              DropdownButtonFormField<String?>(
                                initialValue: entry.value.taxRateId,
                                isExpanded: true,
                                decoration: InputDecoration(
                                  labelText: s.taxRate,
                                ),
                                items: <DropdownMenuItem<String?>>[
                                  const DropdownMenuItem<String?>(
                                    value: null,
                                    child: Text('—'),
                                  ),
                                  ...taxRows.map(
                                    (Map<String, Object?> t) =>
                                        DropdownMenuItem<String?>(
                                          value: t['id'] as String,
                                          child: Text(
                                            '${t['name']} (${t['rate']}%)',
                                          ),
                                        ),
                                  ),
                                ],
                                onChanged: (String? v) => setDialogState(
                                  () => entry.value.taxRateId = v,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      TextButton.icon(
                        onPressed: () => setDialogState(
                          () => lineDrafts.add(
                            _DocLineDraft(
                              products: productRows,
                              taxes: taxRows,
                            ),
                          ),
                        ),
                        icon: const Icon(Icons.add),
                        label: Text(s.addLine),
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
        ) ??
        false;
    if (!ok || !context.mounted || contactId == null) return;
    final String currency = org.functionalCurrency;
    final List<DocumentLineInput> lines = <DocumentLineInput>[];
    for (final _DocLineDraft draft in lineDrafts) {
      final Money price =
          Money.tryParse(draft.unitPrice.text.trim(), currency) ??
          Money.zero(currency);
      lines.add(
        DocumentLineInput(
          productId: draft.productId,
          description: draft.description.text.trim().isEmpty
              ? s.product
              : draft.description.text.trim(),
          quantity: draft.quantity.text.trim().isEmpty
              ? '1'
              : draft.quantity.text.trim(),
          unitPrice: price,
          discountPercent: draft.discount.text.trim().isEmpty
              ? '0'
              : draft.discount.text.trim(),
          taxRateId: draft.taxRateId,
        ),
      );
    }
    try {
      final AppUser? user = ref.read(currentUserProvider);
      final String permission = _isSales
          ? Permissions.salesCreate
          : Permissions.purchaseCreate;
      if (user != null && !user.has(permission)) {
        throw PermissionFailure(s.noPermission);
      }
      await storage.transaction((StorageExecutor tx) async {
        await ref
            .read(documentServiceProvider)
            .create(
              tx,
              DocumentInput(
                organizationId: org.id,
                kind: kind == 'sales'
                    ? DocumentKind.salesInvoice
                    : kind == 'purchase'
                    ? DocumentKind.purchaseBill
                    : _docKind,
                contactId: contactId!,
                date: DateTime.now(),
                lines: lines,
                warehouseId: warehouseId,
                currency: currency,
                createdBy: user?.id ?? '',
                idempotencyKey: const IdGenerator().newId(),
              ),
            );
      });
      if (context.mounted) {
        ref.read(dataRevisionProvider.notifier).bump();
        ref.invalidate(_documentsProvider);
      }
    } catch (error) {
      if (context.mounted) showFailure(context, error);
    }
  }

  static Future<void> _recordPayment(
    BuildContext context,
    WidgetRef ref,
    BusinessDocument doc,
  ) async {
    final AppStrings s = AppLocalizations.of(context);
    final Organization? org = await ref.read(activeOrganizationProvider.future);
    if (org == null || !context.mounted) return;
    final Storage storage = await ref.read(storageProvider.future);
    final List<Map<String, Object?>> cashRows = await storage.query(
      'cash_accounts',
      where: 'organization_id = ? AND is_active = 1',
      whereArgs: <Object?>[org.id],
    );
    if (!context.mounted) return;
    if (cashRows.isEmpty) {
      showFailure(context, s.noDataHint);
      return;
    }
    String? cashId = cashRows.first['id'] as String;
    final TextEditingController amount = TextEditingController(
      text: doc.outstanding.amount.toStringAsFixed(2),
    );
    final bool ok =
        await showDialog<bool>(
          context: context,
          builder: (BuildContext ctx) => AlertDialog(
            title: Text(doc.kind.isSales ? s.receipt : s.payment),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                TextField(
                  controller: amount,
                  decoration: InputDecoration(labelText: s.amount),
                  keyboardType: TextInputType.number,
                  autofocus: true,
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: cashId,
                  isExpanded: true,
                  decoration: InputDecoration(labelText: s.cash),
                  items: cashRows
                      .map(
                        (Map<String, Object?> c) => DropdownMenuItem<String>(
                          value: c['id'] as String,
                          child: Text(c['name'] as String),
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
                child: Text(s.save),
              ),
            ],
          ),
        ) ??
        false;
    if (!ok || !context.mounted || cashId == null) return;
    try {
      final AppUser? user = ref.read(currentUserProvider);
      await storage.transaction((StorageExecutor tx) async {
        await ref
            .read(paymentServiceProvider)
            .record(
              tx,
              organizationId: org.id,
              kind: doc.kind.isSales
                  ? PaymentKind.receipt
                  : PaymentKind.payment,
              contactId: doc.contactId,
              date: DateTime.now(),
              amount: Money.parse(amount.text.trim(), doc.currency),
              cashAccountId: cashId!,
              documentId: doc.id,
              currency: doc.currency,
              idempotencyKey: const IdGenerator().newId(),
              createdBy: user?.id ?? '',
            );
      });
      if (context.mounted) {
        ref.read(dataRevisionProvider.notifier).bump();
        ref.invalidate(_documentsProvider(_kindForDocument(doc.kind)));
      }
    } catch (error) {
      if (context.mounted) showFailure(context, error);
    }
  }
}

class _DocLineDraft {
  _DocLineDraft({required this.products, required this.taxes});

  final List<Map<String, Object?>> products;
  final List<Map<String, Object?>> taxes;
  String? productId;
  String? taxRateId;
  final TextEditingController description = TextEditingController();
  final TextEditingController quantity = TextEditingController(text: '1');
  final TextEditingController unitPrice = TextEditingController(text: '0.00');
  final TextEditingController discount = TextEditingController(text: '0');
}

class _StatusChip extends StatelessWidget {
  const _StatusChip({required this.status, required this.locale});

  final String status;
  final String locale;

  @override
  Widget build(BuildContext context) {
    final Color color = switch (status) {
      'paid' || 'confirmed' => AppColors.success,
      'cancelled' => AppColors.danger,
      _ => AppColors.amber,
    };
    final String label = switch (status) {
      'paid' => locale == 'ar' ? 'مدفوع' : 'Paid',
      'confirmed' => locale == 'ar' ? 'مؤكد' : 'Confirmed',
      'cancelled' => locale == 'ar' ? 'ملغي' : 'Cancelled',
      _ => locale == 'ar' ? 'مسودة' : 'Draft',
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontWeight: FontWeight.w700,
          fontSize: 12,
        ),
      ),
    );
  }
}
