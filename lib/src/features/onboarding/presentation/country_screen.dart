import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/config/country_config.dart';
import '../../../core/l10n/strings.dart';
import '../../../core/theme/tokens.dart';
import '../../../shared/widgets/app_widgets.dart';

/// Country picker — first onboarding step. Live countries are selectable;
/// coming-soon countries open a waitlist sheet.
class CountryScreen extends ConsumerStatefulWidget {
  const CountryScreen({super.key});

  @override
  ConsumerState<CountryScreen> createState() => _CountryScreenState();
}

class _CountryScreenState extends ConsumerState<CountryScreen> {
  final _searchController = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<CountryConfig> get _filtered {
    final countries = ref.read(allCountriesProvider);
    if (_query.isEmpty) return countries;
    final q = _query.toLowerCase();
    return countries
        .where(
          (c) =>
              c.name.toLowerCase().contains(q) ||
              c.isoCode.toLowerCase().contains(q) ||
              c.dialCode.contains(q),
        )
        .toList();
  }

  void _select(CountryConfig country) {
    if (!country.isLive) {
      _showWaitlistSheet(country);
      return;
    }
    ref.read(countryConfigProvider.notifier).select(country);
    context.go('/onboarding/otp');
  }

  void _showWaitlistSheet(CountryConfig country) {
    final emailController = TextEditingController();
    var submitted = false;
    var isSubmitting = false;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.card,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.card)),
      ),
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            return Padding(
              padding: EdgeInsets.only(
                left: AppSpace.xxl,
                right: AppSpace.xxl,
                top: AppSpace.xxl,
                bottom: MediaQuery.of(context).viewInsets.bottom + AppSpace.xxl,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    country.flagEmoji,
                    style: const TextStyle(fontSize: AppFontSize.f32),
                  ),
                  const SizedBox(height: AppSpace.lg),
                  Text(
                    AppStrings.countryWaitlistTitle.replaceAll(
                      '{country}',
                      country.name,
                    ),
                    style: AppText.heading,
                  ),
                  const SizedBox(height: AppSpace.sm),
                  Text(
                    submitted
                        ? AppStrings.countryWaitlistSuccess
                        : 'Send us your email and we\'ll let you know when SendR launches there.',
                    style: AppText.body,
                  ),
                  if (!submitted) ...[
                    const SizedBox(height: AppSpace.xl),
                    AppTextField(
                      controller: emailController,
                      hintText: AppStrings.countryWaitlistEmailHint,
                      keyboardType: TextInputType.emailAddress,
                    ),
                    const SizedBox(height: AppSpace.xl),
                    AppButton(
                      label: AppStrings.countryWaitlistSubmit,
                      isLoading: isSubmitting,
                      onPressed: () async {
                        setSheetState(() => isSubmitting = true);
                        // Mock waitlist submit.
                        await Future.delayed(const Duration(milliseconds: 800));
                        if (sheetContext.mounted) {
                          setSheetState(() {
                            isSubmitting = false;
                            submitted = true;
                          });
                        }
                      },
                    ),
                  ] else ...[
                    const SizedBox(height: AppSpace.xl),
                    AppButton(
                      label: 'Done',
                      onPressed: () => Navigator.of(sheetContext).pop(),
                    ),
                  ],
                ],
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final selected = ref.watch(countryConfigProvider);
    final countries = _filtered;

    return AppScaffold(
      showBackButton: false,
      padding: const EdgeInsets.fromLTRB(
        AppSpace.xxl,
        AppSpace.xxl,
        AppSpace.xxl,
        AppSpace.xxxl,
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(AppStrings.countryTitle, style: AppText.display),
          const SizedBox(height: AppSpace.sm),
          Text(AppStrings.countrySubtitle, style: AppText.body),
          const SizedBox(height: AppSpace.xl),
          AppTextField(
            controller: _searchController,
            hintText: AppStrings.countrySearchHint,
            prefixIcon: Icons.search_rounded,
            onChanged: (v) => setState(() => _query = v),
          ),
          const SizedBox(height: AppSpace.lg),
          Expanded(
            child: ListView.separated(
              itemCount: countries.length,
              separatorBuilder: (_, _) => const SizedBox(height: AppSpace.sm),
              itemBuilder: (context, index) {
                final country = countries[index];
                final isSelected =
                    country.isoCode == selected.isoCode && country.isLive;
                return _CountryTile(
                  country: country,
                  isSelected: isSelected,
                  onTap: () => _select(country),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _CountryTile extends StatelessWidget {
  final CountryConfig country;
  final bool isSelected;
  final VoidCallback onTap;

  const _CountryTile({
    required this.country,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: country.isLive ? 1 : 0.55,
      child: Material(
        color: isSelected
            ? AppColors.primary.withValues(alpha: 0.06)
            : AppColors.card,
        borderRadius: BorderRadius.circular(AppRadius.xl),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppRadius.xl),
          child: Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpace.xl,
              vertical: AppSpace.lg,
            ),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(AppRadius.xl),
              border: Border.all(
                color: isSelected ? AppColors.primary : AppColors.border,
                width: isSelected ? 1.5 : 1,
              ),
            ),
            child: Row(
              children: [
                Text(
                  country.flagEmoji,
                  style: const TextStyle(fontSize: AppFontSize.f24),
                ),
                const SizedBox(width: AppSpace.lg),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(country.name, style: AppText.subheading),
                      Text(
                        '${country.dialCode} • ${country.currencyCode}',
                        style: AppText.bodySmall,
                      ),
                    ],
                  ),
                ),
                if (country.isLive)
                  isSelected
                      ? const Icon(
                          Icons.check_circle_rounded,
                          color: AppColors.primary,
                        )
                      : const Icon(Icons.chevron_right_rounded)
                else
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpace.md,
                      vertical: AppSpace.xs,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceMuted,
                      borderRadius: BorderRadius.circular(AppRadius.pill),
                    ),
                    child: Text(
                      AppStrings.countryComingSoon,
                      style: AppText.label.copyWith(color: AppColors.textHint),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
