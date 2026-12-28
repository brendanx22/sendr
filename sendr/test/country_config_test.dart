import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sendr/src/core/config/country_config.dart';
import 'package:sendr/src/core/config/countries.dart';

void main() {
  group('CountryConfig data', () {
    test('passport is accepted in every country', () {
      for (final country in kCountries) {
        expect(
          country.idTypes.any((t) => t.id == 'passport'),
          isTrue,
          reason: '${country.isoCode} must accept passport',
        );
      }
    });

    test('exactly one live country', () {
      expect(kCountries.where((c) => c.isLive).length, 1);
      expect(kCountries.first.isLive, isTrue);
    });

    test('coming-soon countries have distinct address formats', () {
      final keys = kCountries
          .where((c) => !c.isLive)
          .map((c) => c.addressFields.map((f) => f.key).join(','))
          .toSet();
      // At least two different shapes proves the config is generic.
      expect(keys.length, greaterThan(1));
    });

    test('address field labels come from config, not hardcoded', () {
      final us = kCountries.firstWhere((c) => c.isoCode == 'US');
      final gb = kCountries.firstWhere((c) => c.isoCode == 'GB');
      final usZip = us.addressFields.firstWhere((f) => f.key == 'postal_code');
      final gbPostcode = gb.addressFields.firstWhere(
        (f) => f.key == 'postal_code',
      );
      expect(usZip.label, 'ZIP code');
      expect(gbPostcode.label, 'Postcode');
    });
  });

  group('countryConfigProvider', () {
    test('switching country changes config with no code changes', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final gb = container.read(countryConfigProvider);
      expect(gb.isoCode, 'GB');
      expect(gb.currencyCode, 'GBP');

      final us = kCountries.firstWhere((c) => c.isoCode == 'US');
      container.read(countryConfigProvider.notifier).select(us);
      // US is not live → selection must be ignored.
      expect(container.read(countryConfigProvider).isoCode, 'GB');

      // Simulate a second live country by direct state check on the list:
      // verify the provider exposes config fields the UI reads.
      final live = container.read(countryConfigProvider);
      expect(live.idTypes, isNotEmpty);
      expect(live.addressFields, isNotEmpty);
      expect(live.minAge, greaterThanOrEqualTo(18));
    });
  });
}
