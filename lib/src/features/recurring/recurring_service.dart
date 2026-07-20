import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'recurring_transfer.dart';

part 'recurring_service.g.dart';

@riverpod
class RecurringService extends _$RecurringService {
  @override
  List<RecurringTransfer> build() => [];

  void addTransfer(RecurringTransfer transfer) {
    state = [...state, transfer];
  }

  void toggleStatus(String id) {
    state = [
      for (final t in state)
        if (t.id == id) t.copyWith(isActive: !t.isActive) else t,
    ];
  }

  void deleteTransfer(String id) {}
}
