import 'package:decimal/decimal.dart';
import 'package:muss/core/errors/failures.dart';
import 'package:muss/core/events/event_recorder.dart';
import 'package:muss/core/money/money.dart';
import 'package:muss/core/storage/storage.dart';
import 'package:muss/core/utils/id.dart';
import 'package:muss/domain/accounting/chart_of_accounts.dart';
import 'package:muss/domain/accounting/inventory_service.dart';
import 'package:muss/domain/accounting/journal_engine.dart';
import 'package:muss/domain/accounting/tax_engine.dart';
import 'package:muss/domain/entities/accounting.dart';
import 'package:muss/domain/entities/commerce.dart';
import 'package:muss/domain/entities/organization.dart';

class DocumentLineInput {
  const DocumentLineInput({
    this.productId,
    required this.description,
    required this.quantity,
    required this.unitPrice,
    this.discountPercent = '0',
    this.taxRateId,
    this.accountId,
  });

  final String? productId;
  final String description;
  final String quantity;
  final Money unitPrice;
  final String discountPercent;
  final String? taxRateId;
  final String? accountId;
}

class DocumentInput {
  const DocumentInput({
    required this.organizationId,
    required this.kind,
    required this.contactId,
    required this.date,
    required this.lines,
    this.dueDate,
    this.branchId,
    this.warehouseId,
    this.currency = 'YER',
    this.exchangeRate,
    this.notes = '',
    this.idempotencyKey = '',
    this.createdBy = '',
    this.posSessionId,
  });

  final String organizationId;
  final DocumentKind kind;
  final String contactId;
  final DateTime date;
  final DateTime? dueDate;
  final String? branchId;
  final String? warehouseId;
  final String currency;
  final String? exchangeRate;
  final String notes;
  final String idempotencyKey;
  final String createdBy;
  final String? posSessionId;
  final List<DocumentLineInput> lines;
}

/// Creates sales/purchase documents, computes configurable tax, moves inventory
/// and posts balanced journals atomically through [JournalEngine].
class DocumentService {
  const DocumentService(
    this._ids, {
    required this.journalEngine,
    required this.inventoryService,
    EventRecorder? recorder,
  }) : _recorder = recorder ?? const NoopEventRecorder();

  final IdGenerator _ids;
  final JournalEngine journalEngine;
  final InventoryService inventoryService;
  final EventRecorder _recorder;
  final TaxEngine _taxEngine = const TaxEngine();

