import 'package:decimal/decimal.dart';
import 'package:muss/core/money/money.dart';
import 'package:muss/domain/entities/commerce.dart';

class TaxComputation {
  const TaxComputation({
    required this.net,
    required this.tax,
    required this.gross,
  });

  final Money net;
  final Money tax;
  final Money gross;
}

/// Configurable inclusive/exclusive tax calculator using exact decimal math.
/// Tax rules are configuration, not jurisdiction-specific legal advice.
class TaxEngine {
  const TaxEngine();

  TaxComputation compute({
    required Money amount,
    TaxRate? rate,
    RoundingMode rounding = RoundingMode.halfUp,
  }) {
    if (rate == null || rate.rate == '0' || !rate.isActive) {
      return TaxComputation(
        net: amount,
        tax: Money.zero(amount.currency),
        gross: amount,
      );
    }
    final Decimal percent = Decimal.parse(rate.rate);
    if (percent < Decimal.zero) {
      throw ArgumentError.value(
        rate.rate,
        'rate',
        'Tax rate cannot be negative',
      );
    }
    if (rate.isInclusive) {
      // net = gross / (1 + rate/100) rounded; tax is the exact residual so
      // net + tax always equals gross to the last minor unit.
      final Decimal divisor =
          divideDecimal(percent, Decimal.fromInt(100), scale: 10) + Decimal.one;
      final Money net = amount.dividedBy(divisor, mode: rounding);
      final Money tax = amount - net;
      return TaxComputation(net: net, tax: tax, gross: amount);
    }
    final Money tax = amount.percentage(percent, mode: rounding);
    return TaxComputation(net: amount, tax: tax, gross: amount + tax);
  }

  /// Splits a tax-inclusive gross amount into net and tax across multiple rates
  /// while preserving the exact sum using largest-remainder allocation.
  TaxComputation computeBundle({
    required Money gross,
    required List<TaxRate> rates,
  }) {
    if (rates.isEmpty) {
      return TaxComputation(
        net: gross,
        tax: Money.zero(gross.currency),
        gross: gross,
      );
    }
    if (rates.length == 1) {
      return compute(amount: gross, rate: rates.first);
    }
    final List<int> weights = rates.map((TaxRate r) {
      final Decimal p = Decimal.tryParse(r.rate) ?? Decimal.zero;
      final Decimal share = divideDecimal(
        p,
        p + Decimal.fromInt(100),
        scale: 6,
      );
      return (share * Decimal.fromInt(1000000)).toBigInt().toInt();
    }).toList();
    final List<Money> parts = gross.allocate(weights);
    final Money tax = parts.fold<Money>(
      Money.zero(gross.currency),
      (Money sum, Money part) => sum + part,
    );
    return TaxComputation(net: gross - tax, tax: tax, gross: gross);
  }
}
