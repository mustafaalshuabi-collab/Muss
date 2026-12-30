// ignore_for_file: deprecated_member_use
import 'package:decimal/decimal.dart';
import 'package:muss/core/errors/failures.dart';
import 'package:muss/core/money/money.dart';
import 'package:muss/core/storage/storage.dart';
import 'package:muss/core/utils/id.dart';
import 'package:muss/domain/accounting/chart_of_accounts.dart';
import 'package:muss/domain/accounting/financial_statements.dart';
import 'package:muss/domain/accounting/inventory_service.dart';
import 'package:muss/domain/accounting/journal_engine.dart';
import 'package:muss/domain/entities/accounting.dart';
import 'package:muss/domain/entities/commerce.dart';
import 'package:muss/domain/entities/organization.dart';

/// Business workflows that post real inventory movements, balanced journals
/// and durable audit records inside the caller's transaction.
class ExtendedService {
  const ExtendedService(
    this._ids, {
    required this.journalEngine,
    required this.inventoryService,
    FinancialStatementService statements = const FinancialStatementService(),
  }) : _statements = statements;

  final IdGenerator _ids;
  final JournalEngine journalEngine;
  final InventoryService inventoryService;
  final FinancialStatementService _statements;

  static String _day(DateTime date) =>
      '${date.year.toString().padLeft(4, '0')}-'
      '${date.month.toString().padLeft(2, '0')}-'
      '${date.day.toString().padLeft(2, '0')}';

  String _number(String prefix) =>
      '$prefix-${DateTime.now().millisecondsSinceEpoch}-${_ids.newId().substring(0, 4)}';

  Future<void> _audit(
    StorageExecutor tx, {
    required String organizationId,
    required String actorId,
    required String action,
    required String entityType,
    required String entityId,
    String after = '',
  }) async {
    await tx.insert('audit_logs', <String, Object?>{
      'id': _ids.newId(),
      'organization_id': organizationId,
      'actor_user_id': actorId,
      'action': action,
      'entity_type': entityType,
      'entity_id': entityId,
      'before_json': '',
      'after_json': after,
      'created_at': DateTime.now().toUtc().toIso8601String(),
    });
  }

  Future<JournalEntry?> postStockAdjustment(
    StorageExecutor tx, {
    required Organization organization,
    required String productId,
    required String warehouseId,
    required Decimal quantityChange,
    required Money unitCost,
    required String reason,
    required DateTime date,
    String notes = '',
    String? branchId,
    String actorId = '',
  }) async {
    if (quantityChange == Decimal.zero) {
      throw const ValidationFailure('Adjustment quantity cannot be zero');
    }
    if (unitCost.currency != organization.functionalCurrency) {
      throw const ValidationFailure('Adjustment currency mismatch');
    }
    final String adjustmentId = _ids.newId();
    final StockResult result = await inventoryService.recordMovement(
      tx,
      organization: organization,
      warehouseId: warehouseId,
      productId: productId,
      quantity: quantityChange,
      unitCost: unitCost,
      type: StockMovementType.adjustment,
      date: date,
      referenceType: 'stock_adjustment',
      referenceId: adjustmentId,
    );
    final bool increase = quantityChange > Decimal.zero;
    final Money value = increase
        ? unitCost * quantityChange
        : result.costOfGoodsSold.negate();
    final Money magnitude = value.abs();
    JournalEntry? journal;
    if (magnitude.isPositive) {
      final String inventoryAcc = StandardChartOfAccounts.idFor(
        organization.id,
        StandardChartOfAccounts.inventory,
      );
      final String contra = increase
          ? StandardChartOfAccounts.idFor(
              organization.id,
              StandardChartOfAccounts.otherIncome,
            )
          : StandardChartOfAccounts.idFor(
              organization.id,
              StandardChartOfAccounts.generalExpense,
            );
      journal = await journalEngine.post(
        JournalDraft(
          organizationId: organization.id,
          date: date,
          description: increase
              ? 'Stock adjustment gain - $reason'
              : 'Stock adjustment loss - $reason',
          lines: <JournalLine>[
            if (increase)
              JournalDraftBuilder.debit(inventoryAcc, magnitude)
            else
              JournalDraftBuilder.debit(contra, magnitude),
            if (increase)
              JournalDraftBuilder.credit(contra, magnitude)
            else
              JournalDraftBuilder.credit(inventoryAcc, magnitude),
          ],
          branchId: branchId,
          referenceType: 'stock_adjustment',
          referenceId: adjustmentId,
          currency: organization.functionalCurrency,
        ),
        tx,
        actorId: actorId,
      );
    }
    final String number = _number('ADJ');
    await tx.insert('stock_adjustments', <String, Object?>{
      'id': adjustmentId,
      'organization_id': organization.id,
      'number': number,
      'date': _day(date),
      'warehouse_id': warehouseId,
      'product_id': productId,
      'quantity_change': quantityChange.toString(),
      'unit_cost': increase
          ? unitCost.toString()
          : result.costOfGoodsSold
                .abs()
                .dividedBy(quantityChange.abs())
                .toString(),
      'value_change': value.toString(),
      'reason': reason,
      'notes': notes,
      'journal_entry_id': journal?.id,
      'created_at': DateTime.now().toUtc().toIso8601String(),
    });
    await _audit(
      tx,
      organizationId: organization.id,
      actorId: actorId,
      action: 'stock_adjustment.post',
      entityType: 'stock_adjustment',
      entityId: adjustmentId,
      after: '{"number":"$number","quantity":"$quantityChange"}',
    );
    return journal;
  }

