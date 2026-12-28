import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/config/countries.dart';
import '../../core/config/country_config.dart';
import '../../core/network/api_client.dart';
import '../../core/theme/tokens.dart';

import 'auth_form_ui.dart';
import 'auth_service.dart';

/// Formats a user-entered local or international phone string using the chosen
/// [country] dial code (e.g. `07700 900077` + `GB` -> `+447700900077`,
/// `0801 234 5678` + `NG` -> `+2348012345678`).
String formatPhoneWithDialCode(String raw, CountryConfig country) {
  final stripped = raw.trim().replaceAll(RegExp(r'[\s\-().]'), '');
  if (stripped.isEmpty) return '';
  if (stripped.startsWith('+')) {
    return '+${stripped.substring(1).replaceAll(RegExp(r'\D'), '')}';
  }
  final digitsOnly = stripped.replaceAll(RegExp(r'\D'), '');
  final national = digitsOnly.replaceFirst(RegExp(r'^0+'), '');
  if (national.isEmpty) return '';
  return '${country.dialCode}$national';
}

class SignupScreen extends ConsumerStatefulWidget {
  const SignupScreen({super.key});

  @override
  ConsumerState<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends ConsumerState<SignupScreen> {
  final _detailsFormKey = GlobalKey<FormState>();
  final _securityFormKey = GlobalKey<FormState>();
  final _firstNameController = TextEditingController();
  final _lastNameController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  int _step = 0;
  bool _obscurePassword = true;
  bool _obscureConfirmation = true;
  bool _agreeToTerms = false;
  bool _isLoading = false;
  late CountryConfig _phoneCountry = kCountries.firstWhere(
    (c) => c.isoCode == 'GB',
    orElse: () => kCountries.first,
  );

  @override
  void dispose() {
    _firstNameController.dispose();
    _lastNameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  void _continueToSecurity() {
    if (_detailsFormKey.currentState!.validate()) {
      FocusScope.of(context).unfocus();
      setState(() => _step = 1);
    }
  }

  Future<void> _handleSignup() async {
    if (!_securityFormKey.currentState!.validate() || _isLoading) return;
    if (!_agreeToTerms) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please agree to the terms to continue.')),
      );
      return;
    }

    setState(() => _isLoading = true);
    final formattedPhone = formatPhoneWithDialCode(
      _phoneController.text,
      _phoneCountry,
    );
    try {
      await ref
          .read(authServiceProvider.notifier)
          .signup(
            '${_firstNameController.text.trim()} ${_lastNameController.text.trim()}',
            _emailController.text.trim(),
            formattedPhone,
            _passwordController.text,
            countryIso: _phoneCountry.isoCode,
          );
      if (!mounted) return;
      context.push('/onboarding/country');
    } on ApiException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(error.message)));
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not create your account: $error')),
      );
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _goBack() {
    if (_step == 1) {
      setState(() => _step = 0);
      return;
    }
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/welcome');
    }
  }

  String? _validateName(String? value, String label) {
    if (value == null || value.trim().isEmpty) return 'Enter your $label';
    return null;
  }

  @override
  Widget build(BuildContext context) => AuthPageFrame(
    onBack: _goBack,
    title: _step == 0 ? 'Sign up' : 'Set a password',
    subtitle: '',
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _SignupStepIndicator(step: _step),
        const SizedBox(height: AppSpace.eighteen),
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 280),
          switchInCurve: Curves.easeOutCubic,
          switchOutCurve: Curves.easeInCubic,
          transitionBuilder: (child, animation) => FadeTransition(
            opacity: animation,
            child: SlideTransition(
              position: Tween<Offset>(
                begin: const Offset(.04, 0),
                end: Offset.zero,
              ).animate(animation),
              child: child,
            ),
          ),
          child: _step == 0 ? _buildDetailsStep() : _buildSecurityStep(),
        ),
        const SizedBox(height: AppSpace.fourteen),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Flexible(
              child: Text(
                'Already have an account?',
                style: TextStyle(
                  color: authMutedTextColor,
                  fontSize: AppFontSize.f11,
                ),
              ),
            ),
            TextButton(
              onPressed: () => context.push('/login'),
              style: TextButton.styleFrom(
                foregroundColor: authAccentColor,
                padding: const EdgeInsets.symmetric(horizontal: AppSpace.xs),
                minimumSize: const Size(0, 32),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: const Text(
                'Sign in',
                style: TextStyle(fontSize: AppFontSize.f11),
              ),
            ),
          ],
        ),
      ],
    ),
  );

  Widget _buildDetailsStep() => Form(
    key: _detailsFormKey,
    autovalidateMode: AutovalidateMode.onUserInteraction,
    child: Column(
      key: const ValueKey('signup-details'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _ReferralBanner(
          code: (GoRouterState.of(context).extra as String?)?.trim(),
        ),
        AuthTextField(
          controller: _firstNameController,
          label: 'First name',
          hint: 'As on your ID',
          icon: Icons.person_outline_rounded,
          textInputAction: TextInputAction.next,
          autofillHints: const [AutofillHints.givenName],
          validator: (value) => _validateName(value, 'first name'),
        ),
        const SizedBox(height: AppSpace.fourteen),
        AuthTextField(
          controller: _lastNameController,
          label: 'Last name',
          hint: 'As on your ID',
          icon: Icons.person_outline_rounded,
          textInputAction: TextInputAction.next,
          autofillHints: const [AutofillHints.familyName],
          validator: (value) => _validateName(value, 'last name'),
        ),
        const SizedBox(height: AppSpace.fourteen),
        AuthTextField(
          controller: _emailController,
          label: 'Email address',
          hint: 'you@example.com',
          icon: Icons.mail_outline_rounded,
          keyboardType: TextInputType.emailAddress,
          textInputAction: TextInputAction.next,
          autofillHints: const [AutofillHints.email],
          validator: _validateEmail,
        ),
        const SizedBox(height: AppSpace.fourteen),
        AuthTextField(
          controller: _phoneController,
          label: 'Phone number',
          hint: _phoneCountry.isoCode == 'NG'
              ? '801 234 5678'
              : _phoneCountry.isoCode == 'GB'
              ? '7700 900077'
              : 'Phone number',
          icon: Icons.phone_outlined,
          keyboardType: TextInputType.phone,
          textInputAction: TextInputAction.done,
          autofillHints: const [AutofillHints.telephoneNumber],
          prefixConstraints: const BoxConstraints(minWidth: 88, minHeight: 34),
          prefixWidget: InkWell(
            key: const Key('phone-country-selector'),
            onTap: _showPhoneCountryPicker,
            borderRadius: BorderRadius.circular(AppRadius.sm),
            child: Padding(
              padding: const EdgeInsets.only(right: AppSpace.sm),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    _phoneCountry.flagEmoji,
                    style: const TextStyle(fontSize: 16),
                  ),
                  const SizedBox(width: AppSpace.xxs),
                  Text(
                    _phoneCountry.dialCode,
                    style: const TextStyle(
                      color: AppColors.authText,
                      fontSize: AppFontSize.f13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const Icon(
                    Icons.arrow_drop_down_rounded,
                    color: AppColors.authIcon,
                    size: 18,
                  ),
                  Container(
                    width: 1,
                    height: 16,
                    color: AppColors.authFieldBorder,
                  ),
                ],
              ),
            ),
          ),
          validator: (value) {
            final formatted = formatPhoneWithDialCode(
              value ?? '',
              _phoneCountry,
            );
            if (!RegExp(r'^\+[1-9]\d{6,14}$').hasMatch(formatted)) {
              return 'Enter a valid phone number (${_phoneCountry.dialCode})';
            }
            return null;
          },
        ),
        const SizedBox(height: AppSpace.xl),
        AuthPrimaryButton(label: 'Continue', onPressed: _continueToSecurity),
      ],
    ),
  );

  Widget _buildSecurityStep() => Form(
    key: _securityFormKey,
    autovalidateMode: AutovalidateMode.onUserInteraction,
    child: Column(
      key: const ValueKey('signup-security'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AuthTextField(
          controller: _passwordController,
          label: 'Password',
          hint: 'At least 8 characters',
          icon: Icons.lock_outline_rounded,
          textInputAction: TextInputAction.next,
          autofillHints: const [AutofillHints.newPassword],
          obscureText: _obscurePassword,
          onToggleVisibility: () =>
              setState(() => _obscurePassword = !_obscurePassword),
          validator: (value) => value == null || value.length < 8
              ? 'Use at least 8 characters'
              : null,
        ),
        const SizedBox(height: AppSpace.fourteen),
        AuthTextField(
          controller: _confirmPasswordController,
          label: 'Confirm password',
          hint: 'Enter the same password again',
          icon: Icons.lock_outline_rounded,
          textInputAction: TextInputAction.done,
          autofillHints: const [AutofillHints.newPassword],
          obscureText: _obscureConfirmation,
          onToggleVisibility: () =>
              setState(() => _obscureConfirmation = !_obscureConfirmation),
          validator: (value) {
            if (value == null || value.isEmpty) return 'Confirm your password';
            if (value != _passwordController.text) {
              return 'Passwords do not match';
            }
            return null;
          },
        ),
        const SizedBox(height: AppSpace.fourteen),
        _TermsAgreement(
          agreed: _agreeToTerms,
          onChanged: (value) => setState(() => _agreeToTerms = value),
        ),
        const SizedBox(height: AppSpace.md),
        AuthPrimaryButton(
          label: 'Create account',
          isLoading: _isLoading,
          onPressed: _handleSignup,
        ),
        const SizedBox(height: AppSpace.sm),
        TextButton.icon(
          onPressed: _isLoading ? null : () => setState(() => _step = 0),
          style: TextButton.styleFrom(foregroundColor: authAccentColor),
          icon: const Icon(Icons.arrow_back_rounded, size: 18),
          label: const Text('Back to details'),
        ),
      ],
    ),
  );

  String? _validateEmail(String? value) {
    final email = value?.trim() ?? '';
    if (email.isEmpty) return 'Enter your email address';
    if (!email.contains('@') || !email.contains('.')) {
      return 'Enter a valid email address';
    }
    return null;
  }

  Future<void> _showPhoneCountryPicker() async {
    final selected = await showModalBottomSheet<CountryConfig>(
      context: context,
      backgroundColor: AppColors.card,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppRadius.card),
        ),
      ),
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: AppSpace.lg),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: AppSpace.xl,
                  vertical: AppSpace.sm,
                ),
                child: Text(
                  'Select Country Code',
                  style: TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: AppFontSize.f18,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const Divider(height: 1),
              Flexible(
                child: ListView.builder(
                  shrinkWrap: true,
                  itemCount: kCountries.length,
                  itemBuilder: (context, index) {
                    final country = kCountries[index];
                    final isSelected = country.isoCode == _phoneCountry.isoCode;
                    return ListTile(
                      leading: Text(
                        country.flagEmoji,
                        style: const TextStyle(fontSize: 24),
                      ),
                      title: Text(
                        country.name,
                        style: const TextStyle(
                          color: AppColors.textPrimary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            country.dialCode,
                            style: const TextStyle(
                              color: AppColors.textSecondary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          if (isSelected) ...[
                            const SizedBox(width: AppSpace.sm),
                            const Icon(
                              Icons.check_circle_rounded,
                              color: AppColors.primary,
                              size: 20,
                            ),
                          ],
                        ],
                      ),
                      onTap: () => Navigator.of(sheetContext).pop(country),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
    if (selected != null && mounted) {
      setState(() => _phoneCountry = selected);
    }
  }
}

class _ReferralBanner extends StatelessWidget {
  final String? code;

  const _ReferralBanner({required this.code});

  @override
  Widget build(BuildContext context) {
    if (code == null || code!.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: authAccentColor.withValues(alpha: 0.10),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: authAccentColor.withValues(alpha: 0.35)),
        ),
        child: Row(
          children: [
            Icon(Icons.card_giftcard_rounded, size: 18, color: authAccentColor),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                'Referral applied: ${code!.toUpperCase()}',
                style: TextStyle(
                  color: authAccentColor,
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SignupStepIndicator extends StatelessWidget {
  final int step;

  const _SignupStepIndicator({required this.step});

  @override
  Widget build(BuildContext context) => Row(
    children: [
      _StepDot(number: '1', label: 'Your details', active: true),
      Expanded(
        child: Container(
          height: 1,
          margin: const EdgeInsets.symmetric(horizontal: AppSpace.ten),
          color: step == 1 ? authAccentColor : AppColors.warmLine,
        ),
      ),
      _StepDot(number: '2', label: 'Password', active: step == 1),
    ],
  );
}

class _StepDot extends StatelessWidget {
  final String number;
  final String label;
  final bool active;

  const _StepDot({
    required this.number,
    required this.label,
    required this.active,
  });

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Container(
        width: 25,
        height: 25,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: active ? authAccentColor : AppColors.warmLineSoft,
          shape: BoxShape.circle,
        ),
        child: Text(
          number,
          style: TextStyle(
            color: active ? AppColors.textOnDark : AppColors.authMutedText,
            fontSize: AppFontSize.f12,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
      const SizedBox(width: AppSpace.seven),
      Text(
        label,
        style: TextStyle(
          color: active ? authTextColor : authMutedTextColor,
          fontSize: AppFontSize.f12,
          fontWeight: active ? FontWeight.w700 : FontWeight.w500,
        ),
      ),
    ],
  );
}

class _TermsAgreement extends StatelessWidget {
  final bool agreed;
  final ValueChanged<bool> onChanged;

  const _TermsAgreement({required this.agreed, required this.onChanged});

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Checkbox(
        value: agreed,
        onChanged: (value) => onChanged(value ?? false),
        activeColor: authAccentColor,
        visualDensity: VisualDensity.compact,
        side: const BorderSide(color: AppColors.warmLineStrong),
      ),
      const SizedBox(width: AppSpace.xs),
      Expanded(
        child: Padding(
          padding: const EdgeInsets.only(top: AppSpace.sm),
          child: Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                'I agree to SendR’s',
                style: TextStyle(
                  color: authTextColor,
                  fontSize: AppFontSize.f13,
                ),
              ),
              TextButton(
                onPressed: () => context.push('/terms'),
                style: TextButton.styleFrom(
                  foregroundColor: authAccentColor,
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpace.five,
                  ),
                  minimumSize: const Size(0, 34),
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                child: const Text('Terms'),
              ),
              Text(
                'and',
                style: TextStyle(
                  color: authTextColor,
                  fontSize: AppFontSize.f13,
                ),
              ),
              TextButton(
                onPressed: () => context.push('/privacy'),
                style: TextButton.styleFrom(
                  foregroundColor: authAccentColor,
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpace.five,
                  ),
                  minimumSize: const Size(0, 34),
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                child: const Text('Privacy policy'),
              ),
            ],
          ),
        ),
      ),
    ],
  );
}
