import 'package:decimal/decimal.dart';
import 'package:muss/core/money/money.dart';

enum ContactKind { customer, supplier }

class Contact {
  const Contact({
    required this.id,
    required this.organizationId,
    required this.kind,
    required this.name,
    this.code = '',
    this.email = '',
    this.phone = '',
    this.address = '',
    this.taxNumber = '',
    this.currency = 'SAR',
    this.openingBalance,
    this.creditLimit,
    this.paymentTermsDays = 0,
    this.notes = '',
    this.isActive = true,
  });

  final String id;
  final String organizationId;
  final ContactKind kind;
  final String name;
  final String code;
  final String email;
  final String phone;
  final String address;
  final String taxNumber;
  final String currency;
  final Money? openingBalance;
  final Money? creditLimit;
  final int paymentTermsDays;
  final String notes;
  final bool isActive;

  Map<String, Object?> toMap() => <String, Object?>{
        'id': id,
        'organization_id': organizationId,
        'kind': kind.name,
        'name': name,
        'code': code,
        'email': email,
        'phone': phone,
        'address': address,
        'tax_number': taxNumber,
        'currency': currency,
        'opening_balance': openingBalance?.toString(),
        'credit_limit': creditLimit?.toString(),
        'payment_terms_days': paymentTermsDays,
        'notes': notes,
        'is_active': isActive ? 1 : 0,
      };

  factory Contact.fromMap(Map<String, Object?> map) => Contact(
        id: map['id'] as String,
        organizationId: map['organization_id'] as String,
        kind: map['kind'] == 'supplier' ? ContactKind.supplier : ContactKind.customer,
        name: map['name'] as String,
        code: (map['code'] as String?) ?? '',
        email: (map['email'] as String?) ?? '',
        phone: (map['phone'] as String?) ?? '',
        address: (map['address'] as String?) ?? '',
        taxNumber: (map['tax_number'] as String?) ?? '',
        currency: (map['currency'] as String?) ?? 'SAR',
        openingBalance: Money.tryParse(map['opening_balance'] as String?, (map['currency'] as String?) ?? 'SAR'),
        creditLimit: Money.tryParse(map['credit_limit'] as String?, (map['currency'] as String?) ?? 'SAR'),
        paymentTermsDays: (map['payment_terms_days'] as int?) ?? 0,
        notes: (map['notes'] as String?) ?? '',
        isActive: (map['is_active'] as int?) != 0,
      );
}

class TaxRate {
  const TaxRate({
    required this.id,
    required this.organizationId,
    required this.name,
    required this.rate,
    this.isInclusive = false,
    this.isActive = true,
    this.jurisdiction = '',
  });

  final String id;
  final String organizationId;
  final String name;
  final String rate; // percentage as exact decimal string, e.g. '15'
  final bool isInclusive;
  final bool isActive;
  final String jurisdiction;

  Map<String, Object?> toMap() => <String, Object?>{
        'id': id,
        'organization_id': organizationId,
        'name': name,
        'rate': rate,
        'is_inclusive': isInclusive ? 1 : 0,
        'is_active': isActive ? 1 : 0,
        'jurisdiction': jurisdiction,
      };

  factory TaxRate.fromMap(Map<String, Object?> map) => TaxRate(
        id: map['id'] as String,
        organizationId: map['organization_id'] as String,
        name: map['name'] as String,
        rate: (map['rate'] as String?) ?? '0',
        isInclusive: (map['is_inclusive'] as int?) == 1,
        isActive: (map['is_active'] as int?) != 0,
        jurisdiction: (map['jurisdiction'] as String?) ?? '',
      );
}

enum ProductType { goods, service }

class Product {
  const Product({
    required this.id,
    required this.organizationId,
    required this.sku,
    required this.name,
    this.barcode = '',
    this.categoryId,
    this.unit = 'pcs',
    this.type = ProductType.goods,
    this.salePrice,
    this.purchasePrice,
    this.taxRateId,
    this.trackInventory = true,
    this.isActive = true,
  });

