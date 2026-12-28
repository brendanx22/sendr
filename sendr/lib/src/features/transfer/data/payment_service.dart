import 'dart:async';
import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../../core/config/app_config.dart';
import 'transfer_models.dart';

abstract class PaymentService {
  /// Charges [method] for [quote.totalToPay].
  /// Throws [TransferException] with [TransferErrorKind.cardDeclined] etc.
  /// [idempotencyKey] dedupes retries — the same key never charges twice.
  Future<PaymentResult> charge({
    required Quote quote,
    required PaymentMethodRef method,
    required String idempotencyKey,
  });
}

class PaymentResult {
  final String paymentRef;
  final DateTime chargedAt;

  const PaymentResult({required this.paymentRef, required this.chargedAt});
}

/// Mock card/bank charging. Decline rule: totals whose minor units end in
/// "13" are declined, so the failure path is demoable on demand.
class MockPaymentService implements PaymentService {
  MockPaymentService();

  final _random = Random();
  final _chargedKeys = <String, PaymentResult>{};
  static const _uuid = Uuid();

  Duration _latency() => Duration(milliseconds: 400 + _random.nextInt(500));

  @override
  Future<PaymentResult> charge({
    required Quote quote,
    required PaymentMethodRef method,
    required String idempotencyKey,
  }) async {
    // Idempotent: a retry with the same key returns the original result.
    final existing = _chargedKeys[idempotencyKey];
    if (existing != null) return existing;

    await Future.delayed(_latency());

    if (quote.isExpired) {
      throw const TransferException(
        TransferErrorKind.quoteExpired,
        'This rate has expired. Please get a new quote.',
      );
    }

    if (method.kind == PaymentMethodKind.wallet) {
      final result = PaymentResult(
        paymentRef: 'wal_${_uuid.v4().substring(0, 8)}',
        chargedAt: DateTime.now(),
      );
      _chargedKeys[idempotencyKey] = result;
      return result;
    }

    final minor = quote.totalToPay.minorUnits.abs();
    if (minor % 100 == 13) {
      throw const TransferException(
        TransferErrorKind.cardDeclined,
        'Your card was declined. Try a different payment method.',
      );
    }

    final result = PaymentResult(
      paymentRef: 'pay_${_uuid.v4().substring(0, 8)}',
      chargedAt: DateTime.now(),
    );
    _chargedKeys[idempotencyKey] = result;
    return result;
  }
}

/// Backend-mode payment adapter: actual funding execution runs atomically
/// inside `POST /api/v1/transfers`, so this performs quote expiry pre-check
/// and returns a client-side correlation handle.
class ApiPaymentService implements PaymentService {
  @override
  Future<PaymentResult> charge({
    required Quote quote,
    required PaymentMethodRef method,
    required String idempotencyKey,
  }) async {
    if (quote.isExpired) {
      throw const TransferException(
        TransferErrorKind.quoteExpired,
        'This rate has expired. Please get a new quote.',
      );
    }
    return PaymentResult(
      paymentRef:
          'api_${idempotencyKey.substring(0, idempotencyKey.length.clamp(0, 8))}',
      chargedAt: DateTime.now(),
    );
  }
}

final paymentServiceProvider = Provider<PaymentService>((ref) {
  if (ref.watch(useBackendApiProvider)) {
    return ApiPaymentService();
  }
  return MockPaymentService();
});
