// ignore_for_file: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:muss/core/l10n/app_localizations.dart';
import 'package:muss/core/money/money.dart';
import 'package:muss/core/storage/storage.dart';
import 'package:muss/core/utils/id.dart';
import 'package:muss/domain/entities/organization.dart';
import 'package:muss/domain/entities/payroll_assets.dart';
import 'package:muss/domain/services/payroll_service.dart';
import 'package:muss/presentation/providers/app_providers.dart';
import 'package:muss/presentation/widgets/ui_kit.dart';

class PayrollOverview {
  const PayrollOverview({
    required this.employees,
    required this.runs,
    required this.cashAccounts,
  });

  final List<Employee> employees;
  final List<Map<String, Object?>> runs;
  final List<Map<String, Object?>> cashAccounts;
}

final _payrollProvider = FutureProvider<PayrollOverview>((ref) async {
  final Storage storage = await ref.watch(storageProvider.future);
  final Organization? org = await ref.watch(activeOrganizationProvider.future);
  if (org == null) {
    return const PayrollOverview(
      employees: <Employee>[],
      runs: <Map<String, Object?>>[],
      cashAccounts: <Map<String, Object?>>[],
    );
  }
  final List<Map<String, Object?>> employeeRows = await storage.query(
    'employees',
    where: 'organization_id = ? AND is_active = 1',
    whereArgs: <Object?>[org.id],
    orderBy: 'name ASC',
  );
  final List<Map<String, Object?>> runs = await storage.query(
    'payroll_runs',
    where: 'organization_id = ?',
    whereArgs: <Object?>[org.id],
    orderBy: 'created_at DESC',
    limit: 20,
  );
  final List<Map<String, Object?>> cash = await storage.query(
    'cash_accounts',
    where: 'organization_id = ? AND is_active = 1',
    whereArgs: <Object?>[org.id],
  );
  return PayrollOverview(
    employees: employeeRows.map(Employee.fromMap).toList(growable: false),
    runs: runs,
    cashAccounts: cash,
  );
});

