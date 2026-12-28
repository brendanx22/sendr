import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';

/// Address suggestion returned by [AddressLookupService] for a given residence
/// country and search query or reverse-geocoded GPS coordinates.
class AddressSuggestion {
  final String countryIso;
  final String line1;
  final String line2;
  final String city;
  final String regionOrState;
  final String postalCode;
  final String? magicKey;
  final String? rawText;

  const AddressSuggestion({
    required this.countryIso,
    required this.line1,
    this.line2 = '',
    required this.city,
    required this.regionOrState,
    required this.postalCode,
    this.magicKey,
    this.rawText,
  });

  String get displaySubtitle => [
    city,
    if (regionOrState.isNotEmpty) regionOrState,
    if (postalCode.isNotEmpty) postalCode,
  ].join(', ');
}

enum DeviceLocationStatus {
  success,
  serviceDisabled,
  permissionDenied,
  permissionDeniedForever,
  lookupFailed,
}

class DeviceAddressResult {
  final DeviceLocationStatus status;
  final AddressSuggestion? suggestion;
  final String? errorMessage;

  const DeviceAddressResult({
    required this.status,
    this.suggestion,
    this.errorMessage,
  });
}

typedef PositionFetcher =
    Future<({double latitude, double longitude})> Function();

/// Country-filtered live address autocomplete + device GPS reverse geocoding.
///
/// Queries ArcGIS World Geocoding (`/suggest` + `/findAddressCandidates` with
/// house-number & street-level coverage globally), OpenStreetMap Photon,
/// Nominatim, and `postcodes.io` (for UK postcodes) concurrently.
class AddressLookupService {
  AddressLookupService({
    Dio? dio,
    this.enableNetworkLookup = true,
    this.positionFetcher,
  }) : _dio =
           dio ??
           Dio(
             BaseOptions(
               connectTimeout: const Duration(seconds: 5),
               receiveTimeout: const Duration(seconds: 5),
               headers: {
                 if (!kIsWeb) 'User-Agent': 'SendR-Remittance-App/1.0',
                 'Accept': 'application/json',
               },
             ),
           );

  final Dio _dio;
  final bool enableNetworkLookup;
  final PositionFetcher? positionFetcher;

  static const Map<String, ({String name, String iso3, double lat, double lon})>
  _countryMeta = {
    'GB': (name: 'United Kingdom', iso3: 'GBR', lat: 51.5074, lon: -0.1278),
    'NG': (name: 'Nigeria', iso3: 'NGA', lat: 6.5244, lon: 3.3792),
    'US': (name: 'United States', iso3: 'USA', lat: 40.7128, lon: -74.0060),
    'CA': (name: 'Canada', iso3: 'CAN', lat: 43.6532, lon: -79.3832),
    'GH': (name: 'Ghana', iso3: 'GHA', lat: 5.6037, lon: -0.1870),
  };

