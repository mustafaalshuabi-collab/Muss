import 'package:decimal/decimal.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:muss/core/errors/failures.dart';
import 'package:muss/core/money/money.dart';
import 'package:muss/data/storage/in_memory_storage.dart';
import 'package:muss/domain/accounting/inventory_service.dart';
import 'package:muss/domain/entities/commerce.dart';
import 'package:muss/domain/entities/organization.dart';

import '../helpers/fixtures.dart';

void main() {
  late InMemoryStorage storage;
  late Organization org;
  late String warehouseId;
  late String productId;
  late InventoryService inventory;

  setUp(() async {
    storage = freshStorage();
    org = await createTestOrganization(storage);
    warehouseId = await firstId(storage, 'warehouses');
    productId = (await addProduct(storage, organizationId: org.id)).id;
    inventory = const InventoryService(testIds);
  });

  Future<StockResult> move(
    Decimal qty,
    Money unitCost,
    StockMovementType type, {
    DateTime? date,
  }) => inventory.recordMovement(
    storage,
    organization: org,
    warehouseId: warehouseId,
    productId: productId,
    quantity: qty,
    unitCost: unitCost,
    type: type,
    date: date ?? DateTime(2026, 3, 10),
  );

  group('InventoryService', () {
    test(
      'weighted average cost recalculates on inflows and computes COGS',
      () async {
        await move(dec('10'), money('10.00'), StockMovementType.opening);
        await move(dec('10'), money('20.00'), StockMovementType.purchase);
        expect(
          await inventory.averageCost(
            storage,
            organizationId: org.id,
            warehouseId: warehouseId,
            productId: productId,
            currency: org.functionalCurrency,
          ),
          money('15.00'),
        );

        final StockResult sale = await move(
          dec('4'),
          Money.zero(org.functionalCurrency),
          StockMovementType.sale,
        );
        expect(sale.costOfGoodsSold, money('60.00'));
        expect(sale.quantityOnHand, dec('16'));
        expect(sale.valuation, money('240.00'));
      },
    );

    test('FIFO consumes oldest lots first', () async {
      final Organization fifoOrg = Organization(
        id: org.id,
        name: org.name,
        defaultValuation: InventoryValuationMethod.fifo,
      );
      await inventory.recordMovement(
        storage,
        organization: fifoOrg,
        warehouseId: warehouseId,
        productId: productId,
        quantity: dec('5'),
        unitCost: money('10.00'),
        type: StockMovementType.opening,
        date: DateTime(2026, 1, 1),
      );
      await inventory.recordMovement(
        storage,
        organization: fifoOrg,
        warehouseId: warehouseId,
        productId: productId,
        quantity: dec('5'),
        unitCost: money('30.00'),
        type: StockMovementType.purchase,
        date: DateTime(2026, 2, 1),
      );
      final StockResult sale = await inventory.recordMovement(
        storage,
        organization: fifoOrg,
        warehouseId: warehouseId,
        productId: productId,
        quantity: dec('7'),
        unitCost: Money.zero(org.functionalCurrency),
        type: StockMovementType.sale,
        date: DateTime(2026, 3, 1),
      );
      expect(sale.costOfGoodsSold, money('110.00')); // 5*10 + 2*30
      expect(sale.quantityOnHand, dec('3'));
      expect(sale.valuation, money('90.00'));
      expect(await storage.query('stock_movements'), hasLength(3));
    });

    test('prevents negative stock and zero quantity movements', () async {
      await expectLater(
        move(dec('1'), money('5.00'), StockMovementType.sale),
        throwsA(isA<ValidationFailure>()),
      );
      await expectLater(
        move(dec('0'), money('5.00'), StockMovementType.purchase),
        throwsA(isA<ValidationFailure>()),
      );
    });
  });
}
