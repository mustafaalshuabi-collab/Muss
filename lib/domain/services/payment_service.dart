// Records customer receipts and supplier payments with optional invoice
// allocation, posting balanced cash/AR/AP journals atomically.
import 'package:muss/core/errors/failures.dart';
import 'package:muss/core/events/event_recorder.dart';
import 'package:muss/core/money/money.dart';
import 'package:muss/core/storage/storage.dart';
import 'package:muss/core/utils/id.dart';
import 'package:muss/domain/accounting/chart_of_accounts.dart';
import 'package:muss/domain/accounting/journal_engine.dart';
import 'package:muss/domain/entities/accounting.dart';
import 'package:muss/domain/entities/commerce.dart';

class PaymentService {
  const PaymentService(
    this._ids, {
    required this.journalEngine,
    EventRecorder? recorder,
  }) : _recorder = recorder ?? const NoopEventRecorder();

  final IdGenerator _ids;
  final JournalEngine journalEngine;
  final EventRecorder _recorder;

  Future<Payment> record(
    StorageExecutor tx, {
    required String organizationId,
    required PaymentKind kind,
    required String contactId,
    required DateTime date,
    required Money amount,
    required String cashAccountId,
    String? documentId,
    String currency = 'SAR',
    String? exchangeRate,
    String reference = '',
    String notes = '',
    String idempotencyKey = '',
    String createdBy = '',
  }) async {
    if (amount != Money.zero(currency) && amount.currency != currency) {
      throw const ValidationFailure('Payment currency mismatch');
    }
    if (amount <= Money.zero(currency)) {
      throw const ValidationFailure('Payment amount must be positive');
    }
    if (idempotencyKey.isNotEmpty) {
      final List<Map<String, Object?>> existing = await tx.query(
        'payments',
        where: 'organization_id = ? AND idempotency_key = ?',
        whereArgs: <Object?>[organizationId, idempotencyKey],
        limit: 1,
      );
      if (existing.isNotEmpty) return Payment.fromMap(existing.first);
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
    final List<Map<String, Object?>> contactRows = await tx.query(
      'contacts',
      where: 'id = ? AND organization_id = ?',
      whereArgs: <Object?>[contactId, organizationId],
      limit: 1,
    );
    if (contactRows.isEmpty) throw const NotFoundFailure('Contact not found');
    final Contact contact = Contact.fromMap(contactRows.first);

    BusinessDocument? document;
    if (documentId != null) {
      final List<Map<String, Object?>> docs = await tx.query(
        'documents',
        where: 'id = ? AND organization_id = ?',
        whereArgs: <Object?>[documentId, organizationId],
        limit: 1,
      );
      if (docs.isEmpty) throw const NotFoundFailure('Document not found');
      document = BusinessDocument.fromMap(docs.first);
      if (document.contactId != contactId) {
        throw const ValidationFailure(
          'Payment document belongs to a different contact',
        );
      }
      if (document.currency != currency) {
        throw const ValidationFailure(
          'Payment currency must match the document currency',
        );
      }
      if (amount > document.outstanding) {
        throw ValidationFailure(
          'Payment exceeds document outstanding balance ${document.outstanding}',
        );
      }
    }

    final String ar = StandardChartOfAccounts.idFor(
      organizationId,
      StandardChartOfAccounts.accountsReceivable,
    );
    final String ap = StandardChartOfAccounts.idFor(
      organizationId,
      StandardChartOfAccounts.accountsPayable,
    );
    final bool isReceipt = kind == PaymentKind.receipt;
    final JournalEntry journal = await journalEngine.post(
      JournalDraft(
        organizationId: organizationId,
        date: date,
        description: '${isReceipt ? 'Receipt' : 'Payment'} - ${contact.name}',
        lines: <JournalLine>[
          if (isReceipt)
            JournalDraftBuilder.debit(cashGlAccount, amount)
          else
            JournalDraftBuilder.debit(ap, amount),
          if (isReceipt)
            JournalDraftBuilder.credit(ar, amount)
          else
            JournalDraftBuilder.credit(cashGlAccount, amount),
        ],
        referenceType: 'payment',
        referenceId: documentId,
        currency: currency,
        exchangeRate: exchangeRate,
      ),
      tx,
      actorId: createdBy,
      idempotencyKey: idempotencyKey.isNotEmpty
          ? 'payment:$idempotencyKey'
          : '',
    );

    final String paymentId = _ids.newId();
    final Payment payment = Payment(
      id: paymentId,
      organizationId: organizationId,
      kind: kind,
      contactId: contactId,
      date: date,
      amount: amount,
      cashAccountId: cashAccountId,
      documentId: documentId,
      currency: currency,
      journalEntryId: journal.id,
      reference: reference,
      notes: notes,
      idempotencyKey: idempotencyKey,
      createdAt: DateTime.now().toUtc(),
    );
    await tx.insert('payments', payment.toMap());
    if (document != null) {
      final Money newPaid = document.amountPaid! + amount;
      await tx.update(
        'documents',
        <String, Object?>{
          'amount_paid': newPaid.toString(),
          'status': newPaid >= document.total!
              ? DocumentStatus.paid.name
              : document.status.name,
        },
        where: 'id = ?',
        whereArgs: <Object?>[document.id],
      );
      await tx.insert('payment_allocations', <String, Object?>{
        'id': _ids.newId(),
        'payment_id': paymentId,
        'document_id': document.id,
        'amount': amount.toString(),
      });
    }
    await _recorder.record(
      tx,
      entityType: 'payments',
      entityId: paymentId,
      idempotencyKey: idempotencyKey.isNotEmpty
          ? idempotencyKey
          : 'payment:$paymentId',
      operation: 'upsert',
      payload: payment.toMap(),
    );
    return payment;
  }
}
