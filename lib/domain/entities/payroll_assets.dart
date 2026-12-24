import 'package:decimal/decimal.dart';
import 'package:muss/core/money/money.dart';

class Employee {
  const Employee({
    required this.id,
    required this.organizationId,
    required this.code,
    required this.name,
    this.email = '',
    this.phone = '',
    this.department = '',
    this.basicSalary,
    this.currency = 'SAR',
    this.hireDate,
    this.isActive = true,
  });

  final String id;
  final String organizationId;
  final String code;
  final String name;
  final String email;
  final String phone;
  final String department;
  final Money? basicSalary;
  final String currency;
  final DateTime? hireDate;
  final bool isActive;

  Map<String, Object?> toMap() => <String, Object?>{
        'id': id,
        'organization_id': organizationId,
        'code': code,
        'name': name,
        'email': email,
        'phone': phone,
        'department': department,
        'basic_salary': basicSalary?.toString(),
        'currency': currency,
        'hire_date': hireDate?.toIso8601String().substring(0, 10),
        'is_active': isActive ? 1 : 0,
      };

  factory Employee.fromMap(Map<String, Object?> map) {
    final String currency = (map['currency'] as String?) ?? 'SAR';
    return Employee(
      id: map['id'] as String,
      organizationId: map['organization_id'] as String,
      code: (map['code'] as String?) ?? '',
      name: map['name'] as String,
      email: (map['email'] as String?) ?? '',
      phone: (map['phone'] as String?) ?? '',
      department: (map['department'] as String?) ?? '',
      basicSalary: Money.tryParse(map['basic_salary'] as String?, currency),
      currency: currency,
      hireDate: map['hire_date'] == null
          ? null
          : DateTime.parse(map['hire_date'] as String),
      isActive: (map['is_active'] as int?) != 0,
    );
  }
}

class PayrollRun {
  const PayrollRun({
    required this.id,
    required this.organizationId,
    required this.periodName,
    required this.startDate,
    required this.endDate,
    this.status = 'draft',
    this.journalEntryId,
    this.createdAt,
  });

  final String id;
  final String organizationId;
  final String periodName;
  final DateTime startDate;
  final DateTime endDate;
  final String status;
  final String? journalEntryId;
  final DateTime createdAt;

  Map<String, Object?> toMap() => <String, Object?>{
        'id': id,
        'organization_id': organizationId,
        'period_name': periodName,
        'start_date': startDate.toIso8601String().substring(0, 10),
        'end_date': endDate.toIso8601String().substring(0, 10),
        'status': status,
        'journal_entry_id': journalEntryId,
        'created_at': createdAt.toIso8601String(),
      };
}

class Payslip {
  const Payslip({
    required this.id,
    required this.organizationId,
    required this.payrollRunId,
    required this.employeeId,
    required this.gross,
    required this.allowances,
    required this.deductions,
    required this.net,
    this.componentsJson = '{}',
  });

  final String id;
  final String organizationId;
  final String payrollRunId;
  final String employeeId;
  final Money gross;
  final Money allowances;
  final Money deductions;
  final Money net;
  final String componentsJson;

  Map<String, Object?> toMap() => <String, Object?>{
        'id': id,
        'organization_id': organizationId,
        'payroll_run_id': payrollRunId,
        'employee_id': employeeId,
        'gross': gross.toString(),
        'allowances': allowances.toString(),
        'deductions': deductions.toString(),
        'net': net.toString(),
        'components_json': componentsJson,
      };
}

enum DepreciationMethod { straightLine, decliningBalance }

class FixedAsset {
  const FixedAsset({
    required this.id,
    required this.organizationId,
    required this.code,
    required this.name,
    required this.category,
    required this.acquisitionDate,
    required this.acquisitionCost,
    required this.assetAccountId,
    required this.accumulatedDepreciationAccountId,
    required this.depreciationExpenseAccountId,
    this.method = DepreciationMethod.straightLine,
    this.usefulLifeMonths = 60,
    this.residualValue,
    this.accumulatedDepreciation,
    this.status = 'active',
    this.disposalDate,
    this.disposalProceeds,
  });

