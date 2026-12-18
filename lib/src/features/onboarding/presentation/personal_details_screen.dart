import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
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
import '../data/onboarding_services.dart' show Gender, PersonalDetails, profileServiceProvider;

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
    state = [
      for (final c in state) c == old ? replacement : c,
    ];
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
          draft.countryOfResidenceIso ?? ref.read(countryConfigProvider).isoCode;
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

  CountryConfig get _country => ref.read(countryConfigProvider);

  void _revalidate() {
    final draft = ref.read(personalDetailsProvider);
    final minAge = _country.minAge;
    final valid = Validators.isValidName(_firstName.text) &&
        Validators.isValidName(_lastName.text) &&
        _dob != null &&
        Validators.meetsMinAge(_dob!, minAge) &&
        _nationalityIso != null &&
        _residenceIso != null;
    if (mounted) setState(() => _identityValid = valid);
    ref.read(personalDetailsProvider.notifier).setIdentityValid(valid);
    if (valid) {
      ref.read(personalDetailsProvider.notifier).update(
            draft.copyWith(
              firstName: _firstName.text.trim(),
              lastName: _lastName.text.trim(),
              dateOfBirth: _dob,
              nationalityIso: _nationalityIso,
              countryOfResidenceIso: _residenceIso,
              gender: _gender,
            ),
          );
    }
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
                  suffixIcon: const Icon(Icons.calendar_today_outlined, size: 20),
                ),
                child: Text(
                  _dob == null ? 'Select date' : DateFormat('d MMMM y').format(_dob!),
                ),
              ),
            ),
          ),
          const SizedBox(height: AppSpace.lg),
          DropdownButtonFormField<String>(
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
              setState(() => _residenceIso = v);
              _revalidate();
            },
          ),
          const SizedBox(height: AppSpace.lg),
          DropdownButtonFormField<Gender>(
            initialValue: _gender,
            decoration: const InputDecoration(
              labelText: 'Gender',
            ),
            items: const [
              DropdownMenuItem(value: Gender.male, child: Text('Male')),
              DropdownMenuItem(value: Gender.female, child: Text('Female')),
              DropdownMenuItem(value: Gender.other, child: Text('Prefer not to say')),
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
  final Map<String, String?> _errors = {};
  bool _submitted = false;
  bool _addressValid = false;
  bool _lookingUp = false;

  CountryConfig get _config => ref.read(countryConfigProvider);

  @override
  void initState() {
    super.initState();
    for (final field in _config.addressFields) {
      _controllers[field.key] = TextEditingController();
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final draft = ref.read(personalDetailsProvider);
      for (final field in _config.addressFields) {
        _controllers[field.key]!.text = draft.address[field.key] ?? '';
      }
      _revalidate();
    });
  }

  @override
  void dispose() {
    for (final c in _controllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  void _revalidate() {
    final draft = ref.read(personalDetailsProvider);
    final address = <String, String>{};
    var valid = true;
    for (final field in _config.addressFields) {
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
      ref.read(personalDetailsProvider.notifier).update(
            draft.copyWith(address: address),
          );
    }
  }

  Future<void> _lookupAddress() async {
    // Mock postcode/address lookup — fills fields from config keys.
    setState(() => _lookingUp = true);
    await Future.delayed(const Duration(milliseconds: 900));
    if (!mounted) return;
    setState(() {
      _lookingUp = false;
      final lookup = {
        'line1': '221B Baker Street',
        'line2': '',
        'city': 'London',
        'region': 'Greater London',
        'state': 'Greater London',
        'postal_code': 'NW1 6XE',
      };
      for (final field in _config.addressFields) {
        final value = lookup[field.key];
        if (value != null && value.isNotEmpty) {
          _controllers[field.key]!.text = value;
        }
      }
    });
    _revalidate();
  }

  @override
  Widget build(BuildContext context) {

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
          const SizedBox(height: AppSpace.xl),
          if (_config.addressLookupEnabled) ...[
            AppButton(
              label: AppStrings.detailsAddressLookup,
              variant: AppButtonVariant.outline,
              isLoading: _lookingUp,
              icon: Icons.search_rounded,
              onPressed: _lookupAddress,
            ),
            const SizedBox(height: AppSpace.lg),
            const Divider(),
            const SizedBox(height: AppSpace.lg),
          ],
          for (final field in _config.addressFields) ...[
            AppTextField(
              controller: _controllers[field.key],
              labelText: field.label,
              keyboardType: field.keyboard,
              textInputAction: TextInputAction.next,
              onChanged: (_) => _revalidate(),
              onSubmitted: (_) => FocusScope.of(context).nextFocus(),
              errorText: _submitted ? _errors[field.key] : null,
            ),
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
    final config = ref.watch(countryConfigProvider);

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
                    await ref
                        .read(personalDetailsProvider.notifier)
                        .submit();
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
                  Expanded(
                    child: Text(value, style: AppText.body),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
