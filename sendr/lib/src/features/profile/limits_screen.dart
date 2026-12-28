import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/config/app_config.dart';
import '../../core/config/corridors.dart';
import '../../core/network/api_client.dart';
import '../../core/theme/tokens.dart';
import '../../shared/widgets/app_widgets.dart';
import '../auth/auth_service.dart';

class LimitsScreen extends ConsumerStatefulWidget {
  const LimitsScreen({super.key});

  @override
  ConsumerState<LimitsScreen> createState() => _LimitsScreenState();
}

class _LimitsScreenState extends ConsumerState<LimitsScreen> {
  double _dailyUsed = 0;
  double _dailyMax = 1000;
  double _singleMax = 5000;

  @override
  void initState() {
    super.initState();
    Future.microtask(_loadLimits);
  }

  Future<void> _loadLimits() async {
    if (!ref.read(useBackendApiProvider)) return;
    final api = ref.read(apiClientProvider);
    final token = await api.tokenStorage.readAccessToken();
    if (token == null || token.isEmpty) return;
    try {
      final data =
          await api.get(
                '/quotes/rate',
                queryParameters: {
                  'sourceCurrency': 'GBP',
                  'destinationCurrency': 'NGN',
                },
              )
              as Map<String, dynamic>;
      final limits = data['limits'] as Map<String, dynamic>?;
      if (limits != null && mounted) {
        setState(() {
          _dailyUsed =
              ((limits['sentTodayMinor'] as num?)?.toDouble() ?? 0) / 100;
          _dailyMax =
              ((limits['dailyLimitMinor'] as num?)?.toDouble() ?? 100000) / 100;
          _singleMax =
              ((limits['maxSendMinor'] as num?)?.toDouble() ?? 500000) / 100;
        });
      }
    } catch (_) {
      // Fall back to corridor defaults when offline.
    }
  }

  @override
  Widget build(BuildContext context) {
    final kycStatus = ref.watch(authServiceProvider.select((a) => a.kycStatus));
    final isApproved = kycStatus == KycStatus.approved;
    final corridor = kCorridors.first;
    final dailyMax = _dailyMax > 0 ? _dailyMax : 1000.0;
    final monthlyMax = dailyMax * 10;
    final singleMax = _singleMax > 0
        ? _singleMax
        : corridor.maxSendPerTransfer.majorUnits;

    return AppScaffold(
      title: 'Limits & Verification',
      scrollable: true,
      padding: const EdgeInsets.fromLTRB(
        AppSpace.xxl,
        AppSpace.sm,
        AppSpace.xxl,
        AppSpace.xxxl,
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Current Tier Card
          _CurrentTierCard(kycStatus: kycStatus),
          const SizedBox(height: AppSpace.xxl),

          // Limits Progress
          const Text(
            'Your Limits (GBP)',
            style: TextStyle(
              color: AppColors.textPrimary,
              fontSize: AppFontSize.f18,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: AppSpace.lg),
          _LimitProgressTile(
            label: 'Daily sending limit',
            current: _dailyUsed,
            max: dailyMax,
            currency: '£',
          ),
          const SizedBox(height: AppSpace.fourteen),
          _LimitProgressTile(
            label: 'Monthly sending limit',
            current: _dailyUsed,
            max: monthlyMax,
            currency: '£',
          ),
          const SizedBox(height: AppSpace.fourteen),
          _LimitProgressTile(
            label: 'Single transfer limit',
            current: 0,
            max: singleMax,
            currency: '£',
          ),
          const SizedBox(height: AppSpace.xxxl),

          // Verification Tiers
          const Text(
            'Verification Tiers',
            style: TextStyle(
              color: AppColors.textPrimary,
              fontSize: AppFontSize.f18,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: AppSpace.lg),
          _VerificationTierCard(
            tier: 'Tier 1',
            title: 'Basic',
            status: isApproved ? 'Completed' : 'Current tier',
            limits: ['£1,000 daily', '£10,000 monthly', '£5,000 per transfer'],
            icon: Icons.check_circle_rounded,
            iconColor: AppColors.success,
            isCurrent: !isApproved,
          ),
          const SizedBox(height: AppSpace.fourteen),
          _VerificationTierCard(
            tier: 'Tier 2',
            title: 'Enhanced',
            status: isApproved
                ? 'Active (KYC Approved)'
                : 'Approved KYC unlocks higher daily limit',
            limits: [
              '£10,000 daily',
              '£100,000 monthly',
              '£5,000 per transfer',
            ],
            icon: isApproved ? Icons.verified_rounded : Icons.lock_rounded,
            iconColor: isApproved ? AppColors.success : AppColors.textSecondary,
            isCurrent: isApproved,
            onTap: isApproved
                ? null
                : () => _showUpgradeDialog(context, kycStatus),
          ),
          const SizedBox(height: AppSpace.fourteen),
          _VerificationTierCard(
            tier: 'Tier 3',
            title: 'Premium',
            status: 'Requires compliance review',
            limits: [
              '£25,000 daily (planned)',
              '£250,000 monthly (planned)',
              'Subject to partner approval',
            ],
            icon: Icons.lock_rounded,
            iconColor: AppColors.textSecondary,
            isCurrent: false,
            onTap: () => _showUpgradeDialog(context, kycStatus),
          ),
          const SizedBox(height: AppSpace.xxxl),

          const Text(
            'Limits depend on your verification tier and regulatory checks. Higher tiers unlock larger send amounts after review.',
            style: TextStyle(
              fontSize: AppFontSize.f13,
              color: AppColors.textSecondary,
              fontWeight: FontWeight.w600,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }

  void _showUpgradeDialog(BuildContext context, KycStatus kycStatus) {
    final needsKyc = kycStatus != KycStatus.approved;
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Upgrade Verification'),
        content: Text(
          needsKyc
              ? 'Complete simulated identity verification (KYC) to unlock Tier 2 limits, or reach out to support for assistance.'
              : 'Higher limits require manual compliance review once authorised partner tiers launch. Contact support to register interest.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            style: TextButton.styleFrom(
              foregroundColor: AppColors.textSecondary,
            ),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              Navigator.pop(dialogContext);
              context.push(needsKyc ? '/kyc/document' : '/support');
            },
            child: Text(needsKyc ? 'Start Upgrade' : 'Contact support'),
          ),
        ],
      ),
    );
  }
}

class _CurrentTierCard extends StatelessWidget {
  final KycStatus kycStatus;

