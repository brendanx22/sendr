import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../shared/theme/app_theme.dart';
import '../../shared/ui/sendr_ui.dart';
import '../auth/auth_service.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 120),
          children: [
            Row(
              children: [
                const SendrLogoBadge(size: 52),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Your profile',
                        style: Theme.of(context).textTheme.headlineMedium,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Manage payout methods, automations, and security.',
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: AppTheme.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            SendrSurfaceCard(
              child: Column(
                children: [
                  Row(
                    children: [
                      CircleAvatar(
                        radius: 28,
                        backgroundColor: AppTheme.primarySoft,
                        child: Text(
                          'N',
                          style: TextStyle(
                            color: AppTheme.primaryColor,
                            fontWeight: FontWeight.w900,
                            fontSize: 24,
                          ),
                        ),
                      ),
                      SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Nwanne Okafor',
                              style: TextStyle(
                                color: AppTheme.textPrimary,
                                fontSize: 18,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            SizedBox(height: 4),
                            Text(
                              'Premium transfer account',
                              style: TextStyle(
                                color: AppTheme.textSecondary,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                      SendrPill(
                        label: 'Verified',
                        backgroundColor: Color(0xFFE6F8F1),
                        textColor: AppTheme.successColor,
                        icon: Icons.verified_rounded,
                      ),
                    ],
                  ),
                  SizedBox(height: 20),
                  SendrInfoRow(label: 'Email', value: 'nwanne@sendr.app'),
                  SizedBox(height: 14),
                  SendrInfoRow(label: 'Phone', value: '+1 302 555 0199'),
                  SizedBox(height: 14),
                  SendrInfoRow(label: 'Home corridor', value: 'USD to NGN'),
                ],
              ),
            ),
            const SizedBox(height: 20),
            SendrSectionTitle(title: 'Tools'),
            const SizedBox(height: 12),
            _ProfileActionTile(
              icon: Icons.account_balance_wallet_outlined,
              title: 'Funding sources',
              subtitle: 'Manage bank accounts and cards',
              onTap: () => context.push('/funding'),
            ),
            const SizedBox(height: 12),
            _ProfileActionTile(
              icon: Icons.autorenew_rounded,
              title: 'Recurring transfers',
              subtitle: 'Schedule repeat payments home',
              onTap: () => context.push('/recurring'),
            ),
            const SizedBox(height: 12),
            const _ProfileActionTile(
              icon: Icons.shield_outlined,
              title: 'Security',
              subtitle: 'Biometrics, OTP, and device approvals',
            ),
            const SizedBox(height: 12),
            const _ProfileActionTile(
              icon: Icons.support_agent_outlined,
              title: 'Support',
              subtitle: 'Chat, help center, and transfer protection',
            ),
            const SizedBox(height: 24),
            OutlinedButton.icon(
              onPressed: () {
                ref.read(authServiceProvider.notifier).logout();
                context.go('/welcome');
              },
              icon: const Icon(Icons.logout_rounded),
              label: const Text('Log out'),
            ),
          ],
        ),
      ),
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
    return SendrSurfaceCard(
      padding: const EdgeInsets.all(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(24),
        child: Row(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: AppTheme.primarySoft,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Icon(icon, color: AppTheme.primaryColor),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    subtitle,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ),
            const Icon(
              Icons.chevron_right_rounded,
              color: AppTheme.textSecondary,
            ),
          ],
        ),
      ),
    );
  }
}
