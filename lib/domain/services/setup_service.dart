/// Creates a tenant with its standard chart of accounts, first open financial
/// No invented balances or demo financial figures are written.
/// period, default cash accounts, tax rates, and first administrator.
import 'package:muss/core/errors/failures.dart';
import 'package:muss/core/storage/storage.dart';
import 'package:muss/core/utils/id.dart';
import 'package:muss/domain/accounting/chart_of_accounts.dart';
import 'package:muss/domain/entities/accounting.dart';
import 'package:muss/domain/entities/organization.dart';

class SetupService {
  const SetupService(this._ids);

  final IdGenerator _ids;

  Future<Organization> createOrganization(
    Storage tx, {
    required String name,
    required String baseCurrency,
    String adminEmail = 'admin@muss.local',
    String adminDisplayName = 'Administrator',
    String? passwordHash,
    int fiscalYear = 2026,
  }) async {
    if (name.trim().isEmpty) {
      throw const ValidationFailure('Organization name is required');
    }
    final String orgId = _ids.newId();
    final DateTime now = DateTime.now().toUtc();
    final Organization organization = Organization(
      id: orgId,
      name: name.trim(),
      baseCurrency: baseCurrency,
      functionalCurrency: baseCurrency,
      createdAt: now,
    );

    await tx.transaction((StorageExecutor inner) async {
      await inner.insert('organizations', organization.toMap());
      final List<Account> chart = StandardChartOfAccounts.forOrganization(
        orgId,
        baseCurrency,
      );
      final List<Account> pending = List<Account>.from(chart);
      final Set<String> inserted = <String>{};
      while (pending.isNotEmpty) {
        final int before = pending.length;
        for (final Account account in List<Account>.from(pending)) {
          if (account.parentId == null || inserted.contains(account.parentId)) {
            await inner.insert('accounts', account.toMap());
            inserted.add(account.id);
            pending.remove(account);
          }
        }
        if (pending.length == before) {
          throw StateError('Chart of accounts has unresolved parents');
        }
      }
      await inner.insert('financial_periods', <String, Object?>{
        'id': _ids.newId(),
        'organization_id': orgId,
        'name': '$fiscalYear',
        'start_date': '$fiscalYear-01-01',
        'end_date': '$fiscalYear-12-31',
        'status': 'open',
      });
      await inner.insert('branches', <String, Object?>{
        'id': _ids.newId(),
        'organization_id': orgId,
        'name': 'Main Branch',
        'code': 'MAIN',
        'is_active': 1,
      });
      await inner.insert('warehouses', <String, Object?>{
        'id': _ids.newId(),
        'organization_id': orgId,
        'name': 'Main Warehouse',
        'code': 'MAIN',
        'is_active': 1,
      });
      await inner.insert('cash_accounts', <String, Object?>{
        'id': _ids.newId(),
        'organization_id': orgId,
        'name': 'Cash on Hand',
        'account_id': StandardChartOfAccounts.idFor(
          orgId,
          StandardChartOfAccounts.cash,
        ),
        'kind': 'cash',
        'currency': baseCurrency,
        'is_active': 1,
      });
      await inner.insert('cash_accounts', <String, Object?>{
        'id': _ids.newId(),
        'organization_id': orgId,
        'name': 'Main Bank Account',
        'account_id': StandardChartOfAccounts.idFor(
          orgId,
          StandardChartOfAccounts.bank,
        ),
        'kind': 'bank',
        'currency': baseCurrency,
        'is_active': 1,
      });
      await inner.insert('tax_rates', <String, Object?>{
        'id': _ids.newId(),
        'organization_id': orgId,
        'name': 'Zero Rate',
        'rate': '0',
        'is_inclusive': 0,
        'is_active': 1,
        'jurisdiction': '',
      });
      await inner.insert('users', <String, Object?>{
        'id': _ids.newId(),
        'organization_id': orgId,
        'email': adminEmail.trim().toLowerCase(),
        'display_name': adminDisplayName.trim(),
        'role': AppRole.admin.name,
        'permissions_json': '[]',
        'password_hash': passwordHash,
        'is_active': 1,
        'created_at': now.toIso8601String(),
      });
      await inner.insert('app_settings', <String, Object?>{
        'key': 'active_organization_id',
        'value': orgId,
      });
    });
    return organization;
  }

  Future<List<Organization>> organizations(StorageExecutor tx) async {
    final List<Map<String, Object?>> rows = await tx.query(
      'organizations',
      orderBy: 'name ASC',
    );
    return rows.map(Organization.fromMap).toList(growable: false);
  }

  Future<String?> activeOrganizationId(StorageExecutor tx) async {
    final List<Map<String, Object?>> rows = await tx.query(
      'app_settings',
      where: 'key = ?',
      whereArgs: <Object?>['active_organization_id'],
      limit: 1,
    );
    return rows.isEmpty ? null : rows.first['value'] as String;
  }

  Future<void> setActiveOrganization(
    StorageExecutor tx,
    String organizationId,
  ) async {
    await tx.update(
      'app_settings',
      <String, Object?>{'value': organizationId},
      where: 'key = ?',
      whereArgs: <Object?>['active_organization_id'],
    );
  }

  Future<void> closePeriod(
    StorageExecutor tx, {
    required String organizationId,
    required String periodId,
    required String actorId,
  }) async {
    final List<Map<String, Object?>> rows = await tx.query(
      'financial_periods',
      where: 'id = ? AND organization_id = ?',
      whereArgs: <Object?>[periodId, organizationId],
      limit: 1,
    );
    if (rows.isEmpty) throw const NotFoundFailure('Financial period not found');
    final FinancialPeriod period = FinancialPeriod.fromMap(rows.first);
    if (period.status == PeriodStatus.closed) {
      throw const ConflictFailure('Financial period is already closed');
    }
    await tx.update(
      'financial_periods',
      <String, Object?>{
        'status': 'closed',
        'closed_at': DateTime.now().toUtc().toIso8601String(),
        'closed_by': actorId,
      },
      where: 'id = ?',
      whereArgs: <Object?>[periodId],
    );
  }

  Future<void> reopenPeriod(
    StorageExecutor tx, {
    required String organizationId,
    required String periodId,
    required String actorId,
  }) async {
    final List<Map<String, Object?>> rows = await tx.query(
      'financial_periods',
      where: 'id = ? AND organization_id = ?',
      whereArgs: <Object?>[periodId, organizationId],
      limit: 1,
    );
    if (rows.isEmpty) throw const NotFoundFailure('Financial period not found');
    await tx.update(
      'financial_periods',
      <String, Object?>{'status': 'open', 'closed_at': null, 'closed_by': null},
      where: 'id = ?',
      whereArgs: <Object?>[periodId],
    );
  }
}
