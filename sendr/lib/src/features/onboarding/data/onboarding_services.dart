import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cryptography/cryptography.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../../../core/config/app_config.dart';
import '../../../core/network/api_client.dart';

enum Gender { male, female, other }

/// Domain models for the onboarding flow.
class PersonalDetails {
  final String firstName;
  final String lastName;
  final DateTime? dateOfBirth;
  final String? nationalityIso;
  final String? countryOfResidenceIso;
  final Map<String, String> address;
  final Gender gender;

  const PersonalDetails({
    this.firstName = '',
    this.lastName = '',
    this.dateOfBirth,
    this.nationalityIso,
    this.countryOfResidenceIso,
    this.address = const {},
    this.gender = Gender.other,
  });

  PersonalDetails copyWith({
    String? firstName,
    String? lastName,
    DateTime? dateOfBirth,
    String? nationalityIso,
    String? countryOfResidenceIso,
    Map<String, String>? address,
    Gender? gender,
  }) {
    return PersonalDetails(
      firstName: firstName ?? this.firstName,
      lastName: lastName ?? this.lastName,
      dateOfBirth: dateOfBirth ?? this.dateOfBirth,
      nationalityIso: nationalityIso ?? this.nationalityIso,
      countryOfResidenceIso:
          countryOfResidenceIso ?? this.countryOfResidenceIso,
      address: address ?? this.address,
      gender: gender ?? this.gender,
    );
  }
}

// ---------------------------------------------------------------------------
// Auth service (OTP)
// ---------------------------------------------------------------------------

class OtpException implements Exception {
  final String message;
  const OtpException(this.message);
}

class OtpExpired extends OtpException {
  const OtpExpired() : super('This code has expired');
}

class OtpLocked extends OtpException {
  final Duration retryAfter;
  const OtpLocked(this.retryAfter)
    : super('Too many attempts. Try again later.');
}

class OtpInvalid extends OtpException {
  final int attemptsLeft;
  const OtpInvalid(this.attemptsLeft) : super("That code isn't right.");
}

abstract class AuthService {
  Future<void> sendOtp(String phoneE164);
  Future<void> verifyOtp(String phoneE164, String code);
  Future<void> resendOtp(String phoneE164);
  int get resendCooldownSeconds;
  bool get canResend;
  int get resendsRemaining;
}

/// Mock auth service. Correct code is `123456`; wrong codes count toward a
/// 5-attempt lockout, codes expire after 2 minutes, resend has a 30s cooldown
/// and a 5-resend session cap. Latency is simulated at 600–1000ms.
class MockAuthService implements AuthService {
  static const _correctCode = '123456';
  static const _codeTtl = Duration(minutes: 2);
  static const _lockoutDuration = Duration(seconds: 30);
  static const _maxAttempts = 5;
  static const _maxResends = 5;
  static const _resendCooldown = Duration(seconds: 30);

  final _random = Random();
  final Map<String, _OtpSession> _sessions = {};

  Duration _latency() => Duration(milliseconds: 600 + _random.nextInt(400));

  _OtpSession _sessionFor(String phone) =>
      _sessions.putIfAbsent(phone, _OtpSession.new);

  @override
  int get resendCooldownSeconds => _resendCooldown.inSeconds;

  @override
  bool get canResend => true;

  @override
  int get resendsRemaining => _maxResends;

  @override
  Future<void> sendOtp(String phoneE164) async {
    await Future.delayed(_latency());
    _sessions[phoneE164] = _OtpSession();
  }

  @override
  Future<void> resendOtp(String phoneE164) async {
    await Future.delayed(_latency());
    final session = _sessionFor(phoneE164);
    if (session.resendsUsed >= _maxResends) {
      throw const OtpException('Too many requests, try again later');
    }
    final sinceLast = DateTime.now().difference(session.lastSentAt);
    if (sinceLast < _resendCooldown) {
      throw OtpLocked(_resendCooldown - sinceLast);
    }
    session.resendsUsed++;
    session.lastSentAt = DateTime.now();
    session.wrongAttempts = 0;
    session.expiresAt = DateTime.now().add(_codeTtl);
    session.lockedUntil = null;
  }

