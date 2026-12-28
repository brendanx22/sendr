import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/l10n/strings.dart';
import '../../../core/theme/tokens.dart';
import '../../../shared/widgets/app_widgets.dart';
import '../../onboarding/presentation/personal_details_screen.dart'
    show kycDraftProvider;
import '../data/kyc_service.dart';

/// Final KYC outcome. Back is disabled — the only exits are the buttons.
/// Reads the resolved status from [KycService]; falls back to pending UI
/// if the status hasn't landed yet.
class KycResultScreen extends ConsumerStatefulWidget {
  const KycResultScreen({super.key});

  @override
  ConsumerState<KycResultScreen> createState() => _KycResultScreenState();
}

class _KycResultScreenState extends ConsumerState<KycResultScreen> {
  KycStatus? _status;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final status = await ref.read(kycServiceProvider).currentStatus();
    if (mounted) setState(() => _status = status);
  }

  void _goHome() {
    context.go('/');
  }

  void _tryAgain() {
    // Keep entered personal details; restart at document choice.
    ref.read(kycDraftProvider.notifier).reset();
    context.go('/kyc/document');
  }

  @override
  Widget build(BuildContext context) {
    final status = _status;

    return PopScope(
      canPop: false,
      child: AppScaffold(
        showAppBar: false,
        body: status == null
            ? const Center(child: CircularProgressIndicator())
            : switch (status) {
                KycStatus.approved => _Approved(
                  onSend: _goHome,
                  onHome: _goHome,
                ),
                KycStatus.rejected => _Rejected(
                  onRetry: _tryAgain,
                  onSupport: () => context.go('/support'),
                ),
                KycStatus.needsMoreInfo => _NeedsMoreInfo(
                  onRetry: _tryAgain,
                  onSupport: () => context.go('/support'),
                ),
                _ => const Center(child: CircularProgressIndicator()),
              },
      ),
    );
  }
}

class _Approved extends StatelessWidget {
  final VoidCallback onSend;
  final VoidCallback onHome;

  const _Approved({required this.onSend, required this.onHome});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const Spacer(),
        TweenAnimationBuilder<double>(
          tween: Tween(begin: 0.6, end: 1.0),
          duration: const Duration(milliseconds: 400),
          curve: Curves.easeOutBack,
          builder: (context, scale, child) =>
              Transform.scale(scale: scale, child: child),
          child: Container(
            width: 110,
            height: 110,
            decoration: const BoxDecoration(
              color: AppColors.successSoft,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.check_rounded,
              size: 60,
              color: AppColors.success,
            ),
          ),
        ),
        const SizedBox(height: AppSpace.xxl),
        Text(AppStrings.kycApprovedTitle, style: AppText.display),
        const SizedBox(height: AppSpace.lg),
        _UnlockedList(),
        const Spacer(),
        AppButton(label: AppStrings.kycSendMoney, onPressed: onSend),
        const SizedBox(height: AppSpace.md),
        TextButton(onPressed: onHome, child: Text(AppStrings.kycGoHome)),
        const SizedBox(height: AppSpace.xl),
      ],
    );
  }
}

class _UnlockedList extends StatelessWidget {
  const _UnlockedList();

  @override
  Widget build(BuildContext context) {
    const items = [
      'Send money abroad',
      'Add recipients',
      'Higher transfer limits',
    ];
    return Column(
      children: [
        for (final item in items)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpace.xs),
            child: Row(
              children: [
                const Icon(
                  Icons.check_circle_outline,
                  size: 18,
                  color: AppColors.success,
                ),
                const SizedBox(width: AppSpace.md),
                Text(item, style: AppText.body),
              ],
            ),
          ),
      ],
    );
  }
}

class _Rejected extends StatelessWidget {
  final VoidCallback onRetry;
  final VoidCallback onSupport;

  const _Rejected({required this.onRetry, required this.onSupport});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const Spacer(),
        Container(
          width: 110,
          height: 110,
          decoration: BoxDecoration(
            color: AppColors.error.withValues(alpha: 0.1),
            shape: BoxShape.circle,
          ),
          child: const Icon(
            Icons.error_outline_rounded,
            size: 56,
            color: AppColors.error,
          ),
        ),
        const SizedBox(height: AppSpace.xxl),
        Text(AppStrings.kycRejectedTitle, style: AppText.display),
        const SizedBox(height: AppSpace.lg),
        Text(
          'Reason: The document image was unreadable.\n\n'
          'Tips: use even lighting, avoid glare, and make sure all four '
          'corners of the document are inside the frame.',
          style: AppText.body,
          textAlign: TextAlign.center,
        ),
        const Spacer(),
        AppButton(label: AppStrings.kycTryAgain, onPressed: onRetry),
        const SizedBox(height: AppSpace.md),
        TextButton(
          onPressed: onSupport,
          child: Text(AppStrings.kycContactSupport),
        ),
        const SizedBox(height: AppSpace.xl),
      ],
    );
  }
}

class _NeedsMoreInfo extends StatelessWidget {
  final VoidCallback onRetry;
  final VoidCallback onSupport;

  const _NeedsMoreInfo({required this.onRetry, required this.onSupport});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const Spacer(),
        Container(
          width: 110,
          height: 110,
          decoration: BoxDecoration(
            color: AppColors.warning.withValues(alpha: 0.12),
            shape: BoxShape.circle,
          ),
          child: const Icon(
            Icons.help_outline_rounded,
            size: 56,
            color: AppColors.warning,
          ),
        ),
        const SizedBox(height: AppSpace.xxl),
        Text(AppStrings.kycNeedsInfoTitle, style: AppText.display),
        const SizedBox(height: AppSpace.lg),
        Text(
          'We need a clearer photo of your document. '
          'Retake it with all corners visible and no glare.',
          style: AppText.body,
          textAlign: TextAlign.center,
        ),
        const Spacer(),
        AppButton(label: AppStrings.kycTryAgain, onPressed: onRetry),
        const SizedBox(height: AppSpace.md),
        TextButton(
          onPressed: onSupport,
          child: Text(AppStrings.kycContactSupport),
        ),
        const SizedBox(height: AppSpace.xl),
      ],
    );
  }
}
