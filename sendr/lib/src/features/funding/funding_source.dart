enum FundingSourceType { bankAccount, card }

class FundingSource {
  final String id;
  final FundingSourceType type;
  final String displayName;
  final String? institution;
  final String currency;
  final String? lastFour;
  final String? sortCodeMasked;
  final int? expiryMonth;
  final int? expiryYear;
  final bool isDefault;
  final bool isSimulated;

  FundingSource({
    required this.id,
    required this.type,
    required this.displayName,
    this.institution,
    this.currency = 'GBP',
    this.lastFour,
    this.sortCodeMasked,
    this.expiryMonth,
    this.expiryYear,
    this.isDefault = false,
    this.isSimulated = true,
  });

  FundingSource copyWith({bool? isDefault}) {
    return FundingSource(
      id: id,
      type: type,
      displayName: displayName,
      institution: institution,
      currency: currency,
      lastFour: lastFour,
      sortCodeMasked: sortCodeMasked,
      expiryMonth: expiryMonth,
      expiryYear: expiryYear,
      isDefault: isDefault ?? this.isDefault,
      isSimulated: isSimulated,
    );
  }

  factory FundingSource.fromJson(Map<String, dynamic> json) {
    final typeStr = (json['type'] as String? ?? 'CARD').toUpperCase();
    return FundingSource(
      id: json['id'] as String,
      type: typeStr == 'BANK_ACCOUNT'
          ? FundingSourceType.bankAccount
          : FundingSourceType.card,
      displayName: json['label'] as String? ?? 'Funding source',
      institution: json['institution'] as String?,
      currency: (json['currency'] as String? ?? 'GBP').toUpperCase(),
      lastFour: json['lastFour'] as String?,
      sortCodeMasked: json['sortCodeMasked'] as String?,
      expiryMonth: (json['expiryMonth'] as num?)?.toInt(),
      expiryYear: (json['expiryYear'] as num?)?.toInt(),
      isDefault: json['isDefault'] as bool? ?? false,
      isSimulated: json['isSimulated'] as bool? ?? true,
    );
  }
}
