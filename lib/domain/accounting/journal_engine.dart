import 'package:decimal/decimal.dart';
import 'package:muss/core/errors/failures.dart';
import 'package:muss/core/events/event_recorder.dart';
import 'package:muss/core/money/money.dart';
import 'package:muss/core/utils/id.dart';
import 'package:muss/core/storage/storage.dart';
import 'package:muss/data/sync/outbox_service.dart';
import 'package:muss/domain/entities/accounting.dart';
import 'package:muss/domain/entities/organization.dart';

/// The single authoritative posting pipeline for all value-changing events.
///
/// Enforces:
/// - balanced debits and credits (in transaction and functional currency)
/// - active, postable accounts belonging to the same organization
/// - open financial period
/// - unique idempotency keys (safe retries / offline sync)
/// - immutability of posted entries (corrections go through [reverse])
class JournalEngine {
  JournalEngine(this._ids, {EventRecorder? recorder})
    : _recorder = recorder ?? OutboxService(_ids);

  final IdGenerator _ids;
  final EventRecorder _recorder;

  /// Validates and posts [draft] using [tx]. All reads and writes happen inside
  /// the caller's transaction so any validation failure rolls back atomically.
  Future<JournalEntry> post(
    JournalDraft draft,
    StorageExecutor tx, {
    String actorId = '',
    String? idempotencyKey,
    String? reversesEntryId,
  }) async {
    final String key = idempotencyKey ?? '';
    if (key.isNotEmpty) {
      final List<Map<String, Object?>> existing = await tx.query(
        'journal_entries',
        where: 'organization_id = ? AND idempotency_key = ?',
        whereArgs: <Object?>[draft.organizationId, key],
        limit: 1,
      );
      if (existing.isNotEmpty) {
        final Map<String, Object?> row = existing.first;
        if (row['reference_id'] == draft.referenceId &&
            row['description'] == draft.description) {
          return _loadEntry(tx, row['id'] as String);
        }
        throw const ConflictFailure(
          'Idempotency key already used for a different journal entry',
        );
      }
    }

    final Organization? org = await _organization(draft.organizationId, tx);
    if (org == null) {
      throw const NotFoundFailure('Organization not found');
    }

    final FinancialPeriod? period = await _openPeriod(
      draft.organizationId,
      draft.date,
      tx,
    );
    if (period == null) {
      throw PeriodClosedFailure(
        'No open financial period covers ${_dateText(draft.date)}',
      );
    }

    if (draft.lines.length < 2) {
      throw const AccountingFailure(
        'A journal entry requires at least two lines',
      );
    }

    final String functionalCurrency = org.functionalCurrency;
    final Decimal rate = draft.exchangeRate == null
        ? Decimal.one
        : Decimal.tryParse(draft.exchangeRate!) ??
              (throw const AccountingFailure('Invalid exchange rate'));
    if (rate <= Decimal.zero) {
      throw const AccountingFailure('Exchange rate must be positive');
    }
    if (draft.currency != functionalCurrency && draft.exchangeRate == null) {
      throw AccountingFailure(
        'Exchange rate required to post ${draft.currency} into $functionalCurrency',
      );
    }

    int lineNo = 0;
    final List<JournalLine> validated = <JournalLine>[];
    for (final JournalLine line in draft.lines) {
      lineNo++;
      if (line.debit.currency != draft.currency ||
          line.credit.currency != draft.currency) {
        throw const AccountingFailure(
          'Journal line currency does not match the entry currency',
        );
      }
      if (!line.isValid) {
        throw const AccountingFailure(
          'Each journal line must have exactly one positive side (debit or credit)',
        );
      }
      final Account? account = await _account(
        line.accountId,
        draft.organizationId,
        tx,
      );
      if (account == null) {
        throw AccountingFailure(
          'Account ${line.accountId} does not exist in this organization',
        );
      }
      if (!account.isActive || !account.isPostable) {
        throw AccountingFailure(
          'Account ${account.code} is not active and postable',
        );
      }
      final Money debitBase = line.debit.convertTo(functionalCurrency, rate);
      final Money creditBase = line.credit.convertTo(functionalCurrency, rate);
      validated.add(
        JournalLine(
          accountId: line.accountId,
          debit: line.debit,
          credit: line.credit,
          debitBase: debitBase,
          creditBase: creditBase,
          memo: line.memo,
          lineNo: lineNo,
        ),
      );
    }

    final Money totalDebit = validated.fold<Money>(
      Money.zero(draft.currency),
      (Money sum, JournalLine l) => sum + l.debit,
    );
    final Money totalCredit = validated.fold<Money>(
      Money.zero(draft.currency),
      (Money sum, JournalLine l) => sum + l.credit,
    );
    if (totalDebit != totalCredit) {
      throw AccountingFailure(
        'Unbalanced journal: debits $totalDebit != credits $totalCredit',
      );
    }
    final Money totalDebitBase = validated.fold<Money>(
      Money.zero(functionalCurrency),
      (Money sum, JournalLine l) => sum + l.debitBase!,
    );
    final Money totalCreditBase = validated.fold<Money>(
      Money.zero(functionalCurrency),
      (Money sum, JournalLine l) => sum + l.creditBase!,
    );
    if (totalDebitBase != totalCreditBase) {
      throw AccountingFailure(
        'Unbalanced journal in functional currency: '
        '$totalDebitBase != $totalCreditBase',
      );
    }

    final String id = _ids.newId();
    final String number = await _nextJournalNumber(draft.organizationId, tx);
    final DateTime now = DateTime.now().toUtc();
    final JournalEntry entry = JournalEntry(
      id: id,
      organizationId: draft.organizationId,
      number: number,
      date: draft.date,
      periodId: period.id,
      branchId: draft.branchId,
      referenceType: draft.referenceType,
      referenceId: draft.referenceId,
      description: draft.description,
      status: JournalStatus.posted,
      currency: draft.currency,
      exchangeRate: draft.exchangeRate,
      idempotencyKey: key,
      reversesEntryId: reversesEntryId,
      approvedBy: actorId.isEmpty ? null : actorId,
      postedBy: actorId.isEmpty ? null : actorId,
      postedAt: now,
      createdBy: actorId,
      createdAt: now,
      lines: validated,
    );

    await tx.insert('journal_entries', entry.toMap());
    for (final JournalLine line in validated) {
      await tx.insert('journal_lines', <String, Object?>{
        'id': _ids.newId(),
        ...line.toMap(),
        'journal_entry_id': id,
        'currency': draft.currency,
      });
    }
    await _audit(
      tx,
      organizationId: draft.organizationId,
      actorId: actorId,
      action: 'journal.post',
      entityType: 'journal_entry',
      entityId: id,
      afterJson: '{"number":"$number","total":"$totalDebitBase"}',
    );
    await _recorder.record(
      tx,
      entityType: 'journal_entries',
      entityId: id,
      idempotencyKey: key.isNotEmpty ? key : 'journal:$id',
      operation: 'upsert',
      payload: entry.toMap(),
    );
    return entry;
  }

