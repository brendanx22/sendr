import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../core/config/corridor_config.dart';
import '../../core/money/money.dart';
import '../auth/auth_service.dart';
import '../recipients/recipient.dart';
import 'data/quote_service.dart';
import 'data/transfer_models.dart';
import 'data/transfer_service.dart';

/// Everything the in-progress send holds. Lives in one notifier so Back
/// navigation inside the flow never loses state; cleared on completion or
/// explicit cancel.
class SendFlowState {
  final Money? sendAmount;
  final Quote? quote;
  final Recipient? recipient;
  final PayoutMethodType? payoutMethod;
  final PaymentMethodRef? paymentMethod;
  final String purpose;
  final String? sourceOfFunds;
  final String? idempotencyKey;
  final String? transferId;
  final Transfer? lastTransfer;

  /// Last quote/validation failure shown inline on the amount step.
  final String? amountError;
  final bool quoteLoading;

  const SendFlowState({
    this.sendAmount,
    this.quote,
    this.recipient,
    this.payoutMethod,
    this.paymentMethod,
    this.purpose = '',
    this.sourceOfFunds,
    this.idempotencyKey,
    this.transferId,
    this.lastTransfer,
    this.amountError,
    this.quoteLoading = false,
  });

  SendFlowState copyWith({
    Money? sendAmount,
    bool clearAmount = false,
    Quote? quote,
    Recipient? recipient,
    PayoutMethodType? payoutMethod,
    PaymentMethodRef? paymentMethod,
    String? purpose,
    String? sourceOfFunds,
    String? idempotencyKey,
    String? transferId,
    Transfer? lastTransfer,
    String? amountError,
    bool? quoteLoading,
    bool clearQuote = false,
    bool clearRecipient = false,
    bool clearPaymentMethod = false,
    bool clearError = false,
  }) =>
      SendFlowState(
        sendAmount: clearAmount ? null : (sendAmount ?? this.sendAmount),
        quote: clearQuote ? null : (quote ?? this.quote),
        recipient: clearRecipient ? null : (recipient ?? this.recipient),
        payoutMethod: payoutMethod ?? this.payoutMethod,
        paymentMethod:
            clearPaymentMethod ? null : (paymentMethod ?? this.paymentMethod),
        purpose: purpose ?? this.purpose,
        sourceOfFunds: sourceOfFunds ?? this.sourceOfFunds,
        idempotencyKey: idempotencyKey ?? this.idempotencyKey,
        transferId: transferId ?? this.transferId,
        lastTransfer: lastTransfer ?? this.lastTransfer,
        amountError: clearError ? null : (amountError ?? this.amountError),
        quoteLoading: quoteLoading ?? this.quoteLoading,
      );
}

class SendFlowController extends Notifier<SendFlowState?> {
  static const _uuid = Uuid();

  QuoteService get _quotes => ref.read(quoteServiceProvider);
  TransferService get _transfers => ref.read(transferServiceProvider);

  @override
  SendFlowState? build() => null;

  SendFlowState get _state => state ??= const SendFlowState();

  /// KYC tier used for daily-limit checks. Server must enforce the same
  /// rule — this is a UX pre-check only.
  KycTier get _tier {
    final status = ref.read(authServiceProvider).kycStatus;
    return status == KycStatus.approved ? KycTier.full : KycTier.basic;
  }

  /// Total already sent today in [currency], for daily-limit math.
  Future<Money> _sentToday(String currency) async {
    final transfers = await _transfers.list();
    final today = DateTime.now();
    var total = 0;
    for (final t in transfers) {
      if (t.sendCurrency == currency &&
          t.createdAt.year == today.year &&
          t.createdAt.month == today.month &&
          t.createdAt.day == today.day &&
          t.status != TransferStatus.failed &&
          t.status != TransferStatus.cancelled) {
        total += t.sendAmount.minorUnits;
      }
    }
    return Money(total, currency);
  }

  /// Remaining daily limit for the user's tier on [corridor].
  Future<Money> dailyRemaining(CorridorConfig corridor) async {
    final limit = corridor.dailyLimit[_tier] ?? corridor.maxSendPerTransfer;
    final sent = await _sentToday(corridor.sendCurrency);
    final remaining = limit.minorUnits - sent.minorUnits;
    return Money(remaining < 0 ? 0 : remaining, corridor.sendCurrency);
  }