  final String id;
  final String organizationId;
  final String sku;
  final String name;
  final String barcode;
  final String? categoryId;
  final String unit;
  final ProductType type;
  final Money? salePrice;
  final Money? purchasePrice;
  final String? taxRateId;
  final bool trackInventory;
  final bool isActive;

  Map<String, Object?> toMap() => <String, Object?>{
        'id': id,
        'organization_id': organizationId,
        'sku': sku,
        'name': name,
        'barcode': barcode,
        'category_id': categoryId,
        'unit': unit,
        'type': type.name,
        'sale_price': salePrice?.toString(),
        'purchase_price': purchasePrice?.toString(),
        'tax_rate_id': taxRateId,
        'track_inventory': trackInventory ? 1 : 0,
        'is_active': isActive ? 1 : 0,
      };

  factory Product.fromMap(Map<String, Object?> map) {
    final String currency = (map['currency'] as String?) ?? 'SAR';
    return Product(
      id: map['id'] as String,
      organizationId: map['organization_id'] as String,
      sku: map['sku'] as String,
      name: map['name'] as String,
      barcode: (map['barcode'] as String?) ?? '',
      categoryId: map['category_id'] as String?,
      unit: (map['unit'] as String?) ?? 'pcs',
      type: map['type'] == 'service' ? ProductType.service : ProductType.goods,
      salePrice: Money.tryParse(map['sale_price'] as String?, currency),
      purchasePrice: Money.tryParse(map['purchase_price'] as String?, currency),
      taxRateId: map['tax_rate_id'] as String?,
      trackInventory: (map['track_inventory'] as int?) != 0,
      isActive: (map['is_active'] as int?) != 0,
    );
  }
}

class Warehouse {
  const Warehouse({
    required this.id,
    required this.organizationId,
    required this.name,
    this.code = '',
    this.branchId,
    this.isActive = true,
  });

  final String id;
  final String organizationId;
  final String name;
  final String code;
  final String? branchId;
  final bool isActive;

  Map<String, Object?> toMap() => <String, Object?>{
        'id': id,
        'organization_id': organizationId,
        'name': name,
        'code': code,
        'branch_id': branchId,
        'is_active': isActive ? 1 : 0,
      };

  factory Warehouse.fromMap(Map<String, Object?> map) => Warehouse(
        id: map['id'] as String,
        organizationId: map['organization_id'] as String,
        name: map['name'] as String,
        code: (map['code'] as String?) ?? '',
        branchId: map['branch_id'] as String?,
        isActive: (map['is_active'] as int?) != 0,
      );
}

enum StockMovementType {
  opening,
  purchase,
  sale,
  transferIn,
  transferOut,
  adjustment,
  saleReturn,
  purchaseReturn;

  String get code => switch (this) {
        StockMovementType.opening => 'opening',
        StockMovementType.purchase => 'purchase',
        StockMovementType.sale => 'sale',
        StockMovementType.transferIn => 'transfer_in',
        StockMovementType.transferOut => 'transfer_out',
        StockMovementType.adjustment => 'adjustment',
        StockMovementType.saleReturn => 'sale_return',
        StockMovementType.purchaseReturn => 'purchase_return',
      };

  static StockMovementType fromCode(String value) => StockMovementType.values.firstWhere(
        (StockMovementType t) => t.code == value,
        orElse: () => throw ArgumentError('Unknown stock movement: $value'),
      );
}

class StockMovement {
  const StockMovement({
    required this.id,
    required this.organizationId,
    required this.warehouseId,
    required this.productId,
    required this.type,
    required this.quantity,
    required this.unitCost,
    required this.date,
    this.referenceType = '',
    this.referenceId,
    this.createdAt,
  });

  final String id;
  final String organizationId;
  final String warehouseId;
  final String productId;
  final StockMovementType type;
  final String quantity;
  final Money unitCost;
  final DateTime date;
  final String referenceType;
  final String? referenceId;
  final DateTime? createdAt;

  bool get isInflow => type == StockMovementType.opening ||
      type == StockMovementType.purchase ||
      type == StockMovementType.transferIn ||
      type == StockMovementType.saleReturn;

