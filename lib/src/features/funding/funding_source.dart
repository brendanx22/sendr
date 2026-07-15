enum FundingSourceType { bankAccount, card }

class FundingSource {
  final String id;
  final FundingSourceType type;
  final String displayName;
  final String? lastFour;
  final bool isDefault;

  FundingSource({
    required this.id,
    required this.type,
    required this.displayName,
    this.lastFour,
    this.isDefault = false,
  });

  FundingSource copyWith({bool? isDefault}) {
    return FundingSource(
      id: id,
      type: type,
      displayName: displayName,
      lastFour: lastFour,
      isDefault: isDefault ?? this.isDefault,
    );
  }
}
