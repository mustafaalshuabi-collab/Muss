import 'package:decimal/decimal.dart';

/// Currency metadata. [exponent] defines the number of minor-unit digits and
/// therefore the scale of every [Money] amount denominated in this currency.
class Currency {
  const Currency({
    required this.code,
    required this.symbol,
    this.exponent = 2,
    this.name = '',
  });

  final String code;
  final String symbol;
  final int exponent;
  final String name;

  /// Default functional currency for MUSS: Yemeni Rial.
  static const Currency yer = Currency(
    code: 'YER',
    symbol: 'ر.ي',
    name: 'Yemeni Rial',
  );
  static const Currency sar = Currency(
    code: 'SAR',
    symbol: 'SAR',
    name: 'Saudi Riyal',
  );
  static const Currency usd = Currency(
    code: 'USD',
    symbol: '\$',
    name: 'US Dollar',
  );
  static const Currency eur = Currency(code: 'EUR', symbol: '€', name: 'Euro');
  static const Currency gbp = Currency(
    code: 'GBP',
    symbol: '£',
    name: 'Pound Sterling',
  );
  static const Currency aed = Currency(
    code: 'AED',
    symbol: 'AED',
    name: 'UAE Dirham',
  );
  static const Currency egp = Currency(
    code: 'EGP',
    symbol: 'E£',
    name: 'Egyptian Pound',
  );
  static const Currency kwd = Currency(
    code: 'KWD',
    symbol: 'KD',
    exponent: 3,
    name: 'Kuwaiti Dinar',
  );
  static const Currency bhd = Currency(
    code: 'BHD',
    symbol: 'BD',
    exponent: 3,
    name: 'Bahraini Dinar',
  );
  static const Currency omr = Currency(
    code: 'OMR',
    symbol: 'RO',
    exponent: 3,
    name: 'Omani Rial',
  );
  static const Currency jod = Currency(
    code: 'JOD',
    symbol: 'JD',
    exponent: 3,
    name: 'Jordanian Dinar',
  );
  static const Currency iqd = Currency(
    code: 'IQD',
    symbol: 'IQD',
    exponent: 3,
    name: 'Iraqi Dinar',
  );

  static const List<Currency> known = <Currency>[
    yer,
    sar,
    usd,
    eur,
    gbp,
    aed,
    egp,
    kwd,
    bhd,
    omr,
    jod,
    iqd,
  ];

  static Currency of(String code) {
    for (final currency in known) {
      if (currency.code == code) return currency;
    }
    return Currency(code: code, symbol: code, exponent: 2);
  }
}

/// Rounding strategy applied when an exact result has more digits than the
/// currency's [Currency.exponent].
enum RoundingMode { halfUp, halfEven }

/// Exact, fixed-precision decimal division. Never uses binary floating point.
///
/// Returns [a] / [b] rounded to [scale] decimal places using [mode].
Decimal divideDecimal(
  Decimal a,
  Decimal b, {
  required int scale,
  RoundingMode mode = RoundingMode.halfUp,
}) {
  if (b == Decimal.zero) {
    throw ArgumentError.value(b, 'b', 'Divisor must not be zero');
  }
  final bool negative = (a.sign < 0) != (b.sign < 0);
  final Decimal absA = a.abs();
  final Decimal absB = b.abs();
  final BigInt numerator = BigInt.parse(
    absA.shift(absB.scale + scale).toStringAsFixed(0),
  );
  final BigInt denominator = BigInt.parse(
    absB.shift(absB.scale).toStringAsFixed(0),
  );
  BigInt quotient = numerator ~/ denominator;
  final BigInt remainder = numerator % denominator;
  final BigInt twice = remainder * BigInt.from(2);
  if (twice > denominator ||
      (twice == denominator && mode == RoundingMode.halfUp)) {
    quotient += BigInt.one;
  } else if (twice == denominator &&
      mode == RoundingMode.halfEven &&
      quotient.isOdd) {
    quotient += BigInt.one;
  }
  if (negative) quotient = -quotient;
  return Decimal.fromBigInt(quotient).shift(-scale);
}

