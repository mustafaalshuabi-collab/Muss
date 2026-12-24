import 'package:muss/core/money/money.dart';

/// The five fundamental accounting classes plus COGS.
enum AccountType {
  asset,
  liability,
  equity,
  revenue,
  expense,
  cogs;

  String get code => switch (this) {
        AccountType.asset => 'asset',
        AccountType.liability => 'liability',
        AccountType.equity => 'equity',
        AccountType.revenue => 'revenue',
        AccountType.expense => 'expense',
        AccountType.cogs => 'cogs',
      };

  static AccountType fromCode(String value) =>
      AccountType.values.firstWhere(
        (AccountType t) => t.code == value,
        orElse: () => throw ArgumentError('Unknown account type: $value'),
      );

  /// True when increases are recorded on the debit side.
  bool get isDebitNormal => this == AccountType.asset ||
      this == AccountType.expense ||
      this == AccountType.cogs;

  /// True when the account appears in the income statement.
  bool get isIncomeStatement =>
      this == AccountType.revenue ||
      this == AccountType.expense ||
      this == AccountType.cogs;

  /// True when the account appears in the balance sheet.
  bool get isBalanceSheet =>
      this == AccountType.asset ||
      this == AccountType.liability ||
      this == AccountType.equity;
}

class Account {
  const Account({
    required this.id,
    required this.organizationId,
    required this.code,
    required this.name,
    required this.type,
    this.subType = '',
    this.parentId,
    this.currency = 'SAR',
    this.openingBalance,
    this.isPostable = true,
    this.isActive = true,
    this.isReconciled = false,
    this.costCenterId,
  });

  final String id;
  final String organizationId;
  final String code;
  final String name;
  final AccountType type;
  final String subType;
  final String? parentId;
  final String currency;
  final Money? openingBalance;
  final bool isPostable;
  final bool isActive;
  final bool isReconciled;
  final String? costCenterId;

  Map<String, Object?> toMap() => <String, Object?>{
        'id': id,
        'organization_id': organizationId,
        'code': code,
        'name': name,
        'type': type.code,
        'sub_type': subType,
        'parent_id': parentId,
        'currency': currency,
        'opening_balance': openingBalance?.toString(),
        'is_postable': isPostable ? 1 : 0,
        'is_active': isActive ? 1 : 0,
        'is_reconciled': isReconciled ? 1 : 0,
        'cost_center_id': costCenterId,
      };

  factory Account.fromMap(Map<String, Object?> map) => Account(
        id: map['id'] as String,
        organizationId: map['organization_id'] as String,
        code: map['code'] as String,
        name: map['name'] as String,
        type: AccountType.fromCode(map['type'] as String),
        subType: (map['sub_type'] as String?) ?? '',
        parentId: map['parent_id'] as String?,
        currency: (map['currency'] as String?) ?? 'SAR',
        openingBalance: Money.tryParse(
          map['opening_balance'] as String?,
          (map['currency'] as String?) ?? 'SAR',
        ),
        isPostable: (map['is_postable'] as int?) == 1,
        isActive: (map['is_active'] as int?) != 0,
        isReconciled: (map['is_reconciled'] as int?) == 1,
        costCenterId: map['cost_center_id'] as String?,
      );
}

enum PeriodStatus { open, closed }

class FinancialPeriod {
  const FinancialPeriod({
    required this.id,
    required this.organizationId,
    required this.name,
    required this.startDate,
    required this.endDate,
    this.status = PeriodStatus.open,
    this.closedAt,
    this.closedBy,
  });

  final String id;
  final String organizationId;
  final String name;
  final DateTime startDate;
  final DateTime endDate;
  final PeriodStatus status;
  final DateTime? closedAt;
  final String? closedBy;

  bool contains(DateTime date) =>
      !date.isBefore(startDate) && !date.isAfter(endDate);

