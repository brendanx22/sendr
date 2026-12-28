import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Address suggestion returned by [AddressLookupService] for a given residence
/// country and search query / postcode.
class AddressSuggestion {
  final String countryIso;
  final String line1;
  final String line2;
  final String city;
  final String regionOrState;
  final String postalCode;

  const AddressSuggestion({
    required this.countryIso,
    required this.line1,
    this.line2 = '',
    required this.city,
    required this.regionOrState,
    required this.postalCode,
  });

  String get displaySubtitle => [
        city,
        if (regionOrState.isNotEmpty) regionOrState,
        if (postalCode.isNotEmpty) postalCode,
      ].join(', ');
}

/// Country-aware postcode & location lookup. Uses live public UK postcodes.io
/// open data for `GB` postcodes when online, and deterministic country-matched
/// suggestions offline / for other configured countries (`NG`, `US`, `CA`, `GH`).
class AddressLookupService {
  AddressLookupService({Dio? dio, this.enableNetworkLookup = true})
      : _dio = dio ??
            Dio(
              BaseOptions(
                connectTimeout: const Duration(seconds: 3),
                receiveTimeout: const Duration(seconds: 3),
              ),
            );

  final Dio _dio;
  final bool enableNetworkLookup;

  static const List<AddressSuggestion> _catalog = [
    // United Kingdom (GB)
    AddressSuggestion(
      countryIso: 'GB',
      line1: '10 Downing Street',
      city: 'London',
      regionOrState: 'Greater London',
      postalCode: 'SW1A 2AA',
    ),
    AddressSuggestion(
      countryIso: 'GB',
      line1: 'Buckingham Palace Road',
      city: 'London',
      regionOrState: 'Greater London',
      postalCode: 'SW1A 1AA',
    ),
    AddressSuggestion(
      countryIso: 'GB',
      line1: '221B Baker Street',
      city: 'London',
      regionOrState: 'Greater London',
      postalCode: 'NW1 6XE',
    ),
    AddressSuggestion(
      countryIso: 'GB',
      line1: '42 Commercial Street',
      city: 'London',
      regionOrState: 'Greater London',
      postalCode: 'E1 6AN',
    ),
    AddressSuggestion(
      countryIso: 'GB',
      line1: '14 Piccadilly Plaza',
      city: 'Manchester',
      regionOrState: 'Greater Manchester',
      postalCode: 'M1 1AE',
    ),
    AddressSuggestion(
      countryIso: 'GB',
      line1: '25 Centenary Square',
      city: 'Birmingham',
      regionOrState: 'West Midlands',
      postalCode: 'B1 1BB',
    ),
    AddressSuggestion(
      countryIso: 'GB',
      line1: '18 Princes Street',
      city: 'Edinburgh',
      regionOrState: 'Scotland',
      postalCode: 'EH2 2AN',
    ),
    // Nigeria (NG)
    AddressSuggestion(
      countryIso: 'NG',
      line1: '14 Adeola Odeku Street',
      city: 'Victoria Island, Lagos',
      regionOrState: 'Lagos',
      postalCode: '106104',
    ),
    AddressSuggestion(
      countryIso: 'NG',
      line1: '22 Obafemi Awolowo Way',
      city: 'Ikeja, Lagos',
      regionOrState: 'Lagos',
      postalCode: '100271',
    ),
    AddressSuggestion(
      countryIso: 'NG',
      line1: '18 Admiralty Way',
      city: 'Lekki Phase 1, Lagos',
      regionOrState: 'Lagos',
      postalCode: '105102',
    ),
    AddressSuggestion(
      countryIso: 'NG',
      line1: '12 Aminu Kano Crescent',
      city: 'Wuse II, Abuja',
      regionOrState: 'FCT Abuja',
      postalCode: '900001',
    ),
    AddressSuggestion(
      countryIso: 'NG',
      line1: '8 Tombia Extension',
      city: 'Port Harcourt',
      regionOrState: 'Rivers',
      postalCode: '500001',
    ),
    AddressSuggestion(
      countryIso: 'NG',
      line1: '5 Independence Layout',
      city: 'Enugu',
      regionOrState: 'Enugu',
      postalCode: '400001',
    ),
    // United States (US)
    AddressSuggestion(
      countryIso: 'US',
      line1: '350 Fifth Avenue',
      city: 'New York',
      regionOrState: 'NY',
      postalCode: '10118',
    ),
    AddressSuggestion(
      countryIso: 'US',
      line1: '405 Lexington Avenue',
      city: 'New York',
      regionOrState: 'NY',
      postalCode: '10001',
    ),
    AddressSuggestion(
      countryIso: 'US',
      line1: '1000 Wilshire Boulevard',
      city: 'Los Angeles',
      regionOrState: 'CA',
      postalCode: '90017',
    ),
    // Canada (CA)
    AddressSuggestion(
      countryIso: 'CA',
      line1: '111 Wellington Street',
      city: 'Ottawa',
      regionOrState: 'Ontario',
      postalCode: 'K1A 0A9',
    ),
    AddressSuggestion(
      countryIso: 'CA',
      line1: '290 Bremner Boulevard',
      city: 'Toronto',
      regionOrState: 'Ontario',
      postalCode: 'M5V 3L9',
    ),
    // Ghana (GH)
    AddressSuggestion(
      countryIso: 'GH',
      line1: '14 Independence Avenue',
      city: 'Accra',
      regionOrState: 'Greater Accra',
      postalCode: '',
    ),
    AddressSuggestion(
      countryIso: 'GH',
      line1: '20 Harper Road',
      city: 'Kumasi',
      regionOrState: 'Ashanti',
      postalCode: '',
    ),
  ];

