import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

import '../../../core/config/app_config.dart';
import '../../../core/money/money.dart';
import '../../../core/network/api_client.dart';
import '../../recipients/recipient.dart';
import 'transfer_models.dart';

abstract class TransferService {
  /// Creates a transfer. Idempotent on [idempotencyKey]: calling twice with
  /// the same key returns the same transfer, never a duplicate.
  Future<Transfer> create({
    required Quote quote,
    required Recipient recipient,
    required PaymentMethodRef method,
    required String purpose,
    required String? sourceOfFunds,
    required String idempotencyKey,
  });

  /// Live status stream for a transfer.
  Stream<TransferStatus> watch(String transferId);

  /// Current snapshot of a transfer.
  Future<Transfer?> get(String transferId);

  /// All known transfers, newest first (for history).
  Future<List<Transfer>> list();
}

/// Holds the user-entered 6-digit PIN transiently during transfer confirmation
/// so `ApiTransferService.create` can submit it to the backend without altering
/// the [TransferService.create] interface.
final verifiedSendPinProvider = StateProvider<String?>((ref) => null);

/// Mock transfer engine. Progression is time-based so a transfer killed
/// mid-flight resumes at its real status on next read.
class MockTransferService implements TransferService {
  MockTransferService();

  final _random = Random();
  static const _uuid = Uuid();
  static const _storeKey = 'sendr.transfers.v1';

  final _transfers = <String, Transfer>{};
  final _byIdempotencyKey = <String, String>{};
  final _controllers = <String, StreamController<TransferStatus>>{};
  bool _loaded = false;

  // Deterministic progression schedule (offsets from creation).
  static const _schedule = <TransferStatus, Duration>{
    TransferStatus.paymentReceived: Duration(milliseconds: 1500),
    TransferStatus.converting: Duration(seconds: 2),
    TransferStatus.sending: Duration(seconds: 2),
    TransferStatus.paidOut: Duration(seconds: 2),
  };
  static const _failureStatus = TransferStatus.failed;
  static const _refundDelay = Duration(seconds: 3);

