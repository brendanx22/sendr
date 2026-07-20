import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../shared/theme/app_theme.dart';

class LimitsScreen extends StatelessWidget {
  const LimitsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: AppBar(
        backgroundColor: AppTheme.backgroundColor,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back_rounded,
            color: AppTheme.textPrimary,
            size: 28,
          ),
          onPressed: () => context.pop(),
        ),
        title: const Text(
          'Limits & Verification',
          style: TextStyle(
            color: AppTheme.textPrimary,
            fontSize: 20,
            fontWeight: FontWeight.w900,
          ),
        ),
        centerTitle: true,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Current Tier Card
              _CurrentTierCard(),
              const SizedBox(height: 24),

              // Limits Progress
              const Text(
                'Your Limits',
                style: TextStyle(
                  color: AppTheme.textPrimary,
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 16),
              _LimitProgressTile(
                label: 'Daily sending limit',
                current: 2500,
                max: 5000,
                currency: '\$',
              ),
              const SizedBox(height: 14),
              _LimitProgressTile(
                label: 'Monthly sending limit',
                current: 8500,
                max: 15000,
                currency: '\$',
              ),
              const SizedBox(height: 14),
              _LimitProgressTile(
                label: 'Single transfer limit',
                current: 0,
                max: 2500,
                currency: '\$',
              ),
              const SizedBox(height: 32),

              // Verification Tiers
              const Text(
                'Verification Tiers',
                style: TextStyle(
                  color: AppTheme.textPrimary,
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 16),
              _VerificationTierCard(
                tier: 'Tier 1',
                title: 'Basic',
                status: 'Completed',
                limits: ['\$5,000 daily', '\$15,000 monthly', '\$2,500 per transfer'],
                icon: Icons.check_circle_rounded,
                iconColor: AppTheme.successColor,
                isCurrent: true,
              ),
              const SizedBox(height: 14),
              _VerificationTierCard(
                tier: 'Tier 2',
                title: 'Enhanced',
                status: 'Not verified',
                limits: ['\$25,000 daily', '\$75,000 monthly', '\$10,000 per transfer'],
                icon: Icons.lock_rounded,
                iconColor: AppTheme.textSecondary,
                isCurrent: false,
                onTap: () => _showUpgradeDialog(context),
              ),
              const SizedBox(height: 14),
              _VerificationTierCard(
                tier: 'Tier 3',
                title: 'Premium',
                status: 'Not verified',
                limits: ['\$100,000 daily', '\$300,000 monthly', '\$50,000 per transfer'],
                icon: Icons.lock_rounded,
                iconColor: AppTheme.textSecondary,
                isCurrent: false,
                onTap: () => _showUpgradeDialog(context),
              ),
              const SizedBox(height: 32),

              const Text(
                'Limits depend on your verification tier and regulatory checks. Higher tiers unlock larger send amounts after review.',
                style: TextStyle(
                  fontSize: 13,
                  color: AppTheme.textSecondary,
                  fontWeight: FontWeight.w600,
                  height: 1.4,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showUpgradeDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text(
          'Upgrade Verification',
          style: TextStyle(
            color: AppTheme.textPrimary,
            fontWeight: FontWeight.w800,
          ),
        ),
        content: const Text(
          'To upgrade your verification level, you\'ll need to provide additional documentation. This process typically takes 1-2 business days.',
          style: TextStyle(
            color: AppTheme.textSecondary,
            fontSize: 14,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text(
              'Cancel',
              style: TextStyle(
                color: AppTheme.textSecondary,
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
              backgroundColor: AppTheme.primaryColor,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: const Text(
              'Start Upgrade',
              style: TextStyle(
                color: Colors.white,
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
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppTheme.primaryColor, AppTheme.primaryDark],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: AppTheme.primaryColor.withValues(alpha: 0.15),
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
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: const Text(
                  'Current Tier',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const Spacer(),
              const Icon(
                Icons.verified_rounded,
                color: Colors.white,
                size: 24,
              ),
            ],
          ),
          const SizedBox(height: 16),
          const Text(
            'Tier 1 - Basic',
            style: TextStyle(
              color: Colors.white,
              fontSize: 24,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'You have completed basic verification',
            style: TextStyle(
              color: Color(0xD9FFFFFF),
              fontSize: 14,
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
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppTheme.dividerColor),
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
                  color: AppTheme.textPrimary,
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                ),
              ),
              Text(
                '$currency${current.toStringAsFixed(0)} / $currency${max.toStringAsFixed(0)}',
                style: const TextStyle(
                  color: AppTheme.textSecondary,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: LinearProgressIndicator(
              value: progress,
              backgroundColor: AppTheme.dividerColor,
              valueColor: AlwaysStoppedAnimation<Color>(
                progress > 0.8 ? AppTheme.secondaryColor : AppTheme.primaryColor,
              ),
              minHeight: 8,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '$percentage% used',
            style: TextStyle(
              color: progress > 0.8 ? AppTheme.secondaryColor : AppTheme.textSecondary,
              fontSize: 12,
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
      color: isCurrent ? AppTheme.primaryColor.withValues(alpha: 0.05) : Colors.white,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: isCurrent ? AppTheme.primaryColor : Colors.white,
              width: isCurrent ? 2 : 1,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(icon, color: iconColor, size: 24),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '$tier - $title',
                          style: const TextStyle(
                            color: AppTheme.textPrimary,
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          status,
                          style: TextStyle(
                            color: iconColor,
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (!isCurrent)
                    const Icon(
                      Icons.chevron_right_rounded,
                      color: AppTheme.textSecondary,
                    ),
                ],
              ),
              const SizedBox(height: 16),
              ...limits.map((limit) => Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Row(
                      children: [
                        Container(
                          width: 4,
                          height: 4,
                          decoration: BoxDecoration(
                            color: AppTheme.textSecondary,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Text(
                          limit,
                          style: const TextStyle(
                            color: AppTheme.textSecondary,
                            fontSize: 13,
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
