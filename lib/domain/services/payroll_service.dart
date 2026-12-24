import 'package:muss/core/errors/failures.dart';
import 'package:muss/core/money/money.dart';
import 'package:muss/core/storage/storage.dart';
import 'package:muss/core/utils/id.dart';
import 'package:muss/domain/accounting/chart_of_accounts.dart';
import 'package:muss/domain/accounting/journal_engine.dart';
import 'package:muss/domain/entities/accounting.dart';
import 'package:muss/domain/entities/payroll_assets.dart';

class PayslipInput {
  const PayslipInput({
    required this.employeeId,
    required this.allowances,
    required this.deductions,
    this.componentsJson = '{}',
  });

  final String employeeId;
  final Money allowances;
  final Money deductions;
  final String componentsJson;
}

/// Computes payslips and posts payroll journals from employee records.
/// Salary components are explicit inputs; no jurisdiction-specific statutory
/// formulas are assumed.
class PayrollService {
  const PayrollService(this._ids, {required this.journalEngine});

  final IdGenerator _ids;
  final JournalEngine journalEngine;

  Future<PayrollRun> run(
    StorageExecutor tx, {
    required String organizationId,
    required String periodName,
    required DateTime startDate,
    required DateTime endDate,
    required List<PayslipInput> slips,
    required String cashAccountId,
    bool payNetImmediately = true,
    String actorId = '',
  }) async {
    if (slips.isEmpty)
      throw const ValidationFailure('Payroll requires at least one employee');
    final List<Map<String, Object?>> cashRows = await tx.query(
      'cash_accounts',
      where: 'id = ? AND organization_id = ?',
      whereArgs: <Object?>[cashAccountId, organizationId],
      limit: 1,
    );
    if (cashRows.isEmpty) throw const NotFoundFailure('Cash account not found');
    final String cashGlAccount = cashRows.first['account_id'] as String;
    final String salaryExpense = StandardChartOfAccounts.idFor(
      organizationId,
      StandardChartOfAccounts.salaryExpense,
    );
    final String salariesPayable = StandardChartOfAccounts.idFor(
      organizationId,
      StandardChartOfAccounts.salariesPayable,
    );

    final Map<String, Employee> employeesById = <String, Employee>{};
    for (final PayslipInput input in slips) {
      final List<Map<String, Object?>> rows = await tx.query(
        'employees',
        where: 'id = ? AND organization_id = ?',
        whereArgs: <Object?>[input.employeeId, organizationId],
        limit: 1,
      );
      if (rows.isEmpty) {
        throw ValidationFailure('Employee ${input.employeeId} not found');
      }
      employeesById[input.employeeId] = Employee.fromMap(rows.first);
    }
    final String currency = employeesById.values.first.currency;
    for (final Employee employee in employeesById.values) {
      if (employee.currency != currency) {
        throw const ValidationFailure(
          'All payslips in a run must share one currency',
        );
      }
    }
    Money totalGross = Money.zero(currency);
    Money totalDeductions = Money.zero(currency);
    Money totalNet = Money.zero(currency);
    final List<Payslip> payslips = <Payslip>[];
    final List<JournalLine> expenseLines = <JournalLine>[];
    final List<JournalLine> creditLines = <JournalLine>[];

    int index = 0;
    for (final PayslipInput input in slips) {
      index++;
      final Employee employee = employeesById[input.employeeId]!;
      final Money basic = employee.basicSalary ?? Money.zero(currency);
      final Money gross = basic + input.allowances;
      final Money net = gross - input.deductions;
      if (net.isNegative) {
        throw ValidationFailure(
          'Deductions exceed gross pay for ${employee.name}',
        );
      }
      totalGross += gross;
      totalDeductions += input.deductions;
      totalNet += net;
      payslips.add(
        Payslip(
          id: _ids.newId(),
          organizationId: organizationId,
          payrollRunId: '',
          employeeId: employee.id,
          gross: gross,
          allowances: input.allowances,
          deductions: input.deductions,
          net: net,
          componentsJson: input.componentsJson,
        ),
      );
      expenseLines.add(
        JournalLine(
          accountId: salaryExpense,
          debit: gross,
          credit: Money.zero(currency),
          memo: employee.name,
          lineNo: index,
        ),
      );
      creditLines.add(
        JournalLine(
          accountId: salariesPayable,
          debit: Money.zero(currency),
          credit: net,
          memo: employee.name,
          lineNo: index,
        ),
      );
    }

    final String finalCurrency = currency;
    if (totalDeductions.isPositive) {
      creditLines.add(
        JournalLine(
          accountId: cashGlAccount,
          debit: Money.zero(finalCurrency),
          credit: totalDeductions,
          memo: 'Salary deductions / advances',
          lineNo: creditLines.length + 1,
        ),
      );
    }

    final String runId = _ids.newId();
    final JournalEntry journal = await journalEngine.post(
      JournalDraft(
        organizationId: organizationId,
        date: endDate,
        description: 'Payroll $periodName',
        lines: <JournalLine>[...expenseLines, ...creditLines],
        referenceType: 'payroll',
        referenceId: runId,
        currency: finalCurrency,
      ),
      tx,
      actorId: actorId,
      idempotencyKey: 'payroll:$organizationId:$periodName',
    );

    if (payNetImmediately && totalNet.isPositive) {
      await journalEngine.post(
        JournalDraft(
          organizationId: organizationId,
          date: endDate,
          description: 'Payroll disbursement $periodName',
          lines: <JournalLine>[
            JournalDraftBuilder.debit(salariesPayable, totalNet),
            JournalDraftBuilder.credit(cashGlAccount, totalNet),
          ],
          referenceType: 'payroll_disbursement',
          referenceId: runId,
          currency: finalCurrency,
        ),
        tx,
        actorId: actorId,
        idempotencyKey: 'payroll_disbursement:$organizationId:$periodName',
      );
    }

    final PayrollRun run = PayrollRun(
      id: runId,
      organizationId: organizationId,
      periodName: periodName,
      startDate: startDate,
      endDate: endDate,
      status: 'posted',
      journalEntryId: journal.id,
      createdAt: DateTime.now().toUtc(),
    );
    await tx.insert('payroll_runs', run.toMap());
    for (final Payslip slip in payslips) {
      await tx.insert('payslips', <String, Object?>{
        ...Payslip(
          id: slip.id,
          organizationId: slip.organizationId,
          payrollRunId: runId,
          employeeId: slip.employeeId,
          gross: slip.gross,
          allowances: slip.allowances,
          deductions: slip.deductions,
          net: slip.net,
          componentsJson: slip.componentsJson,
        ).toMap(),
      });
    }
    return run;
  }
}
