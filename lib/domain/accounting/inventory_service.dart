import 'package:decimal/decimal.dart';
import 'package:muss/core/errors/failures.dart';
import 'package:muss/core/money/money.dart';
import 'package:muss/core/utils/id.dart';
import 'package:muss/core/storage/storage.dart';
import 'package:muss/domain/entities/commerce.dart';
import 'package:muss/domain/entities/organization.dart';

class StockResult {
  const StockResult({
    required this.costOfGoodsSold,
    required this.quantityOnHand,
    required this.valuation,
  });

  final Money costOfGoodsSold;
  final Decimal quantityOnHand;
  final Money valuation;
}

/// Maintains stock balances, append-only stock movements and FIFO lots.
/// Supports FIFO and weighted-average valuation with exact decimal arithmetic.
class InventoryService {
  const InventoryService(this._ids);

  final IdGenerator _ids;

  Future<Decimal> quantityOnHand(
    StorageExecutor tx, {
    required String organizationId,
    required String warehouseId,
    required String productId,
  }) async {
    final List<Map<String, Object?>> rows = await tx.query(
      'stock_balances',
      where: 'organization_id = ? AND warehouse_id = ? AND product_id = ?',
      whereArgs: <Object?>[organizationId, warehouseId, productId],
      limit: 1,
    );
    if (rows.isEmpty) return Decimal.zero;
    return Decimal.parse((rows.first['quantity'] as String?) ?? '0');
  }

  Future<Money> averageCost(
    StorageExecutor tx, {
    required String organizationId,
    required String warehouseId,
    required String productId,
    required String currency,
  }) async {
    final List<Map<String, Object?>> rows = await tx.query(
      'stock_balances',
      where: 'organization_id = ? AND warehouse_id = ? AND product_id = ?',
      whereArgs: <Object?>[organizationId, warehouseId, productId],
      limit: 1,
    );
    if (rows.isEmpty) return Money.zero(currency);
    return moneyFromMap(rows.first, 'average_cost', currency);
  }

