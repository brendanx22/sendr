import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'demo_flags.dart';
import 'countries.dart';

/// Everything country-specific lives here. Adding a country means adding one
/// entry to `countries.dart` — no screen may hardcode a dial code, currency,
/// postcode label, ID type, minimum age or address format.
class CountryConfig {
  final String isoCode;
  final String name;
  final String flagEmoji;
  final String dialCode;
  final String currencyCode;
  final String currencySymbol;
  final bool isLive;
  final int minAge;
  final List<IdType> idTypes;
  final List<AddressField> addressFields;
  final bool addressLookupEnabled;

  const CountryConfig({
    required this.isoCode,
    required this.name,
    required this.flagEmoji,
    required this.dialCode,
    required this.currencyCode,
    required this.currencySymbol,
    required this.isLive,
    required this.minAge,
    required this.idTypes,
    required this.addressFields,
    this.addressLookupEnabled = false,
  });
}

class IdType {
  final String id;
  final String label;
  final String hint;
  final bool requiresBack;
  final bool requiresIdNumber;
  final String? idNumberLabel;
  final RegExp? idNumberPattern;

  const IdType({
    required this.id,
    required this.label,
    required this.hint,
    this.requiresBack = false,
    this.requiresIdNumber = false,
    this.idNumberLabel,
    this.idNumberPattern,
  });
}

class AddressField {
  final String key;
  final String label;
  final bool required;
  final RegExp? pattern;
  final String? patternError;
  final TextInputType keyboard;

  const AddressField({
    required this.key,
    required this.label,
    this.required = true,
    this.pattern,
    this.patternError,
    this.keyboard = TextInputType.text,
  });
}

/// All configured countries, live first then coming-soon.
final allCountriesProvider = Provider<List<CountryConfig>>((ref) => kCountries);

/// The user's selected country. Defaults to the first live country so the
/// app always has a valid config before the picker runs.
class CountrySelection extends Notifier<CountryConfig> {
  @override
  CountryConfig build() {
    return kCountries.firstWhere(
      (c) => c.isLive,
      orElse: () => kCountries.first,
    );
  }

  void select(CountryConfig country) {
    final allSelectable = ref.read(allCountriesSelectableProvider);
    if (country.isLive || allSelectable) state = country;
  }
}

final countryConfigProvider = NotifierProvider<CountrySelection, CountryConfig>(
  CountrySelection.new,
);
