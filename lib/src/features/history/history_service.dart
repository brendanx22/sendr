import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'transaction.dart';

part 'history_service.g.dart';

@riverpod
class HistoryService extends _$HistoryService {
  @override
  List<Transaction> build() {
    return [
      Transaction(
        id: '1',
        recipientName: 'John Doe',
        amountUsd: 100,
        amountNgn: 150000,
        rate: 1500,
        timestamp: DateTime.now().subtract(const Duration(days: 2)),
        status: TransactionStatus.delivered,
      ),
      Transaction(
        id: '2',
        recipientName: 'Jane Smith',
        amountUsd: 50,
        amountNgn: 75500,
        rate: 1510,
        timestamp: DateTime.now().subtract(const Duration(hours: 5)),
        status: TransactionStatus.processing,
      ),
    ];
  }
}
