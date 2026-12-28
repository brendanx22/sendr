import 'package:flutter_test/flutter_test.dart';
import 'package:sendr/src/core/routing.dart';
import 'package:sendr/src/features/auth/auth_service.dart';

void main() {
  group('redirectForAuthState', () {
    test('keeps unauthenticated users on public auth routes', () {
      final authState = AuthState();

      expect(redirectForAuthState(authState, '/welcome'), isNull);
      expect(redirectForAuthState(authState, '/signup'), isNull);
      expect(redirectForAuthState(authState, '/login'), isNull);
      expect(redirectForAuthState(authState, '/forgot-password'), isNull);
    });

    test('sends unauthenticated users away from protected routes', () {
      final authState = AuthState();

      expect(redirectForAuthState(authState, '/'), '/welcome');
      expect(redirectForAuthState(authState, '/otp'), '/welcome');
      expect(redirectForAuthState(authState, '/kyc'), '/welcome');
    });

    test('keeps pre-OTP users on OTP or country selection', () {
      final authState = AuthState(isAuthenticated: true);

      expect(redirectForAuthState(authState, '/welcome'), '/otp');
      expect(redirectForAuthState(authState, '/otp'), isNull);
      expect(redirectForAuthState(authState, '/onboarding/country'), isNull);
      expect(redirectForAuthState(authState, '/kyc'), '/otp');
    });

    test('sends OTP-verified users to create PIN first', () {
      final authState = AuthState(isAuthenticated: true, isOtpVerified: true);

      expect(redirectForAuthState(authState, '/otp'), '/create-pin');
      expect(redirectForAuthState(authState, '/create-pin'), isNull);
      expect(redirectForAuthState(authState, '/onboarding/pin'), isNull);
      expect(redirectForAuthState(authState, '/kyc'), '/create-pin');
      expect(
        redirectForAuthState(authState, '/onboarding/biometric'),
        '/create-pin',
      );
    });

    test('sends PIN users to biometric opt-in next', () {
      final authState = AuthState(
        isAuthenticated: true,
        isOtpVerified: true,
        pinConfigured: true,
      );

      expect(redirectForAuthState(authState, '/kyc'), '/onboarding/biometric');
      expect(
        redirectForAuthState(authState, '/onboarding/biometric'),
        isNull,
      );
      expect(
        redirectForAuthState(authState, '/onboarding/details/identity'),
        '/onboarding/biometric',
      );
    });

    test('sends biometric users to personal details steps', () {
      final authState = AuthState(
        isAuthenticated: true,
        isOtpVerified: true,
        pinConfigured: true,
        biometricCompleted: true,
      );

      expect(
        redirectForAuthState(authState, '/kyc/document'),
        '/onboarding/details/identity',
      );
      expect(
        redirectForAuthState(authState, '/onboarding/details/identity'),
        isNull,
      );
      expect(
        redirectForAuthState(authState, '/onboarding/details/address'),
        isNull,
      );
      expect(
        redirectForAuthState(authState, '/onboarding/details/confirm'),
        isNull,
      );
    });

    test('sends details-complete users into the KYC flow', () {
      final authState = AuthState(
        isAuthenticated: true,
        isOtpVerified: true,
        pinConfigured: true,
        biometricCompleted: true,
        detailsCompleted: true,
      );

      expect(redirectForAuthState(authState, '/'), '/kyc/document');
      expect(redirectForAuthState(authState, '/kyc/document'), isNull);
      expect(redirectForAuthState(authState, '/kyc/capture/front'), isNull);
      expect(redirectForAuthState(authState, '/kyc/selfie'), isNull);
      expect(redirectForAuthState(authState, '/kyc/review'), isNull);
      expect(redirectForAuthState(authState, '/kyc/uploading'), isNull);
      expect(redirectForAuthState(authState, '/kyc/pending'), isNull);
      expect(redirectForAuthState(authState, '/kyc/result'), isNull);
    });

    test('keeps pending verification on status/pending/result screens', () {
      final authState = AuthState(
        isAuthenticated: true,
        isOtpVerified: true,
        pinConfigured: true,
        biometricCompleted: true,
        detailsCompleted: true,
        kycStatus: KycStatus.pending,
      );

      expect(redirectForAuthState(authState, '/kyc-status'), isNull);
      expect(redirectForAuthState(authState, '/kyc/pending'), isNull);
      expect(redirectForAuthState(authState, '/kyc/result'), isNull);
      expect(redirectForAuthState(authState, '/'), isNull);
      // Pending users can explore the app tabs; sending stays gated by KYC
      // status downstream in the transfer flow.
      expect(redirectForAuthState(authState, '/send'), isNull);
      expect(redirectForAuthState(authState, '/history'), isNull);
      expect(redirectForAuthState(authState, '/recipients'), isNull);
      expect(redirectForAuthState(authState, '/profile'), isNull);
      expect(redirectForAuthState(authState, '/kyc/document'), '/kyc-status');
    });

    test('lets rejected users retry KYC or stay on status', () {
      final authState = AuthState(
        isAuthenticated: true,
        isOtpVerified: true,
        pinConfigured: true,
        biometricCompleted: true,
        detailsCompleted: true,
        kycStatus: KycStatus.rejected,
      );

      expect(redirectForAuthState(authState, '/kyc-status'), isNull);
      expect(redirectForAuthState(authState, '/kyc/document'), isNull);
      expect(redirectForAuthState(authState, '/kyc/result'), isNull);
      expect(redirectForAuthState(authState, '/'), '/kyc-status');
    });

    test('sends fully onboarded users away from auth and KYC routes', () {
      final authState = AuthState(
        isAuthenticated: true,
        isOtpVerified: true,
        pinConfigured: true,
        biometricCompleted: true,
        detailsCompleted: true,
        kycStatus: KycStatus.approved,
      );

      expect(redirectForAuthState(authState, '/welcome'), '/');
      expect(redirectForAuthState(authState, '/otp'), '/');
      expect(redirectForAuthState(authState, '/kyc/document'), '/');
      expect(redirectForAuthState(authState, '/unlock-pin'), '/');
      expect(redirectForAuthState(authState, '/'), isNull);
    });

    test('locks returning PIN-configured sessions on /unlock-pin', () {
      final lockedState = AuthState(
        isAuthenticated: true,
        isLocked: true,
        isOtpVerified: true,
        pinConfigured: true,
        biometricCompleted: true,
        detailsCompleted: true,
        kycStatus: KycStatus.approved,
      );

      expect(redirectForAuthState(lockedState, '/'), '/unlock-pin');
      expect(redirectForAuthState(lockedState, '/welcome'), '/unlock-pin');
      expect(redirectForAuthState(lockedState, '/send'), '/unlock-pin');
      expect(redirectForAuthState(lockedState, '/unlock-pin'), isNull);
    });
  });
}
