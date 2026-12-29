// ignore_for_file: deprecated_member_use
import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:muss/core/errors/failures.dart';
import 'package:muss/core/l10n/app_localizations.dart';
import 'package:muss/core/money/money.dart';
import 'package:muss/core/storage/storage.dart';
import 'package:muss/core/utils/id.dart';
import 'package:muss/domain/entities/accounting.dart';
import 'package:muss/domain/entities/commerce.dart';
import 'package:muss/domain/entities/organization.dart';
import 'package:muss/presentation/providers/app_providers.dart';
import 'package:muss/presentation/widgets/ui_kit.dart';

const IdGenerator workflowIds = IdGenerator();

bool ensurePermission(
  BuildContext context,
  WidgetRef ref,
  String permission,
) {
  final AppUser? user = ref.read(currentUserProvider);
  if (user != null && !user.has(permission)) {
    showFailure(context, PermissionFailure(AppLocalizations.of(context).noPermission));
    return false;
  }
  return true;
}

void bumpDashboardData(WidgetRef ref) {
  ref.read(dataRevisionProvider.notifier).bump();
}

void _showSaved(BuildContext context, String message) {
  if (!context.mounted) return;
  ScaffoldMessenger.of(
    context,
  ).showSnackBar(SnackBar(content: Text(message)));
}

Future<void> showNewDocumentWorkflow(
  BuildContext context,
  WidgetRef ref, {
  required bool isSales,
  DocumentKind? kind,
}) async {
  final AppStrings s = AppLocalizations.of(context);
  final DocumentKind documentKind =
      kind ?? (isSales ? DocumentKind.salesInvoice : DocumentKind.purchaseBill);
  final bool quotation = documentKind == DocumentKind.quotation;
  final bool customerDocument = isSales || quotation;
  if (!ensurePermission(
    context,
    ref,
    customerDocument ? Permissions.salesCreate : Permissions.purchaseCreate,
  )) {
    return;
  }
  final Organization? org = await ref.read(activeOrganizationProvider.future);
  if (org == null || !context.mounted) return;
  final Storage storage = await ref.read(storageProvider.future);
  final String contactKind = customerDocument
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
    orderBy: 'name ASC',
  );
  final List<Map<String, Object?>> branchRows = await storage.query(
    'branches',
    where: 'organization_id = ? AND is_active = 1',
    whereArgs: <Object?>[org.id],
    orderBy: 'name ASC',
  );
  if (!context.mounted) return;
  if (contactRows.isEmpty) {
    showFailure(
      context,
      customerDocument
          ? Exception(s.noCustomersHint)
          : Exception(s.noSuppliersHint),
    );
    return;
  }
  String? contactId = contactRows.first['id'] as String;
  String? warehouseId = warehouseRows.isEmpty
      ? null
      : warehouseRows.first['id'] as String;
  String? branchId = branchRows.isEmpty
      ? null
      : (ref.read(dashboardFilterProvider).branchId ?? branchRows.first['id'] as String);
  if (branchId != null && !branchRows.any((Map<String, Object?> b) => b['id'] == branchId)) {
    branchId = null;
  }
  final List<_DocumentLineDraft> lineDrafts = <_DocumentLineDraft>[
    _DocumentLineDraft(),
  ];
  final Currency currency = Currency.of(org.functionalCurrency);
  final String currencyCode = currency.code;

  final bool? ok = await showDialog<bool>(
    context: context,
    builder: (BuildContext ctx) => StatefulBuilder(
      builder: (BuildContext ctx, StateSetter setDialogState) => AlertDialog(
        title: Text(
          quotation
              ? s.newQuotation
              : isSales
              ? s.newSalesInvoice
              : s.newPurchaseInvoice,
        ),
        content: SizedBox(
          width: 720,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                DropdownButtonFormField<String>(
                  initialValue: contactId,
                  isExpanded: true,
                  decoration: InputDecoration(
                    labelText: customerDocument ? s.customer : s.supplier,
                  ),
                  items: contactRows
                      .map(
                        (Map<String, Object?> c) => DropdownMenuItem<String>(
                          value: c['id'] as String,
                          child: Text((c['name'] as String?) ?? ''),
                        ),
                      )
                      .toList(),
                  onChanged: (String? v) =>
                      setDialogState(() => contactId = v),
                ),
                const SizedBox(height: 10),
                Row(
                  children: <Widget>[
                    if (warehouseId != null)
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          initialValue: warehouseId,
                          isExpanded: true,
                          decoration: InputDecoration(
                            labelText: s.warehouse,
                          ),
                          items: warehouseRows
                              .map(
                                (Map<String, Object?> w) =>
                                    DropdownMenuItem<String>(
                                      value: w['id'] as String,
                                      child: Text((w['name'] as String?) ?? ''),
                                    ),
                              )
                              .toList(),
                          onChanged: (String? v) =>
                              setDialogState(() => warehouseId = v),
                        ),
                      ),
                    if (warehouseId != null && branchRows.isNotEmpty)
                      const SizedBox(width: 10),
                    if (branchRows.isNotEmpty)
                      Expanded(
                        child: DropdownButtonFormField<String?>(
                          initialValue: branchId,
                          isExpanded: true,
                          decoration: InputDecoration(
                            labelText: s.selectedBranch,
                          ),
                          items: <DropdownMenuItem<String?>>[
                            DropdownMenuItem<String?>(
                              value: null,
                              child: Text(s.allBranches),
                            ),
                            ...branchRows.map(
                              (Map<String, Object?> b) =>
                                  DropdownMenuItem<String?>(
                                    value: b['id'] as String,
                                    child: Text(
                                      (b['name'] as String?) ?? '',
                                    ),
                                  ),
                            ),
                          ],
                          onChanged: (String? v) =>
                              setDialogState(() => branchId = v),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 14),
                ...lineDrafts.asMap().entries.map(
                  (MapEntry<int, _DocumentLineDraft> entry) => Padding(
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
                                  if (v == null) return;
                                  for (final Map<String, Object?> p
                                      in productRows) {
                                    if (p['id'] != v) continue;
                                    entry.value.description.text =
                                        (p['name'] as String?) ?? '';
                                    final String? price =
                                        (customerDocument
                                                ? p['sale_price']
                                                : p['purchase_price'])
                                            as String?;
                                    if (price != null && price.isNotEmpty) {
                                      entry.value.unitPrice.text = price;
                                    }
                                    entry.value.taxRateId =
                                        p['tax_rate_id'] as String?;
                                  }
                                }),
                              ),
                            ),
                            IconButton(
                              tooltip: s.remove,
                              icon: const Icon(Icons.remove_circle_outline),
                              onPressed: lineDrafts.length == 1
                                  ? null
                                  : () => setDialogState(
                                      () => lineDrafts.removeAt(entry.key),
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
                              width: 90,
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
                              width: 86,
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
                          decoration: InputDecoration(labelText: s.taxRate),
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
                          onChanged: (String? v) =>
                              setDialogState(() => entry.value.taxRateId = v),
                        ),
                      ],
                    ),
                  ),
                ),
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: TextButton.icon(
                    onPressed: () => setDialogState(
                      () => lineDrafts.add(
                        _DocumentLineDraft(),
                      ),
                    ),
                    icon: const Icon(Icons.add),
                    label: Text(s.addLine),
                  ),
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
  if (ok != true || !context.mounted || contactId == null) return;
  final String selectedContactId = contactId;
  final List<DocumentLineInput> lines = <DocumentLineInput>[];
  for (final _DocumentLineDraft draft in lineDrafts) {
    final Money price =
        Money.tryParse(draft.unitPrice.text.trim(), currencyCode) ??
        Money.zero(currencyCode);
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
  int paymentTermsDays = 0;
  for (final Map<String, Object?> row in contactRows) {
    if (row['id'] == selectedContactId) {
      paymentTermsDays = (row['payment_terms_days'] as int?) ?? 0;
    }
  }
  try {
    final AppUser? user = ref.read(currentUserProvider);
    final DateTime now = DateTime.now();
    await storage.transaction((StorageExecutor tx) async {
      await ref
          .read(documentServiceProvider)
          .create(
            tx,
            DocumentInput(
              organizationId: org.id,
              kind: documentKind,
              contactId: selectedContactId,
              date: now,
              dueDate: paymentTermsDays > 0
                  ? now.add(Duration(days: paymentTermsDays))
                  : null,
              branchId: branchId,
              lines: lines,
              warehouseId: warehouseId,
              currency: currencyCode,
              createdBy: user?.id ?? '',
              idempotencyKey: workflowIds.newId(),
            ),
          );
    });
    if (!context.mounted) return;
    bumpDashboardData(ref);
    _showSaved(context, s.saveSuccess);
  } catch (error) {
    if (context.mounted) showFailure(context, error);
  }
}

