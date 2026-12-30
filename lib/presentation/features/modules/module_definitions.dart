// ignore_for_file: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:muss/core/l10n/app_localizations.dart';
import 'package:muss/core/money/money.dart';
import 'package:muss/core/storage/storage.dart';
import 'package:muss/core/utils/id.dart';
import 'package:muss/domain/entities/commerce.dart';
import 'package:muss/domain/entities/organization.dart';
import 'package:muss/presentation/features/modules/module_screen.dart';
import 'package:muss/presentation/features/dashboard/dashboard_workflows.dart';
import 'package:muss/presentation/features/workflows/workflow_dialogs.dart';
import 'package:muss/presentation/providers/app_providers.dart';
import 'package:muss/presentation/widgets/ui_kit.dart';

ModuleField _nameField([String Function(AppStrings s)? label]) => ModuleField(
  key: 'name',
  label: label ?? (AppStrings s) => s.name,
  required: true,
);

ModuleField _activeField() => const ModuleField(
  key: 'is_active',
  label: _activeLabel,
  type: ModuleFieldType.boolean,
  defaultValue: 1,
);

String _activeLabel(AppStrings s) => s.active;

ModuleField _notesField() => ModuleField(
  key: 'notes',
  label: (AppStrings s) => s.notes,
  type: ModuleFieldType.multiline,
);

Future<void> _updateStatus(
  BuildContext context,
  WidgetRef ref,
  String table,
  Map<String, Object?>? row,
  String status,
  String action,
) async {
  if (row == null) return;
  final AppStrings s = AppLocalizations.of(context);
  try {
    final Storage storage = await ref.read(storageProvider.future);
    final Organization? org = await ref.read(activeOrganizationProvider.future);
    if (org == null) return;
    await storage.transaction((StorageExecutor tx) async {
      await tx.update(
        table,
        <String, Object?>{'status': status},
        where: 'id = ? AND organization_id = ?',
        whereArgs: <Object?>[row['id'], org.id],
      );
      await tx.insert('audit_logs', <String, Object?>{
        'id': const IdGenerator().newId(),
        'organization_id': org.id,
        'actor_user_id': ref.read(currentUserProvider)?.id ?? '',
        'action': action,
        'entity_type': table,
        'entity_id': row['id'],
        'before_json': '',
        'after_json': '{"status":"$status"}',
        'created_at': DateTime.now().toUtc().toIso8601String(),
      });
    });
    if (!context.mounted) return;
    ref.read(dataRevisionProvider.notifier).bump();
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(s.updatedSuccessfully)));
  } catch (error) {
    if (context.mounted) showFailure(context, error);
  }
}

final ModuleDefinition brandsDefinition = ModuleDefinition(
  id: 'brands',
  table: 'brands',
  title: (AppStrings s) => s.brands,
  icon: Icons.sell_outlined,
  titleField: 'name',
  subtitleFields: const <String>['code'],
  searchFields: const <String>['name', 'code'],
  fields: <ModuleField>[
    _nameField(),
    ModuleField(key: 'code', label: (AppStrings s) => s.code),
    _activeField(),
  ],
);

final ModuleDefinition unitsDefinition = ModuleDefinition(
  id: 'units',
  table: 'units',
  title: (AppStrings s) => s.units,
  icon: Icons.straighten_outlined,
  titleField: 'name',
  subtitleFields: const <String>['symbol'],
  searchFields: const <String>['name', 'symbol'],
  fields: <ModuleField>[
    _nameField(),
    ModuleField(key: 'symbol', label: (AppStrings s) => s.symbol),
    _activeField(),
  ],
);

final ModuleDefinition categoriesDefinition = ModuleDefinition(
  id: 'product_categories',
  table: 'product_categories',
  title: (AppStrings s) => s.categories,
  icon: Icons.category_outlined,
  titleField: 'name',
  searchFields: const <String>['name'],
  fields: <ModuleField>[
    _nameField(),
    ModuleField(
      key: 'parent_id',
      label: (AppStrings s) => s.category,
      lookupTable: 'product_categories',
      lookupLabel: 'name',
    ),
  ],
);

final ModuleDefinition variantsDefinition = ModuleDefinition(
  id: 'product_variants',
  table: 'product_variants',
  title: (AppStrings s) => s.variants,
  icon: Icons.dashboard_customize_outlined,
  titleField: 'name',
  subtitleFields: const <String>['product_id', 'sku', 'barcode'],
  searchFields: const <String>['name', 'sku', 'barcode'],
  fields: <ModuleField>[
    ModuleField(
      key: 'product_id',
      label: (AppStrings s) => s.product,
      required: true,
      lookupTable: 'products',
      lookupLabel: 'name',
    ),
    _nameField((AppStrings s) => s.variant),
    ModuleField(key: 'sku', label: (AppStrings s) => s.sku),
    ModuleField(key: 'barcode', label: (AppStrings s) => s.barcode),
    ModuleField(
      key: 'sale_price',
      label: (AppStrings s) => s.salePrice,
      type: ModuleFieldType.money,
    ),
    ModuleField(
      key: 'purchase_price',
      label: (AppStrings s) => s.purchasePrice,
      type: ModuleFieldType.money,
    ),
    _activeField(),
  ],
  defaults: const <String, Object?>{'attributes_json': '{}'},
);

final ModuleDefinition posDevicesDefinition = ModuleDefinition(
  id: 'pos_devices',
  table: 'pos_devices',
  title: (AppStrings s) => s.posDevices,
  icon: Icons.devices_other_outlined,
  titleField: 'name',
  subtitleFields: const <String>['code', 'printer_name', 'branch_id'],
  searchFields: const <String>['name', 'code', 'printer_name'],
  fields: <ModuleField>[
    _nameField((AppStrings s) => s.device),
    ModuleField(key: 'code', label: (AppStrings s) => s.deviceCode),
    ModuleField(
      key: 'branch_id',
      label: (AppStrings s) => s.branch,
      lookupTable: 'branches',
      lookupWhere: 'is_active = 1',
    ),
    ModuleField(key: 'printer_name', label: (AppStrings s) => s.defaultPrinter),
    _activeField(),
  ],
  defaults: const <String, Object?>{'is_active': 1},
  permissionView: Permissions.salesView,
  permissionManage: Permissions.salesCreate,
);