  Future<void> _ensureLoaded() async {
    if (_loaded) return;
    _loaded = true;
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_storeKey);
      if (raw == null) return;
      final list = jsonDecode(raw) as List;
      for (final item in list) {
        final t = _transferFromJson(item as Map<String, dynamic>);
        _transfers[t.id] = t;
        _byIdempotencyKey[t.idempotencyKey] = t.id;
      }
    } catch (_) {
      // Storage unavailable — keep in-memory only.
    }
  }

  Future<void> _persist() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _storeKey,
        jsonEncode([for (final t in _transfers.values) _transferToJson(t)]),
      );
    } catch (_) {}
  }

  Duration _latency() => Duration(milliseconds: 400 + _random.nextInt(500));

  String _reference() => 'SR-${_random.nextInt(900000) + 100000}';

  /// Status the transfer should be in at [elapsed] after creation.
  /// Deterministic, so restarts resume correctly.
  TransferStatus _statusAt(Duration elapsed, {required bool willFail}) {
    if (willFail) {
      if (elapsed < _schedule[TransferStatus.paymentReceived]!) {
        return TransferStatus.paymentPending;
      }
      return _failureStatus;
    }
    var status = TransferStatus.paymentPending;
    var acc = Duration.zero;
    for (final entry in _schedule.entries) {
      acc += entry.value;
      if (elapsed >= acc) status = entry.key;
    }
    return status;
  }

  bool _willFail(Recipient recipient) =>
      recipient.name.toLowerCase().contains('fail');

  List<TransferEvent> _historyFor(
    TransferStatus current,
    DateTime createdAt,
    Duration elapsed,
    bool willFail,
  ) {
    final events = <TransferEvent>[
      TransferEvent(status: TransferStatus.created, at: createdAt),
    ];
    var acc = Duration.zero;
    void addIfReached(TransferStatus s, Duration offset) {
      acc += offset;
      final at = createdAt.add(acc);
      if (elapsed >= acc || s == current) {
        events.add(TransferEvent(status: s, at: at));
      }
    }

    addIfReached(
      TransferStatus.paymentReceived,
      _schedule[TransferStatus.paymentReceived]!,
    );
    if (willFail) {
      if (current == _failureStatus || elapsed >= acc) {
        events.add(
          TransferEvent(status: _failureStatus, at: createdAt.add(acc)),
        );
      }
      return events;
    }
    addIfReached(
      TransferStatus.converting,
      _schedule[TransferStatus.converting]!,
    );
    addIfReached(TransferStatus.sending, _schedule[TransferStatus.sending]!);
    addIfReached(TransferStatus.paidOut, _schedule[TransferStatus.paidOut]!);
    return events;
  }

  @override
  Future<Transfer> create({
    required Quote quote,
    required Recipient recipient,
    required PaymentMethodRef method,
    required String purpose,
    required String? sourceOfFunds,
    required String idempotencyKey,
  }) async {
    await _ensureLoaded();
    await Future.delayed(_latency());

    // Idempotency: same key returns the existing transfer.
    final existingId = _byIdempotencyKey[idempotencyKey];
    if (existingId != null) {
      return _transfers[existingId]!;
    }

    if (quote.isExpired) {
      throw const TransferException(
        TransferErrorKind.quoteExpired,
        'This rate has expired. Please get a new quote.',
      );
    }

    final now = DateTime.now();
    final willFail = _willFail(recipient);
    final status = _statusAt(Duration.zero, willFail: willFail);
    final transfer = Transfer(
      id: _uuid.v4(),
      reference: _reference(),
      idempotencyKey: idempotencyKey,
      sendAmount: quote.sendAmount,
      fee: quote.fee,
      totalToPay: quote.totalToPay,
      receiveAmount: quote.receiveAmount,
      sendCurrency: quote.sendAmount.currencyCode,
      receiveCurrency: quote.receiveAmount.currencyCode,
      rateNum: quote.rateNum,
      rateDen: quote.rateDen,
      rateLabel: quote.rateLabel,
      recipientName: recipient.name,
      recipientBankName: recipient.bankName,
      recipientMaskedAccount: recipient.maskedAccount,
      payoutMethodLabel: recipient.payoutMethod.name,
      paymentMethodLabel:
          '${method.brand ?? method.kind.name} '
                  '${method.lastFour != null ? '•••• ${method.lastFour}' : ''}'
              .trim(),
      purpose: purpose,
      sourceOfFunds: sourceOfFunds,
      status: status,
      history: _historyFor(status, now, Duration.zero, willFail),
      createdAt: now,
      refundStatus: willFail ? 'pending' : 'none',
    );

    _transfers[transfer.id] = transfer;
    _byIdempotencyKey[idempotencyKey] = transfer.id;
    await _persist();
    _scheduleProgression(transfer.id, willFail: willFail);
    return transfer;
  }

  void _scheduleProgression(String id, {required bool willFail}) {
    final createdAt = _transfers[id]!.createdAt;
    // Absolute checkpoints from creation; each timer fast-forwards to the
    // status that should be active at that moment.
    final checkpoints = willFail
        ? [_schedule[TransferStatus.paymentReceived]!]
        : [..._schedule.values];
    for (final offset in checkpoints) {
      final delay = createdAt.add(offset).difference(DateTime.now());
      Timer(delay.isNegative ? Duration.zero : delay, () {
        final t = _transfers[id];
        if (t == null) return;
        if (t.status == TransferStatus.failed ||
            t.status == TransferStatus.paidOut ||
            t.status == TransferStatus.refunded) {
          return;
        }
        final elapsed = DateTime.now().difference(createdAt);
        final target = _statusAt(elapsed, willFail: willFail);
        if (target != t.status) {
          _applyStatus(id, target, willFail: willFail);
          _controllers[id]?.add(target);
        }
        if (target == _failureStatus) {
          Timer(_refundDelay, () => _markRefunded(id));
        }
      });
    }
  }

  void _applyStatus(
    String id,
    TransferStatus status, {
    required bool willFail,
  }) {
    final t = _transfers[id];
    if (t == null) return;
    final history = [...t.history];
    if (history.isEmpty || history.last.status != status) {
      history.add(TransferEvent(status: status, at: DateTime.now()));
    }
    _transfers[id] = t.copyWith(
      status: status,
      history: history,
      failureReason: status == _failureStatus
          ? 'The recipient\'s bank could not complete the payout.'
          : t.failureReason,
      completedAt: status == TransferStatus.paidOut || status == _failureStatus
          ? DateTime.now()
          : t.completedAt,
    );
    _persist();
  }

  void _markRefunded(String id) {
    final t = _transfers[id];
    if (t == null || t.refundStatus == 'completed') return;
    _transfers[id] = t.copyWith(refundStatus: 'completed');
    _persist();
    _controllers[id]?.add(TransferStatus.refunded);
  }

  @override
  Stream<TransferStatus> watch(String transferId) {
    final controller = StreamController<TransferStatus>.broadcast();
    _controllers[transferId] = controller;
    // Emit current status immediately, then live updates.
    get(transferId).then((t) {
      if (t != null) controller.add(t.status);
    });
    return controller.stream;
  }

  @override
  Future<Transfer?> get(String transferId) async {
    await _ensureLoaded();
    final t = _transfers[transferId];
    if (t == null) return null;

    // Resume deterministic progression for transfers created before a
    // restart (timers don't survive process death).
    final willFail = t.recipientName.toLowerCase().contains('fail');
    final elapsed = DateTime.now().difference(t.createdAt);
    final target = _statusAt(elapsed, willFail: willFail);
    if (target != t.status &&
        t.status != TransferStatus.failed &&
        t.status != TransferStatus.paidOut) {
      _applyStatus(transferId, target, willFail: willFail);
      if (target == _failureStatus) {
        Timer(_refundDelay, () => _markRefunded(transferId));
      }
      if (target == TransferStatus.paidOut) {
        // ensure remaining timers keep it terminal — nothing further needed
      } else {
        _scheduleProgression(transferId, willFail: willFail);
      }
      return _transfers[transferId];
    }
    return t;
  }

  @override
  Future<List<Transfer>> list() async {
    await _ensureLoaded();
    final list = _transfers.values.toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return list;
  }

  // ── JSON persistence ────────────────────────────────────────────

  Map<String, dynamic> _transferToJson(Transfer t) => {
    'id': t.id,
    'reference': t.reference,
    'idempotencyKey': t.idempotencyKey,
    'sendMinor': t.sendAmount.minorUnits,
    'sendCurrency': t.sendCurrency,
    'feeMinor': t.fee.minorUnits,
    'totalMinor': t.totalToPay.minorUnits,
    'receiveMinor': t.receiveAmount.minorUnits,
    'receiveCurrency': t.receiveCurrency,
    'rateNum': t.rateNum,
    'rateDen': t.rateDen,
    'rateLabel': t.rateLabel,
    'recipientName': t.recipientName,
    'recipientBankName': t.recipientBankName,
    'recipientMaskedAccount': t.recipientMaskedAccount,
    'payoutMethodLabel': t.payoutMethodLabel,
    'paymentMethodLabel': t.paymentMethodLabel,
    'purpose': t.purpose,
    'sourceOfFunds': t.sourceOfFunds,
    'status': t.status.name,
    'failureReason': t.failureReason,
    'createdAt': t.createdAt.toIso8601String(),
    'completedAt': t.completedAt?.toIso8601String(),
    'refundStatus': t.refundStatus,
    'history': [
      for (final e in t.history)
        {'status': e.status.name, 'at': e.at.toIso8601String()},
    ],
  };

  Transfer _transferFromJson(Map<String, dynamic> j) {
    TransferStatus statusOf(String name) => TransferStatus.values.firstWhere(
      (s) => s.name == name,
      orElse: () => TransferStatus.created,
    );
    return Transfer(
      id: j['id'] as String,
      reference: j['reference'] as String,
      idempotencyKey: j['idempotencyKey'] as String,
      sendAmount: Money(j['sendMinor'] as int, j['sendCurrency'] as String),
      fee: Money(j['feeMinor'] as int, j['sendCurrency'] as String),
      totalToPay: Money(j['totalMinor'] as int, j['sendCurrency'] as String),
      receiveAmount: Money(
        j['receiveMinor'] as int,
        j['receiveCurrency'] as String,
      ),
      sendCurrency: j['sendCurrency'] as String,
      receiveCurrency: j['receiveCurrency'] as String,
      rateNum: j['rateNum'] as int,
      rateDen: j['rateDen'] as int,
      rateLabel: j['rateLabel'] as String,
      recipientName: j['recipientName'] as String,
      recipientBankName: j['recipientBankName'] as String,
      recipientMaskedAccount: j['recipientMaskedAccount'] as String,
      payoutMethodLabel: j['payoutMethodLabel'] as String,
      paymentMethodLabel: j['paymentMethodLabel'] as String,
      purpose: j['purpose'] as String,
      sourceOfFunds: j['sourceOfFunds'] as String?,
      status: statusOf(j['status'] as String),
      history: [
        for (final e in (j['history'] as List))
          TransferEvent(
            status: statusOf((e as Map)['status'] as String),
            at: DateTime.parse(e['at'] as String),
          ),
      ],
      failureReason: j['failureReason'] as String?,
      createdAt: DateTime.parse(j['createdAt'] as String),
      completedAt: j['completedAt'] == null
          ? null
          : DateTime.parse(j['completedAt'] as String),
      refundStatus: j['refundStatus'] as String? ?? 'none',
    );
  }
}

