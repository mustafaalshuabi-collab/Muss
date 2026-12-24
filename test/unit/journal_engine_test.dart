import 'package:flutter_test/flutter_test.dart';
import 'package:muss/core/errors/failures.dart';
import 'package:muss/core/money/money.dart';
import 'package:muss/data/storage/in_memory_storage.dart';
import 'package:muss/domain/accounting/chart_of_accounts.dart';
import 'package:muss/domain/accounting/journal_engine.dart';
import 'package:muss/domain/entities/accounting.dart';
import 'package:muss/domain/entities/organization.dart';
import 'package:muss/domain/services/setup_service.dart';

import '../helpers/fixtures.dart';

void main() {
  late InMemoryStorage storage;
  late Organization org;
  late JournalEngine engine;
  late String cash;
  late String capital;

  setUp(() async {
    storage = freshStorage();
    org = await createTestOrganization(storage);
    engine = JournalEngine(testIds);
    cash = acc(org.id, StandardChartOfAccounts.cash);
    capital = acc(org.id, StandardChartOfAccounts.ownersCapital);
  });

  JournalDraft draft({
    required Money amount,
    DateTime? date,
    String? idempotencyKey,
    List<JournalLine>? lines,
    String currency = 'SAR',
    String? exchangeRate,
    String referenceId = 'ref-1',
  }) => JournalDraft(
    organizationId: org.id,
    date: date ?? DateTime(2026, 3, 15),
    description: 'Capital injection',
    lines:
        lines ??
        <JournalLine>[
          JournalDraftBuilder.debit(cash, amount),
          JournalDraftBuilder.credit(capital, amount),
        ],
    currency: currency,
    exchangeRate: exchangeRate,
    referenceId: referenceId,
  );

  group('JournalEngine', () {
    test('posts balanced journal and writes audit + outbox events', () async {
      final JournalEntry entry = await engine.post(
        draft(amount: money('1000.00')),
        storage,
        actorId: 'admin-1',
        idempotencyKey: 'key-capital-1',
      );
      expect(entry.status, JournalStatus.posted);
      expect(entry.lines, hasLength(2));
      expect(entry.lines.first.debitBase, money('1000.00'));
      expect(entry.number, 'JE-000001');

      final List<Map<String, Object?>> audit = await storage.query(
        'audit_logs',
      );
      expect(
        audit.any((Map<String, Object?> r) => r['action'] == 'journal.post'),
        isTrue,
      );
      final List<Map<String, Object?>> outbox = await storage.query(
        'outbox_events',
      );
      expect(outbox, hasLength(1));
      expect(outbox.first['idempotency_key'], 'key-capital-1');
    });

    test('rejects unbalanced journals atomically', () async {
      await expectLater(
        engine.post(
          draft(
            amount: money('10.00'),
            lines: <JournalLine>[
              JournalDraftBuilder.debit(cash, money('10.00')),
              JournalDraftBuilder.credit(capital, money('9.99')),
            ],
          ),
          storage,
        ),
        throwsA(isA<AccountingFailure>()),
      );
      expect(await storage.query('journal_entries'), isEmpty);
      expect(await storage.query('journal_lines'), isEmpty);
      expect(await storage.query('outbox_events'), isEmpty);
    });

    test(
      'rejects posting to header accounts and other organizations',
      () async {
        await expectLater(
          engine.post(
            draft(
              amount: money('10.00'),
              lines: <JournalLine>[
                JournalDraftBuilder.debit(acc(org.id, '1000'), money('10.00')),
                JournalDraftBuilder.credit(capital, money('10.00')),
              ],
            ),
            storage,
          ),
          throwsA(isA<AccountingFailure>()),
        );
        await expectLater(
          engine.post(
            draft(
              amount: money('10.00'),
              lines: <JournalLine>[
                JournalDraftBuilder.debit('other_org_acc_1010', money('10.00')),
                JournalDraftBuilder.credit(capital, money('10.00')),
              ],
            ),
            storage,
          ),
          throwsA(isA<AccountingFailure>()),
        );
      },
    );

    test('enforces open financial period', () async {
      await expectLater(
        engine.post(
          draft(amount: money('5.00'), date: DateTime(2025, 12, 31)),
          storage,
        ),
        throwsA(isA<PeriodClosedFailure>()),
      );
      final String periodId = await firstId(storage, 'financial_periods');
      await const SetupService(testIds).closePeriod(
        storage,
        organizationId: org.id,
        periodId: periodId,
        actorId: 'admin-1',
      );
      await expectLater(
        engine.post(draft(amount: money('5.00')), storage),
        throwsA(isA<PeriodClosedFailure>()),
      );
    });

    test(
      'idempotency key returns the original entry and detects conflicts',
      () async {
        final JournalEntry first = await engine.post(
          draft(amount: money('50.00')),
          storage,
          idempotencyKey: 'idem-1',
        );
        final JournalEntry repeat = await engine.post(
          draft(amount: money('50.00')),
          storage,
          idempotencyKey: 'idem-1',
        );
        expect(repeat.id, first.id);
        expect(await storage.query('journal_entries'), hasLength(1));

        await expectLater(
          engine.post(
            draft(
              amount: money('50.00'),
              date: DateTime(2026, 4, 1),
              referenceId: 'ref-2',
            ),
            storage,
            idempotencyKey: 'idem-1',
          ),
          throwsA(isA<ConflictFailure>()),
        );
      },
    );

    test('requires explicit historical rate for foreign currency', () async {
      await expectLater(
        engine.post(
          draft(amount: Money.parse('100.00', 'USD'), currency: 'USD'),
          storage,
        ),
        throwsA(isA<AccountingFailure>()),
      );
      final JournalEntry fx = await engine.post(
        draft(
          amount: Money.parse('100.00', 'USD'),
          currency: 'USD',
          exchangeRate: '3.75',
        ),
        storage,
      );
      expect(fx.lines.first.debit, Money.parse('100.00', 'USD'));
      expect(fx.lines.first.debitBase, Money.parse('375.00', 'SAR'));
    });

    test(
      'draft requires approval before posting and enqueues one event',
      () async {
        final JournalEntry draftEntry = await engine.saveDraft(
          draft(amount: money('300.00')),
          storage,
          actorId: 'maker-1',
        );
        expect(draftEntry.status, JournalStatus.draft);
        expect(await storage.query('outbox_events'), isEmpty);
        await expectLater(
          engine.postApproved(draftEntry.id, storage, actorId: 'poster-1'),
          throwsA(isA<ConflictFailure>()),
        );

        final JournalEntry approved = await engine.approve(
          draftEntry.id,
          storage,
          actorId: 'approver-1',
        );
        expect(approved.status, JournalStatus.approved);
        expect(approved.approvedBy, 'approver-1');

        final JournalEntry posted = await engine.postApproved(
          approved.id,
          storage,
          actorId: 'poster-1',
        );
        expect(posted.status, JournalStatus.posted);
        expect(posted.postedBy, 'poster-1');
        final List<Map<String, Object?>> outbox = await storage.query(
          'outbox_events',
        );
        expect(outbox, hasLength(1));
        expect(outbox.single['idempotency_key'], 'journal:${posted.id}');
        await expectLater(
          engine.approve(posted.id, storage, actorId: 'approver-1'),
          throwsA(isA<ConflictFailure>()),
        );
      },
    );

    test(
      'reversal posts opposite balanced journal and marks original reversed',
      () async {
        final JournalEntry original = await engine.post(
          draft(amount: money('250.00')),
          storage,
        );
        final JournalEntry reversal = await engine.reverse(
          original.id,
          storage,
          actorId: 'admin-1',
          date: DateTime(2026, 3, 20),
          reason: 'Correction',
        );
        expect(reversal.reversesEntryId, original.id);
        expect(reversal.lines.first.debit, original.lines.first.credit);
        expect(reversal.lines.first.credit, original.lines.first.debit);

        final List<Map<String, Object?>> rows = await storage.query(
          'journal_entries',
          where: 'id = ?',
          whereArgs: <Object?>[original.id],
        );
        expect(rows.first['status'], 'reversed');
        expect(
          (await storage.query(
            'journal_lines',
            where: 'journal_entry_id = ?',
            whereArgs: <Object?>[original.id],
          )).first['debit'],
          '250.00',
        );
        await expectLater(
          engine.reverse(
            original.id,
            storage,
            actorId: 'admin-1',
            date: DateTime(2026, 3, 21),
          ),
          throwsA(isA<ConflictFailure>()),
        );
      },
    );
  });
}
