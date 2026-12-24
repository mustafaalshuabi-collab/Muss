import 'package:muss/core/errors/failures.dart';
import 'package:muss/core/money/money.dart';
import 'package:muss/core/storage/storage.dart';
import 'package:muss/core/utils/id.dart';
import 'package:muss/domain/accounting/financial_statements.dart';
import 'package:muss/domain/entities/accounting.dart';
import 'package:muss/domain/entities/budget.dart';

/// Manages account budgets and computes variance strictly from posted journal
/// lines through [FinancialStatementService].
class BudgetService {
  const BudgetService(this._ids, this._statements);

  final IdGenerator _ids;
  final FinancialStatementService _statements;

  Future<List<Budget>> list(
    StorageExecutor tx,
    String organizationId,
    String currency,
  ) async {
    final List<Map<String, Object?>> rows = await tx.query(
      'budgets',
      where: 'organization_id = ?',
      whereArgs: <Object?>[organizationId],
      orderBy: 'period_start DESC, name ASC',
    );
    return rows
        .map((Map<String, Object?> r) => Budget.fromMap(r, currency: currency))
        .toList(growable: false);
  }

  Future<Budget> create(
    StorageExecutor tx, {
    required String organizationId,
    required String name,
    required DateTime periodStart,
    required DateTime periodEnd,
    required String accountId,
    required Money amount,
    String? branchId,
    String actorId = '',
  }) async {
    if (name.trim().isEmpty) {
      throw const ValidationFailure('Budget name is required');
    }
    if (periodEnd.isBefore(periodStart)) {
      throw const ValidationFailure('Budget end date precedes start date');
    }
    if (amount.isNegative) {
      throw const ValidationFailure('Budget amount cannot be negative');
    }
    final List<Map<String, Object?>> accounts = await tx.query(
      'accounts',
      where: 'id = ? AND organization_id = ?',
      whereArgs: <Object?>[accountId, organizationId],
      limit: 1,
    );
    if (accounts.isEmpty) {
      throw const NotFoundFailure('Budget account not found');
    }
    if (branchId != null && branchId.isNotEmpty) {
      final List<Map<String, Object?>> branches = await tx.query(
        'branches',
        where: 'id = ? AND organization_id = ?',
        whereArgs: <Object?>[branchId, organizationId],
        limit: 1,
      );
      if (branches.isEmpty) {
        throw const NotFoundFailure('Budget branch not found');
      }
    }
    final Budget budget = Budget(
      id: _ids.newId(),
      organizationId: organizationId,
      name: name.trim(),
      periodStart: DateTime(
        periodStart.year,
        periodStart.month,
        periodStart.day,
      ),
      periodEnd: DateTime(periodEnd.year, periodEnd.month, periodEnd.day),
      accountId: accountId,
      branchId: branchId == null || branchId.isEmpty ? null : branchId,
      amount: amount,
    );
    await tx.insert('budgets', budget.toMap());
    await tx.insert('audit_logs', <String, Object?>{
      'id': _ids.newId(),
      'organization_id': organizationId,
      'actor_user_id': actorId,
      'action': 'budget.create',
      'entity_type': 'budget',
      'entity_id': budget.id,
      'before_json': '',
      'after_json': '{"name":"${budget.name}","amount":"${budget.amount}"}',
      'created_at': DateTime.now().toUtc().toIso8601String(),
    });
    return budget;
  }

  Future<void> delete(
    StorageExecutor tx, {
    required String organizationId,
    required String budgetId,
    String actorId = '',
  }) async {
    final List<Map<String, Object?>> rows = await tx.query(
      'budgets',
      where: 'id = ? AND organization_id = ?',
      whereArgs: <Object?>[budgetId, organizationId],
      limit: 1,
    );
    if (rows.isEmpty) throw const NotFoundFailure('Budget not found');
    await tx.delete(
      'budgets',
      where: 'id = ? AND organization_id = ?',
      whereArgs: <Object?>[budgetId, organizationId],
    );
    await tx.insert('audit_logs', <String, Object?>{
      'id': _ids.newId(),
      'organization_id': organizationId,
      'actor_user_id': actorId,
      'action': 'budget.delete',
      'entity_type': 'budget',
      'entity_id': budgetId,
      'before_json': '',
      'after_json': '',
      'created_at': DateTime.now().toUtc().toIso8601String(),
    });
  }

  Future<List<BudgetVariance>> variance(
    StorageExecutor tx, {
    required String organizationId,
    required String currency,
    List<Budget>? budgets,
  }) async {
    final List<Budget> targets =
        budgets ?? await list(tx, organizationId, currency);
    final List<Account> accounts = await _statements.accounts(
      tx,
      organizationId,
    );
    final Map<String, Account> byId = <String, Account>{
      for (final Account a in accounts) a.id: a,
    };
    final List<BudgetVariance> result = <BudgetVariance>[];
    for (final Budget budget in targets) {
      final Account? account = byId[budget.accountId];
      if (account == null) continue;
      final List<PostedLine> lines = await _statements.postedLines(
        tx,
        ReportFilter(
          fromDate: budget.periodStart,
          toDate: budget.periodEnd,
          branchId: budget.branchId,
          accountId: budget.accountId,
          currency: currency,
        ),
        organizationId,
      );
      Money actual = Money.zero(currency);
      for (final PostedLine line in lines) {
        actual += account.type.isDebitNormal
            ? line.debit - line.credit
            : line.credit - line.debit;
      }
      result.add(
        BudgetVariance(
          budget: budget,
          actual: actual,
          variance: actual - budget.amount,
        ),
      );
    }
    return result;
  }
}
