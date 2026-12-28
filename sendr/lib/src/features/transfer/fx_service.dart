import 'dart:async';
import 'dart:math';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'fx_service.g.dart';

class FxRate {
  /// NGN per USD — kept for callers that only need the naira leg.
  final double rate;

  /// Live rates for every supported currency, units per 1 USD.
  /// Empty when the API is unreachable and the mock drift is active.
  final Map<String, double> rates;

  final DateTime timestamp;

  FxRate({
    required this.rate,
    required this.timestamp,
    this.rates = const {},
  });
}

/// Live FX rates. Pulls real market data from open.er-api.com (free,
/// no API key, ~160 currencies, refreshed daily upstream). Falls back to
/// a gentle mock drift around the last known rate when the API is
/// unreachable so the UI never stalls.
@Riverpod(keepAlive: true)
class FxService extends _$FxService {
  static const _endpoint = 'https://open.er-api.com/v6/latest/USD';

  final _dio = Dio(
    BaseOptions(
      connectTimeout: const Duration(seconds: 8),
      receiveTimeout: const Duration(seconds: 8),
    ),
  );
  final _random = Random();
  double _fallbackNgn = 1500.0;

  /// Last successfully fetched rate map — kept so quotes made during a
  /// temporary outage still use the most recent live rates.
  Map<String, double> _lastRates = const {};

  Future<FxRate?> _fetchLive() async {
    try {
      final res = await _dio.get<Map<String, dynamic>>(_endpoint);
      final data = res.data;
      final raw = data?['rates'];
      if (data?['result'] != 'success' || raw is! Map) {
        debugPrint('FxService: unexpected payload from $_endpoint');
        return null;
      }

      final rates = <String, double>{};
      raw.forEach((key, value) {
        final d = (value as num?)?.toDouble();
        if (d != null) rates['$key'] = d;
      });
      final ngn = rates['NGN'];
      if (ngn == null) return null;

      _fallbackNgn = ngn;
      _lastRates = rates;
      debugPrint('FxService: live rates loaded (${rates.length} currencies)');
      return FxRate(rate: ngn, rates: rates, timestamp: DateTime.now());
    } catch (e) {
      debugPrint('FxService: live fetch failed, using fallback — $e');
      return null;
    }
  }

  @override
  Stream<FxRate> build() async* {
    // Emit an immediate value so consumers never wait on the network.
    yield FxRate(
      rate: _fallbackNgn,
      rates: _lastRates,
      timestamp: DateTime.now(),
    );
    while (true) {
      final live = await _fetchLive();
      if (live != null) {
        yield live;
        // Upstream refreshes roughly daily; re-check once a minute.
        await Future.delayed(const Duration(minutes: 1));
      } else {
        // Offline fallback: keep the last known rate drifting gently so
        // quote math and countdowns still behave like before. Reuse the
        // last live rate map when we have one.
        _fallbackNgn += (_random.nextDouble() - 0.5) * 5;
        yield FxRate(
          rate: _fallbackNgn,
          rates: _lastRates,
          timestamp: DateTime.now(),
        );
        await Future.delayed(const Duration(seconds: 10));
      }
    }
  }
}
