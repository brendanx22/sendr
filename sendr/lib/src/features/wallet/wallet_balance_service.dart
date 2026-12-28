import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/config/app_config.dart';
import '../../core/money/money.dart';
import '../../core/network/api_client.dart';
import '../transfer/data/transfer_models.dart';

/// Holds the user's in-app simulated SendR wallet balances per currency so
/// transfers can be funded directly from the sandbox wallet balance.
class WalletBalanceNotifier extends Notifier<Map<String, Money>> {
  final Set<String> _debitedKeys = {};
  bool _initialSyncScheduled = false;

  @override
  Map<String, Money> build() {
    if (ref.watch(useBackendApiProvider) && !_initialSyncScheduled) {
      _initialSyncScheduled = true;
      Future.microtask(syncFromBackend);
    }
    return const {'GBP': Money(1250558, 'GBP')};
  }

  Future<void> syncFromBackend() async {
    if (!ref.read(useBackendApiProvider)) return;
    final api = ref.read(apiClientProvider);
    final token = await api.tokenStorage.readAccessToken();
    if (token == null || token.isEmpty) return;
    try {
      final data = await api.get('/wallet/balance') as Map<String, dynamic>;
      final balances = data['balances'] as List<dynamic>? ?? const [];
      final next = <String, Money>{...state};
      for (final raw in balances.whereType<Map<String, dynamic>>()) {
        final currency = (raw['currency'] as String? ?? 'GBP').toUpperCase();
        final minor = (raw['balanceMinor'] as num?)?.toInt() ?? 0;
        next[currency] = Money(minor, currency);
      }
      state = next;
    } catch (_) {
      // Keep local balance if offline.
    }
  }

  Future<void> topUpSimulated(Money amount) async {
    if (!ref.read(useBackendApiProvider)) {
      credit(amount);
      return;
    }
    final api = ref.read(apiClientProvider);
    final data =
        await api.post(
              '/wallet/top-up',
              data: {
                'currency': amount.currencyCode.toUpperCase(),
                'amountMinor': amount.minorUnits,
              },
            )
            as Map<String, dynamic>;
    final balances = data['balances'] as List<dynamic>? ?? const [];
    final next = <String, Money>{...state};
    for (final raw in balances.whereType<Map<String, dynamic>>()) {
      final currency = (raw['currency'] as String? ?? 'GBP').toUpperCase();
      final minor = (raw['balanceMinor'] as num?)?.toInt() ?? 0;
      next[currency] = Money(minor, currency);
    }
    state = next;
  }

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
    state = {...state, code: current - amount};
  }

  /// Credits [amount] to the matching currency balance.
  void credit(Money amount) {
    final code = amount.currencyCode.toUpperCase();
    final current = balanceFor(code);
    state = {...state, code: current + amount};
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