final ModuleDefinition posSessionsDefinition = ModuleDefinition(
  id: 'pos_sessions',
  table: 'pos_sessions',
  title: (AppStrings s) => s.salesSessions,
  subtitle: (AppStrings s) => s.sessionInfo,
  icon: Icons.point_of_sale_outlined,
  titleField: 'cashier_name',
  subtitleFields: const <String>[
    'terminal_name',
    'status',
    'opened_at',
    'closed_at',
  ],
  amountField: 'opening_balance',
  statusField: 'status',
  orderBy: 'opened_at DESC',
  searchFields: const <String>[
    'cashier_name',
    'terminal_name',
    'status',
    'opened_at',
  ],
  fields: <ModuleField>[
    ModuleField(key: 'cashier_name', label: (AppStrings s) => s.cashierName),
    ModuleField(key: 'terminal_name', label: (AppStrings s) => s.terminalName),
    ModuleField(
      key: 'branch_id',
      label: (AppStrings s) => s.branch,
      lookupTable: 'branches',
    ),
    ModuleField(
      key: 'opening_balance',
      label: (AppStrings s) => s.openingBalance,
      type: ModuleFieldType.money,
    ),
    ModuleField(
      key: 'expected_cash',
      label: (AppStrings s) => s.expectedCash,
      type: ModuleFieldType.money,
    ),
    ModuleField(
      key: 'counted_cash',
      label: (AppStrings s) => s.countedCash,
      type: ModuleFieldType.money,
    ),
    ModuleField(
      key: 'difference',
      label: (AppStrings s) => s.differenceLabel,
      type: ModuleFieldType.money,
    ),
    ModuleField(
      key: 'status',
      label: (AppStrings s) => s.status,
      type: ModuleFieldType.select,
      options: const <ModuleFieldOption>[
        ModuleFieldOption('open', 'Open', labelAr: 'مفتوح'),
        ModuleFieldOption('closed', 'Closed', labelAr: 'مغلق'),
      ],
    ),
    ModuleField(key: 'opened_at', label: (AppStrings s) => s.openedAt),
    ModuleField(key: 'closed_at', label: (AppStrings s) => s.closedAt),
    _notesField(),
  ],
  canEdit: false,
  canDelete: false,
  addLabel: (AppStrings s) => s.openSession,
  onCreate: (BuildContext context, WidgetRef ref) =>
      showOpenPosSessionDialog(context, ref),
  actions: <ModuleAction>[
    ModuleAction(
      label: (AppStrings s) => s.closeSession,
      icon: Icons.lock_outline,
      run:
          (
            BuildContext context,
            WidgetRef ref,
            Map<String, Object?>? row,
          ) async {
            if (row == null) return;
            await showClosePosSessionDialog(context, ref, row);
          },
    ),
  ],
  permissionView: Permissions.salesView,
  permissionManage: Permissions.salesCreate,
);

final ModuleDefinition stockTransfersDefinition = ModuleDefinition(
  id: 'stock_transfers',
  table: 'stock_transfers',
  title: (AppStrings s) => s.stockTransfers,
  subtitle: (AppStrings s) => s.stockTransferHint,
  icon: Icons.swap_horiz_outlined,
  titleField: 'number',
  subtitleFields: const <String>[
    'date',
    'product_id',
    'from_warehouse_id',
    'to_warehouse_id',
    'quantity',
  ],
  orderBy: 'date DESC, created_at DESC',
  searchFields: const <String>['number', 'date', 'notes'],
  fields: <ModuleField>[
    ModuleField(key: 'number', label: (AppStrings s) => s.number),
    ModuleField(
      key: 'date',
      label: (AppStrings s) => s.date,
      type: ModuleFieldType.date,
    ),
    ModuleField(
      key: 'from_warehouse_id',
      label: (AppStrings s) => s.fromWarehouse,
      lookupTable: 'warehouses',
    ),
    ModuleField(
      key: 'to_warehouse_id',
      label: (AppStrings s) => s.toWarehouse,
      lookupTable: 'warehouses',
    ),
    ModuleField(
      key: 'product_id',
      label: (AppStrings s) => s.product,
      lookupTable: 'products',
    ),
    ModuleField(key: 'quantity', label: (AppStrings s) => s.quantity),
    ModuleField(
      key: 'unit_cost',
      label: (AppStrings s) => s.unitCost,
      type: ModuleFieldType.money,
    ),
    _notesField(),
  ],
  canEdit: false,
  canDelete: false,
  addLabel: (AppStrings s) => s.stockTransfer,
  onCreate: (BuildContext context, WidgetRef ref) =>
      showStockTransferDialog(context, ref),
);