  Future<BusinessDocument> create(
    StorageExecutor tx,
    DocumentInput input,
  ) async {
    if (input.lines.isEmpty) {
      throw const ValidationFailure('A document requires at least one line');
    }
    if (input.idempotencyKey.isNotEmpty) {
      final List<Map<String, Object?>> existing = await tx.query(
        'documents',
        where: 'organization_id = ? AND idempotency_key = ?',
        whereArgs: <Object?>[input.organizationId, input.idempotencyKey],
        limit: 1,
      );
      if (existing.isNotEmpty) {
        return _load(tx, existing.first['id'] as String);
      }
    }
    final Organization? org = await _organization(tx, input.organizationId);
    if (org == null) throw const NotFoundFailure('Organization not found');
    final Contact? contact = await _contact(
      tx,
      input.organizationId,
      input.contactId,
    );
    if (contact == null) throw const NotFoundFailure('Contact not found');
    final bool isSales = input.kind.isSales;
    if (isSales && contact.kind != ContactKind.customer) {
      throw const ValidationFailure('A sales document requires a customer');
    }
    if (input.kind.isPurchase && contact.kind != ContactKind.supplier) {
      throw const ValidationFailure('A purchase document requires a supplier');
    }
    if (input.warehouseId != null) {
      final List<Map<String, Object?>> warehouses = await tx.query(
        'warehouses',
        where: 'id = ? AND organization_id = ?',
        whereArgs: <Object?>[input.warehouseId, input.organizationId],
        limit: 1,
      );
      if (warehouses.isEmpty) {
        throw const NotFoundFailure('Warehouse not found');
      }
    }

    final String docId = _ids.newId();
    final String number = await _nextNumber(
      tx,
      input.organizationId,
      input.kind,
    );
    final List<_ComputedLine> computed = <_ComputedLine>[];
    int lineNo = 0;
    for (final DocumentLineInput line in input.lines) {
      lineNo++;
      final Decimal qty =
          Decimal.tryParse(line.quantity.trim()) ?? Decimal.zero;
      if (qty <= Decimal.zero) {
        throw ValidationFailure('Line $lineNo quantity must be positive');
      }
      if (line.unitPrice.isNegative) {
        throw ValidationFailure('Line $lineNo unit price cannot be negative');
      }
      final Decimal discount =
          Decimal.tryParse(line.discountPercent.trim()) ?? Decimal.zero;
      if (discount < Decimal.zero || discount > Decimal.fromInt(100)) {
        throw ValidationFailure(
          'Line $lineNo discount must be between 0 and 100',
        );
      }
      final Money gross = line.unitPrice * qty;
      final Money net = Money.fromDecimal(
        gross.amount *
            (Decimal.one -
                divideDecimal(discount, Decimal.fromInt(100), scale: 8)),
        input.currency,
      );
      final TaxRate? taxRate = line.taxRateId == null
          ? null
          : await _taxRate(tx, input.organizationId, line.taxRateId!);
      final TaxComputation tax = _taxEngine.compute(amount: net, rate: taxRate);
      final Product? product = line.productId == null
          ? null
          : await _product(tx, input.organizationId, line.productId!);
      if (line.productId != null && product == null) {
        throw ValidationFailure('Line $lineNo product not found');
      }
      computed.add(
        _ComputedLine(
          lineNo: lineNo,
          input: line,
          product: product,
          quantity: qty,
          net: tax.net,
          tax: tax.tax,
          gross: tax.gross,
          discount: gross - tax.net,
        ),
      );
    }

    Money subtotal = Money.zero(input.currency);
    Money taxAmount = Money.zero(input.currency);
    Money total = Money.zero(input.currency);
    Money discountAmount = Money.zero(input.currency);
    for (final _ComputedLine line in computed) {
      subtotal += line.net;
      taxAmount += line.tax;
      total += line.gross;
      discountAmount += line.discount;
    }

    final DocumentStatus status = input.kind.affectsLedger
        ? DocumentStatus.confirmed
        : DocumentStatus.draft;
    final BusinessDocument document = BusinessDocument(
      id: docId,
      organizationId: input.organizationId,
      kind: input.kind,
      number: number,
      contactId: input.contactId,
      date: input.date,
      dueDate: input.dueDate,
      status: status,
      branchId: input.branchId,
      warehouseId: input.warehouseId,
      currency: input.currency,
      subtotal: subtotal,
      discountAmount: discountAmount,
      taxAmount: taxAmount,
      total: total,
      amountPaid: Money.zero(input.currency),
      exchangeRate: input.exchangeRate,
      notes: input.notes,
      idempotencyKey: input.idempotencyKey,
      createdBy: input.createdBy,
      createdAt: DateTime.now().toUtc(),
      lines: <DocumentLine>[],
    );

    // Stock movements are evaluated first so inventory valuation and COGS
    // journals use the exact same cost basis.
    final Map<String, Money> inventoryCostByLine = <String, Money>{};
    if (input.kind.affectsLedger && input.warehouseId != null) {
      for (final _ComputedLine line in computed) {
        final Product? product = line.product;
        if (product == null ||
            !product.trackInventory ||
            product.type == ProductType.service) {
          continue;
        }
        final bool inflow =
            input.kind == DocumentKind.purchaseBill ||
            input.kind == DocumentKind.creditNote;
        final Money unitCost = inflow
            ? (line.net.dividedBy(line.quantity))
            : await inventoryService.averageCost(
                tx,
                organizationId: org.id,
                warehouseId: input.warehouseId!,
                productId: product.id,
                currency: input.currency,
              );
        final StockMovementType movementType = switch (input.kind) {
          DocumentKind.salesInvoice => StockMovementType.sale,
          DocumentKind.creditNote => StockMovementType.saleReturn,
          DocumentKind.purchaseBill => StockMovementType.purchase,
          DocumentKind.debitNote => StockMovementType.purchaseReturn,
          _ => StockMovementType.adjustment,
        };
        final StockResult stock = await inventoryService.recordMovement(
          tx,
          organization: org,
          warehouseId: input.warehouseId!,
          productId: product.id,
          quantity: inflow ? line.quantity : -line.quantity,
          unitCost: unitCost,
          type: movementType,
          date: input.date,
          referenceType: 'document',
          referenceId: docId,
        );
        inventoryCostByLine['${line.lineNo}'] = inflow
            ? (unitCost * line.quantity)
            : stock.costOfGoodsSold;
      }
    }

    String? journalId;
    if (input.kind.affectsLedger) {
      final String ar = _acc(
        org.id,
        StandardChartOfAccounts.accountsReceivable,
      );
      final String ap = _acc(org.id, StandardChartOfAccounts.accountsPayable);
      final String outputTax = _acc(org.id, StandardChartOfAccounts.outputTax);
      final String inputTax = _acc(org.id, StandardChartOfAccounts.inputTax);
      final String revenue = _acc(org.id, StandardChartOfAccounts.salesRevenue);
      final String salesReturns = _acc(
        org.id,
        StandardChartOfAccounts.salesReturns,
      );
      final String inventory = _acc(org.id, StandardChartOfAccounts.inventory);
      final String cogs = _acc(org.id, StandardChartOfAccounts.cogs);
      final String expense = _acc(
        org.id,
        StandardChartOfAccounts.generalExpense,
      );

      final List<JournalLine> journalLines = <JournalLine>[];
      switch (input.kind) {
        case DocumentKind.salesInvoice:
          _addIfPositive(journalLines, ar, total, true, input.currency);
          for (final _ComputedLine line in computed) {
            _addIfPositive(
              journalLines,
              line.input.accountId ?? revenue,
              line.net,
              false,
              input.currency,
            );
          }
          _addIfPositive(
            journalLines,
            outputTax,
            taxAmount,
            false,
            input.currency,
          );
          break;
        case DocumentKind.creditNote:
          _addIfPositive(
            journalLines,
            salesReturns,
            subtotal,
            true,
            input.currency,
          );
          _addIfPositive(
            journalLines,
            outputTax,
            taxAmount,
            true,
            input.currency,
          );
          _addIfPositive(journalLines, ar, total, false, input.currency);
          break;
        case DocumentKind.purchaseBill:
          for (final _ComputedLine line in computed) {
            _addIfPositive(
              journalLines,
              _purchaseAccount(line, inventory, expense),
              line.net,
              true,
              input.currency,
            );
          }
          _addIfPositive(
            journalLines,
            inputTax,
            taxAmount,
            true,
            input.currency,
          );
          _addIfPositive(journalLines, ap, total, false, input.currency);
          break;
        case DocumentKind.debitNote:
          _addIfPositive(journalLines, ap, total, true, input.currency);
          _addIfPositive(
            journalLines,
            inputTax,
            taxAmount,
            false,
            input.currency,
          );
          for (final _ComputedLine line in computed) {
            final Money cost =
                inventoryCostByLine['${line.lineNo}'] ?? line.net;
            _addIfPositive(
              journalLines,
              _purchaseAccount(line, inventory, expense),
              cost,
              false,
              input.currency,
            );
            final Money delta = line.net - cost;
            if (delta > Money.zero(input.currency)) {
              _addIfPositive(journalLines, cogs, delta, false, input.currency);
            } else if (delta < Money.zero(input.currency)) {
              _addIfPositive(journalLines, cogs, -delta, true, input.currency);
            }
          }
          break;
        default:
          break;
      }

      final JournalEntry journal = await journalEngine.post(
        JournalDraft(
          organizationId: org.id,
          date: input.date,
          description: '${_label(input.kind)} $number',
          lines: journalLines,
          branchId: input.branchId,
          referenceType: 'document',
          referenceId: docId,
          currency: input.currency,
          exchangeRate: input.exchangeRate,
        ),
        tx,
        actorId: input.createdBy,
        idempotencyKey: input.idempotencyKey.isNotEmpty
            ? 'doc:${input.idempotencyKey}'
            : 'doc:$docId',
      );
      journalId = journal.id;

      // COGS / inventory-return journal for sales documents with stock.
      if (input.kind == DocumentKind.salesInvoice ||
          input.kind == DocumentKind.creditNote) {
        Money totalCost = Money.zero(input.currency);
        for (final Money cost in inventoryCostByLine.values) {
          totalCost += cost;
        }
        if (totalCost.isPositive) {
          final bool isSale = input.kind == DocumentKind.salesInvoice;
          await journalEngine.post(
            JournalDraft(
              organizationId: org.id,
              date: input.date,
              description:
                  '${isSale ? 'COGS' : 'Sales return inventory'} $number',
              lines: <JournalLine>[
                if (isSale)
                  JournalDraftBuilder.debit(cogs, totalCost)
                else
                  JournalDraftBuilder.debit(inventory, totalCost),
                if (isSale)
                  JournalDraftBuilder.credit(inventory, totalCost)
                else
                  JournalDraftBuilder.credit(cogs, totalCost),
              ],
              branchId: input.branchId,
              referenceType: 'document_cogs',
              referenceId: docId,
              currency: input.currency,
              exchangeRate: input.exchangeRate,
            ),
            tx,
            actorId: input.createdBy,
            idempotencyKey: 'doc_cogs:$docId',
          );
        }
      }
    }

    await tx.insert('documents', <String, Object?>{
      ...document.toMap(),
      'journal_entry_id': journalId,
      'pos_session_id': input.posSessionId,
    });
    for (final _ComputedLine line in computed) {
      await tx.insert('document_lines', <String, Object?>{
        'id': _ids.newId(),
        'document_id': docId,
        'line_no': line.lineNo,
        'product_id': line.input.productId,
        'description': line.input.description,
        'quantity': line.quantity.toString(),
        'unit_price': line.input.unitPrice.toString(),
        'discount_percent': line.input.discountPercent,
        'tax_rate_id': line.input.taxRateId,
        'tax_amount': line.tax.toString(),
        'line_total': line.gross.toString(),
        'account_id': line.input.accountId,
      });
    }
    await _recorder.record(
      tx,
      entityType: 'documents',
      entityId: docId,
      idempotencyKey: input.idempotencyKey.isNotEmpty
          ? input.idempotencyKey
          : 'document:$docId',
      operation: 'upsert',
      payload: {...document.toMap(), 'journal_entry_id': journalId},
    );
    return _load(tx, docId);
  }

