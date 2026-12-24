import 'package:muss/core/money/money.dart';

/// A budget line for one account over a date range, optionally scoped to a
/// branch. Budget figures are planning inputs; actuals are always projected
/// from posted journal lines.
class Budget {
  const Budget({
    required this.id,
    required this.organizationId,
    required this.name,
    required this.periodStart,
    required this.periodEnd,
    required this.accountId,
    required this.amount,
    this.branchId,
  });

  final String id;
  final String organizationId;
  final String name;
  final DateTime periodStart;
  final DateTime periodEnd;
  final String accountId;
  final String? branchId;
  final Money amount;

  Map<String, Object?> toMap() => <String, Object?>{
    'id': id,
    'organization_id': organizationId,
    'name': name,
    'period_start': _date(periodStart),
    'period_end': _date(periodEnd),
    'account_id': accountId,
    'branch_id': branchId,
    'amount': amount.toString(),
  };

  factory Budget.fromMap(Map<String, Object?> map, {String currency = 'SAR'}) =>
      Budget(
        id: map['id'] as String,
        organizationId: map['organization_id'] as String,
        name: (map['name'] as String?) ?? '',
        periodStart: DateTime.parse(map['period_start'] as String),
        periodEnd: DateTime.parse(map['period_end'] as String),
        accountId: map['account_id'] as String,
        branchId: map['branch_id'] as String?,
        amount: moneyFromMap(map, 'amount', currency),
      );

  static String _date(DateTime value) =>
      value.toIso8601String().substring(0, 10);
}

/// Budget compared with posted actual movement in the account's normal
/// balance direction. Variance = actual - budget (positive is over budget for
/// expenses or above target for revenue).
class BudgetVariance {
  const BudgetVariance({
    required this.budget,
    required this.actual,
    required this.variance,
  });

  final Budget budget;
  final Money actual;
  final Money variance;
}