class ApiTransferService implements TransferService {
  ApiTransferService(this._api, [this._readPin, this._clearPin]);

  final ApiClient _api;
  final String? Function()? _readPin;
  final void Function()? _clearPin;

  TransferStatus _mapStatus(String? raw) {
    return switch (raw?.toUpperCase()) {
      'DRAFT' || 'QUOTED' => TransferStatus.created,
      'AWAITING_FUNDING' || 'FUNDING_PENDING' => TransferStatus.paymentPending,
      'FUNDED' || 'COMPLIANCE_REVIEW' => TransferStatus.paymentReceived,
      'SETTLEMENT_PENDING' || 'MANUAL_REVIEW' => TransferStatus.converting,
      'PAYOUT_PENDING' => TransferStatus.sending,
      'PAID' => TransferStatus.paidOut,
      'REFUND_PENDING' || 'REFUNDED' => TransferStatus.refunded,
      'CANCELLED' || 'EXPIRED' => TransferStatus.cancelled,
      'PAYOUT_FAILED' || 'REJECTED' => TransferStatus.failed,
      _ => TransferStatus.created,
    };
  }

  String _mapPaymentMethod(PaymentMethodKind kind) {
    return switch (kind) {
      PaymentMethodKind.wallet => 'SIMULATED_WALLET',
      PaymentMethodKind.bankTransfer => 'BANK_TRANSFER',
      PaymentMethodKind.card => 'CARD',
    };
  }

