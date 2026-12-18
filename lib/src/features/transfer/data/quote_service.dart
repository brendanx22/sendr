import 'dart:async';
import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:uuid/uuid.dart';

import '../../../core/config/corridor_config.dart';
import '../../../core/money/money.dart';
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
  Future<({int num, int den, String label})> getRate(
    CorridorConfig corridor,
  );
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

  /// USD value of one unit of each send currency (demo cross rates).
  static const _usdPerUnit = {
    'USD': 1.0,
    'GBP': 1.27,
    'EUR': 1.08,
  };

  /// Receive-currency units per 1 USD. NGN uses the live FxService rate.
  static const _receivePerUsd = {
    'GHS': 12.5,
    'KES': 129.0,
    'USD': 1.0,
  };

  double _receiveRateFor(String currency) {
    if (currency == 'NGN') {
      return _ref.read(fxServiceProvider).valueOrNull?.rate ?? 1500.0;
    }
    return _receivePerUsd[currency] ?? 1.0;
  }

  Duration _latency() =>
      Duration(milliseconds: 400 + _random.nextInt(500));

  double _rateFor(CorridorConfig corridor) {
    final usdPerSend = _usdPerUnit[corridor.sendCurrency] ?? 1.0;
    return _receiveRateFor(corridor.receiveCurrency) / usdPerSend;
  }

  @override
  Future<({int num, int den, String label})> getRate(
    CorridorConfig corridor,
  ) async {
    await Future.delayed(_latency());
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

final quoteServiceProvider = Provider<QuoteService>(
  (ref) => MockQuoteService(ref),
);