  /// Validates [amount] against corridor + daily limit. Returns an error
  /// message, or null when valid.
  Future<String?> validateAmount(Money amount, CorridorConfig corridor) async {
    if (!corridor.isLive) return 'This corridor is not available yet.';
    if (amount < corridor.minSend) {
      return 'Minimum send is ${corridor.minSend.format()}.';
    }
    if (amount > corridor.maxSendPerTransfer) {
      return 'Maximum per transfer is '
          '${corridor.maxSendPerTransfer.format()}.';
    }
    final remaining = await dailyRemaining(corridor);
    if (amount > remaining) {
      return 'This exceeds your daily limit '
          '(${remaining.format()} remaining).';
    }
    return null;
  }

  Future<void> setAmount(Money amount, CorridorConfig corridor) async {
    state = _state.copyWith(
      sendAmount: amount,
      quoteLoading: true,
      clearQuote: true,
      clearError: true,
    );
    try {
      final error = await validateAmount(amount, corridor);
      if (error != null) {
        state = _state.copyWith(amountError: error, quoteLoading: false);
        return;
      }
      final quote = await _quotes.getQuote(
        sendAmount: amount,
        corridor: corridor,
      );
      state = _state.copyWith(quote: quote, quoteLoading: false);
    } on TransferException catch (e) {
      state = _state.copyWith(amountError: e.message, quoteLoading: false);
    }
  }

  /// User edited the "they receive" field: invert the rate to get the send
  /// amount, then run the normal quote path.
  Future<void> setReceiveAmount(Money receive, CorridorConfig corridor) async {
    final rate = await _quotes.getRate(corridor);
    final send = receive.convert(
      rateNum: rate.den,
      rateDen: rate.num,
      targetCurrency: corridor.sendCurrency,
    );
    // Update the send controller text via callback-free path: the screen
    // owns the text controllers, so it applies this and calls setAmount.
    state = _state.copyWith(sendAmount: send, clearQuote: true);
    await setAmount(send, corridor);
  }

  void setRecipient(Recipient r, PayoutMethodType method) {
    state = _state.copyWith(
      recipient: r,
      payoutMethod: method,
      // Payment method choice survives recipient changes.
    );
  }

  void setPaymentMethod(PaymentMethodRef method) {
    state = _state.copyWith(paymentMethod: method);
  }

  void setPurpose(String purpose) {
    state = _state.copyWith(purpose: purpose);
  }

  void setSourceOfFunds(String? source) {
    state = _state.copyWith(sourceOfFunds: source);
  }

  /// One idempotency key per send attempt; retries reuse it so a double
  /// tap or retry can never create two transfers.
  String ensureIdempotencyKey() {
    final existing = _state.idempotencyKey;
    if (existing != null) return existing;
    final key = _uuid.v4();
    state = _state.copyWith(idempotencyKey: key);
    return key;
  }

  /// Regenerate the key only when the user explicitly starts over.
  void resetIdempotencyKey() {
    state = _state.copyWith(idempotencyKey: _uuid.v4());
  }

  /// Creates the transfer. Payment must already be authorised by the
  /// caller (confirm step) — this snapshots everything into history.
  Future<Transfer> submit(CorridorConfig corridor) async {
    final s = _state;
    final quote = s.quote;
    final recipient = s.recipient;
    final method = s.paymentMethod;
    if (quote == null || recipient == null || method == null) {
      throw StateError('Send flow incomplete');
    }
    if (s.purpose.isEmpty) {
      throw StateError('Purpose of transfer is required');
    }
    final key = ensureIdempotencyKey();
    final transfer = await _transfers.create(
      quote: quote,
      recipient: recipient,
      method: method,
      purpose: s.purpose,
      sourceOfFunds: s.sourceOfFunds,
      idempotencyKey: key,
    );
    state = _state.copyWith(transferId: transfer.id, lastTransfer: transfer);
    return transfer;
  }

  /// Clears amount + quote + error when the field is emptied/invalid.
  void clearAmountOnly() {
    state = _state.copyWith(
      clearAmount: true,
      clearQuote: true,
      clearError: true,
      quoteLoading: false,
    );
  }

  /// "Send again" — keep recipient, reset amount/quote/payment/purpose.
  void resetForAnother() {
    final recipient = _state.recipient;
    state = SendFlowState(
      recipient: recipient,
      payoutMethod: _state.payoutMethod,
      idempotencyKey: _uuid.v4(),
    );
  }

  void clear() => state = null;
}

final sendFlowControllerProvider =
    NotifierProvider<SendFlowController, SendFlowState?>(
  SendFlowController.new,
);
