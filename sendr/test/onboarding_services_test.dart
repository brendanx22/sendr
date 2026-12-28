import 'package:flutter_test/flutter_test.dart';
import 'package:sendr/src/features/onboarding/data/onboarding_services.dart';

void main() {
  group('MockAuthService', () {
    late MockAuthService auth;
    const phone = '+447700900123';

    setUp(() => auth = MockAuthService());

    test('accepts the correct code 123456', () async {
      await auth.sendOtp(phone);
      await expectLater(auth.verifyOtp(phone, '123456'), completes);
    });

    test('rejects a wrong code with attempts remaining', () async {
      await auth.sendOtp(phone);
      await expectLater(
        auth.verifyOtp(phone, '000000'),
        throwsA(isA<OtpInvalid>()),
      );
    });

    test('locks after 5 wrong attempts', () async {
      await auth.sendOtp(phone);
      for (var i = 0; i < 4; i++) {
        await expectLater(
          auth.verifyOtp(phone, '111111'),
          throwsA(isA<OtpInvalid>()),
        );
      }
      // 5th wrong attempt triggers the lockout.
      await expectLater(
        auth.verifyOtp(phone, '111111'),
        throwsA(isA<OtpLocked>()),
      );
      // Even the correct code is rejected while locked.
      await expectLater(
        auth.verifyOtp(phone, '123456'),
        throwsA(isA<OtpLocked>()),
      );
    });

    test('enforces resend cooldown', () async {
      await auth.sendOtp(phone);
      await expectLater(
        auth.resendOtp(phone),
        throwsA(isA<OtpLocked>()),
      );
    });

    test('resend fails without a session cooldown exception type check',
        () async {
      // A fresh service has no session; resend creates one then hits cooldown.
      await expectLater(
        auth.resendOtp('+447000000000'),
        throwsA(isA<OtpLocked>()),
      );
    });
  });

  group('MockPinService', () {
    test('weak PIN detection matches Validators rules', () {
      final pin = MockPinService();
      expect(pin.isWeak('000000'), isTrue);
      expect(pin.isWeak('123456'), isTrue);
      expect(pin.isWeak('482913'), isFalse);
    });

    test('stores hash and verifies correct PIN only', () async {
      final pin = MockPinService();
      await pin.setPin('482913');
      expect(await pin.verifyPin('482913'), isTrue);
      expect(await pin.verifyPin('482914'), isFalse);
    });

    test('locks after 5 failed attempts', () async {
      final pin = MockPinService();
      await pin.setPin('482913');
      for (var i = 0; i < 5; i++) {
        expect(await pin.verifyPin('000000'), isFalse);
      }
      expect(pin.lockRemaining, isNotNull);
      // Correct PIN is also rejected while locked.
      expect(await pin.verifyPin('482913'), isFalse);
    });
  });
}
