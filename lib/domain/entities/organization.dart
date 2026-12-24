import 'dart:convert';

import 'package:muss/core/money/money.dart';

enum InventoryValuationMethod { fifo, weightedAverage }

class Organization {
  const Organization({
    required this.id,
    required this.name,
    this.baseCurrency = 'SAR',
    this.functionalCurrency = 'SAR',
    this.taxId = '',
    this.defaultValuation = InventoryValuationMethod.weightedAverage,
    this.allowNegativeStock = false,
    this.roundingMode = RoundingMode.halfUp,
    this.createdAt,
  });

  final String id;
  final String name;
  final String baseCurrency;
  final String functionalCurrency;
  final String taxId;
  final InventoryValuationMethod defaultValuation;
  final bool allowNegativeStock;
  final RoundingMode roundingMode;
  final DateTime? createdAt;

  Map<String, Object?> toMap() => <String, Object?>{
    'id': id,
    'name': name,
    'base_currency': baseCurrency,
    'functional_currency': functionalCurrency,
    'tax_id': taxId,
    'default_inventory_valuation': defaultValuation.name,
    'allow_negative_stock': allowNegativeStock ? 1 : 0,
    'rounding_mode': roundingMode.name,
    'created_at': (createdAt ?? DateTime.now()).toIso8601String(),
  };

  factory Organization.fromMap(Map<String, Object?> map) => Organization(
    id: map['id'] as String,
    name: map['name'] as String,
    baseCurrency: (map['base_currency'] as String?) ?? 'SAR',
    functionalCurrency: (map['functional_currency'] as String?) ?? 'SAR',
    taxId: (map['tax_id'] as String?) ?? '',
    defaultValuation: map['default_inventory_valuation'] == 'fifo'
        ? InventoryValuationMethod.fifo
        : InventoryValuationMethod.weightedAverage,
    allowNegativeStock: (map['allow_negative_stock'] as int?) == 1,
    roundingMode: map['rounding_mode'] == 'halfEven'
        ? RoundingMode.halfEven
        : RoundingMode.halfUp,
    createdAt: map['created_at'] == null
        ? null
        : DateTime.parse(map['created_at'] as String),
  );
}

class Branch {
  const Branch({
    required this.id,
    required this.organizationId,
    required this.name,
    this.code = '',
    this.isActive = true,
  });

  final String id;
  final String organizationId;
  final String name;
  final String code;
  final bool isActive;

  Map<String, Object?> toMap() => <String, Object?>{
    'id': id,
    'organization_id': organizationId,
    'name': name,
    'code': code,
    'is_active': isActive ? 1 : 0,
  };

  factory Branch.fromMap(Map<String, Object?> map) => Branch(
    id: map['id'] as String,
    organizationId: map['organization_id'] as String,
    name: map['name'] as String,
    code: (map['code'] as String?) ?? '',
    isActive: (map['is_active'] as int?) != 0,
  );
}

/// Granular permission identifiers. Format: `<resource>.<action>`.
abstract final class Permissions {
  static const String dashboardView = 'dashboard.view';
  static const String accountView = 'accounts.view';
  static const String accountManage = 'accounts.manage';
  static const String journalView = 'journal.view';
  static const String journalCreate = 'journal.create';
  static const String journalApprove = 'journal.approve';
  static const String journalPost = 'journal.post';
  static const String journalReversal = 'journal.reversal';
  static const String salesView = 'sales.view';
  static const String salesCreate = 'sales.create';
  static const String salesEdit = 'sales.edit';
  static const String purchaseView = 'purchases.view';
  static const String purchaseCreate = 'purchases.create';
  static const String inventoryView = 'inventory.view';
  static const String inventoryManage = 'inventory.manage';
  static const String cashView = 'cash.view';
  static const String cashManage = 'cash.manage';
  static const String expenseCreate = 'expenses.create';
  static const String taxManage = 'taxes.manage';
  static const String payrollManage = 'payroll.manage';
  static const String assetManage = 'assets.manage';
  static const String reportsView = 'reports.view';
  static const String reportsExport = 'reports.export';
  static const String settingsManage = 'settings.manage';
  static const String auditView = 'audit.view';
  static const String syncManage = 'sync.manage';

  static const Set<String> all = <String>{
    dashboardView,
    accountView,
    accountManage,
    journalView,
    journalCreate,
    journalApprove,
    journalPost,
    journalReversal,
    salesView,
    salesCreate,
    salesEdit,
    purchaseView,
    purchaseCreate,
    inventoryView,
    inventoryManage,
    cashView,
    cashManage,
    expenseCreate,
    taxManage,
    payrollManage,
    assetManage,
    reportsView,
    reportsExport,
    settingsManage,
    auditView,
    syncManage,
  };

  static const Set<String> admin = all;

  static const Set<String> accountant = <String>{
    dashboardView,
    accountView,
    accountManage,
    journalView,
    journalCreate,
    journalApprove,
    journalPost,
    journalReversal,
    salesView,
    salesCreate,
    purchaseView,
    purchaseCreate,
    inventoryView,
    cashView,
    cashManage,
    expenseCreate,
    taxManage,
    payrollManage,
    assetManage,
    reportsView,
    reportsExport,
    auditView,
    syncManage,
  };

  static const Set<String> cashier = <String>{
    dashboardView,
    salesView,
    salesCreate,
    cashView,
    cashManage,
    reportsView,
  };

  static const Set<String> salesperson = <String>{
    dashboardView,
    salesView,
    salesCreate,
    inventoryView,
    reportsView,
  };

  static const Set<String> inventoryManager = <String>{
    dashboardView,
    inventoryView,
    inventoryManage,
    salesView,
    purchaseView,
    reportsView,
  };

