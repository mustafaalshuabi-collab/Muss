// Fixed asset registration, depreciation postings and disposal accounting.
import 'package:muss/core/errors/failures.dart';
import 'package:muss/core/money/money.dart';
import 'package:muss/core/storage/storage.dart';
import 'package:muss/core/utils/id.dart';
import 'package:muss/domain/accounting/chart_of_accounts.dart';
import 'package:muss/domain/accounting/journal_engine.dart';
import 'package:muss/domain/entities/accounting.dart';
import 'package:muss/domain/entities/payroll_assets.dart';

class FixedAssetService {
  const FixedAssetService(this._ids, {required this.journalEngine});

  final IdGenerator _ids;
  final JournalEngine journalEngine;

  Future<FixedAsset> register(
    StorageExecutor tx, {
    required String organizationId,
    required String code,
    required String name,
    required String category,
    required DateTime acquisitionDate,
    required Money cost,
    required String paidFromCashAccountId,
    DepreciationMethod method = DepreciationMethod.straightLine,
    int usefulLifeMonths = 60,
    Money? residualValue,
    String actorId = '',
  }) async {
    if (cost <= Money.zero(cost.currency)) {
      throw const ValidationFailure('Acquisition cost must be positive');
    }
    if (usefulLifeMonths <= 0) {
      throw const ValidationFailure('Useful life must be positive');
    }
    final List<Map<String, Object?>> cashRows = await tx.query(
      'cash_accounts',
      where: 'id = ? AND organization_id = ?',
      whereArgs: <Object?>[paidFromCashAccountId, organizationId],
      limit: 1,
    );
    if (cashRows.isEmpty) {
      throw const NotFoundFailure('Cash or bank account not found');
    }
    final String creditAccount = cashRows.first['account_id'] as String;
    final String assetAccount = StandardChartOfAccounts.idFor(
      organizationId,
      StandardChartOfAccounts.fixedAssets,
    );
    final String accumulatedAccount = StandardChartOfAccounts.idFor(
      organizationId,
      StandardChartOfAccounts.accumulatedDepreciation,
    );
    final String depreciationExpenseAccount = StandardChartOfAccounts.idFor(
      organizationId,
      StandardChartOfAccounts.depreciationExpense,
    );
    final String assetId = _ids.newId();
    final FixedAsset asset = FixedAsset(
      id: assetId,
      organizationId: organizationId,
      code: code.trim(),
      name: name.trim(),
      category: category.trim(),
      acquisitionDate: acquisitionDate,
      acquisitionCost: cost,
      assetAccountId: assetAccount,
      accumulatedDepreciationAccountId: accumulatedAccount,
      depreciationExpenseAccountId: depreciationExpenseAccount,
      method: method,
      usefulLifeMonths: usefulLifeMonths,
      residualValue: residualValue,
      accumulatedDepreciation: Money.zero(cost.currency),
    );
    await journalEngine.post(
      JournalDraft(
        organizationId: organizationId,
        date: acquisitionDate,
        description: 'Acquisition of fixed asset $code - $name',
        lines: <JournalLine>[
          JournalDraftBuilder.debit(assetAccount, cost),
          JournalDraftBuilder.credit(creditAccount, cost),
        ],
        referenceType: 'fixed_asset',
        referenceId: assetId,
        currency: cost.currency,
      ),
      tx,
      actorId: actorId,
      idempotencyKey: 'asset_acquisition:$assetId',
    );
    await tx.insert('fixed_assets', asset.toMap());
    return asset;
  }

