import '../../core/config/corridor_config.dart';

/// A saved payout recipient. [bankName]/[accountNumber] are kept for the
/// bank payout method; wallet recipients use [provider] + [phoneNumber].
class Recipient {
  final String id;
  final String name;
  final String bankName;
  final String accountNumber;
  final String? bvn;
  final String? country;
  final String? relationship;

  // Corridor-aware fields
  final PayoutMethodType payoutMethod;
  final String receiveCountry;
  final bool isFavourite;
  final String? bankId;
  final String? provider;
  final String? phoneNumber;
  final String? nickname;
  final DateTime? lastUsedAt;

  Recipient({
    required this.id,
    required this.name,
    required this.bankName,
    required this.accountNumber,
    this.bvn,
    this.country,
    this.relationship,
    this.payoutMethod = PayoutMethodType.bank,
    this.receiveCountry = 'NG',
    this.isFavourite = false,
    this.bankId,
    this.provider,
    this.phoneNumber,
    this.nickname,
    this.lastUsedAt,
  });

  /// Last 4 digits for masked display ("•••• 1234").
  String get maskedAccount {
    final digits = accountNumber.replaceAll(RegExp(r'\D'), '');
    if (digits.length <= 4) return accountNumber;
    return '•••• ${digits.substring(digits.length - 4)}';
  }

  String get displayName => nickname ?? name;

  Recipient copyWith({
    String? name,
    String? bankName,
    String? accountNumber,
    String? relationship,
    bool? isFavourite,
    DateTime? lastUsedAt,
  }) =>
      Recipient(
        id: id,
        name: name ?? this.name,
        bankName: bankName ?? this.bankName,
        accountNumber: accountNumber ?? this.accountNumber,
        bvn: bvn,
        country: country,
        relationship: relationship ?? this.relationship,
        payoutMethod: payoutMethod,
        receiveCountry: receiveCountry,
        isFavourite: isFavourite ?? this.isFavourite,
        bankId: bankId,
        provider: provider,
        phoneNumber: phoneNumber,
        nickname: nickname,
        lastUsedAt: lastUsedAt ?? this.lastUsedAt,
      );
}

/// Fields collected when adding a recipient, before service validation.
class NewRecipient {
  final String name;
  final PayoutMethodType payoutMethod;
  final String receiveCountry;
  final String bankId;
  final String bankName;
  final String accountNumber;
  final String? provider;
  final String? phoneNumber;
  final String? relationship;
  final String? nickname;
  final bool saveForNextTime;

  const NewRecipient({
    required this.name,
    required this.payoutMethod,
    required this.receiveCountry,
    required this.bankId,
    required this.bankName,
    required this.accountNumber,
    this.provider,
    this.phoneNumber,
    this.relationship,
    this.nickname,
    this.saveForNextTime = true,
  });
}
