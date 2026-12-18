import 'package:flutter/material.dart';
import '../../core/theme/tokens.dart';
import '../../shared/widgets/app_widgets.dart';

class LimitsScreen extends StatelessWidget {
  const LimitsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return AppScaffold(
      title: 'Limits & Verification',
      titleStyle: const TextStyle(
        color: AppColors.textPrimary,
        fontSize: AppFontSize.f20,
        fontWeight: FontWeight.w900,
      ),
      scrollable: true,
      padding: const EdgeInsets.fromLTRB(AppSpace.xxl, AppSpace.sm, AppSpace.xxl, AppSpace.xxxl),
      body: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Current Tier Card
              _CurrentTierCard(),
              const SizedBox(height: AppSpace.xxl),

              // Limits Progress
              const Text(
                'Your Limits',
                style: TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: AppFontSize.f18,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: AppSpace.lg),
              _LimitProgressTile(
                label: 'Daily sending limit',
                current: 2500,
                max: 5000,
                currency: '\$',
              ),
              const SizedBox(height: AppSpace.fourteen),
              _LimitProgressTile(
                label: 'Monthly sending limit',
                current: 8500,
                max: 15000,
                currency: '\$',
              ),
              const SizedBox(height: AppSpace.fourteen),
              _LimitProgressTile(
                label: 'Single transfer limit',
                current: 0,
                max: 2500,
                currency: '\$',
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
                status: 'Completed',
                limits: ['\$5,000 daily', '\$15,000 monthly', '\$2,500 per transfer'],
                icon: Icons.check_circle_rounded,
                iconColor: AppColors.success,
                isCurrent: true,
              ),
              const SizedBox(height: AppSpace.fourteen),
              _VerificationTierCard(
                tier: 'Tier 2',
                title: 'Enhanced',
                status: 'Not verified',
                limits: ['\$25,000 daily', '\$75,000 monthly', '\$10,000 per transfer'],
                icon: Icons.lock_rounded,
                iconColor: AppColors.textSecondary,
                isCurrent: false,
                onTap: () => _showUpgradeDialog(context),
              ),
              const SizedBox(height: AppSpace.fourteen),
              _VerificationTierCard(
                tier: 'Tier 3',
                title: 'Premium',
                status: 'Not verified',
                limits: ['\$100,000 daily', '\$300,000 monthly', '\$50,000 per transfer'],
                icon: Icons.lock_rounded,
                iconColor: AppColors.textSecondary,
                isCurrent: false,
                onTap: () => _showUpgradeDialog(context),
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

  void _showUpgradeDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.xl)),
        title: const Text(
          'Upgrade Verification',
          style: TextStyle(
            color: AppColors.textPrimary,
            fontWeight: FontWeight.w800,
          ),
        ),
        content: const Text(
          'To upgrade your verification level, you\'ll need to provide additional documentation. This process typically takes 1-2 business days.',
          style: TextStyle(
            color: AppColors.textSecondary,
            fontSize: AppFontSize.f14,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text(
              'Cancel',
              style: TextStyle(
                color: AppColors.textSecondary,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              // Navigate to verification flow
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Verification flow initiated')),
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppRadius.sm),
              ),
            ),
            child: const Text(
              'Start Upgrade',
              style: TextStyle(
                color: AppColors.textOnDark,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }

}

class _CurrentTierCard extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpace.xxl),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppColors.primary, AppColors.primaryDark],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(AppRadius.card),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.15),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: AppSpace.md, vertical: AppSpace.six),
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
          const Text(
            'Tier 1 - Basic',
            style: TextStyle(
              color: AppColors.textOnDark,
              fontSize: AppFontSize.f24,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: AppSpace.sm),
          const Text(
            'You have completed basic verification',
            style: TextStyle(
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
    final progress = current / max;
    final percentage = (progress * 100).toInt();

    return Container(
      padding: const EdgeInsets.all(AppSpace.xl),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(AppRadius.xl),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                label,
                style: const TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: AppFontSize.f15,
                  fontWeight: FontWeight.w700,
                ),
              ),
              Text(
                '$currency${current.toStringAsFixed(0)} / $currency${max.toStringAsFixed(0)}',
                style: const TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: AppFontSize.f13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpace.md),
          ClipRRect(
            borderRadius: BorderRadius.circular(AppRadius.pill),
            child: LinearProgressIndicator(
              value: progress,
              backgroundColor: AppColors.border,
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
              color: progress > 0.8 ? AppColors.secondary : AppColors.textSecondary,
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
      color: isCurrent ? AppColors.primary.withValues(alpha: 0.05) : AppColors.textOnDark,
      borderRadius: BorderRadius.circular(AppRadius.xl),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.xl),
        child: Container(
          padding: const EdgeInsets.all(AppSpace.xl),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadius.xl),
            border: Border.all(
              color: isCurrent ? AppColors.primary : AppColors.textOnDark,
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
              ...limits.map((limit) => Padding(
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
                        Text(
                          limit,
                          style: const TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: AppFontSize.f13,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  )),
            ],
          ),
        ),
      ),
    );
  }
}
