import 'package:flutter_test/flutter_test.dart';
import 'package:muss/core/money/money.dart';
import 'package:muss/domain/accounting/tax_engine.dart';
import 'package:muss/domain/entities/commerce.dart';

void main() {
  const TaxEngine engine = TaxEngine();

  TaxRate rate(String value, {bool inclusive = false, bool active = true}) =>
      TaxRate(
        id: 'tax-1',
        organizationId: 'org-1',
        name: 'VAT',
        rate: value,
        isInclusive: inclusive,
        isActive: active,
      );

  group('TaxEngine', () {
    test('exclusive tax adds computed amount to net', () {
      final TaxComputation result = engine.compute(
        amount: Money.parse('100.00'),
        rate: rate('15'),
      );
      expect(result.net, Money.parse('100.00'));
      expect(result.tax, Money.parse('15.00'));
      expect(result.gross, Money.parse('115.00'));
    });

    test('inclusive tax keeps net + tax equal to gross exactly', () {
      final TaxComputation result = engine.compute(
        amount: Money.parse('115.00'),
        rate: rate('15', inclusive: true),
      );
      expect(result.net, Money.parse('100.00'));
      expect(result.tax, Money.parse('15.00'));
      expect(result.gross, Money.parse('115.00'));
    });

    test('zero, inactive and null rates produce zero tax', () {
      for (final TaxRate? r in <TaxRate?>[
        null,
        rate('0'),
        rate('15', active: false),
      ]) {
        final TaxComputation c = engine.compute(
          amount: Money.parse('42.00'),
          rate: r,
        );
        expect(c.tax, Money.zero('SAR'));
        expect(c.gross, Money.parse('42.00'));
      }
    });

    test('rejects negative tax rate', () {
      expect(
        () => engine.compute(amount: Money.parse('10.00'), rate: rate('-5')),
        throwsArgumentError,
      );
    });

    test('bundle split preserves exact gross total', () {
      final Money gross = Money.parse('100.00');
      final TaxComputation result = engine.computeBundle(
        gross: gross,
        rates: <TaxRate>[rate('15'), rate('5')],
      );
      expect(result.net + result.tax, gross);
      expect(result.tax.isPositive, isTrue);
    });
  });
}