  const _CurrentTierCard({required this.kycStatus});

  @override
  Widget build(BuildContext context) {
    final isApproved = kycStatus == KycStatus.approved;
    final tierTitle = isApproved ? 'Tier 2 - Enhanced' : 'Tier 1 - Basic';
    final tierDesc = switch (kycStatus) {
      KycStatus.approved => 'Identity verified (Test Mode)',
      KycStatus.pending ||
      KycStatus.inProgress => 'Identity verification is pending review',
      KycStatus.rejected || KycStatus.needsMoreInfo =>
        'Additional identity verification details required',
      KycStatus.notStarted =>
        'Complete identity verification to unlock higher limits',
    };
    return Container(
      padding: const EdgeInsets.all(AppSpace.xxl),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [
            AppColors.warmMid,
            AppColors.warmTransition,
            AppColors.warmDeep,
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(AppRadius.card),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpace.md,
                  vertical: AppSpace.six,
                ),
                decoration: BoxDecoration(
                  color: AppColors.textOnDark.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                ),
                child: const Text(
                  'Current Tier',
                  style: TextStyle(
                    color: AppColors.textOnDark,
                    fontSize: AppFontSize.f12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const Spacer(),
              const Icon(
                Icons.verified_rounded,
                color: AppColors.textOnDark,
                size: 24,
              ),
            ],
          ),
          const SizedBox(height: AppSpace.lg),
          Text(
            tierTitle,
            style: const TextStyle(
              color: AppColors.textOnDark,
              fontSize: AppFontSize.f24,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: AppSpace.sm),
          Text(
            tierDesc,
            style: const TextStyle(
              color: AppColors.textOnDarkBright,
              fontSize: AppFontSize.f14,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}

class _LimitProgressTile extends StatelessWidget {
  final String label;
  final double current;
  final double max;
  final String currency;

  const _LimitProgressTile({
    required this.label,
    required this.current,
    required this.max,
    required this.currency,
  });

  @override
  Widget build(BuildContext context) {
    final progress = (current / max).clamp(0.0, 1.0);
    final percentage = (progress * 100).toInt();

    return Container(
      padding: const EdgeInsets.all(AppSpace.xl),
      decoration: BoxDecoration(
        color: AppColors.surfaceSoft,
        borderRadius: BorderRadius.circular(AppRadius.xl),
        border: Border.all(color: AppColors.warmLineSoft),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: AppFontSize.f15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(width: AppSpace.sm),
              Flexible(
                child: Text(
                  '$currency${current.toStringAsFixed(0)} / $currency${max.toStringAsFixed(0)}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.right,
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: AppFontSize.f13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpace.md),
          ClipRRect(
            borderRadius: BorderRadius.circular(AppRadius.pill),
            child: LinearProgressIndicator(
              value: progress,
              backgroundColor: AppColors.warmLineSoft,
              valueColor: AlwaysStoppedAnimation<Color>(
                progress > 0.8 ? AppColors.secondary : AppColors.primary,
              ),
              minHeight: 8,
            ),
          ),
          const SizedBox(height: AppSpace.sm),
          Text(
            '$percentage% used',
            style: TextStyle(
              color: progress > 0.8
                  ? AppColors.secondary
                  : AppColors.textSecondary,
              fontSize: AppFontSize.f12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _VerificationTierCard extends StatelessWidget {
  final String tier;
  final String title;
  final String status;
  final List<String> limits;
  final IconData icon;
  final Color iconColor;
  final bool isCurrent;
  final VoidCallback? onTap;

  const _VerificationTierCard({
    required this.tier,
    required this.title,
    required this.status,
    required this.limits,
    required this.icon,
    required this.iconColor,
    required this.isCurrent,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: isCurrent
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
              color: isCurrent ? AppColors.primary : AppColors.warmLineSoft,
              width: isCurrent ? 2 : 1,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(icon, color: iconColor, size: 24),
                  const SizedBox(width: AppSpace.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '$tier - $title',
                          style: const TextStyle(
                            color: AppColors.textPrimary,
                            fontSize: AppFontSize.f16,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: AppSpace.xs),
                        Text(
                          status,
                          style: TextStyle(
                            color: iconColor,
                            fontSize: AppFontSize.f13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (!isCurrent)
                    const Icon(
                      Icons.chevron_right_rounded,
                      color: AppColors.textSecondary,
                    ),
                ],
              ),
              const SizedBox(height: AppSpace.lg),
              ...limits.map(
                (limit) => Padding(
                  padding: const EdgeInsets.only(bottom: AppSpace.six),
                  child: Row(
                    children: [
                      Container(
                        width: AppSpace.xs,
                        height: AppSpace.xs,
                        decoration: BoxDecoration(
                          color: AppColors.textSecondary,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: AppSpace.ten),
                      Expanded(
                        child: Text(
                          limit,
                          style: const TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: AppFontSize.f13,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
