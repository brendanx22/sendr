import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../config/app_config.dart';

class ApiException implements Exception {
  final int? statusCode;
  final String code;
  final String message;
  final dynamic details;

  const ApiException({
    this.statusCode,
    required this.code,
    required this.message,
    this.details,
  });

  @override
  String toString() => 'ApiException($statusCode, $code): $message';
}

abstract class TokenStorage {
  Future<String?> readAccessToken();
  Future<String?> readRefreshToken();
  Future<void> saveTokens({
    required String accessToken,
    required String refreshToken,
  });
  Future<void> clear();
}

class SecureTokenStorage implements TokenStorage {
  static const _accessKey = 'sendr.api.access_token.v1';
  static const _refreshKey = 'sendr.api.refresh_token.v1';

  final FlutterSecureStorage _storage;
  String? _memAccess;
  String? _memRefresh;

  SecureTokenStorage([FlutterSecureStorage? storage])
      : _storage = storage ?? const FlutterSecureStorage();

  @override
  Future<String?> readAccessToken() async {
    if (_memAccess != null) return _memAccess;
    try {
      _memAccess = await _storage.read(key: _accessKey);
    } catch (_) {}
    return _memAccess;
  }

  @override
  Future<String?> readRefreshToken() async {
    if (_memRefresh != null) return _memRefresh;
    try {
      _memRefresh = await _storage.read(key: _refreshKey);
    } catch (_) {}
    return _memRefresh;
  }

  @override
  Future<void> saveTokens({
    required String accessToken,
    required String refreshToken,
  }) async {
    _memAccess = accessToken;
    _memRefresh = refreshToken;
    try {
      await _storage.write(key: _accessKey, value: accessToken);
      await _storage.write(key: _refreshKey, value: refreshToken);
    } catch (_) {}
  }

  @override
  Future<void> clear() async {
    _memAccess = null;
    _memRefresh = null;
    try {
      await _storage.delete(key: _accessKey);
      await _storage.delete(key: _refreshKey);
    } catch (_) {}
  }
}

/// Thin wrapper around [Dio] speaking SendR's standard `{ success, data, meta }`
/// JSON envelope with automatic single-flight JWT refresh on `401`.
class ApiClient {
  final Dio _dio;
  final TokenStorage tokenStorage;
  Future<bool>? _refreshInFlight;

  ApiClient({
    required String baseUrl,
    TokenStorage? tokenStorage,
    Dio? dio,
  })  : tokenStorage = tokenStorage ?? SecureTokenStorage(),
        _dio = dio ??
            Dio(
              BaseOptions(
                baseUrl: baseUrl,
                connectTimeout: const Duration(seconds: 10),
                receiveTimeout: const Duration(seconds: 15),
                headers: const {
                  'Content-Type': 'application/json',
                  'Accept': 'application/json',
                },
              ),
            );

  Future<dynamic> get(
    String path, {
    Map<String, dynamic>? queryParameters,
    bool authenticated = true,
  }) =>
      _request(
        'GET',
        path,
        queryParameters: queryParameters,
        authenticated: authenticated,
      );

  Future<dynamic> post(
    String path, {
    Object? data,
    Map<String, String>? headers,
    bool authenticated = true,
  }) =>
      _request(
        'POST',
        path,
        data: data,
        headers: headers,
        authenticated: authenticated,
      );

  Future<dynamic> patch(
    String path, {
    Object? data,
    bool authenticated = true,
  }) =>
      _request(
        'PATCH',
        path,
        data: data,
        authenticated: authenticated,
      );

  Future<dynamic> delete(
    String path, {
    bool authenticated = true,
  }) =>
      _request(
        'DELETE',
        path,
        authenticated: authenticated,
      );

