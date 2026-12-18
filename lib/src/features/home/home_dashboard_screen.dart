import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/tokens.dart';

class HomeDashboardScreen extends StatelessWidget {
  const HomeDashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.warmBase,
      body: Stack(
        children: [
          // Rich warm gradient background (same as auth screens)
          Positioned.fill(
            child: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    AppColors.warmTop,
                    AppColors.warmMid,
                    AppColors.warmTransition,
                    AppColors.warmDeep,
                    AppColors.warmBase,
                  ],
                  stops: [0.0, 0.28, 0.55, 0.80, 1.0],
                ),
              ),
            ),
          ),

          // Top-right radial glow for depth
          Positioned.fill(
            child: Container(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: const Alignment(0.85, -0.85),
                  radius: 1.35,
                  colors: [
                    AppColors.warmHighlight.withValues(alpha: 0.42),
                    AppColors.warmAura.withValues(alpha: 0.25),
                    AppColors.warmGlow.withValues(alpha: 0.10),
                    AppColors.warmOuter.withValues(alpha: 0.03),
                    AppColors.transparent,
                  ],
                  stops: const [0.0, 0.30, 0.60, 0.85, 1.0],
                ),
              ),
            ),
          ),

          // Main content
          SafeArea(
            bottom: false,
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 460),
                child: const _HomeContent(),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _HomeContent extends StatelessWidget {
  const _HomeContent();

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        AppSpace.xxl,
        AppSpace.xxl,
        AppSpace.xxl,
        AppSpace.bottomNavClearance,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const _TopBar(),
          const SizedBox(height: AppSpace.thirtysix),
          const _WalletCard(),
          const SizedBox(height: AppSpace.twentyeight),
          const _ActionTiles(),
          const SizedBox(height: AppSpace.thirtysix),
          const _TransactionSection(),
        ],
      ),
    );
  }
}

class _TopBar extends StatelessWidget {
  const _TopBar();

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const _ProfileAvatar(),
        const SizedBox(width: AppSpace.fourteen),
        const Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Good Morning',
                style: TextStyle(
                  color: AppColors.textOnDarkMuted,
                  fontSize: AppFontSize.f14,
                  fontWeight: FontWeight.w500,
                  height: 1.1,
                ),
              ),
              SizedBox(height: AppSpace.xs),
              Text(
                'Jane Cooper',
                style: TextStyle(
                  color: AppColors.textOnDark,
                  fontSize: AppFontSize.f18,
                  fontWeight: FontWeight.w800,
                  height: 1.1,
                ),
              ),
            ],
          ),
        ),
        _NotificationButton(
          onTap: () => context.push('/notifications'),
        ),
      ],
    );
  }
}

class _ProfileAvatar extends StatelessWidget {
  const _ProfileAvatar();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 50,
      height: 50,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          colors: [AppColors.primaryDark, AppColors.secondary],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        border: Border.all(
          color: AppColors.textOnDark.withValues(alpha: 0.1),
          width: AppSpace.xxs,
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.18),
            blurRadius: 16,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: const Center(
        child: Text(
          'JC',
          style: TextStyle(
            color: AppColors.textOnDark,
            fontSize: AppFontSize.f14,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
    );
  }
}

class _NotificationButton extends StatelessWidget {
  final VoidCallback onTap;

