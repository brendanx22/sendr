import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/config/country_config.dart';
import '../../core/theme/tokens.dart';
import '../../shared/ui/sendr_ui.dart';
import '../../shared/widgets/app_widgets.dart';
import '../auth/auth_service.dart';
import 'demo_feature_screens.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(demoProfileProvider);
    final auth = ref.watch(authServiceProvider);
    final country = ref.watch(countryConfigProvider);
    final gender = auth.gender;

    final displayName = auth.fullName?.trim().isNotEmpty == true
        ? auth.fullName!.trim()
        : profile.name;
    final displayEmail = auth.email?.trim().isNotEmpty == true
        ? auth.email!.trim()
        : profile.email;
    final displayPhone = auth.phone?.trim().isNotEmpty == true
        ? auth.phone!.trim()
        : profile.phone;
    final corridorLabel = country.currencyCode == 'NGN'
        ? '🇳🇬 Nigeria • NGN'
        : '${country.flagEmoji} ${country.name} → 🇳🇬 Nigeria';

    return AppScaffold(
      title: 'Profile',
      showBackButton: false,
      scrollable: true,
      padding: const EdgeInsets.fromLTRB(
        AppSpace.xl,
        AppSpace.xl,
        AppSpace.xl,
        AppSpace.bottomNavClearance,
      ),
      actions: [
        SendrHeroIconButton(
          icon: Icons.edit_outlined,
          tooltip: 'Edit profile',
          onTap: () => context.push('/edit-profile'),
        ),
      ],
      heroContent: Column(
        children: [
          Row(
            children: [
              SendrGeometricAvatar(
                size: 56,
                gender: gender,
              ),
              const SizedBox(width: AppSpace.lg),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      displayName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.textOnDark,
                        fontSize: AppFontSize.f18,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: AppSpace.xxs),
                    Text(
                      displayEmail,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.textOnDarkMuted,
                        fontSize: AppFontSize.f13,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpace.md,
                  vertical: AppSpace.six,
                ),
                decoration: BoxDecoration(
                  color: AppColors.textOnDark.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                  border: Border.all(
                    color: AppColors.authHeroLine.withValues(alpha: 0.18),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      switch (auth.kycStatus) {
                        KycStatus.approved => Icons.verified_rounded,
                        KycStatus.pending || KycStatus.inProgress =>
                          Icons.schedule_rounded,
                        KycStatus.rejected || KycStatus.needsMoreInfo =>
                          Icons.error_outline_rounded,
                        KycStatus.notStarted => Icons.shield_outlined,
                      },
                      color: switch (auth.kycStatus) {
                        KycStatus.approved => AppColors.statusLive,
                        KycStatus.pending || KycStatus.inProgress =>
                          AppColors.badgeAmber,
                        KycStatus.rejected || KycStatus.needsMoreInfo =>
                          AppColors.authError,
                        KycStatus.notStarted => AppColors.textOnDarkMuted,
                      },
                      size: 14,
                    ),
                    const SizedBox(width: AppSpace.xs),
                    Text(
                      switch (auth.kycStatus) {
                        KycStatus.approved => 'Verified',
                        KycStatus.pending => 'Pending',
                        KycStatus.inProgress => 'In progress',
                        KycStatus.rejected || KycStatus.needsMoreInfo =>
                          'Action needed',
                        KycStatus.notStarted => 'Unverified',
                      },
                      style: const TextStyle(
                        color: AppColors.textOnDark,
                        fontSize: AppFontSize.f12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpace.lg),
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpace.lg,
              vertical: AppSpace.md,
            ),
            decoration: BoxDecoration(
              color: AppColors.textOnDark.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(AppRadius.lg),
              border: Border.all(
                color: AppColors.authHeroLine.withValues(alpha: 0.14),
              ),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Phone',
                        style: TextStyle(
                          color: AppColors.textOnDarkMuted,
                          fontSize: AppFontSize.f11,
                        ),
                      ),
                      const SizedBox(height: AppSpace.xxs),
                      Text(
                        displayPhone,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: AppColors.textOnDark,
                          fontSize: AppFontSize.f13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  width: 1,
                  height: 28,
                  color: AppColors.authHeroLine.withValues(alpha: 0.18),
                ),
                const SizedBox(width: AppSpace.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Location & Corridor',
                        style: TextStyle(
                          color: AppColors.textOnDarkMuted,
                          fontSize: AppFontSize.f11,
                        ),
                      ),
                      const SizedBox(height: AppSpace.xxs),
                      Text(
                        corridorLabel,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: AppColors.textOnDark,
                          fontSize: AppFontSize.f13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'Tools',
            style: TextStyle(
              color: AppColors.textPrimary,
              fontSize: AppFontSize.f18,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.2,
            ),
          ),
          const SizedBox(height: AppSpace.fourteen),
          _ProfileActionTile(
            icon: Icons.account_balance_wallet_outlined,
            badgeColor: AppColors.badgeTeal,
            title: 'Funding sources',
            subtitle: 'Manage bank accounts and cards',
            onTap: () => context.push('/funding'),
          ),
          const SizedBox(height: AppSpace.md),
          _ProfileActionTile(
            icon: Icons.autorenew_rounded,
            badgeColor: AppColors.badgeIndigo,
            title: 'Recurring transfers',
            subtitle: 'Schedule repeat payments home',
            onTap: () => context.push('/recurring'),
          ),
          const SizedBox(height: AppSpace.md),
          _ProfileActionTile(
            icon: Icons.shield_outlined,
            badgeColor: AppColors.warmMid,
            title: 'Security',
            subtitle: 'Biometrics, OTP, and device approvals',
            onTap: () => context.push('/two-factor'),
          ),
          const SizedBox(height: AppSpace.md),
          _ProfileActionTile(
            icon: Icons.notifications_outlined,
            badgeColor: AppColors.badgeCoral,
            title: 'Notification preferences',
            subtitle: 'Choose which updates you receive',
            onTap: () => context.push('/notification-preferences'),
          ),
          const SizedBox(height: AppSpace.md),
          _ProfileActionTile(
            icon: Icons.language_rounded,
            badgeColor: AppColors.badgeAmber,
            title: 'Language & currency',
            subtitle: 'Choose how SendR is displayed',
            onTap: () => context.push('/preferences'),
          ),
          const SizedBox(height: AppSpace.md),
          _ProfileActionTile(
            icon: Icons.bar_chart_outlined,
            badgeColor: AppColors.badgeIndigo,
            title: 'Limits & Verification',
            subtitle: 'View your sending limits and verification tier',
            onTap: () => context.push('/limits'),
          ),
          const SizedBox(height: AppSpace.md),
          _ProfileActionTile(
            icon: Icons.receipt_long_outlined,
            badgeColor: AppColors.badgeTeal,
            title: 'Billing & Fees',
            subtitle: 'View your fee history and billing information',
            onTap: () => context.push('/billing'),
          ),
          const SizedBox(height: AppSpace.md),
          _ProfileActionTile(
            icon: Icons.history_outlined,
            badgeColor: AppColors.warmHighlight,
            title: 'Activity Log',
            subtitle: 'View your account activity history',
            onTap: () => context.push('/audit-log'),
          ),
          const SizedBox(height: AppSpace.md),
          _ProfileActionTile(
            icon: Icons.card_giftcard_outlined,
            badgeColor: AppColors.badgeAmber,
            title: 'Referral Program',
            subtitle: 'Earn rewards by referring friends',
            onTap: () => context.push('/referral'),
          ),
          const SizedBox(height: AppSpace.md),
          _ProfileActionTile(
            icon: Icons.support_agent_outlined,
            badgeColor: AppColors.badgeTeal,
            title: 'Support',
            subtitle: 'Chat, help center, and transfer protection',
            onTap: () => context.push('/support'),
          ),
          const SizedBox(height: AppSpace.md),
          _ProfileActionTile(
            icon: Icons.description_outlined,
            badgeColor: AppColors.warmMid,
            title: 'Terms & privacy',
            subtitle: 'Read SendR policies',
            onTap: () => context.push('/terms'),
          ),
          const SizedBox(height: AppSpace.xxl),
          _LogoutButton(
            onPressed: () => _confirmLogout(context, ref),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmLogout(BuildContext context, WidgetRef ref) async {
    final shouldLogout = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Log out of SendR?'),
        content: const Text('You can sign in again at any time.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            style: TextButton.styleFrom(foregroundColor: AppColors.textSecondary),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Log out'),
          ),
        ],
      ),
    );
    if (shouldLogout == true) {
      ref.read(authServiceProvider.notifier).logout();
      if (context.mounted) context.go('/welcome');
    }
  }
}


class _ProfileActionTile extends StatelessWidget {
  final IconData icon;
  final Color badgeColor;
  final String title;
  final String subtitle;
  final VoidCallback? onTap;

  const _ProfileActionTile({
    required this.icon,
    required this.badgeColor,
    required this.title,
    required this.subtitle,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surfaceSoft,
      borderRadius: BorderRadius.circular(AppRadius.lg),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpace.lg,
            vertical: AppSpace.fourteen,
          ),
          child: Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: badgeColor,
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: AppColors.textOnDark, size: 20),
              ),
              const SizedBox(width: AppSpace.fourteen),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: AppFontSize.f15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: AppSpace.xs),
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.textMutedLight,
                        fontSize: AppFontSize.f12,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpace.sm),
              const Icon(
                Icons.chevron_right_rounded,
                color: AppColors.textMutedLight,
                size: 22,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LogoutButton extends StatelessWidget {
  final VoidCallback onPressed;

  const _LogoutButton({required this.onPressed});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.error.withValues(alpha: 0.08),
      borderRadius: BorderRadius.circular(AppRadius.pill),
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(AppRadius.pill),
        child: const SizedBox(
          height: 54,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.logout_rounded, color: AppColors.error, size: 20),
              SizedBox(width: AppSpace.sm),
              Text(
                'Log out',
                style: TextStyle(
                  color: AppColors.error,
                  fontSize: AppFontSize.f15,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
