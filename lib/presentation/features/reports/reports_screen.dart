// ignore_for_file: deprecated_member_use
import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:muss/core/errors/failures.dart';
import 'package:muss/core/l10n/app_localizations.dart';
import 'package:muss/core/storage/storage.dart';
import 'package:muss/data/export/report_exporter.dart';
import 'package:muss/domain/accounting/financial_statements.dart';
import 'package:muss/domain/entities/accounting.dart';
import 'package:muss/domain/entities/organization.dart';
import 'package:muss/presentation/features/reports/report_catalog.dart';
import 'package:muss/presentation/features/reports/report_usage.dart';
import 'package:muss/presentation/providers/app_providers.dart';
import 'package:muss/presentation/widgets/ui_kit.dart';
import 'package:path_provider/path_provider.dart';

class ReportQuery {
  const ReportQuery({
    required this.reportId,
    this.fromDate,
    this.toDate,
    this.accountId,
    this.branchId,
  });

  final String reportId;
  final DateTime? fromDate;
  final DateTime? toDate;
  final String? accountId;
  final String? branchId;

  ReportQuery copyWith({
    String? reportId,
    DateTime? fromDate,
    DateTime? toDate,
    String? accountId,
    bool clearAccount = false,
    String? branchId,
    bool clearBranch = false,
  }) => ReportQuery(
    reportId: reportId ?? this.reportId,
    fromDate: fromDate ?? this.fromDate,
    toDate: toDate ?? this.toDate,
    accountId: clearAccount ? null : (accountId ?? this.accountId),
    branchId: clearBranch ? null : (branchId ?? this.branchId),
  );
}

final _reportProvider = FutureProvider.family<ReportTable, ReportQuery>((
  ref,
  query,
) async {
  final Storage storage = await ref.watch(storageProvider.future);
  final Organization? org = await ref.watch(activeOrganizationProvider.future);
  final AppStrings strings = AppStrings(
    AppLocalizations.isArabic(ref.read(localeProvider)) ? 'ar' : 'en',
  );
  final String locale = strings.languageCode;
  if (org == null) {
    return ReportTable(
      title: strings.noDataYet,
      headers: <String>[],
      rows: const <List<String>>[],
    );
  }
  return buildReportTable(
    reportId: query.reportId,
    statements: ref.read(statementsProvider),
    tx: storage,
    organizationId: org.id,
    filter: ReportFilter(
      fromDate: query.fromDate,
      toDate: query.toDate,
      accountId: query.accountId,
      branchId: query.branchId,
      currency: org.functionalCurrency,
    ),
    strings: strings,
    locale: locale,
  );
});

final _reportAccountsProvider = FutureProvider<List<Account>>((ref) async {
  final Storage storage = await ref.watch(storageProvider.future);
  final Organization? org = await ref.watch(activeOrganizationProvider.future);
  if (org == null) return const <Account>[];
  return ref.read(statementsProvider).accounts(storage, org.id);
});

final _reportBranchesProvider = FutureProvider<List<Map<String, Object?>>>((
  ref,
) async {
  final Storage storage = await ref.watch(storageProvider.future);
  final Organization? org = await ref.watch(activeOrganizationProvider.future);
  if (org == null) return const <Map<String, Object?>>[];
  return storage.query(
    'branches',
    where: 'organization_id = ?',
    whereArgs: <Object?>[org.id],
    orderBy: 'name ASC',
  );
});

class ReportsScreen extends ConsumerStatefulWidget {
  const ReportsScreen({
    super.key,
    this.initialReportId,
    this.initialFrom,
    this.initialTo,
    this.initialBranchId,
  });

  final String? initialReportId;
  final DateTime? initialFrom;
  final DateTime? initialTo;
  final String? initialBranchId;

