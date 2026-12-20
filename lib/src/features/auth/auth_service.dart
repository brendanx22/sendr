import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../kyc/data/kyc_service.dart';
import '../onboarding/data/onboarding_services.dart' show Gender;

// Single source of truth for KYC status lives in the KYC data layer;
// re-exported here so existing auth imports keep working.
export '../kyc/data/kyc_service.dart' show KycStatus;

part 'auth_service.g.dart';

class AuthState {
  final bool isAuthenticated;
  final KycStatus kycStatus;
  final bool isOtpVerified;
  final bool pinConfigured;
  final bool biometricCompleted;
  final bool detailsCompleted;
  final String? email;
  final String? phone;
  final String? fullName;
  final Gender gender;

  AuthState({
    this.isAuthenticated = false,
    this.kycStatus = KycStatus.notStarted,
    this.isOtpVerified = false,
    this.pinConfigured = false,
    this.biometricCompleted = false,
    this.detailsCompleted = false,
    this.email,
    this.phone,
    this.fullName,
    this.gender = Gender.other,
  });

  AuthState copyWith({
    bool? isAuthenticated,
    KycStatus? kycStatus,
    bool? isOtpVerified,
    bool? pinConfigured,
    bool? biometricCompleted,
    bool? detailsCompleted,
    String? email,
    String? phone,
    String? fullName,
    Gender? gender,
  }) {
    return AuthState(
      isAuthenticated: isAuthenticated ?? this.isAuthenticated,
      kycStatus: kycStatus ?? this.kycStatus,
      isOtpVerified: isOtpVerified ?? this.isOtpVerified,
      pinConfigured: pinConfigured ?? this.pinConfigured,
      biometricCompleted: biometricCompleted ?? this.biometricCompleted,
      detailsCompleted: detailsCompleted ?? this.detailsCompleted,
      email: email ?? this.email,
      phone: phone ?? this.phone,
      fullName: fullName ?? this.fullName,
      gender: gender ?? this.gender,
    );
  }
}

@riverpod
class AuthService extends _$AuthService {
  @override
  AuthState build() => AuthState();

  Future<void> login(String email, String password) async {
    // Mock login — returning users need to verify OTP for security,
    // but they have already completed KYC. In a real app, KYC status
    // would come from the server response.
    await Future.delayed(const Duration(milliseconds: 500));
    state = state.copyWith(
      isAuthenticated: true,
      isOtpVerified: false, // Require OTP verification for security
      kycStatus: KycStatus.approved, // Returning user already completed KYC
      pinConfigured: true,
      biometricCompleted: true,
      detailsCompleted: true,
      email: email, // Store email for OTP verification display
      phone: state.phone,
    );
  }

  Future<void> signup(
    String name,
    String email,
    String phone,
    String password,
  ) async {
    // Mock signup - set authenticated but OTP not verified yet
    // Simulate network delay
    await Future.delayed(const Duration(milliseconds: 500));
    state = state.copyWith(
      isAuthenticated: true,
      kycStatus: KycStatus.notStarted,
      isOtpVerified: false,
      pinConfigured: false,
      biometricCompleted: false,
      detailsCompleted: false,
      email: email, // Store email for OTP verification display
      phone: phone,
      fullName: name,
    );
  }

  Future<void> verifyOtp(String otp) async {
    // Mock OTP verification — '000000' simulates an invalid code so the
    // error state can be exercised in the demo.
    await Future.delayed(const Duration(milliseconds: 500));
    if (otp == '000000') {
      throw StateError('Invalid verification code');
    }
    state = state.copyWith(isOtpVerified: true);
  }

  void markOtpVerified() {
    state = state.copyWith(isOtpVerified: true);
  }

  void markPinConfigured() {
    state = state.copyWith(pinConfigured: true);
  }

  void completeBiometric() {
    state = state.copyWith(biometricCompleted: true);
  }

  void completeDetails() {
    state = state.copyWith(detailsCompleted: true);
  }

  void setGender(Gender gender) {
    state = state.copyWith(gender: gender);
  }

  void setKycStatus(KycStatus status) {
    state = state.copyWith(kycStatus: status);
  }

  Future<void> restartKyc() async {
    await Future.delayed(const Duration(milliseconds: 200));
    state = state.copyWith(kycStatus: KycStatus.notStarted);
  }

  Future<void> rejectDemoKyc() async {
    await Future.delayed(const Duration(milliseconds: 600));
    state = state.copyWith(kycStatus: KycStatus.rejected);
  }

  Future<void> startKyc() async {
    await Future.delayed(const Duration(milliseconds: 300));
    state = state.copyWith(kycStatus: KycStatus.pending);
  }

  Future<void> approveDemoKyc() async {
    await Future.delayed(const Duration(milliseconds: 500));
    state = state.copyWith(kycStatus: KycStatus.approved);
  }

  void stepBackToOtp() {
    state = state.copyWith(isOtpVerified: false);
  }

  void updateProfile({
    String? fullName,
    String? email,
    String? phone,
  }) {
    state = state.copyWith(
      fullName: fullName,
      email: email,
      phone: phone,
    );
  }

  void logout() {
    state = AuthState();
  }
}
