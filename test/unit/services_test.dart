import 'package:decimal/decimal.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:muss/core/errors/failures.dart';
import 'package:muss/core/money/money.dart';
import 'package:muss/data/storage/in_memory_storage.dart';
import 'package:muss/data/sync/outbox_service.dart';
import 'package:muss/domain/accounting/financial_statements.dart';
import 'package:muss/domain/accounting/inventory_service.dart';
import 'package:muss/domain/accounting/journal_engine.dart';
import 'package:muss/domain/entities/commerce.dart';
import 'package:muss/domain/entities/organization.dart';
import 'package:muss/domain/entities/payroll_assets.dart';
import 'package:muss/domain/services/document_service.dart';
import 'package:muss/domain/services/fixed_asset_service.dart';
import 'package:muss/domain/services/payment_service.dart';
import 'package:muss/domain/services/payroll_service.dart';

import '../helpers/fixtures.dart';

void main() {
  late InMemoryStorage storage;
  late Organization org;
  late JournalEngine engine;
  late InventoryService inventory;
  late OutboxService outbox;
  late DocumentService documents;
  late PaymentService payments;
  late PayrollService payroll;
  late FixedAssetService assets;
  late String warehouseId;
  late String cashAccountId;

  setUp(() async {
    storage = freshStorage();
    org = await createTestOrganization(storage);
    engine = JournalEngine(testIds, recorder: const OutboxService(testIds));
    inventory = const InventoryService(testIds);
    outbox = const OutboxService(testIds);
    documents = DocumentService(
      testIds,
      journalEngine: engine,
      inventoryService: inventory,
      recorder: outbox,
    );
    payments = PaymentService(testIds, journalEngine: engine, recorder: outbox);
    payroll = PayrollService(testIds, journalEngine: engine);
    assets = FixedAssetService(testIds, journalEngine: engine);
    warehouseId = await firstId(storage, 'warehouses');
    cashAccountId = await firstId(
      storage,
      'cash_accounts',
      where: "name = 'Cash on Hand'",
    );
  });

  group('DocumentService', () {
    test(
      'purchase bill and sales invoice post balanced journals, tax and COGS',
      () async {
        final Contact supplier = await addContact(
          storage,
          organizationId: org.id,
          kind: ContactKind.supplier,
          name: 'Supplier A',
        );
        final Contact customer = await addContact(
          storage,
          organizationId: org.id,
          kind: ContactKind.customer,
          name: 'Customer A',
        );
        final Product product = await addProduct(
          storage,
          organizationId: org.id,
          sku: 'W-1',
          name: 'Widget',
          salePrice: money('20.00'),
          purchasePrice: money('10.00'),
        );
        final TaxRate vat = await addTaxRate(
          storage,
          organizationId: org.id,
          rate: '15',
        );

        final BusinessDocument bill = await documents.create(
          storage,
          DocumentInput(
            organizationId: org.id,
            kind: DocumentKind.purchaseBill,
            contactId: supplier.id,
            date: DateTime(2026, 2, 1),
            warehouseId: warehouseId,
            lines: <DocumentLineInput>[
              DocumentLineInput(
                productId: product.id,
                description: 'Widgets',
                quantity: '10',
                unitPrice: money('10.00'),
                taxRateId: vat.id,
              ),
            ],
            idempotencyKey: 'bill-1',
          ),
        );
        expect(bill.subtotal, money('100.00'));
        expect(bill.taxAmount, money('15.00'));
        expect(bill.total, money('115.00'));
        expect(
          await inventory.quantityOnHand(
            storage,
            organizationId: org.id,
            warehouseId: warehouseId,
            productId: product.id,
          ),
          Decimal.parse('10'),
        );

        final BusinessDocument invoice = await documents.create(
          storage,
          DocumentInput(
            organizationId: org.id,
            kind: DocumentKind.salesInvoice,
            contactId: customer.id,
            date: DateTime(2026, 2, 10),
            warehouseId: warehouseId,
            lines: <DocumentLineInput>[
              DocumentLineInput(
                productId: product.id,
                description: 'Widgets',
                quantity: '4',
                unitPrice: money('20.00'),
                taxRateId: vat.id,
              ),
            ],
            idempotencyKey: 'invoice-1',
          ),
        );
        expect(invoice.subtotal, money('80.00'));
        expect(invoice.taxAmount, money('12.00'));
        expect(invoice.total, money('92.00'));

        final TrialBalance tb = await const FinancialStatementService()
            .trialBalance(storage, org.id, const ReportFilter(currency: 'SAR'));
        expect(tb.isBalanced, isTrue);
        expect(
          await inventory.quantityOnHand(
            storage,
            organizationId: org.id,
            warehouseId: warehouseId,
            productId: product.id,
          ),
          Decimal.parse('6'),
        );
        final List<Map<String, Object?>> allJournals = await storage.query(
          'journal_entries',
        );
        expect(allJournals, hasLength(3)); // purchase + sales + COGS
      },
    );

    test('idempotency key prevents duplicate documents', () async {
      final Contact customer = await addContact(
        storage,
        organizationId: org.id,
        kind: ContactKind.customer,
      );
      final DocumentInput input = DocumentInput(
        organizationId: org.id,
        kind: DocumentKind.salesInvoice,
        contactId: customer.id,
        date: DateTime(2026, 2, 10),
        lines: <DocumentLineInput>[
          DocumentLineInput(
            description: 'Consulting',
            quantity: '1',
            unitPrice: money('100.00'),
          ),
        ],
        idempotencyKey: 'repeat-key',
      );
      final BusinessDocument first = await documents.create(storage, input);
      final BusinessDocument second = await documents.create(storage, input);
      expect(second.id, first.id);
      expect(await storage.query('documents'), hasLength(1));
      expect(await storage.query('journal_entries'), hasLength(1));
    });

    test('rejects sales document for supplier contact', () async {
      final Contact supplier = await addContact(
        storage,
        organizationId: org.id,
        kind: ContactKind.supplier,
      );
      await expectLater(
        documents.create(
          storage,
          DocumentInput(
            organizationId: org.id,
            kind: DocumentKind.salesInvoice,
            contactId: supplier.id,
            date: DateTime(2026, 2, 10),
            lines: <DocumentLineInput>[
              DocumentLineInput(
                description: 'X',
                quantity: '1',
                unitPrice: money('10.00'),
              ),
            ],
          ),
        ),
        throwsA(isA<ValidationFailure>()),
      );
    });
  });

  group('PaymentService', () {
    test(
      'receipt posts cash/AR journal and reduces outstanding balance',
      () async {
        final Contact customer = await addContact(
          storage,
          organizationId: org.id,
          kind: ContactKind.customer,
        );
        final BusinessDocument invoice = await documents.create(
          storage,
          DocumentInput(
            organizationId: org.id,
            kind: DocumentKind.salesInvoice,
            contactId: customer.id,
            date: DateTime(2026, 2, 10),
            lines: <DocumentLineInput>[
              DocumentLineInput(
                description: 'Service',
                quantity: '1',
                unitPrice: money('100.00'),
              ),
            ],
          ),
        );
        final Payment payment = await payments.record(
          storage,
          organizationId: org.id,
          kind: PaymentKind.receipt,
          contactId: customer.id,
          date: DateTime(2026, 2, 20),
          amount: money('40.00'),
          cashAccountId: cashAccountId,
          documentId: invoice.id,
          idempotencyKey: 'receipt-1',
        );
        expect(payment.amount, money('40.00'));
        final BusinessDocument updated = (await documents.list(
          storage,
          org.id,
        )).single;
        expect(updated.outstanding, money('60.00'));
        expect(
          (await const FinancialStatementService().trialBalance(
            storage,
            org.id,
            const ReportFilter(currency: 'SAR'),
          )).isBalanced,
          isTrue,
        );
        await expectLater(
          payments.record(
            storage,
            organizationId: org.id,
            kind: PaymentKind.receipt,
            contactId: customer.id,
            date: DateTime(2026, 2, 21),
            amount: money('70.00'),
            cashAccountId: cashAccountId,
            documentId: invoice.id,
          ),
          throwsA(isA<ValidationFailure>()),
        );
      },
    );
  });

  group('PayrollService', () {
    test('runs payroll with deductions and balanced journals', () async {
      final Employee employee = Employee(
        id: testIds.newId(),
        organizationId: org.id,
        code: 'EMP-1',
        name: 'Alice',
        basicSalary: money('5000.00'),
      );
      await storage.insert('employees', employee.toMap());
      final PayrollRun run = await payroll.run(
        storage,
        organizationId: org.id,
        periodName: '2026-02',
        startDate: DateTime(2026, 2, 1),
        endDate: DateTime(2026, 2, 28),
        slips: <PayslipInput>[
          PayslipInput(
            employeeId: employee.id,
            allowances: money('500.00'),
            deductions: money('200.00'),
          ),
        ],
        cashAccountId: cashAccountId,
      );
      expect(run.status, 'posted');
      final List<Map<String, Object?>> slips = await storage.query('payslips');
      expect(slips.single['gross'], '5500.00');
      expect(slips.single['net'], '5300.00');
      expect(
        (await const FinancialStatementService().trialBalance(
          storage,
          org.id,
          const ReportFilter(currency: 'SAR'),
        )).isBalanced,
        isTrue,
      );
    });
  });

  group('FixedAssetService', () {
    test('registers, depreciates and disposes an asset with gain', () async {
      final FixedAsset asset = await assets.register(
        storage,
        organizationId: org.id,
        code: 'FA-1',
        name: 'Laptop',
        category: 'IT',
        acquisitionDate: DateTime(2026, 1, 1),
        cost: money('6000.00'),
        paidFromCashAccountId: cashAccountId,
        usefulLifeMonths: 12,
      );
      final Money depreciation = await assets.postDepreciation(
        storage,
        organizationId: org.id,
        assetId: asset.id,
        periodDate: DateTime(2026, 2, 1),
        periodNumber: 1,
      );
      expect(depreciation, money('500.00'));
      // Idempotent repeat of same schedule period.
      expect(
        await assets.postDepreciation(
          storage,
          organizationId: org.id,
          assetId: asset.id,
          periodDate: DateTime(2026, 2, 1),
          periodNumber: 1,
        ),
        money('500.00'),
      );
      final Money gain = await assets.dispose(
        storage,
        organizationId: org.id,
        assetId: asset.id,
        disposalDate: DateTime(2026, 3, 1),
        proceeds: money('5800.00'),
        proceedsCashAccountId: cashAccountId,
      );
      expect(gain, money('300.00'));
      expect(
        (await const FinancialStatementService().trialBalance(
          storage,
          org.id,
          const ReportFilter(currency: 'SAR'),
        )).isBalanced,
        isTrue,
      );
    });
  });
}