  /// Validates [draft] and stores it as an unposted draft. Drafts never
  /// affect ledgers, reports, or the sync outbox until approved and posted.
  Future<JournalEntry> saveDraft(
    JournalDraft draft,
    StorageExecutor tx, {
    String actorId = '',
    String? idempotencyKey,
  }) async {
    final String key = idempotencyKey ?? '';
    if (key.isNotEmpty) {
      final List<Map<String, Object?>> existing = await tx.query(
        'journal_entries',
        where: 'organization_id = ? AND idempotency_key = ?',
        whereArgs: <Object?>[draft.organizationId, key],
        limit: 1,
      );
      if (existing.isNotEmpty) {
        final Map<String, Object?> row = existing.first;
        if (row['reference_id'] == draft.referenceId &&
            row['description'] == draft.description) {
          return _loadEntry(tx, row['id'] as String);
        }
        throw const ConflictFailure(
          'Idempotency key already used for a different journal entry',
        );
      }
    }

    final Organization? org = await _organization(draft.organizationId, tx);
    if (org == null) {
      throw const NotFoundFailure('Organization not found');
    }

    final FinancialPeriod? period = await _openPeriod(
      draft.organizationId,
      draft.date,
      tx,
    );
    if (period == null) {
      throw PeriodClosedFailure(
        'No open financial period covers ${_dateText(draft.date)}',
      );
    }

    if (draft.lines.length < 2) {
      throw const AccountingFailure(
        'A journal entry requires at least two lines',
      );
    }

    final String functionalCurrency = org.functionalCurrency;
    final Decimal rate = draft.exchangeRate == null
        ? Decimal.one
        : Decimal.tryParse(draft.exchangeRate!) ??
              (throw const AccountingFailure('Invalid exchange rate'));
    if (rate <= Decimal.zero) {
      throw const AccountingFailure('Exchange rate must be positive');
    }
    if (draft.currency != functionalCurrency && draft.exchangeRate == null) {
      throw AccountingFailure(
        'Exchange rate required to post ${draft.currency} into $functionalCurrency',
      );
    }

    int lineNo = 0;
    final List<JournalLine> validated = <JournalLine>[];
    for (final JournalLine line in draft.lines) {
      lineNo++;
      if (line.debit.currency != draft.currency ||
          line.credit.currency != draft.currency) {
        throw const AccountingFailure(
          'Journal line currency does not match the entry currency',
        );
      }
      if (!line.isValid) {
        throw const AccountingFailure(
          'Each journal line must have exactly one positive side (debit or credit)',
        );
      }
      final Account? account = await _account(
        line.accountId,
        draft.organizationId,
        tx,
      );
      if (account == null) {
        throw AccountingFailure(
          'Account ${line.accountId} does not exist in this organization',
        );
      }
      if (!account.isActive || !account.isPostable) {
        throw AccountingFailure(
          'Account ${account.code} is not active and postable',
        );
      }
      final Money debitBase = line.debit.convertTo(functionalCurrency, rate);
      final Money creditBase = line.credit.convertTo(functionalCurrency, rate);
      validated.add(
        JournalLine(
          accountId: line.accountId,
          debit: line.debit,
          credit: line.credit,
          debitBase: debitBase,
          creditBase: creditBase,
          memo: line.memo,
          lineNo: lineNo,
        ),
      );
    }

    final Money totalDebit = validated.fold<Money>(
      Money.zero(draft.currency),
      (Money sum, JournalLine l) => sum + l.debit,
    );
    final Money totalCredit = validated.fold<Money>(
      Money.zero(draft.currency),
      (Money sum, JournalLine l) => sum + l.credit,
    );
    if (totalDebit != totalCredit) {
      throw AccountingFailure(
        'Unbalanced journal: debits $totalDebit != credits $totalCredit',
      );
    }

    final String id = _ids.newId();
    final String number = await _nextJournalNumber(draft.organizationId, tx);
    final JournalEntry entry = JournalEntry(
      id: id,
      organizationId: draft.organizationId,
      number: number,
      date: draft.date,
      periodId: period.id,
      branchId: draft.branchId,
      referenceType: draft.referenceType,
      referenceId: draft.referenceId,
      description: draft.description,
      status: JournalStatus.draft,
      currency: draft.currency,
      exchangeRate: draft.exchangeRate,
      idempotencyKey: key,
      reversesEntryId: null,
      createdBy: actorId,
      createdAt: DateTime.now().toUtc(),
      lines: validated,
    );
    await tx.insert('journal_entries', entry.toMap());
    for (final JournalLine line in validated) {
      await tx.insert('journal_lines', <String, Object?>{
        'id': _ids.newId(),
        ...line.toMap(),
        'journal_entry_id': id,
        'currency': draft.currency,
      });
    }
    await _audit(
      tx,
      organizationId: draft.organizationId,
      actorId: actorId,
      action: 'journal.draft',
      entityType: 'journal_entry',
      entityId: id,
      afterJson: '{"number":"$number"}',
    );
    return entry;
  }

