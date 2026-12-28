import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/l10n/strings.dart';
import '../../../core/theme/tokens.dart';
import '../../../shared/widgets/app_widgets.dart';
import '../../auth/auth_service.dart';
import '../data/onboarding_services.dart';

/// Optional biometric opt-in shown after PIN creation. Skipped entirely
/// when the device reports biometrics unavailable.
class BiometricScreen extends ConsumerStatefulWidget {
  const BiometricScreen({super.key});

  @override
  ConsumerState<BiometricScreen> createState() => _BiometricScreenState();
}

class _BiometricScreenState extends ConsumerState<BiometricScreen> {
  bool? _available;
  bool _isAuthenticating = false;

  @override
  void initState() {
    super.initState();
    _checkAvailability();
  }

  Future<void> _checkAvailability() async {
    final available =
        await ref.read(biometricServiceProvider).isAvailable();
    if (!mounted) return;
    setState(() => _available = available);
    // No biometrics → skip the screen entirely.
    if (!available) {
      ref.read(authServiceProvider.notifier).completeBiometric();
      context.go('/onboarding/details/identity');
    }
  }

  Future<void> _enable() async {
    setState(() => _isAuthenticating = true);
    await ref
        .read(biometricServiceProvider)
        .authenticate('Confirm it\'s you');
    if (!mounted) return;
    setState(() => _isAuthenticating = false);
    // Failure or cancel → continue without biometrics.
    ref.read(authServiceProvider.notifier).completeBiometric();
    context.go('/onboarding/details/identity');
  }

  void _skip() {
    ref.read(authServiceProvider.notifier).completeBiometric();
    context.go('/onboarding/details/identity');
  }

  @override
  Widget build(BuildContext context) {
    if (_available != true) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return AppScaffold(
      showBackButton: false,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Spacer(),
          Container(
            width: 88,
            height: 88,
            decoration: BoxDecoration(
              color: AppColors.surfaceMuted,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.fingerprint_rounded,
              size: 44,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(height: AppSpace.xxl),
          Text(
            AppStrings.biometricTitle,
            style: AppText.heading,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: AppSpace.sm),
          Text(
            AppStrings.biometricBody,
            style: AppText.body,
            textAlign: TextAlign.center,
          ),
          const Spacer(),
          AppButton(
            label: AppStrings.biometricEnable,
            isLoading: _isAuthenticating,
            onPressed: _enable,
          ),
          const SizedBox(height: AppSpace.lg),
          TextButton(
            onPressed: _skip,
            child: Text(AppStrings.biometricSkip),
          ),
          const SizedBox(height: AppSpace.xl),
        ],
      ),
    );
  }
}