  /// Records an inflow or outflow inside [tx].
  ///
  /// For outflows ([quantity] negative), returns the exact valuation cost
  /// consumed (for posting COGS). For inflows, returns zero.
  Future<StockResult> recordMovement(
    StorageExecutor tx, {
    required Organization organization,
    required String warehouseId,
    required String productId,
    required Decimal quantity,
    required Money unitCost,
    required StockMovementType type,
    required DateTime date,
    String referenceType = '',
    String? referenceId,
    DateTime? expiryDate,
  }) async {
    if (quantity == Decimal.zero) {
      throw const ValidationFailure('Stock movement quantity cannot be zero');
    }
    final String orgId = organization.id;
    final String currency = unitCost.currency;
    // Adjustments carry their own direction in the sign of the quantity.
    final bool inflow = type == StockMovementType.adjustment
        ? quantity > Decimal.zero
        : _isInflow(type);
    final Decimal signed = inflow ? quantity.abs() : -quantity.abs();
    final Decimal current = await quantityOnHand(
      tx,
      organizationId: orgId,
      warehouseId: warehouseId,
      productId: productId,
    );
    final Decimal next = current + signed;
    if (next < Decimal.zero && !organization.allowNegativeStock) {
      throw ValidationFailure(
        'Insufficient stock: available $current, requested ${-signed}',
      );
    }

    final Money consumedCost;
    final Money averageBefore;
    if (inflow) {
      consumedCost = Money.zero(currency);
      if (organization.defaultValuation == InventoryValuationMethod.fifo) {
        await tx.insert('stock_lots', <String, Object?>{
          'id': _ids.newId(),
          'organization_id': orgId,
          'warehouse_id': warehouseId,
          'product_id': productId,
          'received_date': _dateText(date),
          'quantity_remaining': signed.toString(),
          'unit_cost': unitCost.toString(),
          'reference_id': referenceId,
          'expiry_date': expiryDate == null ? null : _dateText(expiryDate),
        });
      }
      averageBefore = await averageCost(
        tx,
        organizationId: orgId,
        warehouseId: warehouseId,
        productId: productId,
        currency: currency,
      );
    } else {
      final Decimal outQty = signed.abs();
      averageBefore = await averageCost(
        tx,
        organizationId: orgId,
        warehouseId: warehouseId,
        productId: productId,
        currency: currency,
      );
      if (organization.defaultValuation == InventoryValuationMethod.fifo) {
        consumedCost = await _consumeFifoLots(
          tx,
          organizationId: orgId,
          warehouseId: warehouseId,
          productId: productId,
          quantity: outQty,
          currency: currency,
          fallbackCost: averageBefore,
        );
      } else {
        consumedCost = averageBefore * outQty;
      }
    }
    Money newAverage;
    if (inflow) {
      newAverage = await _weightedAverageAfterInflow(
        tx,
        organizationId: orgId,
        warehouseId: warehouseId,
        productId: productId,
        current: current,
        currentAverage: averageBefore,
        inflow: signed,
        unitCost: unitCost,
      );
    } else if (next == Decimal.zero) {
      newAverage = Money.zero(currency);
    } else if (organization.defaultValuation == InventoryValuationMethod.fifo) {
      newAverage = await _fifoLotsValuation(
        tx,
        organizationId: orgId,
        warehouseId: warehouseId,
        productId: productId,
        currency: currency,
      ).then((Money value) => value.dividedBy(next));
    } else {
      newAverage = averageBefore;
    }

    final Money movementUnitCost = inflow
        ? unitCost
        : (signed.abs() == Decimal.zero
              ? Money.zero(currency)
              : consumedCost.dividedBy(signed.abs()));

    await tx.insert('stock_movements', <String, Object?>{
      'id': _ids.newId(),
      'organization_id': orgId,
      'warehouse_id': warehouseId,
      'product_id': productId,
      'movement_type': type.code,
      'quantity': signed.toString(),
      'unit_cost': movementUnitCost.toString(),
      'total_cost': (movementUnitCost * signed.abs()).toString(),
      'reference_type': referenceType,
      'reference_id': referenceId,
      'date': _dateText(date),
      'created_at': DateTime.now().toUtc().toIso8601String(),
    });

    final List<Map<String, Object?>> balanceRows = await tx.query(
      'stock_balances',
      where: 'organization_id = ? AND warehouse_id = ? AND product_id = ?',
      whereArgs: <Object?>[orgId, warehouseId, productId],
      limit: 1,
    );
    final Map<String, Object?> values = <String, Object?>{
      'quantity': next.toString(),
      'average_cost': newAverage.toString(),
    };
    if (balanceRows.isEmpty) {
      await tx.insert('stock_balances', <String, Object?>{
        'id': _ids.newId(),
        'organization_id': orgId,
        'warehouse_id': warehouseId,
        'product_id': productId,
        ...values,
      });
    } else {
      await tx.update(
        'stock_balances',
        values,
        where: 'id = ?',
        whereArgs: <Object?>[balanceRows.first['id']],
      );
    }

    return StockResult(
      costOfGoodsSold: consumedCost,
      quantityOnHand: next,
      valuation: newAverage * next,
    );
  }

