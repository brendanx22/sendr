import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/tokens.dart';

class HomeDashboardScreen extends StatelessWidget {
  const HomeDashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.neonBackground,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            // Header
            Padding(
              padding: const EdgeInsets.fromLTRB(AppSpace.xxl, AppSpace.xl, AppSpace.xxl, AppSpace.md),
              child: Row(
                children: [
                  _LogoBadge(),
                  const SizedBox(width: AppSpace.lg),
                  const Expanded(
                    child: Text(
                      'Send money,\nnot time.',
                      style: TextStyle(
                        color: AppColors.neonTextPrimary,
                        fontSize: AppFontSize.f28,
                        fontWeight: FontWeight.w900,
                        height: 1.1,
                      ),
                    ),
                  ),
                  _VerifiedBadge(),
                ],
              ),
            ),
            // Scrollable content
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(AppSpace.xxl, 0, AppSpace.xxl, AppSpace.bottomNavClearance),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const SizedBox(height: AppSpace.xxxl),
                    const _AmountSliderCard(),
                    const SizedBox(height: AppSpace.xxxl),
                    const _RecentContacts(),
                    const SizedBox(height: AppSpace.xxxl),
                    const _ActivitySection(),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
      // Floating nav bar
      bottomNavigationBar: _FloatingNavBar(),
    );
  }
}

