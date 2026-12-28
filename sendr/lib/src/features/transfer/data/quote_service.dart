import 'dart:async';
import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:uuid/uuid.dart';

import '../../../core/config/app_config.dart';
import '../../../core/config/corridor_config.dart';
import '../../../core/money/money.dart';
import '../../../core/network/api_client.dart';
import 'transfer_models.dart';
import '../fx_service.dart';

abstract class QuoteService {
  /// Returns a locked quote for [sendAmount] on [corridor].
  /// Throws [TransferException] for limit violations or dead corridors.
  Future<Quote> getQuote({
    required Money sendAmount,
    required CorridorConfig corridor,
  });

  /// Current rate as a rational (receive-per-send major units) plus a
  /// display label. Used to invert receive-side edits before a quote exists.
  Future<({int num, int den, String label})> getRate(CorridorConfig corridor);
}

/// USD value of one unit of each send currency (demo cross rates).
const _usdPerUnit = {'USD': 1.0, 'GBP': 1.27, 'EUR': 1.08};

/// Receive-currency units per 1 USD. NGN falls back to ~1500 when no
/// live rate is available.
const _receivePerUsd = {'GHS': 12.5, 'KES': 129.0, 'USD': 1.0};

/// Receive-currency units per 1 unit of [sendCurrency], derived through
/// USD: `(receive per USD) × (USD per send unit)`. [liveRates] is the
/// per-USD rate map from [FxService] — when present, BOTH legs use live
/// market rates (send leg inverted from its per-USD quote); missing
/// currencies fall back to the static demo cross table. This is the
/// single source of truth for corridor pricing — screens must not
/// hardcode cross rates.
double fxRateValue(
  String sendCurrency,
  String receiveCurrency,
  Map<String, double>? liveRates,
) {
  var receivePerUsd = liveRates?[receiveCurrency];
  receivePerUsd ??= receiveCurrency == 'NGN'
      ? 1500.0
      : (_receivePerUsd[receiveCurrency] ?? 1.0);

  double usdPerSendUnit;
  if (sendCurrency == 'USD') {
    usdPerSendUnit = 1.0;
  } else {
    final sendPerUsd = liveRates?[sendCurrency];
    usdPerSendUnit = (sendPerUsd != null && sendPerUsd > 0)
        ? 1.0 / sendPerUsd
        : (_usdPerUnit[sendCurrency] ?? 1.0);
  }
  return receivePerUsd * usdPerSendUnit;
}

/// Mock quote engine. Rate comes from [FxService] (the app's existing rate
/// source) converted through a small USD-cross table; swap for a real
/// rates provider later without touching UI code.
class MockQuoteService implements QuoteService {
  MockQuoteService(this._ref);

  final Ref _ref;
  final _random = Random();
  static const _uuid = Uuid();
  static const _quoteTtl = Duration(minutes: 10);

  Duration _latency() => Duration(milliseconds: 400 + _random.nextInt(500));

  /// Quotes must be priced on live rates whenever the API is reachable.
  /// The FX stream emits an instant fallback tick (empty rate map) so the
  /// UI never waits — if a quote is requested inside that window, wait
  /// briefly for the first real fetch instead of locking in fallback
  /// pricing for the quote's whole lifetime.
  Future<void> _ensureLiveRates() async {
    // Poll briefly — the provider API offers no "next value" future, and
    // the first live fetch normally lands well under a second.
    for (var i = 0; i < 8; i++) {
      final current = _ref.read(fxServiceProvider).valueOrNull;
      if (current != null && current.rates.isNotEmpty) return;
      await Future.delayed(const Duration(milliseconds: 500));
    }
    // API unreachable — fall through and price on the fallback.
  }

  double _rateFor(CorridorConfig corridor) => fxRateValue(
    corridor.sendCurrency,
    corridor.receiveCurrency,
    _ref.read(fxServiceProvider).valueOrNull?.rates,
  );

  @override
  Future<({int num, int den, String label})> getRate(
    CorridorConfig corridor,
  ) async {
    await Future.delayed(_latency());
    await _ensureLiveRates();
    final rate = _rateFor(corridor);
    return (
      num: (rate * 10000).round(),
      den: 10000,
      label:
          '1 ${corridor.sendCurrency} = '
          '${NumberFormat('#,##0.00').format(rate)} '
          '${corridor.receiveCurrency}',
    );
  }