  Map<String, Object?> toMap() => <String, Object?>{
        'id': id,
        'organization_id': organizationId,
        'name': name,
        'start_date': startDate.toIso8601String().substring(0, 10),
        'end_date': endDate.toIso8601String().substring(0, 10),
        'status': status.name,
        'closed_at': closedAt?.toIso8601String(),
        'closed_by': closedBy,
      };

  factory FinancialPeriod.fromMap(Map<String, Object?> map) => FinancialPeriod(
        id: map['id'] as String,
        organizationId: map['organization_id'] as String,
        name: map['name'] as String,
        startDate: DateTime.parse(map['start_date'] as String),
        endDate: DateTime.parse(map['end_date'] as String),
        status: map['status'] == 'closed' ? PeriodStatus.closed : PeriodStatus.open,
        closedAt: map['closed_at'] == null
            ? null
            : DateTime.parse(map['closed_at'] as String),
        closedBy: map['closed_by'] as String?,
      );
}

enum JournalStatus { draft, approved, posted, reversed }

class JournalLine {
  const JournalLine({
    required this.accountId,
    required this.debit,
    required this.credit,
    this.debitBase,
    this.creditBase,
    this.memo = '',
    this.lineNo = 1,
  });

  final String accountId;
  final Money debit;
  final Money credit;
  final Money? debitBase;
  final Money? creditBase;
  final String memo;
  final int lineNo;

  bool get isValid =>
      (debit.isPositive && credit.isZero) ||
      (credit.isPositive && debit.isZero);

  Map<String, Object?> toMap() => <String, Object?>{
        'account_id': accountId,
        'debit': debit.toString(),
        'credit': credit.toString(),
        'debit_base': (debitBase ?? debit).toString(),
        'credit_base': (creditBase ?? credit).toString(),
        'memo': memo,
        'line_no': lineNo,
      };

  factory JournalLine.fromMap(Map<String, Object?> map, String currency) =>
      JournalLine(
        accountId: map['account_id'] as String,
        debit: moneyFromMap(map, 'debit', currency),
        credit: moneyFromMap(map, 'credit', currency),
        debitBase: moneyFromMap(map, 'debit_base', currency),
        creditBase: moneyFromMap(map, 'credit_base', currency),
        memo: (map['memo'] as String?) ?? '',
        lineNo: (map['line_no'] as int?) ?? 1,
      );
}

class JournalEntry {
  const JournalEntry({
    required this.id,
    required this.organizationId,
    required this.number,
    required this.date,
    required this.description,
    required this.currency,
    required this.lines,
    this.periodId,
    this.branchId,
    this.referenceType = '',
    this.referenceId,
    this.status = JournalStatus.posted,
    this.exchangeRate,
    this.idempotencyKey = '',
    this.reversesEntryId,
    this.approvedBy,
    this.postedBy,
    this.postedAt,
    this.createdBy = '',
    this.createdAt,
  });

  final String id;
  final String organizationId;
  final String number;
  final DateTime date;
  final String description;
  final String currency;
  final List<JournalLine> lines;
  final String? periodId;
  final String? branchId;
  final String referenceType;
  final String? referenceId;
  final JournalStatus status;
  final String? exchangeRate;
  final String idempotencyKey;
  final String? reversesEntryId;
  final String? approvedBy;
  final String? postedBy;
  final DateTime? postedAt;
  final String createdBy;
  final DateTime? createdAt;

  Money totalDebitBase() => lines.fold<Money>(
        Money.zero(currency),
        (Money sum, JournalLine l) => sum + (l.debitBase ?? l.debit),
      );

  Money totalCreditBase() => lines.fold<Money>(
        Money.zero(currency),
        (Money sum, JournalLine l) => sum + (l.creditBase ?? l.credit),
      );

