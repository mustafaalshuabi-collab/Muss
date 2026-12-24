// ignore_for_file: deprecated_member_use
import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:muss/core/errors/failures.dart';
import 'package:muss/core/l10n/app_localizations.dart';
import 'package:muss/core/money/money.dart';
import 'package:muss/core/storage/storage.dart';
import 'package:muss/core/theme/app_theme.dart';
import 'package:muss/domain/entities/accounting.dart';
import 'package:muss/domain/entities/organization.dart';
import 'package:muss/presentation/providers/app_providers.dart';
import 'package:muss/presentation/widgets/ui_kit.dart';

final _journalProvider = FutureProvider<List<JournalEntry>>((ref) async {
  final Storage storage = await ref.watch(storageProvider.future);
  final Organization? org = await ref.watch(activeOrganizationProvider.future);
  if (org == null) return const <JournalEntry>[];
  final String currency = org.functionalCurrency;
  final List<Map<String, Object?>> entries = await storage.query(
    'journal_entries',
    where: 'organization_id = ?',
    whereArgs: <Object?>[org.id],
    orderBy: 'date DESC, number DESC',
    limit: 200,
  );
  final List<JournalEntry> result = <JournalEntry>[];
  for (final Map<String, Object?> row in entries) {
    final List<Map<String, Object?>> lines = await storage.query(
      'journal_lines',
      where: 'journal_entry_id = ?',
      whereArgs: <Object?>[row['id']],
      orderBy: 'line_no ASC',
    );
    result.add(
      JournalEntry.fromMap(
        row,
        lines
            .map((Map<String, Object?> l) => JournalLine.fromMap(l, currency))
            .toList(),
      ),
    );
  }
  return result;
});

