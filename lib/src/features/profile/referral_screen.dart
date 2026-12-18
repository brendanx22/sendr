import 'package:flutter/material.dart';
import '../../core/theme/tokens.dart';
import 'package:flutter/services.dart';
import '../../shared/widgets/app_widgets.dart';

class ReferralScreen extends StatelessWidget {
  const ReferralScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return AppScaffold(
      title: 'Refer & Earn',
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
              // Hero Card
              _ReferralHeroCard(),
              const SizedBox(height: AppSpace.xxxl),

              // Stats Row
              Row(
                children: [
                  Expanded(
                    child: _StatCard(
                      icon: Icons.people_rounded,
                      label: 'Successful Referrals',
                      value: '12',
                    ),
                  ),
                  const SizedBox(width: AppSpace.lg),
                  Expanded(
                    child: _StatCard(
                      icon: Icons.card_giftcard_rounded,
                      label: 'Rewards Earned',
                      value: '\$120',
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpace.xxxl),

              // Referral Code Section
              const Text(
                'Your Referral Code',
                style: TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: AppFontSize.f18,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: AppSpace.lg),
              _ReferralCodeCard(
                code: 'SENDR2024',
                onCopy: () {
                  Clipboard.setData(const ClipboardData(text: 'SENDR2024'));
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Referral code copied!')),
                  );
                },
              ),
              const SizedBox(height: AppSpace.xxxl),

              // Share Options
              const Text(
                'Share Your Link',
                style: TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: AppFontSize.f18,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: AppSpace.lg),
              _ShareOption(
                icon: Icons.message_rounded,
                label: 'Share via Message',
                color: AppColors.success,
                onTap: () {
                  Clipboard.setData(
                    const ClipboardData(
                      text:
                          'Join me on SendR and get started with your first transfer: https://sendr.app/ref/SENDR2024',
                    ),
                  );
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text(
                        'Invite message copied. Paste it into a message to your friend.',
                      ),
                    ),
                  );
                },
              ),
              const SizedBox(height: AppSpace.md),
              _ShareOption(
                icon: Icons.email_rounded,
                label: 'Share via Email',
                color: AppColors.primary,
                onTap: () {
                  Clipboard.setData(
                    const ClipboardData(
                      text:
                          'Join me on SendR and get started with your first transfer: https://sendr.app/ref/SENDR2024',
                    ),
                  );
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text(
                        'Invite message copied. Paste it into an email to your friend.',
                      ),
                    ),
                  );
                },
              ),
              const SizedBox(height: AppSpace.md),
              _ShareOption(
                icon: Icons.link_rounded,
                label: 'Copy Link',
                color: AppColors.primary,
                onTap: () {
                  Clipboard.setData(
                    const ClipboardData(
                      text: 'https://sendr.app/ref/SENDR2024',
                    ),
                  );
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Referral link copied!')),
                  );
                },
              ),
              const SizedBox(height: AppSpace.xxxl),

              // How It Works
              const Text(
                'How It Works',
                style: TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: AppFontSize.f18,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: AppSpace.lg),
              _HowItWorksStep(
                stepNumber: '1',
                title: 'Share your code',
                description: 'Send your referral code to friends and family',
              ),
              const SizedBox(height: AppSpace.md),
              _HowItWorksStep(
                stepNumber: '2',
                title: 'They sign up',
                description: 'Your referrals create an account and verify',
              ),
              const SizedBox(height: AppSpace.md),
              _HowItWorksStep(
                stepNumber: '3',
                title: 'You both earn',
                description: 'Get \$10 for every successful referral',
              ),
              const SizedBox(height: AppSpace.xxxl),

              const Text(
                'Rewards are credited after a referral completes their first transfer. Up to 20 referrals qualify each month.',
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
}

class _ReferralHeroCard extends StatelessWidget {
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
          Container(
            padding: const EdgeInsets.symmetric(horizontal: AppSpace.md, vertical: AppSpace.six),
            decoration: BoxDecoration(
              color: AppColors.textOnDark.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(AppRadius.pill),
            ),
            child: const Text(
              'Earn \$10 per referral',
              style: TextStyle(
                color: AppColors.textOnDark,
                fontSize: AppFontSize.f12,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(height: AppSpace.lg),
          const Text(
            'Invite Friends,\nEarn Rewards',
            style: TextStyle(
              color: AppColors.textOnDark,
              fontSize: AppFontSize.f28,
              fontWeight: FontWeight.w900,
              height: 1.2,
            ),
          ),
          const SizedBox(height: AppSpace.md),
          const Text(
            'Share Sendr with friends and family and earn \$10 for every successful referral.',
            style: TextStyle(
              color: AppColors.textOnDarkBright,
              fontSize: AppFontSize.f14,
              fontWeight: FontWeight.w500,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _StatCard({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpace.xl),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(AppRadius.xl),
        border: Border.all(color: AppColors.border),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.04),
            blurRadius: 16,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        children: [
          Icon(icon, color: AppColors.primary, size: 32),
          const SizedBox(height: AppSpace.md),
          Text(
            value,
            style: const TextStyle(
              color: AppColors.textPrimary,
              fontSize: AppFontSize.f24,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: AppSpace.xs),
          Text(
            label,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: AppFontSize.f12,
              fontWeight: FontWeight.w600,
              height: 1.2,
            ),
          ),
        ],
      ),
    );
  }
}

class _ReferralCodeCard extends StatelessWidget {
  final String code;
  final VoidCallback onCopy;

  const _ReferralCodeCard({required this.code, required this.onCopy});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpace.xl),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(AppRadius.xl),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Referral Code',
                  style: TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: AppFontSize.f12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: AppSpace.sm),
                Text(
                  code,
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: AppFontSize.f24,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 2,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpace.lg),
          Material(
            color: AppColors.primary,
            borderRadius: BorderRadius.circular(AppRadius.sm),
            child: InkWell(
              onTap: onCopy,
              borderRadius: BorderRadius.circular(AppRadius.sm),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpace.lg,
                  vertical: AppSpace.md,
                ),
                child: const Row(
                  children: [
                    Icon(Icons.copy_rounded, color: AppColors.textOnDark, size: 18),
                    SizedBox(width: AppSpace.sm),
                    Text(
                      'Copy',
                      style: TextStyle(
                        color: AppColors.textOnDark,
                        fontSize: AppFontSize.f14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ShareOption extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  const _ShareOption({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.card,
      borderRadius: BorderRadius.circular(AppRadius.xl),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.xl),
        child: Container(
          padding: const EdgeInsets.all(AppSpace.xl),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadius.xl),
            border: Border.all(color: AppColors.border),
          ),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: color, size: 24),
              ),
              const SizedBox(width: AppSpace.lg),
              Expanded(
                child: Text(
                  label,
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: AppFontSize.f16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const Icon(
                Icons.chevron_right_rounded,
                color: AppColors.textSecondary,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _HowItWorksStep extends StatelessWidget {
  final String stepNumber;
  final String title;
  final String description;

  const _HowItWorksStep({
    required this.stepNumber,
    required this.title,
    required this.description,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: AppSpace.xxxl,
          height: AppSpace.xxxl,
          decoration: BoxDecoration(
            color: AppColors.primary,
            shape: BoxShape.circle,
          ),
          child: Center(
            child: Text(
              stepNumber,
              style: const TextStyle(
                color: AppColors.textOnDark,
                fontSize: AppFontSize.f14,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
        ),
        const SizedBox(width: AppSpace.lg),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: AppFontSize.f15,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: AppSpace.xs),
              Text(
                description,
                style: const TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: AppFontSize.f13,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