  Future<BusinessDocument> _load(StorageExecutor tx, String id) async {
    final List<Map<String, Object?>> rows = await tx.query(
      'documents',
      where: 'id = ?',
      whereArgs: <Object?>[id],
      limit: 1,
    );
    if (rows.isEmpty) throw const NotFoundFailure('Document not found');
    final List<Map<String, Object?>> lineRows = await tx.query(
      'document_lines',
      where: 'document_id = ?',
      whereArgs: <Object?>[id],
      orderBy: 'line_no ASC',
    );
    return BusinessDocument.fromMap(
      rows.first,
      lines: lineRows.map(DocumentLine.fromMap).toList(),
    );
  }

  Future<List<BusinessDocument>> list(
    StorageExecutor tx,
    String organizationId, {
    DocumentKind? kind,
    int limit = 100,
  }) async {
    final List<Map<String, Object?>> rows = await tx.query(
      'documents',
      where: kind == null
          ? 'organization_id = ?'
          : 'organization_id = ? AND kind = ?',
      whereArgs: kind == null
          ? <Object?>[organizationId]
          : <Object?>[organizationId, kind.code],
      orderBy: 'date DESC, number DESC',
      limit: limit,
    );
    final List<BusinessDocument> result = <BusinessDocument>[];
    for (final Map<String, Object?> row in rows) {
      final List<Map<String, Object?>> lineRows = await tx.query(
        'document_lines',
        where: 'document_id = ?',
        whereArgs: <Object?>[row['id']],
        orderBy: 'line_no ASC',
      );
      result.add(
        BusinessDocument.fromMap(
          row,
          lines: lineRows.map(DocumentLine.fromMap).toList(),
        ),
      );
    }
    return result;
  }