  /// Approves a draft journal without posting it to the ledger.
  Future<JournalEntry> approve(
    String entryId,
    StorageExecutor tx, {
    required String actorId,
  }) async {
    final JournalEntry entry = await _loadEntry(tx, entryId);
    if (entry.status != JournalStatus.draft) {
      throw const ConflictFailure('Only draft journals can be approved');
    }
    await tx.update(
      'journal_entries',
      <String, Object?>{
        'status': JournalStatus.approved.name,
        'approved_by': actorId,
      },
      where: 'id = ? AND organization_id = ?',
      whereArgs: <Object?>[entryId, entry.organizationId],
    );
    await _audit(
      tx,
      organizationId: entry.organizationId,
      actorId: actorId,
      action: 'journal.approve',
      entityType: 'journal_entry',
      entityId: entryId,
      afterJson: '{"number":"${entry.number}"}',
    );
    return _loadEntry(tx, entryId);
  }

  /// Posts a previously approved journal, making it visible to ledger reports
  /// and enqueueing its sync event exactly once.
  Future<JournalEntry> postApproved(
    String entryId,
    StorageExecutor tx, {
    required String actorId,
  }) async {
    final JournalEntry entry = await _loadEntry(tx, entryId);
    if (entry.status != JournalStatus.approved) {
      throw const ConflictFailure('Journal must be approved before posting');
    }
    final FinancialPeriod? period = await _openPeriod(
      entry.organizationId,
      entry.date,
      tx,
    );
    if (period == null) {
      throw PeriodClosedFailure(
        'Financial period for ${_dateText(entry.date)} is closed',
      );
    }
    await tx.update(
      'journal_entries',
      <String, Object?>{
        'status': JournalStatus.posted.name,
        'posted_by': actorId,
        'posted_at': DateTime.now().toUtc().toIso8601String(),
      },
      where: 'id = ? AND organization_id = ?',
      whereArgs: <Object?>[entryId, entry.organizationId],
    );
    await _audit(
      tx,
      organizationId: entry.organizationId,
      actorId: actorId,
      action: 'journal.post',
      entityType: 'journal_entry',
      entityId: entryId,
      afterJson: '{"number":"${entry.number}"}',
    );
    final JournalEntry posted = await _loadEntry(tx, entryId);
    final String key = posted.idempotencyKey.isNotEmpty
        ? posted.idempotencyKey
        : 'journal:${posted.id}';
    await _recorder.record(
      tx,
      entityType: 'journal_entries',
      entityId: posted.id,
      idempotencyKey: key,
      operation: 'upsert',
      payload: posted.toMap(),
    );
    return posted;
  }