final ModuleDefinition stockAdjustmentsDefinition = ModuleDefinition(
  id: 'stock_adjustments',
  table: 'stock_adjustments',
  title: (AppStrings s) => s.stockAdjustments,
  subtitle: (AppStrings s) => s.stockAdjustmentHint,
  icon: Icons.tune_outlined,
  titleField: 'number',
  subtitleFields: const <String>[
    'date',
    'product_id',
    'warehouse_id',
    'quantity_change',
    'reason',
  ],
  amountField: 'value_change',
  orderBy: 'date DESC, created_at DESC',
  searchFields: const <String>['number', 'date', 'reason', 'notes'],
  fields: <ModuleField>[
    ModuleField(key: 'number', label: (AppStrings s) => s.number),
    ModuleField(
      key: 'date',
      label: (AppStrings s) => s.date,
      type: ModuleFieldType.date,
    ),
    ModuleField(
      key: 'warehouse_id',
      label: (AppStrings s) => s.warehouse,
      lookupTable: 'warehouses',
    ),
    ModuleField(
      key: 'product_id',
      label: (AppStrings s) => s.product,
      lookupTable: 'products',
    ),
    ModuleField(
      key: 'quantity_change',
      label: (AppStrings s) => s.quantityChange,
    ),
    ModuleField(
      key: 'unit_cost',
      label: (AppStrings s) => s.unitCost,
      type: ModuleFieldType.money,
    ),
    ModuleField(
      key: 'value_change',
      label: (AppStrings s) => s.amount,
      type: ModuleFieldType.money,
    ),
    ModuleField(key: 'reason', label: (AppStrings s) => s.reason),
    _notesField(),
  ],
  canEdit: false,
  canDelete: false,
  addLabel: (AppStrings s) => s.stockAdjustments,
  onCreate: (BuildContext context, WidgetRef ref) =>
      showStockAdjustmentDialog(context, ref),
);

final ModuleDefinition stockCountsDefinition = ModuleDefinition(
  id: 'stock_counts',
  table: 'stock_counts',
  title: (AppStrings s) => s.stocktaking,
  subtitle: (AppStrings s) => s.stockCountHint,
  icon: Icons.fact_check_outlined,
  titleField: 'number',
  subtitleFields: const <String>[
    'date',
    'product_id',
    'warehouse_id',
    'system_quantity',
    'counted_quantity',
    'difference',
  ],
  orderBy: 'date DESC, created_at DESC',
  searchFields: const <String>['number', 'date', 'notes'],
  fields: <ModuleField>[
    ModuleField(key: 'number', label: (AppStrings s) => s.number),
    ModuleField(
      key: 'date',
      label: (AppStrings s) => s.date,
      type: ModuleFieldType.date,
    ),
    ModuleField(
      key: 'warehouse_id',
      label: (AppStrings s) => s.warehouse,
      lookupTable: 'warehouses',
    ),
    ModuleField(
      key: 'product_id',
      label: (AppStrings s) => s.product,
      lookupTable: 'products',
    ),
    ModuleField(
      key: 'system_quantity',
      label: (AppStrings s) => s.systemQuantity,
    ),
    ModuleField(
      key: 'counted_quantity',
      label: (AppStrings s) => s.countedQuantity,
    ),
    ModuleField(key: 'difference', label: (AppStrings s) => s.differenceLabel),
    _notesField(),
  ],
  canEdit: false,
  canDelete: false,
  addLabel: (AppStrings s) => s.stocktaking,
  onCreate: (BuildContext context, WidgetRef ref) =>
      showStockCountDialog(context, ref),
);

final ModuleDefinition stockMovementsDefinition = ModuleDefinition(
  id: 'stock_movements',
  table: 'stock_movements',
  title: (AppStrings s) => s.stockMovements,
  icon: Icons.sync_alt_outlined,
  titleField: 'movement_type',
  subtitleFields: const <String>[
    'date',
    'product_id',
    'warehouse_id',
    'quantity',
    'unit_cost',
    'total_cost',
    'reference_type',
  ],
  searchFields: const <String>['movement_type', 'reference_type', 'date'],
  orderBy: 'date DESC, created_at DESC',
  fields: <ModuleField>[
    ModuleField(
      key: 'date',
      label: (AppStrings s) => s.date,
      type: ModuleFieldType.date,
    ),
    ModuleField(key: 'movement_type', label: (AppStrings s) => s.movementType),
    ModuleField(
      key: 'product_id',
      label: (AppStrings s) => s.product,
      lookupTable: 'products',
    ),
    ModuleField(
      key: 'warehouse_id',
      label: (AppStrings s) => s.warehouse,
      lookupTable: 'warehouses',
    ),
    ModuleField(key: 'quantity', label: (AppStrings s) => s.quantity),
    ModuleField(
      key: 'unit_cost',
      label: (AppStrings s) => s.unitCost,
      type: ModuleFieldType.money,
    ),
    ModuleField(
      key: 'total_cost',
      label: (AppStrings s) => s.totalCost,
      type: ModuleFieldType.money,
    ),
    ModuleField(key: 'reference_type', label: (AppStrings s) => s.reference),
  ],
  canCreate: false,
  canEdit: false,
  canDelete: false,
);

final ModuleDefinition stockLotsDefinition = ModuleDefinition(
  id: 'stock_lots',
  table: 'stock_lots',
  title: (AppStrings s) => s.expiryTracking,
  icon: Icons.event_available_outlined,
  titleField: 'product_id',
  subtitleFields: const <String>[
    'warehouse_id',
    'expiry_date',
    'quantity_remaining',
    'unit_cost',
    'received_date',
  ],
  searchFields: const <String>['expiry_date', 'received_date'],
  orderBy: 'expiry_date ASC',
  fields: <ModuleField>[
    ModuleField(
      key: 'product_id',
      label: (AppStrings s) => s.product,
      lookupTable: 'products',
    ),
    ModuleField(
      key: 'warehouse_id',
      label: (AppStrings s) => s.warehouse,
      lookupTable: 'warehouses',
    ),
    ModuleField(
      key: 'received_date',
      label: (AppStrings s) => s.issueDate,
      type: ModuleFieldType.date,
    ),
    ModuleField(
      key: 'expiry_date',
      label: (AppStrings s) => s.expiryDate,
      type: ModuleFieldType.date,
    ),
    ModuleField(
      key: 'quantity_remaining',
      label: (AppStrings s) => s.remaining,
    ),
    ModuleField(
      key: 'unit_cost',
      label: (AppStrings s) => s.unitCost,
      type: ModuleFieldType.money,
    ),
  ],
  canCreate: false,
  canEdit: false,
  canDelete: false,
);