  Future<bool> postStockCount(
    StorageExecutor tx, {
    required Organization organization,
    required String productId,
    required String warehouseId,
    required Decimal countedQuantity,
    required DateTime date,
    String notes = '',
    String actorId = '',
  }) async {
    if (countedQuantity < Decimal.zero) {
      throw const ValidationFailure('Counted quantity cannot be negative');
    }
    final Decimal systemQuantity = await inventoryService.quantityOnHand(
      tx,
      organizationId: organization.id,
      warehouseId: warehouseId,
      productId: productId,
    );
    final Decimal difference = countedQuantity - systemQuantity;
    if (difference != Decimal.zero) {
      Money unitCost = await inventoryService.averageCost(
        tx,
        organizationId: organization.id,
        warehouseId: warehouseId,
        productId: productId,
        currency: organization.functionalCurrency,
      );
      if (!unitCost.isPositive) {
        final List<Map<String, Object?>> products = await tx.query(
          'products',
          where: 'id = ? AND organization_id = ?',
          whereArgs: <Object?>[productId, organization.id],
          limit: 1,
        );
        if (products.isNotEmpty) {
          unitCost =
              Money.tryParse(
                products.first['purchase_price'] as String?,
                organization.functionalCurrency,
              ) ??
              Money.zero(organization.functionalCurrency);
        }
      }
      await postStockAdjustment(
        tx,
        organization: organization,
        productId: productId,
        warehouseId: warehouseId,
        quantityChange: difference,
        unitCost: unitCost,
        reason: 'stocktaking',
        date: date,
        notes: notes,
        actorId: actorId,
      );
    }
    await tx.insert('stock_counts', <String, Object?>{
      'id': _ids.newId(),
      'organization_id': organization.id,
      'number': _number('CNT'),
      'date': _day(date),
      'warehouse_id': warehouseId,
      'product_id': productId,
      'system_quantity': systemQuantity.toString(),
      'counted_quantity': countedQuantity.toString(),
      'difference': difference.toString(),
      'notes': notes,
      'created_at': DateTime.now().toUtc().toIso8601String(),
    });
    return difference != Decimal.zero;
  }

  Future<String> postStockTransfer(
    StorageExecutor tx, {
    required Organization organization,
    required String fromWarehouseId,
    required String toWarehouseId,
    required String productId,
    required Decimal quantity,
    required DateTime date,
    String notes = '',
    String actorId = '',
  }) async {
    if (fromWarehouseId == toWarehouseId) {
      throw const ValidationFailure(
        'Source and destination warehouses must be different',
      );
    }
    final String id = _ids.newId();
    final Money unitCost = await inventoryService.transfer(
      tx,
      organization: organization,
      fromWarehouseId: fromWarehouseId,
      toWarehouseId: toWarehouseId,
      productId: productId,
      quantity: quantity,
      date: date,
      referenceId: id,
    );
    final String number = _number('TR');
    await tx.insert('stock_transfers', <String, Object?>{
      'id': id,
      'organization_id': organization.id,
      'number': number,
      'date': _day(date),
      'from_warehouse_id': fromWarehouseId,
      'to_warehouse_id': toWarehouseId,
      'product_id': productId,
      'quantity': quantity.toString(),
      'unit_cost': unitCost.toString(),
      'notes': notes,
      'reference_id': id,
      'created_at': DateTime.now().toUtc().toIso8601String(),
    });
    await _audit(
      tx,
      organizationId: organization.id,
      actorId: actorId,
      action: 'stock_transfer.post',
      entityType: 'stock_transfer',
      entityId: id,
      after: '{"number":"$number","quantity":"$quantity"}',
    );
    return id;
  }

