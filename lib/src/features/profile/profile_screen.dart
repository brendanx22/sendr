import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/theme/tokens.dart';
import '../../shared/widgets/app_widgets.dart';
import '../auth/auth_service.dart';
import 'demo_feature_screens.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        bottom: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 460),
            child: Column(
              children: [
                const SizedBox(height: AppSpace.lg),
                const _ProfileHeader(),
                const SizedBox(height: AppSpace.twentysix),
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(AppSpace.xxl, 0, AppSpace.xxl, AppSpace.bottomNavClearance),
                    children: [
                      const _ProfileCard(),
                      const SizedBox(height: AppSpace.xxl),
                      const Text(
                        'Tools',
                        style: TextStyle(
                          color: AppColors.textPrimary,
                          fontSize: AppFontSize.f18,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: AppSpace.fourteen),
                      _ProfileActionTile(
                        icon: Icons.account_balance_wallet_outlined,
                        title: 'Funding sources',
                        subtitle: 'Manage bank accounts and cards',
                        onTap: () => context.push('/funding'),
                      ),
                      const SizedBox(height: AppSpace.fourteen),
                      _ProfileActionTile(
                        icon: Icons.autorenew_rounded,
                        title: 'Recurring transfers',
                        subtitle: 'Schedule repeat payments home',
                        onTap: () => context.push('/recurring'),
                      ),
                      const SizedBox(height: AppSpace.fourteen),
                      _ProfileActionTile(
                        icon: Icons.shield_outlined,
                        title: 'Security',
                        subtitle: 'Biometrics, OTP, and device approvals',
                        onTap: () => context.push('/two-factor'),
                      ),
                      const SizedBox(height: AppSpace.fourteen),
                      _ProfileActionTile(
                        icon: Icons.notifications_outlined,
                        title: 'Notification preferences',
                        subtitle: 'Choose which updates you receive',
                        onTap: () => context.push('/notification-preferences'),
                      ),
                      const SizedBox(height: AppSpace.fourteen),
                      _ProfileActionTile(
                        icon: Icons.language_rounded,
                        title: 'Language & currency',
                        subtitle: 'Choose how SendR is displayed',
                        onTap: () => context.push('/preferences'),
                      ),
                      const SizedBox(height: AppSpace.fourteen),
                      _ProfileActionTile(
                        icon: Icons.bar_chart_outlined,
                        title: 'Limits & Verification',
                        subtitle:
                            'View your sending limits and verification tier',
                        onTap: () => context.push('/limits'),
                      ),
                      const SizedBox(height: AppSpace.fourteen),
                      _ProfileActionTile(
                        icon: Icons.receipt_long_outlined,
                        title: 'Billing & Fees',
                        subtitle:
                            'View your fee history and billing information',
                        onTap: () => context.push('/billing'),
                      ),
                      const SizedBox(height: AppSpace.fourteen),
                      _ProfileActionTile(
                        icon: Icons.history_outlined,
                        title: 'Activity Log',
                        subtitle: 'View your account activity history',
                        onTap: () => context.push('/audit-log'),
                      ),
                      const SizedBox(height: AppSpace.fourteen),
                      _ProfileActionTile(
                        icon: Icons.card_giftcard_outlined,
                        title: 'Referral Program',
                        subtitle: 'Earn rewards by referring friends',
                        onTap: () => context.push('/referral'),
                      ),
                      const SizedBox(height: AppSpace.fourteen),
                      _ProfileActionTile(
                        icon: Icons.support_agent_outlined,
                        title: 'Support',
                        subtitle: 'Chat, help center, and transfer protection',
                        onTap: () => context.push('/support'),
                      ),
                      const SizedBox(height: AppSpace.fourteen),
                      _ProfileActionTile(
                        icon: Icons.description_outlined,
                        title: 'Terms & privacy',
                        subtitle: 'Read SendR policies',
                        onTap: () => context.push('/terms'),
                      ),
                      const SizedBox(height: AppSpace.fourteen),
                      _ProfileActionTile(
                        icon: Icons.wifi_off_rounded,
                        title: 'Preview offline state',
                        subtitle: 'See the no connection screen',
                        onTap: () => context.push('/offline'),
                      ),
                      const SizedBox(height: AppSpace.fourteen),
                      _ProfileActionTile(
                        icon: Icons.receipt_long_outlined,
                        title: 'Preview empty history',
                        subtitle: 'See the first-transfer state',
                        onTap: () => context.push('/history?previewEmpty=true'),
                      ),
                      const SizedBox(height: AppSpace.xxxl),
                      _LogoutButton(
                        onPressed: () => _confirmLogout(context, ref),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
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

class _ProfileHeader extends StatelessWidget {
  const _ProfileHeader();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.xxl),
      child: Stack(
        alignment: Alignment.center,
        children: [
          const Text(
            'Your Profile',
            style: TextStyle(
              color: AppColors.textPrimary,
              fontSize: AppFontSize.f22,
              fontWeight: FontWeight.w900,
              height: 1,
            ),
          ),
        ],
      ),
    );
  }
}

class _ProfileCard extends ConsumerWidget {
  const _ProfileCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(demoProfileProvider);
    return Material(
      color: AppColors.card,
      borderRadius: BorderRadius.circular(AppRadius.hero),
      child: Container(
        padding: const EdgeInsets.all(AppSpace.xxl),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(AppRadius.hero),
          border: Border.all(color: AppColors.card),
        ),
        child: Column(
          children: [
            Row(
              children: [
                Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [AppColors.primaryDark, AppColors.secondary],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    shape: BoxShape.circle,
                  ),
                  child: Center(
                    child: Text(
                      profile.name.isEmpty
                          ? 'S'
                          : profile.name[0].toUpperCase(),
                      style: TextStyle(
                        color: AppColors.textOnDark,
                        fontWeight: FontWeight.w800,
                        fontSize: AppFontSize.f22,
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
                        profile.name,
                        style: TextStyle(
                          color: AppColors.textPrimary,
                          fontSize: AppFontSize.f18,
                          fontWeight: FontWeight.w800,
                          height: 1.1,
                        ),
                      ),
                      const SizedBox(height: AppSpace.xs),
                      Text(
                        'Premium transfer account',
                        style: TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: AppFontSize.f14,
                          fontWeight: FontWeight.w600,
                          height: 1.1,
                        ),
                      ),
                    ],
                  ),
                ),
                const StatusChip(
                  label: 'Verified',
                  tone: StatusTone.success,
                  icon: Icons.verified_rounded,
                ),
              ],
            ),
            const SizedBox(height: AppSpace.xxl),
            _InfoRow(label: 'Email', value: profile.email),
            const SizedBox(height: AppSpace.lg),
            _InfoRow(label: 'Phone', value: profile.phone),
            const SizedBox(height: AppSpace.lg),
            _InfoRow(label: 'Home corridor', value: 'USD to NGN'),
            const SizedBox(height: AppSpace.eighteen),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                onPressed: () => context.push('/edit-profile'),
                icon: const Icon(Icons.edit_outlined, size: 18),
                label: const Text('Edit details'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final String label;
  final String value;

  const _InfoRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: AppFontSize.f14,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        const SizedBox(width: AppSpace.eighteen),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.right,
            style: const TextStyle(
              color: AppColors.textPrimary,
              fontSize: AppFontSize.f15,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
      ],
    );
  }
}

class _ProfileActionTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback? onTap;

  const _ProfileActionTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.card,
      borderRadius: BorderRadius.circular(AppRadius.hero),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.hero),
        child: Container(
          height: 94,
          padding: const EdgeInsets.fromLTRB(AppSpace.eighteen, AppSpace.lg, AppSpace.eighteen, AppSpace.lg),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadius.hero),
            border: Border.all(color: AppColors.card),
          ),
          child: Row(
            children: [
              Container(
                width: 50,
                height: 50,
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.10),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: AppColors.primary, size: 24),
              ),
              const SizedBox(width: AppSpace.fourteen),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: AppFontSize.f17,
                        fontWeight: FontWeight.w700,
                        height: 1.1,
                      ),
                    ),
                    const SizedBox(height: AppSpace.sm),
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: AppFontSize.f14,
                        fontWeight: FontWeight.w500,
                        height: 1,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpace.md),
              const Icon(
                Icons.chevron_right_rounded,
                color: AppColors.textSecondary,
                size: 24,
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
      color: AppColors.card,
      borderRadius: BorderRadius.circular(AppRadius.xl),
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(AppRadius.xl),
        child: Container(
          height: 56,
          alignment: Alignment.center,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.logout_rounded, color: AppColors.error, size: 22),
              const SizedBox(width: AppSpace.ten),
              const Text(
                'Log out',
                style: TextStyle(
                  color: AppColors.error,
                  fontSize: AppFontSize.f17,
                  fontWeight: FontWeight.w800,
                  height: 1,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