Future<void> showQuotationWorkflow(
  BuildContext context,
  WidgetRef ref,
) => showNewDocumentWorkflow(
  context,
  ref,
  isSales: true,
  kind: DocumentKind.quotation,
);

class _DocumentLineDraft {
  String? productId;
  String? taxRateId;
  final TextEditingController description = TextEditingController();
  final TextEditingController quantity = TextEditingController(text: '1');
  final TextEditingController unitPrice = TextEditingController(text: '0.00');
  final TextEditingController discount = TextEditingController(text: '0');
}

Future<void> showNewContactWorkflow(
  BuildContext context,
  WidgetRef ref, {
  ContactKind? initialKind,
  bool lockKind = false,
}) async {
  final AppStrings s = AppLocalizations.of(context);
  final ContactKind kind = initialKind ?? ContactKind.customer;
  if (!ensurePermission(
    context,
    ref,
    kind == ContactKind.customer
        ? Permissions.salesCreate
        : Permissions.purchaseCreate,
  )) {
    return;
  }
  final Organization? org = await ref.read(activeOrganizationProvider.future);
  if (org == null || !context.mounted) return;
  ContactKind selectedKind = kind;
  final TextEditingController name = TextEditingController();
  final TextEditingController code = TextEditingController();
  final TextEditingController phone = TextEditingController();
  final TextEditingController email = TextEditingController();
  final TextEditingController terms = TextEditingController(text: '0');
  final bool? ok = await showDialog<bool>(
    context: context,
    builder: (BuildContext ctx) => StatefulBuilder(
      builder: (BuildContext ctx, StateSetter setDialogState) => AlertDialog(
        title: Text(
          lockKind
              ? (kind == ContactKind.customer ? s.newCustomer : s.newSupplier)
              : s.contacts,
        ),
        content: SizedBox(
          width: 440,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                if (!lockKind) ...<Widget>[
                  SegmentedButton<ContactKind>(
                    segments: <ButtonSegment<ContactKind>>[
                      ButtonSegment<ContactKind>(
                        value: ContactKind.customer,
                        label: Text(s.customer),
                      ),
                      ButtonSegment<ContactKind>(
                        value: ContactKind.supplier,
                        label: Text(s.supplier),
                      ),
                    ],
                    selected: <ContactKind>{selectedKind},
                    onSelectionChanged: (Set<ContactKind> value) =>
                        setDialogState(() => selectedKind = value.first),
                  ),
                  const SizedBox(height: 12),
                ],
                TextField(
                  controller: name,
                  decoration: InputDecoration(labelText: s.name),
                  autofocus: true,
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: code,
                  decoration: InputDecoration(labelText: s.code),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: phone,
                  decoration: InputDecoration(labelText: s.phone),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: email,
                  decoration: InputDecoration(labelText: s.email),
                  keyboardType: TextInputType.emailAddress,
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: terms,
                  decoration: InputDecoration(labelText: s.paymentTermsDays),
                  keyboardType: TextInputType.number,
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
  if (name.text.trim().isEmpty) {
    showFailure(context, Exception(s.requiredField));
    return;
  }
  try {
    final Storage storage = await ref.read(storageProvider.future);
    final Contact contact = Contact(
      id: workflowIds.newId(),
      organizationId: org.id,
      kind: lockKind ? kind : selectedKind,
      name: name.text.trim(),
      code: code.text.trim(),
      phone: phone.text.trim(),
      email: email.text.trim(),
      currency: org.functionalCurrency,
      paymentTermsDays: int.tryParse(terms.text.trim()) ?? 0,
    );
    await storage.transaction((StorageExecutor tx) async {
      await tx.insert('contacts', contact.toMap());
    });
    if (!context.mounted) return;
    bumpDashboardData(ref);
    _showSaved(context, s.saveSuccess);
  } catch (error) {
    if (context.mounted) showFailure(context, error);
  }
}

Future<void> showPaymentWorkflow(
  BuildContext context,
  WidgetRef ref, {
  required PaymentKind kind,
}) async {
  final AppStrings s = AppLocalizations.of(context);
  if (!ensurePermission(context, ref, Permissions.cashManage)) {
    return;
  }
  final Organization? org = await ref.read(activeOrganizationProvider.future);
  if (org == null || !context.mounted) return;
  final Storage storage = await ref.read(storageProvider.future);
  final List<Map<String, Object?>> cashRows = await storage.query(
    'cash_accounts',
    where: 'organization_id = ? AND is_active = 1',
    whereArgs: <Object?>[org.id],
    orderBy: 'name ASC',
  );
  final String contactKind = kind == PaymentKind.receipt
      ? ContactKind.customer.name
      : ContactKind.supplier.name;
  final List<Map<String, Object?>> contactRows = await storage.query(
    'contacts',
    where: 'organization_id = ? AND kind = ? AND is_active = 1',
    whereArgs: <Object?>[org.id, contactKind],
    orderBy: 'name ASC',
  );
  final String docKind = kind == PaymentKind.receipt
      ? DocumentKind.salesInvoice.code
      : DocumentKind.purchaseBill.code;
  final List<Map<String, Object?>> documentRows = await storage.query(
    'documents',
    where: 'organization_id = ? AND kind = ? AND status <> ?',
    whereArgs: <Object?>[org.id, docKind, DocumentStatus.cancelled.name],
    orderBy: 'date DESC',
  );
  final List<BusinessDocument> openDocuments = <BusinessDocument>[];
  for (final Map<String, Object?> row in documentRows) {
    final BusinessDocument doc = BusinessDocument.fromMap(
      row,
      lines: const <DocumentLine>[],
    );
    if (doc.outstanding.isPositive) openDocuments.add(doc);
  }
  final Map<String, String> contactNames = <String, String>{
    for (final Map<String, Object?> row in contactRows)
      row['id'] as String: (row['name'] as String?) ?? '',
  };
  if (!context.mounted) return;
  if (cashRows.isEmpty) {
    showFailure(context, Exception(s.noCashAccount));
    return;
  }
  if (contactRows.isEmpty) {
    showFailure(
      context,
      Exception(
        kind == PaymentKind.receipt ? s.noCustomersHint : s.noSuppliersHint,
      ),
    );
    return;
  }
  String? cashId = cashRows.first['id'] as String;
  String? contactId = contactRows.first['id'] as String;
  String? documentId;
  final TextEditingController amount = TextEditingController(text: '0.00');
  final TextEditingController reference = TextEditingController();
  final bool? ok = await showDialog<bool>(
    context: context,
    builder: (BuildContext ctx) => StatefulBuilder(
      builder: (BuildContext ctx, StateSetter setDialogState) {
        final List<BusinessDocument> contactDocs = openDocuments
            .where((BusinessDocument d) => d.contactId == contactId)
            .toList();
        return AlertDialog(
          title: Text(
            kind == PaymentKind.receipt ? s.receivePayment : s.makePayment,
          ),
          content: SizedBox(
            width: 480,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  DropdownButtonFormField<String>(
                    initialValue: contactId,
                    isExpanded: true,
                    decoration: InputDecoration(
                      labelText: kind == PaymentKind.receipt
                          ? s.customer
                          : s.supplier,
                    ),
                    items: contactRows
                        .map(
                          (Map<String, Object?> c) =>
                              DropdownMenuItem<String>(
                                value: c['id'] as String,
                                child: Text((c['name'] as String?) ?? ''),
                              ),
                        )
                        .toList(),
                    onChanged: (String? value) => setDialogState(() {
                      contactId = value;
                      documentId = null;
                    }),
                  ),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<String?>(
                    key: ValueKey<String?>(
                      '${documentId ?? 'none'}:${contactId ?? ''}',
                    ),
                    initialValue: documentId,
                    isExpanded: true,
                    decoration: InputDecoration(labelText: s.optionalInvoice),
                    items: <DropdownMenuItem<String?>>[
                      DropdownMenuItem<String?>(
                        value: null,
                        child: Text(s.withoutInvoice),
                      ),
                      ...contactDocs.map(
                        (BusinessDocument d) => DropdownMenuItem<String?>(
                          value: d.id,
                          child: Text(
                            '${d.number} · ${d.outstanding.format(locale: 'en')}',
                          ),
                        ),
                      ),
                    ],
                    onChanged: (String? value) => setDialogState(() {
                      documentId = value;
                      if (value != null) {
                        for (final BusinessDocument d in contactDocs) {
                          if (d.id == value) {
                            amount.text = d.outstanding.amount
                                .toStringAsFixed(2);
                          }
                        }
                      }
                    }),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: amount,
                    decoration: InputDecoration(labelText: s.amount),
                    keyboardType: TextInputType.number,
                  ),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<String>(
                    initialValue: cashId,
                    isExpanded: true,
                    decoration: InputDecoration(labelText: s.selectCashAccount),
                    items: cashRows
                        .map(
                          (Map<String, Object?> c) =>
                              DropdownMenuItem<String>(
                                value: c['id'] as String,
                                child: Text((c['name'] as String?) ?? ''),
                              ),
                        )
                        .toList(),
                    onChanged: (String? value) =>
                        setDialogState(() => cashId = value),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: reference,
                    decoration: InputDecoration(labelText: s.reference),
                  ),
                  if (contactId != null &&
                      contactNames[contactId] != null) ...<Widget>[
                    const SizedBox(height: 6),
                    Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: Text(
                        contactNames[contactId]!,
                        style: Theme.of(ctx).textTheme.bodySmall,
                      ),
                    ),
                  ],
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
        );
      },
    ),
  );
  if (ok != true || !context.mounted || contactId == null || cashId == null) {
    return;
  }
  final String selectedContactId = contactId;
  final String selectedCashId = cashId;
  final String? selectedDocumentId = documentId;
  final Money? parsed = Money.tryParse(
    amount.text.trim(),
    org.functionalCurrency,
  );
  if (parsed == null || parsed <= Money.zero(org.functionalCurrency)) {
    showFailure(context, Exception(s.invalidValue));
    return;
  }
  try {
    final AppUser? user = ref.read(currentUserProvider);
    await storage.transaction((StorageExecutor tx) async {
      await ref
          .read(paymentServiceProvider)
          .record(
            tx,
            organizationId: org.id,
            kind: kind,
            contactId: selectedContactId,
            date: DateTime.now(),
            amount: parsed,
            cashAccountId: selectedCashId,
            documentId: selectedDocumentId,
            currency: org.functionalCurrency,
            reference: reference.text.trim(),
            createdBy: user?.id ?? '',
            idempotencyKey: workflowIds.newId(),
          );
    });
    if (!context.mounted) return;
    bumpDashboardData(ref);
    _showSaved(context, s.paymentSaved);
  } catch (error) {
    if (context.mounted) showFailure(context, error);
  }
}

Future<void> showExpenseWorkflow(
  BuildContext context,
  WidgetRef ref, {
  bool isRevenue = false,
}) async {
  final AppStrings s = AppLocalizations.of(context);
  if (!ensurePermission(
    context,
    ref,
    isRevenue
        ? Permissions.journalCreate
        : Permissions.expenseCreate,
  )) {
    return;
  }
  final Organization? org = await ref.read(activeOrganizationProvider.future);
  if (org == null || !context.mounted) return;
  final Storage storage = await ref.read(storageProvider.future);
  final String accountType = isRevenue
      ? AccountType.revenue.name
      : AccountType.expense.name;
  final List<Map<String, Object?>> accountRows = await storage.query(
    'accounts',
    where: 'organization_id = ? AND type = ? AND is_postable = 1 AND is_active = 1',
    whereArgs: <Object?>[org.id, accountType],
    orderBy: 'code ASC',
  );
  final List<Map<String, Object?>> allExpenseRows = isRevenue
      ? const <Map<String, Object?>>[]
      : await storage.query(
          'accounts',
          where: 'organization_id = ? AND type = ? AND is_postable = 1 AND is_active = 1',
          whereArgs: <Object?>[org.id, AccountType.cogs.name],
          orderBy: 'code ASC',
        );
  final List<Map<String, Object?>> selectableAccounts = <Map<String, Object?>>[
    ...accountRows,
    ...allExpenseRows,
  ];
  final List<Map<String, Object?>> cashRows = await storage.query(
    'cash_accounts',
    where: 'organization_id = ? AND is_active = 1',
    whereArgs: <Object?>[org.id],
    orderBy: 'name ASC',
  );
  if (!context.mounted) return;
  if (selectableAccounts.isEmpty) {
    showFailure(
      context,
      Exception(isRevenue ? s.noRevenueAccount : s.noExpenseAccount),
    );
    return;
  }
  if (cashRows.isEmpty) {
    showFailure(context, Exception(s.noCashAccount));
    return;
  }
  String? accountId = selectableAccounts.first['id'] as String;
  String? cashId = cashRows.first['id'] as String;
  final TextEditingController amount = TextEditingController(text: '0.00');
  final TextEditingController description = TextEditingController();
  final TextEditingController reference = TextEditingController();
  final bool? ok = await showDialog<bool>(
    context: context,
    builder: (BuildContext ctx) => StatefulBuilder(
      builder: (BuildContext ctx, StateSetter setDialogState) => AlertDialog(
        title: Text(isRevenue ? s.addRevenue : s.addExpense),
        content: SizedBox(
          width: 460,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                DropdownButtonFormField<String>(
                  initialValue: accountId,
                  isExpanded: true,
                  decoration: InputDecoration(
                    labelText: isRevenue
                        ? s.selectRevenueAccount
                        : s.selectExpenseAccount,
                  ),
                  items: selectableAccounts
                      .map(
                        (Map<String, Object?> a) =>
                            DropdownMenuItem<String>(
                              value: a['id'] as String,
                              child: Text(
                                '${a['code']} · ${a['name']}',
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                      )
                      .toList(),
                  onChanged: (String? value) =>
                      setDialogState(() => accountId = value),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: amount,
                  decoration: InputDecoration(
                    labelText: isRevenue ? s.amount : s.expenseAmount,
                  ),
                  keyboardType: TextInputType.number,
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: description,
                  decoration: InputDecoration(
                    labelText: isRevenue
                        ? s.revenueDescription
                        : s.expenseDescription,
                  ),
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  initialValue: cashId,
                  isExpanded: true,
                  decoration: InputDecoration(labelText: s.selectCashAccount),
                  items: cashRows
                      .map(
                        (Map<String, Object?> c) =>
                            DropdownMenuItem<String>(
                              value: c['id'] as String,
                              child: Text((c['name'] as String?) ?? ''),
                            ),
                      )
                      .toList(),
                  onChanged: (String? value) =>
                      setDialogState(() => cashId = value),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: reference,
                  decoration: InputDecoration(labelText: s.reference),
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
  if (ok != true ||
      !context.mounted ||
      accountId == null ||
      cashId == null) {
    return;
  }
  final String selectedAccount = accountId;
  final String selectedCash = cashId;
  final Money? parsed = Money.tryParse(
    amount.text.trim(),
    org.functionalCurrency,
  );
  if (parsed == null || parsed <= Money.zero(org.functionalCurrency)) {
    showFailure(context, Exception(s.invalidValue));
    return;
  }
  if (description.text.trim().isEmpty) {
    showFailure(context, Exception(s.requiredField));
    return;
  }
  try {
    final AppUser? user = ref.read(currentUserProvider);
    await storage.transaction((StorageExecutor tx) async {
      if (isRevenue) {
        await ref
            .read(expenseServiceProvider)
            .recordRevenue(
              tx,
              organizationId: org.id,
              revenueAccountId: selectedAccount,
              cashAccountId: selectedCash,
              date: DateTime.now(),
              amount: parsed,
              description: description.text.trim(),
              reference: reference.text.trim(),
              createdBy: user?.id ?? '',
              idempotencyKey: workflowIds.newId(),
            );
      } else {
        await ref
            .read(expenseServiceProvider)
            .record(
              tx,
              organizationId: org.id,
              expenseAccountId: selectedAccount,
              cashAccountId: selectedCash,
              date: DateTime.now(),
              amount: parsed,
              description: description.text.trim(),
              reference: reference.text.trim(),
              createdBy: user?.id ?? '',
              idempotencyKey: workflowIds.newId(),
            );
      }
    });
    if (!context.mounted) return;
    bumpDashboardData(ref);
    _showSaved(context, isRevenue ? s.saveSuccess : s.expenseSaved);
  } catch (error) {
    if (context.mounted) showFailure(context, error);
  }
}

Future<void> showJournalWorkflow(
  BuildContext context,
  WidgetRef ref,
) async {
  final AppStrings s = AppLocalizations.of(context);
  if (!ensurePermission(context, ref, Permissions.journalView)) return;
  final AppUser? permissionUser = ref.read(currentUserProvider);
  final bool canCreate =
      permissionUser == null ||
      permissionUser.has(Permissions.journalCreate) ||
      permissionUser.has(Permissions.journalPost);
  final bool canPost =
      permissionUser == null || permissionUser.has(Permissions.journalPost);
  if (!canCreate) {
    showFailure(context, PermissionFailure(s.noPermission));
    return;
  }
  final Organization? org = await ref.read(activeOrganizationProvider.future);
  if (org == null || !context.mounted) return;
  final Storage storage = await ref.read(storageProvider.future);
  final List<Map<String, Object?>> accountRows = await storage.query(
    'accounts',
    where: 'organization_id = ? AND is_postable = 1 AND is_active = 1',
    whereArgs: <Object?>[org.id],
    orderBy: 'code ASC',
  );
  if (!context.mounted) return;
  if (accountRows.isEmpty) {
    showFailure(context, Exception(s.noDataHint));
    return;
  }
  final TextEditingController description = TextEditingController();
  final List<_JournalDraftLine> lines = <_JournalDraftLine>[
    _JournalDraftLine(accountRows),
    _JournalDraftLine(accountRows),
  ];
  final String? action = await showDialog<String>(
    context: context,
    builder: (BuildContext ctx) => StatefulBuilder(
      builder: (BuildContext ctx, StateSetter setDialogState) => AlertDialog(
        title: Text(s.newJournalEntry),
        content: SizedBox(
          width: 720,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                TextField(
                  controller: description,
                  decoration: InputDecoration(labelText: s.description),
                ),
                const SizedBox(height: 12),
                ...lines.asMap().entries.map(
                  (MapEntry<int, _JournalDraftLine> entry) => Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Row(
                      children: <Widget>[
                        Expanded(
                          flex: 3,
                          child: DropdownButtonFormField<String>(
                            initialValue: entry.value.accountId,
                            isExpanded: true,
                            decoration: InputDecoration(
                              labelText: '${s.account} ${entry.key + 1}',
                            ),
                            items: accountRows
                                .map(
                                  (Map<String, Object?> a) =>
                                      DropdownMenuItem<String>(
                                        value: a['id'] as String,
                                        child: Text(
                                          '${a['code']} · ${a['name']}',
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                )
                                .toList(),
                            onChanged: (String? value) => setDialogState(
                              () => entry.value.accountId = value!,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        SizedBox(
                          width: 100,
                          child: TextField(
                            controller: entry.value.debit,
                            decoration: InputDecoration(labelText: s.debit),
                            keyboardType: TextInputType.number,
                          ),
                        ),
                        const SizedBox(width: 8),
                        SizedBox(
                          width: 100,
                          child: TextField(
                            controller: entry.value.credit,
                            decoration: InputDecoration(labelText: s.credit),
                            keyboardType: TextInputType.number,
                          ),
                        ),
                        IconButton(
                          tooltip: s.remove,
                          icon: const Icon(Icons.remove_circle_outline),
                          onPressed: lines.length <= 2
                              ? null
                              : () => setDialogState(() => lines.removeAt(entry.key)),
                        ),
                      ],
                    ),
                  ),
                ),
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: TextButton.icon(
                    onPressed: () =>
                        setDialogState(() => lines.add(_JournalDraftLine(accountRows))),
                    icon: const Icon(Icons.add),
                    label: Text(s.addLine),
                  ),
                ),
              ],
            ),
          ),
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(s.cancel),
          ),
          OutlinedButton(
            onPressed: () => Navigator.pop(ctx, 'draft'),
            child: Text(s.saveDraft),
          ),
          if (canPost)
            FilledButton(
              onPressed: () => Navigator.pop(ctx, 'post'),
              child: Text(s.post),
            ),
        ],
      ),
    ),
  );
  if (action == null || !context.mounted) return;
  final String currency = org.functionalCurrency;
  final List<JournalLine> journalLines = <JournalLine>[];
  for (final _JournalDraftLine line in lines) {
    final Decimal debit =
        Decimal.tryParse(line.debit.text.trim().replaceAll(',', '')) ??
        Decimal.zero;
    final Decimal credit =
        Decimal.tryParse(line.credit.text.trim().replaceAll(',', '')) ??
        Decimal.zero;
    if (debit <= Decimal.zero && credit <= Decimal.zero) continue;
    journalLines.add(
      JournalLine(
        accountId: line.accountId,
        debit: Money.fromDecimal(debit, currency),
        credit: Money.fromDecimal(credit, currency),
      ),
    );
  }
  if (journalLines.isEmpty) {
    showFailure(context, Exception(s.noDataHint));
    return;
  }
  try {
    final AppUser? user = ref.read(currentUserProvider);
    await storage.transaction((StorageExecutor tx) async {
      final engine = ref.read(journalEngineProvider);
      final JournalDraft draft = JournalDraft(
        organizationId: org.id,
        date: DateTime.now(),
        description: description.text.trim().isEmpty
            ? s.newJournalEntry
            : description.text.trim(),
        lines: journalLines,
        currency: currency,
      );
      if (action == 'draft') {
        await engine.saveDraft(draft, tx, actorId: user?.id ?? '');
      } else {
        await engine.post(draft, tx, actorId: user?.id ?? '');
      }
    });
    if (!context.mounted) return;
    bumpDashboardData(ref);
    _showSaved(context, s.saveSuccess);
  } catch (error) {
    if (context.mounted) showFailure(context, error);
  }
}

class _JournalDraftLine {
  _JournalDraftLine(List<Map<String, Object?>> accounts)
    : accountId = accounts.first['id'] as String;

  String accountId;
  final TextEditingController debit = TextEditingController();
  final TextEditingController credit = TextEditingController();
}

Future<void> showProductWorkflow(
  BuildContext context,
  WidgetRef ref,
) async {
  final AppStrings s = AppLocalizations.of(context);
  if (!ensurePermission(context, ref, Permissions.inventoryManage)) return;
  final Organization? org = await ref.read(activeOrganizationProvider.future);
  if (org == null || !context.mounted) return;
  final TextEditingController sku = TextEditingController();
  final TextEditingController name = TextEditingController();
  final TextEditingController salePrice = TextEditingController(text: '0.00');
  final TextEditingController purchasePrice = TextEditingController(text: '0.00');
  final TextEditingController reorder = TextEditingController(text: '5');
  bool trackInventory = true;
  final bool? ok = await showDialog<bool>(
    context: context,
    builder: (BuildContext ctx) => StatefulBuilder(
      builder: (BuildContext ctx, StateSetter setDialogState) => AlertDialog(
        title: Text(s.addProduct),
        content: SizedBox(
          width: 420,
          child: SingleChildScrollView(
            child: Column(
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
                  controller: salePrice,
                  decoration: InputDecoration(labelText: s.salePrice),
                  keyboardType: TextInputType.number,
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: purchasePrice,
                  decoration: InputDecoration(labelText: s.purchasePrice),
                  keyboardType: TextInputType.number,
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: reorder,
                  decoration: InputDecoration(labelText: s.reorderLevel),
                  keyboardType: TextInputType.number,
                ),
                CheckboxListTile(
                  value: trackInventory,
                  title: Text(s.inventory),
                  onChanged: (bool? value) =>
                      setDialogState(() => trackInventory = value ?? true),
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
  if (sku.text.trim().isEmpty || name.text.trim().isEmpty) {
    showFailure(context, Exception(s.requiredField));
    return;
  }
  try {
    final Storage storage = await ref.read(storageProvider.future);
    final String currency = org.functionalCurrency;
    final Product product = Product(
      id: workflowIds.newId(),
      organizationId: org.id,
      sku: sku.text.trim(),
      name: name.text.trim(),
      salePrice: Money.tryParse(salePrice.text.trim(), currency),
      purchasePrice: Money.tryParse(purchasePrice.text.trim(), currency),
      trackInventory: trackInventory,
      reorderLevel: reorder.text.trim().isEmpty ? '5' : reorder.text.trim(),
    );
    await storage.transaction((StorageExecutor tx) async {
      await tx.insert('products', product.toMap());
    });
    if (!context.mounted) return;
    bumpDashboardData(ref);
    _showSaved(context, s.saveSuccess);
  } catch (error) {
    if (context.mounted) showFailure(context, error);
  }
}

Future<void> showStockTransferWorkflow(
  BuildContext context,
  WidgetRef ref,
) async {
  final AppStrings s = AppLocalizations.of(context);
  if (!ensurePermission(context, ref, Permissions.inventoryManage)) return;
  final Organization? org = await ref.read(activeOrganizationProvider.future);
  if (org == null || !context.mounted) return;
  final Storage storage = await ref.read(storageProvider.future);
  final List<Map<String, Object?>> warehouseRows = await storage.query(
    'warehouses',
    where: 'organization_id = ? AND is_active = 1',
    whereArgs: <Object?>[org.id],
    orderBy: 'name ASC',
  );
  final List<Map<String, Object?>> productRows = await storage.query(
    'products',
    where: 'organization_id = ? AND is_active = 1',
    whereArgs: <Object?>[org.id],
    orderBy: 'name ASC',
  );
  final List<Map<String, Object?>> balanceRows = await storage.query(
    'stock_balances',
    where: 'organization_id = ?',
    whereArgs: <Object?>[org.id],
  );
  if (!context.mounted) return;
  if (warehouseRows.length < 2) {
    showFailure(context, Exception(s.noWarehousesHint));
    return;
  }
  if (productRows.isEmpty) {
    showFailure(context, Exception(s.noDataHint));
    return;
  }
  final Map<String, Decimal> availability = <String, Decimal>{
    for (final Map<String, Object?> row in balanceRows)
      '${row['product_id']}|${row['warehouse_id']}':
          Decimal.tryParse((row['quantity'] as String?) ?? '0') ?? Decimal.zero,
  };
  String? fromId = warehouseRows.first['id'] as String;
  String? toId = warehouseRows[1]['id'] as String;
  String? productId = productRows.first['id'] as String;
  final TextEditingController quantity = TextEditingController(text: '1');
  final bool? ok = await showDialog<bool>(
    context: context,
    builder: (BuildContext ctx) => StatefulBuilder(
      builder: (BuildContext ctx, StateSetter setDialogState) {
        final Decimal available =
            availability['$productId|$fromId'] ?? Decimal.zero;
        return AlertDialog(
          title: Text(s.stockTransfer),
          content: SizedBox(
            width: 440,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  DropdownButtonFormField<String>(
                    initialValue: fromId,
                    isExpanded: true,
                    decoration: InputDecoration(labelText: s.fromWarehouse),
                    items: warehouseRows
                        .map(
                          (Map<String, Object?> w) =>
                              DropdownMenuItem<String>(
                                value: w['id'] as String,
                                child: Text((w['name'] as String?) ?? ''),
                              ),
                        )
                        .toList(),
                    onChanged: (String? value) =>
                        setDialogState(() => fromId = value),
                  ),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<String>(
                    initialValue: toId,
                    isExpanded: true,
                    decoration: InputDecoration(labelText: s.toWarehouse),
                    items: warehouseRows
                        .map(
                          (Map<String, Object?> w) =>
                              DropdownMenuItem<String>(
                                value: w['id'] as String,
                                child: Text((w['name'] as String?) ?? ''),
                              ),
                        )
                        .toList(),
                    onChanged: (String? value) =>
                        setDialogState(() => toId = value),
                  ),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<String>(
                    initialValue: productId,
                    isExpanded: true,
                    decoration: InputDecoration(labelText: s.product),
                    items: productRows
                        .map(
                          (Map<String, Object?> p) =>
                              DropdownMenuItem<String>(
                                value: p['id'] as String,
                                child: Text(
                                  '${p['sku']} · ${p['name']}',
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                        )
                        .toList(),
                    onChanged: (String? value) =>
                        setDialogState(() => productId = value),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: quantity,
                    decoration: InputDecoration(labelText: s.transferQuantity),
                    keyboardType: TextInputType.number,
                  ),
                  const SizedBox(height: 8),
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: Text(
                      '${s.availableQuantity}: $available',
                      style: Theme.of(ctx).textTheme.bodySmall,
                    ),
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
        );
      },
    ),
  );
  if (ok != true ||
      !context.mounted ||
      fromId == null ||
      toId == null ||
      productId == null) {
    return;
  }
  final Decimal? parsed = Decimal.tryParse(
    quantity.text.trim().replaceAll(',', ''),
  );
  if (parsed == null || parsed <= Decimal.zero) {
    showFailure(context, Exception(s.invalidValue));
    return;
  }
  try {
    final Storage freshStorage = await ref.read(storageProvider.future);
    await freshStorage.transaction((StorageExecutor tx) async {
      await ref
          .read(inventoryServiceProvider)
          .transfer(
            tx,
            organization: org,
            fromWarehouseId: fromId!,
            toWarehouseId: toId!,
            productId: productId!,
            quantity: parsed,
            date: DateTime.now(),
            referenceId: workflowIds.newId(),
          );
    });
    if (!context.mounted) return;
    bumpDashboardData(ref);
    _showSaved(context, s.transferSaved);
  } catch (error) {
    if (context.mounted) showFailure(context, error);
  }
}

Future<void> showNewWarehouseWorkflow(
  BuildContext context,
  WidgetRef ref,
) async {
  final AppStrings s = AppLocalizations.of(context);
  if (!ensurePermission(context, ref, Permissions.inventoryManage)) return;
  final Organization? org = await ref.read(activeOrganizationProvider.future);
  if (org == null || !context.mounted) return;
  final TextEditingController name = TextEditingController();
  final TextEditingController code = TextEditingController();
  final bool? ok = await showDialog<bool>(
    context: context,
    builder: (BuildContext ctx) => AlertDialog(
      title: Text(s.addWarehouse),
      content: SizedBox(
        width: 400,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            TextField(
              controller: name,
              decoration: InputDecoration(labelText: s.warehouseName),
              autofocus: true,
            ),
            const SizedBox(height: 10),
            TextField(
              controller: code,
              decoration: InputDecoration(labelText: s.warehouseCode),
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
  );
  if (ok != true || !context.mounted) return;
  if (name.text.trim().isEmpty) {
    showFailure(context, Exception(s.requiredField));
    return;
  }
  try {
    final Storage storage = await ref.read(storageProvider.future);
    await storage.transaction((StorageExecutor tx) async {
      await tx.insert('warehouses', <String, Object?>{
        'id': workflowIds.newId(),
        'organization_id': org.id,
        'name': name.text.trim(),
        'code': code.text.trim(),
        'is_active': 1,
      });
    });
    if (!context.mounted) return;
    bumpDashboardData(ref);
    _showSaved(context, s.saveSuccess);
  } catch (error) {
    if (context.mounted) showFailure(context, error);
  }
}