  String _purchaseAccount(
    _ComputedLine line,
    String inventory,
    String expense,
  ) {
    final Product? product = line.product;
    if (product != null &&
        product.trackInventory &&
        product.type == ProductType.goods) {
      return inventory;
    }
    return line.input.accountId ?? expense;
  }

  static void _addIfPositive(
    List<JournalLine> lines,
    String accountId,
    Money amount,
    bool debit,
    String currency,
  ) {
    if (amount <= Money.zero(currency)) return;
    lines.add(
      debit
          ? JournalDraftBuilder.debit(accountId, amount)
          : JournalDraftBuilder.credit(accountId, amount),
    );
  }

  static String _label(DocumentKind kind) => switch (kind) {
    DocumentKind.salesInvoice => 'Sales Invoice',
    DocumentKind.quotation => 'Quotation',
    DocumentKind.salesOrder => 'Sales Order',
    DocumentKind.creditNote => 'Credit Note',
    DocumentKind.purchaseBill => 'Purchase Bill',
    DocumentKind.purchaseOrder => 'Purchase Order',
    DocumentKind.debitNote => 'Debit Note',
  };

  static String _acc(String orgId, String code) =>
      StandardChartOfAccounts.idFor(orgId, code);

  Future<String> _nextNumber(
    StorageExecutor tx,
    String orgId,
    DocumentKind kind,
  ) async {
    final List<Map<String, Object?>> rows = await tx.query(
      'documents',
      where: 'organization_id = ? AND kind = ?',
      whereArgs: <Object?>[orgId, kind.code],
      orderBy: 'number DESC',
      limit: 1,
    );
    final String prefix = switch (kind) {
      DocumentKind.salesInvoice => 'INV',
      DocumentKind.quotation => 'QUO',
      DocumentKind.salesOrder => 'SO',
      DocumentKind.creditNote => 'CN',
      DocumentKind.purchaseBill => 'BILL',
      DocumentKind.purchaseOrder => 'PO',
      DocumentKind.debitNote => 'DN',
    };
    int next = 1;
    if (rows.isNotEmpty) {
      final String last = rows.first['number'] as String;
      final int? parsed = int.tryParse(
        last.replaceFirst(RegExp(r'^[A-Z]+-'), ''),
      );
      if (parsed != null) next = parsed + 1;
    }
    return '$prefix-${next.toString().padLeft(6, '0')}';
  }