final ModuleDefinition goodsReceiptsDefinition = ModuleDefinition(
  id: 'goods_receipts',
  table: 'goods_receipts',
  title: (AppStrings s) => s.goodsReceipts,
  subtitle: (AppStrings s) => s.goodsReceiptHint,
  icon: Icons.move_to_inbox_outlined,
  titleField: 'number',
  subtitleFields: const <String>[
    'date',
    'supplier_id',
    'warehouse_id',
    'product_id',
    'quantity',
    'unit_cost',
  ],
  orderBy: 'date DESC, created_at DESC',
  searchFields: const <String>['number', 'date', 'notes', 'status'],
  fields: <ModuleField>[
    ModuleField(key: 'number', label: (AppStrings s) => s.number),
    ModuleField(
      key: 'date',
      label: (AppStrings s) => s.date,
      type: ModuleFieldType.date,
    ),
    ModuleField(
      key: 'supplier_id',
      label: (AppStrings s) => s.supplier,
      lookupTable: 'contacts',
      lookupWhere: "kind = 'supplier'",
    ),
    ModuleField(
      key: 'warehouse_id',
      label: (AppStrings s) => s.warehouse,
      lookupTable: 'warehouses',
    ),
    ModuleField(
      key: 'product_id',
      label: (AppStrings s) => s.product,
      lookupTable: 'products',
    ),
    ModuleField(key: 'quantity', label: (AppStrings s) => s.quantity),
    ModuleField(
      key: 'unit_cost',
      label: (AppStrings s) => s.unitCost,
      type: ModuleFieldType.money,
    ),
    ModuleField(key: 'status', label: (AppStrings s) => s.status),
    _notesField(),
  ],
  canEdit: false,
  canDelete: false,
  addLabel: (AppStrings s) => s.goodsReceipts,
  onCreate: (BuildContext context, WidgetRef ref) =>
      showGoodsReceiptDialog(context, ref),
);

final ModuleDefinition financialTransfersDefinition = ModuleDefinition(
  id: 'financial_transfers',
  table: 'financial_transfers',
  title: (AppStrings s) => s.transfers,
  subtitle: (AppStrings s) => s.transferHint,
  icon: Icons.currency_exchange_outlined,
  titleField: 'number',
  subtitleFields: const <String>[
    'date',
    'from_cash_account_id',
    'to_cash_account_id',
    'description',
  ],
  amountField: 'amount',
  orderBy: 'date DESC, created_at DESC',
  searchFields: const <String>['number', 'date', 'description'],
  fields: <ModuleField>[
    ModuleField(key: 'number', label: (AppStrings s) => s.number),
    ModuleField(
      key: 'date',
      label: (AppStrings s) => s.date,
      type: ModuleFieldType.date,
    ),
    ModuleField(
      key: 'from_cash_account_id',
      label: (AppStrings s) => s.fromAccount,
      lookupTable: 'cash_accounts',
    ),
    ModuleField(
      key: 'to_cash_account_id',
      label: (AppStrings s) => s.toAccount,
      lookupTable: 'cash_accounts',
    ),
    ModuleField(
      key: 'amount',
      label: (AppStrings s) => s.amount,
      type: ModuleFieldType.money,
    ),
    ModuleField(key: 'currency', label: (AppStrings s) => s.currency),
    ModuleField(key: 'description', label: (AppStrings s) => s.description),
  ],
  canEdit: false,
  canDelete: false,
  addLabel: (AppStrings s) => s.transfers,
  onCreate: (BuildContext context, WidgetRef ref) =>
      showFinancialTransferDialog(context, ref),
  permissionView: Permissions.cashView,
  permissionManage: Permissions.cashManage,
);

ModuleDefinition _cashAccountDefinition({
  required String id,
  required String kind,
  required String Function(AppStrings s) title,
}) => ModuleDefinition(
  id: id,
  table: 'cash_accounts',
  title: title,
  icon: kind == 'bank'
      ? Icons.account_balance_outlined
      : Icons.account_balance_wallet_outlined,
  titleField: 'name',
  subtitleFields: const <String>['account_number', 'currency'],
  extraWhere: "kind = '$kind'",
  searchFields: const <String>['name', 'account_number'],
  fields: <ModuleField>[
    _nameField(),
    ModuleField(
      key: 'account_id',
      label: (AppStrings s) => s.linkedAccount,
      required: true,
      lookupTable: 'accounts',
      lookupLabel: 'name',
    ),
    ModuleField(
      key: 'account_number',
      label: (AppStrings s) => s.accountNumberLabel,
    ),
    ModuleField(key: 'currency', label: (AppStrings s) => s.currency),
    _activeField(),
  ],
  defaults: <String, Object?>{
    'kind': kind,
    'currency': defaultCurrencyCode,
    'is_active': 1,
  },
  permissionView: Permissions.cashView,
  permissionManage: Permissions.cashManage,
);

final ModuleDefinition cashboxesDefinition = _cashAccountDefinition(
  id: 'cashboxes',
  kind: 'cash',
  title: (AppStrings s) => s.cashboxes,
);

final ModuleDefinition bankAccountsDefinition = _cashAccountDefinition(
  id: 'bank_accounts',
  kind: 'bank',
  title: (AppStrings s) => s.bankAccounts,
);