  /// Creates an equal-and-opposite posted journal linked to [entryId].
  /// Original journal lines are never modified; only the status flag changes.
  Future<JournalEntry> reverse(
    String entryId,
    StorageExecutor tx, {
    required String actorId,
    required DateTime date,
    String? reason,
  }) async {
    final JournalEntry original = await _loadEntry(tx, entryId);
    final List<Map<String, Object?>> prior = await tx.query(
      'journal_entries',
      where: 'reverses_entry_id = ?',
      whereArgs: <Object?>[entryId],
      limit: 1,
    );
    if (prior.isNotEmpty) {
      throw const ConflictFailure('Journal has already been reversed');
    }
    if (original.status != JournalStatus.posted) {
      throw const ImmutableRecordFailure(
        'Only posted journals can be reversed',
      );
    }
    final FinancialPeriod? reversalPeriod = await _openPeriod(
      original.organizationId,
      date,
      tx,
    );
    if (reversalPeriod == null) {
      throw PeriodClosedFailure(
        'No open financial period covers ${_dateText(date)}',
      );
    }

    final List<JournalLine> reversedLines = original.lines
        .map(
          (JournalLine l) => JournalLine(
            accountId: l.accountId,
            debit: l.credit,
            credit: l.debit,
            memo: l.memo,
            lineNo: l.lineNo,
          ),
        )
        .toList(growable: false);

    final JournalEntry reversal = await post(
      JournalDraft(
        organizationId: original.organizationId,
        date: date,
        description:
            'Reversal of ${original.number}${reason == null ? '' : ': $reason'}',
        lines: reversedLines,
        branchId: original.branchId,
        referenceType: 'reversal',
        referenceId: original.id,
        currency: original.currency,
        exchangeRate: original.exchangeRate,
      ),
      tx,
      actorId: actorId,
      idempotencyKey: 'reversal:$entryId',
      reversesEntryId: entryId,
    );

    await tx.update(
      'journal_entries',
      <String, Object?>{'status': JournalStatus.reversed.name},
      where: 'id = ?',
      whereArgs: <Object?>[entryId],
    );
    await _audit(
      tx,
      organizationId: original.organizationId,
      actorId: actorId,
      action: 'journal.reversal',
      entityType: 'journal_entry',
      entityId: entryId,
      afterJson: '{"reversal_id":"${reversal.id}"}',
    );
    return reversal;
  }

