import 'package:decimal/decimal.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:muss/core/money/money.dart';

void main() {
  group('Money', () {
    test('preserves exact decimal precision and currency scale', () {
      final Money a = Money.parse('0.1', 'SAR');
      final Money b = Money.parse('0.2', 'SAR');
      expect(a + b, Money.parse('0.30', 'SAR'));
      expect((a + b).toString(), '0.30');
      expect(Money.parse('1.005', 'USD').toString(), '1.01');
      expect(Money.parse('1.005', 'JOD').toString(), '1.005');
    });

    test('rejects arithmetic across currencies', () {
      final Money sar = Money.fromInt(100, 'SAR');
      final Money usd = Money.fromInt(100, 'USD');
      expect(() => sar + usd, throwsArgumentError);
      expect(() => sar - usd, throwsArgumentError);
    });

    test('allocates largest remainder without losing minor units', () {
      final Money amount = Money.parse('10.00', 'SAR');
      final List<Money> parts = amount.allocate(<int>[1, 1, 1]);
      expect(parts.map((Money m) => m.toString()), <String>[
        '3.34',
        '3.33',
        '3.33',
      ]);
      expect(
        parts.fold<Money>(Money.zero('SAR'), (Money s, Money m) => s + m),
        amount,
      );
    });

    test('converts with explicit historical exchange rate', () {
      final Money amount = Money.parse('100.00', 'USD');
      expect(
        amount.convertTo('SAR', Decimal.parse('3.75')),
        Money.parse('375.00', 'SAR'),
      );
    });

    test('percentage and division use exact rounding', () {
      expect(
        Money.parse('100.00', 'SAR').percentage(Decimal.parse('15')),
        Money.parse('15.00', 'SAR'),
      );
      expect(
        Money.parse('115.00', 'SAR').dividedBy(Decimal.parse('1.15')),
        Money.parse('100.00', 'SAR'),
      );
    });

    test('tryParse returns null for invalid values', () {
      expect(Money.tryParse('abc', 'SAR'), isNull);
      expect(Money.tryParse('  ', 'SAR'), isNull);
      expect(Money.tryParse('12.50', 'SAR'), Money.parse('12.50', 'SAR'));
    });
  });
}
