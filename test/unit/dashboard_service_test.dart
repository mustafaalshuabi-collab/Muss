import 'package:flutter_test/flutter_test.dart';
import 'package:muss/data/storage/in_memory_storage.dart';
import 'package:muss/domain/accounting/inventory_service.dart';
import 'package:muss/domain/accounting/journal_engine.dart';
import 'package:muss/domain/dashboard/dashboard_service.dart';
import 'package:muss/domain/entities/commerce.dart';
import 'package:muss/domain/entities/organization.dart';
import 'package:muss/domain/services/document_service.dart';
import 'package:muss/domain/services/payment_service.dart';

import '../helpers/fixtures.dart';

void main() {
  group('DashboardService', () {
    late InMemoryStorage storage;
    late Organization org;
    late DocumentService documents;
    late PaymentService payments;
    late String branchA;
    late String branchB;
    late String cashAccountId;
    late Contact customer;
    late Contact supplier;

    setUp(() async {
      storage = freshStorage();
      org = await createTestOrganization(storage);
      final JournalEngine engine = JournalEngine(testIds);
      documents = DocumentService(
        testIds,
        journalEngine: engine,
        inventoryService: const InventoryService(testIds),
      );
      payments = PaymentService(testIds, journalEngine: engine);
      final List<Map<String, Object?>> branches = await storage.query(
        'branches',
        where: 'organization_id = ?',
        whereArgs: <Object?>[org.id],
      );
      branchA = branches.first['id'] as String;
      branchB = testIds.newId();
      await storage.insert('branches', <String, Object?>{
        'id': branchB,
        'organization_id': org.id,
        'name': 'Second Branch',
        'code': 'B2',
        'is_active': 1,
      });
      cashAccountId = await firstId(
        storage,
        'cash_accounts',
        where: 'name = ?',
        whereArgs: <Object?>['Cash on Hand'],
      );
      customer = await addContact(
        storage,
        organizationId: org.id,
        kind: ContactKind.customer,
        name: 'Customer A',
      );
      supplier = await addContact(
        storage,
        organizationId: org.id,
        kind: ContactKind.supplier,
        name: 'Supplier A',
      );
    });

    Future<BusinessDocument> createInvoice({
      required String branchId,
      required DateTime date,
      required String amount,
      DateTime? dueDate,
    }) => documents.create(
      storage,
      DocumentInput(
        organizationId: org.id,
        kind: DocumentKind.salesInvoice,
        contactId: customer.id,
        date: date,
        dueDate: dueDate,
        branchId: branchId,
        lines: <DocumentLineInput>[
          DocumentLineInput(
            description: 'Service',
            quantity: '1',
            unitPrice: money(amount),
          ),
        ],
        idempotencyKey: 'inv-${testIds.newId()}',
      ),
    );

    Future<Payment> recordReceipt(
      BusinessDocument document,
      String amount,
      DateTime date,
    ) => payments.record(
      storage,
      organizationId: org.id,
      kind: PaymentKind.receipt,
      contactId: customer.id,
      date: date,
      amount: money(amount),
      cashAccountId: cashAccountId,
      documentId: document.id,
      idempotencyKey: 'rcpt-${testIds.newId()}',
    );

    test(
      'customer payment KPI uses receipts in period and linked branch',
      () async {
        final DateTime now = DateTime(2026, 3, 31);
        final BusinessDocument marchA = await createInvoice(
          branchId: branchA,
          date: DateTime(2026, 3, 10),
          amount: '100.00',
          dueDate: DateTime(2026, 3, 1),
        );
        final BusinessDocument marchB = await createInvoice(
          branchId: branchB,
          date: DateTime(2026, 3, 12),
          amount: '200.00',
          dueDate: DateTime(2026, 4, 20),
        );
        final BusinessDocument febA = await createInvoice(
          branchId: branchA,
          date: DateTime(2026, 2, 10),
          amount: '80.00',
        );
        final BusinessDocument billA = await documents.create(
          storage,
          DocumentInput(
            organizationId: org.id,
            kind: DocumentKind.purchaseBill,
            contactId: supplier.id,
            date: DateTime(2026, 3, 11),
            branchId: branchA,
            lines: <DocumentLineInput>[
              DocumentLineInput(
                description: 'Materials',
                quantity: '1',
                unitPrice: money('50.00'),
              ),
            ],
            idempotencyKey: 'bill-${testIds.newId()}',
          ),
        );
        await recordReceipt(marchA, '40.00', DateTime(2026, 3, 20));
        await recordReceipt(marchA, '20.00', DateTime(2026, 3, 25));
        await recordReceipt(marchB, '30.00', DateTime(2026, 3, 22));
        await recordReceipt(febA, '15.00', DateTime(2026, 2, 20));
        await payments.record(
          storage,
          organizationId: org.id,
          kind: PaymentKind.payment,
          contactId: supplier.id,
          date: DateTime(2026, 3, 23),
          amount: money('10.00'),
          cashAccountId: cashAccountId,
          documentId: billA.id,
          idempotencyKey: 'pay-${testIds.newId()}',
        );
        final Product lowStockProduct = await addProduct(
          storage,
          organizationId: org.id,
          sku: 'LOW-1',
          name: 'Low Stock Item',
        );
        final String warehouseId = await firstId(storage, 'warehouses');
        await storage.insert('stock_balances', <String, Object?>{
          'id': testIds.newId(),
          'organization_id': org.id,
          'warehouse_id': warehouseId,
          'product_id': lowStockProduct.id,
          'quantity': '2',
          'average_cost': '5.00',
        });

        const DashboardService service = DashboardService();
        final DashboardSnapshot all = await service.build(
          storage,
          organization: org,
          filter: const DashboardFilter(
            preset: DashboardPeriodPreset.thisMonth,
          ),
          now: now,
        );
        expect(all.kpi(KpiId.customerPayment).current, money('90.00'));
        expect(all.kpi(KpiId.sales).current, money('300.00'));
        final Iterable<DashboardAlert> overdue = all.alerts.where(
          (DashboardAlert alert) => alert.type == AlertType.overdueInvoices,
        );
        expect(overdue, hasLength(1));
        expect(overdue.single.count, 1);
        expect(overdue.single.amount, money('40.00'));
        expect(
          all.alerts
              .where(
                (DashboardAlert alert) => alert.type == AlertType.lowStock,
              )
              .single
              .count,
          1,
        );

        final DashboardSnapshot branchASnapshot = await service.build(
          storage,
          organization: org,
          filter: DashboardFilter(
            preset: DashboardPeriodPreset.thisMonth,
            branchId: branchA,
          ),
          now: now,
        );
        expect(
          branchASnapshot.kpi(KpiId.customerPayment).current,
          money('60.00'),
        );
        expect(branchASnapshot.kpi(KpiId.sales).current, money('100.00'));
        expect(branchASnapshot.recentCustomerPayments, hasLength(3));
        expect(
          branchASnapshot.recentCustomerPayments.first.amount,
          money('20.00'),
        );
        expect(
          branchASnapshot.recentCustomerPayments.every(
            (RecentPaymentRow row) => row.contactName == 'Customer A',
          ),
          isTrue,
        );

        final DashboardSnapshot branchBSnapshot = await service.build(
          storage,
          organization: org,
          filter: DashboardFilter(
            preset: DashboardPeriodPreset.thisMonth,
            branchId: branchB,
          ),
          now: now,
        );
        expect(
          branchBSnapshot.kpi(KpiId.customerPayment).current,
          money('30.00'),
        );
        expect(branchBSnapshot.kpi(KpiId.sales).current, money('200.00'));
        expect(branchBSnapshot.recentCustomerPayments, hasLength(1));
      },
    );
  });
}
