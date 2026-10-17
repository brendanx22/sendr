class Recipient {
  final String id;
  final String name;
  final String bankName;
  final String accountNumber;
  final String? bvn;
  final String? country;
  final String? relationship;

  Recipient({
    required this.id,
    required this.name,
    required this.bankName,
    required this.accountNumber,
    this.bvn,
    this.country,
    this.relationship,
  });

  Recipient copyWith({
    String? name,
    String? bankName,
    String? accountNumber,
    String? relationship,
  }) => Recipient(
    id: id,
    name: name ?? this.name,
    bankName: bankName ?? this.bankName,
    accountNumber: accountNumber ?? this.accountNumber,
    bvn: bvn,
    country: country,
    relationship: relationship ?? this.relationship,
  );
}
