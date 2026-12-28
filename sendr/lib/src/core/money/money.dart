import 'package:intl/intl.dart';

/// Integer minor-unit money. Never use `double` for money anywhere in the
/// app — all amounts, fees, rates-derived conversions and totals go through
/// this type.
///
/// Rounding is always round-half-up to the currency's minor unit.
class Money implements Comparable<Money> {
  /// Amount in the currency's smallest unit (pence, cents, kobo, fils...).
  final int minorUnits;
  final String currencyCode;

  const Money(this.minorUnits, this.currencyCode);

  /// Parses a user-entered decimal string ("12.34") into minor units using
  /// the currency's exponent. Rejects more decimal places than the currency
  /// supports and leading zeros are handled by the caller's input filtering.
  /// Returns null when the input is not a valid positive amount.
  static Money? parse(String input, String currencyCode) {
    final trimmed = input.trim();
    if (trimmed.isEmpty) return null;
    final exponent = decimalPlaces(currencyCode);
    final pattern = exponent == 0
        ? RegExp(r'^\d+$')
        : RegExp('^\\d+(\\.\\d{1,$exponent})?\$');
    if (!pattern.hasMatch(trimmed)) return null;
    final parts = trimmed.split('.');
    final whole = int.parse(parts[0]);
    var frac = 0;
    if (parts.length == 2) {
      final fracStr = parts[1].padRight(exponent, '0');
      frac = int.parse(fracStr);
    }
    final scale = _pow10(exponent);
    return Money(whole * scale + frac, currencyCode);
  }

  static int _pow10(int n) {
    var r = 1;
    for (var i = 0; i < n; i++) {
      r *= 10;
    }
    return r;
  }

  /// Minor-unit digits for a currency. Covers the currencies used by the
  /// demo corridors; unknown currencies default to 2.
  static int decimalPlaces(String currencyCode) {
    switch (currencyCode.toUpperCase()) {
      case 'JPY':
      case 'KRW':
      case 'VND':
        return 0;
      case 'KWD':
      case 'BHD':
      case 'OMR':
      case 'JOD':
      case 'TND':
      case 'IQD':
        return 3;
      default:
        return 2;
    }
  }

  double get majorUnits => minorUnits / _pow10(decimalPlaces(currencyCode));

  bool get isZero => minorUnits == 0;
  bool get isNegative => minorUnits < 0;
  bool get isPositive => minorUnits > 0;

  Money operator +(Money other) {
    _assertSameCurrency(other);
    return Money(minorUnits + other.minorUnits, currencyCode);
  }

  Money operator -(Money other) {
    _assertSameCurrency(other);
    return Money(minorUnits - other.minorUnits, currencyCode);
  }

  /// Percentage of this amount, e.g. `percent(2.5)` = 2.5%.
  /// Computed in minor units with round-half-up; never goes through double
  /// for the stored result.
  Money percent(double percent) {
    // percent has at most a few decimals in practice; scale to basis points
    // to keep the multiplication in integers.
    final basisPoints = (percent * 100).round();
    final scaled = minorUnits * basisPoints;
    // round half up: (x + 5000) / 10000 for positive values
    final rounded = scaled >= 0
        ? (scaled + 5000) ~/ 10000
        : -((-scaled + 5000) ~/ 10000);
    return Money(rounded, currencyCode);
  }

  /// Converts using an exchange rate expressed as a rational
  /// [rateNum]/[rateDen] in target-per-source major units, rounding half-up
  /// to the target currency's minor unit. Rate is kept as numerator/
  /// denominator (e.g. 15125/10000) so no floating point touches money.
  Money convert({
    required int rateNum,
    required int rateDen,
    required String targetCurrency,
  }) {
    if (currencyCode == targetCurrency) {
      return Money(minorUnits, targetCurrency);
    }
    final targetScale = _pow10(decimalPlaces(targetCurrency));
    final sourceScale = _pow10(decimalPlaces(currencyCode));
    // minor_src / sourceScale * (rateNum/rateDen) * targetScale
    // = minor_src * rateNum * targetScale / (sourceScale * rateDen)
    final numerator = minorUnits * rateNum * targetScale;
    final denominator = sourceScale * rateDen;
    // round half up on the absolute value
    final rounded = numerator >= 0
        ? (2 * numerator + denominator) ~/ (2 * denominator)
        : -((2 * -numerator + denominator) ~/ (2 * denominator));
    return Money(rounded, targetCurrency);
  }

  Money clamp({Money? min, Money? max}) {
    var result = this;
    if (min != null && result.compareTo(min) < 0) result = min;
    if (max != null && result.compareTo(max) > 0) result = max;
    return result;
  }

  String format({String? locale}) {
    final format = NumberFormat.currency(
      locale: locale,
      symbol: '',
      decimalDigits: decimalPlaces(currencyCode),
    );
    final sign = minorUnits < 0 ? '-' : '';
    return '$sign$currencyCode ${format.format(minorUnits.abs() / _pow10(decimalPlaces(currencyCode)))}';
  }

  /// Symbol-first format for prominent displays ("$100.00", "₦100.00").
  /// Falls back to the code-first [format] for currencies without a known
  /// symbol.
  String formatSymbol({String? locale}) {
    final symbol = _symbols[currencyCode.toUpperCase()];
    if (symbol == null) return format(locale: locale);
    final digits = decimalPlaces(currencyCode);
    final number = NumberFormat.decimalPatternDigits(
      locale: locale,
      decimalDigits: digits,
    ).format(majorUnits);
    return '$symbol$number';
  }

  static const _symbols = {
    'USD': '\$',
    'GBP': '£',
    'EUR': '€',
    'NGN': '₦',
    'GHS': '₵',
    'KES': 'KSh ',
    'ZAR': 'R',
    'CAD': 'CA\$',
    'AUD': 'A\$',
    'JPY': '¥',
    'INR': '₹',
  };

  bool operator <(Money other) => compareTo(other) < 0;
  bool operator <=(Money other) => compareTo(other) <= 0;
  bool operator >(Money other) => compareTo(other) > 0;
  bool operator >=(Money other) => compareTo(other) >= 0;

  @override
  int compareTo(Money other) {
    _assertSameCurrency(other);
    return minorUnits.compareTo(other.minorUnits);
  }

  @override
  bool operator ==(Object other) =>
      other is Money &&
      other.minorUnits == minorUnits &&
      other.currencyCode == currencyCode;

  @override
  int get hashCode => Object.hash(minorUnits, currencyCode);

  @override
  String toString() =>
      'Money(${minorUnits / _pow10(decimalPlaces(currencyCode))} $currencyCode)';

  void _assertSameCurrency(Money other) {
    if (other.currencyCode != currencyCode) {
      throw ArgumentError(
        'Currency mismatch: $currencyCode vs ${other.currencyCode}',
      );
    }
  }
}