  @override
  Future<void> verifyOtp(String phoneE164, String code) async {
    await Future.delayed(_latency());
    final session = _sessions[phoneE164];
    if (session == null) throw const OtpExpired();

    final now = DateTime.now();
    if (session.lockedUntil != null && now.isBefore(session.lockedUntil!)) {
      throw OtpLocked(session.lockedUntil!.difference(now));
    }
    if (now.isAfter(session.expiresAt)) throw const OtpExpired();
    if (code != _correctCode) {
      session.wrongAttempts++;
      if (session.wrongAttempts >= _maxAttempts) {
        session
          ..lockedUntil = now.add(_lockoutDuration)
          ..wrongAttempts = 0;
        throw OtpLocked(_lockoutDuration);
      }
      throw OtpInvalid(_maxAttempts - session.wrongAttempts);
    }
    _sessions.remove(phoneE164);
  }
}

class _OtpSession {
  int wrongAttempts = 0;
  int resendsUsed = 0;
  DateTime lastSentAt = DateTime.now();
  DateTime expiresAt = DateTime.now().add(const Duration(minutes: 2));
  DateTime? lockedUntil;
}

final authApiProvider = Provider<AuthService>((ref) => MockAuthService());

// ---------------------------------------------------------------------------
// PIN service
// ---------------------------------------------------------------------------

abstract class PinService {
  /// Stores the PIN as a salted hash. Never stores or returns the PIN itself.
  Future<void> setPin(String pin);
  Future<bool> verifyPin(String pin);
  bool isWeak(String pin);

  /// Remaining lockout after repeated failures, or null.
  Duration? get lockRemaining;
}

class MockPinService implements PinService {
  static const _hashKey = 'sendr.pin.hash.v2';
  static const _saltStorageKey = 'sendr.pin.salt.v2';
  static const _maxAttempts = 5;
  static const _lockoutDuration = Duration(seconds: 30);

  // PBKDF2-HMAC-SHA256. Runs in a background isolate via compute() —
  // pure-Dart KDF is slow enough that 200k+ iterations would jank the UI
  // on low-end devices. OWASP currently recommends ~600k for
  // PBKDF2-HMAC-SHA256, but a 6-digit PIN has only 1M possibilities, so
  // iteration count is a speed bump, not the real defence.
  // TODO(security): move PIN verification server-side; the client should
  // never hold a verifiable secret in production.
  static const _iterations = 210000;
  static final _kdf = Pbkdf2(
    macAlgorithm: Hmac.sha256(),
    iterations: _iterations,
    bits: 256,
  );

  String? _saltB64;
  String? _hashB64;
  bool _loaded = false;
  int _failedAttempts = 0;
  DateTime? _lockedUntil;

  bool get _isLocked {
    final until = _lockedUntil;
    if (until == null) return false;
    if (DateTime.now().isAfter(until)) {
      _lockedUntil = null;
      _failedAttempts = 0;
      return false;
    }
    return true;
  }

  Future<void> _ensureLoaded() async {
    if (_loaded) return;
    _loaded = true;
    try {
      final storage = _secureStorage;
      _saltB64 = await storage.read(key: _saltStorageKey);
      _hashB64 = await storage.read(key: _hashKey);
    } catch (_) {
      // Secure storage unavailable (e.g. tests) — stay in memory.
    }
  }

  @override
  bool isWeak(String pin) =>
      pin.length != 6 ||
      pin.split('').toSet().length == 1 ||
      _isSequential(pin) ||
      _isCommon(pin);