class JournalScreen extends ConsumerWidget {
  const JournalScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppStrings s = AppLocalizations.of(context);
    final String locale =
        AppLocalizations.isArabic(Localizations.localeOf(context))
        ? 'ar'
        : 'en';
    final AsyncValue<List<JournalEntry>> entries = ref.watch(_journalProvider);
    final AppUser? user = ref.read(currentUserProvider);
    final bool canApprove =
        user == null || user.has(Permissions.journalApprove);
    final bool canPost = user == null || user.has(Permissions.journalPost);
    final bool canReverse =
        user == null || user.has(Permissions.journalReversal);
    return AsyncView<List<JournalEntry>>(
      value: entries,
      onRetry: () => ref.invalidate(_journalProvider),
      builder: (BuildContext context, List<JournalEntry> data) => Scaffold(
        floatingActionButton: FloatingActionButton.extended(
          onPressed: () => _showNewJournal(context, ref),
          icon: const Icon(Icons.add),
          label: Text(s.newJournal),
        ),
        body: data.isEmpty
            ? EmptyState(
                title: s.noDataYet,
                message: s.noDataHint,
                icon: Icons.book_outlined,
              )
            : ListView.separated(
                padding: const EdgeInsets.fromLTRB(18, 18, 18, 96),
                itemCount: data.length,
                separatorBuilder: (_, _) => const SizedBox(height: 12),
                itemBuilder: (BuildContext context, int index) {
                  final JournalEntry entry = data[index];
                  return Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: <Widget>[
                          Row(
                            children: <Widget>[
                              Expanded(
                                child: Text(
                                  '${entry.number} · ${entry.description}',
                                  style: Theme.of(context).textTheme.titleMedium
                                      ?.copyWith(fontWeight: FontWeight.w700),
                                ),
                              ),
                              _StatusChip(
                                status: entry.status.name,
                                locale: locale,
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text(formatDate(entry.date, locale)),
                          const Divider(),
                          ...entry.lines.map(
                            (JournalLine line) => Padding(
                              padding: const EdgeInsets.symmetric(vertical: 3),
                              child: Row(
                                children: <Widget>[
                                  Expanded(
                                    child: Text(line.accountId.split('_').last),
                                  ),
                                  SizedBox(
                                    width: 100,
                                    child: MoneyText(
                                      amount: line.debit,
                                      locale: locale,
                                    ),
                                  ),
                                  SizedBox(
                                    width: 100,
                                    child: MoneyText(
                                      amount: line.credit,
                                      locale: locale,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const Divider(),
                          Row(
                            children: <Widget>[
                              Expanded(
                                child: Text(
                                  '${s.debit}: ${entry.totalDebitBase().format(locale: locale)}',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                              if (entry.status == JournalStatus.draft &&
                                  canApprove)
                                TextButton.icon(
                                  onPressed: () =>
                                      _approve(context, ref, entry),
                                  icon: const Icon(Icons.fact_check_outlined),
                                  label: Text(s.approve),
                                ),
                              if (entry.status == JournalStatus.approved &&
                                  canPost)
                                TextButton.icon(
                                  onPressed: () =>
                                      _postApproved(context, ref, entry),
                                  icon: const Icon(Icons.publish_outlined),
                                  label: Text(s.post),
                                ),
                              if (entry.status == JournalStatus.posted &&
                                  canReverse)
                                TextButton.icon(
                                  onPressed: () =>
                                      _reverse(context, ref, entry),
                                  icon: const Icon(Icons.undo),
                                  label: Text(s.reversal),
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
      ),
    );
  }

  static Future<void> _approve(
    BuildContext context,
    WidgetRef ref,
    JournalEntry entry,
  ) async {
    final AppStrings s = AppLocalizations.of(context);
    try {
      final Storage storage = await ref.read(storageProvider.future);
      final AppUser? user = ref.read(currentUserProvider);
      if (user != null && !user.has(Permissions.journalApprove)) {
        throw PermissionFailure(s.noPermission);
      }
      await storage.transaction((StorageExecutor tx) async {
        await ref
            .read(journalEngineProvider)
            .approve(entry.id, tx, actorId: user?.id ?? '');
      });
      if (context.mounted) ref.invalidate(_journalProvider);
    } catch (error) {
      if (context.mounted) showFailure(context, error);
    }
  }

  static Future<void> _postApproved(
    BuildContext context,
    WidgetRef ref,
    JournalEntry entry,
  ) async {
    final AppStrings s = AppLocalizations.of(context);
    final AppUser? user = ref.read(currentUserProvider);
    if (user != null && !user.has(Permissions.journalPost)) {
      showFailure(context, PermissionFailure(s.noPermission));
      return;
    }
    if (!await confirmAction(
      context,
      title: s.post,
      message: '${entry.number} · ${entry.description}',
    )) {
      return;
    }
    try {
      final Storage storage = await ref.read(storageProvider.future);
      await storage.transaction((StorageExecutor tx) async {
        await ref
            .read(journalEngineProvider)
            .postApproved(entry.id, tx, actorId: user?.id ?? '');
      });
      if (context.mounted) ref.invalidate(_journalProvider);
    } catch (error) {
      if (context.mounted) showFailure(context, error);
    }
  }

  static Future<void> _reverse(
    BuildContext context,
    WidgetRef ref,
    JournalEntry entry,
  ) async {
    final AppStrings s = AppLocalizations.of(context);
    if (!await confirmAction(
      context,
      title: s.reversal,
      message: s.reversalConfirm,
    )) {
      return;
    }
    try {
      final Storage storage = await ref.read(storageProvider.future);
      final AppUser? user = ref.read(currentUserProvider);
      final Organization? org = await ref.read(
        activeOrganizationProvider.future,
      );
      if (org == null) return;
      if (user != null && !user.has(Permissions.journalReversal)) {
        throw PermissionFailure(s.noPermission);
      }
      await storage.transaction((StorageExecutor tx) async {
        await ref
            .read(journalEngineProvider)
            .reverse(
              entry.id,
              tx,
              actorId: user?.id ?? '',
              date: DateTime.now(),
            );
      });
      if (context.mounted) ref.invalidate(_journalProvider);
    } catch (error) {
      if (context.mounted) showFailure(context, error);
    }
  }

  static Future<void> _showNewJournal(
    BuildContext context,
    WidgetRef ref,
  ) async {
    final AppStrings s = AppLocalizations.of(context);
    final Organization? org = await ref.read(activeOrganizationProvider.future);
    if (org == null || !context.mounted) return;
    final Storage storage = await ref.read(storageProvider.future);
    final List<Map<String, Object?>> accountRows = await storage.query(
      'accounts',
      where: 'organization_id = ? AND is_postable = 1 AND is_active = 1',
      whereArgs: <Object?>[org.id],
      orderBy: 'code ASC',
    );
    if (accountRows.isEmpty || !context.mounted) return;
    final TextEditingController description = TextEditingController();
    final List<_DraftLineController> lines = <_DraftLineController>[
      _DraftLineController(accountRows),
      _DraftLineController(accountRows),
    ];
    final String? action =
        await showDialog<String>(
          context: context,
          builder: (BuildContext ctx) => StatefulBuilder(
            builder: (BuildContext ctx, StateSetter setState) => AlertDialog(
              title: Text(s.newJournal),
              content: SizedBox(
                width: 720,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      TextField(
                        controller: description,
                        decoration: InputDecoration(labelText: s.description),
                      ),
                      const SizedBox(height: 12),
                      ...lines.asMap().entries.map(
                        (MapEntry<int, _DraftLineController> entry) => Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: Row(
                            children: <Widget>[
                              Expanded(
                                flex: 3,
                                child: DropdownButtonFormField<String>(
                                  initialValue: entry.value.accountId,
                                  isExpanded: true,
                                  decoration: InputDecoration(
                                    labelText: '${s.account} ${entry.key + 1}',
                                  ),
                                  items: accountRows
                                      .map(
                                        (Map<String, Object?> a) =>
                                            DropdownMenuItem<String>(
                                              value: a['id'] as String,
                                              child: Text(
                                                '${a['code']} · ${a['name']}',
                                              ),
                                            ),
                                      )
                                      .toList(),
                                  onChanged: (String? v) => setState(
                                    () => entry.value.accountId = v!,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              SizedBox(
                                width: 110,
                                child: TextField(
                                  controller: entry.value.debit,
                                  decoration: InputDecoration(
                                    labelText: s.debit,
                                  ),
                                  keyboardType: TextInputType.number,
                                ),
                              ),
                              const SizedBox(width: 8),
                              SizedBox(
                                width: 110,
                                child: TextField(
                                  controller: entry.value.credit,
                                  decoration: InputDecoration(
                                    labelText: s.credit,
                                  ),
                                  keyboardType: TextInputType.number,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      TextButton.icon(
                        onPressed: () => setState(
                          () => lines.add(_DraftLineController(accountRows)),
                        ),
                        icon: const Icon(Icons.add),
                        label: Text(s.addLine),
                      ),
                    ],
                  ),
                ),
              ),
              actions: <Widget>[
                TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: Text(s.cancel),
                ),
                OutlinedButton(
                  onPressed: () => Navigator.pop(ctx, 'draft'),
                  child: Text(s.saveDraft),
                ),
                FilledButton(
                  onPressed: () => Navigator.pop(ctx, 'post'),
                  child: Text(s.post),
                ),
              ],
            ),
          ),
        );
    if (action == null || !context.mounted) return;
    final String currency = org.functionalCurrency;
    final List<JournalLine> journalLines = <JournalLine>[];
    for (final _DraftLineController line in lines) {
      final Decimal d =
          Decimal.tryParse(line.debit.text.trim().replaceAll(',', '')) ??
          Decimal.zero;
      final Decimal c =
          Decimal.tryParse(line.credit.text.trim().replaceAll(',', '')) ??
          Decimal.zero;
      if (d <= Decimal.zero && c <= Decimal.zero) continue;
      journalLines.add(
        JournalLine(
          accountId: line.accountId,
          debit: Money.fromDecimal(d, currency),
          credit: Money.fromDecimal(c, currency),
        ),
      );
    }
    try {
      final AppUser? user = ref.read(currentUserProvider);
      if (action == 'draft') {
        if (user != null &&
            !user.has(Permissions.journalCreate) &&
            !user.has(Permissions.journalPost)) {
          throw PermissionFailure(s.noPermission);
        }
      } else if (user != null && !user.has(Permissions.journalPost)) {
        throw PermissionFailure(s.noPermission);
      }
      await storage.transaction((StorageExecutor tx) async {
        final engine = ref.read(journalEngineProvider);
        final JournalDraft draft = JournalDraft(
          organizationId: org.id,
          date: DateTime.now(),
          description: description.text.trim().isEmpty
              ? s.newJournal
              : description.text.trim(),
          lines: journalLines,
          currency: currency,
        );
        if (action == 'draft') {
          await engine.saveDraft(draft, tx, actorId: user?.id ?? '');
        } else {
          await engine.post(draft, tx, actorId: user?.id ?? '');
        }
      });
      if (context.mounted) ref.invalidate(_journalProvider);
    } catch (error) {
      if (context.mounted) showFailure(context, error);
    }
  }
}

class _StatusChip extends StatelessWidget {
  const _StatusChip({required this.status, required this.locale});

  final String status;
  final String locale;

  @override
  Widget build(BuildContext context) {
    final Color color = switch (status) {
      'posted' => AppColors.success,
      'reversed' => AppColors.danger,
      'approved' => AppColors.teal,
      _ => AppColors.amber,
    };
    final String label = switch (status) {
      'posted' => locale == 'ar' ? 'مرحّل' : 'Posted',
      'reversed' => locale == 'ar' ? 'معكوس' : 'Reversed',
      'approved' => locale == 'ar' ? 'معتمد' : 'Approved',
      _ => locale == 'ar' ? 'مسودة' : 'Draft',
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontWeight: FontWeight.w700,
          fontSize: 12,
        ),
      ),
    );
  }
}

class _DraftLineController {
  _DraftLineController(List<Map<String, Object?>> accounts)
    : accountId = accounts.first['id'] as String;

  String accountId;
  final TextEditingController debit = TextEditingController();
  final TextEditingController credit = TextEditingController();
}
