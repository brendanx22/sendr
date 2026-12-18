import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/l10n/strings.dart';
import '../../../core/theme/tokens.dart';
import '../../../shared/widgets/app_widgets.dart';
import '../../auth/auth_service.dart' as auth;
import '../data/kyc_service.dart';

/// Minimal "we're checking" screen. Watches the KYC status stream and
/// routes to the result screen when it resolves; user can leave to explore.
class KycPendingScreen extends ConsumerStatefulWidget {
  const KycPendingScreen({super.key});

  @override
  ConsumerState<KycPendingScreen> createState() => _KycPendingScreenState();
}

class _KycPendingScreenState extends ConsumerState<KycPendingScreen>
    with SingleTickerProviderStateMixin {
  StreamSubscription<KycStatus>? _sub;
  late final AnimationController _pulse;

  @override
  void initState() {
    super.initState();
    _pulse = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat();
    _sub = ref.read(kycServiceProvider).watchStatus().listen((status) {
      if (status == KycStatus.approved ||
          status == KycStatus.rejected ||
          status == KycStatus.needsMoreInfo) {
        _goResult(status);
      }
    });
    // Re-check on resume in case the stream event was missed.
    WidgetsBinding.instance.addPostFrameCallback((_) => _poll());
  }

  Future<void> _poll() async {
    final status = await ref.read(kycServiceProvider).currentStatus();
    if (!mounted) return;
    if (status == KycStatus.approved ||
        status == KycStatus.rejected ||
        status == KycStatus.needsMoreInfo) {
      _goResult(status);
    }
  }

  void _goResult(KycStatus status) {
    if (!mounted) return;
    // Map to the legacy AuthState KYC status so the rest of the app agrees.
    ref.read(auth.authServiceProvider.notifier).setKycStatus(_toLegacy(status));
    context.go('/kyc/result');
  }

  @override
  void dispose() {
    _sub?.cancel();
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AppScaffold(
      showAppBar: false,
      body: Column(
        children: [
          const Spacer(),
          AnimatedBuilder(
            animation: _pulse,
            builder: (context, child) {
              final t = _pulse.value;
              return Container(
                width: 120,
                height: 120,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.primary.withValues(
                    alpha: 0.08 + 0.08 * (1 - (t - 0.5).abs() * 2),
                  ),
                ),
                child: const Icon(
                  Icons.verified_user_outlined,
                  size: 56,
                  color: AppColors.primary,
                ),
              );
            },
          ),
          const SizedBox(height: AppSpace.xxl),
          Text(
            AppStrings.kycPendingTitle,
            style: AppText.heading,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: AppSpace.sm),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpace.xxxl),
            child: Text(
              AppStrings.kycPendingBody,
              style: AppText.body,
              textAlign: TextAlign.center,
            ),
          ),
          const Spacer(),
          AppButton(
            label: AppStrings.kycPendingExplore,
            variant: AppButtonVariant.outline,
            onPressed: () => context.go('/'),
          ),
          TextButton(
            onPressed: () => context.go('/support'),
            child: Text(AppStrings.kycPendingHelp),
          ),
          const SizedBox(height: AppSpace.xl),
        ],
      ),
    );
  }
}

auth.KycStatus _toLegacy(KycStatus status) => switch (status) {
      KycStatus.approved => auth.KycStatus.approved,
      KycStatus.rejected || KycStatus.needsMoreInfo => auth.KycStatus.rejected,
      _ => auth.KycStatus.pending,
    };
