import 'package:flutter_test/flutter_test.dart';
import 'package:muss/core/security/password_hasher.dart';
import 'package:muss/domain/accounting/chart_of_accounts.dart';
import 'package:muss/domain/accounting/financial_statements.dart';
import 'package:muss/domain/entities/budget.dart';
import 'package:muss/domain/entities/organization.dart';
import 'package:muss/domain/services/budget_service.dart';

import '../helpers/fixtures.dart';

void main() {
  test('BudgetService compares budget with posted actual movement', () async {
    final storage = freshStorage();
    final Organization org = await createTestOrganization(storage);
    await postSimpleJournal(
      storage,
      organizationId: org.id,
      debitAccountId: acc(org.id, StandardChartOfAccounts.rentExpense),
      creditAccountId: acc(org.id, StandardChartOfAccounts.cash),
      amount: money('1200.00'),
      date: DateTime(2026, 3, 1),
    );
    final BudgetService service = BudgetService(
      testIds,
      const FinancialStatementService(),
    );
    final Budget budget = await service.create(
      storage,
      organizationId: org.id,
      name: 'Rent plan',
      periodStart: DateTime(2026, 1, 1),
      periodEnd: DateTime(2026, 12, 31),
      accountId: acc(org.id, StandardChartOfAccounts.rentExpense),
      amount: money('1000.00'),
    );
    final List<BudgetVariance> variance = await service.variance(
      storage,
      organizationId: org.id,
      currency: 'SAR',
    );
    expect(variance, hasLength(1));
    expect(variance.first.actual, money('1200.00'));
    expect(variance.first.variance, money('200.00'));
    expect(await storage.query('audit_logs'), isNotEmpty);

    await service.delete(storage, organizationId: org.id, budgetId: budget.id);
    expect(
      await service.list(storage, org.id, 'SAR'),
      isEmpty,
    );
  });

  test('PasswordHasher verifies salted PBKDF2 hashes', () {
    final String first = PasswordHasher.hash('secret-123');
    final String second = PasswordHasher.hash('secret-123');
    expect(first, isNot(second));
    expect(PasswordHasher.verify('secret-123', first), isTrue);
    expect(PasswordHasher.verify('wrong', first), isFalse);
    expect(PasswordHasher.verify('secret-123', 'malformed'), isFalse);
  });
}
