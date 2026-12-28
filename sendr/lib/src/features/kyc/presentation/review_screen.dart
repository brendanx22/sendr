import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/l10n/strings.dart';
import '../../../core/theme/tokens.dart';
import '../../../shared/widgets/app_widgets.dart';
import '../../onboarding/presentation/personal_details_screen.dart'
    show kycDraftProvider;
import '../data/kyc_service.dart';

extension _FirstOrNull<T> on Iterable<T> {
  T? get firstOrNull {
    final it = iterator;
    return it.moveNext() ? it.current : null;
  }
}

/// Review every capture before submitting. Retake routes back to the right
/// capture screen; missing required captures block submission.
class ReviewScreen extends ConsumerWidget {
  const ReviewScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final captures = ref.watch(kycDraftProvider);
    final draft = ref.read(kycDraftProvider.notifier);
    final docType = draft.selectedDoc;
    final needsBack = docType?.requiresBack ?? false;

    final docCaptures = captures.where((c) => !c.isSelfie).toList();
    final selfie = captures.where((c) => c.isSelfie).toList();
    final hasFront = docCaptures.any((c) => c.side == DocSide.front);
    final hasBack = docCaptures.any((c) => c.side == DocSide.back);
    final hasSelfie = selfie.isNotEmpty;
    final complete = hasFront && hasSelfie && (!needsBack || hasBack);

    return AppScaffold(
      title: AppStrings.kycReviewTitle,
      scrollable: true,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _CaptureRow(
            label: 'Document — front',
            capture: docCaptures
                .where((c) => c.side == DocSide.front)
                .firstOrNull,
            onRetake: () => context.go('/kyc/capture/front'),
          ),
          if (needsBack)
            _CaptureRow(
              label: 'Document — back',
              capture: docCaptures
                  .where((c) => c.side == DocSide.back)
                  .firstOrNull,
              onRetake: () => context.go('/kyc/capture/back'),
            ),
          _CaptureRow(
            label: 'Selfie',
            capture: selfie.firstOrNull,
            onRetake: () => context.go('/kyc/selfie'),
          ),
          const SizedBox(height: AppSpace.xl),
          if (!complete)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpace.lg),
              child: Text(
                'Capture every item above before submitting.',
                style: AppText.bodySmall.copyWith(color: AppColors.error),
              ),
            ),
          AppButton(
            label: AppStrings.kycSubmit,
            onPressed: complete ? () => context.go('/kyc/uploading') : null,
          ),
        ],
      ),
    );
  }
}

class _CaptureRow extends StatelessWidget {
  final String label;
  final KycCapture? capture;
  final VoidCallback onRetake;

  const _CaptureRow({
    required this.label,
    required this.capture,
    required this.onRetake,
  });

  @override
  Widget build(BuildContext context) {
    final captured = capture != null;
    return AppCard(
      child: Row(
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              color: AppColors.surfaceMuted,
              borderRadius: BorderRadius.circular(AppRadius.md),
            ),
            child: Icon(
              captured
                  ? Icons.check_circle_rounded
                  : Icons.photo_camera_outlined,
              color: captured ? AppColors.success : AppColors.textHint,
            ),
          ),
          const SizedBox(width: AppSpace.lg),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: AppText.subheading),
                Text(
                  captured ? 'Captured' : 'Not captured yet',
                  style: AppText.bodySmall,
                ),
              ],
            ),
          ),
          TextButton(
            onPressed: onRetake,
            child: Text(captured ? AppStrings.kycRetake : 'Capture'),
          ),
        ],
      ),
    );
  }
}
