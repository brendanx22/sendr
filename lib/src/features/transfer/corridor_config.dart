enum BankFormat {
  nuban,
  iban,
  routingNumber,
  sortCode,
}

class CorridorConfig {
  final String senderCountry;
  final String recipientCountry;
  final BankFormat bankFormat;
  final String payoutProvider;
  final String currency;
  final String recipientCountryName;
  final String recipientFlag;

  const CorridorConfig({
    required this.senderCountry,
    required this.recipientCountry,
    required this.bankFormat,
    required this.payoutProvider,
    required this.currency,
    required this.recipientCountryName,
    required this.recipientFlag,
  });

  // Nigeria corridor configuration (v1)
  static const nigeria = CorridorConfig(
    senderCountry: 'GB',
    recipientCountry: 'NG',
    bankFormat: BankFormat.nuban,
    payoutProvider: 'paystack',
    currency: 'NGN',
    recipientCountryName: 'Nigeria',
    recipientFlag: '🇳🇬',
  );

  // Future corridors (examples for expansion)
  static const ghana = CorridorConfig(
    senderCountry: 'GB',
    recipientCountry: 'GH',
    bankFormat: BankFormat.iban,
    payoutProvider: 'flutterwave',
    currency: 'GHS',
    recipientCountryName: 'Ghana',
    recipientFlag: '🇬🇭',
  );

  static const kenya = CorridorConfig(
    senderCountry: 'GB',
    recipientCountry: 'KE',
    bankFormat: BankFormat.routingNumber,
    payoutProvider: 'mpesa',
    currency: 'KES',
    recipientCountryName: 'Kenya',
    recipientFlag: '🇰🇪',
  );
}

class BankAccountFormat {
  final BankFormat format;
  final List<BankField> fields;
  final String validationPattern;

  const BankAccountFormat({
    required this.format,
    required this.fields,
    required this.validationPattern,
  });

  // NUBAN format for Nigeria
  static const nuban = BankAccountFormat(
    format: BankFormat.nuban,
    fields: [
      BankField(
        name: 'accountNumber',
        label: 'Account Number',
        placeholder: '10-digit NUBAN',
        length: 10,
        required: true,
      ),
      BankField(
        name: 'bankName',
        label: 'Bank Name',
        placeholder: 'Select bank',
        required: true,
        isDropdown: true,
      ),
      BankField(
        name: 'bvn',
        label: 'BVN (Optional)',
        placeholder: '11-digit BVN',
        length: 11,
        required: false,
      ),
    ],
    validationPattern: r'^\d{10}$',
  );

  // IBAN format for Ghana/Europe
  static const iban = BankAccountFormat(
    format: BankFormat.iban,
    fields: [
      BankField(
        name: 'iban',
        label: 'IBAN',
        placeholder: 'Full IBAN',
        required: true,
      ),
    ],
    validationPattern: r'^[A-Z]{2}\d{2}[A-Z0-9]{11,30}$',
  );

  // Routing number format for US/Kenya
  static const routingNumber = BankAccountFormat(
    format: BankFormat.routingNumber,
    fields: [
      BankField(
        name: 'routingNumber',
        label: 'Routing Number',
        placeholder: '9-digit routing number',
        length: 9,
        required: true,
      ),
      BankField(
        name: 'accountNumber',
        label: 'Account Number',
        placeholder: 'Account number',
        required: true,
      ),
    ],
    validationPattern: r'^\d{9}$',
  );

  // Sort code format for UK
  static const sortCode = BankAccountFormat(
    format: BankFormat.sortCode,
    fields: [
      BankField(
        name: 'sortCode',
        label: 'Sort Code',
        placeholder: '6-digit sort code',
        length: 6,
        required: true,
      ),
      BankField(
        name: 'accountNumber',
        label: 'Account Number',
        placeholder: '8-digit account number',
        length: 8,
        required: true,
      ),
    ],
    validationPattern: r'^\d{6}$',
  );
}

class BankField {
  final String name;
  final String label;
  final String placeholder;
  final int? length;
  final bool required;
  final bool isDropdown;

  const BankField({
    required this.name,
    required this.label,
    required this.placeholder,
    this.length,
    this.required = true,
    this.isDropdown = false,
  });
}
