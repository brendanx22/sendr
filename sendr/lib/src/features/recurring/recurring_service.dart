import 'dart:async';

import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../core/config/app_config.dart';
import '../../core/network/api_client.dart';
import 'recurring_transfer.dart';

part 'recurring_service.g.dart';

@riverpod
class RecurringService extends _$RecurringService {
  bool _initialLoadRequested = false;

  @override
  List<RecurringTransfer> build() {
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
      final data = await api.get('/recurring') as Map<String, dynamic>;
      final items = (data['items'] as List<dynamic>? ?? const [])
          .cast<Map<String, dynamic>>()
          .map(RecurringTransfer.fromJson)
          .toList();
      state = items;
    } catch (_) {
      // Keep current list on transient offline errors; screens show explicit errors on mutations.
    }
  }

  Future<void> addTransfer(RecurringTransfer transfer) async {
    if (!ref.read(useBackendApiProvider)) {
      state = [...state, transfer];
      return;
    }
    final api = ref.read(apiClientProvider);
    final created =
        await api.post(
              '/recurring',
              data: {
                'beneficiaryId': transfer.recipient.id,
                'sourceCurrency': transfer.sendAmount.currencyCode,
                'destinationCurrency': transfer.destinationCurrency,
                'sendAmountMinor': transfer.sendAmount.minorUnits,
                'frequency': transfer.frequency.name.toUpperCase(),
                'nextRunAt': transfer.startDate.toUtc().toIso8601String(),
                'purpose': transfer.purpose,
              },
            )
            as Map<String, dynamic>;
    final dto = RecurringTransfer.fromJson(created);
    state = [dto, ...state];
  }

  Future<void> updateTransfer(RecurringTransfer updated) async {
    if (!ref.read(useBackendApiProvider)) {
      state = [
        for (final t in state)
          if (t.id == updated.id) updated else t,
      ];
      return;
    }
    final api = ref.read(apiClientProvider);
    final saved =
        await api.patch(
              '/recurring/${updated.id}',
              data: {
                'beneficiaryId': updated.recipient.id,
                'sendAmountMinor': updated.sendAmount.minorUnits,
                'frequency': updated.frequency.name.toUpperCase(),
                'nextRunAt': updated.startDate.toUtc().toIso8601String(),
                'isActive': updated.isActive,
                'purpose': updated.purpose,
              },
            )
            as Map<String, dynamic>;
    final dto = RecurringTransfer.fromJson(saved);
    state = [
      for (final t in state)
        if (t.id == updated.id) dto else t,
    ];
  }

  Future<void> toggleStatus(String id) async {
    final current = state.where((t) => t.id == id).firstOrNull;
    if (current == null) return;
    final nextActive = !current.isActive;
    // Optimistic update, reverted if backend fails.
    state = [
      for (final t in state)
        if (t.id == id) t.copyWith(isActive: nextActive) else t,
    ];
    if (!ref.read(useBackendApiProvider)) return;
    try {
      final api = ref.read(apiClientProvider);
      await api.patch('/recurring/$id', data: {'isActive': nextActive});
    } catch (e) {
      state = [
        for (final t in state)
          if (t.id == id) t.copyWith(isActive: current.isActive) else t,
      ];
      rethrow;
    }
  }

  Future<void> deleteTransfer(String id) async {
    final previous = state;
    state = state.where((t) => t.id != id).toList();
    if (!ref.read(useBackendApiProvider)) return;
    try {
      final api = ref.read(apiClientProvider);
      await api.delete('/recurring/$id');
    } catch (e) {
      state = previous;
      rethrow;
    }
  }
}