  Future<JournalEntry> _loadEntry(StorageExecutor tx, String id) async {
    final List<Map<String, Object?>> rows = await tx.query(
      'journal_entries',
      where: 'id = ?',
      whereArgs: <Object?>[id],
      limit: 1,
    );
    if (rows.isEmpty) throw const NotFoundFailure('Journal entry not found');
    final String currency = (rows.first['currency'] as String?) ?? 'SAR';
    final List<Map<String, Object?>> lineRows = await tx.query(
      'journal_lines',
      where: 'journal_entry_id = ?',
      whereArgs: <Object?>[id],
      orderBy: 'line_no ASC',
    );
    return JournalEntry.fromMap(
      rows.first,
      lineRows
          .map((Map<String, Object?> r) => JournalLine.fromMap(r, currency))
          .toList(),
    );
  }

  Future<Organization?> _organization(String id, StorageExecutor tx) async {
    final List<Map<String, Object?>> rows = await tx.query(
      'organizations',
      where: 'id = ?',
      whereArgs: <Object?>[id],
      limit: 1,
    );
    return rows.isEmpty ? null : Organization.fromMap(rows.first);
  }

  Future<Account?> _account(
    String id,
    String organizationId,
    StorageExecutor tx,
  ) async {
    final List<Map<String, Object?>> rows = await tx.query(
      'accounts',
      where: 'id = ? AND organization_id = ?',
      whereArgs: <Object?>[id, organizationId],
      limit: 1,
    );
    return rows.isEmpty ? null : Account.fromMap(rows.first);
  }

  Future<FinancialPeriod?> _openPeriod(
    String organizationId,
    DateTime date,
    StorageExecutor tx,
  ) async {
    final String day = _dateText(date);
    final List<Map<String, Object?>> rows = await tx.query(
      'financial_periods',
      where: 'organization_id = ? AND start_date <= ? AND end_date >= ? AND status = ?',
      whereArgs: <Object?>[organizationId, day, day, 'open'],
      limit: 1,
    );
    return rows.isEmpty ? null : FinancialPeriod.fromMap(rows.first);
  }

  Future<String> _nextJournalNumber(
    String organizationId,
    StorageExecutor tx,
  ) async {
    final List<Map<String, Object?>> rows = await tx.query(
      'journal_entries',
      where: 'organization_id = ?',
      whereArgs: <Object?>[organizationId],
      orderBy: 'number DESC',
      limit: 1,
    );
    int next = 1;
    if (rows.isNotEmpty) {
      final String last = rows.first['number'] as String;
      final int? parsed = int.tryParse(last.replaceFirst(RegExp(r'^JE-'), ''));
      if (parsed != null) next = parsed + 1;
    }
    return 'JE-${next.toString().padLeft(6, '0')}';
  }

  Future<void> _audit(
    StorageExecutor tx, {
    required String organizationId,
    required String actorId,
    required String action,
    required String entityType,
    required String entityId,
    String beforeJson = '',
    String afterJson = '',
  }) async {
    await tx.insert('audit_logs', <String, Object?>{
      'id': _ids.newId(),
      'organization_id': organizationId,
      'actor_user_id': actorId,
      'action': action,
      'entity_type': entityType,
      'entity_id': entityId,
      'before_json': beforeJson,
      'after_json': afterJson,
      'created_at': DateTime.now().toUtc().toIso8601String(),
    });
  }

  static String _dateText(DateTime date) =>
      date.toIso8601String().substring(0, 10);
}
