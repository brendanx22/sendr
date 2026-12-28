import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/config/country_config.dart';
import '../../../core/l10n/strings.dart';
import '../../../core/theme/tokens.dart';
import '../../../shared/widgets/app_widgets.dart';
import '../../onboarding/presentation/personal_details_screen.dart'
    show kycDraftProvider;

/// Step: choose which document to verify. Options come entirely from the
/// selected country's config — nothing is hardcoded.
class DocumentSelectScreen extends ConsumerStatefulWidget {
  const DocumentSelectScreen({super.key});

  @override
  ConsumerState<DocumentSelectScreen> createState() =>
      _DocumentSelectScreenState();
}

class _DocumentSelectScreenState extends ConsumerState<DocumentSelectScreen> {
  IdType? _selected;
  final _idNumberController = TextEditingController();
  String? _idNumberError;
  bool _submitted = false;

  @override
  void dispose() {
    _idNumberController.dispose();
    super.dispose();
  }

  void _continue() {
    setState(() => _submitted = true);
    final type = _selected;
    if (type == null) return;
    if (type.requiresIdNumber) {
      final value = _idNumberController.text.trim();
      final pattern = type.idNumberPattern;
      if (pattern != null && !pattern.hasMatch(value)) {
        setState(() => _idNumberError = 'Enter a valid ${type.idNumberLabel}');
        return;
      }
      if (value.isEmpty) {
        setState(() => _idNumberError = '${type.idNumberLabel} is required');
        return;
      }
    }
    ref
        .read(kycDraftProvider.notifier)
        .selectDocument(type, number: _idNumberController.text.trim());
    context.go('/kyc/capture/front');
  }

  IconData _iconFor(String id) => switch (id) {
        'passport' => Icons.menu_book_rounded,
        'driving_licence' || 'drivers_licence' => Icons.badge_rounded,
        'national_id' || 'state_id' || 'provincial_id' => Icons.credit_card_rounded,
        'residence_permit' => Icons.home_work_rounded,
        'ghana_card' => Icons.badge_outlined,
        'voters_card' || 'voters_id' => Icons.how_to_vote_rounded,
        _ => Icons.badge_rounded,
      };

  @override
  Widget build(BuildContext context) {
    final config = ref.watch(countryConfigProvider);

    return AppScaffold(
      title: AppStrings.kycDocumentTitle,
      scrollable: true,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(AppStrings.kycDocumentPrivacy, style: AppText.bodySmall),
          const SizedBox(height: AppSpace.xl),
          for (final type in config.idTypes) ...[
            _DocTypeCard(
              type: type,
              icon: _iconFor(type.id),
              selected: _selected?.id == type.id,
              onTap: () => setState(() => _selected = type),
            ),
            const SizedBox(height: AppSpace.md),
          ],
          if (_selected?.requiresIdNumber == true) ...[
            const SizedBox(height: AppSpace.md),
            AppTextField(
              controller: _idNumberController,
              labelText: _selected!.idNumberLabel ?? 'ID number',
              keyboardType: TextInputType.number,
              errorText: _submitted ? _idNumberError : null,
              onChanged: (_) => setState(() => _idNumberError = null),
            ),
          ],
          const SizedBox(height: AppSpace.xl),
          AppButton(
            label: 'Continue',
            onPressed: _continue,
          ),
        ],
      ),
    );
  }
}

class _DocTypeCard extends StatelessWidget {
  final IdType type;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  const _DocTypeCard({
    required this.type,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected
          ? AppColors.warmHighlight.withValues(alpha: 0.08)
          : AppColors.surfaceSoft,
      borderRadius: BorderRadius.circular(AppRadius.xl),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.xl),
        child: Container(
          padding: const EdgeInsets.all(AppSpace.xl),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadius.xl),
            border: Border.all(
              color: selected ? AppColors.primary : AppColors.warmLineSoft,
              width: selected ? 1.5 : 1,
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: AppColors.surfaceMuted,
                  borderRadius: BorderRadius.circular(AppRadius.md),
                ),
                child: Icon(icon, color: AppColors.primary),
              ),
              const SizedBox(width: AppSpace.lg),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(type.label, style: AppText.subheading),
                    Text(type.hint, style: AppText.bodySmall),
                  ],
                ),
              ),
              if (selected)
                const Icon(Icons.check_circle_rounded, color: AppColors.primary),
            ],
          ),
        ),
      ),
    );
  }
}