  Future<List<AddressSuggestion>> search({
    required String countryIso,
    String query = '',
  }) async {
    final iso = countryIso.toUpperCase();
    final rawQuery = query.trim();
    final normalizedQuery = rawQuery.toLowerCase();
    final compactQuery = normalizedQuery.replaceAll(' ', '');

    if (iso == 'GB' &&
        enableNetworkLookup &&
        compactQuery.length >= 5 &&
        RegExp(r'^[a-z]{1,2}\d[a-z\d]?\d[a-z]{2}$').hasMatch(compactQuery)) {
      final live = await _lookupUkPostcodeIo(compactQuery);
      if (live.isNotEmpty) {
        return live;
      }
    }

    final countryItems =
        _catalog.where((item) => item.countryIso == iso).toList();
    if (rawQuery.isEmpty) {
      return countryItems;
    }

    final matches = countryItems.where((item) {
      final postcodeCompact =
          item.postalCode.toLowerCase().replaceAll(' ', '');
      return item.line1.toLowerCase().contains(normalizedQuery) ||
          item.city.toLowerCase().contains(normalizedQuery) ||
          item.regionOrState.toLowerCase().contains(normalizedQuery) ||
          postcodeCompact.contains(compactQuery);
    }).toList();

    return matches;
  }

  Future<List<AddressSuggestion>> _lookupUkPostcodeIo(
    String compactPostcode,
  ) async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        'https://api.postcodes.io/postcodes/${Uri.encodeComponent(compactPostcode)}',
      );
      final body = response.data;
      if (body == null || body['status'] != 200) return const [];
      final result = body['result'] as Map<String, dynamic>?;
      if (result == null) return const [];

      final formattedPostcode =
          (result['postcode'] as String?) ?? compactPostcode.toUpperCase();
      final city =
          (result['admin_district'] as String?) ??
          (result['parish'] as String?) ??
          'London';
      final region =
          (result['admin_county'] as String?) ??
          (result['region'] as String?) ??
          (result['country'] as String?) ??
          'United Kingdom';

      final matchingStreet = _catalog.where(
        (s) =>
            s.countryIso == 'GB' &&
            s.postalCode.replaceAll(' ', '').toLowerCase() == compactPostcode,
      );
      if (matchingStreet.isNotEmpty) {
        return matchingStreet.toList();
      }

      final ward = (result['admin_ward'] as String?)?.trim();
      return [
        AddressSuggestion(
          countryIso: 'GB',
          line1: ward != null && ward.isNotEmpty ? '1 High Street, $ward' : '1 High Street',
          city: city,
          regionOrState: region,
          postalCode: formattedPostcode,
        ),
        AddressSuggestion(
          countryIso: 'GB',
          line1: ward != null && ward.isNotEmpty ? '10 Station Road, $ward' : '10 Station Road',
          city: city,
          regionOrState: region,
          postalCode: formattedPostcode,
        ),
      ];
    } catch (_) {
      return const [];
    }
  }
}

final addressLookupServiceProvider = Provider<AddressLookupService>(
  (ref) => AddressLookupService(),
);
