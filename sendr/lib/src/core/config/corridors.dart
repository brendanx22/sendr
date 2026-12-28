import 'package:material_ui/material_ui.dart';

import '../money/money.dart';
import 'corridor_config.dart';

/// Sample corridors. The live one matches the app's live send country (GB).
/// Everything country/corridor-specific lives here — screens never
/// hardcode currencies, account formats or fee numbers.
final kCorridors = <CorridorConfig>[
  // ── Live: United Kingdom → Nigeria ──────────────────────────────
  CorridorConfig(
    sendCountry: 'GB',
    receiveCountry: 'NG',
    sendCurrency: 'GBP',
    receiveCurrency: 'NGN',
    isLive: true,
    minSend: Money(100, 'GBP'), // £1
    maxSendPerTransfer: Money(500000, 'GBP'), // £5,000
    dailyLimit: {
      KycTier.basic: Money(100000, 'GBP'), // £1,000
      KycTier.full: Money(1000000, 'GBP'), // £10,000
    },
    fee: FeeModel(
      flat: Money(99, 'GBP'), // £0.99
      percent: 1.49,
      minFee: Money(99, 'GBP'),
      maxFee: Money(1999, 'GBP'), // £19.99
    ),
    payoutMethods: [PayoutMethodType.bank],
    deliveryEstimateCopy: 'Usually arrives within minutes',
    paymentMethods: [PaymentMethodType.card, PaymentMethodType.bankTransfer],
    quickAmounts: [
      Money(1000, 'GBP'), // £10
      Money(2500, 'GBP'), // £25
      Money(5000, 'GBP'), // £50
      Money(10000, 'GBP'), // £100
    ],
    sourceOfFundsThreshold: Money(100000, 'GBP'), // £1,000
    recipientFields: {
      PayoutMethodType.bank: [
        RecipientField(
          key: 'bankId',
          label: 'Bank',
          inputKind: 'bankPicker',
          required: true,
        ),
        RecipientField(
          key: 'accountNumber',
          label: 'Account number',
          hint: '10-digit NUBAN',
          required: true,
          pattern: RegExp(r'^\d{10}$'),
          patternError: 'Enter a valid 10-digit account number',
          keyboard: TextInputType.number,
        ),
        RecipientField(
          key: 'accountName',
          label: 'Account name',
          hint: 'Verified automatically',
          required: true,
          inputKind: 'verifiedName',
        ),
        RecipientField(
          key: 'relationship',
          label: 'Relationship',
          required: false,
          inputKind: 'dropdown',
        ),
      ],
    },
  ),

  // ── Coming soon: United Kingdom → Ghana ─────────────────────────
  CorridorConfig(
    sendCountry: 'GB',
    receiveCountry: 'GH',
    sendCurrency: 'GBP',
    receiveCurrency: 'GHS',
    isLive: false,
    minSend: Money(200, 'GBP'), // £2
    maxSendPerTransfer: Money(200000, 'GBP'), // £2,000
    dailyLimit: {
      KycTier.basic: Money(50000, 'GBP'),
      KycTier.full: Money(200000, 'GBP'),
    },
    fee: FeeModel(
      flat: Money(0, 'GBP'),
      percent: 2.0,
      minFee: Money(150, 'GBP'), // £1.50
      maxFee: Money(999, 'GBP'), // £9.99
    ),
    payoutMethods: [PayoutMethodType.bank, PayoutMethodType.mobileWallet],
    deliveryEstimateCopy: 'Usually arrives the same day',
    paymentMethods: [PaymentMethodType.card],
    quickAmounts: [
      Money(1000, 'GBP'),
      Money(5000, 'GBP'),
      Money(10000, 'GBP'),
      Money(25000, 'GBP'),
    ],
    sourceOfFundsThreshold: Money(50000, 'GBP'), // £500
    recipientFields: {
      PayoutMethodType.bank: [
        RecipientField(
          key: 'accountNumber',
          label: 'Account number',
          hint: 'Ghana account number',
          required: true,
          pattern: RegExp(r'^\d{10,16}$'),
          patternError: 'Enter a valid Ghana account number',
          keyboard: TextInputType.number,
        ),
        RecipientField(
          key: 'bankId',
          label: 'Bank',
          inputKind: 'bankPicker',
          required: true,
        ),
        RecipientField(
          key: 'accountName',
          label: 'Account name',
          inputKind: 'verifiedName',
          required: true,
        ),
      ],
      PayoutMethodType.mobileWallet: [
        RecipientField(
          key: 'provider',
          label: 'Wallet provider',
          inputKind: 'dropdown',
          required: true,
        ),
        RecipientField(
          key: 'phoneNumber',
          label: 'Mobile number',
          hint: 'e.g. 024 000 0000',
          required: true,
          pattern: RegExp(r'^\+?233\d{9}$|^0\d{9}$'),
          patternError: 'Enter a valid Ghana mobile number',
          keyboard: TextInputType.phone,
        ),
      ],
    },
  ),

  // ── Coming soon: United Kingdom → Kenya ─────────────────────────
  CorridorConfig(
    sendCountry: 'GB',
    receiveCountry: 'KE',
    sendCurrency: 'GBP',
    receiveCurrency: 'KES',
    isLive: false,
    minSend: Money(100, 'GBP'), // £1
    maxSendPerTransfer: Money(300000, 'GBP'), // £3,000
    dailyLimit: {
      KycTier.basic: Money(100000, 'GBP'),
      KycTier.full: Money(300000, 'GBP'),
    },
    fee: FeeModel(
      flat: Money(50, 'GBP'), // £0.50
      percent: 1.0,
      minFee: Money(50, 'GBP'),
      maxFee: Money(1500, 'GBP'), // £15
    ),
    payoutMethods: [PayoutMethodType.mobileWallet, PayoutMethodType.bank],
    deliveryEstimateCopy: 'Usually arrives within minutes',
    paymentMethods: [PaymentMethodType.card, PaymentMethodType.bankTransfer],
    quickAmounts: [
      Money(1000, 'GBP'),
      Money(2500, 'GBP'),
      Money(5000, 'GBP'),
      Money(10000, 'GBP'),
    ],
    sourceOfFundsThreshold: Money(75000, 'GBP'), // £750
    recipientFields: {
      PayoutMethodType.mobileWallet: [
        RecipientField(
          key: 'provider',
          label: 'Wallet provider',
          inputKind: 'dropdown',
          required: true,
        ),
        RecipientField(
          key: 'phoneNumber',
          label: 'Mobile number',
          hint: 'e.g. 0712 000 000',
          required: true,
          pattern: RegExp(r'^\+?254\d{9}$|^0\d{9}$'),
          patternError: 'Enter a valid Kenya mobile number',
          keyboard: TextInputType.phone,
        ),
      ],
      PayoutMethodType.bank: [
        RecipientField(
          key: 'accountNumber',
          label: 'Account number',
          required: true,
          pattern: RegExp(r'^\d{8,16}$'),
          patternError: 'Enter a valid account number',
          keyboard: TextInputType.number,
        ),
        RecipientField(
          key: 'bankId',
          label: 'Bank',
          inputKind: 'bankPicker',
          required: true,
        ),
        RecipientField(
          key: 'accountName',
          label: 'Account name',
          inputKind: 'verifiedName',
          required: true,
        ),
      ],
    },
  ),
];
