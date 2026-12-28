import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../money/money.dart';
import 'corridors.dart';
import 'countries.dart';
import 'country_config.dart';

/// KYC verification tiers that determine daily send limits.
enum KycTier { basic, full }

enum PayoutMethodType { bank, mobileWallet, cashPickup }

enum PaymentMethodType { card, bankTransfer }

/// Flat + percentage fee with floor and ceiling, all in [Money].
class FeeModel {
  final Money flat;
  final double percent;
  final Money? minFee;
  final Money? maxFee;

  const FeeModel({
    required this.flat,
    required this.percent,
    this.minFee,
    this.maxFee,
  });

  /// fee = flat + percent% of [amount], clamped to [minFee]/[maxFee].
  /// All maths in minor units via [Money].
  Money compute(Money amount) {
    var fee = amount.percent(percent) + flat;
    if (minFee != null && fee < minFee!) fee = minFee!;
    if (maxFee != null && fee > maxFee!) fee = maxFee!;
    return fee;
  }
}

/// One recipient detail field, config-driven like [AddressField]. Bank
/// account length/format comes from the receive country's config — never
/// hardcoded in a screen.
class RecipientField {
  final String key;
  final String label;
  final String? hint;
  final bool required;
  final RegExp? pattern;
  final String? patternError;
  final TextInputType keyboard;

  /// 'text' | 'bankPicker' | 'phone' — drives which input widget renders.
  final String inputKind;

  const RecipientField({
    required this.key,
    required this.label,
    this.hint,
    this.required = true,
    this.pattern,
    this.patternError,
    this.keyboard = TextInputType.text,
    this.inputKind = 'text',
  });
}

/// A send corridor: one send country/currency to one receive
/// country/currency. Adding a corridor is a data entry in `corridors.dart`.
class CorridorConfig {
  final String sendCountry;
  final String receiveCountry;
  final String sendCurrency;
  final String receiveCurrency;
  final bool isLive;
  final Money minSend;
  final Money maxSendPerTransfer;
  final Map<KycTier, Money> dailyLimit;
  final FeeModel fee;
  final List<PayoutMethodType> payoutMethods;
  final String deliveryEstimateCopy;
  final Map<PayoutMethodType, List<RecipientField>> recipientFields;
  final List<PaymentMethodType> paymentMethods;

  /// Quick-amount chips shown on the amount screen, in send currency.
  final List<Money> quickAmounts;

  /// Source-of-funds selector appears when the send amount exceeds this.
  final Money sourceOfFundsThreshold;

  const CorridorConfig({
    required this.sendCountry,
    required this.receiveCountry,
    required this.sendCurrency,
    required this.receiveCurrency,
    required this.isLive,
    required this.minSend,
    required this.maxSendPerTransfer,
    required this.dailyLimit,
    required this.fee,
    required this.payoutMethods,
    required this.deliveryEstimateCopy,
    required this.recipientFields,
    required this.paymentMethods,
    required this.quickAmounts,
    required this.sourceOfFundsThreshold,
  });

  /// Display helpers resolved from the country configs.
  String get sendCountryName => countryNameFor(sendCountry) ?? sendCountry;
  String get receiveCountryName =>
      countryNameFor(receiveCountry) ?? receiveCountry;
  String get sendFlag => countryFlagFor(sendCountry);
  String get receiveFlag => countryFlagFor(receiveCountry);
}

String? countryNameFor(String isoCode) {
  for (final c in kCountries) {
    if (c.isoCode == isoCode) return c.name;
  }
  return null;
}

String countryFlagFor(String isoCode) {
  for (final c in kCountries) {
    if (c.isoCode == isoCode) return c.flagEmoji;
  }
  return '';
}

/// All configured corridors.
final allCorridorsProvider = Provider<List<CorridorConfig>>(
  (ref) => kCorridors,
);

/// Corridors available from the user's selected send country.
/// "Coming soon" corridors are included; the UI marks them.
final availableCorridorsProvider = Provider<List<CorridorConfig>>((ref) {
  final sendCountry = ref.watch(countryConfigProvider).isoCode;
  return [
    for (final c in kCorridors)
      if (c.sendCountry == sendCountry) c,
  ];
});

/// Live corridors only, for the receive-country selector.
final liveCorridorsProvider = Provider<List<CorridorConfig>>((ref) {
  return [
    for (final c in ref.watch(availableCorridorsProvider))
      if (c.isLive) c,
  ];
});

/// The receive country the user picked. Null means "use the default"
/// (first live corridor).
class ReceiveCountrySelection extends Notifier<String?> {
  @override
  String? build() => null;

  void select(String? isoCode) => state = isoCode;
}

final receiveCountryProvider =
    NotifierProvider<ReceiveCountrySelection, String?>(
      ReceiveCountrySelection.new,
    );

/// The active corridor: selected receive country if set and live, else the
/// first live corridor for the user's send country.
final corridorProvider = Provider<CorridorConfig?>((ref) {
  final corridors = ref.watch(liveCorridorsProvider);
  if (corridors.isEmpty) return null;
  final selected = ref.watch(receiveCountryProvider);
  if (selected != null) {
    for (final c in corridors) {
      if (c.receiveCountry == selected) return c;
    }
  }
  return corridors.first;
});