class _LogoBadge extends StatelessWidget {
  const _LogoBadge();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 42,
      height: 42,
      decoration: BoxDecoration(
        color: AppColors.neonSurface,
        shape: BoxShape.circle,
        border: Border.all(color: AppColors.neonBorder),
      ),
      child: Stack(
        children: [
          Center(
            child: Container(
              width: 18,
              height: 18,
              decoration: BoxDecoration(
                color: AppColors.neonAccent,
                shape: BoxShape.circle,
              ),
            ),
          ),
          Positioned(
            top: 12,
            left: 12,
            child: Container(
              width: 16,
              height: 16,
              decoration: BoxDecoration(
                color: AppColors.neonSurface,
                shape: BoxShape.circle,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _VerifiedBadge extends StatelessWidget {
  const _VerifiedBadge();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.md, vertical: AppSpace.xs),
      decoration: BoxDecoration(
        color: AppColors.neonSurface,
        borderRadius: BorderRadius.circular(AppRadius.pill),
        border: Border.all(color: AppColors.neonBorder),
      ),
      child: Row(
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(
              color: AppColors.neonAccent,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: AppSpace.sm),
          const Text(
            'Verified',
            style: TextStyle(
              color: AppColors.neonTextPrimary,
              fontSize: AppFontSize.f12,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _AmountSliderCard extends StatefulWidget {
  const _AmountSliderCard();

  @override
  State<_AmountSliderCard> createState() => _AmountSliderCardState();
}

class _AmountSliderCardState extends State<_AmountSliderCard> {
  double _sendValue = 250.0; // GBP
  static const _rate = 1940.0; // 1 GBP = 1940 NGN
  static const _fee = 2.50;

  double get _receiveValue => _sendValue * _rate;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpace.xxl),
      decoration: BoxDecoration(
        color: AppColors.neonCard,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: AppColors.neonBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // YOU SEND
          Row(
            children: [
              Text(
                'YOU SEND',
                style: TextStyle(
                  color: AppColors.neonTextMuted,
                  fontSize: AppFontSize.f12,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1,
                ),
              ),
              const Spacer(),
              Text(
                '£',
                style: TextStyle(
                  color: AppColors.neonTextSecondary,
                  fontSize: AppFontSize.f20,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpace.sm),
          Text(
            _sendValue.toStringAsFixed(2),
            style: const TextStyle(
              color: AppColors.neonTextPrimary,
              fontSize: AppFontSize.f34,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: AppSpace.xl),
          // THEY GET
          Row(
            children: [
              Text(
                'THEY GET',
                style: TextStyle(
                  color: AppColors.neonTextMuted,
                  fontSize: AppFontSize.f12,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1,
                ),
              ),
              const Spacer(),
              Text(
                '₦',
                style: TextStyle(
                  color: AppColors.neonTextSecondary,
                  fontSize: AppFontSize.f20,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpace.sm),
          Text(
            '₦${_receiveValue.toStringAsFixed(0)}',
            style: const TextStyle(
              color: AppColors.neonTextPrimary,
              fontSize: AppFontSize.f34,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: AppSpace.xl),
          // Slider
          Theme(
            data: Theme.of(context).copyWith(
              sliderTheme: SliderThemeData(
                trackHeight: 4,
                thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 12),
                overlayShape: const RoundSliderOverlayShape(overlayRadius: 20),
                activeTrackColor: AppColors.neonAccent,
                inactiveTrackColor: AppColors.neonBorder,
                thumbColor: AppColors.neonAccent,
                overlayColor: AppColors.neonAccentDim,
              ),
            ),
            child: Slider(
              value: _sendValue,
              min: 10,
              max: 5000,
              divisions: 100,
              onChanged: (v) => setState(() => _sendValue = v),
            ),
          ),
          const SizedBox(height: AppSpace.xl),
          // Rate + fee
          Row(
            children: [
              Text(
                '£1 = ₦${_rate.toStringAsFixed(0)}',
                style: TextStyle(
                  color: AppColors.neonTextSecondary,
                  fontSize: AppFontSize.f13,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const Spacer(),
              Text(
                'fee £${_fee.toStringAsFixed(2)}',
                style: TextStyle(
                  color: AppColors.neonTextSecondary,
                  fontSize: AppFontSize.f13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpace.xl),
          // Send button
          Material(
            color: AppColors.neonAccent,
            borderRadius: BorderRadius.circular(AppRadius.xl),
            child: InkWell(
              onTap: () => context.go('/send'),
              borderRadius: BorderRadius.circular(AppRadius.xl),
              child: Container(
                height: 56,
                alignment: Alignment.center,
                child: const Text(
                  'Send money',
                  style: TextStyle(
                    color: AppColors.neonBackground,
                    fontSize: AppFontSize.f16,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _RecentContacts extends StatelessWidget {
  const _RecentContacts();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'RECENT',
          style: TextStyle(
            color: AppColors.neonTextMuted,
            fontSize: AppFontSize.f12,
            fontWeight: FontWeight.w700,
            letterSpacing: 1,
          ),
        ),
        const SizedBox(height: AppSpace.lg),
        SizedBox(
          height: 72,
          child: ListView(
            scrollDirection: Axis.horizontal,
            children: [
              _ContactAvatar(name: 'Mum', initial: 'M'),
              const SizedBox(width: AppSpace.md),
              _ContactAvatar(name: 'Tunde', initial: 'T'),
              const SizedBox(width: AppSpace.md),
              _ContactAvatar(name: 'Ada', initial: 'A'),
              const SizedBox(width: AppSpace.md),
              _ContactAvatar(name: null, initial: null),
            ],
          ),
        ),
      ],
    );
  }
}

class _ContactAvatar extends StatelessWidget {
  final String? name;
  final String? initial;

  const _ContactAvatar({this.name, this.initial});

  @override
  Widget build(BuildContext context) {
    final isNew = name == null;
    return Column(
      children: [
        Container(
          width: 56,
          height: 56,
          decoration: BoxDecoration(
            color: isNew ? AppColors.neonAccent : AppColors.neonCardLight,
            shape: BoxShape.circle,
            border: Border.all(color: AppColors.neonBorder),
          ),
          child: Center(
            child: isNew
                ? const Icon(Icons.add, color: AppColors.neonBackground, size: 24)
                : Text(
                    initial!,
                    style: const TextStyle(
                      color: AppColors.neonTextPrimary,
                      fontSize: AppFontSize.f18,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
          ),
        ),
        const SizedBox(height: AppSpace.xs),
        if (name != null)
          Text(
            name!,
            style: TextStyle(
              color: AppColors.neonTextSecondary,
              fontSize: AppFontSize.f12,
              fontWeight: FontWeight.w600,
            ),
          ),
      ],
    );
  }
}

class _ActivitySection extends StatelessWidget {
  const _ActivitySection();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'ACTIVITY',
          style: TextStyle(
            color: AppColors.neonTextMuted,
            fontSize: AppFontSize.f12,
            fontWeight: FontWeight.w700,
            letterSpacing: 1,
          ),
        ),
        const SizedBox(height: AppSpace.lg),
        _ActivityItem(
          name: 'Mum',
          time: 'Today',
          amount: '-£250.00',
          status: 'Delivered',
        ),
        const SizedBox(height: AppSpace.md),
        _ActivityItem(
          name: 'Tunde',
          time: 'Last week',
          amount: '-£120.00',
          status: 'Delivered',
        ),
      ],
    );
  }
}

class _ActivityItem extends StatelessWidget {
  final String name;
  final String time;
  final String amount;
  final String status;

  const _ActivityItem({
    required this.name,
    required this.time,
    required this.amount,
    required this.status,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpace.lg),
      decoration: BoxDecoration(
        color: AppColors.neonCard,
        borderRadius: BorderRadius.circular(AppRadius.xl),
        border: Border.all(color: AppColors.neonBorder),
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: AppColors.neonCardLight,
              shape: BoxShape.circle,
            ),
            child: Center(
              child: Text(
                name[0],
                style: const TextStyle(
                  color: AppColors.neonTextPrimary,
                  fontSize: AppFontSize.f16,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ),
          const SizedBox(width: AppSpace.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  style: const TextStyle(
                    color: AppColors.neonTextPrimary,
                    fontSize: AppFontSize.f15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: AppSpace.xxs),
                Text(
                  time,
                  style: TextStyle(
                    color: AppColors.neonTextMuted,
                    fontSize: AppFontSize.f12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpace.md),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                amount,
                style: const TextStyle(
                  color: AppColors.neonTextPrimary,
                  fontSize: AppFontSize.f15,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: AppSpace.xxs),
              Text(
                status,
                style: const TextStyle(
                  color: AppColors.neonAccent,
                  fontSize: AppFontSize.f12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _FloatingNavBar extends StatelessWidget {
  const _FloatingNavBar();

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(AppSpace.xxl, 0, AppSpace.xxl, AppSpace.xl),
      height: 64,
      decoration: BoxDecoration(
        color: AppColors.neonSurface,
        borderRadius: BorderRadius.circular(AppRadius.xxxl),
        border: Border.all(color: AppColors.neonBorder),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          _NavItem(icon: Icons.home_rounded, active: true),
          _NavItem(icon: Icons.swap_horiz_rounded, active: false),
          _NavItem(icon: Icons.access_time_rounded, active: false),
          _NavItem(icon: Icons.person_rounded, active: false),
        ],
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  final IconData icon;
  final bool active;

  const _NavItem({required this.icon, required this.active});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () {},
      borderRadius: BorderRadius.circular(AppRadius.pill),
      child: Container(
        width: 44,
        height: 44,
        decoration: BoxDecoration(
          color: active ? AppColors.neonAccent : null,
          shape: BoxShape.circle,
        ),
        child: Icon(
          icon,
          color: active ? AppColors.neonBackground : AppColors.neonTextMuted,
          size: 22,
        ),
      ),
    );
  }
}
