import 'dart:math';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'fx_service.g.dart';

class FxRate {
  final double rate;
  final DateTime timestamp;

  FxRate({required this.rate, required this.timestamp});
}

@riverpod
class FxService extends _$FxService {
  @override
  Stream<FxRate> build() async* {
    // Mock live rate updates
    final random = Random();
    double baseRate = 1500.0; // Mock NGN/USD rate

    while (true) {
      baseRate += (random.nextDouble() - 0.5) * 5; // Small fluctuations
      yield FxRate(rate: baseRate, timestamp: DateTime.now());
      await Future.delayed(const Duration(seconds: 10));
    }
  }
}
