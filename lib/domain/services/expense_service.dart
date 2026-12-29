import 'package:muss/core/errors/failures.dart';
import 'package:muss/core/money/money.dart';
import 'package:muss/core/storage/storage.dart';
import 'package:muss/core/utils/id.dart';
import 'package:muss/domain/accounting/journal_engine.dart';
import 'package:muss/domain/entities/accounting.dart';

/// Records operating expenses as balanced double-entry journals debiting the
/// selected expense account and crediting the cash/bank ledger account.
class ExpenseService {
  const ExpenseService(this._ids, {required this.journalEngine});

  final IdGenerator _ids;
  final JournalEngine journalEngine;

  Future<JournalEntry> record(
    StorageExecutor tx, {
    required String organizationId,
    required String expenseAccountId,
    required String cashAccountId,
    required DateTime date,
    required Money amount,
    required String description,
    String reference = '',
    String createdBy = '',
    String idempotencyKey = '',
  }) async {
    if (description.trim().isEmpty) {
      throw const ValidationFailure('Expense description is required');
    }
    if (amount <= Money.zero(amount.currency)) {
      throw const ValidationFailure('Expense amount must be positive');
    }
    final List<Map<String, Object?>> accounts = await tx.query(
      'accounts',
      where: 'id = ? AND organization_id = ?',
      whereArgs: <Object?>[expenseAccountId, organizationId],
      limit: 1,
    );
    if (accounts.isEmpty) {
      throw const NotFoundFailure('Expense account not found');
    }
    final Account expense = Account.fromMap(accounts.first);
    if (!expense.isPostable || !expense.isActive) {
      throw const ValidationFailure('Selected expense account is not postable');
    }
    if (expense.type != AccountType.expense &&
        expense.type != AccountType.cogs) {
      throw const ValidationFailure(
        'Selected account is not an expense account',
      );
    }
    final List<Map<String, Object?>> cashRows = await tx.query(
      'cash_accounts',
      where: 'id = ? AND organization_id = ?',
      whereArgs: <Object?>[cashAccountId, organizationId],
      limit: 1,
    );
    if (cashRows.isEmpty) {
      throw const NotFoundFailure('Cash or bank account not found');
    }
    final String cashGlAccount = cashRows.first['account_id'] as String;
    final JournalEntry journal = await journalEngine.post(
      JournalDraft(
        organizationId: organizationId,
        date: date,
        description: description.trim(),
        lines: <JournalLine>[
          JournalDraftBuilder.debit(expenseAccountId, amount),
          JournalDraftBuilder.credit(cashGlAccount, amount),
        ],
        referenceType: 'expense',
        referenceId: reference.trim().isEmpty ? null : reference.trim(),
        currency: amount.currency,
      ),
      tx,
      actorId: createdBy,
      idempotencyKey: idempotencyKey.isNotEmpty
          ? 'expense:$idempotencyKey'
          : 'expense:${_ids.newId()}',
    );
    return journal;
  }

  /// Records operating revenue as a balanced double-entry journal debiting the
  /// cash/bank ledger account and crediting the selected revenue account.
  Future<JournalEntry> recordRevenue(
    StorageExecutor tx, {
    required String organizationId,
    required String revenueAccountId,
    required String cashAccountId,
    required DateTime date,
    required Money amount,
    required String description,
    String reference = '',
    String createdBy = '',
    String idempotencyKey = '',
  }) async {
    if (description.trim().isEmpty) {
      throw const ValidationFailure('Revenue description is required');
    }
    if (amount <= Money.zero(amount.currency)) {
      throw const ValidationFailure('Revenue amount must be positive');
    }
    final List<Map<String, Object?>> accounts = await tx.query(
      'accounts',
      where: 'id = ? AND organization_id = ?',
      whereArgs: <Object?>[revenueAccountId, organizationId],
      limit: 1,
    );
    if (accounts.isEmpty) {
      throw const NotFoundFailure('Revenue account not found');
    }
    final Account revenue = Account.fromMap(accounts.first);
    if (!revenue.isPostable || !revenue.isActive) {
      throw const ValidationFailure('Selected revenue account is not postable');
    }
    if (revenue.type != AccountType.revenue) {
      throw const ValidationFailure(
        'Selected account is not a revenue account',
      );
    }
    final List<Map<String, Object?>> cashRows = await tx.query(
      'cash_accounts',
      where: 'id = ? AND organization_id = ?',
      whereArgs: <Object?>[cashAccountId, organizationId],
      limit: 1,
    );
    if (cashRows.isEmpty) {
      throw const NotFoundFailure('Cash or bank account not found');
    }
    final String cashGlAccount = cashRows.first['account_id'] as String;
    return journalEngine.post(
      JournalDraft(
        organizationId: organizationId,
        date: date,
        description: description.trim(),
        lines: <JournalLine>[
          JournalDraftBuilder.debit(cashGlAccount, amount),
          JournalDraftBuilder.credit(revenueAccountId, amount),
        ],
        referenceType: 'income',
        referenceId: reference.trim().isEmpty ? null : reference.trim(),
        currency: amount.currency,
      ),
      tx,
      actorId: createdBy,
      idempotencyKey: idempotencyKey.isNotEmpty
          ? 'income:$idempotencyKey'
          : 'income:${_ids.newId()}',
    );
  }
}