/// Default ISO 4217 currency code used across MUSS.
const String defaultCurrencyCode = 'YER';

/// Exact percentage: [amount] * [rate] / 100, rounded to [scale].
Decimal percentDecimal(
  Decimal amount,
  Decimal rate, {
  required int scale,
  RoundingMode mode = RoundingMode.halfUp,
}) {
  return divideDecimal(
    amount * rate,
    Decimal.fromInt(100),
    scale: scale,
    mode: mode,
  );
}

/// An immutable monetary amount. All arithmetic requires matching currencies
/// and preserves the currency's exact minor-unit scale.
class Money implements Comparable<Money> {
  const Money._(this.currency, this.amount);

  final String currency;
  final Decimal amount;

  int get exponent => Currency.of(currency).exponent;
  bool get isZero => amount == Decimal.zero;
  bool get isPositive => amount > Decimal.zero;
  bool get isNegative => amount < Decimal.zero;

  factory Money.zero([String currency = defaultCurrencyCode]) =>
      Money._(currency, Decimal.zero);

  factory Money.fromDecimal(
    Decimal amount, [
    String currency = defaultCurrencyCode,
  ]) {
    final int scale = Currency.of(currency).exponent;
    return Money._(currency, amount.round(scale: scale));
  }

  factory Money.fromInt(
    int minorUnits, [
    String currency = defaultCurrencyCode,
  ]) {
    return Money._(
      currency,
      Decimal.fromBigInt(BigInt.from(minorUnits))
          .shift(-Currency.of(currency).exponent),
    );
  }

  factory Money.parse(String value, [String currency = defaultCurrencyCode]) {
    final Decimal? parsed = Decimal.tryParse(value.trim());
    if (parsed == null) {
      throw FormatException('Invalid decimal monetary value: "$value"');
    }
    return Money.fromDecimal(parsed, currency);
  }

  static Money? tryParse(
    String? value, [
    String currency = defaultCurrencyCode,
  ]) {
    if (value == null || value.trim().isEmpty) return null;
    try {
      return Money.parse(value, currency);
    } on FormatException {
      return null;
    }
  }

  Money abs() => Money._(currency, amount.abs());
  Money negate() => Money._(currency, -amount);

  Money operator -() => negate();

  bool operator >(Money other) => compareTo(other) > 0;
  bool operator >=(Money other) => compareTo(other) >= 0;
  bool operator <(Money other) => compareTo(other) < 0;
  bool operator <=(Money other) => compareTo(other) <= 0;

  Money operator +(Money other) {
    _checkCurrency(other);
    return Money._(currency, (amount + other.amount).round(scale: exponent));
  }

  Money operator -(Money other) {
    _checkCurrency(other);
    return Money._(currency, (amount - other.amount).round(scale: exponent));
  }

  Money operator *(Decimal factor) =>
      Money.fromDecimal(amount * factor, currency);

  /// Divides by [divisor] with exact decimal rounding to the currency scale.
  Money dividedBy(Decimal divisor, {RoundingMode mode = RoundingMode.halfUp}) {
    return Money._(
      currency,
      divideDecimal(amount, divisor, scale: exponent, mode: mode),
    );
  }

  /// Applies a percentage rate (e.g. 15 for 15%).
  Money percentage(Decimal rate, {RoundingMode mode = RoundingMode.halfUp}) {
    return Money._(
      currency,
      percentDecimal(amount, rate, scale: exponent, mode: mode),
    );
  }

  /// Converts using an exact [rate] (units of [currency] to [toCurrency]),
  /// rounded to the target currency's scale.
  Money convertTo(String toCurrency, Decimal rate) {
    final int targetScale = Currency.of(toCurrency).exponent;
    return Money._(
      toCurrency,
      divideDecimal(amount * rate, Decimal.one, scale: targetScale),
    );
  }