  Future<String> postGoodsReceipt(
    StorageExecutor tx, {
    required Organization organization,
    required String supplierId,
    required String warehouseId,
    required String productId,
    required Decimal quantity,
    required Money unitCost,
    required DateTime date,
    String notes = '',
    String actorId = '',
  }) async {
    if (quantity <= Decimal.zero) {
      throw const ValidationFailure('Receipt quantity must be positive');
    }
    if (unitCost.isNegative) {
      throw const ValidationFailure('Unit cost cannot be negative');
    }
    if (unitCost.currency != organization.functionalCurrency) {
      throw const ValidationFailure('Goods receipt currency mismatch');
    }
    final String id = _ids.newId();
    await inventoryService.recordMovement(
      tx,
      organization: organization,
      warehouseId: warehouseId,
      productId: productId,
      quantity: quantity,
      unitCost: unitCost,
      type: StockMovementType.purchase,
      date: date,
      referenceType: 'goods_receipt',
      referenceId: id,
    );
    final String number = _number('GRN');
    final Money totalCost = unitCost * quantity;
    JournalEntry? journal;
    if (totalCost.isPositive) {
      journal = await journalEngine.post(
        JournalDraft(
          organizationId: organization.id,
          date: date,
          description: 'Goods receipt $number',
          lines: <JournalLine>[
            JournalDraftBuilder.debit(
              StandardChartOfAccounts.idFor(
                organization.id,
                StandardChartOfAccounts.inventory,
              ),
              totalCost,
            ),
            JournalDraftBuilder.credit(
              StandardChartOfAccounts.idFor(
                organization.id,
                StandardChartOfAccounts.accountsPayable,
              ),
              totalCost,
            ),
          ],
          referenceType: 'goods_receipt',
          referenceId: id,
          currency: organization.functionalCurrency,
        ),
        tx,
        actorId: actorId,
      );
    }
    await tx.insert('goods_receipts', <String, Object?>{
      'id': id,
      'organization_id': organization.id,
      'number': number,
      'date': _day(date),
      'supplier_id': supplierId,
      'warehouse_id': warehouseId,
      'product_id': productId,
      'quantity': quantity.toString(),
      'unit_cost': unitCost.toString(),
      'notes': notes,
      'status': 'received',
      'journal_entry_id': journal?.id,
      'created_at': DateTime.now().toUtc().toIso8601String(),
    });
    await _audit(
      tx,
      organizationId: organization.id,
      actorId: actorId,
      action: 'goods_receipt.post',
      entityType: 'goods_receipt',
      entityId: id,
      after: '{"number":"$number","quantity":"$quantity"}',
    );
    return id;
  }

