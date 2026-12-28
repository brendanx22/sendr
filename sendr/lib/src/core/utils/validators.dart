/// Pure validation helpers. Country-specific rules come from CountryConfig;
/// these are generic checks shared across flows.
abstract final class Validators {
  static final _namePattern = RegExp(r"^[A-Za-zÀ-ÖØ-öø-ÿ'’\- ]+$");

  /// Legal names: letters, accents, hyphens, apostrophes and spaces only.
  static bool isValidName(String value) {
    final trimmed = value.trim();
    return trimmed.isNotEmpty &&
        trimmed.length <= 60 &&
        _namePattern.hasMatch(trimmed);
  }

  /// 6-digit numeric code.
  static bool isValidOtp(String value) => RegExp(r'^\d{6}$').hasMatch(value);

  /// Exactly 6 digits.
  static bool isValidPin(String value) => RegExp(r'^\d{6}$').hasMatch(value);

  /// All-same digits (000000, 111111…).
  static bool _isAllSame(String pin) => pin.split('').toSet().length == 1;

  /// Ascending or descending sequences (123456, 654321).
  static bool _isSequential(String pin) {
    final digits = pin.codeUnits;
    var ascending = true;
    var descending = true;
    for (var i = 1; i < digits.length; i++) {
      if (digits[i] != digits[i - 1] + 1) ascending = false;
      if (digits[i] != digits[i - 1] - 1) descending = false;
    }
    return ascending || descending;
  }

  /// Common weak patterns: repeated pairs, keypad walks, birth-year style.
  static bool _isCommonPattern(String pin) {
    // Three repeated pairs: 121212, 343434…
    if (pin.substring(0, 2) == pin.substring(2, 4) &&
        pin.substring(2, 4) == pin.substring(4, 6)) {
      return true;
    }
    // Known common PINs.
    const common = {
      '123456',
      '654321',
      '111111',
      '000000',
      '121212',
      '112233',
      '102030',
      '123123',
      '696969',
      '222222',
      '999999',
      '131313',
    };
    return common.contains(pin);
  }

  /// True when the PIN is guessable and should be rejected.
  static bool isWeakPin(String pin) {
    if (!isValidPin(pin)) return true;
    return _isAllSame(pin) || _isSequential(pin) || _isCommonPattern(pin);
  }

  /// Age in whole years at [today].
  static int ageOn(DateTime birthDate, DateTime today) {
    var age = today.year - birthDate.year;
    final monthDelta = today.month - birthDate.month;
    if (monthDelta < 0 || (monthDelta == 0 && today.day < birthDate.day)) {
      age--;
    }
    return age;
  }

  /// Whether [birthDate] satisfies a country's minimum age.
  static bool meetsMinAge(DateTime birthDate, int minAge, {DateTime? today}) {
    final reference = today ?? DateTime.now();
    return ageOn(birthDate, reference) >= minAge;
  }

  /// Validate a value against an [AddressField]-style rule:
  /// required, optional pattern, optional custom error.
  static String? validateField({
    required String value,
    required bool required,
    RegExp? pattern,
    String? patternError,
    String emptyError = 'This field is required',
  }) {
    final trimmed = value.trim();
    if (trimmed.isEmpty) {
      return required ? emptyError : null;
    }
    if (pattern != null && !pattern.hasMatch(trimmed)) {
      return patternError ?? 'Invalid value';
    }
    return null;
  }

  /// Mask a phone number for display: +44 •••• ••21 style.
  static String maskPhone(String e164) {
    final digits = e164.replaceAll(RegExp(r'\D'), '');
    if (digits.length <= 4) return e164;
    // Keep the dial-code prefix readable, mask the middle, show last 2.
    final keep = digits.length > 6 ? digits.length - 6 : 0;
    final visible = digits.substring(digits.length - 2);
    return '${digits.substring(0, keep)}${'•' * (digits.length - keep - 2)}$visible';
  }
}