  /// Splits this amount according to integer [weights], preserving the exact
  /// total using the largest-remainder method (no cent loss).
  List<Money> allocate(
    List<int> weights, {
    RoundingMode mode = RoundingMode.halfUp,
  }) {
    if (weights.isEmpty) return <Money>[];
    final int totalWeight = weights.fold<int>(0, (sum, w) => sum + w);
    if (totalWeight <= 0) {
      throw ArgumentError.value(
        weights,
        'weights',
        'Total weight must be positive',
      );
    }
    final BigInt units = amount.shift(exponent).toBigInt();
    final BigInt total = BigInt.from(totalWeight);
    final List<BigInt> shares = <BigInt>[];
    final List<BigInt> remainders = <BigInt>[];
    BigInt allocated = BigInt.zero;
    for (final int weight in weights) {
      final BigInt w = BigInt.from(weight);
      final BigInt raw = units * w;
      final BigInt base = raw ~/ total;
      shares.add(base);
      remainders.add(raw % total);
      allocated += base;
    }
    final int leftover = (units - allocated).toInt();
    final List<int> order = <int>[for (int i = 0; i < weights.length; i++) i]
      ..sort((int a, int b) {
        final int cmp = remainders[b].compareTo(remainders[a]);
        return cmp != 0 ? cmp : a.compareTo(b);
      });
    for (int i = 0; i < leftover && i < order.length; i++) {
      shares[order[i]] += BigInt.one;
    }
    // Defensive: halfEven mode is accepted for API symmetry; largest remainder
    // always preserves the exact total independent of tie-breaking mode.
    assert(mode == RoundingMode.halfUp || mode == RoundingMode.halfEven);
    return shares
        .map(
          (BigInt s) =>
              Money._(currency, Decimal.fromBigInt(s).shift(-exponent)),
        )
        .toList(growable: false);
  }

  void _checkCurrency(Money other) {
    if (other.currency != currency) {
      throw ArgumentError(
        'Currency mismatch: cannot combine $currency and ${other.currency}; '
        'convert explicitly using an exchange rate.',
      );
    }
  }

  @override
  int compareTo(Money other) {
    _checkCurrency(other);
    return amount.compareTo(other.amount);
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Money && other.currency == currency && other.amount == amount);

  @override
  int get hashCode => Object.hash(currency, amount);

  /// Exact display formatting with grouping, without converting to [double].
  String format({String locale = 'en'}) {
    final String negative = amount < Decimal.zero ? '-' : '';
    final String fixed = amount.abs().toStringAsFixed(exponent);
    final List<String> parts = fixed.split('.');
    final String grouped = _group(parts.first);
    final String fraction = parts.length > 1 ? '.${parts[1]}' : '';
    final String body = locale.toLowerCase().startsWith('ar')
        ? _toArabicDigits('$grouped$fraction')
        : '$grouped$fraction';
    return '$negative${Currency.of(currency).symbol}$body';
  }

  /// Machine-readable canonical representation, safe for SQLite TEXT storage.
  @override
  String toString() => amount.toStringAsFixed(exponent);

  static String _group(String digits) {
    final StringBuffer buffer = StringBuffer();
    int count = 0;
    for (int i = digits.length - 1; i >= 0; i--) {
      if (count > 0 && count % 3 == 0) buffer.write(',');
      buffer.write(digits[i]);
      count++;
    }
    return buffer.toString().split('').reversed.join();
  }

  static String _toArabicDigits(String input) {
    const List<String> arabic = <String>[
      '٠',
      '١',
      '٢',
      '٣',
      '٤',
      '٥',
      '٦',
      '٧',
      '٨',
      '٩',
    ];
    return input.replaceAllMapped(RegExp(r'[0-9]'), (Match m) {
      return arabic[int.parse(m.group(0)!)];
    });
  }
}

/// Reads an exact decimal amount from a storage map, defaulting to zero.
Money moneyFromMap(
  Map<String, Object?> map,
  String key, [
  String currency = defaultCurrencyCode,
]) {
  final Object? raw = map[key];
  if (raw is String) {
    return Money.tryParse(raw, currency) ?? Money.zero(currency);
  }
  if (raw is num) return Money.parse(raw.toString(), currency);
  return Money.zero(currency);
}
