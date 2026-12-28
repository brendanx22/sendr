import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Runtime configuration for switching between standalone demo mocks and the
/// local/staging SendR Node.js + PostgreSQL backend.
abstract final class AppConfig {
  /// Enable backend API integration with:
  /// `flutter run --dart-define=USE_BACKEND_API=true`
  static const bool useBackendApi = bool.fromEnvironment(
    'USE_BACKEND_API',
    defaultValue: false,
  );

  /// Override with `--dart-define=API_BASE_URL=http://192.168.1.10:4000/api/v1`
  static const String _configuredBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: '',
  );

  /// Pre-launch safety indicator: SendR operates strictly in test/simulation
  /// mode until legal, regulatory, and partner approvals are complete.
  static const bool simulationMode = true;

  static String get apiBaseUrl {
    if (_configuredBaseUrl.isNotEmpty) {
      return _configuredBaseUrl;
    }
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      // Android emulator host loopback
      return 'http://10.0.2.2:4000/api/v1';
    }
    return 'http://localhost:4000/api/v1';
  }
}

final useBackendApiProvider = Provider<bool>((ref) => AppConfig.useBackendApi);

final apiBaseUrlProvider = Provider<String>((ref) => AppConfig.apiBaseUrl);
