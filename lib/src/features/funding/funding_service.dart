import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'funding_source.dart';

part 'funding_service.g.dart';

@riverpod
class FundingService extends _$FundingService {
  @override
  List<FundingSource> build() {
    return [];
  }

  void addFundingSource(FundingSource source) {
    state = [...state, source];
  }

  void setDefault(String id) {
    state = [
      for (final s in state)
        s.copyWith(isDefault: s.id == id)
    ];
  }

  void removeFundingSource(String id) {
    state = state.where((s) => s.id != id).toList();
  }
}
