import 'package:decimal/decimal.dart';
import 'package:muss/core/money/money.dart';
import 'package:muss/core/storage/storage.dart';
import 'package:muss/core/utils/id.dart';
import 'package:muss/data/storage/in_memory_storage.dart';
import 'package:muss/domain/accounting/journal_engine.dart';
import 'package:muss/domain/entities/accounting.dart';
import 'package:muss/domain/entities/commerce.dart';
import 'package:muss/domain/entities/organization.dart';
import 'package:muss/domain/services/setup_service.dart';

const IdGenerator testIds = IdGenerator();

/// Creates a fresh tenant with chart of accounts, open 2026 period, branches,
/// warehouses, cash accounts and zero tax rate. No balances are seeded.
Future<Organization> createTestOrganization(
  Storage storage, {
  String name = 'Test Co',
  String currency = 'YER',
  int fiscalYear = 2026,
}) => const SetupService(testIds).createOrganization(
  storage,
  name: name,
  baseCurrency: currency,
  fiscalYear: fiscalYear,
);

String acc(String orgId, String code) => '${orgId}_acc_$code';

Future<Contact> addContact(
  Storage storage, {
  required String organizationId,
  required ContactKind kind,
  String name = 'Acme',
  String currency = 'YER',
}) async {
  final Contact contact = Contact(
    id: testIds.newId(),
    organizationId: organizationId,
    kind: kind,
    name: name,
    currency: currency,
  );
  await storage.insert('contacts', contact.toMap());
  return contact;
}

Future<Product> addProduct(
  Storage storage, {
  required String organizationId,
  String sku = 'SKU-1',
  String name = 'Widget',
  Money? salePrice,
  Money? purchasePrice,
}) async {
  final Product product = Product(
    id: testIds.newId(),
    organizationId: organizationId,
    sku: sku,
    name: name,
    salePrice: salePrice,
    purchasePrice: purchasePrice,
  );
  await storage.insert('products', product.toMap());
  return product;
}

Future<TaxRate> addTaxRate(
  Storage storage, {
  required String organizationId,
  String rate = '15',
  bool isInclusive = false,
}) async {
  final TaxRate tax = TaxRate(
    id: testIds.newId(),
    organizationId: organizationId,
    name: 'VAT $rate',
    rate: rate,
    isInclusive: isInclusive,
  );
  await storage.insert('tax_rates', tax.toMap());
  return tax;
}

Future<String> firstId(
  StorageExecutor tx,
  String table, {
  String? where,
  List<Object?>? whereArgs,
}) async {
  final List<Map<String, Object?>> rows = await tx.query(
    table,
    where: where,
    whereArgs: whereArgs,
    limit: 1,
  );
  if (rows.isEmpty) throw StateError('No row in $table');
  return rows.first['id'] as String;
}

Future<JournalEntry> postSimpleJournal(
  Storage tx, {
  required String organizationId,
  required String debitAccountId,
  required String creditAccountId,
  required Money amount,
  DateTime? date,
  String? idempotencyKey,
  JournalEngine? engine,
}) {
  final JournalEngine posting = engine ?? JournalEngine(testIds);
  return posting.post(
    JournalDraft(
      organizationId: organizationId,
      date: date ?? DateTime(2026, 3, 15),
      description: 'Test journal',
      lines: <JournalLine>[
        JournalDraftBuilder.debit(debitAccountId, amount),
        JournalDraftBuilder.credit(creditAccountId, amount),
      ],
      currency: amount.currency,
    ),
    tx,
    actorId: 'actor-1',
    idempotencyKey: idempotencyKey,
  );
}

InMemoryStorage freshStorage() => InMemoryStorage();

/// Returns a decimal string amount in [currency].
Money money(String value, [String currency = 'YER']) =>
    Money.parse(value, currency);

Decimal dec(String value) => Decimal.parse(value);