  static bool _isSequential(String pin) {
    final d = pin.codeUnits;
    var asc = true, desc = true;
    for (var i = 1; i < d.length; i++) {
      if (d[i] != d[i - 1] + 1) asc = false;
      if (d[i] != d[i - 1] - 1) desc = false;
    }
    return asc || desc;
  }

  static bool _isCommon(String pin) {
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
    if (common.contains(pin)) return true;
    return pin.substring(0, 2) == pin.substring(2, 4) &&
        pin.substring(2, 4) == pin.substring(4, 6);
  }

  static List<int> _saltBytes() {
    final random = Random.secure();
    return List<int>.generate(16, (_) => random.nextInt(256));
  }

  // Derivation is CPU-bound; keep it off the UI thread.
  Future<String> _derive(String pin, List<int> salt) =>
      compute(_derivePinHashIsolate, _PinHashJob(pin, salt));

  @override
  Future<void> setPin(String pin) async {
    await Future.delayed(const Duration(milliseconds: 400));
    await _ensureLoaded();
    final salt = _saltBytes();
    _saltB64 = base64Encode(salt);
    _hashB64 = await _derive(pin, salt);
    _failedAttempts = 0;
    _lockedUntil = null;
    try {
      await _secureStorage.write(key: _hashKey, value: _hashB64);
      await _secureStorage.write(key: _saltStorageKey, value: _saltB64);
    } catch (_) {}
  }

  @override
  Future<bool> verifyPin(String pin) async {
    await Future.delayed(const Duration(milliseconds: 400));
    await _ensureLoaded();
    if (_isLocked) return false;
    if (_saltB64 == null || _hashB64 == null) return false;
    final salt = base64Decode(_saltB64!);
    final derived = await _derive(pin, salt);
    final ok = derived == _hashB64;
    if (ok) {
      _failedAttempts = 0;
      return true;
    }
    _failedAttempts++;
    if (_failedAttempts >= _maxAttempts) {
      _lockedUntil = DateTime.now().add(_lockoutDuration);
      _failedAttempts = 0;
    }
    return false;
  }

  /// Remaining lockout, or null when not locked. For UI countdowns.
  @override
  Duration? get lockRemaining {
    final until = _lockedUntil;
    if (until == null) return null;
    final remaining = until.difference(DateTime.now());
    return remaining.isNegative ? null : remaining;
  }
}

final _secureStorage = FlutterSecureStorage();

class ApiPinService implements PinService {
  ApiPinService(this._api);

  final ApiClient _api;
  DateTime? _lockedUntil;

  @override
  bool isWeak(String pin) =>
      pin.length != 6 ||
      pin.split('').toSet().length == 1 ||
      MockPinService._isSequential(pin) ||
      MockPinService._isCommon(pin);

  @override
  Future<void> setPin(String pin) async {
    await _api.post('/me/pin', data: {'pin': pin});
    _lockedUntil = null;
  }

  @override
  Future<bool> verifyPin(String pin) async {
    try {
      await _api.post('/me/pin/verify', data: {'pin': pin});
      _lockedUntil = null;
      return true;
    } on ApiException catch (e) {
      if (e.code == 'PIN_LOCKED' || e.statusCode == 429) {
        _lockedUntil = DateTime.now().add(const Duration(seconds: 30));
        return false;
      }
      if (e.code == 'INVALID_PIN' || e.statusCode == 401) {
        return false;
      }
      rethrow;
    }
  }

  @override
  Duration? get lockRemaining {
    final until = _lockedUntil;
    if (until == null) return null;
    final remaining = until.difference(DateTime.now());
    if (remaining.isNegative) {
      _lockedUntil = null;
      return null;
    }
    return remaining;
  }
}

final pinServiceProvider = Provider<PinService>((ref) {
  if (ref.watch(useBackendApiProvider)) {
    return ApiPinService(ref.watch(apiClientProvider));
  }
  return MockPinService();
});