  Transfer _fromJson(Map<String, dynamic> j) {
    final src = j['sourceCurrency'] as String;
    final dst = j['destinationCurrency'] as String;
    final ben = j['beneficiary'] as Map<String, dynamic>? ?? const {};
    final transitions = j['transitions'] as List<dynamic>? ?? const [];
    final fundingAttempts = j['fundingAttempts'] as List<dynamic>? ?? const [];
    final refunds = j['refunds'] as List<dynamic>? ?? const [];
    final statusStr = j['status'] as String?;
    final mappedStatus = _mapStatus(statusStr);
    final rateStr = '${j['exchangeRate'] ?? '1'}';
    final rateDouble = double.tryParse(rateStr) ?? 1.0;
    final rateNum = (rateDouble * 10000).round();
    const rateDen = 10000;

    final refundStatus = statusStr == 'REFUNDED'
        ? 'completed'
        : (refunds.isNotEmpty || statusStr == 'REFUND_PENDING')
        ? 'pending'
        : 'none';

    final method = fundingAttempts.isNotEmpty
        ? '${(fundingAttempts.first as Map)['method'] ?? 'CARD'}'
        : 'CARD';

    return Transfer(
      id: j['id'] as String,
      reference: j['reference'] as String,
      idempotencyKey: j['idempotencyKey'] as String,
      sendAmount: Money((j['sendAmountMinor'] as num).toInt(), src),
      fee: Money((j['feeMinor'] as num).toInt(), src),
      totalToPay: Money((j['totalToPayMinor'] as num).toInt(), src),
      receiveAmount: Money((j['expectedPayoutMinor'] as num).toInt(), dst),
      sendCurrency: src,
      receiveCurrency: dst,
      rateNum: rateNum,
      rateDen: rateDen,
      rateLabel: '1 $src = $rateStr $dst',
      recipientName: '${ben['fullName'] ?? 'Recipient'}',
      recipientBankName: '${ben['bankName'] ?? ''}',
      recipientMaskedAccount: '${ben['maskedAccount'] ?? ''}',
      payoutMethodLabel: 'bank',
      paymentMethodLabel: method,
      purpose: '${j['purpose'] ?? ''}',
      sourceOfFunds: j['sourceOfFunds'] as String?,
      status: mappedStatus,
      history: [
        for (final tr in transitions)
          TransferEvent(
            status: _mapStatus((tr as Map)['toStatus'] as String?),
            at: DateTime.parse(tr['createdAt'] as String),
          ),
      ],
      failureReason: j['failureReason'] as String?,
      createdAt: DateTime.parse(j['createdAt'] as String),
      completedAt: j['completedAt'] == null
          ? null
          : DateTime.parse(j['completedAt'] as String),
      refundStatus: refundStatus,
    );
  }

