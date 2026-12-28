import 'dart:convert';

import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/config/app_config.dart';
import '../../core/network/api_client.dart';
import '../kyc/data/kyc_service.dart';
import '../onboarding/data/onboarding_services.dart'
    show Gender, pinServiceProvider;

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
  final bool isLocked;
  final bool hasActiveTokens;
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
    this.isLocked = false,
    this.hasActiveTokens = false,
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
    bool? isLocked,
    bool? hasActiveTokens,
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
      isLocked: isLocked ?? this.isLocked,
      hasActiveTokens: hasActiveTokens ?? this.hasActiveTokens,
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

  AuthState _stateFromUserMap(
    Map<String, dynamic> user, {
    bool? isOtpVerified,
    bool isLocked = false,
    bool? hasActiveTokens,
  }) {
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
      isLocked: isLocked,
      hasActiveTokens: hasActiveTokens ?? state.hasActiveTokens,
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

  static const _rememberedEmailKey = 'sendr.remembered_email.v1';
  static const _lastSessionKey = 'sendr.last_signed_in_session.v1';

  Future<void> _persistRememberedEmail(String email, bool remember) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (remember && email.trim().isNotEmpty) {
        await prefs.setString(_rememberedEmailKey, email.trim());
      } else if (!remember) {
        await prefs.remove(_rememberedEmailKey);
      }
    } catch (_) {}
  }

  Future<void> _persistLastSession(AuthState target) async {
    if (!target.isAuthenticated) return;
    final email = target.email?.trim() ?? '';
    if (email.isEmpty) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _lastSessionKey,
        jsonEncode({
          'email': email,
          'fullName': target.fullName,
          'gender': target.gender.name,
          'pinConfigured': target.pinConfigured,
          'biometricCompleted': target.biometricCompleted,
          'detailsCompleted': target.detailsCompleted,
          'kycStatus': target.kycStatus.name,
        }),
      );
    } catch (_) {}
  }

  Future<Map<String, dynamic>?> _readLastSession() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_lastSessionKey);
      if (raw == null || raw.isEmpty) return null;
      final decoded = jsonDecode(raw);
      return decoded is Map<String, dynamic> ? decoded : null;
    } catch (_) {
      return null;
    }
  }

  Future<void> _clearLastSession() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_lastSessionKey);
    } catch (_) {}
  }

  Gender _parseGender(String? name) {
    return Gender.values.firstWhere(
      (g) => g.name == (name ?? '').toLowerCase(),
      orElse: () => Gender.other,
    );
  }

  KycStatus _parseLocalKycStatus(String? name) {
    return KycStatus.values.firstWhere(
      (k) => k.name == name,
      orElse: () => KycStatus.notStarted,
    );
  }

  Future<String?> loadRememberedEmail() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getString(_rememberedEmailKey);
    } catch (_) {
      return null;
    }
  }

  /// Restores the last signed-in session on app startup.
  ///
  /// Returning users who have configured a 6-digit PIN land on the PIN lock
  /// screen (`/unlock-pin`) instead of being dropped back to `/welcome`.
  Future<void> restoreSession() async {
    final hint = await _readLastSession();
    final hintEmail = '${hint?['email'] ?? ''}'.trim();
    final hintPinConfigured = hint?['pinConfigured'] == true;

    if (_useBackend) {
      final access = await _api.tokenStorage.readAccessToken();
      final refresh = await _api.tokenStorage.readRefreshToken();
      if ((access != null && access.isNotEmpty) ||
          (refresh != null && refresh.isNotEmpty)) {
        try {
          final user = await _api.get('/me') as Map<String, dynamic>;
          final pinConfigured = user['pinConfigured'] == true;
          final restored = _stateFromUserMap(
            user,
            isOtpVerified: true,
            isLocked: pinConfigured,
            hasActiveTokens: true,
          );
          state = restored;
          await _persistLastSession(restored);
          return;
        } on ApiException catch (e) {
          if (e.statusCode == 401) {
            await _api.tokenStorage.clear();
          } else if (hintEmail.isNotEmpty && hintPinConfigured) {
            // Preserve quick-PIN lock on transient offline launch while keeping tokens.
            state = AuthState(
              isAuthenticated: true,
              isLocked: true,
              hasActiveTokens: true,
              isOtpVerified: true,
              pinConfigured: true,
              biometricCompleted: hint?['biometricCompleted'] == true,
              detailsCompleted: hint?['detailsCompleted'] == true,
              kycStatus: _parseLocalKycStatus(hint?['kycStatus'] as String?),
              email: hintEmail,
              fullName: hint?['fullName'] as String?,
              gender: _parseGender(hint?['gender'] as String?),
            );
            return;
          }
        } catch (_) {
          if (hintEmail.isNotEmpty && hintPinConfigured) {
            state = AuthState(
              isAuthenticated: true,
              isLocked: true,
              hasActiveTokens: true,
              isOtpVerified: true,
              pinConfigured: true,
              biometricCompleted: hint?['biometricCompleted'] == true,
              detailsCompleted: hint?['detailsCompleted'] == true,
              kycStatus: _parseLocalKycStatus(hint?['kycStatus'] as String?),
              email: hintEmail,
              fullName: hint?['fullName'] as String?,
              gender: _parseGender(hint?['gender'] as String?),
            );
            return;
          }
        }
      }

      // Session tokens expired or missing, but user stayed signed in with a PIN:
      // prompt for their 6-digit PIN so `/auth/login-pin` can issue fresh tokens.
      if (hintEmail.isNotEmpty && hintPinConfigured) {
        state = AuthState(
          isAuthenticated: true,
          isLocked: true,
          hasActiveTokens: false,
          isOtpVerified: true,
          pinConfigured: true,
          biometricCompleted: hint?['biometricCompleted'] == true,
          detailsCompleted: hint?['detailsCompleted'] == true,
          kycStatus: _parseLocalKycStatus(hint?['kycStatus'] as String?),
          email: hintEmail,
          fullName: hint?['fullName'] as String?,
          gender: _parseGender(hint?['gender'] as String?),
        );
      }
      return;
    }

    if (hintEmail.isNotEmpty && hintPinConfigured) {
      state = AuthState(
        isAuthenticated: true,
        isLocked: true,
        isOtpVerified: true,
        pinConfigured: true,
        biometricCompleted: hint?['biometricCompleted'] == true,
        detailsCompleted: hint?['detailsCompleted'] == true,
        kycStatus: _parseLocalKycStatus(hint?['kycStatus'] as String?),
        email: hintEmail,
        fullName: hint?['fullName'] as String?,
        gender: _parseGender(hint?['gender'] as String?),
      );
    }
  }

  /// Verifies the user's 6-digit PIN from the app-launch lock screen.
  Future<bool> unlockWithPin(String pin) async {
    final trimmedPin = pin.trim();
    if (_useBackend) {
      if (state.hasActiveTokens) {
        try {
          await _api.post('/me/pin/verify', data: {'pin': trimmedPin});
          var unlocked = state.copyWith(isLocked: false);
          try {
            final user = await _api.get('/me') as Map<String, dynamic>;
            unlocked = _stateFromUserMap(
              user,
              isOtpVerified: true,
              isLocked: false,
              hasActiveTokens: true,
            );
          } catch (_) {}
          state = unlocked;
          await _persistLastSession(unlocked);
          return true;
        } on ApiException catch (e) {
          if (e.code == 'INVALID_PIN') {
            return false;
          }
          if (e.code == 'PIN_LOCKED' || e.statusCode == 429) {
            rethrow;
          }
          // Token expired between restore and unlock — fall through to login-pin.
          if (e.statusCode != 401) rethrow;
        }
      }

      final email = state.email?.trim() ?? '';
      if (email.isEmpty) {
        throw const ApiException(
          statusCode: 401,
          code: 'SESSION_EXPIRED',
          message: 'Please sign in again with your email and password.',
        );
      }

      try {
        await loginWithPin(email, trimmedPin, rememberMe: true);
        return true;
      } on ApiException catch (e) {
        if (e.code == 'INVALID_CREDENTIALS' || e.statusCode == 401) {
          return false;
        }
        rethrow;
      }
    }

    final ok = await ref.read(pinServiceProvider).verifyPin(trimmedPin);
    if (ok) {
      state = state.copyWith(isLocked: false);
    }
    return ok;
  }

  Future<void> login(
    String email,
    String password, {
    bool rememberMe = true,
  }) async {
    await _persistRememberedEmail(email, rememberMe);
    if (_useBackend) {
      final data =
          await _api.post(
                '/auth/login',
                authenticated: false,
                data: {'email': email.trim(), 'password': password},
              )
              as Map<String, dynamic>;

      await _api.tokenStorage.saveTokens(
        accessToken: data['accessToken'] as String,
        refreshToken: data['refreshToken'] as String,
      );
      final user = data['user'] as Map<String, dynamic>;
      state = _stateFromUserMap(
        user,
        isOtpVerified: true,
        isLocked: false,
        hasActiveTokens: true,
      );
      await _persistLastSession(state);
      return;
    }

    // Mock login — returning users need to verify OTP for security,
    // but they have already completed KYC.
    await Future.delayed(const Duration(milliseconds: 500));
    state = state.copyWith(
      isAuthenticated: true,
      isLocked: false,
      isOtpVerified: false,
      kycStatus: KycStatus.approved,
      pinConfigured: true,
      biometricCompleted: true,
      detailsCompleted: true,
      email: email,
      phone: state.phone,
    );
    await _persistLastSession(state);
  }

  Future<void> loginWithPin(
    String email,
    String pin, {
    bool rememberMe = true,
  }) async {
    await _persistRememberedEmail(email, rememberMe);
    if (_useBackend) {
      final data =
          await _api.post(
                '/auth/login-pin',
                authenticated: false,
                data: {'email': email.trim(), 'pin': pin.trim()},
              )
              as Map<String, dynamic>;

      await _api.tokenStorage.saveTokens(
        accessToken: data['accessToken'] as String,
        refreshToken: data['refreshToken'] as String,
      );
      final user = data['user'] as Map<String, dynamic>;
      state = _stateFromUserMap(
        user,
        isOtpVerified: true,
        isLocked: false,
        hasActiveTokens: true,
      );
      await _persistLastSession(state);
      return;
    }

    final ok = await ref.read(pinServiceProvider).verifyPin(pin.trim());
    if (!ok) {
      throw const ApiException(
        statusCode: 401,
        code: 'INVALID_CREDENTIALS',
        message: 'Invalid PIN. Make sure you have created a 6-digit PIN first.',
      );
    }
    state = state.copyWith(
      isAuthenticated: true,
      isLocked: false,
      isOtpVerified: true,
      kycStatus: KycStatus.approved,
      pinConfigured: true,
      biometricCompleted: true,
      detailsCompleted: true,
      email: email.trim(),
    );
    await _persistLastSession(state);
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
      final data =
          await _api.post(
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
              )
              as Map<String, dynamic>;

      await _persistRememberedEmail(email, true);

      await _api.tokenStorage.saveTokens(
        accessToken: data['accessToken'] as String,
        refreshToken: data['refreshToken'] as String,
      );
      final user = data['user'] as Map<String, dynamic>;
      state = _stateFromUserMap(
        user,
        isOtpVerified: true,
        isLocked: false,
        hasActiveTokens: true,
      );
      await _persistLastSession(state);
      return;
    }

    // Mock signup - set authenticated but OTP not verified yet
    await Future.delayed(const Duration(milliseconds: 500));
    state = state.copyWith(
      isAuthenticated: true,
      isLocked: false,
      kycStatus: KycStatus.notStarted,
      isOtpVerified: false,
      pinConfigured: false,
      biometricCompleted: false,
      detailsCompleted: false,
      email: email,
      phone: phone,
      fullName: name,
    );
    await _persistLastSession(state);
  }

  Future<void> refreshMe() async {
    if (!_useBackend) return;
    final user = await _api.get('/me') as Map<String, dynamic>;
    state = _stateFromUserMap(
      user,
      isOtpVerified: state.isOtpVerified,
      isLocked: state.isLocked,
    );
    await _persistLastSession(state);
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

  Future<bool> resendEmailVerification() async {
    if (!_useBackend) return false;
    final res =
        await _api.post('/auth/resend-verification', data: {})
            as Map<String, dynamic>?;
    return res?['alreadyVerified'] == true;
  }

  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    if (!_useBackend) return;
    await _api.post(
      '/me/change-password',
      data: {'currentPassword': currentPassword, 'newPassword': newPassword},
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
    state = state.copyWith(pinConfigured: true, isLocked: false);
    _persistLastSession(state);
  }

  void completeBiometric() {
    state = state.copyWith(biometricCompleted: true);
    _persistLastSession(state);
  }

  void completeDetails() {
    state = state.copyWith(detailsCompleted: true);
    _persistLastSession(state);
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
      final parts = (fullName ?? state.fullName ?? '').trim().split(
        RegExp(r'\s+'),
      );
      final payload = <String, dynamic>{
        if (parts.isNotEmpty && parts.first.isNotEmpty)
          'firstName': parts.first,
        if (parts.length > 1) 'lastName': parts.sublist(1).join(' '),
        if (phone != null && phone.trim().isNotEmpty) 'phone': phone.trim(),
      };
      if (payload.isNotEmpty) {
        final user =
            await _api.patch('/me', data: payload) as Map<String, dynamic>;
        state = _stateFromUserMap(
          user,
          isOtpVerified: state.isOtpVerified,
          isLocked: state.isLocked,
        );
        await _persistLastSession(state);
        return;
      }
    }
    state = state.copyWith(fullName: fullName, email: email, phone: phone);
  }

  Future<void> logout() async {
    if (_useBackend) {
      try {
        await _api.post('/auth/logout', data: {});
      } catch (_) {}
      await _api.tokenStorage.clear();
    }
    await _clearLastSession();
    state = AuthState();
  }
}
