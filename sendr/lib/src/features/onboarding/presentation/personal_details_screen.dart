import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../core/config/country_config.dart';
import '../../../core/l10n/strings.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/utils/validators.dart';
import '../../../shared/widgets/app_widgets.dart';
import '../../../shared/widgets/onboarding_widgets.dart';
import '../../auth/auth_service.dart';
import '../../kyc/data/kyc_service.dart';
import '../data/address_lookup_service.dart';
import '../data/onboarding_services.dart'
    show Gender, PersonalDetails, profileServiceProvider;

CountryConfig _resolveResidenceConfig(WidgetRef ref, PersonalDetails draft) {
  final countries = ref.read(allCountriesProvider);
  final iso = draft.countryOfResidenceIso?.toUpperCase();
  if (iso != null && iso.isNotEmpty) {
    for (final c in countries) {
      if (c.isoCode.toUpperCase() == iso) return c;
    }
  }
  return ref.read(countryConfigProvider);
}

/// Draft state shared across the three personal-details steps. Persists a
/// copy through [ProfileService] whenever a step becomes valid.
class PersonalDetailsDraft extends Notifier<PersonalDetails> {
  @override
  PersonalDetails build() => const PersonalDetails();

  bool get identityValid => _identityValid;
  bool _identityValid = false;
  bool get addressValid => _addressValid;
  bool _addressValid = false;
  bool confirmed = false;

  void update(PersonalDetails details) {
    state = details;
    _maybeSave();
  }

  void setIdentityValid(bool v) {
    _identityValid = v;
    _maybeSave();
  }

  void setAddressValid(bool v) {
    _addressValid = v;
    _maybeSave();
  }

  void setConfirmed(bool v) {
    confirmed = v;
    _maybeSave();
  }

  void _maybeSave() {
    if (identityValid && addressValid) {
      ref.read(profileServiceProvider).saveDraft(state);
    }
  }

  Future<void> load() async {
    final draft = await ref.read(profileServiceProvider).loadDraft();
    // Only restore when the in-memory draft is still empty so returning to a
    // step never clobbers edits made since the last save.
    if (draft != null && state.firstName.isEmpty && state.lastName.isEmpty) {
      state = draft;
    }
  }

  Future<void> submit() async {
    await ref.read(profileServiceProvider).submit(state);
    ref.read(authServiceProvider.notifier).completeDetails();
    ref.read(authServiceProvider.notifier).setGender(state.gender);
    // Reset KYC state for the fresh submission.
    ref.read(kycDraftProvider.notifier).reset();
  }
}

final personalDetailsProvider =
    NotifierProvider<PersonalDetailsDraft, PersonalDetails>(
      PersonalDetailsDraft.new,
    );

/// KYC capture draft shared across document/capture/selfie/review/uploading.
class KycDraft extends Notifier<List<KycCapture>> {
  @override
  List<KycCapture> build() => const [];

  IdType? selectedDoc;
  String? idNumber;

  void selectDocument(IdType type, {String? number}) {
    selectedDoc = type;
    idNumber = number;
    // Changing document invalidates prior captures.
    state = const [];
  }

  void addCapture(KycCapture capture) {
    state = [...state, capture];
  }

  void replaceCapture(KycCapture old, KycCapture replacement) {
    state = [for (final c in state) c == old ? replacement : c];
  }

  void reset() {
    selectedDoc = null;
    idNumber = null;
    state = const [];
  }
}

final kycDraftProvider = NotifierProvider<KycDraft, List<KycCapture>>(
  KycDraft.new,
);

/// Entry point: routes to the first incomplete step.
class PersonalDetailsScreen extends ConsumerStatefulWidget {
  final int step;

  const PersonalDetailsScreen({super.key, required this.step});

  @override
  ConsumerState<PersonalDetailsScreen> createState() =>
      _PersonalDetailsScreenState();
}

class _PersonalDetailsScreenState extends ConsumerState<PersonalDetailsScreen> {
  @override
  void initState() {
    super.initState();
    Future.microtask(() => ref.read(personalDetailsProvider.notifier).load());
  }

