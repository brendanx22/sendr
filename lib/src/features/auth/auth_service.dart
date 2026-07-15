import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'auth_service.g.dart';

enum KycStatus { none, pending, approved, rejected }

class AuthState {
  final bool isAuthenticated;
  final KycStatus kycStatus;
  final bool isOtpVerified;

  AuthState({
    this.isAuthenticated = false,
    this.kycStatus = KycStatus.none,
    this.isOtpVerified = false,
  });

  AuthState copyWith({
    bool? isAuthenticated,
    KycStatus? kycStatus,
    bool? isOtpVerified,
  }) {
    return AuthState(
      isAuthenticated: isAuthenticated ?? this.isAuthenticated,
      kycStatus: kycStatus ?? this.kycStatus,
      isOtpVerified: isOtpVerified ?? this.isOtpVerified,
    );
  }
}

@riverpod
class AuthService extends _$AuthService {
  @override
  AuthState build() => AuthState();

  Future<void> login(String email, String password) async {
    // Mock login
    state = state.copyWith(isAuthenticated: true);
  }

  Future<void> signup(String name, String email, String phone, String password) async {
    // Mock signup - set authenticated but OTP not verified yet
    state = state.copyWith(isAuthenticated: true, kycStatus: KycStatus.none, isOtpVerified: false);
  }

  Future<void> verifyOtp(String otp) async {
    // Mock OTP verification
    state = state.copyWith(isOtpVerified: true);
  }

  Future<void> startKyc() async {
    state = state.copyWith(kycStatus: KycStatus.pending);
    // Simulate KYC process
    await Future.delayed(const Duration(seconds: 2));
    state = state.copyWith(kycStatus: KycStatus.approved);
  }

  void logout() {
    state = AuthState();
  }
}
