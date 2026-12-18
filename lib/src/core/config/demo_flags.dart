import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Debug/demo toggles surfaced on the `/debug/routes` screen. All default
/// to the investor-safe setting (failures off, live countries only).

/// When true, the mock capture screens randomly fail quality checks.
/// Off by default so demos don't gamble on a retake.
final simulateCaptureFailuresProvider = StateProvider<bool>((ref) => false);

/// When true, document/selfie uploads randomly fail (~25%).
final simulateUploadFailuresProvider = StateProvider<bool>((ref) => false);

/// When true, "coming soon" countries become selectable in the picker.
final allCountriesSelectableProvider = StateProvider<bool>((ref) => false);