  static const Set<String> auditor = <String>{
    dashboardView,
    accountView,
    journalView,
    salesView,
    purchaseView,
    inventoryView,
    cashView,
    reportsView,
    reportsExport,
    auditView,
  };
}

enum AppRole {
  admin,
  accountant,
  cashier,
  salesperson,
  inventoryManager,
  auditor,
  custom;

  Set<String> get defaultPermissions => switch (this) {
    AppRole.admin => Permissions.admin,
    AppRole.accountant => Permissions.accountant,
    AppRole.cashier => Permissions.cashier,
    AppRole.salesperson => Permissions.salesperson,
    AppRole.inventoryManager => Permissions.inventoryManager,
    AppRole.auditor => Permissions.auditor,
    AppRole.custom => const <String>{},
  };
}

class AppUser {
  const AppUser({
    required this.id,
    required this.organizationId,
    required this.email,
    required this.displayName,
    required this.role,
    this.customPermissions = const <String>{},
    this.isActive = true,
  });

  final String id;
  final String organizationId;
  final String email;
  final String displayName;
  final AppRole role;
  final Set<String> customPermissions;
  final bool isActive;

  Set<String> get permissions =>
      role == AppRole.custom ? customPermissions : role.defaultPermissions;

  bool has(String permission) => isActive && permissions.contains(permission);

  Map<String, Object?> toMap() => <String, Object?>{
    'id': id,
    'organization_id': organizationId,
    'email': email,
    'display_name': displayName,
    'role': role.name,
    'permissions_json': jsonEncode(customPermissions.toList()),
    'is_active': isActive ? 1 : 0,
  };

  factory AppUser.fromMap(Map<String, Object?> map) => AppUser(
    id: map['id'] as String,
    organizationId: map['organization_id'] as String,
    email: (map['email'] as String?) ?? '',
    displayName: (map['display_name'] as String?) ?? '',
    role: AppRole.values.firstWhere(
      (AppRole r) => r.name == map['role'],
      orElse: () => AppRole.custom,
    ),
    customPermissions: _permissionsFromJson(map['permissions_json']),
    isActive: (map['is_active'] as int?) != 0,
  );

  static Set<String> _permissionsFromJson(Object? raw) {
    if (raw is List<Object?>) {
      return raw.map((Object? e) => e as String).toSet();
    }
    if (raw is String && raw.isNotEmpty) {
      try {
        final Object? decoded = jsonDecode(raw);
        if (decoded is List<Object?>) {
          return decoded.map((Object? e) => e as String).toSet();
        }
      } on FormatException {
        return <String>{};
      }
    }
    return <String>{};
  }
}

class AuditEvent {
  const AuditEvent({
    required this.id,
    required this.organizationId,
    required this.actorUserId,
    required this.action,
    required this.entityType,
    required this.entityId,
    this.beforeJson = '',
    this.afterJson = '',
    this.createdAt,
  });

  final String id;
  final String organizationId;
  final String actorUserId;
  final String action;
  final String entityType;
  final String entityId;
  final String beforeJson;
  final String afterJson;
  final DateTime? createdAt;

  Map<String, Object?> toMap() => <String, Object?>{
    'id': id,
    'organization_id': organizationId,
    'actor_user_id': actorUserId,
    'action': action,
    'entity_type': entityType,
    'entity_id': entityId,
    'before_json': beforeJson,
    'after_json': afterJson,
    'created_at': (createdAt ?? DateTime.now().toUtc()).toIso8601String(),
  };
}

enum OutboxStatus { pending, syncing, synced, conflict, failed }

class OutboxEvent {
  const OutboxEvent({
    required this.eventId,
    required this.idempotencyKey,
    required this.entityType,
    required this.entityId,
    required this.operation,
    required this.payloadJson,
    this.status = OutboxStatus.pending,
    this.attempts = 0,
    this.lastError = '',
    this.createdAt,
    this.updatedAt,
  });

  final String eventId;
  final String idempotencyKey;
  final String entityType;
  final String entityId;
  final String operation;
  final String payloadJson;
  final OutboxStatus status;
  final int attempts;
  final String lastError;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  Map<String, Object?> toMap() => <String, Object?>{
    'event_id': eventId,
    'idempotency_key': idempotencyKey,
    'entity_type': entityType,
    'entity_id': entityId,
    'operation': operation,
    'payload_json': payloadJson,
    'status': status.name,
    'attempts': attempts,
    'last_error': lastError,
    'created_at': (createdAt ?? DateTime.now().toUtc()).toIso8601String(),
    'updated_at': (updatedAt ?? DateTime.now().toUtc()).toIso8601String(),
  };

  factory OutboxEvent.fromMap(Map<String, Object?> map) => OutboxEvent(
    eventId: map['event_id'] as String,
    idempotencyKey: map['idempotency_key'] as String,
    entityType: map['entity_type'] as String,
    entityId: map['entity_id'] as String,
    operation: map['operation'] as String,
    payloadJson: (map['payload_json'] as String?) ?? '{}',
    status: OutboxStatus.values.firstWhere(
      (OutboxStatus s) => s.name == map['status'],
      orElse: () => OutboxStatus.pending,
    ),
    attempts: (map['attempts'] as int?) ?? 0,
    lastError: (map['last_error'] as String?) ?? '',
    createdAt: DateTime.parse(map['created_at'] as String),
    updatedAt: DateTime.parse(map['updated_at'] as String),
  );
}

class ExchangeRate {
  const ExchangeRate({
    required this.id,
    required this.organizationId,
    required this.fromCurrency,
    required this.toCurrency,
    required this.rate,
    required this.effectiveDate,
  });

  final String id;
  final String organizationId;
  final String fromCurrency;
  final String toCurrency;
  final String rate;
  final DateTime effectiveDate;
}
