import 'package:flutter_test/flutter_test.dart';
import 'package:sendr/src/core/utils/validators.dart';

void main() {
  group('isWeakPin', () {
    test('rejects all-same digits', () {
      for (final pin in ['000000', '111111', '999999']) {
        expect(Validators.isWeakPin(pin), isTrue, reason: pin);
      }
    });

    test('rejects sequential pins', () {
      expect(Validators.isWeakPin('123456'), isTrue);
      expect(Validators.isWeakPin('654321'), isTrue);
      expect(Validators.isWeakPin('012345'), isTrue);
    });

    test('rejects common patterns', () {
      for (final pin in ['121212', '112233', '102030', '123123', '131313']) {
        expect(Validators.isWeakPin(pin), isTrue, reason: pin);
      }
    });

    test('rejects non-6-digit input', () {
      expect(Validators.isWeakPin('12345'), isTrue);
      expect(Validators.isWeakPin('1234567'), isTrue);
      expect(Validators.isWeakPin('abcdef'), isTrue);
    });

    test('accepts strong pins', () {
      for (final pin in ['482913', '705318', '936024', '571840']) {
        expect(Validators.isWeakPin(pin), isFalse, reason: pin);
      }
    });
  });

  group('meetsMinAge', () {
    final today = DateTime(2025, 6, 15);

    test('accepts users at or above minAge', () {
      expect(
        Validators.meetsMinAge(DateTime(2007, 6, 15), 18, today: today),
        isTrue,
      );
      expect(
        Validators.meetsMinAge(DateTime(1990, 1, 1), 18, today: today),
        isTrue,
      );
    });

    test('rejects under-age users', () {
      expect(
        Validators.meetsMinAge(DateTime(2008, 6, 16), 18, today: today),
        isFalse,
      );
      expect(
        Validators.meetsMinAge(DateTime(2010, 1, 1), 18, today: today),
        isFalse,
      );
    });

    test('handles birthday not yet reached this year', () {
      // Born 2007-07-01 → still 17 on 2025-06-15.
      expect(
        Validators.meetsMinAge(DateTime(2007, 7, 1), 18, today: today),
        isFalse,
      );
    });
  });

  group('validateField', () {
    test('required fields', () {
      expect(
        Validators.validateField(value: '', required: true),
        isNotNull,
      );
      expect(
        Validators.validateField(value: '  ', required: true),
        isNotNull,
      );
      expect(
        Validators.validateField(value: '', required: false),
        isNull,
      );
    });

    test('pattern validation uses custom error', () {
      final postcode = RegExp(r'^\d{5}$');
      expect(
        Validators.validateField(
          value: 'abc',
          required: true,
          pattern: postcode,
          patternError: 'Enter a valid ZIP code',
        ),
        'Enter a valid ZIP code',
      );
      expect(
        Validators.validateField(
          value: '90210',
          required: true,
          pattern: postcode,
        ),
        isNull,
      );
    });
  });

  group('isValidName', () {
    test('accepts letters, accents, hyphens, apostrophes', () {
      for (final name in ['John', 'Mary-Jane', "D'Angelo", 'José', 'Anne Marie']) {
        expect(Validators.isValidName(name), isTrue, reason: name);
      }
    });

    test('rejects digits and symbols', () {
      for (final name in ['John2', 'A@b', '', '   ']) {
        expect(Validators.isValidName(name), isFalse, reason: name);
      }
    });
  });
}
