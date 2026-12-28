import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../core/config/app_config.dart';
import '../../core/network/api_client.dart';
import '../kyc/data/kyc_service.dart';
import '../onboarding/data/onboarding_services.dart' show Gender;

// Single source of truth for KYC status lives in the KYC data layer;
// re-exported here so existing auth imports keep working.
export '../kyc/data/kyc_service.dart' show KycStatus;

part 'auth_service.g.dart';

KycStatus parseBackendKycStatus(String? raw) {
  return switch (raw?.toUpperCase()) {
    'PENDING' => KycStatus.pending,
    'APPROVED' => KycStatus.approved,
    'REJECTED' => KycStatus.rejected,
    'REQUIRES_REVIEW' || 'EXPIRED' => KycStatus.needsMoreInfo,
    _ => KycStatus.notStarted,
  };
}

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

  bool get _useBackend => ref.read(useBackendApiProvider);
  ApiClient get _api => ref.read(apiClientProvider);

  AuthState _stateFromUserMap(Map<String, dynamic> user, {bool? isOtpVerified}) {
    final first = '${user['firstName'] ?? ''}'.trim();
    final last = '${user['lastName'] ?? ''}'.trim();
    final combinedName = [first, last].where((s) => s.isNotEmpty).join(' ');
    final genderStr = '${user['gender'] ?? 'other'}'.toLowerCase();
    final gender = Gender.values.firstWhere(
      (g) => g.name == genderStr,
      orElse: () => Gender.other,
    );
    final pinConfigured = user['pinConfigured'] == true;
    final detailsCompleted = user['detailsCompleted'] == true;

    return AuthState(
      isAuthenticated: true,
      kycStatus: parseBackendKycStatus(user['kycStatus'] as String?),
      isOtpVerified: isOtpVerified ?? true,
      pinConfigured: pinConfigured,
      // Skip separate biometric gate if PIN/details are already set on server.
      biometricCompleted: pinConfigured && detailsCompleted,
      detailsCompleted: detailsCompleted,
      email: user['email'] as String?,
      phone: user['phone'] as String?,
      fullName: combinedName.isNotEmpty ? combinedName : state.fullName,
      gender: gender,
    );
  }

  Future<void> login(String email, String password) async {
    if (_useBackend) {
      final data = await _api.post(
        '/auth/login',
        authenticated: false,
        data: {'email': email.trim(), 'password': password},
      ) as Map<String, dynamic>;

      await _api.tokenStorage.saveTokens(
        accessToken: data['accessToken'] as String,
        refreshToken: data['refreshToken'] as String,
      );
      final user = data['user'] as Map<String, dynamic>;
      state = _stateFromUserMap(user, isOtpVerified: true);
      return;
    }

    // Mock login — returning users need to verify OTP for security,
    // but they have already completed KYC.
    await Future.delayed(const Duration(milliseconds: 500));
    state = state.copyWith(
      isAuthenticated: true,
      isOtpVerified: false,
      kycStatus: KycStatus.approved,
      pinConfigured: true,
      biometricCompleted: true,
      detailsCompleted: true,
      email: email,
      phone: state.phone,
    );
  }

  Future<void> signup(
    String name,
    String email,
    String phone,
    String password, {
    String countryIso = 'GB',
  }) async {
    if (_useBackend) {
      final parts = name.trim().split(RegExp(r'\s+'));
      final firstName = parts.isNotEmpty && parts.first.isNotEmpty
          ? parts.first
          : 'Customer';
      final lastName = parts.length > 1
          ? parts.sublist(1).join(' ')
          : firstName;

      final cleanedPhone = phone.replaceAll(RegExp(r'[\s\-().]'), '');
      final data = await _api.post(
        '/auth/register',
        authenticated: false,
        data: {
          'firstName': firstName,
          'lastName': lastName,
          'email': email.trim(),
          if (cleanedPhone.isNotEmpty) 'phone': cleanedPhone,
          'password': password,
          'countryIso': countryIso.toUpperCase(),
          'acceptTerms': true,
          'acknowledgeSimulation': true,
        },
      ) as Map<String, dynamic>;

      await _api.tokenStorage.saveTokens(
        accessToken: data['accessToken'] as String,
        refreshToken: data['refreshToken'] as String,
      );
      final user = data['user'] as Map<String, dynamic>;
      state = _stateFromUserMap(user, isOtpVerified: true);
      return;
    }

    // Mock signup - set authenticated but OTP not verified yet
    await Future.delayed(const Duration(milliseconds: 500));
    state = state.copyWith(
      isAuthenticated: true,
      kycStatus: KycStatus.notStarted,
      isOtpVerified: false,
      pinConfigured: false,
      biometricCompleted: false,
      detailsCompleted: false,
      email: email,
      phone: phone,
      fullName: name,
    );
  }

  Future<void> refreshMe() async {
    if (!_useBackend) return;
    final user = await _api.get('/me') as Map<String, dynamic>;
    state = _stateFromUserMap(user, isOtpVerified: state.isOtpVerified);
  }

  Future<void> requestPasswordReset(String email) async {
    if (!_useBackend) return;
    await _api.post(
      '/auth/forgot-password',
      authenticated: false,
      data: {'email': email.trim()},
    );
  }

  Future<void> confirmPasswordReset({
    required String token,
    required String newPassword,
  }) async {
    if (!_useBackend) return;
    await _api.post(
      '/auth/reset-password',
      authenticated: false,
      data: {'token': token.trim(), 'newPassword': newPassword},
    );
  }

  Future<void> verifyEmailToken(String token) async {
    if (!_useBackend) return;
    await _api.post(
      '/auth/verify-email',
      authenticated: false,
      data: {'token': token.trim()},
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

  Future<void> updateProfile({
    String? fullName,
    String? email,
    String? phone,
  }) async {
    if (_useBackend) {
      final parts = (fullName ?? state.fullName ?? '').trim().split(RegExp(r'\s+'));
      final payload = <String, dynamic>{
        if (parts.isNotEmpty && parts.first.isNotEmpty) 'firstName': parts.first,
        if (parts.length > 1) 'lastName': parts.sublist(1).join(' '),
        if (phone != null && phone.trim().isNotEmpty) 'phone': phone.trim(),
      };
      if (payload.isNotEmpty) {
        final user = await _api.patch('/me', data: payload) as Map<String, dynamic>;
        state = _stateFromUserMap(user, isOtpVerified: state.isOtpVerified);
        return;
      }
    }
    state = state.copyWith(
      fullName: fullName,
      email: email,
      phone: phone,
    );
  }

  Future<void> logout() async {
    if (_useBackend) {
      try {
        await _api.post('/auth/logout', data: {});
      } catch (_) {}
      await _api.tokenStorage.clear();
    }
    state = AuthState();
  }
}