  final String id;
  final String organizationId;
  final String code;
  final String name;
  final String category;
  final DateTime acquisitionDate;
  final Money acquisitionCost;
  final String assetAccountId;
  final String accumulatedDepreciationAccountId;
  final String depreciationExpenseAccountId;
  final DepreciationMethod method;
  final int usefulLifeMonths;
  final Money? residualValue;
  final Money? accumulatedDepreciation;
  final String status;
  final DateTime? disposalDate;
  final Money? disposalProceeds;

  Money get bookValue =>
      acquisitionCost - (accumulatedDepreciation ?? Money.zero(acquisitionCost.currency));

  /// Monthly depreciation for the requested period number (1-based).
  /// Straight-line uses the depreciable base over useful life; declining balance
  /// applies the rate to the opening book value, never below residual value.
  Money monthlyDepreciation(int periodNumber) {
    final Money residual = residualValue ?? Money.zero(acquisitionCost.currency);
    final Money depreciable = acquisitionCost - residual;
    if (depreciable.isNegative || periodNumber > usefulLifeMonths || periodNumber < 1) {
      return Money.zero(acquisitionCost.currency);
    }
    final Money accumulated = accumulatedDepreciation ?? Money.zero(acquisitionCost.currency);
    final Money remaining = acquisitionCost - accumulated - residual;
    if (remaining.isNegative || remaining.isZero) {
      return Money.zero(acquisitionCost.currency);
    }
    switch (method) {
      case DepreciationMethod.straightLine:
        final Money monthly = depreciable.dividedBy(Decimal.fromInt(usefulLifeMonths));
        return monthly > remaining ? remaining : monthly;
      case DepreciationMethod.decliningBalance:
        final Decimal rate = divideDecimal(
          Decimal.fromInt(2),
          Decimal.fromInt(usefulLifeMonths),
          scale: 10,
        );
        final Money opening = acquisitionCost - accumulated;
        final Money monthly = opening * rate;
        return monthly > remaining ? remaining : monthly;
    }
  }

  Map<String, Object?> toMap() => <String, Object?>{
        'id': id,
        'organization_id': organizationId,
        'code': code,
        'name': name,
        'category': category,
        'acquisition_date': acquisitionDate.toIso8601String().substring(0, 10),
        'acquisition_cost': acquisitionCost.toString(),
        'asset_account_id': assetAccountId,
        'accumulated_depreciation_account_id': accumulatedDepreciationAccountId,
        'depreciation_expense_account_id': depreciationExpenseAccountId,
        'method': method.name,
        'useful_life_months': usefulLifeMonths,
        'residual_value': residualValue?.toString(),
        'accumulated_depreciation': (accumulatedDepreciation ?? Money.zero(acquisitionCost.currency)).toString(),
        'status': status,
        'disposal_date': disposalDate?.toIso8601String().substring(0, 10),
        'disposal_proceeds': disposalProceeds?.toString(),
      };

  factory FixedAsset.fromMap(Map<String, Object?> map) {
    final String currency = 'SAR';
    return FixedAsset(
      id: map['id'] as String,
      organizationId: map['organization_id'] as String,
      code: (map['code'] as String?) ?? '',
      name: map['name'] as String,
      category: (map['category'] as String?) ?? '',
      acquisitionDate: DateTime.parse(map['acquisition_date'] as String),
      acquisitionCost: moneyFromMap(map, 'acquisition_cost', currency),
      assetAccountId: map['asset_account_id'] as String,
      accumulatedDepreciationAccountId: map['accumulated_depreciation_account_id'] as String,
      depreciationExpenseAccountId: map['depreciation_expense_account_id'] as String,
      method: map['method'] == 'declining_balance'
          ? DepreciationMethod.decliningBalance
          : DepreciationMethod.straightLine,
      usefulLifeMonths: (map['useful_life_months'] as int?) ?? 60,
      residualValue: Money.tryParse(map['residual_value'] as String?, currency),
      accumulatedDepreciation: Money.tryParse(map['accumulated_depreciation'] as String?, currency),
      status: (map['status'] as String?) ?? 'active',
      disposalDate: map['disposal_date'] == null
          ? null
          : DateTime.parse(map['disposal_date'] as String),
      disposalProceeds: Money.tryParse(map['disposal_proceeds'] as String?, currency),
    );
  }
}