// ---------------------------------------------------------------------------
// Biometric service
// ---------------------------------------------------------------------------

abstract class BiometricService {
  Future<bool> isAvailable();
  Future<bool> authenticate(String reason);
}

/// Mock biometric service — always reports unavailable in tests unless
/// overridden. Swap for `local_auth` in production.
class MockBiometricService implements BiometricService {
  final bool available;
  MockBiometricService({this.available = false});

  @override
  Future<bool> isAvailable() async => available;

  @override
  Future<bool> authenticate(String reason) async {
    await Future.delayed(const Duration(milliseconds: 600));
    return available;
  }
}

final biometricServiceProvider = Provider<BiometricService>(
  (ref) => MockBiometricService(),
);

// ---------------------------------------------------------------------------
// Profile service
// ---------------------------------------------------------------------------

abstract class ProfileService {
  Future<void> saveDraft(PersonalDetails details);
  Future<PersonalDetails?> loadDraft();
  Future<void> submit(PersonalDetails details);
}

class MockProfileService implements ProfileService {
  PersonalDetails? _draft;

  @override
  Future<void> saveDraft(PersonalDetails details) async {
    await Future.delayed(const Duration(milliseconds: 200));
    _draft = details;
  }

  @override
  Future<PersonalDetails?> loadDraft() async {
    await Future.delayed(const Duration(milliseconds: 150));
    return _draft;
  }

  @override
  Future<void> submit(PersonalDetails details) async {
    await Future.delayed(const Duration(milliseconds: 700));
    _draft = null;
  }
}

class ApiProfileService implements ProfileService {
  ApiProfileService(this._api);

  final ApiClient _api;
  PersonalDetails? _draft;

  @override
  Future<void> saveDraft(PersonalDetails details) async {
    _draft = details;
  }

  @override
  Future<PersonalDetails?> loadDraft() async => _draft;

  @override
  Future<void> submit(PersonalDetails details) async {
    final dob = details.dateOfBirth;
    final formattedDob = dob == null
        ? null
        : '${dob.year.toString().padLeft(4, '0')}-${dob.month.toString().padLeft(2, '0')}-${dob.day.toString().padLeft(2, '0')}';

    await _api.patch(
      '/me',
      data: {
        if (details.firstName.trim().isNotEmpty)
          'firstName': details.firstName.trim(),
        if (details.lastName.trim().isNotEmpty)
          'lastName': details.lastName.trim(),
        'dateOfBirth': ?formattedDob,
        'nationalityIso': ?details.nationalityIso,
        'countryIso': ?details.countryOfResidenceIso,
        'gender': details.gender.name,
        if (details.address.isNotEmpty)
          'address': {
            'line1': details.address['line1'] ?? '',
            if ((details.address['line2'] ?? '').isNotEmpty)
              'line2': details.address['line2'],
            'city': details.address['city'] ?? '',
            if ((details.address['region'] ?? details.address['state'] ?? '')
                .isNotEmpty)
              'region':
                  details.address['region'] ?? details.address['state'] ?? '',
            if ((details.address['postal_code'] ?? '').trim().isNotEmpty)
              'postalCode': details.address['postal_code']!.trim(),
          },
        'markDetailsCompleted': true,
      },
    );
    _draft = null;
  }
}

final profileServiceProvider = Provider<ProfileService>((ref) {
  if (ref.watch(useBackendApiProvider)) {
    return ApiProfileService(ref.watch(apiClientProvider));
  }
  return MockProfileService();
});

class _PinHashJob {
  final String pin;
  final List<int> salt;
  const _PinHashJob(this.pin, this.salt);
}

@pragma('vm:entry-point')
Future<String> _derivePinHashIsolate(_PinHashJob job) async {
  final key = await MockPinService._kdf.deriveKeyFromPassword(
    password: job.pin,
    nonce: job.salt,
  );
  final bytes = await key.extractBytes();
  return base64Encode(bytes);
}
