import 'dart:async';

import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../core/config/app_config.dart';
import '../../core/network/api_client.dart';
import 'funding_source.dart';

part 'funding_service.g.dart';

@riverpod
class FundingService extends _$FundingService {
  bool _initialLoadRequested = false;

  @override
  List<FundingSource> build() {
    if (ref.watch(useBackendApiProvider) && !_initialLoadRequested) {
      _initialLoadRequested = true;
      Future.microtask(refresh);
    }
    return [];
  }

  Future<void> refresh() async {
    if (!ref.read(useBackendApiProvider)) return;
    final api = ref.read(apiClientProvider);
    final token = await api.tokenStorage.readAccessToken();
    if (token == null || token.isEmpty) return;
    try {
      final data = await api.get('/funding-sources') as Map<String, dynamic>;
      final items = (data['items'] as List<dynamic>? ?? const [])
          .cast<Map<String, dynamic>>()
          .map(FundingSource.fromJson)
          .toList();
      state = items;
    } catch (_) {
      // Keep local list on transient errors.
    }
  }

  Future<void> addBankSource({
    required String label,
    required String institution,
    required String sortCode,
    required String accountNumber,
    bool isDefault = false,
  }) async {
    if (!ref.read(useBackendApiProvider)) {
      final cleaned = accountNumber.replaceAll(RegExp(r'\D'), '');
      final last4 = cleaned.length >= 4
          ? cleaned.substring(cleaned.length - 4)
          : cleaned;
      final scDigits = sortCode.replaceAll(RegExp(r'\D'), '');
      final maskedSc = scDigits.length == 6
          ? '••-••-${scDigits.substring(4)}'
          : null;
      addFundingSource(
        FundingSource(
          id: DateTime.now().millisecondsSinceEpoch.toString(),
          type: FundingSourceType.bankAccount,
          displayName: label,
          institution: institution,
          currency: 'GBP',
          lastFour: last4,
          sortCodeMasked: maskedSc,
          isDefault: state.isEmpty || isDefault,
        ),
      );
      return;
    }

    final api = ref.read(apiClientProvider);
    final created =
        await api.post(
              '/funding-sources',
              data: {
                'type': 'BANK_ACCOUNT',
                'label': label,
                'institution': institution,
                'currency': 'GBP',
                'sortCode': sortCode,
                'accountNumber': accountNumber,
                'isDefault': isDefault,
              },
            )
            as Map<String, dynamic>;
    final dto = FundingSource.fromJson(created);
    await refresh();
    if (!state.any((s) => s.id == dto.id)) {
      state = [dto, ...state];
    }
  }

  Future<void> addCardSource({
    required String label,
    required String lastFour,
    required int expiryMonth,
    required int expiryYear,
    String institution = 'Debit Card',
    bool isDefault = false,
  }) async {
    if (!ref.read(useBackendApiProvider)) {
      addFundingSource(
        FundingSource(
          id: DateTime.now().millisecondsSinceEpoch.toString(),
          type: FundingSourceType.card,
          displayName: label,
          institution: institution,
          currency: 'GBP',
          lastFour: lastFour,
          expiryMonth: expiryMonth,
          expiryYear: expiryYear,
          isDefault: state.isEmpty || isDefault,
        ),
      );
      return;
    }

    final api = ref.read(apiClientProvider);
    final created =
        await api.post(
              '/funding-sources',
              data: {
                'type': 'CARD',
                'label': label,
                'institution': institution,
                'currency': 'GBP',
                'lastFour': lastFour,
                'expiryMonth': expiryMonth,
                'expiryYear': expiryYear,
                'isDefault': isDefault,
              },
            )
            as Map<String, dynamic>;
    final dto = FundingSource.fromJson(created);
    await refresh();
    if (!state.any((s) => s.id == dto.id)) {
      state = [dto, ...state];
    }
  }

  void addFundingSource(FundingSource source) {
    final makeDefault = source.isDefault || state.isEmpty;
    if (makeDefault) {
      state = [
        source.copyWith(isDefault: true),
        for (final s in state) s.copyWith(isDefault: false),
      ];
    } else {
      state = [...state, source];
    }
  }

  Future<void> setDefault(String id) async {
    final previous = state;
    state = [for (final s in state) s.copyWith(isDefault: s.id == id)];
    if (!ref.read(useBackendApiProvider)) return;
    try {
      await ref.read(apiClientProvider).patch('/funding-sources/$id/default');
      await refresh();
    } catch (e) {
      state = previous;
      rethrow;
    }
  }

  Future<void> removeFundingSource(String id) async {
    final previous = state;
    state = state.where((s) => s.id != id).toList();
    if (!ref.read(useBackendApiProvider)) return;
    try {
      await ref.read(apiClientProvider).delete('/funding-sources/$id');
      await refresh();
    } catch (e) {
      state = previous;
      rethrow;
    }
  }
}