  Map<String, Object?> toMap() => <String, Object?>{
        'id': id,
        'organization_id': organizationId,
        'warehouse_id': warehouseId,
        'product_id': productId,
        'movement_type': type.code,
        'quantity': quantity,
        'unit_cost': unitCost.toString(),
        'total_cost': (unitCost * Decimal.parse(quantity)).toString(),
        'reference_type': referenceType,
        'reference_id': referenceId,
        'date': date.toIso8601String().substring(0, 10),
        'created_at': (createdAt ?? DateTime.now()).toIso8601String(),
      };

  factory StockMovement.fromMap(Map<String, Object?> map) => StockMovement(
        id: map['id'] as String,
        organizationId: map['organization_id'] as String,
        warehouseId: map['warehouse_id'] as String,
        productId: map['product_id'] as String,
        type: StockMovementType.fromCode(map['movement_type'] as String),
        quantity: (map['quantity'] as String?) ?? '0',
        unitCost: moneyFromMap(map, 'unit_cost', 'SAR'),
        date: DateTime.parse(map['date'] as String),
        referenceType: (map['reference_type'] as String?) ?? '',
        referenceId: map['reference_id'] as String?,
        createdAt: map['created_at'] == null
            ? null
            : DateTime.parse(map['created_at'] as String),
      );
}

enum DocumentKind {
  salesInvoice,
  quotation,
  salesOrder,
  creditNote,
  purchaseBill,
  purchaseOrder,
  debitNote;

  String get code => switch (this) {
        DocumentKind.salesInvoice => 'sales_invoice',
        DocumentKind.quotation => 'quotation',
        DocumentKind.salesOrder => 'sales_order',
        DocumentKind.creditNote => 'credit_note',
        DocumentKind.purchaseBill => 'purchase_bill',
        DocumentKind.purchaseOrder => 'purchase_order',
        DocumentKind.debitNote => 'debit_note',
      };

  bool get isSales => this == DocumentKind.salesInvoice ||
      this == DocumentKind.salesOrder ||
      this == DocumentKind.creditNote;

  bool get isPurchase => this == DocumentKind.purchaseBill ||
      this == DocumentKind.purchaseOrder ||
      this == DocumentKind.debitNote;

  /// Draft/order documents do not post financial journals until confirmed.
  bool get affectsLedger => this == DocumentKind.salesInvoice ||
      this == DocumentKind.creditNote ||
      this == DocumentKind.purchaseBill ||
      this == DocumentKind.debitNote;

  static DocumentKind fromCode(String value) => DocumentKind.values.firstWhere(
        (DocumentKind k) => k.code == value,
        orElse: () => throw ArgumentError('Unknown document kind: $value'),
      );
}

enum DocumentStatus { draft, confirmed, paid, cancelled }

class DocumentLine {
  const DocumentLine({
    required this.id,
    required this.documentId,
    required this.lineNo,
    this.productId,
    required this.description,
    required this.quantity,
    required this.unitPrice,
    required this.discountPercent,
    required this.taxRateId,
    this.taxAmount,
    this.lineTotal,
    this.accountId,
  });

  final String id;
  final String documentId;
  final int lineNo;
  final String? productId;
  final String description;
  final String quantity;
  final Money unitPrice;
  final String discountPercent;
  final String? taxRateId;
  final Money? taxAmount;
  final Money? lineTotal;
  final String? accountId;

  Map<String, Object?> toMap() => <String, Object?>{
        'id': id,
        'document_id': documentId,
        'line_no': lineNo,
        'product_id': productId,
        'description': description,
        'quantity': quantity,
        'unit_price': unitPrice.toString(),
        'discount_percent': discountPercent,
        'tax_rate_id': taxRateId,
        'tax_amount': taxAmount?.toString(),
        'line_total': lineTotal?.toString(),
        'account_id': accountId,
      };