class PayrollScreen extends ConsumerWidget {
  const PayrollScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppStrings s = AppLocalizations.of(context);
    final String locale =
        AppLocalizations.isArabic(Localizations.localeOf(context))
        ? 'ar'
        : 'en';
    final AsyncValue<PayrollOverview> overview = ref.watch(_payrollProvider);
    return AsyncView<PayrollOverview>(
      value: overview,
      onRetry: () => ref.invalidate(_payrollProvider),
      builder: (BuildContext context, PayrollOverview data) => ListView(
        padding: const EdgeInsets.all(18),
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  s.payroll,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ),
              FilledButton.icon(
                onPressed: data.employees.isEmpty || data.cashAccounts.isEmpty
                    ? null
                    : () => _runPayroll(context, ref, data),
                icon: const Icon(Icons.play_arrow),
                label: Text(s.runPayroll),
              ),
              const SizedBox(width: 10),
              OutlinedButton.icon(
                onPressed: () => _addEmployee(context, ref),
                icon: const Icon(Icons.person_add_outlined),
                label: Text(s.add),
              ),
            ],
          ),
          const SizedBox(height: 14),
          SectionCard(
            title: s.employee,
            child: data.employees.isEmpty
                ? EmptyState(title: s.noDataYet, message: s.noDataHint)
                : Column(
                    children: data.employees
                        .map(
                          (Employee e) => ListTile(
                            dense: true,
                            title: Text('${e.code} · ${e.name}'),
                            subtitle: Text(e.department),
                            trailing: MoneyText(
                              amount: e.basicSalary ?? Money.zero(e.currency),
                              locale: locale,
                            ),
                          ),
                        )
                        .toList(),
                  ),
          ),
          const SizedBox(height: 18),
          SectionCard(
            title: s.payroll,
            child: data.runs.isEmpty
                ? EmptyState(title: s.noDataYet, message: s.noDataHint)
                : Column(
                    children: data.runs
                        .map(
                          (Map<String, Object?> r) => ListTile(
                            dense: true,
                            title: Text(r['period_name'] as String),
                            subtitle: Text(
                              '${r['start_date']} — ${r['end_date']}',
                            ),
                            trailing: Text(r['status'] as String),
                          ),
                        )
                        .toList(),
                  ),
          ),
        ],
      ),
    );
  }

  static Future<void> _addEmployee(BuildContext context, WidgetRef ref) async {
    final AppStrings s = AppLocalizations.of(context);
    final Organization? org = await ref.read(activeOrganizationProvider.future);
    if (org == null || !context.mounted) return;
    final TextEditingController code = TextEditingController();
    final TextEditingController name = TextEditingController();
    final TextEditingController salary = TextEditingController(text: '0.00');
    final TextEditingController department = TextEditingController();
    final bool ok =
        await showDialog<bool>(
          context: context,
          builder: (BuildContext ctx) => AlertDialog(
            title: Text(s.employee),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                TextField(
                  controller: code,
                  decoration: InputDecoration(labelText: s.code),
                  autofocus: true,
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: name,
                  decoration: InputDecoration(labelText: s.name),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: department,
                  decoration: InputDecoration(labelText: s.department),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: salary,
                  decoration: InputDecoration(labelText: s.grossPay),
                  keyboardType: TextInputType.number,
                ),
              ],
            ),
            actions: <Widget>[
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: Text(s.cancel),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: Text(s.save),
              ),
            ],
          ),
        ) ??
        false;
    if (!ok ||
        !context.mounted ||
        code.text.trim().isEmpty ||
        name.text.trim().isEmpty) {
      return;
    }
    try {
      final Storage storage = await ref.read(storageProvider.future);
      final Employee employee = Employee(
        id: const IdGenerator().newId(),
        organizationId: org.id,
        code: code.text.trim(),
        name: name.text.trim(),
        department: department.text.trim(),
        basicSalary: Money.parse(salary.text.trim(), org.functionalCurrency),
        currency: org.functionalCurrency,
      );
      await storage.transaction((StorageExecutor tx) async {
        await tx.insert('employees', employee.toMap());
      });
      if (context.mounted) ref.invalidate(_payrollProvider);
    } catch (error) {
      if (context.mounted) showFailure(context, error);
    }
  }

  static Future<void> _runPayroll(
    BuildContext context,
    WidgetRef ref,
    PayrollOverview data,
  ) async {
    final AppStrings s = AppLocalizations.of(context);
    final Organization? org = await ref.read(activeOrganizationProvider.future);
    if (org == null || !context.mounted) return;
    String? cashId = data.cashAccounts.first['id'] as String;
    final TextEditingController period = TextEditingController(
      text:
          '${DateTime.now().year}-${DateTime.now().month.toString().padLeft(2, '0')}',
    );
    final bool confirmed = await confirmAction(
      context,
      title: s.runPayroll,
      message: s.payrollConfirm,
    );
    if (!confirmed || !context.mounted) return;
    final bool ok =
        await showDialog<bool>(
          context: context,
          builder: (BuildContext ctx) => AlertDialog(
            title: Text(s.runPayroll),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                TextField(
                  controller: period,
                  decoration: InputDecoration(labelText: s.period),
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  initialValue: cashId,
                  isExpanded: true,
                  decoration: InputDecoration(labelText: s.cash),
                  items: data.cashAccounts
                      .map(
                        (Map<String, Object?> a) => DropdownMenuItem<String>(
                          value: a['id'] as String,
                          child: Text(a['name'] as String),
                        ),
                      )
                      .toList(),
                  onChanged: (String? v) => cashId = v,
                ),
              ],
            ),
            actions: <Widget>[
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: Text(s.cancel),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: Text(s.confirm),
              ),
            ],
          ),
        ) ??
        false;
    if (!ok || !context.mounted || cashId == null) return;
    try {
      final AppUser? user = ref.read(currentUserProvider);
      final Storage storage = await ref.read(storageProvider.future);
      final DateTime now = DateTime.now();
      await storage.transaction((StorageExecutor tx) async {
        await ref
            .read(payrollServiceProvider)
            .run(
              tx,
              organizationId: org.id,
              periodName: period.text.trim(),
              startDate: DateTime(now.year, now.month, 1),
              endDate: DateTime(now.year, now.month + 1, 0),
              slips: <PayslipInput>[
                for (final Employee e in data.employees)
                  PayslipInput(
                    employeeId: e.id,
                    allowances: Money.zero(e.currency),
                    deductions: Money.zero(e.currency),
                  ),
              ],
              cashAccountId: cashId!,
              actorId: user?.id ?? '',
            );
      });
      if (context.mounted) ref.invalidate(_payrollProvider);
    } catch (error) {
      if (context.mounted) showFailure(context, error);
    }
  }
}
