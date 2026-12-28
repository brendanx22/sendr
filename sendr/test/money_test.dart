import 'package:flutter_test/flutter_test.dart';
import 'package:sendr/src/core/money/money.dart';

void main() {
  group('Money.parse', () {
    test('parses major units into minor units per currency', () {
      expect(Money.parse('100', 'USD'), const Money(10000, 'USD'));
      expect(Money.parse('100.50', 'USD'), const Money(10050, 'USD'));
      expect(Money.parse('100.5', 'USD'), const Money(10050, 'USD'));
      expect(Money.parse('100', 'JPY'), const Money(100, 'JPY'));
      expect(Money.parse('1.234', 'KWD'), const Money(1234, 'KWD'));
      expect(Money.parse('0.01', 'NGN'), const Money(1, 'NGN'));
    });

    test('rejects invalid input', () {
      expect(Money.parse('', 'USD'), isNull);
      expect(Money.parse('abc', 'USD'), isNull);
      expect(Money.parse('-5', 'USD'), isNull);
      expect(Money.parse('1.234', 'USD'), isNull); // too many decimals
      expect(Money.parse('1.2.3', 'USD'), isNull);
    });
  });

  group('Money arithmetic', () {
    test('addition and subtraction stay in minor units', () {
      const a = Money(10050, 'USD');
      const b = Money(9950, 'USD');
      expect(a + b, const Money(20000, 'USD'));
      expect(a - b, const Money(100, 'USD'));
    });

    test('rejects mixed currencies', () {
      expect(
        () => const Money(1, 'USD') + const Money(1, 'NGN'),
        throwsArgumentError,
      );
    });

    test('percent rounds half up in minor units', () {
      // 2.5% of 10000 minor = 250 exactly
      expect(const Money(10000, 'USD').percent(2.5), const Money(250, 'USD'));
      // 1% of 999 minor = 9.99 -> 10 (half up)
      expect(const Money(999, 'USD').percent(1), const Money(10, 'USD'));
      // 33.33% of 10000 = 3333
      expect(
        const Money(10000, 'USD').percent(33.33),
        const Money(3333, 'USD'),
      );
    });
  });

  group('Money.convert', () {
    test('converts via rational rate with half-up rounding', () {
      // 100 USD -> NGN at 1500.25 => 150025 NGN major => 15002500 minor
      const usd = Money(10000, 'USD');
      final ngn = usd.convert(
        rateNum: 150025,
        rateDen: 100,
        targetCurrency: 'NGN',
      );
      expect(ngn.minorUnits, 15002500);
      expect(ngn.currencyCode, 'NGN');
    });

    test('same currency returns equal value', () {
      const usd = Money(10000, 'USD');
      expect(usd.convert(rateNum: 2, rateDen: 1, targetCurrency: 'USD'), usd);
    });

    test('handles 0-decimal target currency', () {
      // 100 USD -> JPY at 150 => 15000 JPY minor (= major, 0 decimals)
      const usd = Money(10000, 'USD');
      final jpy = usd.convert(rateNum: 150, rateDen: 1, targetCurrency: 'JPY');
      expect(jpy, const Money(15000, 'JPY'));
    });
  });

  group('Money.clamp and compare', () {
    test('clamps to min and max', () {
      const amount = Money(500, 'USD');
      expect(
        amount.clamp(min: const Money(1000, 'USD')),
        const Money(1000, 'USD'),
      );
      expect(
        amount.clamp(max: const Money(100, 'USD')),
        const Money(100, 'USD'),
      );
      expect(
        amount.clamp(
          min: const Money(100, 'USD'),
          max: const Money(1000, 'USD'),
        ),
        amount,
      );
    });

    test('ordering', () {
      expect(const Money(100, 'USD') < const Money(200, 'USD'), isTrue);
      expect(const Money(100, 'USD') == const Money(100, 'USD'), isTrue);
    });
  });

  group('Money.format', () {
    test('formats per currency decimals', () {
      expect(const Money(10050, 'USD').format(), 'USD 100.50');
      expect(const Money(100, 'JPY').format(), 'JPY 100');
      expect(const Money(1234, 'KWD').format(), 'KWD 1.234');
      expect(const Money(-500, 'USD').format(), '-USD 5.00');
    });

    test('formatSymbol uses known symbols', () {
      expect(const Money(10000, 'USD').formatSymbol(), contains(r'$'));
      expect(const Money(10000, 'NGN').formatSymbol(), contains('₦'));
      // Unknown currency falls back to code-first format.
      expect(const Money(10000, 'XXX').formatSymbol(), startsWith('XXX'));
    });
  });
}
