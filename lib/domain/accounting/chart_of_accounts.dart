import 'package:muss/domain/entities/accounting.dart';

/// Standard double-entry chart of accounts. Codes are grouped in 1000s and
/// every posted account is a leaf (`isPostable = true`); group headers are not.
abstract final class StandardChartOfAccounts {
  static String idFor(String organizationId, String code) =>
      '${organizationId}_acc_$code';

  static List<Account> forOrganization(String organizationId, String currency) {
    const List<_Template> templates = _templates;
    final Map<String, String> ids = <String, String>{
      for (final _Template t in templates)
        t.code: idFor(organizationId, t.code),
    };
    return templates
        .map((_Template t) {
          return Account(
            id: ids[t.code]!,
            organizationId: organizationId,
            code: t.code,
            name: t.name,
            type: t.type,
            subType: t.subType,
            parentId: t.parent == null ? null : ids[t.parent],
            currency: currency,
            isPostable: t.postable,
            isActive: true,
            isReconciled: t.reconciled,
          );
        })
        .toList(growable: false);
  }

  static const List<String> groupCodes = <String>[
    '1000',
    '1100',
    '1200',
    '1300',
    '1500',
    '2000',
    '2100',
    '2200',
    '3000',
    '4000',
    '5000',
    '6000',
  ];

  static const String cash = '1010';
  static const String bank = '1020';
  static const String pettyCash = '1030';
  static const String accountsReceivable = '1210';
  static const String inventory = '1310';
  static const String fixedAssets = '1510';
  static const String accumulatedDepreciation = '1520';
  static const String accountsPayable = '2110';
  static const String outputTax = '2210';
  static const String inputTax = '2220';
  static const String salariesPayable = '2310';
  static const String ownersCapital = '3110';
  static const String retainedEarnings = '3120';
  static const String salesRevenue = '4110';
  static const String salesReturns = '4120';
  static const String purchaseReturns = '4130';
  static const String cogs = '5110';
  static const String salaryExpense = '6110';
  static const String rentExpense = '6120';
  static const String depreciationExpense = '6130';
  static const String generalExpense = '6140';
  static const String bankCharges = '6150';
  static const String otherIncome = '7110';

  static const List<_Template> _templates = <_Template>[
    _Template(
      '1000',
      'Assets',
      AccountType.asset,
      'header',
      null,
      false,
      false,
    ),
    _Template(
      '1100',
      'Current Assets',
      AccountType.asset,
      'current',
      '1000',
      false,
      false,
    ),
    _Template(
      '1010',
      'Cash on Hand',
      AccountType.asset,
      'cash',
      '1100',
      true,
      true,
    ),
    _Template(
      '1020',
      'Bank Accounts',
      AccountType.asset,
      'bank',
      '1100',
      true,
      true,
    ),
    _Template(
      '1030',
      'Petty Cash',
      AccountType.asset,
      'cash',
      '1100',
      true,
      true,
    ),
    _Template(
      '1210',
      'Accounts Receivable',
      AccountType.asset,
      'receivable',
      '1100',
      true,
      true,
    ),
    _Template(
      '1310',
      'Inventory',
      AccountType.asset,
      'inventory',
      '1100',
      true,
      false,
    ),
    _Template(
      '1500',
      'Non-current Assets',
      AccountType.asset,
      'non_current',
      '1000',
      false,
      false,
    ),
    _Template(
      '1510',
      'Fixed Assets',
      AccountType.asset,
      'fixed_asset',
      '1500',
      true,
      false,
    ),
    _Template(
      '1520',
      'Accumulated Depreciation',
      AccountType.asset,
      'contra_asset',
      '1500',
      true,
      false,
    ),
    _Template(
      '2000',
      'Liabilities',
      AccountType.liability,
      'header',
      null,
      false,
      false,
    ),
    _Template(
      '2100',
      'Current Liabilities',
      AccountType.liability,
      'current',
      '2000',
      false,
      false,
    ),
    _Template(
      '2110',
      'Accounts Payable',
      AccountType.liability,
      'payable',
      '2100',
      true,
      true,
    ),
    _Template(
      '2210',
      'Output Tax Payable',
      AccountType.liability,
      'tax',
      '2100',
      true,
      true,
    ),
    _Template(
      '2220',
      'Input Tax Receivable',
      AccountType.asset,
      'tax',
      '1100',
      true,
      true,
    ),
    _Template(
      '2310',
      'Salaries Payable',
      AccountType.liability,
      'payroll',
      '2100',
      true,
      false,
    ),
    _Template(
      '3000',
      'Equity',
      AccountType.equity,
      'header',
      null,
      false,
      false,
    ),
    _Template(
      '3110',
      "Owner's Capital",
      AccountType.equity,
      'capital',
      '3000',
      true,
      false,
    ),
    _Template(
      '3120',
      'Retained Earnings',
      AccountType.equity,
      'retained',
      '3000',
      true,
      false,
    ),
    _Template(
      '4000',
      'Revenue',
      AccountType.revenue,
      'header',
      null,
      false,
      false,
    ),
    _Template(
      '4110',
      'Sales Revenue',
      AccountType.revenue,
      'operating',
      '4000',
      true,
      false,
    ),
    _Template(
      '4120',
      'Sales Returns & Allowances',
      AccountType.revenue,
      'contra_revenue',
      '4000',
      true,
      false,
    ),
    _Template(
      '4130',
      'Purchase Returns',
      AccountType.expense,
      'contra_expense',
      '6000',
      true,
      false,
    ),
    _Template(
      '5000',
      'Cost of Sales',
      AccountType.cogs,
      'header',
      null,
      false,
      false,
    ),
    _Template(
      '5110',
      'Cost of Goods Sold',
      AccountType.cogs,
      'cogs',
      '5000',
      true,
      false,
    ),
    _Template(
      '6000',
      'Operating Expenses',
      AccountType.expense,
      'header',
      null,
      false,
      false,
    ),
    _Template(
      '6110',
      'Salaries & Wages Expense',
      AccountType.expense,
      'payroll',
      '6000',
      true,
      false,
    ),
    _Template(
      '6120',
      'Rent Expense',
      AccountType.expense,
      'operating',
      '6000',
      true,
      false,
    ),
    _Template(
      '6130',
      'Depreciation Expense',
      AccountType.expense,
      'operating',
      '6000',
      true,
      false,
    ),
    _Template(
      '6140',
      'General & Administrative Expense',
      AccountType.expense,
      'operating',
      '6000',
      true,
      false,
    ),
    _Template(
      '6150',
      'Bank Charges',
      AccountType.expense,
      'financial',
      '6000',
      true,
      false,
    ),
    _Template(
      '7000',
      'Other Income',
      AccountType.revenue,
      'header',
      null,
      false,
      false,
    ),
    _Template(
      '7110',
      'Miscellaneous Income',
      AccountType.revenue,
      'other',
      '7000',
      true,
      false,
    ),
  ];
}

class _Template {
  const _Template(
    this.code,
    this.name,
    this.type,
    this.subType,
    this.parent,
    this.postable,
    this.reconciled,
  );

  final String code;
  final String name;
  final AccountType type;
  final String subType;
  final String? parent;
  final bool postable;
  final bool reconciled;
}