  Map<String, Object?> toMap() => <String, Object?>{
        'id': id,
        'organization_id': organizationId,
        'number': number,
        'date': date.toIso8601String().substring(0, 10),
        'period_id': periodId,
        'branch_id': branchId,
        'reference_type': referenceType,
        'reference_id': referenceId,
        'description': description,
        'status': status.name,
        'currency': currency,
        'exchange_rate': exchangeRate,
        'idempotency_key': idempotencyKey,
        'reverses_entry_id': reversesEntryId,
        'approved_by': approvedBy,
        'posted_by': postedBy,
        'posted_at': postedAt?.toIso8601String(),
        'created_by': createdBy,
        'created_at': (createdAt ?? DateTime.now()).toIso8601String(),
      };

  factory JournalEntry.fromMap(
    Map<String, Object?> map,
    List<JournalLine> lines,
  ) =>
      JournalEntry(
        id: map['id'] as String,
        organizationId: map['organization_id'] as String,
        number: map['number'] as String,
        date: DateTime.parse(map['date'] as String),
        description: (map['description'] as String?) ?? '',
        currency: (map['currency'] as String?) ?? 'SAR',
        lines: lines,
        periodId: map['period_id'] as String?,
        branchId: map['branch_id'] as String?,
        referenceType: (map['reference_type'] as String?) ?? '',
        referenceId: map['reference_id'] as String?,
        status: JournalStatus.values.firstWhere(
          (JournalStatus s) => s.name == map['status'],
          orElse: () => JournalStatus.draft,
        ),
        exchangeRate: map['exchange_rate'] as String?,
        idempotencyKey: (map['idempotency_key'] as String?) ?? '',
        reversesEntryId: map['reverses_entry_id'] as String?,
        approvedBy: map['approved_by'] as String?,
        postedBy: map['posted_by'] as String?,
        postedAt: map['posted_at'] == null
            ? null
            : DateTime.parse(map['posted_at'] as String),
        createdBy: (map['created_by'] as String?) ?? '',
        createdAt: map['created_at'] == null
            ? null
            : DateTime.parse(map['created_at'] as String),
      );
}

/// Builder for a balanced, postable journal draft.
class JournalDraft {
  const JournalDraft({
    required this.organizationId,
    required this.date,
    required this.description,
    required this.lines,
    this.branchId,
    this.referenceType = '',
    this.referenceId,
    this.currency = 'SAR',
    this.exchangeRate,
  });

  final String organizationId;
  final DateTime date;
  final String description;
  final List<JournalLine> lines;
  final String? branchId;
  final String referenceType;
  final String? referenceId;
  final String currency;
  final String? exchangeRate;

  Money totalDebit() => lines.fold<Money>(
        Money.zero(currency),
        (Money sum, JournalLine l) => sum + (l.debitBase ?? l.debit),
      );

  Money totalCredit() => lines.fold<Money>(
        Money.zero(currency),
        (Money sum, JournalLine l) => sum + (l.creditBase ?? l.credit),
      );
}

/// Convenience constructors for balanced two-sided journal drafts.
class JournalDraftBuilder {
  const JournalDraftBuilder();

  static JournalDraft simple({
    required String organizationId,
    required DateTime date,
    required String description,
    required String currency,
    required List<JournalLine> lines,
    String? branchId,
    String referenceType = '',
    String? referenceId,
    String? exchangeRate,
  }) {
    return JournalDraft(
      organizationId: organizationId,
      date: date,
      description: description,
      currency: currency,
      lines: lines,
      branchId: branchId,
      referenceType: referenceType,
      referenceId: referenceId,
      exchangeRate: exchangeRate,
    );
  }

  static JournalLine debit(String accountId, Money amount, {String memo = ''}) =>
      JournalLine(accountId: accountId, debit: amount, credit: Money.zero(amount.currency), memo: memo);

  static JournalLine credit(String accountId, Money amount, {String memo = ''}) =>
      JournalLine(accountId: accountId, debit: Money.zero(amount.currency), credit: amount, memo: memo);
}
