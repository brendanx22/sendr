// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'fx_service.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

String _$fxServiceHash() => r'9c7be8e8b0ab0acacaf71b1c58c15fe447b04777';

/// Live FX rates. Pulls real market data from open.er-api.com (free,
/// no API key, ~160 currencies, refreshed daily upstream). Falls back to
/// a gentle mock drift around the last known rate when the API is
/// unreachable so the UI never stalls.
///
/// Copied from [FxService].
@ProviderFor(FxService)
final fxServiceProvider = StreamNotifierProvider<FxService, FxRate>.internal(
  FxService.new,
  name: r'fxServiceProvider',
  debugGetCreateSourceHash: const bool.fromEnvironment('dart.vm.product')
      ? null
      : _$fxServiceHash,
  dependencies: null,
  allTransitiveDependencies: null,
);

typedef _$FxService = StreamNotifier<FxRate>;
// ignore_for_file: type=lint
// ignore_for_file: subtype_of_sealed_class, invalid_use_of_internal_member, invalid_use_of_visible_for_testing_member, deprecated_member_use_from_same_package