ModuleDefinition voucherPaymentsDefinition(
  bool isReceipt, {
  String? id,
  String Function(AppStrings s)? title,
}) => ModuleDefinition(
  id: id ?? (isReceipt ? 'receipt_vouchers' : 'payment_vouchers'),
  table: 'payments',
  title:
      title ??
      (AppStrings s) => isReceipt ? s.receiptVouchers : s.paymentVouchers,
  icon: isReceipt ? Icons.call_received_outlined : Icons.call_made_outlined,
  titleField: 'date',
  subtitleFields: const <String>['contact_id', 'reference', 'notes'],
  amountField: 'amount',
  extraWhere:
      "kind = '${isReceipt ? PaymentKind.receipt.name : PaymentKind.payment.name}'",
  orderBy: 'date DESC, created_at DESC',
  searchFields: const <String>['reference', 'notes', 'date'],
  fields: <ModuleField>[
    ModuleField(
      key: 'date',
      label: (AppStrings s) => s.date,
      type: ModuleFieldType.date,
    ),
    ModuleField(
      key: 'amount',
      label: (AppStrings s) => s.amount,
      type: ModuleFieldType.money,
    ),
    ModuleField(
      key: 'contact_id',
      label: (AppStrings s) => isReceipt ? s.customer : s.supplier,
      lookupTable: 'contacts',
      lookupWhere:
          "kind = '${isReceipt ? ContactKind.customer.name : ContactKind.supplier.name}'",
    ),
    ModuleField(
      key: 'cash_account_id',
      label: (AppStrings s) => s.cashAccountId,
      lookupTable: 'cash_accounts',
    ),
    ModuleField(key: 'reference', label: (AppStrings s) => s.reference),
    _notesField(),
  ],
  canEdit: false,
  canDelete: false,
  addLabel: (AppStrings s) => isReceipt ? s.receivePayment : s.makePayment,
  onCreate: (BuildContext context, WidgetRef ref) => showPaymentWorkflow(
    context,
    ref,
    kind: isReceipt ? PaymentKind.receipt : PaymentKind.payment,
  ),
  permissionView: Permissions.cashView,
  permissionManage: Permissions.cashManage,
);

final ModuleDefinition customerPaymentsDefinition = voucherPaymentsDefinition(
  true,
  id: 'customer_payments',
  title: (AppStrings s) => s.customerPayments,
);

final ModuleDefinition supplierPaymentsDefinition = voucherPaymentsDefinition(
  false,
  id: 'supplier_payments',
  title: (AppStrings s) => s.supplierPayments,
);

final ModuleDefinition hrContractsDefinition = ModuleDefinition(
  id: 'hr_contracts',
  table: 'hr_contracts',
  title: (AppStrings s) => s.contracts,
  icon: Icons.description_outlined,
  titleField: 'contract_number',
  subtitleFields: const <String>[
    'employee_id',
    'start_date',
    'end_date',
    'status',
  ],
  amountField: 'salary',
  searchFields: const <String>['contract_number', 'notes'],
  fields: <ModuleField>[
    ModuleField(
      key: 'employee_id',
      label: (AppStrings s) => s.employee,
      required: true,
      lookupTable: 'employees',
      lookupLabel: 'name',
    ),
    ModuleField(
      key: 'contract_number',
      label: (AppStrings s) => s.contractNumber,
      required: true,
    ),
    ModuleField(
      key: 'start_date',
      label: (AppStrings s) => s.startDate,
      type: ModuleFieldType.date,
      required: true,
    ),
    ModuleField(
      key: 'end_date',
      label: (AppStrings s) => s.endDate,
      type: ModuleFieldType.date,
    ),
    ModuleField(
      key: 'salary',
      label: (AppStrings s) => s.salary,
      type: ModuleFieldType.money,
    ),
    ModuleField(
      key: 'status',
      label: (AppStrings s) => s.status,
      type: ModuleFieldType.select,
      options: const <ModuleFieldOption>[
        ModuleFieldOption('active', 'Active', labelAr: 'نشط'),
        ModuleFieldOption('ended', 'Ended', labelAr: 'منتهي'),
      ],
    ),
    _notesField(),
  ],
  defaults: const <String, Object?>{
    'currency': defaultCurrencyCode,
    'status': 'active',
  },
  permissionView: Permissions.payrollManage,
  permissionManage: Permissions.payrollManage,
);

final ModuleDefinition attendanceDefinition = ModuleDefinition(
  id: 'attendance_records',
  table: 'attendance_records',
  title: (AppStrings s) => s.attendance,
  icon: Icons.event_note_outlined,
  titleField: 'employee_id',
  subtitleFields: const <String>['date', 'check_in', 'check_out', 'status'],
  orderBy: 'date DESC',
  searchFields: const <String>['date', 'status', 'notes'],
  fields: <ModuleField>[
    ModuleField(
      key: 'employee_id',
      label: (AppStrings s) => s.employee,
      required: true,
      lookupTable: 'employees',
      lookupLabel: 'name',
    ),
    ModuleField(
      key: 'date',
      label: (AppStrings s) => s.date,
      type: ModuleFieldType.date,
      required: true,
    ),
    ModuleField(key: 'check_in', label: (AppStrings s) => s.checkIn),
    ModuleField(key: 'check_out', label: (AppStrings s) => s.checkOut),
    ModuleField(
      key: 'status',
      label: (AppStrings s) => s.attendanceStatus,
      type: ModuleFieldType.select,
      options: const <ModuleFieldOption>[
        ModuleFieldOption('present', 'Present', labelAr: 'حاضر'),
        ModuleFieldOption('absent', 'Absent', labelAr: 'غائب'),
        ModuleFieldOption('late', 'Late', labelAr: 'متأخر'),
        ModuleFieldOption('leave', 'On Leave', labelAr: 'في إجازة'),
      ],
    ),
    _notesField(),
  ],
  defaults: const <String, Object?>{'status': 'present'},
  permissionView: Permissions.payrollManage,
  permissionManage: Permissions.payrollManage,
);

