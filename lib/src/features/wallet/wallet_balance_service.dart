import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/money/money.dart';
import '../transfer/data/transfer_models.dart';

/// Holds the user's in-app SendR wallet balances per currency so transfers can
/// be funded directly from an existing balance without topping up.
class WalletBalanceNotifier extends Notifier<Map<String, Money>> {
  final Set<String> _debitedKeys = {};

  @override
  Map<String, Money> build() => const {
        'GBP': Money(1250558, 'GBP'),
      };

  Money balanceFor(String currencyCode) {
    final code = currencyCode.toUpperCase();
    return state[code] ?? Money(0, code);
  }

  bool canCover(Money amount) => balanceFor(amount.currencyCode) >= amount;

  /// Debits [amount] idempotently for [idempotencyKey]. Throws
  /// [TransferException] with [TransferErrorKind.insufficientBalance] when the
  /// wallet cannot cover [amount].
  void debit(Money amount, {required String idempotencyKey}) {
    if (_debitedKeys.contains(idempotencyKey)) return;
    final code = amount.currencyCode.toUpperCase();
    final current = balanceFor(code);
    if (current < amount) {
      throw TransferException(
        TransferErrorKind.insufficientBalance,
        'Insufficient $code balance (${current.formatSymbol()} available). Top up or choose another payment method.',
      );
    }
    _debitedKeys.add(idempotencyKey);
    state = {
      ...state,
      code: current - amount,
    };
  }

  /// Credits [amount] to the matching currency balance.
  void credit(Money amount) {
    final code = amount.currencyCode.toUpperCase();
    final current = balanceFor(code);
    state = {
      ...state,
      code: current + amount,
    };
  }
}

final walletBalanceProvider =
    NotifierProvider<WalletBalanceNotifier, Map<String, Money>>(
  WalletBalanceNotifier.new,
);

/// Convenience read-only selector for a single currency balance.
final currencyBalanceProvider = Provider.family<Money, String>((ref, code) {
  final upper = code.toUpperCase();
  final balances = ref.watch(walletBalanceProvider);
  return balances[upper] ?? Money(0, upper);
});
