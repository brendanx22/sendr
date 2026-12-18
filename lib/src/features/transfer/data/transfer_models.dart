import '../../../core/money/money.dart';

/// Lifecycle of a transfer, in order.
enum TransferStatus {
  created,
  paymentPending,
  paymentReceived,
  converting,
  sending,
  paidOut,
  failed,
  refunded,
  cancelled,
}

/// A point-in-time status entry for the tracking timeline.
class TransferEvent {
  final TransferStatus status;
  final DateTime at;

  const TransferEvent({required this.status, required this.at});
}

/// Locked quote returned by [QuoteService].
class Quote {
  final String id;
  final Money sendAmount;
  final Money fee;
  final Money totalToPay;
  final Money receiveAmount;

  /// Exchange rate as receive-per-send, kept as a rational so money math
  /// never touches doubles.
  final int rateNum;
  final int rateDen;

  /// Human-readable rate for display (e.g. "1 GBP = 1,181.10 NGN").
  final String rateLabel;

  final DateTime createdAt;
  final DateTime expiresAt;

  const Quote({
    required this.id,
    required this.sendAmount,
    required this.fee,
    required this.totalToPay,
    required this.receiveAmount,
    required this.rateNum,
    required this.rateDen,
    required this.rateLabel,
    required this.createdAt,
    required this.expiresAt,
  });

  bool get isExpired => DateTime.now().isAfter(expiresAt);
  Duration get timeToExpiry => expiresAt.difference(DateTime.now());
}

/// Payment instrument used to fund the send.
class PaymentMethodRef {
  final PaymentMethodKind kind;
  final String id;
  final String displayName;
  final String? lastFour;
  final String? brand;

  const PaymentMethodRef({
    required this.kind,
    required this.id,
    required this.displayName,
    this.lastFour,
    this.brand,
  });
}

enum PaymentMethodKind { wallet, card, bankTransfer }

/// A completed (or in-flight) transfer.
class Transfer {
  final String id;
  final String reference;
  final String idempotencyKey;

  // Amount snapshot (locked at creation)
  final Money sendAmount;
  final Money fee;
  final Money totalToPay;
  final Money receiveAmount;
  final String sendCurrency;
  final String receiveCurrency;
  final int rateNum;
  final int rateDen;
  final String rateLabel;

  // Parties snapshot
  final String recipientName;
  final String recipientBankName;
  final String recipientMaskedAccount;
  final String payoutMethodLabel;
  final String paymentMethodLabel;
  final String purpose;
  final String? sourceOfFunds;

  final TransferStatus status;
  final List<TransferEvent> history;
  final String? failureReason;
  final DateTime createdAt;
  final DateTime? completedAt;

  /// 'none' | 'pending' | 'completed' — populated for post-payment failures.
  final String refundStatus;

  const Transfer({
    required this.id,
    required this.reference,
    required this.idempotencyKey,
    required this.sendAmount,
    required this.fee,
    required this.totalToPay,
    required this.receiveAmount,
    required this.sendCurrency,
    required this.receiveCurrency,
    required this.rateNum,
    required this.rateDen,
    required this.rateLabel,
    required this.recipientName,
    required this.recipientBankName,
    required this.recipientMaskedAccount,
    required this.payoutMethodLabel,
    required this.paymentMethodLabel,
    required this.purpose,
    this.sourceOfFunds,
    required this.status,
    required this.history,
    this.failureReason,
    required this.createdAt,
    this.completedAt,
    this.refundStatus = 'none',
  });

  Transfer copyWith({
    TransferStatus? status,
    List<TransferEvent>? history,
    String? failureReason,
    DateTime? completedAt,
    String? refundStatus,
  }) =>
      Transfer(
        id: id,
        reference: reference,
        idempotencyKey: idempotencyKey,
        sendAmount: sendAmount,
        fee: fee,
        totalToPay: totalToPay,
        receiveAmount: receiveAmount,
        sendCurrency: sendCurrency,
        receiveCurrency: receiveCurrency,
        rateNum: rateNum,
        rateDen: rateDen,
        rateLabel: rateLabel,
        recipientName: recipientName,
        recipientBankName: recipientBankName,
        recipientMaskedAccount: recipientMaskedAccount,
        payoutMethodLabel: payoutMethodLabel,
        paymentMethodLabel: paymentMethodLabel,
        purpose: purpose,
        sourceOfFunds: sourceOfFunds,
        status: status ?? this.status,
        history: history ?? this.history,
        failureReason: failureReason ?? this.failureReason,
        createdAt: createdAt,
        completedAt: completedAt ?? this.completedAt,
        refundStatus: refundStatus ?? this.refundStatus,
      );
}

/// Result of resolving a bank account name.
class AccountNameResult {
  final String accountName;
  final bool verified;

  const AccountNameResult({required this.accountName, this.verified = true});
}

/// Typed failures so the UI can map each to a specific message + action.
enum TransferErrorKind {
  belowMinimum,
  aboveMaximum,
  dailyLimitExceeded,
  corridorNotLive,
  quoteExpired,
  insufficientBalance,
  cardDeclined,
  accountNotFound,
  payoutFailed,
  networkError,
  verificationRequired,
}

class TransferException implements Exception {
  final TransferErrorKind kind;
  final String message;

  const TransferException(this.kind, this.message);

  @override
  String toString() => 'TransferException($kind): $message';
}