  static String _iso3ToIso2(String raw) {
    final upper = raw.trim().toUpperCase();
    for (final entry in _countryMeta.entries) {
      if (entry.value.iso3 == upper || entry.key == upper) {
        return entry.key;
      }
    }
    return upper.length >= 2 ? upper.substring(0, 2) : upper;
  }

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
    // United States (US)
    AddressSuggestion(
      countryIso: 'US',
      line1: '350 Fifth Avenue',
      city: 'New York',
      regionOrState: 'NY',
      postalCode: '10118',
    ),
    // Canada (CA)
    AddressSuggestion(
      countryIso: 'CA',
      line1: '111 Wellington Street',
      city: 'Ottawa',
      regionOrState: 'Ontario',
      postalCode: 'K1A 0A9',
    ),
    // Ghana (GH)
    AddressSuggestion(
      countryIso: 'GH',
      line1: '14 Independence Avenue',
      city: 'Accra',
      regionOrState: 'Greater Accra',
      postalCode: '',
    ),
  ];

  /// Searches addresses strictly within [countryIso] as the user types.
  Future<List<AddressSuggestion>> search({
    required String countryIso,
    String query = '',
  }) async {
    final iso = countryIso.toUpperCase();
    final rawQuery = query.trim();
    final normalizedQuery = rawQuery.toLowerCase();
    final compactQuery = normalizedQuery.replaceAll(' ', '');

    if (rawQuery.isEmpty) {
      return _catalog.where((item) => item.countryIso == iso).toList();
    }

    final merged = <AddressSuggestion>[];
    final seen = <String>{};

    void addAllUnique(Iterable<AddressSuggestion> items) {
      for (final s in items) {
        if (s.countryIso.toUpperCase() != iso || s.line1.isEmpty) continue;
        final key = '${s.line1}|${s.city}|${s.postalCode}'.toLowerCase();
        if (seen.add(key)) {
          merged.add(s);
        }
      }
    }

    if (enableNetworkLookup && rawQuery.length >= 2) {
      final ukPostcodeFuture =
          (iso == 'GB' && RegExp(r'^[a-z]{1,2}\d').hasMatch(compactQuery))
          ? _searchUkPostcodePrefixOrFull(compactQuery)
          : Future<List<AddressSuggestion>>.value(const []);

      // Run ArcGIS World Geocoder (full house-number & street coverage),
      // Photon, Nominatim, and UK Postcodes.io concurrently.
      final results = await Future.wait([
        _searchArcGisSuggest(iso, rawQuery),
        _searchPhoton(iso, rawQuery),
        _searchNominatim(iso, rawQuery),
        ukPostcodeFuture,
      ]);

      addAllUnique(results[3]); // UK exact/prefix postcodes
      addAllUnique(
        results[0],
      ); // ArcGIS (exact house numbers + streets + postcodes)
      addAllUnique(results[1]); // Photon (OSM prefix autocomplete)
      addAllUnique(results[2]); // Nominatim
    }

    // Include matching local catalog items as offline fallback / supplement.
    final countryItems = _catalog
        .where((item) => item.countryIso == iso)
        .toList();
    final catalogMatches = countryItems.where((item) {
      final postcodeCompact = item.postalCode.toLowerCase().replaceAll(' ', '');
      return item.line1.toLowerCase().contains(normalizedQuery) ||
          item.city.toLowerCase().contains(normalizedQuery) ||
          item.regionOrState.toLowerCase().contains(normalizedQuery) ||
          postcodeCompact.contains(compactQuery);
    });
    addAllUnique(catalogMatches);

    return merged.take(15).toList();
  }

  /// Resolves full structured address fields when an ArcGIS suggestion with a
  /// [magicKey] is tapped. Falls back to [suggestion] if offline/unavailable.
  Future<AddressSuggestion> resolveSuggestion(
    AddressSuggestion suggestion,
  ) async {
    final magicKey = suggestion.magicKey;
    if (!enableNetworkLookup || magicKey == null || magicKey.isEmpty) {
      return suggestion;
    }
    try {
      final meta = _countryMeta[suggestion.countryIso.toUpperCase()];
      final response = await _dio.get<Map<String, dynamic>>(
        'https://geocode.arcgis.com/arcgis/rest/services/World/GeocodeServer/findAddressCandidates',
        queryParameters: {
          'SingleLine': suggestion.rawText ?? suggestion.line1,
          'magicKey': magicKey,
          if (meta != null) 'countryCode': meta.iso3,
          'outFields':
              'Match_addr,StAddr,PlaceName,City,Subregion,Region,Postal,Country',
          'maxLocations': 1,
          'f': 'json',
        },
      );
      final candidates =
          response.data?['candidates'] as List<dynamic>? ?? const [];
      if (candidates.isEmpty) return suggestion;
      final first = candidates.first as Map<String, dynamic>;
      final attrs = first['attributes'] as Map<String, dynamic>? ?? const {};
      final stAddr = (attrs['StAddr'] as String? ?? '').trim();
      final placeName = (attrs['PlaceName'] as String? ?? '').trim();
      final city =
          (attrs['City'] as String? ??
                  attrs['Subregion'] as String? ??
                  suggestion.city)
              .trim();
      final region = (attrs['Region'] as String? ?? suggestion.regionOrState)
          .trim();
      final postal = (attrs['Postal'] as String? ?? suggestion.postalCode)
          .trim();
      final line1 = stAddr.isNotEmpty
          ? (placeName.isNotEmpty &&
                    !stAddr.toLowerCase().contains(placeName.toLowerCase())
                ? '$placeName, $stAddr'
                : stAddr)
          : suggestion.line1;
      return AddressSuggestion(
        countryIso: suggestion.countryIso,
        line1: line1,
        city: city,
        regionOrState: region,
        postalCode: postal,
      );
    } catch (_) {
      return suggestion;
    }
  }

  /// Requests device location permission, reads GPS coordinates, and reverse-
  /// geocodes the current street address + postal code.
  Future<DeviceAddressResult> lookupCurrentLocation() async {
    double? lat;
    double? lon;
    final fetcher = positionFetcher;

    if (fetcher != null) {
      try {
        final pos = await fetcher();
        lat = pos.latitude;
        lon = pos.longitude;
      } catch (e) {
        return DeviceAddressResult(
          status: DeviceLocationStatus.lookupFailed,
          errorMessage: 'Unable to read device location: $e',
        );
      }
    } else {
      try {
        final enabled = await Geolocator.isLocationServiceEnabled().timeout(
          const Duration(seconds: 4),
        );
        if (!enabled) {
          return const DeviceAddressResult(
            status: DeviceLocationStatus.serviceDisabled,
            errorMessage:
                'Location services are turned off. Enable GPS to auto-detect your address.',
          );
        }

        var permission = await Geolocator.checkPermission().timeout(
          const Duration(seconds: 4),
        );
        if (permission == LocationPermission.denied) {
          permission = await Geolocator.requestPermission().timeout(
            const Duration(seconds: 20),
          );
        }
        if (permission == LocationPermission.denied) {
          return const DeviceAddressResult(
            status: DeviceLocationStatus.permissionDenied,
            errorMessage:
                'Location permission was denied. Allow location access or search manually.',
          );
        }
        if (permission == LocationPermission.deniedForever) {
          return const DeviceAddressResult(
            status: DeviceLocationStatus.permissionDeniedForever,
            errorMessage:
                'Location permission is permanently denied. Enable it in app settings.',
          );
        }

        try {
          final position = await Geolocator.getCurrentPosition(
            locationSettings: const LocationSettings(
              accuracy: LocationAccuracy.medium,
              timeLimit: Duration(seconds: 6),
            ),
          ).timeout(const Duration(seconds: 7));
          lat = position.latitude;
          lon = position.longitude;
        } catch (_) {
          // Fall back to last cached position if live GPS fix timed out
          // (common on Android emulators until a location point is set).
          final last = await Geolocator.getLastKnownPosition().timeout(
            const Duration(seconds: 3),
            onTimeout: () => null,
          );
          if (last != null) {
            lat = last.latitude;
            lon = last.longitude;
          }
        }
      } catch (e) {
        return DeviceAddressResult(
          status: DeviceLocationStatus.lookupFailed,
          errorMessage: 'Could not access device location: $e',
        );
      }
    }

    if (lat == null || lon == null) {
      return const DeviceAddressResult(
        status: DeviceLocationStatus.lookupFailed,
        errorMessage:
            'GPS fix timed out. On an emulator, set a location in Extended Controls (⋮ -> Location), or type your street below.',
      );
    }

    final suggestion = await reverseGeocode(latitude: lat, longitude: lon);
    if (suggestion == null) {
      return const DeviceAddressResult(
        status: DeviceLocationStatus.lookupFailed,
        errorMessage:
            'Location found, but street address could not be resolved. Try typing your street.',
      );
    }
    return DeviceAddressResult(
      status: DeviceLocationStatus.success,
      suggestion: suggestion,
    );
  }

  Future<AddressSuggestion?> reverseGeocode({
    required double latitude,
    required double longitude,
  }) async {
    final arcgis = await _reverseArcGis(latitude, longitude);
    if (arcgis != null) return arcgis;

    final nominatim = await _reverseNominatim(latitude, longitude);
    if (nominatim != null) return nominatim;

    return _reversePhoton(latitude, longitude);
  }

  Future<AddressSuggestion?> _reverseArcGis(double lat, double lon) async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        'https://geocode.arcgis.com/arcgis/rest/services/World/GeocodeServer/reverseGeocode',
        queryParameters: {'location': '$lon,$lat', 'f': 'json'},
      );
      final addr = response.data?['address'] as Map<String, dynamic>?;
      if (addr == null) return null;
      final line1 =
          (addr['Address'] as String? ??
                  addr['ShortLabel'] as String? ??
                  addr['Match_addr'] as String? ??
                  '')
              .trim();
      if (line1.isEmpty) return null;
      final iso = _iso3ToIso2(addr['CountryCode'] as String? ?? 'GB');
      final city =
          (addr['City'] as String? ??
                  addr['Subregion'] as String? ??
                  addr['District'] as String? ??
                  '')
              .trim();
      final region =
          (addr['Region'] as String? ?? addr['Subregion'] as String? ?? '')
              .trim();
      final postal = (addr['Postal'] as String? ?? '').trim();
      return AddressSuggestion(
        countryIso: iso,
        line1: line1,
        city: city.isNotEmpty ? city : region,
        regionOrState: region,
        postalCode: postal,
      );
    } catch (_) {
      return null;
    }
  }

  Future<AddressSuggestion?> _reverseNominatim(double lat, double lon) async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        'https://nominatim.openstreetmap.org/reverse',
        queryParameters: {
          'lat': lat,
          'lon': lon,
          'format': 'jsonv2',
          'addressdetails': 1,
        },
      );
      final body = response.data;
      if (body == null) return null;
      return _fromNominatimMap(body);
    } catch (_) {
      return null;
    }
  }

  Future<AddressSuggestion?> _reversePhoton(double lat, double lon) async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        'https://photon.komoot.io/reverse',
        queryParameters: {'lat': lat, 'lon': lon},
      );
      final features = response.data?['features'] as List<dynamic>? ?? const [];
      if (features.isEmpty) return null;
      final props =
          (features.first as Map<String, dynamic>)['properties']
              as Map<String, dynamic>?;
      if (props == null) return null;
      final house = (props['housenumber'] as String? ?? '').trim();
      final street =
          (props['street'] as String? ?? props['name'] as String? ?? '').trim();
      final line1 = [house, street].where((s) => s.isNotEmpty).join(' ');
      if (line1.isEmpty) return null;
      final iso = (props['countrycode'] as String? ?? 'GB').toUpperCase();
      final city =
          (props['city'] as String? ?? props['county'] as String? ?? '').trim();
      final region = (props['state'] as String? ?? '').trim();
      final postal = (props['postcode'] as String? ?? '').trim();
      return AddressSuggestion(
        countryIso: iso,
        line1: line1,
        city: city.isNotEmpty ? city : region,
        regionOrState: region,
        postalCode: postal,
      );
    } catch (_) {
      return null;
    }
  }

  Future<List<AddressSuggestion>> _searchArcGisSuggest(
    String countryIso,
    String query,
  ) async {
    final meta = _countryMeta[countryIso];
    if (meta == null) return const [];
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        'https://geocode.arcgis.com/arcgis/rest/services/World/GeocodeServer/suggest',
        queryParameters: {
          'text': query,
          'countryCode': meta.iso3,
          'maxSuggestions': 12,
          'f': 'json',
        },
      );
      final items = response.data?['suggestions'] as List<dynamic>? ?? const [];
      final parsed = <AddressSuggestion>[];
      for (final raw in items.whereType<Map<String, dynamic>>()) {
        final text = (raw['text'] as String? ?? '').trim();
        if (text.isEmpty) continue;
        final magicKey = raw['magicKey'] as String?;
        final parsedSuggestion = _parseArcGisSuggestText(
          text: text,
          countryIso: countryIso,
          countryIso3: meta.iso3,
          magicKey: magicKey,
        );
        if (parsedSuggestion != null) {
          parsed.add(parsedSuggestion);
        }
      }
      return parsed;
    } catch (_) {
      return const [];
    }
  }

  AddressSuggestion? _parseArcGisSuggestText({
    required String text,
    required String countryIso,
    required String countryIso3,
    String? magicKey,
  }) {
    final parts = text
        .split(',')
        .map((p) => p.trim())
        .where((p) => p.isNotEmpty)
        .toList();
    if (parts.isEmpty) return null;
    if (parts.last.toUpperCase() == countryIso3 ||
        parts.last.toUpperCase() == countryIso) {
      parts.removeLast();
    }
    if (parts.isEmpty) return null;

    var postalCode = '';
    if (parts.length >= 2) {
      final tail = parts.last;
      final isUkPc = RegExp(
        r'^[A-Z]{1,2}\d[A-Z\d]?\s?\d[A-Z]{2}$',
        caseSensitive: false,
      ).hasMatch(tail);
      final isNumericPc = RegExp(r'^\d{5,6}(-\d{4})?$').hasMatch(tail);
      final isCaPc = RegExp(
        r'^[A-Za-z]\d[A-Za-z][ -]?\d[A-Za-z]\d$',
      ).hasMatch(tail);
      if (isUkPc || isNumericPc || isCaPc) {
        postalCode = tail;
        parts.removeLast();
      }
    }

    final line1 = parts.first;
    final region = parts.length >= 2 ? parts.last : '';
    final city = parts.length >= 3
        ? parts[parts.length - 2]
        : (parts.length == 2 ? parts[1] : '');

    return AddressSuggestion(
      countryIso: countryIso,
      line1: line1,
      city: city,
      regionOrState: region,
      postalCode: postalCode,
      magicKey: magicKey,
      rawText: text,
    );
  }

  Future<List<AddressSuggestion>> _searchNominatim(
    String countryIso,
    String query,
  ) async {
    try {
      final response = await _dio.get<List<dynamic>>(
        'https://nominatim.openstreetmap.org/search',
        queryParameters: {
          'q': query,
          'countrycodes': countryIso.toLowerCase(),
          'format': 'jsonv2',
          'addressdetails': 1,
          'limit': 12,
        },
      );
      final items = response.data;
      if (items == null) return const [];
      final parsed = <AddressSuggestion>[];
      for (final raw in items.whereType<Map<String, dynamic>>()) {
        final s = _fromNominatimMap(raw, fallbackCountryIso: countryIso);
        if (s != null && s.line1.isNotEmpty) {
          parsed.add(s);
        }
      }
      return parsed;
    } catch (_) {
      return const [];
    }
  }

  Future<List<AddressSuggestion>> _searchPhoton(
    String countryIso,
    String query,
  ) async {
    try {
      final bias = _countryMeta[countryIso];
      final response = await _dio.get<Map<String, dynamic>>(
        'https://photon.komoot.io/api/',
        queryParameters: {
          'q': query,
          'limit': 25,
          if (bias != null) 'lat': bias.lat,
          if (bias != null) 'lon': bias.lon,
        },
      );
      final features = response.data?['features'] as List<dynamic>? ?? const [];
      final parsed = <AddressSuggestion>[];
      for (final raw in features.whereType<Map<String, dynamic>>()) {
        final props = raw['properties'] as Map<String, dynamic>?;
        if (props == null) continue;
        final iso = (props['countrycode'] as String? ?? '').toUpperCase();
        if (iso != countryIso) continue;

        final house = (props['housenumber'] as String? ?? '').trim();
        final street = (props['street'] as String? ?? '').trim();
        final name = (props['name'] as String? ?? '').trim();
        final streetPart = [house, street].where((s) => s.isNotEmpty).join(' ');
        final line1 = switch ((streetPart.isNotEmpty, name.isNotEmpty)) {
          (true, true)
              when !streetPart.toLowerCase().contains(name.toLowerCase()) =>
            '$name, $streetPart',
          (true, _) => streetPart,
          (false, true) => name,
          _ => '',
        };

        final locality =
            (props['locality'] as String? ?? props['district'] as String? ?? '')
                .trim();
        final city =
            (props['city'] as String? ?? props['county'] as String? ?? locality)
                .trim();
        final region =
            (props['state'] as String? ?? props['county'] as String? ?? '')
                .trim();
        final postal = (props['postcode'] as String? ?? '').trim();
        if (line1.isEmpty) continue;

        parsed.add(
          AddressSuggestion(
            countryIso: iso,
            line1: line1,
            line2: locality.isNotEmpty && locality != city ? locality : '',
            city: city.isNotEmpty ? city : region,
            regionOrState: region,
            postalCode: postal,
          ),
        );
      }
      return parsed;
    } catch (_) {
      return const [];
    }
  }

  AddressSuggestion? _fromNominatimMap(
    Map<String, dynamic> raw, {
    String fallbackCountryIso = 'GB',
  }) {
    final addr = raw['address'] as Map<String, dynamic>? ?? const {};
    final iso = (addr['country_code'] as String? ?? fallbackCountryIso)
        .toUpperCase();
    final houseNumber = (addr['house_number'] as String? ?? '').trim();
    final road =
        (addr['road'] as String? ??
                addr['pedestrian'] as String? ??
                addr['neighbourhood'] as String? ??
                addr['suburb'] as String? ??
                '')
            .trim();
    final displayFirst = '${raw['display_name'] ?? ''}'.split(',').first.trim();
    final line1 = road.isNotEmpty
        ? [houseNumber, road].where((s) => s.isNotEmpty).join(' ')
        : displayFirst;
    final suburb =
        (addr['suburb'] as String? ?? addr['neighbourhood'] as String? ?? '')
            .trim();
    final city =
        (addr['city'] as String? ??
                addr['town'] as String? ??
                addr['village'] as String? ??
                addr['municipality'] as String? ??
                addr['county'] as String? ??
                suburb)
            .trim();
    final region =
        (addr['state'] as String? ??
                addr['county'] as String? ??
                addr['region'] as String? ??
                '')
            .trim();
    final postal = (addr['postcode'] as String? ?? '').trim();
    if (line1.isEmpty) return null;
    return AddressSuggestion(
      countryIso: iso,
      line1: line1,
      line2: road.isNotEmpty && suburb.isNotEmpty && suburb != city
          ? suburb
          : '',
      city: city.isNotEmpty ? city : region,
      regionOrState: region,
      postalCode: postal,
    );
  }

  Future<List<AddressSuggestion>> _searchUkPostcodePrefixOrFull(
    String compactPostcode,
  ) async {
    if (compactPostcode.length >= 5 &&
        RegExp(r'^[a-z]{1,2}\d[a-z\d]?\d[a-z]{2}$').hasMatch(compactPostcode)) {
      return _lookupUkPostcodeIo(compactPostcode);
    }
    try {
      final ac = await _dio.get<Map<String, dynamic>>(
        'https://api.postcodes.io/postcodes/${Uri.encodeComponent(compactPostcode)}/autocomplete',
      );
      final list = ac.data?['result'] as List<dynamic>? ?? const [];
      if (list.isEmpty) return const [];
      final firstFive = list.cast<String>().take(5).toList();
      final detailResults = await Future.wait(
        firstFive.map(
          (pc) => _lookupUkPostcodeIo(pc.replaceAll(' ', '').toLowerCase()),
        ),
      );
      return [for (final batch in detailResults) ...batch];
    } catch (_) {
      return const [];
    }
  }

  Future<List<AddressSuggestion>> _lookupUkPostcodeIo(
    String compactPostcode,
  ) async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        'https://api.postcodes.io/postcodes/${Uri.encodeComponent(compactPostcode.toUpperCase())}',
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
          line1: ward != null && ward.isNotEmpty
              ? '$ward ($formattedPostcode)'
              : formattedPostcode,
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
