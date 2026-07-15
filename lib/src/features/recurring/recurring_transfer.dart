import '../recipients/recipient.dart';

enum RecurringFrequency { weekly, monthly }

class RecurringTransfer {
  final String id;
  final Recipient recipient;
  final double amount;
  final RecurringFrequency frequency;
  final DateTime startDate;
  final bool isActive;

  RecurringTransfer({
    required this.id,
    required this.recipient,
    required this.amount,
    required this.frequency,
    required this.startDate,
    this.isActive = true,
  });

  RecurringTransfer copyWith({bool? isActive}) {
    return RecurringTransfer(
      id: id,
      recipient: recipient,
      amount: amount,
      frequency: frequency,
      startDate: startDate,
      isActive: isActive ?? this.isActive,
    );
  }
}
