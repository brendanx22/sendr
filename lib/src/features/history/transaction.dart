enum TransactionStatus { processing, delivered, failed }

enum TransactionDirection { deposit, withdrawal }

class Transaction {
  final String id;
  final String recipientName;
  final double amountUsd;
  final double amountNgn;
  final double rate;
  final DateTime timestamp;
  final TransactionStatus status;
  final TransactionDirection direction;

  Transaction({
    required this.id,
    required this.recipientName,
    required this.amountUsd,
    required this.amountNgn,
    required this.rate,
    required this.timestamp,
    required this.status,
    required this.direction,
  });
}
