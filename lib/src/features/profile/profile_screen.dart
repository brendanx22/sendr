import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../shared/theme/app_theme.dart';
import '../auth/auth_service.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      body: SafeArea(
        bottom: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 460),
            child: Column(
              children: [
                const SizedBox(height: 16),
                const _ProfileHeader(),
                const SizedBox(height: 26),
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(24, 0, 24, 132),
                    children: [
                      const _ProfileCard(),
                      const SizedBox(height: 24),
                      const Text(
                        'Tools',
                        style: TextStyle(
                          color: AppTheme.textPrimary,
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 14),
                      _ProfileActionTile(
                        icon: Icons.account_balance_wallet_outlined,
                        title: 'Funding sources',
                        subtitle: 'Manage bank accounts and cards',
                        onTap: () => context.push('/funding'),
                      ),
                      const SizedBox(height: 14),
                      _ProfileActionTile(
                        icon: Icons.autorenew_rounded,
                        title: 'Recurring transfers',
                        subtitle: 'Schedule repeat payments home',
                        onTap: () => context.push('/recurring'),
                      ),
                      const SizedBox(height: 14),
                      _ProfileActionTile(
                        icon: Icons.shield_outlined,
                        title: 'Security',
                        subtitle: 'Biometrics, OTP, and device approvals',
                        onTap: () => context.push('/two-factor'),
                      ),
                      const SizedBox(height: 14),
                      _ProfileActionTile(
                        icon: Icons.notifications_outlined,
                        title: 'Notification preferences',
                        subtitle: 'Choose which updates you receive',
                        onTap: () => context.push('/notification-preferences'),
                      ),
                      const SizedBox(height: 14),
                      _ProfileActionTile(
                        icon: Icons.language_rounded,
                        title: 'Language & currency',
                        subtitle: 'Choose how SendR is displayed',
                        onTap: () => context.push('/preferences'),
                      ),
                      const SizedBox(height: 14),
                      _ProfileActionTile(
                        icon: Icons.bar_chart_outlined,
                        title: 'Limits & Verification',
                        subtitle:
                            'View your sending limits and verification tier',
                        onTap: () => context.push('/limits'),
                      ),
                      const SizedBox(height: 14),
                      _ProfileActionTile(
                        icon: Icons.receipt_long_outlined,
                        title: 'Billing & Fees',
                        subtitle:
                            'View your fee history and billing information',
                        onTap: () => context.push('/billing'),
                      ),
                      const SizedBox(height: 14),
                      _ProfileActionTile(
                        icon: Icons.history_outlined,
                        title: 'Activity Log',
                        subtitle: 'View your account activity history',
                        onTap: () => context.push('/audit-log'),
                      ),
                      const SizedBox(height: 14),
                      _ProfileActionTile(
                        icon: Icons.card_giftcard_outlined,
                        title: 'Referral Program',
                        subtitle: 'Earn rewards by referring friends',
                        onTap: () => context.push('/referral'),
                      ),
                      const SizedBox(height: 14),
                      _ProfileActionTile(
                        icon: Icons.support_agent_outlined,
                        title: 'Support',
                        subtitle: 'Chat, help center, and transfer protection',
                        onTap: () => context.push('/support'),
                      ),
                      const SizedBox(height: 14),
                      _ProfileActionTile(
                        icon: Icons.description_outlined,
                        title: 'Terms & privacy',
                        subtitle: 'Read SendR policies',
                        onTap: () => context.push('/terms'),
                      ),
                      const SizedBox(height: 14),
                      _ProfileActionTile(
                        icon: Icons.wifi_off_rounded,
                        title: 'Preview offline state',
                        subtitle: 'See the no connection screen',
                        onTap: () => context.push('/offline'),
                      ),
                      const SizedBox(height: 14),
                      _ProfileActionTile(
                        icon: Icons.receipt_long_outlined,
                        title: 'Preview empty history',
                        subtitle: 'See the first-transfer state',
                        onTap: () => context.push('/history?previewEmpty=true'),
                      ),
                      const SizedBox(height: 32),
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
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Stack(
        alignment: Alignment.center,
        children: [
          const Text(
            'Your Profile',
            style: TextStyle(
              color: AppTheme.textPrimary,
              fontSize: 22,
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
    final auth = ref.watch(authServiceProvider);
    final rawName = auth.fullName?.trim() ?? '';
    final name = rawName.isNotEmpty ? rawName : (auth.email ?? 'Sendr user');
    final words = name.trim().split(RegExp(r'\s+'));
    final initials = words.isEmpty || words.first.isEmpty
        ? 'S'
        : (words.first[0] + (words.length > 1 ? words.last[0] : ''))
            .toUpperCase();
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(28),
      child: Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(28),
          border: Border.all(color: Colors.white),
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
                      colors: [AppTheme.primaryDark, AppTheme.secondaryColor],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    shape: BoxShape.circle,
                  ),
                  child: Center(
                    child: Text(
                      initials,
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                        fontSize: 22,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        name,
                        style: TextStyle(
                          color: AppTheme.textPrimary,
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          height: 1.1,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Premium transfer account',
                        style: TextStyle(
                          color: AppTheme.textSecondary,
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          height: 1.1,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: AppTheme.successColor.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.verified_rounded,
                        color: AppTheme.successColor,
                        size: 16,
                      ),
                      const SizedBox(width: 6),
                      const Text(
                        'Verified',
                        style: TextStyle(
                          color: AppTheme.successColor,
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
            _InfoRow(label: 'Email', value: auth.email ?? 'Not provided'),
            const SizedBox(height: 16),
            _InfoRow(label: 'Phone', value: auth.phone ?? 'Not provided'),
            const SizedBox(height: 16),
            _InfoRow(label: 'Home corridor', value: 'USD to NGN'),
            const SizedBox(height: 18),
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
        Text(
          label,
          style: const TextStyle(
            color: AppTheme.textSecondary,
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(width: 18),
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.right,
            maxLines: 1,
            style: const TextStyle(
              color: AppTheme.textPrimary,
              fontSize: 15,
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
      color: Colors.white,
      borderRadius: BorderRadius.circular(28),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(28),
        child: Container(
          height: 94,
          padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(28),
            border: Border.all(color: Colors.white),
          ),
          child: Row(
            children: [
              Container(
                width: 50,
                height: 50,
                decoration: BoxDecoration(
                  color: AppTheme.primaryColor.withValues(alpha: 0.10),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: AppTheme.primaryColor, size: 24),
              ),
              const SizedBox(width: 14),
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
                        color: AppTheme.textPrimary,
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        height: 1.1,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppTheme.textSecondary,
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                        height: 1,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              const Icon(
                Icons.chevron_right_rounded,
                color: AppTheme.textSecondary,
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
      color: Colors.white,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          height: 56,
          alignment: Alignment.center,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.logout_rounded, color: AppTheme.errorColor, size: 22),
              const SizedBox(width: 10),
              const Text(
                'Log out',
                style: TextStyle(
                  color: AppTheme.errorColor,
                  fontSize: 17,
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
