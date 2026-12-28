import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/tokens.dart';
import '../../shared/widgets/app_widgets.dart';
import 'auth_service.dart';

class KycScreen extends ConsumerWidget {
  const KycScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authServiceProvider);

    return AppScaffold(
      title: 'Identity Verification',
      titleStyle: const TextStyle(
        color: AppColors.textPrimary,
        fontSize: AppFontSize.f18,
        fontWeight: FontWeight.w800,
      ),
      padding: EdgeInsets.zero,
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(AppSpace.xxl),
          child: switch (authState.kycStatus) {
            KycStatus.notStarted => _buildIntro(context),
            KycStatus.inProgress ||
            KycStatus.pending => _buildPending(context, ref),
            KycStatus.rejected ||
            KycStatus.needsMoreInfo => _buildRejected(context, ref),
            KycStatus.approved => _buildApproved(context),
          },
        ),
      ),
    );
  }

  Widget _buildIntro(BuildContext context) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Container(
          width: 120,
          height: 120,
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [AppColors.primary, AppColors.primaryDark],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: AppColors.primary.withValues(alpha: 0.22),
                blurRadius: 30,
                offset: const Offset(0, 18),
              ),
            ],
          ),
          child: const Icon(
            Icons.verified_user_rounded,
            color: AppColors.textOnDark,
            size: 56,
          ),
        ),
        const SizedBox(height: AppSpace.xxxl),
        const Text(
          'Verify your identity',
          style: TextStyle(
            color: AppColors.textPrimary,
            fontSize: AppFontSize.f24,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: AppSpace.md),
        const Text(
          'Complete identity verification to start sending money and unlock all features.',
          style: TextStyle(
            color: AppColors.textSecondary,
            fontSize: AppFontSize.f14,
            fontWeight: FontWeight.w500,
            height: 1.4,
          ),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: AppSpace.xxxl),
        AppButton(
          label: 'Start Verification',
          height: 56,
          onPressed: () => context.push('/kyc/document'),
        ),
      ],
    );
  }

  Widget _buildPending(BuildContext context, WidgetRef ref) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Container(
          width: 96,
          height: 96,
          decoration: BoxDecoration(
            color: AppColors.primary.withValues(alpha: 0.08),
            shape: BoxShape.circle,
          ),
          child: const Padding(
            padding: EdgeInsets.all(AppSpace.xxl),
            child: CircularProgressIndicator(
              strokeWidth: 3,
              valueColor: AlwaysStoppedAnimation<Color>(AppColors.primary),
            ),
          ),
        ),
        const SizedBox(height: AppSpace.xxxl),
        const Text(
          'Verifying your identity...',
          style: TextStyle(
            color: AppColors.textPrimary,
            fontSize: AppFontSize.f24,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: AppSpace.md),
        const Text(
          'This usually takes a few minutes. We\'ll notify you once verification is complete.',
          style: TextStyle(
            color: AppColors.textSecondary,
            fontSize: AppFontSize.f14,
            fontWeight: FontWeight.w500,
            height: 1.4,
          ),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: AppSpace.xxl),
        AppCard(
          child: Column(
            children: [
              _PendingStep(
                icon: Icons.badge_rounded,
                label: 'ID document check',
                done: true,
              ),
              const SizedBox(height: AppSpace.lg),
              _PendingStep(
                icon: Icons.face_retouching_natural_rounded,
                label: 'Selfie match',
                done: true,
              ),
              const SizedBox(height: AppSpace.lg),
              _PendingStep(
                icon: Icons.home_work_rounded,
                label: 'Address verification',
                done: false,
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpace.xxl),
        AppButton(
          label: 'Complete demo review',
          height: 56,
          onPressed: () async {
            await ref.read(authServiceProvider.notifier).approveDemoKyc();
            if (context.mounted) context.go('/account-created');
          },
        ),
        const SizedBox(height: AppSpace.md),
        TextButton(
          onPressed: () async {
            await ref.read(authServiceProvider.notifier).rejectDemoKyc();
          },
          child: const Text('Simulate rejection (demo)'),
        ),
      ],
    );
  }

  Widget _buildRejected(BuildContext context, WidgetRef ref) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Container(
          width: 120,
          height: 120,
          decoration: BoxDecoration(
            color: AppColors.error.withValues(alpha: 0.1),
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: AppColors.error.withValues(alpha: 0.22),
                blurRadius: 30,
                offset: const Offset(0, 18),
              ),
            ],
          ),
          child: const Icon(
            Icons.cancel_rounded,
            color: AppColors.error,
            size: 64,
          ),
        ),
        const SizedBox(height: AppSpace.xxxl),
        const Text(
          'Verification unsuccessful',
          style: TextStyle(
            color: AppColors.textPrimary,
            fontSize: AppFontSize.f24,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: AppSpace.md),
        const Text(
          'We couldn\'t verify your identity with the documents provided. '
          'Please check that your ID photos are clear and try again.',
          style: TextStyle(
            color: AppColors.textSecondary,
            fontSize: AppFontSize.f14,
            fontWeight: FontWeight.w500,
            height: 1.4,
          ),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: AppSpace.xxxl),
        AppButton(
          label: 'Try again',
          height: 56,
          onPressed: () async {
            await ref.read(authServiceProvider.notifier).restartKyc();
            if (context.mounted) context.go('/kyc/document');
          },
        ),
        const SizedBox(height: AppSpace.md),
        AppButton(
          label: 'Contact support',
          variant: AppButtonVariant.outline,
          height: 56,
          onPressed: () => context.push('/support'),
        ),
      ],
    );
  }

  Widget _buildApproved(BuildContext context) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Container(
          width: 120,
          height: 120,
          decoration: BoxDecoration(
            color: AppColors.success.withValues(alpha: 0.1),
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: AppColors.success.withValues(alpha: 0.22),
                blurRadius: 30,
                offset: const Offset(0, 18),
              ),
            ],
          ),
          child: const Icon(
            Icons.check_circle_rounded,
            color: AppColors.success,
            size: 64,
          ),
        ),
        const SizedBox(height: AppSpace.xxxl),
        const Text(
          'Identity Verified!',
          style: TextStyle(
            color: AppColors.textPrimary,
            fontSize: AppFontSize.f24,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: AppSpace.md),
        const Text(
          'Your identity has been successfully verified. You can now use all features.',
          style: TextStyle(
            color: AppColors.textSecondary,
            fontSize: AppFontSize.f14,
            fontWeight: FontWeight.w500,
            height: 1.4,
          ),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: AppSpace.xxxl),
        AppButton(
          label: 'Continue',
          height: 56,
          onPressed: () => context.go('/account-created'),
        ),
      ],
    );
  }
}

class _PendingStep extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool done;

  const _PendingStep({
    required this.icon,
    required this.label,
    required this.done,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: done
                ? AppColors.success.withValues(alpha: 0.12)
                : AppColors.surfaceMuted,
            shape: BoxShape.circle,
          ),
          child: Icon(
            done ? Icons.check_rounded : Icons.schedule_rounded,
            size: 18,
            color: done ? AppColors.success : AppColors.textHint,
          ),
        ),
        const SizedBox(width: AppSpace.md),
        Expanded(
          child: Text(
            label,
            style: TextStyle(
              color: done ? AppColors.textPrimary : AppColors.textSecondary,
              fontSize: AppFontSize.f14,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        if (!done)
          const SizedBox(
            width: 16,
            height: 16,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              valueColor: AlwaysStoppedAnimation<Color>(AppColors.primary),
            ),
          ),
      ],
    );
  }
}
