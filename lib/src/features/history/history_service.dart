import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'transaction.dart';

part 'history_service.g.dart';

@riverpod
class HistoryService extends _$HistoryService {
  @override
  List<Transaction> build() {
    final now = DateTime.now();

    return [
      Transaction(
        id: '1',
        recipientName: 'Card funding',
        amountUsd: 182.99,
        amountNgn: 274485,
        rate: 1500,
        timestamp: now.subtract(const Duration(hours: 3)),
        status: TransactionStatus.delivered,
        direction: TransactionDirection.deposit,
      ),
      Transaction(
        id: '2',
        recipientName: 'Aisha Bello',
        amountUsd: 240,
        amountNgn: 362400,
        rate: 1510,
        timestamp: now.subtract(const Duration(days: 1)),
        status: TransactionStatus.delivered,
        direction: TransactionDirection.withdrawal,
      ),
      Transaction(
        id: '3',
        recipientName: 'Mobile top-up',
        amountUsd: 72.99,
        amountNgn: 110215,
        rate: 1510,
        timestamp: now.subtract(const Duration(days: 1, hours: 4)),
        status: TransactionStatus.delivered,
        direction: TransactionDirection.deposit,
      ),
      Transaction(
        id: '4',
        recipientName: 'Tunde Okafor',
        amountUsd: 132.05,
        amountNgn: 199395,
        rate: 1510,
        timestamp: now.subtract(const Duration(days: 2)),
        status: TransactionStatus.processing,
        direction: TransactionDirection.withdrawal,
      ),
      Transaction(
        id: '5',
        recipientName: 'Adaeze Nwosu',
        amountUsd: 45.50,
        amountNgn: 68705,
        rate: 1510,
        timestamp: now.subtract(const Duration(days: 3)),
        status: TransactionStatus.failed,
        direction: TransactionDirection.withdrawal,
      ),
      Transaction(
        id: '6',
        recipientName: 'Wallet bonus',
        amountUsd: 32.99,
        amountNgn: 49815,
        rate: 1510,
        timestamp: now.subtract(const Duration(days: 4)),
        status: TransactionStatus.delivered,
        direction: TransactionDirection.deposit,
      ),
      Transaction(
        id: '7',
        recipientName: 'Recurring send',
        amountUsd: 85.50,
        amountNgn: 129105,
        rate: 1510,
        timestamp: now.subtract(const Duration(days: 5)),
        status: TransactionStatus.delivered,
        direction: TransactionDirection.withdrawal,
      ),
      Transaction(
        id: '8',
        recipientName: 'Debit card top-up',
        amountUsd: 45.99,
        amountNgn: 69445,
        rate: 1510,
        timestamp: now.subtract(const Duration(days: 6)),
        status: TransactionStatus.delivered,
        direction: TransactionDirection.deposit,
      ),
    ];
  }

  void addTransfer(Transaction transaction) {
    state = [transaction, ...state];
  }

  Transaction updateTransferStatus(String id, TransactionStatus status) {
    final index = state.indexWhere((transaction) => transaction.id == id);
    if (index < 0) {
      throw StateError('Transfer $id was not found');
    }
    final updated = state[index].copyWith(status: status);
    state = [
      for (final transaction in state)
        if (transaction.id == id) updated else transaction,
    ];
    return updated;
  }
}