  Future<Money> postDepreciation(
    StorageExecutor tx, {
    required String organizationId,
    required String assetId,
    required DateTime periodDate,
    required int periodNumber,
    String actorId = '',
  }) async {
    final List<Map<String, Object?>> rows = await tx.query(
      'fixed_assets',
      where: 'id = ? AND organization_id = ?',
      whereArgs: <Object?>[assetId, organizationId],
      limit: 1,
    );
    if (rows.isEmpty) throw const NotFoundFailure('Fixed asset not found');
    final FixedAsset asset = FixedAsset.fromMap(rows.first);
    if (asset.status != 'active') {
      throw const ConflictFailure('Asset is disposed');
    }
    final String scheduleKey = '$assetId:${_dateText(periodDate)}';
    final List<Map<String, Object?>> existing = await tx.query(
      'depreciation_schedules',
      where: 'asset_id = ? AND period_date = ?',
      whereArgs: <Object?>[assetId, _dateText(periodDate)],
      limit: 1,
    );
    if (existing.isNotEmpty) {
      return moneyFromMap(
        existing.first,
        'amount',
        asset.acquisitionCost.currency,
      );
    }
    final Money amount = asset.monthlyDepreciation(periodNumber);
    if (!amount.isPositive) return Money.zero(asset.acquisitionCost.currency);

    final JournalEntry journal = await journalEngine.post(
      JournalDraft(
        organizationId: organizationId,
        date: periodDate,
        description: 'Depreciation ${asset.code} - period $periodNumber',
        lines: <JournalLine>[
          JournalDraftBuilder.debit(asset.depreciationExpenseAccountId, amount),
          JournalDraftBuilder.credit(
            asset.accumulatedDepreciationAccountId,
            amount,
          ),
        ],
        referenceType: 'depreciation',
        referenceId: scheduleKey,
        currency: asset.acquisitionCost.currency,
      ),
      tx,
      actorId: actorId,
      idempotencyKey: 'depreciation:$scheduleKey',
    );
    await tx.insert('depreciation_schedules', <String, Object?>{
      'id': _ids.newId(),
      'asset_id': assetId,
      'period_date': _dateText(periodDate),
      'amount': amount.toString(),
      'journal_entry_id': journal.id,
      'posted': 1,
    });
    final Money accumulated =
        (asset.accumulatedDepreciation ?? Money.zero(amount.currency)) + amount;
    await tx.update(
      'fixed_assets',
      <String, Object?>{'accumulated_depreciation': accumulated.toString()},
      where: 'id = ?',
      whereArgs: <Object?>[assetId],
    );
    return amount;
  }

  Future<Money> dispose(
    StorageExecutor tx, {
    required String organizationId,
    required String assetId,
    required DateTime disposalDate,
    required Money proceeds,
    required String proceedsCashAccountId,
    String actorId = '',
  }) async {
    final List<Map<String, Object?>> rows = await tx.query(
      'fixed_assets',
      where: 'id = ? AND organization_id = ?',
      whereArgs: <Object?>[assetId, organizationId],
      limit: 1,
    );
    if (rows.isEmpty) throw const NotFoundFailure('Fixed asset not found');
    final FixedAsset asset = FixedAsset.fromMap(rows.first);
    if (asset.status != 'active') {
      throw const ConflictFailure('Asset is already disposed');
    }
    if (proceeds.currency != asset.acquisitionCost.currency) {
      throw const ValidationFailure('Disposal proceeds currency mismatch');
    }
    final List<Map<String, Object?>> cashRows = await tx.query(
      'cash_accounts',
      where: 'id = ? AND organization_id = ?',
      whereArgs: <Object?>[proceedsCashAccountId, organizationId],
      limit: 1,
    );
    if (cashRows.isEmpty) throw const NotFoundFailure('Cash account not found');
    final String cashGl = cashRows.first['account_id'] as String;
    final String gainAccount = StandardChartOfAccounts.idFor(
      organizationId,
      StandardChartOfAccounts.otherIncome,
    );
    final String lossAccount = StandardChartOfAccounts.idFor(
      organizationId,
      StandardChartOfAccounts.generalExpense,
    );
    final Money currencyZero = Money.zero(proceeds.currency);
    final Money accumulated = asset.accumulatedDepreciation ?? currencyZero;
    final Money bookValue = asset.acquisitionCost - accumulated;
    final Money gain = proceeds - bookValue;

    final List<JournalLine> lines = <JournalLine>[
      if (proceeds.isPositive) JournalDraftBuilder.debit(cashGl, proceeds),
      if (accumulated.isPositive)
        JournalDraftBuilder.debit(
          asset.accumulatedDepreciationAccountId,
          accumulated,
        ),
      JournalDraftBuilder.credit(asset.assetAccountId, asset.acquisitionCost),
    ];
    if (gain.isPositive) {
      lines.add(JournalDraftBuilder.credit(gainAccount, gain));
    } else if (gain.isNegative) {
      lines.add(JournalDraftBuilder.debit(lossAccount, -gain));
    }
    await journalEngine.post(
      JournalDraft(
        organizationId: organizationId,
        date: disposalDate,
        description: 'Disposal of fixed asset ${asset.code} - ${asset.name}',
        lines: lines,
        referenceType: 'asset_disposal',
        referenceId: assetId,
        currency: proceeds.currency,
      ),
      tx,
      actorId: actorId,
      idempotencyKey: 'asset_disposal:$assetId',
    );
    await tx.update(
      'fixed_assets',
      <String, Object?>{
        'status': 'disposed',
        'disposal_date': _dateText(disposalDate),
        'disposal_proceeds': proceeds.toString(),
      },
      where: 'id = ?',
      whereArgs: <Object?>[assetId],
    );
    return gain;
  }

  static String _dateText(DateTime date) =>
      date.toIso8601String().substring(0, 10);
}
