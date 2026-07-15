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
    });

    test('sends unauthenticated users away from protected routes', () {
      final authState = AuthState();

      expect(redirectForAuthState(authState, '/'), '/welcome');
      expect(redirectForAuthState(authState, '/otp'), '/welcome');
      expect(redirectForAuthState(authState, '/kyc'), '/welcome');
    });

    test('keeps authenticated users on OTP until OTP is verified', () {
      final authState = AuthState(isAuthenticated: true);

      expect(redirectForAuthState(authState, '/welcome'), '/otp');
      expect(redirectForAuthState(authState, '/otp'), isNull);
      expect(redirectForAuthState(authState, '/kyc'), '/otp');
    });

    test('sends OTP-verified users to KYC until approved', () {
      final authState = AuthState(isAuthenticated: true, isOtpVerified: true);

      expect(redirectForAuthState(authState, '/otp'), '/kyc');
      expect(redirectForAuthState(authState, '/kyc'), isNull);
      expect(redirectForAuthState(authState, '/'), '/kyc');
    });

    test('sends fully onboarded users away from auth and KYC routes', () {
      final authState = AuthState(
        isAuthenticated: true,
        isOtpVerified: true,
        kycStatus: KycStatus.approved,
      );

      expect(redirectForAuthState(authState, '/welcome'), '/');
      expect(redirectForAuthState(authState, '/otp'), '/');
      expect(redirectForAuthState(authState, '/kyc'), '/');
      expect(redirectForAuthState(authState, '/'), isNull);
    });
  });
}
