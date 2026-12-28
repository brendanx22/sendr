import 'package:flutter/material.dart';

import 'country_config.dart';

/// Sample country entries. `passport` is accepted everywhere. The United
/// Kingdom is the single live corridor; the rest prove the system is generic.
final kCountries = <CountryConfig>[
  CountryConfig(
    isoCode: 'GB',
    name: 'United Kingdom',
    flagEmoji: '🇬🇧',
    dialCode: '+44',
    currencyCode: 'GBP',
    currencySymbol: '£',
    isLive: true,
    minAge: 18,
    idTypes: [
      IdType(
        id: 'passport',
        label: 'Passport',
        hint: 'The photo page of your passport',
        requiresBack: false,
      ),
      IdType(
        id: 'driving_licence',
        label: 'Driving licence',
        hint: 'Front and back of your UK licence',
        requiresBack: true,
      ),
      IdType(
        id: 'national_id',
        label: 'National ID card',
        hint: 'Front and back of your ID card',
        requiresBack: true,
      ),
    ],
    addressFields: [
      AddressField(key: 'line1', label: 'Address line 1'),
      AddressField(key: 'line2', label: 'Address line 2', required: false),
      AddressField(key: 'city', label: 'Town or city'),
      AddressField(key: 'region', label: 'County'),
      AddressField(
        key: 'postal_code',
        label: 'Postcode',
        pattern: RegExp(r'^[A-Z]{1,2}\d[A-Z\d]?\s?\d[A-Z]{2}$', caseSensitive: false),
        patternError: 'Enter a valid UK postcode',
      ),
    ],
    addressLookupEnabled: true,
  ),
  CountryConfig(
    isoCode: 'NG',
    name: 'Nigeria',
    flagEmoji: '🇳🇬',
    dialCode: '+234',
    currencyCode: 'NGN',
    currencySymbol: '₦',
    isLive: false,
    minAge: 18,
    idTypes: [
      IdType(
        id: 'passport',
        label: 'Passport',
        hint: 'The photo page of your passport',
      ),
      IdType(
        id: 'national_id',
        label: 'National ID card (NIN card)',
        hint: 'Front and back of your NIN card',
        requiresBack: true,
        requiresIdNumber: true,
        idNumberLabel: 'NIN',
        idNumberPattern: RegExp(r'^\d{11}$'),
      ),
      IdType(
        id: 'drivers_licence',
        label: "Driver's licence",
        hint: 'Front and back of your licence',
        requiresBack: true,
      ),
      IdType(
        id: 'voters_card',
        label: "Voter's card",
        hint: 'Front and back of your voter card',
        requiresBack: true,
      ),
    ],
    addressFields: [
      AddressField(key: 'line1', label: 'Street address'),
      AddressField(key: 'city', label: 'City'),
      AddressField(key: 'state', label: 'State'),
      AddressField(
        key: 'postal_code',
        label: 'Postal code',
        required: false,
      ),
    ],
  ),
  CountryConfig(
    isoCode: 'US',
    name: 'United States',
    flagEmoji: '🇺🇸',
    dialCode: '+1',
    currencyCode: 'USD',
    currencySymbol: r'$',
    isLive: false,
    minAge: 18,
    idTypes: [
      IdType(
        id: 'passport',
        label: 'Passport',
        hint: 'The photo page of your passport',
      ),
      IdType(
        id: 'drivers_licence',
        label: "Driver's licence",
        hint: 'Front and back of your licence',
        requiresBack: true,
      ),
      IdType(
        id: 'state_id',
        label: 'State ID card',
        hint: 'Front and back of your ID card',
        requiresBack: true,
      ),
    ],
    addressFields: [
      AddressField(key: 'line1', label: 'Street address'),
      AddressField(key: 'line2', label: 'Apt, suite, etc.', required: false),
      AddressField(key: 'city', label: 'City'),
      AddressField(key: 'region', label: 'State'),
      AddressField(
        key: 'postal_code',
        label: 'ZIP code',
        pattern: RegExp(r'^\d{5}(-\d{4})?$'),
        patternError: 'Enter a valid ZIP code',
        keyboard: TextInputType.number,
      ),
    ],
    addressLookupEnabled: true,
  ),
  CountryConfig(
    isoCode: 'CA',
    name: 'Canada',
    flagEmoji: '🇨🇦',
    dialCode: '+1',
    currencyCode: 'CAD',
    currencySymbol: r'$',
    isLive: false,
    minAge: 18,
    idTypes: [
      IdType(
        id: 'passport',
        label: 'Passport',
        hint: 'The photo page of your passport',
      ),
      IdType(
        id: 'drivers_licence',
        label: "Driver's licence",
        hint: 'Front and back of your licence',
        requiresBack: true,
      ),
      IdType(
        id: 'provincial_id',
        label: 'Provincial ID card',
        hint: 'Front and back of your ID card',
        requiresBack: true,
      ),
    ],
    addressFields: [
      AddressField(key: 'line1', label: 'Street address'),
      AddressField(key: 'line2', label: 'Apt, suite, unit', required: false),
      AddressField(key: 'city', label: 'City'),
      AddressField(key: 'region', label: 'Province'),
      AddressField(
        key: 'postal_code',
        label: 'Postal code',
        pattern: RegExp(r'^[A-Za-z]\d[A-Za-z][ -]?\d[A-Za-z]\d$'),
        patternError: 'Enter a valid postal code (e.g. K1A 0B1)',
      ),
    ],
    addressLookupEnabled: true,
  ),
  CountryConfig(
    isoCode: 'GH',
    name: 'Ghana',
    flagEmoji: '🇬🇭',
    dialCode: '+233',
    currencyCode: 'GHS',
    currencySymbol: 'GH₵',
    isLive: false,
    minAge: 18,
    idTypes: [
      IdType(
        id: 'passport',
        label: 'Passport',
        hint: 'The photo page of your passport',
      ),
      IdType(
        id: 'ghana_card',
        label: 'Ghana Card',
        hint: 'Front and back of your Ghana Card',
        requiresBack: true,
      ),
      IdType(
        id: 'drivers_licence',
        label: "Driver's licence",
        hint: 'Front and back of your licence',
        requiresBack: true,
      ),
      IdType(
        id: 'voters_id',
        label: "Voter's ID",
        hint: 'Front and back of your voter ID',
        requiresBack: true,
      ),
    ],
    addressFields: [
      AddressField(key: 'line1', label: 'Street address'),
      AddressField(key: 'city', label: 'City'),
      AddressField(key: 'region', label: 'Region'),
    ],
  ),
];