  @override
  Future<Transfer> create({
    required Quote quote,
    required Recipient recipient,
    required PaymentMethodRef method,
    required String purpose,
    required String? sourceOfFunds,
    required String idempotencyKey,
  }) async {
    final pin = _readPin?.call();
    try {
      final data =
          await _api.post(
                '/transfers',
                headers: {'Idempotency-Key': idempotencyKey},
                data: {
                  'quoteId': quote.id,
                  'beneficiaryId': recipient.id,
                  'paymentMethod': _mapPaymentMethod(method.kind),
                  'purpose': purpose,
                  if (sourceOfFunds != null && sourceOfFunds.isNotEmpty)
                    'sourceOfFunds': sourceOfFunds,
                  'idempotencyKey': idempotencyKey,
                  if (pin != null && pin.isNotEmpty) 'pin': pin,
                },
              )
              as Map<String, dynamic>;
      _clearPin?.call();
      return _fromJson(data);
    } on ApiException catch (e) {
      final kind = switch (e.code) {
        'QUOTE_EXPIRED' ||
        'QUOTE_ALREADY_USED' ||
        'QUOTE_UNAVAILABLE' => TransferErrorKind.quoteExpired,
        'KYC_REQUIRED' => TransferErrorKind.verificationRequired,
        'DAILY_LIMIT_EXCEEDED' => TransferErrorKind.dailyLimitExceeded,
        'INSUFFICIENT_BALANCE' => TransferErrorKind.insufficientBalance,
        _ => TransferErrorKind.networkError,
      };
      throw TransferException(kind, e.message);
    }
  }

  @override
  Future<Transfer?> get(String transferId) async {
    try {
      final data =
          await _api.get('/transfers/$transferId') as Map<String, dynamic>;
      return _fromJson(data);
    } on ApiException catch (e) {
      if (e.statusCode == 404) return null;
      throw TransferException(TransferErrorKind.networkError, e.message);
    }
  }

  @override
  Future<List<Transfer>> list() async {
    final items = await _api.get('/transfers') as List<dynamic>;
    return [for (final item in items) _fromJson(item as Map<String, dynamic>)];
  }

  @override
  Stream<TransferStatus> watch(String transferId) async* {
    while (true) {
      final t = await get(transferId);
      if (t == null) break;
      yield t.status;
      if (t.status == TransferStatus.paidOut ||
          t.status == TransferStatus.failed ||
          t.status == TransferStatus.refunded ||
          t.status == TransferStatus.cancelled) {
        break;
      }
      await Future.delayed(const Duration(milliseconds: 1500));
    }
  }
}

final transferServiceProvider = Provider<TransferService>((ref) {
  if (ref.watch(useBackendApiProvider)) {
    return ApiTransferService(
      ref.watch(apiClientProvider),
      () => ref.read(verifiedSendPinProvider),
      () => ref.read(verifiedSendPinProvider.notifier).state = null,
    );
  }
  return MockTransferService();
});