  Future<String> postFinancialTransfer(
    StorageExecutor tx, {
    required Organization organization,
    required String fromCashAccountId,
    required String toCashAccountId,
    required Money amount,
    required DateTime date,
    String description = '',
    String actorId = '',
  }) async {
    if (fromCashAccountId == toCashAccountId) {
      throw const ValidationFailure(
        'Source and destination accounts must differ',
      );
    }
    if (amount.currency != organization.functionalCurrency) {
      throw ValidationFailure(
        'Transfer currency must match the functional currency '
        '${organization.functionalCurrency}',
      );
    }
    if (amount <= Money.zero(organization.functionalCurrency)) {
      throw const ValidationFailure('Transfer amount must be positive');
    }
    final List<Map<String, Object?>> rows = await tx.query(
      'cash_accounts',
      where: 'organization_id = ? AND id IN (?, ?)',
      whereArgs: <Object?>[organization.id, fromCashAccountId, toCashAccountId],
    );
    String? fromGl;
    String? toGl;
    for (final Map<String, Object?> row in rows) {
      if (row['id'] == fromCashAccountId) {
        fromGl = row['account_id'] as String?;
      }
      if (row['id'] == toCashAccountId) {
        toGl = row['account_id'] as String?;
      }
    }
    if (fromGl == null || toGl == null) {
      throw const NotFoundFailure('Cash or bank account not found');
    }
    final String id = _ids.newId();
    final String number = _number('FT');
    final JournalEntry journal = await journalEngine.post(
      JournalDraft(
        organizationId: organization.id,
        date: date,
        description: description.trim().isEmpty
            ? 'Internal transfer $number'
            : description.trim(),
        lines: <JournalLine>[
          JournalDraftBuilder.debit(toGl, amount),
          JournalDraftBuilder.credit(fromGl, amount),
        ],
        referenceType: 'financial_transfer',
        referenceId: id,
        currency: amount.currency,
      ),
      tx,
      actorId: actorId,
    );
    await tx.insert('financial_transfers', <String, Object?>{
      'id': id,
      'organization_id': organization.id,
      'number': number,
      'date': _day(date),
      'from_cash_account_id': fromCashAccountId,
      'to_cash_account_id': toCashAccountId,
      'amount': amount.toString(),
      'currency': amount.currency,
      'description': description.trim(),
      'journal_entry_id': journal.id,
      'created_at': DateTime.now().toUtc().toIso8601String(),
    });
    await _audit(
      tx,
      organizationId: organization.id,
      actorId: actorId,
      action: 'financial_transfer.post',
      entityType: 'financial_transfer',
      entityId: id,
      after: '{"number":"$number","amount":"$amount"}',
    );
    return id;
  }

  Future<void> stageOpeningBalance(
    StorageExecutor tx, {
    required String organizationId,
    required String accountId,
    String? periodId,
    required Money debit,
    required Money credit,
  }) async {
    if (debit.isNegative || credit.isNegative) {
      throw const ValidationFailure('Opening balance cannot be negative');
    }
    if (debit.isPositive && credit.isPositive) {
      throw const ValidationFailure(
        'Enter either a debit or a credit for an account',
      );
    }
    final List<Map<String, Object?>> existing = await tx.query(
      'opening_balances',
      where: periodId == null
          ? 'organization_id = ? AND account_id = ? AND period_id IS NULL'
          : 'organization_id = ? AND account_id = ? AND period_id = ?',
      whereArgs: <Object?>[
        organizationId,
        accountId,
        if (periodId != null) periodId,
      ],
      limit: 1,
    );
    if (existing.isNotEmpty && existing.first['journal_entry_id'] != null) {
      throw const ValidationFailure(
        'This opening balance has already been posted',
      );
    }
    final String now = DateTime.now().toUtc().toIso8601String();
    if (existing.isEmpty) {
      await tx.insert('opening_balances', <String, Object?>{
        'id': _ids.newId(),
        'organization_id': organizationId,
        'account_id': accountId,
        'period_id': periodId,
        'debit': debit.toString(),
        'credit': credit.toString(),
        'updated_at': now,
      });
    } else {
      await tx.update(
        'opening_balances',
        <String, Object?>{
          'debit': debit.toString(),
          'credit': credit.toString(),
          'updated_at': now,
        },
        where: 'id = ?',
        whereArgs: <Object?>[existing.first['id']],
      );
    }
  }