  @override
  Widget build(BuildContext context) {
    return switch (widget.step) {
      1 => const _IdentityStep(),
      2 => const _AddressStep(),
      _ => const _ConfirmStep(),
    };
  }
}

// ---------------------------------------------------------------------------
// Step 1 — Identity
// ---------------------------------------------------------------------------

class _IdentityStep extends ConsumerStatefulWidget {
  const _IdentityStep();

  @override
  ConsumerState<_IdentityStep> createState() => _IdentityStepState();
}

class _IdentityStepState extends ConsumerState<_IdentityStep> {
  final _firstName = TextEditingController();
  final _lastName = TextEditingController();
  DateTime? _dob;
  String? _nationalityIso;
  String? _residenceIso;
  Gender _gender = Gender.other;
  bool _submitted = false;
  bool _identityValid = false;

  final _firstNameError = ValueNotifier<String?>(null);
  final _lastNameError = ValueNotifier<String?>(null);
  final _dobError = ValueNotifier<String?>(null);

  @override
  void initState() {
    super.initState();
    // Prefill from signup name + selected country.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final auth = ref.read(authServiceProvider);
      final draft = ref.read(personalDetailsProvider);
      final parts = (auth.fullName ?? '').trim().split(RegExp(r'\s+'));
      _firstName.text = draft.firstName.isNotEmpty
          ? draft.firstName
          : (parts.isNotEmpty ? parts.first : '');
      _lastName.text = draft.lastName.isNotEmpty
          ? draft.lastName
          : (parts.length > 1 ? parts.sublist(1).join(' ') : '');
      _dob = draft.dateOfBirth;
      _nationalityIso = draft.nationalityIso;
      _residenceIso =
          draft.countryOfResidenceIso ??
          ref.read(countryConfigProvider).isoCode;
      _gender = draft.gender;
      _revalidate();
    });
  }

  @override
  void dispose() {
    _firstName.dispose();
    _lastName.dispose();
    _firstNameError.dispose();
    _lastNameError.dispose();
    _dobError.dispose();
    super.dispose();
  }

  CountryConfig get _country {
    final countries = ref.read(allCountriesProvider);
    final iso = _residenceIso?.toUpperCase();
    if (iso != null) {
      for (final c in countries) {
        if (c.isoCode.toUpperCase() == iso) return c;
      }
    }
    return ref.read(countryConfigProvider);
  }

  void _revalidate() {
    final draft = ref.read(personalDetailsProvider);
    final minAge = _country.minAge;
    final valid =
        Validators.isValidName(_firstName.text) &&
        Validators.isValidName(_lastName.text) &&
        _dob != null &&
        Validators.meetsMinAge(_dob!, minAge) &&
        _nationalityIso != null &&
        _residenceIso != null;
    if (mounted) setState(() => _identityValid = valid);
    ref.read(personalDetailsProvider.notifier).setIdentityValid(valid);
    ref
        .read(personalDetailsProvider.notifier)
        .update(
          draft.copyWith(
            firstName: _firstName.text.trim().isNotEmpty
                ? _firstName.text.trim()
                : draft.firstName,
            lastName: _lastName.text.trim().isNotEmpty
                ? _lastName.text.trim()
                : draft.lastName,
            dateOfBirth: _dob,
            nationalityIso: _nationalityIso,
            countryOfResidenceIso: _residenceIso,
            gender: _gender,
          ),
        );
  }

  void _validateAll() {
    setState(() => _submitted = true);
    _firstNameError.value = Validators.isValidName(_firstName.text)
        ? null
        : 'Enter your first name';
    _lastNameError.value = Validators.isValidName(_lastName.text)
        ? null
        : 'Enter your last name';
    if (_dob == null) {
      _dobError.value = 'Select your date of birth';
    } else if (!Validators.meetsMinAge(_dob!, _country.minAge)) {
      _dobError.value = AppStrings.detailsUnderAge(_country.minAge);
    } else {
      _dobError.value = null;
    }
    _revalidate();
  }

  Future<void> _pickDob() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _dob ?? DateTime(now.year - 25),
      firstDate: DateTime(now.year - 120),
      lastDate: now,
    );
    if (picked != null) {
      setState(() => _dob = picked);
      _revalidate();
    }
  }

  @override
  Widget build(BuildContext context) {
    final countries = ref.watch(allCountriesProvider);

    return AppScaffold(
      title: AppStrings.detailsIdentityTitle,
      scrollable: true,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const StepIndicator(currentStep: 1, totalSteps: 3),
          const SizedBox(height: AppSpace.xl),
          ValueListenableBuilder<String?>(
            valueListenable: _firstNameError,
            builder: (_, error, _) => AppTextField(
              controller: _firstName,
              labelText: AppStrings.detailsFirstName,
              textCapitalization: TextCapitalization.words,
              textInputAction: TextInputAction.next,
              onChanged: (_) => _revalidate(),
              onSubmitted: (_) => FocusScope.of(context).nextFocus(),
              errorText: _submitted ? error : null,
            ),
          ),
          const SizedBox(height: AppSpace.lg),
          ValueListenableBuilder<String?>(
            valueListenable: _lastNameError,
            builder: (_, error, _) => AppTextField(
              controller: _lastName,
              labelText: AppStrings.detailsLastName,
              hintText: AppStrings.detailsLastNameHelper,
              textCapitalization: TextCapitalization.words,
              textInputAction: TextInputAction.next,
              onChanged: (_) => _revalidate(),
              onSubmitted: (_) => FocusScope.of(context).nextFocus(),
              errorText: _submitted ? error : null,
            ),
          ),
          const SizedBox(height: AppSpace.lg),
          ValueListenableBuilder<String?>(
            valueListenable: _dobError,
            builder: (_, error, _) => InkWell(
              onTap: _pickDob,
              borderRadius: BorderRadius.circular(AppRadius.lg),
              child: InputDecorator(
                decoration: InputDecoration(
                  labelText: AppStrings.detailsDob,
                  errorText: _submitted ? error : null,
                  suffixIcon: const Icon(
                    Icons.calendar_today_outlined,
                    size: 20,
                  ),
                ),
                child: Text(
                  _dob == null
                      ? 'Select date'
                      : DateFormat('d MMMM y').format(_dob!),
                ),
              ),
            ),
          ),
          const SizedBox(height: AppSpace.lg),
          DropdownButtonFormField<String>(
            key: ValueKey('nat_$_nationalityIso'),
            initialValue: _nationalityIso,
            decoration: const InputDecoration(
              labelText: AppStrings.detailsNationality,
            ),
            items: [
              for (final c in countries)
                DropdownMenuItem(
                  value: c.isoCode,
                  child: Text('${c.flagEmoji} ${c.name}'),
                ),
            ],
            onChanged: (v) {
              setState(() => _nationalityIso = v);
              _revalidate();
            },
          ),
          const SizedBox(height: AppSpace.lg),
          DropdownButtonFormField<String>(
            key: ValueKey('res_$_residenceIso'),
            initialValue: _residenceIso,
            decoration: const InputDecoration(
              labelText: AppStrings.detailsResidence,
            ),
            items: [
              for (final c in countries)
                DropdownMenuItem(
                  value: c.isoCode,
                  child: Text('${c.flagEmoji} ${c.name}'),
                ),
            ],
            onChanged: (v) {
              if (v != null && v != _residenceIso) {
                final draft = ref.read(personalDetailsProvider);
                ref
                    .read(personalDetailsProvider.notifier)
                    .update(
                      draft.copyWith(
                        countryOfResidenceIso: v,
                        address: const {},
                      ),
                    );
                ref
                    .read(personalDetailsProvider.notifier)
                    .setAddressValid(false);
              }
              setState(() => _residenceIso = v);
              _revalidate();
            },
          ),
          const SizedBox(height: AppSpace.lg),
          DropdownButtonFormField<Gender>(
            key: ValueKey('gen_$_gender'),
            initialValue: _gender,
            decoration: const InputDecoration(labelText: 'Gender'),
            items: const [
              DropdownMenuItem(value: Gender.male, child: Text('Male')),
              DropdownMenuItem(value: Gender.female, child: Text('Female')),
              DropdownMenuItem(
                value: Gender.other,
                child: Text('Prefer not to say'),
              ),
            ],
            onChanged: (v) {
              if (v != null) {
                setState(() => _gender = v);
                _revalidate();
              }
            },
          ),
          const SizedBox(height: AppSpace.xxl),
          AppButton(
            label: 'Continue',
            onPressed: _identityValid || _submitted
                ? () {
                    _validateAll();
                    if (_identityValid) {
                      context.go('/onboarding/details/address');
                    }
                  }
                : _validateAll,
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Step 2 — Address (fully config-driven)
// ---------------------------------------------------------------------------

class _AddressStep extends ConsumerStatefulWidget {
  const _AddressStep();

  @override
  ConsumerState<_AddressStep> createState() => _AddressStepState();
}

class _AddressStepState extends ConsumerState<_AddressStep> {
  final Map<String, TextEditingController> _controllers = {};
  final List<TextEditingController> _retiredControllers = [];
  final Map<String, String?> _errors = {};
  String _activeIso = '';
  bool _submitted = false;
  bool _addressValid = false;
  bool _lookingUp = false;
  bool _locating = false;
  Timer? _inlineDebounce;
  List<AddressSuggestion> _inlineSuggestions = const [];
  bool _loadingInlineSuggestions = false;

  CountryConfig get _config =>
      _resolveResidenceConfig(ref, ref.read(personalDetailsProvider));

  void _ensureControllersFor(CountryConfig config) {
    if (_activeIso == config.isoCode && _controllers.isNotEmpty) return;
    final draft = ref.read(personalDetailsProvider);
    final old = Map<String, TextEditingController>.from(_controllers);
    _controllers.clear();
    _errors.clear();
    for (final field in config.addressFields) {
      final reused = old.remove(field.key);
      if (reused != null) {
        if (reused.text.isEmpty &&
            (draft.address[field.key] ?? '').isNotEmpty) {
          reused.text = draft.address[field.key]!;
        }
        _controllers[field.key] = reused;
      } else {
        _controllers[field.key] = TextEditingController(
          text: draft.address[field.key] ?? '',
        );
      }
    }
    // Never dispose synchronously during build(); retire until State.dispose().
    _retiredControllers.addAll(old.values);
    _activeIso = config.isoCode;
  }

  @override
  void initState() {
    super.initState();
    _ensureControllersFor(_config);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final config = _config;
      _ensureControllersFor(config);
      final draft = ref.read(personalDetailsProvider);
      for (final field in config.addressFields) {
        if ((_controllers[field.key]?.text ?? '').isEmpty) {
          _controllers[field.key]!.text = draft.address[field.key] ?? '';
        }
      }
      _revalidate();
    });
  }

  @override
  void dispose() {
    _inlineDebounce?.cancel();
    for (final c in _controllers.values) {
      c.dispose();
    }
    for (final c in _retiredControllers) {
      c.dispose();
    }
    super.dispose();
  }

  void _revalidate() {
    final config = _config;
    _ensureControllersFor(config);
    final draft = ref.read(personalDetailsProvider);
    final address = <String, String>{};
    var valid = true;
    for (final field in config.addressFields) {
      final value = _controllers[field.key]!.text;
      final error = Validators.validateField(
        value: value,
        required: field.required,
        pattern: field.pattern,
        patternError: field.patternError,
      );
      _errors[field.key] = error;
      if (error != null) valid = false;
      if (value.trim().isNotEmpty) address[field.key] = value.trim();
    }
    if (mounted) setState(() => _addressValid = valid);
    ref.read(personalDetailsProvider.notifier).setAddressValid(valid);
    if (valid) {
      ref
          .read(personalDetailsProvider.notifier)
          .update(draft.copyWith(address: address));
    }
  }

  void _onInlineAddressChanged(String value, CountryConfig config) {
    _revalidate();
    _inlineDebounce?.cancel();
    final trimmed = value.trim();
    if (trimmed.length < 2) {
      if (_inlineSuggestions.isNotEmpty || _loadingInlineSuggestions) {
        setState(() {
          _inlineSuggestions = const [];
          _loadingInlineSuggestions = false;
        });
      }
      return;
    }
    setState(() => _loadingInlineSuggestions = true);
    _inlineDebounce = Timer(const Duration(milliseconds: 350), () async {
      final results = await ref
          .read(addressLookupServiceProvider)
          .search(countryIso: config.isoCode, query: trimmed);
      if (!mounted) return;
      if ((_controllers['line1']?.text.trim() ?? '') != trimmed) return;
      setState(() {
        _inlineSuggestions = results;
        _loadingInlineSuggestions = false;
      });
    });
  }

  Future<void> _applySuggestion(
    AddressSuggestion suggestion,
    CountryConfig config,
  ) async {
    _inlineDebounce?.cancel();
    var resolved = suggestion;
    if (suggestion.magicKey != null) {
      resolved = await ref
          .read(addressLookupServiceProvider)
          .resolveSuggestion(suggestion);
      if (!mounted) return;
    }
    final lookup = {
      'line1': resolved.line1,
      'line2': resolved.line2,
      'city': resolved.city,
      'region': resolved.regionOrState,
      'state': resolved.regionOrState,
      'postal_code': resolved.postalCode,
    };
    setState(() {
      _inlineSuggestions = const [];
      _loadingInlineSuggestions = false;
      for (final field in config.addressFields) {
        final value = lookup[field.key];
        if (value != null && value.isNotEmpty) {
          _controllers[field.key]!.text = value;
        }
      }
    });
    _revalidate();
  }

  Future<void> _useCurrentLocation() async {
    if (_locating) return;
    setState(() => _locating = true);
    try {
      final result = await ref
          .read(addressLookupServiceProvider)
          .lookupCurrentLocation();
      if (!mounted) return;
      setState(() => _locating = false);

      if (result.status != DeviceLocationStatus.success ||
          result.suggestion == null) {
        final message = result.errorMessage ?? 'Could not determine location.';
        if (result.status == DeviceLocationStatus.permissionDeniedForever) {
          await showDialog<void>(
            context: context,
            builder: (dialogContext) => AlertDialog(
              title: const Text('Location Permission Required'),
              content: Text(message),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext),
                  child: const Text('Cancel'),
                ),
                FilledButton(
                  onPressed: () async {
                    Navigator.pop(dialogContext);
                    await Geolocator.openAppSettings();
                  },
                  child: const Text('Open Settings'),
                ),
              ],
            ),
          );
        } else {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text(message)));
        }
        return;
      }

      final suggestion = result.suggestion!;
      final currentConfig = _config;
      if (suggestion.countryIso.toUpperCase() !=
          currentConfig.isoCode.toUpperCase()) {
        final countries = ref.read(allCountriesProvider);
        final matchedCountry = countries
            .where(
              (c) =>
                  c.isoCode.toUpperCase() ==
                  suggestion.countryIso.toUpperCase(),
            )
            .firstOrNull;
        if (matchedCountry != null && mounted) {
          final switchCountry = await showDialog<bool>(
            context: context,
            builder: (dialogContext) => AlertDialog(
              title: Text(
                'Detected ${matchedCountry.flagEmoji} ${matchedCountry.name}',
              ),
              content: Text(
                'Your device location appears to be in ${matchedCountry.name} (${suggestion.line1}, ${suggestion.displaySubtitle}), while your Country of Residence is set to ${currentConfig.name}.\n\nSwitch Country of Residence to ${matchedCountry.name} and fill this address?',
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext, false),
                  child: Text('Keep ${currentConfig.name}'),
                ),
                FilledButton(
                  onPressed: () => Navigator.pop(dialogContext, true),
                  child: Text('Use ${matchedCountry.name}'),
                ),
              ],
            ),
          );
          if (switchCountry == true && mounted) {
            final draft = ref.read(personalDetailsProvider);
            ref
                .read(personalDetailsProvider.notifier)
                .update(
                  draft.copyWith(
                    countryOfResidenceIso: matchedCountry.isoCode,
                    address: const {},
                  ),
                );
            _ensureControllersFor(matchedCountry);
            await _applySuggestion(suggestion, matchedCountry);
            return;
          }
          return;
        }
      }

      await _applySuggestion(suggestion, currentConfig);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Filled address from device location (${suggestion.line1}).',
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not read device location: $e')),
        );
      }
    } finally {
      if (mounted && _locating) {
        setState(() => _locating = false);
      }
    }
  }

  Future<void> _lookupAddress() async {
    final config = _config;
    final initialQuery = [
      _controllers['line1']?.text.trim() ?? '',
      _controllers['postal_code']?.text.trim() ?? '',
      _controllers['city']?.text.trim() ?? '',
    ].firstWhere((s) => s.isNotEmpty, orElse: () => '');

    setState(() => _lookingUp = true);
    final lookupService = ref.read(addressLookupServiceProvider);
    final initialResults = await lookupService.search(
      countryIso: config.isoCode,
      query: initialQuery,
    );
    if (!mounted) return;
    setState(() => _lookingUp = false);

    final selected = await showModalBottomSheet<AddressSuggestion>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.card,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppRadius.card),
        ),
      ),
      builder: (_) => _AddressSearchSheet(
        country: config,
        initialQuery: initialQuery,
        initialResults: initialResults,
        lookupService: lookupService,
      ),
    );
    if (selected != null && mounted) {
      _applySuggestion(selected, config);
    }
  }

  @override
  Widget build(BuildContext context) {
    final draft = ref.watch(personalDetailsProvider);
    final config = _resolveResidenceConfig(ref, draft);
    _ensureControllersFor(config);

    return AppScaffold(
      title: AppStrings.detailsAddressTitle,
      scrollable: true,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          StepIndicator(
            currentStep: 2,
            totalSteps: 3,
            onBack: () => context.go('/onboarding/details/identity'),
          ),
          const SizedBox(height: AppSpace.md),
          Text(
            '${config.flagEmoji} ${config.name}',
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: AppFontSize.f13,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: AppSpace.lg),
          if (config.addressLookupEnabled) ...[
            AppButton(
              label: '${AppStrings.detailsAddressLookup} (${config.name})',
              variant: AppButtonVariant.outline,
              isLoading: _lookingUp,
              icon: Icons.search_rounded,
              onPressed: _lookupAddress,
            ),
            const SizedBox(height: AppSpace.sm),
            AppButton(
              label: 'Use current device location',
              variant: AppButtonVariant.outline,
              isLoading: _locating,
              icon: Icons.my_location_rounded,
              onPressed: _useCurrentLocation,
            ),
            const SizedBox(height: AppSpace.lg),
            const Divider(),
            const SizedBox(height: AppSpace.lg),
          ],
          for (final field in config.addressFields) ...[
            AppTextField(
              key: ValueKey('${config.isoCode}_${field.key}'),
              controller: _controllers[field.key],
              labelText: field.label,
              hintText: field.key == 'line1'
                  ? 'Start typing street or postcode in ${config.name}...'
                  : null,
              keyboardType: field.keyboard,
              textInputAction: TextInputAction.next,
              onChanged: field.key == 'line1'
                  ? (v) => _onInlineAddressChanged(v, config)
                  : (_) => _revalidate(),
              onSubmitted: (_) => FocusScope.of(context).nextFocus(),
              errorText: _submitted ? _errors[field.key] : null,
            ),
            if (field.key == 'line1' &&
                (_loadingInlineSuggestions ||
                    _inlineSuggestions.isNotEmpty)) ...[
              const SizedBox(height: AppSpace.xs),
              Material(
                color: AppColors.card,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppRadius.md),
                  side: const BorderSide(color: AppColors.warmLine),
                ),
                clipBehavior: Clip.antiAlias,
                child: _loadingInlineSuggestions
                    ? const Padding(
                        padding: EdgeInsets.all(AppSpace.md),
                        child: Row(
                          children: [
                            SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            ),
                            SizedBox(width: AppSpace.sm),
                            Text(
                              'Searching addresses...',
                              style: TextStyle(
                                color: AppColors.textSecondary,
                                fontSize: AppFontSize.f12,
                              ),
                            ),
                          ],
                        ),
                      )
                    : ConstrainedBox(
                        constraints: const BoxConstraints(maxHeight: 280),
                        child: ListView.separated(
                          shrinkWrap: true,
                          padding: EdgeInsets.zero,
                          itemCount: _inlineSuggestions.length > 10
                              ? 10
                              : _inlineSuggestions.length,
                          separatorBuilder: (_, _) => const Divider(height: 1),
                          itemBuilder: (_, i) => ListTile(
                            dense: true,
                            leading: const Icon(
                              Icons.location_on_outlined,
                              color: AppColors.primary,
                              size: 20,
                            ),
                            title: Text(
                              _inlineSuggestions[i].line1,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                color: AppColors.textPrimary,
                                fontSize: AppFontSize.f13,
                              ),
                            ),
                            subtitle: Text(
                              _inlineSuggestions[i].displaySubtitle,
                              style: const TextStyle(
                                color: AppColors.textSecondary,
                                fontSize: AppFontSize.f12,
                              ),
                            ),
                            onTap: () =>
                                _applySuggestion(_inlineSuggestions[i], config),
                          ),
                        ),
                      ),
              ),
            ],
            const SizedBox(height: AppSpace.lg),
          ],
          const SizedBox(height: AppSpace.md),
          AppButton(
            label: 'Continue',
            onPressed: _addressValid
                ? () {
                    _submitted = true;
                    _revalidate();
                    if (_addressValid) {
                      context.go('/onboarding/details/confirm');
                    }
                  }
                : () {
                    setState(() => _submitted = true);
                    _revalidate();
                  },
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Step 3 — Confirm
// ---------------------------------------------------------------------------

class _ConfirmStep extends ConsumerStatefulWidget {
  const _ConfirmStep();

  @override
  ConsumerState<_ConfirmStep> createState() => _ConfirmStepState();
}

class _ConfirmStepState extends ConsumerState<_ConfirmStep> {
  bool _checked = false;
  bool _isSubmitting = false;

  @override
  Widget build(BuildContext context) {
    final details = ref.watch(personalDetailsProvider);
    final countries = ref.watch(allCountriesProvider);
    final config = _resolveResidenceConfig(ref, details);

    String countryName(String? iso) {
      for (final c in countries) {
        if (c.isoCode == iso) return c.name;
      }
      return iso ?? '—';
    }

    return AppScaffold(
      title: AppStrings.detailsConfirmTitle,
      scrollable: true,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const StepIndicator(currentStep: 3, totalSteps: 3),
          const SizedBox(height: AppSpace.xl),
          _SummaryCard(
            title: AppStrings.detailsIdentityTitle,
            rows: [
              ('Name', '${details.firstName} ${details.lastName}'),
              (
                'Date of birth',
                details.dateOfBirth == null
                    ? '—'
                    : DateFormat('d MMMM y').format(details.dateOfBirth!),
              ),
              ('Nationality', countryName(details.nationalityIso)),
              ('Residence', countryName(details.countryOfResidenceIso)),
            ],
            onEdit: () => context.go('/onboarding/details/identity'),
          ),
          const SizedBox(height: AppSpace.lg),
          _SummaryCard(
            title: AppStrings.detailsAddressTitle,
            rows: [
              for (final field in config.addressFields)
                (
                  field.label,
                  details.address[field.key]?.isNotEmpty == true
                      ? details.address[field.key]!
                      : '—',
                ),
            ],
            onEdit: () => context.go('/onboarding/details/address'),
          ),
          const SizedBox(height: AppSpace.xl),
          InkWell(
            onTap: () => setState(() => _checked = !_checked),
            borderRadius: BorderRadius.circular(AppRadius.md),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Checkbox(
                  value: _checked,
                  onChanged: (v) => setState(() => _checked = v ?? false),
                ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(top: AppSpace.sm),
                    child: Text(
                      AppStrings.detailsConfirmCheckbox,
                      style: AppText.body,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpace.xl),
          AppButton(
            label: 'Continue',
            isLoading: _isSubmitting,
            onPressed: _checked
                ? () async {
                    setState(() => _isSubmitting = true);
                    await ref.read(personalDetailsProvider.notifier).submit();
                    if (context.mounted) {
                      context.go('/kyc/document');
                    }
                  }
                : null,
          ),
          const SizedBox(height: AppSpace.sm),
          Text(
            'Next: verify your identity with a photo ID.',
            style: AppText.bodySmall,
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  final String title;
  final List<(String, String)> rows;
  final VoidCallback onEdit;

  const _SummaryCard({
    required this.title,
    required this.rows,
    required this.onEdit,
  });

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text(title, style: AppText.subheading)),
              TextButton(
                onPressed: onEdit,
                child: Text(AppStrings.detailsEdit),
              ),
            ],
          ),
          for (final (label, value) in rows)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpace.xs),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: 110,
                    child: Text(label, style: AppText.bodySmall),
                  ),
                  Expanded(child: Text(value, style: AppText.body)),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _AddressSearchSheet extends StatefulWidget {
  final CountryConfig country;
  final String initialQuery;
  final List<AddressSuggestion> initialResults;
  final AddressLookupService lookupService;

  const _AddressSearchSheet({
    required this.country,
    required this.initialQuery,
    required this.initialResults,
    required this.lookupService,
  });

  @override
  State<_AddressSearchSheet> createState() => _AddressSearchSheetState();
}

class _AddressSearchSheetState extends State<_AddressSearchSheet> {
  late final TextEditingController _searchController = TextEditingController(
    text: widget.initialQuery,
  );
  late List<AddressSuggestion> _results = widget.initialResults;
  Timer? _debounce;
  bool _searching = false;

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _runSearch(String q) async {
    if (!mounted) return;
    setState(() => _searching = true);
    final next = await widget.lookupService.search(
      countryIso: widget.country.isoCode,
      query: q,
    );
    if (!mounted) return;
    setState(() {
      _results = next;
      _searching = false;
    });
  }

  void _onQueryChanged(String q) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 350), () {
      if (mounted) _runSearch(q);
    });
  }

  @override
  Widget build(BuildContext context) {
    final config = widget.country;
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          AppSpace.xl,
          AppSpace.lg,
          AppSpace.xl,
          MediaQuery.viewInsetsOf(context).bottom + AppSpace.lg,
        ),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(context).height * 0.70,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Find ${config.name} address', style: AppText.heading),
              const SizedBox(height: AppSpace.sm),
              AppTextField(
                controller: _searchController,
                labelText: config.isoCode == 'GB'
                    ? 'Type street or postcode (e.g. Baker St, SW1A 1AA)'
                    : config.isoCode == 'NG'
                    ? 'Type street, area, or city (e.g. Adeola Odeku, Lekki, Abuja)'
                    : 'Type street, city, or postal code',
                prefixIcon: Icons.search_rounded,
                textInputAction: TextInputAction.search,
                onChanged: _onQueryChanged,
                onSubmitted: _runSearch,
                suffix: _searchController.text.isNotEmpty
                    ? IconButton(
                        tooltip: 'Clear',
                        icon: const Icon(Icons.close_rounded, size: 18),
                        onPressed: () {
                          _searchController.clear();
                          _runSearch('');
                        },
                      )
                    : null,
              ),
              const SizedBox(height: AppSpace.md),
              if (_searching)
                const Padding(
                  padding: EdgeInsets.all(AppSpace.xl),
                  child: Center(child: CircularProgressIndicator()),
                )
              else if (_results.isEmpty)
                Padding(
                  padding: const EdgeInsets.all(AppSpace.lg),
                  child: Text(
                    'No matches found for "${_searchController.text.trim()}" in ${config.name}. Keep typing or enter your address manually.',
                    style: AppText.body,
                  ),
                )
              else
                Flexible(
                  child: ListView.separated(
                    shrinkWrap: true,
                    itemCount: _results.length,
                    separatorBuilder: (_, _) => const Divider(height: 1),
                    itemBuilder: (_, index) {
                      final item = _results[index];
                      return ListTile(
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: AppSpace.xs,
                          vertical: AppSpace.xxs,
                        ),
                        leading: const Icon(
                          Icons.location_on_outlined,
                          color: AppColors.primary,
                        ),
                        title: Text(
                          item.line1,
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        subtitle: Text(
                          item.displaySubtitle,
                          style: const TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: AppFontSize.f12,
                          ),
                        ),
                        onTap: () => Navigator.of(context).pop(item),
                      );
                    },
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