final ModuleDefinition leavesDefinition = ModuleDefinition(
  id: 'leave_requests',
  table: 'leave_requests',
  title: (AppStrings s) => s.leaves,
  icon: Icons.beach_access_outlined,
  titleField: 'employee_id',
  subtitleFields: const <String>[
    'leave_type',
    'start_date',
    'end_date',
    'days',
    'status',
    'reason',
  ],
  orderBy: 'start_date DESC',
  searchFields: const <String>['leave_type', 'status', 'reason'],
  fields: <ModuleField>[
    ModuleField(
      key: 'employee_id',
      label: (AppStrings s) => s.employee,
      required: true,
      lookupTable: 'employees',
      lookupLabel: 'name',
    ),
    ModuleField(
      key: 'leave_type',
      label: (AppStrings s) => s.leaveType,
      type: ModuleFieldType.select,
      options: const <ModuleFieldOption>[
        ModuleFieldOption('annual', 'Annual', labelAr: 'سنوية'),
        ModuleFieldOption('sick', 'Sick', labelAr: 'مرضية'),
        ModuleFieldOption('unpaid', 'Unpaid', labelAr: 'بدون راتب'),
      ],
    ),
    ModuleField(
      key: 'start_date',
      label: (AppStrings s) => s.startDate,
      type: ModuleFieldType.date,
      required: true,
    ),
    ModuleField(
      key: 'end_date',
      label: (AppStrings s) => s.endDate,
      type: ModuleFieldType.date,
      required: true,
    ),
    ModuleField(key: 'days', label: (AppStrings s) => s.days),
    ModuleField(
      key: 'status',
      label: (AppStrings s) => s.status,
      type: ModuleFieldType.select,
      options: const <ModuleFieldOption>[
        ModuleFieldOption(
          'pending',
          'Pending Approval',
          labelAr: 'بانتظار الموافقة',
        ),
        ModuleFieldOption('approved', 'Approved', labelAr: 'موافق عليه'),
        ModuleFieldOption('rejected', 'Rejected', labelAr: 'مرفوض'),
      ],
    ),
    ModuleField(key: 'reason', label: (AppStrings s) => s.reason),
  ],
  defaults: const <String, Object?>{
    'leave_type': 'annual',
    'days': '1',
    'status': 'pending',
  },
  actions: <ModuleAction>[
    ModuleAction(
      label: (AppStrings s) => s.approveLeave,
      icon: Icons.check_circle_outline,
      run: (BuildContext context, WidgetRef ref, Map<String, Object?>? row) =>
          _updateStatus(
            context,
            ref,
            'leave_requests',
            row,
            'approved',
            'leave.approve',
          ),
    ),
    ModuleAction(
      label: (AppStrings s) => s.rejectLeave,
      icon: Icons.cancel_outlined,
      run: (BuildContext context, WidgetRef ref, Map<String, Object?>? row) =>
          _updateStatus(
            context,
            ref,
            'leave_requests',
            row,
            'rejected',
            'leave.reject',
          ),
    ),
  ],
  permissionView: Permissions.payrollManage,
  permissionManage: Permissions.payrollManage,
);

final ModuleDefinition employeeLoansDefinition = ModuleDefinition(
  id: 'employee_loans',
  table: 'employee_loans',
  title: (AppStrings s) => s.employeeLoans,
  icon: Icons.request_quote_outlined,
  titleField: 'employee_id',
  subtitleFields: const <String>[
    'date',
    'monthly_deduction',
    'remaining',
    'status',
    'notes',
  ],
  amountField: 'amount',
  orderBy: 'date DESC',
  searchFields: const <String>['date', 'status', 'notes'],
  fields: <ModuleField>[
    ModuleField(
      key: 'employee_id',
      label: (AppStrings s) => s.employee,
      required: true,
      lookupTable: 'employees',
      lookupLabel: 'name',
    ),
    ModuleField(
      key: 'date',
      label: (AppStrings s) => s.date,
      type: ModuleFieldType.date,
      required: true,
    ),
    ModuleField(
      key: 'amount',
      label: (AppStrings s) => s.amount,
      type: ModuleFieldType.money,
      required: true,
    ),
    ModuleField(
      key: 'monthly_deduction',
      label: (AppStrings s) => s.monthlyDeduction,
      type: ModuleFieldType.money,
    ),
    ModuleField(
      key: 'remaining',
      label: (AppStrings s) => s.remaining,
      type: ModuleFieldType.money,
    ),
    ModuleField(
      key: 'status',
      label: (AppStrings s) => s.status,
      type: ModuleFieldType.select,
      options: const <ModuleFieldOption>[
        ModuleFieldOption('active', 'Active', labelAr: 'نشط'),
        ModuleFieldOption('closed', 'Closed', labelAr: 'مغلق'),
      ],
    ),
    _notesField(),
  ],
  defaults: const <String, Object?>{'status': 'active'},
  permissionView: Permissions.payrollManage,
  permissionManage: Permissions.payrollManage,
);

final ModuleDefinition employeeAdvancesDefinition = ModuleDefinition(
  id: 'employee_advances',
  table: 'employee_advances',
  title: (AppStrings s) => s.advances,
  icon: Icons.handshake_outlined,
  titleField: 'employee_id',
  subtitleFields: const <String>['date', 'remaining', 'status', 'notes'],
  amountField: 'amount',
  orderBy: 'date DESC',
  searchFields: const <String>['date', 'status', 'notes'],
  fields: <ModuleField>[
    ModuleField(
      key: 'employee_id',
      label: (AppStrings s) => s.employee,
      required: true,
      lookupTable: 'employees',
      lookupLabel: 'name',
    ),
    ModuleField(
      key: 'date',
      label: (AppStrings s) => s.date,
      type: ModuleFieldType.date,
      required: true,
    ),
    ModuleField(
      key: 'amount',
      label: (AppStrings s) => s.amount,
      type: ModuleFieldType.money,
      required: true,
    ),
    ModuleField(
      key: 'remaining',
      label: (AppStrings s) => s.remaining,
      type: ModuleFieldType.money,
    ),
    ModuleField(
      key: 'status',
      label: (AppStrings s) => s.status,
      type: ModuleFieldType.select,
      options: const <ModuleFieldOption>[
        ModuleFieldOption('active', 'Active', labelAr: 'نشط'),
        ModuleFieldOption('closed', 'Closed', labelAr: 'مغلق'),
      ],
    ),
    _notesField(),
  ],
  defaults: const <String, Object?>{'status': 'active'},
  permissionView: Permissions.payrollManage,
  permissionManage: Permissions.payrollManage,
);

