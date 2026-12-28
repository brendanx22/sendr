import '../../core/money/money.dart';
import '../recipients/recipient.dart';

enum RecurringFrequency { weekly, monthly }

class RecurringTransfer {
  final String id;
  final Recipient recipient;
  final Money sendAmount;
  final String destinationCurrency;
  final RecurringFrequency frequency;
  final DateTime startDate;
  final bool isActive;
  final bool isSimulated;
  final String purpose;

  const RecurringTransfer({
    required this.id,
    required this.recipient,
    required this.sendAmount,
    this.destinationCurrency = 'NGN',
    required this.frequency,
    required this.startDate,
    this.isActive = true,
    this.isSimulated = true,
    this.purpose = 'Family support',
  });

  RecurringTransfer copyWith({
    Recipient? recipient,
    Money? sendAmount,
    String? destinationCurrency,
    RecurringFrequency? frequency,
    DateTime? startDate,
    bool? isActive,
    bool? isSimulated,
    String? purpose,
  }) {
    return RecurringTransfer(
      id: id,
      recipient: recipient ?? this.recipient,
      sendAmount: sendAmount ?? this.sendAmount,
      destinationCurrency: destinationCurrency ?? this.destinationCurrency,
      frequency: frequency ?? this.frequency,
      startDate: startDate ?? this.startDate,
      isActive: isActive ?? this.isActive,
      isSimulated: isSimulated ?? this.isSimulated,
      purpose: purpose ?? this.purpose,
    );
  }

  factory RecurringTransfer.fromJson(Map<String, dynamic> json) {
    final benJson = json['beneficiary'] as Map<String, dynamic>? ?? const {};
    final freqRaw = (json['frequency'] as String? ?? 'MONTHLY').toUpperCase();
    final frequency = freqRaw == 'WEEKLY'
        ? RecurringFrequency.weekly
        : RecurringFrequency.monthly;
    final sourceCurrency = (json['sourceCurrency'] as String? ?? 'GBP')
        .toUpperCase();
    final sendMinor = (json['sendAmountMinor'] as num?)?.toInt() ?? 0;

    return RecurringTransfer(
      id: json['id'] as String,
      recipient: Recipient(
        id:
            (json['beneficiaryId'] as String?) ??
            (benJson['id'] as String? ?? ''),
        name: benJson['fullName'] as String? ?? 'Recipient',
        bankName: benJson['bankName'] as String? ?? 'Bank',
        accountNumber: benJson['maskedAccount'] as String? ?? '••••',
        bankId: benJson['bankCode'] as String?,
        receiveCountry: benJson['countryCode'] as String? ?? 'NG',
      ),
      sendAmount: Money(sendMinor, sourceCurrency),
      destinationCurrency: (json['destinationCurrency'] as String? ?? 'NGN')
          .toUpperCase(),
      frequency: frequency,
      startDate:
          DateTime.tryParse(json['nextRunAt'] as String? ?? '') ??
          DateTime.now(),
      isActive: json['isActive'] as bool? ?? true,
      isSimulated: json['isSimulated'] as bool? ?? true,
      purpose: json['purpose'] as String? ?? 'Family support',
    );
  }
}