  factory DocumentLine.fromMap(Map<String, Object?> map) => DocumentLine(
        id: map['id'] as String,
        documentId: map['document_id'] as String,
        lineNo: (map['line_no'] as int?) ?? 1,
        productId: map['product_id'] as String?,
        description: (map['description'] as String?) ?? '',
        quantity: (map['quantity'] as String?) ?? '0',
        unitPrice: moneyFromMap(map, 'unit_price', 'SAR'),
        discountPercent: (map['discount_percent'] as String?) ?? '0',
        taxRateId: map['tax_rate_id'] as String?,
        taxAmount: Money.tryParse(map['tax_amount'] as String?, 'SAR'),
        lineTotal: Money.tryParse(map['line_total'] as String?, 'SAR'),
        accountId: map['account_id'] as String?,
      );
}

class BusinessDocument {
  const BusinessDocument({
    required this.id,
    required this.organizationId,
    required this.kind,
    required this.number,
    required this.contactId,
    required this.date,
    required this.currency,
    this.dueDate,
    this.status = DocumentStatus.draft,
    this.branchId,
    this.warehouseId,
    this.subtotal,
    this.discountAmount,
    this.taxAmount,
    this.total,
    this.amountPaid,
    this.exchangeRate,
    this.journalEntryId,
    this.notes = '',
    this.idempotencyKey = '',
    this.createdBy = '',
    this.createdAt,
    this.lines = const <DocumentLine>[],
  });

  final String id;
  final String organizationId;
  final DocumentKind kind;
  final String number;
  final String contactId;
  final DateTime date;
  final DateTime? dueDate;
  final DocumentStatus status;
  final String? branchId;
  final String? warehouseId;
  final String currency;
  final Money? subtotal;
  final Money? discountAmount;
  final Money? taxAmount;
  final Money? total;
  final Money? amountPaid;
  final String? exchangeRate;
  final String? journalEntryId;
  final String notes;
  final String idempotencyKey;
  final String createdBy;
  final DateTime? createdAt;
  final List<DocumentLine> lines;

  Money get outstanding =>
      (total ?? Money.zero(currency)) - (amountPaid ?? Money.zero(currency));

  Map<String, Object?> toMap() => <String, Object?>{
        'id': id,
        'organization_id': organizationId,
        'kind': kind.code,
        'number': number,
        'contact_id': contactId,
        'date': date.toIso8601String().substring(0, 10),
        'due_date': dueDate?.toIso8601String().substring(0, 10),
        'status': status.name,
        'branch_id': branchId,
        'warehouse_id': warehouseId,
        'currency': currency,
        'subtotal': subtotal?.toString(),
        'discount_amount': discountAmount?.toString(),
        'tax_amount': taxAmount?.toString(),
        'total': total?.toString(),
        'amount_paid': amountPaid?.toString(),
        'exchange_rate': exchangeRate,
        'journal_entry_id': journalEntryId,
        'notes': notes,
        'idempotency_key': idempotencyKey,
        'created_by': createdBy,
        'created_at': (createdAt ?? DateTime.now()).toIso8601String(),
      };

  factory BusinessDocument.fromMap(
    Map<String, Object?> map, {
    List<DocumentLine> lines = const <DocumentLine>[],
  }) {
    final String currency = (map['currency'] as String?) ?? 'SAR';
    return BusinessDocument(
      id: map['id'] as String,
      organizationId: map['organization_id'] as String,
      kind: DocumentKind.fromCode(map['kind'] as String),
      number: map['number'] as String,
      contactId: map['contact_id'] as String,
      date: DateTime.parse(map['date'] as String),
      dueDate: map['due_date'] == null
          ? null
          : DateTime.parse(map['due_date'] as String),
      status: DocumentStatus.values.firstWhere(
        (DocumentStatus s) => s.name == map['status'],
        orElse: () => DocumentStatus.draft,
      ),
      branchId: map['branch_id'] as String?,
      warehouseId: map['warehouse_id'] as String?,
      currency: currency,
      subtotal: Money.tryParse(map['subtotal'] as String?, currency),
      discountAmount: Money.tryParse(map['discount_amount'] as String?, currency),
      taxAmount: Money.tryParse(map['tax_amount'] as String?, currency),
      total: Money.tryParse(map['total'] as String?, currency),
      amountPaid: Money.tryParse(map['amount_paid'] as String?, currency),
      exchangeRate: map['exchange_rate'] as String?,
      journalEntryId: map['journal_entry_id'] as String?,
      notes: (map['notes'] as String?) ?? '',
      idempotencyKey: (map['idempotency_key'] as String?) ?? '',
      createdBy: (map['created_by'] as String?) ?? '',
      createdAt: map['created_at'] == null
          ? null
          : DateTime.parse(map['created_at'] as String),
      lines: lines,
    );
  }
}