  Future<JournalEntry> postOpeningBalances(
    StorageExecutor tx, {
    required Organization organization,
    required DateTime date,
    String actorId = '',
  }) async {
    final List<Map<String, Object?>> rows = await tx.query(
      'opening_balances',
      where: 'organization_id = ? AND journal_entry_id IS NULL',
      whereArgs: <Object?>[organization.id],
    );
    if (rows.isEmpty) {
      throw const ValidationFailure('No unposted opening balances');
    }
    final String currency = organization.functionalCurrency;
    Money totalDebit = Money.zero(currency);
    Money totalCredit = Money.zero(currency);
    final List<JournalLine> lines = <JournalLine>[];
    for (final Map<String, Object?> row in rows) {
      final Money debit =
          Money.tryParse(row['debit'] as String?, currency) ??
          Money.zero(currency);
      final Money credit =
          Money.tryParse(row['credit'] as String?, currency) ??
          Money.zero(currency);
      if (debit.isPositive) {
        totalDebit += debit;
        lines.add(
          JournalDraftBuilder.debit(row['account_id'] as String, debit),
        );
      } else if (credit.isPositive) {
        totalCredit += credit;
        lines.add(
          JournalDraftBuilder.credit(row['account_id'] as String, credit),
        );
      }
    }
    if (lines.length < 2) {
      throw const ValidationFailure(
        'At least two opening balance lines are required',
      );
    }
    if (totalDebit != totalCredit) {
      throw const ValidationFailure(
        'Total debits must equal total credits before posting',
      );
    }
    final JournalEntry journal = await journalEngine.post(
      JournalDraft(
        organizationId: organization.id,
        date: date,
        description: 'Opening balances',
        lines: lines,
        referenceType: 'opening_balance',
        currency: currency,
      ),
      tx,
      actorId: actorId,
    );
    for (final Map<String, Object?> row in rows) {
      await tx.update(
        'opening_balances',
        <String, Object?>{'journal_entry_id': journal.id},
        where: 'id = ?',
        whereArgs: <Object?>[row['id']],
      );
    }
    return journal;
  }

  Future<void> deleteOpeningBalance(
    StorageExecutor tx, {
    required String organizationId,
    required String id,
  }) async {
    final List<Map<String, Object?>> rows = await tx.query(
      'opening_balances',
      where: 'id = ? AND organization_id = ?',
      whereArgs: <Object?>[id, organizationId],
      limit: 1,
    );
    if (rows.isEmpty) return;
    if (rows.first['journal_entry_id'] != null) {
      throw const ValidationFailure('Posted opening balance cannot be deleted');
    }
    await tx.delete(
      'opening_balances',
      where: 'id = ? AND organization_id = ?',
      whereArgs: <Object?>[id, organizationId],
    );
  }

  Future<JournalEntry?> postClosingEntry(
    StorageExecutor tx, {
    required Organization organization,
    required Map<String, Object?> period,
    required String actorId,
  }) async {
    final String periodId = period['id'] as String;
    if ((period['status'] as String?) == 'closed') {
      throw const ValidationFailure(
        'Reopen the financial period before posting closing entries',
      );
    }
    final List<Map<String, Object?>> existing = await tx.query(
      'journal_entries',
      where: 'organization_id = ? AND reference_type = ? AND reference_id = ? AND status = ?',
      whereArgs: <Object?>[
        organization.id,
        'closing',
        periodId,
        JournalStatus.posted.name,
      ],
      limit: 1,
    );
    if (existing.isNotEmpty) {
      throw const ValidationFailure(
        'Closing entry has already been posted for this period',
      );
    }
    final DateTime start = DateTime.parse(period['start_date'] as String);
    final DateTime end = DateTime.parse(period['end_date'] as String);
    final String currency = organization.functionalCurrency;
    final IncomeStatement income = await _statements.incomeStatement(
      tx,
      organization.id,
      ReportFilter(fromDate: start, toDate: end, currency: currency),
    );
    final List<JournalLine> lines = <JournalLine>[
      for (final TrialBalanceRow row in income.revenue)
        if (row.net.isPositive)
          JournalDraftBuilder.debit(
            row.account.id,
            row.net,
            memo: 'Close ${row.account.code} ${row.account.name}',
          ),
      for (final TrialBalanceRow row in <TrialBalanceRow>[
        ...income.costOfSales,
        ...income.expenses,
      ])
        if (row.net.isPositive)
          JournalDraftBuilder.credit(
            row.account.id,
            row.net,
            memo: 'Close ${row.account.code} ${row.account.name}',
          ),
    ];
    if (lines.isEmpty) return null;
    final Money netIncome = income.netIncome;
    final String retained = StandardChartOfAccounts.idFor(
      organization.id,
      StandardChartOfAccounts.retainedEarnings,
    );
    if (netIncome.isPositive) {
      lines.add(JournalDraftBuilder.credit(retained, netIncome));
    } else if (netIncome.isNegative) {
      lines.add(JournalDraftBuilder.debit(retained, netIncome.negate()));
    }
    if (lines.length < 2) return null;
    final JournalEntry journal = await journalEngine.post(
      JournalDraft(
        organizationId: organization.id,
        date: end,
        description: 'Closing entry - ${period['name']}',
        lines: lines,
        referenceType: 'closing',
        referenceId: periodId,
        currency: currency,
      ),
      tx,
      actorId: actorId,
    );
    await _audit(
      tx,
      organizationId: organization.id,
      actorId: actorId,
      action: 'closing_entry.post',
      entityType: 'financial_period',
      entityId: periodId,
      after: '{"journal_id":"${journal.id}"}',
    );
    return journal;
  }