final ModuleDefinition departmentsDefinition = ModuleDefinition(
  id: 'departments',
  table: 'departments',
  title: (AppStrings s) => s.departments,
  icon: Icons.account_tree_outlined,
  titleField: 'name',
  subtitleFields: const <String>['code', 'manager_name'],
  searchFields: const <String>['name', 'code', 'manager_name'],
  fields: <ModuleField>[
    _nameField(),
    ModuleField(key: 'code', label: (AppStrings s) => s.code),
    ModuleField(key: 'manager_name', label: (AppStrings s) => s.managerName),
    _activeField(),
  ],
  defaults: const <String, Object?>{'is_active': 1},
  permissionView: Permissions.payrollManage,
  permissionManage: Permissions.payrollManage,
);

final ModuleDefinition payslipsDefinition = ModuleDefinition(
  id: 'payslips',
  table: 'payslips',
  title: (AppStrings s) => s.salaryTransactions,
  icon: Icons.receipt_long_outlined,
  titleField: 'employee_id',
  subtitleFields: const <String>['payroll_run_id', 'gross', 'deductions'],
  amountField: 'net',
  searchFields: const <String>[],
  fields: <ModuleField>[
    ModuleField(
      key: 'employee_id',
      label: (AppStrings s) => s.employee,
      lookupTable: 'employees',
      lookupLabel: 'name',
    ),
    ModuleField(
      key: 'payroll_run_id',
      label: (AppStrings s) => s.payroll,
      lookupTable: 'payroll_runs',
      lookupLabel: 'period_name',
    ),
    ModuleField(
      key: 'gross',
      label: (AppStrings s) => s.grossPay,
      type: ModuleFieldType.money,
    ),
    ModuleField(
      key: 'allowances',
      label: (AppStrings s) => s.allowances,
      type: ModuleFieldType.money,
    ),
    ModuleField(
      key: 'deductions',
      label: (AppStrings s) => s.deductions,
      type: ModuleFieldType.money,
    ),
    ModuleField(
      key: 'net',
      label: (AppStrings s) => s.netPay,
      type: ModuleFieldType.money,
    ),
  ],
  canCreate: false,
  canEdit: false,
  canDelete: false,
  permissionView: Permissions.payrollManage,
  permissionManage: Permissions.payrollManage,
);

final ModuleDefinition branchTransfersDefinition = ModuleDefinition(
  id: 'branch_transfers',
  table: 'branch_transfers',
  title: (AppStrings s) => s.branchTransfers,
  icon: Icons.compare_arrows_outlined,
  titleField: 'number',
  subtitleFields: const <String>[
    'date',
    'from_branch_id',
    'to_branch_id',
    'description',
    'status',
  ],
  amountField: 'amount',
  orderBy: 'date DESC',
  searchFields: const <String>['number', 'date', 'description', 'status'],
  fields: <ModuleField>[
    ModuleField(
      key: 'number',
      label: (AppStrings s) => s.referenceNumber,
      required: true,
    ),
    ModuleField(
      key: 'date',
      label: (AppStrings s) => s.date,
      type: ModuleFieldType.date,
      required: true,
    ),
    ModuleField(
      key: 'from_branch_id',
      label: (AppStrings s) => s.fromBranch,
      required: true,
      lookupTable: 'branches',
      lookupLabel: 'name',
    ),
    ModuleField(
      key: 'to_branch_id',
      label: (AppStrings s) => s.toBranch,
      required: true,
      lookupTable: 'branches',
      lookupLabel: 'name',
    ),
    ModuleField(
      key: 'amount',
      label: (AppStrings s) => s.amount,
      type: ModuleFieldType.money,
      required: true,
    ),
    ModuleField(key: 'description', label: (AppStrings s) => s.description),
    ModuleField(
      key: 'status',
      label: (AppStrings s) => s.status,
      type: ModuleFieldType.select,
      options: const <ModuleFieldOption>[
        ModuleFieldOption('completed', 'Completed', labelAr: 'مكتمل'),
        ModuleFieldOption('pending', 'Pending', labelAr: 'قيد الانتظار'),
        ModuleFieldOption('cancelled', 'Cancelled', labelAr: 'ملغي'),
      ],
    ),
  ],
  defaults: const <String, Object?>{'status': 'completed'},
  permissionView: Permissions.settingsManage,
  permissionManage: Permissions.settingsManage,
);

final ModuleDefinition auditLogsDefinition = ModuleDefinition(
  id: 'audit_logs',
  table: 'audit_logs',
  title: (AppStrings s) => s.activityLogs,
  icon: Icons.history_outlined,
  titleField: 'action',
  subtitleFields: const <String>[
    'entity_type',
    'entity_id',
    'actor_user_id',
    'created_at',
  ],
  orderBy: 'created_at DESC',
  searchFields: const <String>[
    'action',
    'entity_type',
    'entity_id',
    'actor_user_id',
  ],
  fields: <ModuleField>[
    ModuleField(key: 'created_at', label: (AppStrings s) => s.time),
    ModuleField(key: 'action', label: (AppStrings s) => s.actions),
    ModuleField(key: 'entity_type', label: (AppStrings s) => s.entityType),
    ModuleField(key: 'entity_id', label: (AppStrings s) => s.entityId),
    ModuleField(key: 'actor_user_id', label: (AppStrings s) => s.currentUser),
    ModuleField(key: 'after_json', label: (AppStrings s) => s.details),
  ],
  canCreate: false,
  canEdit: false,
  canDelete: false,
  permissionView: Permissions.auditView,
  permissionManage: Permissions.auditView,
);