  Future<dynamic> _request(
    String method,
    String path, {
    Object? data,
    Map<String, dynamic>? queryParameters,
    Map<String, String>? headers,
    bool authenticated = true,
    bool isRetry = false,
  }) async {
    final requestHeaders = <String, dynamic>{...?headers};
    if (authenticated) {
      final token = await tokenStorage.readAccessToken();
      if (token != null && token.isNotEmpty) {
        requestHeaders['Authorization'] = 'Bearer $token';
      }
    }

    try {
      final response = await _dio.request<dynamic>(
        path,
        data: data,
        queryParameters: queryParameters,
        options: Options(
          method: method,
          headers: requestHeaders,
        ),
      );
      return _unwrapSuccess(response.data);
    } on DioException catch (e) {
      final status = e.response?.statusCode;
      if (authenticated && !isRetry && status == 401) {
        final refreshed = await _tryRefresh();
        if (refreshed) {
          return _request(
            method,
            path,
            data: data,
            queryParameters: queryParameters,
            headers: headers,
            authenticated: authenticated,
            isRetry: true,
          );
        }
      }
      throw _mapDioException(e);
    }
  }

  dynamic _unwrapSuccess(dynamic payload) {
    if (payload is Map<String, dynamic> && payload.containsKey('success')) {
      if (payload['success'] == true) {
        return payload['data'];
      }
      final error = payload['error'];
      if (error is Map) {
        throw _buildApiException(error: error);
      }
    }
    return payload;
  }

  Future<bool> _tryRefresh() {
    final current = _refreshInFlight;
    if (current != null) return current;

    final future = _performRefresh().whenComplete(() {
      _refreshInFlight = null;
    });
    _refreshInFlight = future;
    return future;
  }

  Future<bool> _performRefresh() async {
    final refreshToken = await tokenStorage.readRefreshToken();
    if (refreshToken == null || refreshToken.isEmpty) {
      return false;
    }
    try {
      final response = await _dio.post<dynamic>(
        '/auth/refresh',
        data: {'refreshToken': refreshToken},
      );
      final data = _unwrapSuccess(response.data);
      if (data is Map) {
        final nextAccess = data['accessToken'] as String?;
        final nextRefresh = data['refreshToken'] as String?;
        if (nextAccess != null && nextRefresh != null) {
          await tokenStorage.saveTokens(
            accessToken: nextAccess,
            refreshToken: nextRefresh,
          );
          return true;
        }
      }
      await tokenStorage.clear();
      return false;
    } catch (_) {
      await tokenStorage.clear();
      return false;
    }
  }

  ApiException _mapDioException(DioException e) {
    final status = e.response?.statusCode;
    final body = e.response?.data;
    if (body is Map) {
      final err = body['error'];
      if (err is Map) {
        return _buildApiException(statusCode: status, error: err);
      }
    }
    if (e.type == DioExceptionType.connectionTimeout ||
        e.type == DioExceptionType.receiveTimeout ||
        e.type == DioExceptionType.connectionError) {
      return ApiException(
        statusCode: status,
        code: 'NETWORK_ERROR',
        message: 'Unable to reach SendR server. Check your connection.',
      );
    }
    return ApiException(
      statusCode: status,
      code: 'HTTP_ERROR',
      message: e.message ?? 'Unexpected network error',
    );
  }

  ApiException _buildApiException({
    int? statusCode,
    required Map<dynamic, dynamic> error,
  }) {
    final code = '${error['code'] ?? 'API_ERROR'}';
    final rawMessage = '${error['message'] ?? 'Request failed'}';
    final details = error['details'];
    var message = rawMessage;
    if (details is List && details.isNotEmpty) {
      final fieldErrors = <String>[];
      for (final item in details.whereType<Map>()) {
        final path = '${item['path'] ?? ''}'.trim();
        final msg = '${item['message'] ?? ''}'.trim();
        if (msg.isNotEmpty) {
          fieldErrors.add(path.isNotEmpty ? '$path: $msg' : msg);
        }
      }
      if (fieldErrors.isNotEmpty) {
        message = fieldErrors.join('; ');
      }
    }
    return ApiException(
      statusCode: statusCode,
      code: code,
      message: message,
      details: details,
    );
  }
}

final tokenStorageProvider = Provider<TokenStorage>(
  (ref) => SecureTokenStorage(),
);

final apiClientProvider = Provider<ApiClient>((ref) {
  return ApiClient(
    baseUrl: ref.watch(apiBaseUrlProvider),
    tokenStorage: ref.watch(tokenStorageProvider),
  );
});