  /// Transfers stock between two warehouses at the source average cost without
  /// changing total inventory valuation or posting a ledger entry.
  Future<Money> transfer(
    StorageExecutor tx, {
    required Organization organization,
    required String fromWarehouseId,
    required String toWarehouseId,
    required String productId,
    required Decimal quantity,
    required DateTime date,
    String? referenceId,
  }) async {
    if (fromWarehouseId == toWarehouseId) {
      throw const ValidationFailure(
        'Source and destination warehouses must be different',
      );
    }
    if (quantity <= Decimal.zero) {
      throw const ValidationFailure('Transfer quantity must be positive');
    }
    final Money unitCost = await averageCost(
      tx,
      organizationId: organization.id,
      warehouseId: fromWarehouseId,
      productId: productId,
      currency: organization.functionalCurrency,
    );
    await recordMovement(
      tx,
      organization: organization,
      warehouseId: fromWarehouseId,
      productId: productId,
      quantity: -quantity,
      unitCost: unitCost,
      type: StockMovementType.transferOut,
      date: date,
      referenceType: 'transfer',
      referenceId: referenceId,
    );
    await recordMovement(
      tx,
      organization: organization,
      warehouseId: toWarehouseId,
      productId: productId,
      quantity: quantity,
      unitCost: unitCost,
      type: StockMovementType.transferIn,
      date: date,
      referenceType: 'transfer',
      referenceId: referenceId,
    );
    return unitCost;
  }

  Future<Money> _fifoLotsValuation(
    StorageExecutor tx, {
    required String organizationId,
    required String warehouseId,
    required String productId,
    required String currency,
  }) async {
    final List<Map<String, Object?>> lots = await tx.query(
      'stock_lots',
      where: 'organization_id = ? AND warehouse_id = ? AND product_id = ? AND quantity_remaining > 0',
      whereArgs: <Object?>[organizationId, warehouseId, productId],
    );
    Money total = Money.zero(currency);
    for (final Map<String, Object?> lot in lots) {
      final Decimal remaining = Decimal.parse(
        lot['quantity_remaining'] as String,
      );
      total += moneyFromMap(lot, 'unit_cost', currency) * remaining;
    }
    return total;
  }

  Future<Money> _weightedAverageAfterInflow(
    StorageExecutor tx, {
    required String organizationId,
    required String warehouseId,
    required String productId,
    required Decimal current,
    required Money currentAverage,
    required Decimal inflow,
    required Money unitCost,
  }) async {
    if (current <= Decimal.zero) return unitCost;
    final Money totalValue = (currentAverage * current) + (unitCost * inflow);
    final Decimal totalQty = current + inflow;
    return totalValue.dividedBy(totalQty);
  }

  Future<Money> _consumeFifoLots(
    StorageExecutor tx, {
    required String organizationId,
    required String warehouseId,
    required String productId,
    required Decimal quantity,
    required String currency,
    required Money fallbackCost,
  }) async {
    final List<Map<String, Object?>> lots = await tx.query(
      'stock_lots',
      where: 'organization_id = ? AND warehouse_id = ? AND product_id = ? AND quantity_remaining > 0',
      whereArgs: <Object?>[organizationId, warehouseId, productId],
      orderBy: 'received_date ASC',
    );
    Decimal remaining = quantity;
    Money total = Money.zero(currency);
    for (final Map<String, Object?> lot in lots) {
      if (remaining <= Decimal.zero) break;
      final Decimal available = Decimal.parse(
        lot['quantity_remaining'] as String,
      );
      final Decimal taken = available < remaining ? available : remaining;
      final Money cost = moneyFromMap(lot, 'unit_cost', currency) * taken;
      total += cost;
      await tx.update(
        'stock_lots',
        <String, Object?>{'quantity_remaining': (available - taken).toString()},
        where: 'id = ?',
        whereArgs: <Object?>[lot['id']],
      );
      remaining -= taken;
    }
    if (remaining > Decimal.zero) {
      total += fallbackCost * remaining;
    }
    return total;
  }

  static bool _isInflow(StockMovementType type) => switch (type) {
    StockMovementType.opening ||
    StockMovementType.purchase ||
    StockMovementType.transferIn ||
    StockMovementType.saleReturn => true,
    StockMovementType.sale ||
    StockMovementType.transferOut ||
    StockMovementType.adjustment ||
    StockMovementType.purchaseReturn => false,
  };

  static String _dateText(DateTime date) =>
      date.toIso8601String().substring(0, 10);
}