  const _NotificationButton({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.warmBase.withValues(alpha: 0.4),
      shape: const CircleBorder(),
      child: InkWell(
        onTap: onTap,
        customBorder: const CircleBorder(),
        child: Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(
              color: AppColors.textOnDark.withValues(alpha: 0.15),
            ),
            boxShadow: [
              BoxShadow(
                color: AppColors.primary.withValues(alpha: 0.12),
                blurRadius: 18,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Stack(
            children: [
              const Center(
                child: Icon(
                  Icons.notifications_none_rounded,
                  color: AppColors.textOnDark,
                  size: 24,
                ),
              ),
              Positioned(
                top: 12,
                right: 12,
                child: Container(
                  width: AppSpace.sm,
                  height: AppSpace.sm,
                  decoration: BoxDecoration(
                    color: AppColors.secondary,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: AppColors.warmBase,
                      width: 1.4,
                    ),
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

class _WalletCard extends StatelessWidget {
  const _WalletCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 200,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppRadius.card),
        gradient: LinearGradient(
          colors: [
            AppColors.warmHighlight,
            AppColors.warmAura,
            AppColors.primaryLight,
          ],
          stops: [0, 0.5, 1],
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.warmHighlight.withValues(alpha: 0.25),
            blurRadius: 32,
            offset: const Offset(0, 20),
          ),
        ],
        border: Border.all(
          color: AppColors.textOnDark.withValues(alpha: 0.1),
          width: 1,
        ),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppRadius.card),
        child: Stack(
          children: [
            // Subtle inner glow pattern
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(AppRadius.card),
                  gradient: RadialGradient(
                    center: const Alignment(-0.3, -0.5),
                    radius: 1.8,
                    colors: [
                      AppColors.textOnDark.withValues(alpha: 0.08),
                      AppColors.transparent,
                    ],
                  ),
                ),
              ),
            ),
            Padding(
              padding: EdgeInsets.fromLTRB(
                AppSpace.xxl,
                AppSpace.xxl,
                AppSpace.xxl,
                AppSpace.xxl,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Sendr',
                        style: TextStyle(
                          color: AppColors.textOnDark,
                          fontSize: AppFontSize.f19,
                          fontWeight: FontWeight.w900,
                          height: 1,
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpace.md,
                          vertical: AppSpace.five,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.warmBase.withValues(alpha: 0.25),
                          borderRadius: BorderRadius.circular(AppRadius.sm),
                          border: Border.all(
                            color: AppColors.textOnDark.withValues(alpha: 0.15),
                          ),
                        ),
                        child: const Text(
                          'USD',
                          style: TextStyle(
                            color: AppColors.textOnDark,
                            fontSize: AppFontSize.f12,
                            fontWeight: FontWeight.w900,
                            height: 1,
                          ),
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: 38),
                  Text(
                    'Current Balance',
                    style: TextStyle(
                      color: AppColors.textOnDarkMuted,
                      fontSize: AppFontSize.f13,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  SizedBox(height: AppSpace.nine),
                  Text(
                    '\$12,505.58',
                    style: TextStyle(
                      color: AppColors.textOnDark,
                      fontSize: AppFontSize.f36,
                      fontWeight: FontWeight.w900,
                      height: 1,
                      letterSpacing: -0.5,
                    ),
                  ),
                  Spacer(),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        '**** **** **** 6925',
                        style: TextStyle(
                          color: AppColors.textOnDarkMuted,
                          fontSize: AppFontSize.f13,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.5,
                        ),
                      ),
                      Text(
                        'USD Wallet',
                        textAlign: TextAlign.right,
                        style: TextStyle(
                          color: AppColors.textOnDarkMuted,
                          fontSize: AppFontSize.f12,
                          fontWeight: FontWeight.w600,
                          height: 1.15,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ActionTiles extends StatelessWidget {
  const _ActionTiles();

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _ActionTile(
            icon: Icons.send_rounded,
            label: 'Send',
            onTap: () => context.go('/send'),
          ),
        ),
        const SizedBox(width: AppSpace.lg),
        Expanded(
          child: _ActionTile(
            icon: Icons.request_page_rounded,
            label: 'Request',
            onTap: () {},
          ),
        ),
        const SizedBox(width: AppSpace.lg),
        Expanded(
          child: _ActionTile(
            icon: Icons.account_balance_wallet_rounded,
            label: 'Add Fund',
            onTap: () => context.push('/funding'),
          ),
        ),
      ],
    );
  }
}

class _ActionTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _ActionTile({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.warmBase.withValues(alpha: 0.3),
      borderRadius: BorderRadius.circular(AppRadius.xl),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.xl),
        child: Container(
          height: 96,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadius.xl),
            border: Border.all(
              color: AppColors.textOnDark.withValues(alpha: 0.12),
            ),
            boxShadow: [
              BoxShadow(
                color: AppColors.warmHighlight.withValues(alpha: 0.08),
                blurRadius: 24,
                offset: const Offset(0, 12),
              ),
            ],
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: AppSpace.thirtysix,
                height: AppSpace.thirtysix,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [AppColors.warmHighlight, AppColors.warmAura],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: AppColors.textOnDark, size: 18),
              ),
              const SizedBox(height: AppSpace.md),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: AppColors.textOnDark,
                  fontSize: AppFontSize.f14,
                  fontWeight: FontWeight.w700,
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

class _TransactionSection extends StatelessWidget {
  const _TransactionSection();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            const Expanded(
              child: Text(
                'Recent Activity',
                style: TextStyle(
                  color: AppColors.textOnDark,
                  fontSize: AppFontSize.f18,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            GestureDetector(
              onTap: () => context.go('/history'),
              child: const Text(
                'View All',
                style: TextStyle(
                  color: AppColors.textOnDarkMuted,
                  fontSize: AppFontSize.f14,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpace.twentytwo),
        const _TransactionItem(
          icon: Icons.account_balance_rounded,
          title: 'Aisha Bello',
          subtitle: 'Bank transfer - May 29',
          amount: '\$240.00',
        ),
        const _TransactionItem(
          icon: Icons.phone_android_rounded,
          title: 'Mobile top-up',
          subtitle: 'Airtime - May 15',
          amount: '\$19.99',
        ),
        const _TransactionItem(
          icon: Icons.credit_card_rounded,
          title: 'Card funding',
          subtitle: 'Wallet - May 3',
          amount: '\$120.00',
        ),
        const _TransactionItem(
          icon: Icons.schedule_rounded,
          title: 'Recurring send',
          subtitle: 'Scheduled - May 1',
          amount: '\$85.50',
        ),
      ],
    );
  }
}

class _TransactionItem extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final String amount;

  const _TransactionItem({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.amount,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: AppSpace.twentytwo),
      child: Container(
        padding: EdgeInsets.all(AppSpace.lg),
        decoration: BoxDecoration(
          color: AppColors.warmBase.withValues(alpha: 0.25),
          borderRadius: BorderRadius.circular(AppRadius.xl),
          border: Border.all(
            color: AppColors.textOnDark.withValues(alpha: 0.08),
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 46,
              height: 46,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [AppColors.warmHighlight, AppColors.warmAura],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: AppColors.textOnDark, size: 20),
            ),
            const SizedBox(width: AppSpace.lg),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: AppColors.textOnDark,
                      fontSize: AppFontSize.f15,
                      fontWeight: FontWeight.w800,
                      height: 1.1,
                    ),
                  ),
                  const SizedBox(height: AppSpace.five),
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: AppColors.textOnDarkMuted,
                      fontSize: AppFontSize.f13,
                      fontWeight: FontWeight.w500,
                      height: 1.1,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppSpace.md),
            Text(
              amount,
              style: const TextStyle(
                color: AppColors.textOnDark,
                fontSize: AppFontSize.f17,
                fontWeight: FontWeight.w800,
                height: 1,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