  Future<String> openPosSession(
    StorageExecutor tx, {
    required Organization organization,
    required String cashierName,
    required String terminalName,
    required Money openingBalance,
    String? branchId,
    String actorId = '',
  }) async {
    if (openingBalance.isNegative) {
      throw const ValidationFailure('Opening balance cannot be negative');
    }
    final String id = _ids.newId();
    await tx.insert('pos_sessions', <String, Object?>{
      'id': id,
      'organization_id': organization.id,
      'branch_id': branchId,
      'cashier_name': cashierName.trim(),
      'terminal_name': terminalName.trim(),
      'opening_balance': openingBalance.toString(),
      'expected_cash': openingBalance.toString(),
      'counted_cash': '0.00',
      'difference': '0.00',
      'status': 'open',
      'opened_at': DateTime.now().toUtc().toIso8601String(),
      'notes': '',
    });
    await _audit(
      tx,
      organizationId: organization.id,
      actorId: actorId,
      action: 'pos_session.open',
      entityType: 'pos_session',
      entityId: id,
    );
    return id;
  }

  Future<Map<String, Object?>> closePosSession(
    StorageExecutor tx, {
    required Organization organization,
    required String sessionId,
    required Money countedCash,
    String notes = '',
    String actorId = '',
  }) async {
    final List<Map<String, Object?>> rows = await tx.query(
      'pos_sessions',
      where: 'id = ? AND organization_id = ?',
      whereArgs: <Object?>[sessionId, organization.id],
      limit: 1,
    );
    if (rows.isEmpty) throw const NotFoundFailure('POS session not found');
    final Map<String, Object?> session = rows.first;
    if ((session['status'] as String?) != 'open') {
      throw const ValidationFailure('POS session is already closed');
    }
    final String currency = organization.functionalCurrency;
    Money expected =
        Money.tryParse(session['opening_balance'] as String?, currency) ??
        Money.zero(currency);
    final List<Map<String, Object?>> docs = await tx.query(
      'documents',
      where: 'organization_id = ? AND pos_session_id = ?',
      whereArgs: <Object?>[organization.id, sessionId],
    );
    final List<String> docIds = docs
        .map((Map<String, Object?> d) => d['id'] as String)
        .toList(growable: false);
    if (docIds.isNotEmpty) {
      final String placeholders = List<String>.filled(
        docIds.length,
        '?',
      ).join(',');
      final List<Map<String, Object?>> payments = await tx.query(
        'payments',
        where:
            'organization_id = ? AND kind = ? AND document_id IN ($placeholders)',
        whereArgs: <Object?>[
          organization.id,
          PaymentKind.receipt.name,
          ...docIds,
        ],
      );
      for (final Map<String, Object?> payment in payments) {
        expected +=
            Money.tryParse(payment['amount'] as String?, currency) ??
            Money.zero(currency);
      }
    }
    final Money difference = countedCash - expected;
    final String now = DateTime.now().toUtc().toIso8601String();
    await tx.update(
      'pos_sessions',
      <String, Object?>{
        'expected_cash': expected.toString(),
        'counted_cash': countedCash.toString(),
        'difference': difference.toString(),
        'status': 'closed',
        'closed_at': now,
        'notes': notes,
      },
      where: 'id = ? AND organization_id = ?',
      whereArgs: <Object?>[sessionId, organization.id],
    );
    await _audit(
      tx,
      organizationId: organization.id,
      actorId: actorId,
      action: 'pos_session.close',
      entityType: 'pos_session',
      entityId: sessionId,
      after: '{"expected":"$expected","counted":"$countedCash"}',
    );
    return <String, Object?>{
      ...session,
      'expected_cash': expected.toString(),
      'counted_cash': countedCash.toString(),
      'difference': difference.toString(),
      'status': 'closed',
      'closed_at': now,
      'notes': notes,
    };
  }
}