  Future<Organization?> _organization(StorageExecutor tx, String id) async {
    final List<Map<String, Object?>> rows = await tx.query(
      'organizations',
      where: 'id = ?',
      whereArgs: <Object?>[id],
      limit: 1,
    );
    return rows.isEmpty ? null : Organization.fromMap(rows.first);
  }

  Future<Contact?> _contact(StorageExecutor tx, String orgId, String id) async {
    final List<Map<String, Object?>> rows = await tx.query(
      'contacts',
      where: 'id = ? AND organization_id = ?',
      whereArgs: <Object?>[id, orgId],
      limit: 1,
    );
    return rows.isEmpty ? null : Contact.fromMap(rows.first);
  }

  Future<TaxRate?> _taxRate(StorageExecutor tx, String orgId, String id) async {
    final List<Map<String, Object?>> rows = await tx.query(
      'tax_rates',
      where: 'id = ? AND organization_id = ?',
      whereArgs: <Object?>[id, orgId],
      limit: 1,
    );
    return rows.isEmpty ? null : TaxRate.fromMap(rows.first);
  }

  Future<Product?> _product(StorageExecutor tx, String orgId, String id) async {
    final List<Map<String, Object?>> rows = await tx.query(
      'products',
      where: 'id = ? AND organization_id = ?',
      whereArgs: <Object?>[id, orgId],
      limit: 1,
    );
    return rows.isEmpty ? null : Product.fromMap(rows.first);
  }
}

class _ComputedLine {
  const _ComputedLine({
    required this.lineNo,
    required this.input,
    required this.product,
    required this.quantity,
    required this.net,
    required this.tax,
    required this.gross,
    required this.discount,
  });

  final int lineNo;
  final DocumentLineInput input;
  final Product? product;
  final Decimal quantity;
  final Money net;
  final Money tax;
  final Money gross;
  final Money discount;
}
