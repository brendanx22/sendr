enum TransactionStatus { processing, delivered, failed }

class Transaction {
  final String id;
  final String recipientName;
  final double amountUsd;
  final double amountNgn;
  final double rate;
  final DateTime timestamp;
  final TransactionStatus status;

  Transaction({
    required this.id,
    required this.recipientName,
    required this.amountUsd,
    required this.amountNgn,
    required this.rate,
    required this.timestamp,
    required this.status,
  });
}
