import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'auth_service.g.dart';

enum KycStatus { none, pending, approved, rejected }

class AuthState {
  final bool isAuthenticated;
  final KycStatus kycStatus;
  final bool isOtpVerified;
  final String? email;
  final String? phone;
  final String? fullName;

  AuthState({
    this.isAuthenticated = false,
    this.kycStatus = KycStatus.none,
    this.isOtpVerified = false,
    this.email,
    this.phone,
    this.fullName,
  });

  AuthState copyWith({
    bool? isAuthenticated,
    KycStatus? kycStatus,
    bool? isOtpVerified,
    String? email,
    String? phone,
    String? fullName,
  }) {
    return AuthState(
      isAuthenticated: isAuthenticated ?? this.isAuthenticated,
      kycStatus: kycStatus ?? this.kycStatus,
      isOtpVerified: isOtpVerified ?? this.isOtpVerified,
      email: email ?? this.email,
      phone: phone ?? this.phone,
      fullName: fullName ?? this.fullName,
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
      kycStatus: KycStatus.none,
      isOtpVerified: false,
      email: email, // Store email for OTP verification display
      phone: phone,
      fullName: name,
    );
  }

  Future<void> verifyOtp(String otp) async {
    // Mock OTP verification
    await Future.delayed(const Duration(milliseconds: 500));
    state = state.copyWith(isOtpVerified: true);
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