  @override
  Future<Quote> getQuote({
    required Money sendAmount,
    required CorridorConfig corridor,
  }) async {
    await Future.delayed(_latency());

    if (!corridor.isLive) {
      throw const TransferException(
        TransferErrorKind.corridorNotLive,
        'This corridor is not available yet.',
      );
    }
    if (sendAmount.currencyCode != corridor.sendCurrency) {
      throw TransferException(
        TransferErrorKind.networkError,
        'Amount currency ${sendAmount.currencyCode} does not match '
        'corridor ${corridor.sendCurrency}.',
      );
    }
    if (sendAmount < corridor.minSend) {
      throw TransferException(
        TransferErrorKind.belowMinimum,
        'Minimum send is ${corridor.minSend.format()}.',
      );
    }
    if (sendAmount > corridor.maxSendPerTransfer) {
      throw TransferException(
        TransferErrorKind.aboveMaximum,
        'Maximum per transfer is '
        '${corridor.maxSendPerTransfer.format()}.',
      );
    }

    await _ensureLiveRates();
    final rate = _rateFor(corridor);

    // Rational rate with 4 decimal places of precision.
    final rateNum = (rate * 10000).round();
    const rateDen = 10000;

    final fee = corridor.fee.compute(sendAmount);
    final totalToPay = sendAmount + fee;
    final receiveAmount = sendAmount.convert(
      rateNum: rateNum,
      rateDen: rateDen,
      targetCurrency: corridor.receiveCurrency,
    );

    final now = DateTime.now();
    return Quote(
      id: _uuid.v4(),
      sendAmount: sendAmount,
      fee: fee,
      totalToPay: totalToPay,
      receiveAmount: receiveAmount,
      rateNum: rateNum,
      rateDen: rateDen,
      rateLabel:
          '1 ${corridor.sendCurrency} = '
          '${NumberFormat('#,##0.00').format(rate)} '
          '${corridor.receiveCurrency}',
      createdAt: now,
      expiresAt: now.add(_quoteTtl),
    );
  }
}

class ApiQuoteService implements QuoteService {
  ApiQuoteService(this._api);

  final ApiClient _api;

  @override
  Future<({int num, int den, String label})> getRate(
    CorridorConfig corridor,
  ) async {
    try {
      final data =
          await _api.get(
                '/quotes/rate',
                queryParameters: {
                  'sourceCurrency': corridor.sendCurrency,
                  'destinationCurrency': corridor.receiveCurrency,
                },
              )
              as Map<String, dynamic>;
      return (
        num: (data['rateNum'] as num).toInt(),
        den: (data['rateDen'] as num).toInt(),
        label: data['rateLabel'] as String,
      );
    } on ApiException catch (e) {
      throw TransferException(TransferErrorKind.networkError, e.message);
    }
  }

  @override
  Future<Quote> getQuote({
    required Money sendAmount,
    required CorridorConfig corridor,
  }) async {
    try {
      final data =
          await _api.post(
                '/quotes',
                data: {
                  'sendAmountMinor': sendAmount.minorUnits,
                  'sourceCurrency': corridor.sendCurrency,
                  'destinationCurrency': corridor.receiveCurrency,
                },
              )
              as Map<String, dynamic>;

      final src = data['sourceCurrency'] as String;
      final dst = data['destinationCurrency'] as String;

      return Quote(
        id: data['id'] as String,
        sendAmount: Money((data['sendAmountMinor'] as num).toInt(), src),
        fee: Money((data['feeMinor'] as num).toInt(), src),
        totalToPay: Money((data['totalToPayMinor'] as num).toInt(), src),
        receiveAmount: Money((data['receiveAmountMinor'] as num).toInt(), dst),
        rateNum: (data['rateNum'] as num).toInt(),
        rateDen: (data['rateDen'] as num).toInt(),
        rateLabel: data['rateLabel'] as String,
        createdAt: DateTime.parse(data['createdAt'] as String),
        expiresAt: DateTime.parse(data['expiresAt'] as String),
      );
    } on ApiException catch (e) {
      final kind = switch (e.code) {
        'BELOW_MINIMUM_SEND' => TransferErrorKind.belowMinimum,
        'ABOVE_MAXIMUM_SEND' => TransferErrorKind.aboveMaximum,
        'DAILY_LIMIT_EXCEEDED' => TransferErrorKind.dailyLimitExceeded,
        'CORRIDOR_NOT_LIVE' => TransferErrorKind.corridorNotLive,
        _ => TransferErrorKind.networkError,
      };
      throw TransferException(kind, e.message);
    }
  }
}

final quoteServiceProvider = Provider<QuoteService>((ref) {
  if (ref.watch(useBackendApiProvider)) {
    return ApiQuoteService(ref.watch(apiClientProvider));
  }
  return MockQuoteService(ref);
});