  @override
  ConsumerState<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends ConsumerState<ReportsScreen> {
  late ReportQuery _query;
  final ReportExporter _exporter = const ReportExporter();

  @override
  void initState() {
    super.initState();
    _query = _initialQuery();
    unawaited(_trackReportUsage(_query.reportId));
  }

  Future<void> _trackReportUsage(String reportId) async {
    await recordReportUsage(reportId);
    if (mounted) ref.invalidate(reportUsageProvider);
  }

  ReportQuery _initialQuery() {
    String reportId = widget.initialReportId ?? 'trial_balance';
    if (!reportCatalog.any((ReportSpec r) => r.id == reportId)) {
      reportId = 'trial_balance';
    }
    return ReportQuery(
      reportId: reportId,
      fromDate: widget.initialFrom,
      toDate: widget.initialTo,
      branchId: widget.initialBranchId,
    );
  }

  @override
  void didUpdateWidget(covariant ReportsScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialReportId != widget.initialReportId ||
        oldWidget.initialFrom != widget.initialFrom ||
        oldWidget.initialTo != widget.initialTo ||
        oldWidget.initialBranchId != widget.initialBranchId) {
      final ReportQuery previous = _query;
      setState(() => _query = _initialQuery());
      if (_query.reportId != previous.reportId) {
        unawaited(_trackReportUsage(_query.reportId));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppStrings s = AppLocalizations.of(context);
    final bool rtl = AppLocalizations.isArabic(Localizations.localeOf(context));
    final String locale = rtl ? 'ar' : 'en';
    final AsyncValue<ReportTable> table = ref.watch(_reportProvider(_query));
    final AsyncValue<List<Account>> accounts = ref.watch(
      _reportAccountsProvider,
    );
    final AsyncValue<List<Map<String, Object?>>> branches = ref.watch(
      _reportBranchesProvider,
    );

    return AsyncView<ReportTable>(
      value: table,
      onRetry: () => ref.invalidate(_reportProvider(_query)),
      builder: (BuildContext context, ReportTable data) => ListView(
        padding: const EdgeInsets.all(18),
        children: <Widget>[
          Text(s.reportList, style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 14),
          SectionCard(
            title: s.reportFilters,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                DropdownButtonFormField<String>(
                  initialValue: _query.reportId,
                  isExpanded: true,
                  decoration: InputDecoration(labelText: s.reportType),
                  items: reportCatalog
                      .map(
                        (ReportSpec r) => DropdownMenuItem<String>(
                          value: r.id,
                          child: Text(r.label(s)),
                        ),
                      )
                      .toList(),
                  onChanged: (String? v) {
                    if (v == null) return;
                    setState(
                      () => _query = _query.copyWith(reportId: v),
                    );
                    unawaited(_trackReportUsage(v));
                  },
                ),
                const SizedBox(height: 12),
                Row(
                  children: <Widget>[
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => _pickDate(context, isFrom: true),
                        icon: const Icon(Icons.date_range),
                        label: Text(
                          _query.fromDate == null
                              ? s.fromDate
                              : '${s.fromDate}: ${formatDate(_query.fromDate!, locale)}',
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => _pickDate(context, isFrom: false),
                        icon: const Icon(Icons.date_range),
                        label: Text(
                          _query.toDate == null
                              ? s.toDate
                              : '${s.toDate}: ${formatDate(_query.toDate!, locale)}',
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                AsyncView<List<Map<String, Object?>>>(
                  value: branches,
                  onRetry: () => ref.invalidate(_reportBranchesProvider),
                  builder:
                      (BuildContext context, List<Map<String, Object?>> list) =>
                          DropdownButtonFormField<String?>(
                            initialValue: _query.branchId,
                            isExpanded: true,
                            decoration: InputDecoration(labelText: s.branch),
                            items: <DropdownMenuItem<String?>>[
                              DropdownMenuItem<String?>(
                                value: null,
                                child: Text(s.allBranches),
                              ),
                              ...list.map(
                                (Map<String, Object?> b) =>
                                    DropdownMenuItem<String?>(
                                      value: b['id'] as String,
                                      child: Text((b['name'] as String?) ?? ''),
                                    ),
                              ),
                            ],
                            onChanged: (String? v) => setState(
                              () => _query = v == null
                                  ? _query.copyWith(clearBranch: true)
                                  : _query.copyWith(branchId: v),
                            ),
                          ),
                ),
                const SizedBox(height: 12),
                if (_query.reportId == 'general_ledger')
                  AsyncView<List<Account>>(
                    value: accounts,
                    onRetry: () => ref.invalidate(_reportAccountsProvider),
                    builder: (BuildContext context, List<Account> list) =>
                        DropdownButtonFormField<String?>(
                          initialValue: _query.accountId,
                          isExpanded: true,
                          decoration: InputDecoration(labelText: s.account),
                          items: <DropdownMenuItem<String?>>[
                            DropdownMenuItem<String?>(
                              value: null,
                              child: Text(s.allAccounts),
                            ),
                            ...list
                                .where((Account a) => a.isPostable)
                                .map(
                                  (Account a) => DropdownMenuItem<String?>(
                                    value: a.id,
                                    child: Text('${a.code} · ${a.name}'),
                                  ),
                                ),
                          ],
                          onChanged: (String? v) => setState(
                            () => _query = v == null
                                ? _query.copyWith(clearAccount: true)
                                : _query.copyWith(accountId: v),
                          ),
                        ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: <Widget>[
              OutlinedButton.icon(
                onPressed: () => _export(context, format: 'csv'),
                icon: const Icon(Icons.table_view_outlined),
                label: Text(s.exportCsv),
              ),
              OutlinedButton.icon(
                onPressed: () => _export(context, format: 'xlsx'),
                icon: const Icon(Icons.grid_on),
                label: Text(s.exportExcel),
              ),
              FilledButton.icon(
                onPressed: () => _printPdf(context, data, rtl),
                icon: const Icon(Icons.picture_as_pdf_outlined),
                label: Text(s.exportPdf),
              ),
            ],
          ),
          const SizedBox(height: 16),
          SectionCard(
            title: data.title,
            subtitle: s.postedJournals,
            child: data.rows.isEmpty
                ? EmptyState(title: s.noReportData)
                : SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: DataTable(
                      columns: data.headers
                          .map((String h) => DataColumn(label: Text(h)))
                          .toList(),
                      rows: data.rows
                          .map(
                            (List<String> row) => DataRow(
                              cells: row
                                  .map((String cell) => DataCell(Text(cell)))
                                  .toList(),
                            ),
                          )
                          .toList(),
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  Future<void> _printPdf(
    BuildContext context,
    ReportTable data,
    bool rtl,
  ) async {
    final AppStrings s = AppLocalizations.of(context);
    final AppUser? user = ref.read(currentUserProvider);
    if (user != null && !user.has(Permissions.reportsExport)) {
      showFailure(context, PermissionFailure(s.noPermission));
      return;
    }
    try {
      await _exporter.printOrSharePdf(data, rtl: rtl);
    } catch (error) {
      if (context.mounted) showFailure(context, error);
    }
  }

  Future<void> _pickDate(BuildContext context, {required bool isFrom}) async {
    final DateTime now = DateTime.now();
    final DateTime initial = (isFrom ? _query.fromDate : _query.toDate) ?? now;
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked == null || !mounted) return;
    setState(
      () => _query = isFrom
          ? _query.copyWith(fromDate: picked)
          : _query.copyWith(toDate: picked),
    );
  }

  Future<void> _export(BuildContext context, {required String format}) async {
    final AppStrings s = AppLocalizations.of(context);
    final ReportTable? data = ref.read(_reportProvider(_query)).value;
    if (data == null) {
      showFailure(context, s.loading);
      return;
    }
    final AppUser? user = ref.read(currentUserProvider);
    if (user != null && !user.has(Permissions.reportsExport)) {
      showFailure(context, PermissionFailure(s.noPermission));
      return;
    }
    try {
      final Directory directory = await getApplicationDocumentsDirectory();
      final String name =
          '${_query.reportId}_${DateTime.now().millisecondsSinceEpoch}';
      final String path = format == 'csv'
          ? (await _exporter.writeCsv(data, directory, name)).path
          : (await _exporter.writeXlsx(data, directory, name)).path;
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('${s.exportCsv} / ${s.exportExcel}: $path')),
        );
      }
    } catch (error) {
      if (context.mounted) showFailure(context, error);
    }
  }
}
