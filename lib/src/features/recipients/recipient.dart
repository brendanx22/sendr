class Recipient {
  final String id;
  final String name;
  final String bankName;
  final String accountNumber;
  final String? bvn;
  final String? country;

  Recipient({
    required this.id,
    required this.name,
    required this.bankName,
    required this.accountNumber,
    this.bvn,
    this.country,
  });
}