enum PaymentKind { receipt, payment }

class Payment {
  const Payment({
    required this.id,
    required this.organizationId,
    required this.kind,
    required this.contactId,
    required this.date,
    required this.amount,
    required this.cashAccountId,
    this.documentId,
    this.currency = 'SAR',
    this.journalEntryId,
    this.reference = '',
    this.notes = '',
    this.idempotencyKey = '',
    this.createdAt,
  });

  final String id;
  final String organizationId;
  final PaymentKind kind;
  final String contactId;
  final DateTime date;
  final Money amount;
  final String cashAccountId;
  final String? documentId;
  final String currency;
  final String? journalEntryId;
  final String reference;
  final String notes;
  final String idempotencyKey;
  final DateTime? createdAt;

  Map<String, Object?> toMap() => <String, Object?>{
        'id': id,
        'organization_id': organizationId,
        'kind': kind.name,
        'contact_id': contactId,
        'date': date.toIso8601String().substring(0, 10),
        'amount': amount.toString(),
        'currency': currency,
        'cash_account_id': cashAccountId,
        'document_id': documentId,
        'journal_entry_id': journalEntryId,
        'reference': reference,
        'notes': notes,
        'idempotency_key': idempotencyKey,
        'created_at': (createdAt ?? DateTime.now()).toIso8601String(),
      };

  factory Payment.fromMap(Map<String, Object?> map) {
    final String currency = (map['currency'] as String?) ?? 'SAR';
    return Payment(
      id: map['id'] as String,
      organizationId: map['organization_id'] as String,
      kind: map['kind'] == 'payment' ? PaymentKind.payment : PaymentKind.receipt,
      contactId: map['contact_id'] as String,
      date: DateTime.parse(map['date'] as String),
      amount: moneyFromMap(map, 'amount', currency),
      cashAccountId: map['cash_account_id'] as String,
      documentId: map['document_id'] as String?,
      currency: currency,
      journalEntryId: map['journal_entry_id'] as String?,
      reference: (map['reference'] as String?) ?? '',
      notes: (map['notes'] as String?) ?? '',
      idempotencyKey: (map['idempotency_key'] as String?) ?? '',
      createdAt: map['created_at'] == null
          ? null
          : DateTime.parse(map['created_at'] as String),
    );
  }
}

enum CashAccountKind { cash, bank, pettyCash }

class CashAccount {
  const CashAccount({
    required this.id,
    required this.organizationId,
    required this.name,
    required this.accountId,
    this.kind = CashAccountKind.cash,
    this.currency = 'SAR',
    this.accountNumber = '',
    this.isActive = true,
  });

  final String id;
  final String organizationId;
  final String name;
  final String accountId;
  final CashAccountKind kind;
  final String currency;
  final String accountNumber;
  final bool isActive;

  Map<String, Object?> toMap() => <String, Object?>{
        'id': id,
        'organization_id': organizationId,
        'name': name,
        'account_id': accountId,
        'kind': kind.name,
        'currency': currency,
        'account_number': accountNumber,
        'is_active': isActive ? 1 : 0,
      };

  factory CashAccount.fromMap(Map<String, Object?> map) => CashAccount(
        id: map['id'] as String,
        organizationId: map['organization_id'] as String,
        name: map['name'] as String,
        accountId: map['account_id'] as String,
        kind: CashAccountKind.values.firstWhere(
          (CashAccountKind k) => k.name == map['kind'],
          orElse: () => CashAccountKind.cash,
        ),
        currency: (map['currency'] as String?) ?? 'SAR',
        accountNumber: (map['account_number'] as String?) ?? '',
        isActive: (map['is_active'] as int?) != 0,
      );
}