final ModuleDefinition loginHistoryDefinition = ModuleDefinition(
  id: 'login_history',
  table: 'login_history',
  title: (AppStrings s) => s.loginHistory,
  icon: Icons.manage_history_outlined,
  titleField: 'email',
  subtitleFields: const <String>['created_at', 'device_info'],
  statusField: 'success',
  orderBy: 'created_at DESC',
  searchFields: const <String>['email', 'device_info', 'created_at'],
  fields: <ModuleField>[
    ModuleField(key: 'created_at', label: (AppStrings s) => s.time),
    ModuleField(key: 'email', label: (AppStrings s) => s.email),
    ModuleField(
      key: 'success',
      label: (AppStrings s) => s.status,
      type: ModuleFieldType.boolean,
    ),
    ModuleField(key: 'device_info', label: (AppStrings s) => s.deviceInfo),
  ],
  canCreate: false,
  canEdit: false,
  canDelete: false,
  permissionView: Permissions.auditView,
  permissionManage: Permissions.auditView,
);

final ModuleDefinition paymentMethodsDefinition = ModuleDefinition(
  id: 'payment_methods',
  table: 'payment_methods',
  title: (AppStrings s) => s.paymentMethods,
  icon: Icons.payments_outlined,
  titleField: 'name',
  subtitleFields: const <String>['kind', 'cash_account_id'],
  searchFields: const <String>['name', 'kind'],
  fields: <ModuleField>[
    _nameField((AppStrings s) => s.paymentMethodName),
    ModuleField(
      key: 'kind',
      label: (AppStrings s) => s.type,
      type: ModuleFieldType.select,
      options: const <ModuleFieldOption>[
        ModuleFieldOption('cash', 'Cash', labelAr: 'نقدي'),
        ModuleFieldOption('bank', 'Bank', labelAr: 'بنكي'),
        ModuleFieldOption('card', 'Card', labelAr: 'بطاقة'),
        ModuleFieldOption('other', 'Other', labelAr: 'أخرى'),
      ],
    ),
    ModuleField(
      key: 'cash_account_id',
      label: (AppStrings s) => s.account,
      lookupTable: 'cash_accounts',
    ),
    _activeField(),
  ],
  defaults: const <String, Object?>{'kind': 'cash', 'is_active': 1},
  permissionView: Permissions.settingsManage,
  permissionManage: Permissions.settingsManage,
);

final ModuleDefinition customFieldsDefinition = ModuleDefinition(
  id: 'custom_fields',
  table: 'custom_fields',
  title: (AppStrings s) => s.customFields,
  icon: Icons.text_fields_outlined,
  titleField: 'name',
  subtitleFields: const <String>['module', 'field_type', 'options'],
  searchFields: const <String>['name', 'module', 'field_type'],
  fields: <ModuleField>[
    ModuleField(
      key: 'module',
      label: (AppStrings s) => s.module,
      required: true,
    ),
    ModuleField(
      key: 'name',
      label: (AppStrings s) => s.fieldName,
      required: true,
    ),
    ModuleField(
      key: 'field_type',
      label: (AppStrings s) => s.fieldType,
      type: ModuleFieldType.select,
      options: const <ModuleFieldOption>[
        ModuleFieldOption('text', 'Text'),
        ModuleFieldOption('number', 'Number'),
        ModuleFieldOption('date', 'Date'),
        ModuleFieldOption('boolean', 'Yes/No'),
        ModuleFieldOption('select', 'Select'),
      ],
    ),
    ModuleField(key: 'options', label: (AppStrings s) => s.fieldOptions),
    ModuleField(
      key: 'is_required',
      label: (AppStrings s) => s.required,
      type: ModuleFieldType.boolean,
    ),
    _activeField(),
  ],
  defaults: const <String, Object?>{
    'field_type': 'text',
    'is_required': 0,
    'is_active': 1,
    'options': '',
  },
  permissionView: Permissions.settingsManage,
  permissionManage: Permissions.settingsManage,
);

final ModuleDefinition taxRatesDefinition = ModuleDefinition(
  id: 'tax_rates',
  table: 'tax_rates',
  title: (AppStrings s) => s.taxRates,
  icon: Icons.percent_outlined,
  titleField: 'name',
  subtitleFields: const <String>['rate', 'jurisdiction'],
  searchFields: const <String>['name', 'jurisdiction'],
  fields: <ModuleField>[
    _nameField(),
    ModuleField(
      key: 'rate',
      label: (AppStrings s) => s.taxRate,
      required: true,
    ),
    ModuleField(
      key: 'is_inclusive',
      label: (AppStrings s) => s.inclusive,
      type: ModuleFieldType.boolean,
    ),
    ModuleField(key: 'jurisdiction', label: (AppStrings s) => s.taxAuthority),
    _activeField(),
  ],
  defaults: const <String, Object?>{
    'is_inclusive': 0,
    'is_active': 1,
    'jurisdiction': '',
  },
  permissionView: Permissions.taxManage,
  permissionManage: Permissions.taxManage,
);

ModuleDefinition templateCategoryDefinition(
  String category,
  String Function(AppStrings s) title,
) => ModuleDefinition(
  id: 'shared_templates_$category',
  table: 'shared_templates',
  title: title,
  subtitle: (AppStrings s) => s.templatesHint,
  icon: Icons.description_outlined,
  titleField: 'name',
  subtitleFields: const <String>['content'],
  extraWhere: "category = '$category'",
  orderBy: 'is_default DESC, name ASC',
  searchFields: const <String>['name', 'content'],
  fields: <ModuleField>[
    _nameField((AppStrings s) => s.templateName),
    ModuleField(
      key: 'content',
      label: (AppStrings s) => s.templateContent,
      type: ModuleFieldType.multiline,
    ),
    ModuleField(
      key: 'is_default',
      label: (AppStrings s) => s.defaultTemplateLabel,
      type: ModuleFieldType.boolean,
    ),
  ],
  defaults: <String, Object?>{'category': category, 'is_default': 0},
  addLabel: (AppStrings s) => s.addTemplate,
  permissionView: Permissions.settingsManage,
  permissionManage: Permissions.settingsManage,
);
