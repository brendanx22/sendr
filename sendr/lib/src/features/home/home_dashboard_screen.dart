import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../core/config/corridor_config.dart';
import '../../core/config/country_config.dart';
import '../../core/money/money.dart';
import '../../core/theme/tokens.dart';
import '../auth/auth_service.dart';
import '../../shared/ui/sendr_ui.dart';
import '../transfer/data/quote_service.dart';
import '../transfer/data/transfer_models.dart';
import '../transfer/data/transfer_service.dart';
import '../transfer/fx_service.dart';
import '../wallet/wallet_balance_service.dart';
import '../profile/notifications_service.dart';

class _ActivityRowData {
  final String? transferId;
  final IconData icon;
  final Color badgeColor;
  final String title;
  final String subtitle;
  final String amount;
  final String? secondaryAmount;

  const _ActivityRowData({
    this.transferId,
    required this.icon,
    required this.badgeColor,
    required this.title,
    required this.subtitle,
    required this.amount,
    this.secondaryAmount,
  });
}

class HomeDashboardScreen extends ConsumerStatefulWidget {
  const HomeDashboardScreen({super.key});

  @override
  ConsumerState<HomeDashboardScreen> createState() =>
      _HomeDashboardScreenState();
}

class _HomeDashboardScreenState extends ConsumerState<HomeDashboardScreen>
    with TickerProviderStateMixin {
  List<Transfer> _transfers = const [];
  bool _loadingTransfers = true;

  /// 1 = brown hero fully open, 0 = collapsed to the amount only.
  /// Playback is its own animation, not a mapping of scroll offset.
  late final AnimationController _heroController;
  bool _heroCollapsed = false;
  double _heroDrag = 0;

  @override
  void initState() {
    super.initState();
    _heroController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 480),
      value: 1,
    );
    _loadTransfers();
  }

  @override
  void dispose() {
    _heroController.dispose();
    super.dispose();
  }

  void _setHeroCollapsed(bool collapsed) {
    if (_heroCollapsed == collapsed) return;
    _heroCollapsed = collapsed;
    _heroController.animateTo(
      collapsed ? 0 : 1,
      curve: Curves.easeInOutCubic,
    );
  }

  bool _onScroll(ScrollNotification notification) {
    if (notification.depth != 0) return false;
    if (notification is UserScrollNotification &&
        notification.direction == ScrollDirection.reverse) {
      // Any scroll up the page plays the full collapse. Distance does not
      // decide how far the brown area moves.
      _setHeroCollapsed(true);
      return false;
    }
    if (notification is ScrollUpdateNotification &&
        notification.dragDetails != null) {
      final delta = notification.scrollDelta ?? 0;
      if (delta > 1) {
        _setHeroCollapsed(true);
      } else if (delta < -1 && notification.metrics.pixels <= 24) {
        _setHeroCollapsed(false);
      }
    }
    return false;
  }

  Future<void> _loadTransfers() async {
    try {
      final list = await ref.read(transferServiceProvider).list();
      if (!mounted) return;
      setState(() {
        _transfers = list;
        _loadingTransfers = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loadingTransfers = false);
    }
  }

  ({int num, int den}) _gbpToNgnRate(Map<String, double>? liveRates) {
    // Same cross-rate math the quote engine uses, so the dashboard
    // never shows a different price than the send flow charges.
    final ratePerPound = fxRateValue('GBP', 'NGN', liveRates);
    return (num: (ratePerPound * 100).round(), den: 100);
  }

  String _accountHintFor(CountryConfig country) {
    return switch (country.isoCode) {
      'NG' => 'NUBAN 0123456789 • SendR Payout',
      'GB' => 'Sort code 04-00-75 • •••• 6925',
      _ => 'SendR ${country.currencyCode} Account • •••• 6925',
    };
  }

  void _showSheet({
    required List<Widget> Function(BuildContext sheetContext) buildChildren,
  }) {
    showSendrBottomSheet<void>(
      context: context,
      builder: (sheetContext) => Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: buildChildren(sheetContext),
      ),
    );
  }

  void _openReceiveSheet(String userName, CountryConfig country) {
    final cleanHandle = userName
        .trim()
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]'), '');
    final tag = '@${cleanHandle.isEmpty ? 'sendruser' : cleanHandle}';
    final accountHint = _accountHintFor(country);
    final badgeColor =
        country.currencyCode == 'NGN' ? AppColors.badgeTeal : AppColors.badgeIndigo;

    _showSheet(
      buildChildren: (sheetContext) => [
        Row(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: badgeColor.withValues(alpha: 0.14),
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.south_west_rounded,
                color: badgeColor,
                size: 20,
              ),
            ),
            const SizedBox(width: AppSpace.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Receive ${country.currencyCode}',
                    style: const TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: AppFontSize.f18,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: AppSpace.xxs),
                  const Text(
                    'Share your SendR tag or local account details',
                    style: TextStyle(
                      color: AppColors.textMutedLight,
                      fontSize: AppFontSize.f13,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpace.xl),
        _CopyDetailRow(
          label: 'SendR Tag',
          value: tag,
          onCopy: () => _copyAndNotify(sheetContext, tag, 'SendR tag'),
        ),
        const SizedBox(height: AppSpace.md),
        _CopyDetailRow(
          label: '${country.currencyCode} Details',
          value: accountHint,
          onCopy: () => _copyAndNotify(
            sheetContext,
            accountHint,
            'Account details',
          ),
        ),
        const SizedBox(height: AppSpace.xl),
        SizedBox(
          height: 52,
          child: ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: AppColors.textOnDark,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppRadius.pill),
              ),
              elevation: 0,
            ),
            onPressed: () => _copyAndNotify(
              sheetContext,
              'https://sendr.app/pay/$tag',
              'Payment link',
            ),
            icon: const Icon(Icons.link_rounded, size: 20),
            label: const Text(
              'Copy Payment Link',
              style: TextStyle(
                fontSize: AppFontSize.f15,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ),
      ],
    );
  }

  void _openQuickActionsSheet() {
    _showSheet(
      buildChildren: (sheetContext) => [
        const Text(
          'Quick Actions',
          style: TextStyle(
            color: AppColors.textPrimary,
            fontSize: AppFontSize.f18,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: AppSpace.lg),
        _QuickSheetAction(
          icon: Icons.account_balance_wallet_rounded,
          badgeColor: AppColors.badgeTeal,
          title: 'Add Funds',
          subtitle: 'Top up via debit card or bank transfer',
          onTap: () {
            Navigator.of(sheetContext).pop();
            context.push('/funding');
          },
        ),
        const SizedBox(height: AppSpace.md),
        _QuickSheetAction(
          icon: Icons.autorenew_rounded,
          badgeColor: AppColors.badgeIndigo,
          title: 'Schedule Recurring Send',
          subtitle: 'Automate weekly or monthly transfers home',
          onTap: () {
            Navigator.of(sheetContext).pop();
            context.push('/setup-recurring');
          },
        ),
        const SizedBox(height: AppSpace.md),
        _QuickSheetAction(
          icon: Icons.person_add_alt_1_rounded,
          badgeColor: AppColors.badgeAmber,
          title: 'Add Recipient',
          subtitle: 'Save a Nigerian bank account',
          onTap: () {
            Navigator.of(sheetContext).pop();
            context.push('/add-recipient');
          },
        ),
      ],
    );
  }

  void _copyAndNotify(BuildContext sheetContext, String value, String label) {
    Clipboard.setData(ClipboardData(text: value));
    Navigator.of(sheetContext).pop();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('$label copied to clipboard'),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authServiceProvider);
    final country = ref.watch(countryConfigProvider);
    final corridor = ref.watch(corridorProvider);
    final fxAsync = ref.watch(fxServiceProvider);
    final liveRates = fxAsync.valueOrNull?.rates;
    final hasUnreadNotifications = ref
        .watch(notificationsServiceProvider)
        .any((n) => !n.isRead);

    final userName = authState.fullName?.trim().isNotEmpty == true
        ? authState.fullName!.trim()
        : 'Jane Cooper';

    final baseGbpBalance = ref.watch(currencyBalanceProvider('GBP'));
    final rate = _gbpToNgnRate(liveRates);
    final ngnBalance = baseGbpBalance.convert(
      rateNum: rate.num,
      rateDen: rate.den,
      targetCurrency: 'NGN',
    );
    final ngnRateDisplay = Money(
      (rate.num * 100) ~/ rate.den,
      'NGN',
    ).formatSymbol();

    // Primary currency is locked to the user's location configuration.
    final isNigeriaLocation = country.currencyCode == 'NGN';
    final primaryBalance = isNigeriaLocation
        ? ngnBalance
        : Money(baseGbpBalance.minorUnits, country.currencyCode);
    final equivalentText = isNigeriaLocation
        ? '≈ ${baseGbpBalance.formatSymbol()} GBP'
        : '≈ ${ngnBalance.formatSymbol()} ${corridor?.receiveCurrency ?? 'NGN'}';
    final locationLabel =
        '${country.flagEmoji} ${country.name} • ${country.currencyCode}';

    final topInset = MediaQuery.paddingOf(context).top;
    final amountBand = AppFontSize.f38 * 1.08 + AppSpace.lg * 2;
    final collapsedHeight = topInset + amountBand;
    final expandedHeight = (MediaQuery.sizeOf(context).height * 0.56)
        .clamp(355.0, 500.0)
        .clamp(collapsedHeight, 500.0);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: AppColors.background,
        body: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AnimatedBuilder(
              animation: _heroController,
              builder: (context, _) {
                final t = _heroController.value;
                final height =
                    collapsedHeight + (expandedHeight - collapsedHeight) * t;
                return Listener(
                  behavior: HitTestBehavior.translucent,
                  onPointerDown: (_) => _heroDrag = 0,
                  onPointerMove: (event) {
                    _heroDrag += event.delta.dy;
                    if (_heroDrag < -12) {
                      _heroDrag = 0;
                      _setHeroCollapsed(true);
                    } else if (_heroDrag > 12) {
                      _heroDrag = 0;
                      _setHeroCollapsed(false);
                    }
                  },
                  child: _HeroBalancePanel(
                    userName: userName,
                    locationLabel: locationLabel,
                    primaryBalance: primaryBalance,
                    equivalentText: equivalentText,
                    onAvatarTap: () => context.go('/profile'),
                    onNotificationsTap: () => context.push('/notifications'),
                    onReceiveTap: () => _openReceiveSheet(userName, country),
                    onPlusTap: _openQuickActionsSheet,
                    onSendTap: () => context.go('/send'),
                    gender: authState.gender,
                    hasUnreadNotifications: hasUnreadNotifications,
                    collapseProgress: t,
                    height: height,
                  ),
                );
              },
            ),
            Expanded(
              child: RefreshIndicator(
                onRefresh: _loadTransfers,
                color: AppColors.primary,
                backgroundColor: AppColors.background,
                child: NotificationListener<ScrollNotification>(
                  onNotification: _onScroll,
                  child: SingleChildScrollView(
                    physics: const AlwaysScrollableScrollPhysics(
                      parent: BouncingScrollPhysics(),
                    ),
                    padding: const EdgeInsets.only(
                      bottom: AppSpace.bottomNavClearance,
                    ),
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 460),
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(
                            AppSpace.xl,
                            AppSpace.xxl,
                            AppSpace.xl,
                            AppSpace.lg,
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              _SectionHeader(
                                title: 'Corridor & Rates',
                                actionLabel: 'Send money',
                                showChevron: true,
                                onActionTap: () => context.go('/send'),
                              ),
                              const SizedBox(height: AppSpace.fourteen),
                              _CorridorRateCard(
                                liveRateLabel: '1 GBP = $ngnRateDisplay',
                                corridorPair: isNigeriaLocation
                                    ? 'NGN ↔ GBP'
                                    : '${country.currencyCode} → ${corridor?.receiveCurrency ?? 'NGN'}',
                                onTap: () => context.go('/send'),
                              ),
                              const SizedBox(height: AppSpace.xxl),
                              _SectionHeader(
                                title: 'Recent Activity',
                                actionLabel: 'View all',
                                onActionTap: () => context.go('/history'),
                              ),
                              const SizedBox(height: AppSpace.fourteen),
                              _ActivityList(
                                loading: _loadingTransfers,
                                items: _buildActivityRows(),
                                onRowTap: (item) {
                                  if (item.transferId != null) {
                                    context.push(
                                      '/transfer-detail/${item.transferId}',
                                    );
                                  } else {
                                    context.go('/history');
                                  }
                                },
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<_ActivityRowData> _buildActivityRows() {
    if (_transfers.isNotEmpty) {
      final dateFmt = DateFormat('MMM d');
      return [
        for (final t in _transfers.take(4))
          _ActivityRowData(
            transferId: t.id,
            icon: _iconForStatus(t.status),
            badgeColor: _colorForStatus(t.status),
            title: t.recipientName,
            subtitle:
                '${t.payoutMethodLabel} • ${dateFmt.format(t.createdAt)}',
            amount: t.sendAmount.formatSymbol(),
            secondaryAmount: t.receiveAmount.formatSymbol(),
          ),
      ];
    }

    return const [
      _ActivityRowData(
        icon: Icons.south_east_rounded,
        badgeColor: AppColors.badgeTeal,
        title: 'Aisha Bello',
        subtitle: 'Bank transfer • NGN',
        amount: '£240.00',
        secondaryAmount: '₦461,880',
      ),
      _ActivityRowData(
        icon: Icons.account_balance_wallet_rounded,
        badgeColor: AppColors.badgeIndigo,
        title: 'Card Funding',
        subtitle: 'Visa •••• 4242 • GBP',
        amount: '+£500.00',
        secondaryAmount: 'Completed',
      ),
      _ActivityRowData(
        icon: Icons.autorenew_rounded,
        badgeColor: AppColors.badgeAmber,
        title: 'Chinedu Okafor',
        subtitle: 'Bank transfer • NGN',
        amount: '£125.00',
        secondaryAmount: '₦240,562',
      ),
    ];
  }

  IconData _iconForStatus(TransferStatus status) {
    return switch (status) {
      TransferStatus.paidOut => Icons.check_rounded,
      TransferStatus.failed || TransferStatus.cancelled => Icons.close_rounded,
      TransferStatus.refunded => Icons.replay_rounded,
      _ => Icons.north_east_rounded,
    };
  }

  Color _colorForStatus(TransferStatus status) {
    return switch (status) {
      TransferStatus.paidOut => AppColors.badgeTeal,
      TransferStatus.failed || TransferStatus.cancelled => AppColors.badgeCoral,
      TransferStatus.refunded => AppColors.badgeAmber,
      _ => AppColors.badgeIndigo,
    };
  }
}

class _HeroBalancePanel extends StatelessWidget {
  final String userName;
  final String locationLabel;
  final Money primaryBalance;
  final String equivalentText;
  final VoidCallback onAvatarTap;
  final VoidCallback onNotificationsTap;
  final VoidCallback onReceiveTap;
  final VoidCallback onPlusTap;
  final VoidCallback onSendTap;
  final Gender gender;
  final bool hasUnreadNotifications;
  final double collapseProgress;
  final double height;

  const _HeroBalancePanel({
    required this.userName,
    required this.locationLabel,
    required this.primaryBalance,
    required this.equivalentText,
    required this.onAvatarTap,
    required this.onNotificationsTap,
    required this.onReceiveTap,
    required this.onPlusTap,
    required this.onSendTap,
    required this.gender,
    required this.hasUnreadNotifications,
    required this.collapseProgress,
    required this.height,
  });

  String get _greeting {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Good morning';
    if (hour < 17) return 'Good afternoon';
    return 'Good evening';
  }

  @override
  Widget build(BuildContext context) {
    final t = collapseProgress.clamp(0.0, 1.0);
    final topInset = MediaQuery.paddingOf(context).top;

    return SizedBox(
      height: height,
      child: SendrWarmHeroContainer(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 460),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpace.xl),
              child: Column(
                children: [
                  SizedBox(height: topInset),
                  Expanded(
                    child: Column(
                      children: [
                        _Collapse(
                          factor: t,
                          child: IgnorePointer(
                            ignoring: t < 0.5,
                            child: Row(
                              children: [
                                SendrGeometricAvatar(
                                  onTap: onAvatarTap,
                                  gender: gender,
                                ),
                                const SizedBox(width: AppSpace.md),
                                Expanded(
                                  child: GestureDetector(
                                    onTap: onAvatarTap,
                                    behavior: HitTestBehavior.opaque,
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Text(
                                          _greeting,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            color: AppColors.textOnDarkMuted,
                                            fontSize: AppFontSize.f12,
                                            fontWeight: FontWeight.w500,
                                            height: 1.15,
                                          ),
                                        ),
                                        const SizedBox(height: AppSpace.xxs),
                                        Text(
                                          userName,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            color: AppColors.textOnDark,
                                            fontSize: AppFontSize.f16,
                                            fontWeight: FontWeight.w700,
                                            height: 1.15,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                                const SizedBox(width: AppSpace.md),
                                _HeroNotificationButton(
                                  onTap: onNotificationsTap,
                                  hasUnread: hasUnreadNotifications,
                                ),
                              ],
                            ),
                          ),
                        ),
                        const Spacer(),
                        _Collapse(
                          factor: t,
                          child: IgnorePointer(
                            ignoring: t < 0.5,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: AppSpace.lg,
                                vertical: AppSpace.seven,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.textOnDark
                                    .withValues(alpha: 0.08),
                                borderRadius:
                                    BorderRadius.circular(AppRadius.pill),
                                border: Border.all(
                                  color: AppColors.authHeroLine
                                      .withValues(alpha: 0.18),
                                ),
                              ),
                              child: Text(
                                locationLabel,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: AppColors.textOnDarkSoft,
                                  fontSize: AppFontSize.f14,
                                  fontWeight: FontWeight.w600,
                                  letterSpacing: 0.1,
                                ),
                              ),
                            ),
                          ),
                        ),
                        SizedBox(height: AppSpace.lg * t),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            primaryBalance.formatSymbol(),
                            maxLines: 1,
                            style: const TextStyle(
                              color: AppColors.textOnDark,
                              fontSize: AppFontSize.f38,
                              fontWeight: FontWeight.w700,
                              height: 1.08,
                              letterSpacing: -1.0,
                              fontFeatures: [FontFeature.tabularFigures()],
                            ),
                          ),
                        ),
                        SizedBox(height: AppSpace.ten * t),
                        _Collapse(
                          factor: t,
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              equivalentText,
                              maxLines: 1,
                              style: const TextStyle(
                                color: AppColors.textOnDarkBright,
                                fontSize: AppFontSize.f15,
                                fontWeight: FontWeight.w500,
                                fontFeatures: [FontFeature.tabularFigures()],
                              ),
                            ),
                          ),
                        ),
                        const Spacer(),
                        _Collapse(
                          factor: t,
                          child: IgnorePointer(
                            ignoring: t < 0.5,
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Flexible(
                                  child: _HeroActionPill(
                                    icon: Icons.south_west_rounded,
                                    label: 'Receive',
                                    onTap: onReceiveTap,
                                  ),
                                ),
                                const SizedBox(width: AppSpace.lg),
                                _HeroCirclePlusButton(onTap: onPlusTap),
                                const SizedBox(width: AppSpace.lg),
                                Flexible(
                                  child: _HeroActionPill(
                                    icon: Icons.north_east_rounded,
                                    label: 'Send',
                                    onTap: onSendTap,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        // Breathing room below the action row — fades out as
                        // the hero collapses so the balance stays centered.
                        SizedBox(height: AppSpace.sm + AppSpace.xxl * t),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Collapses a child to zero height (and fades it) as [factor] goes 1 → 0,
/// so scroll-collapsed sections stop taking layout space instead of merely
/// becoming invisible.
class _Collapse extends StatelessWidget {
  const _Collapse({required this.factor, required this.child});

  final double factor;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final t = factor.clamp(0.0, 1.0);
    return ClipRect(
      child: Align(
        alignment: Alignment.topCenter,
        heightFactor: t,
        child: Opacity(opacity: t, child: child),
      ),
    );
  }
}

class _HeroNotificationButton extends StatelessWidget {
  final VoidCallback onTap;
  final bool hasUnread;

  const _HeroNotificationButton({
    required this.onTap,
    required this.hasUnread,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.textOnDark.withValues(alpha: 0.08),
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
              color: AppColors.authHeroLine.withValues(alpha: 0.24),
            ),
          ),
          child: Stack(
            children: [
              const Center(
                child: Icon(
                  Icons.notifications_none_rounded,
                  color: AppColors.textOnDark,
                  size: 23,
                ),
              ),
              if (hasUnread)
                Positioned(
                  top: 12,
                  right: 13,
                  child: Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: AppColors.badgeCoral,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: AppColors.warmMid,
                        width: 1.3,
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

class _HeroActionPill extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _HeroActionPill({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.transparent,
      borderRadius: BorderRadius.circular(AppRadius.pill),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.pill),
        child: Ink(
          height: 52,
          padding: const EdgeInsets.symmetric(horizontal: AppSpace.xxl),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadius.pill),
            gradient: const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                AppColors.heroPillTop,
                AppColors.heroPillBottom,
              ],
            ),
            border: Border.all(
              color: AppColors.authHeroLine.withValues(alpha: 0.20),
            ),
            boxShadow: [
              BoxShadow(
                color: AppColors.warmBase.withValues(alpha: 0.45),
                blurRadius: 16,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, color: AppColors.textOnDarkSoft, size: 17),
                const SizedBox(width: AppSpace.sm),
                Text(
                  label,
                  style: const TextStyle(
                    color: AppColors.textOnDarkSoft,
                    fontSize: AppFontSize.f15,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _HeroCirclePlusButton extends StatelessWidget {
  final VoidCallback onTap;

  const _HeroCirclePlusButton({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.transparent,
      shape: const CircleBorder(),
      child: InkWell(
        onTap: onTap,
        customBorder: const CircleBorder(),
        child: Ink(
          width: 58,
          height: 58,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                AppColors.heroPillTop,
                AppColors.heroPillBottom,
              ],
            ),
            border: Border.all(
              color: AppColors.authHeroLine.withValues(alpha: 0.24),
            ),
            boxShadow: [
              BoxShadow(
                color: AppColors.warmBase.withValues(alpha: 0.5),
                blurRadius: 18,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: const Icon(
            Icons.add_rounded,
            color: AppColors.textOnDark,
            size: 27,
          ),
        ),
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;
  final String actionLabel;
  final bool showChevron;
  final VoidCallback onActionTap;

  const _SectionHeader({
    required this.title,
    required this.actionLabel,
    this.showChevron = false,
    required this.onActionTap,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            title,
            style: const TextStyle(
              color: AppColors.textPrimary,
              fontSize: AppFontSize.f18,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.2,
            ),
          ),
        ),
        GestureDetector(
          onTap: onActionTap,
          behavior: HitTestBehavior.opaque,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpace.xs),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  actionLabel,
                  style: const TextStyle(
                    color: AppColors.textMutedLight,
                    fontSize: AppFontSize.f13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                if (showChevron) ...[
                  const SizedBox(width: AppSpace.xxs),
                  const Icon(
                    Icons.chevron_right_rounded,
                    color: AppColors.textMutedLight,
                    size: 16,
                  ),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _CorridorRateCard extends StatelessWidget {
  final String liveRateLabel;
  final String corridorPair;
  final VoidCallback onTap;

  const _CorridorRateCard({
    required this.liveRateLabel,
    required this.corridorPair,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surfaceSoft,
      borderRadius: BorderRadius.circular(AppRadius.xl),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.xl),
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpace.lg,
            vertical: AppSpace.fourteen,
          ),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadius.xl),
            border: Border.all(color: AppColors.warmLineSoft),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            corridorPair,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: AppColors.textMutedLight,
                              fontSize: AppFontSize.f12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        const SizedBox(width: AppSpace.sm),
                        const SendrTestModeBadge(),
                      ],
                    ),
                    const SizedBox(height: AppSpace.xs),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        liveRateLabel,
                        maxLines: 1,
                        style: const TextStyle(
                          color: AppColors.textPrimary,
                          fontSize: AppFontSize.f18,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.3,
                          fontFeatures: [FontFeature.tabularFigures()],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpace.md),
              Container(
                width: 84,
                height: 54,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(AppRadius.lg),
                  gradient: const LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      AppColors.warmMid,
                      AppColors.warmDeep,
                    ],
                  ),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(AppRadius.lg),
                  child: CustomPaint(
                    painter: _MiniSparklinePainter(),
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

class _ActivityList extends StatelessWidget {
  final bool loading;
  final List<_ActivityRowData> items;
  final ValueChanged<_ActivityRowData> onRowTap;

  const _ActivityList({
    required this.loading,
    required this.items,
    required this.onRowTap,
  });

  @override
  Widget build(BuildContext context) {
    if (loading) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: AppSpace.xxl),
        child: Center(
          child: SizedBox(
            width: 24,
            height: 24,
            child: CircularProgressIndicator(
              strokeWidth: 2.2,
              color: AppColors.primary,
            ),
          ),
        ),
      );
    }

    return Column(
      children: [
        for (var i = 0; i < items.length; i++) ...[
          _ActivityRowCard(
            data: items[i],
            onTap: () => onRowTap(items[i]),
          ),
          if (i != items.length - 1) const SizedBox(height: AppSpace.md),
        ],
      ],
    );
  }
}

class _ActivityRowCard extends StatelessWidget {
  final _ActivityRowData data;
  final VoidCallback onTap;

  const _ActivityRowCard({
    required this.data,
    required this.onTap,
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
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: data.badgeColor,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  data.icon,
                  color: AppColors.textOnDark,
                  size: 19,
                ),
              ),
              const SizedBox(width: AppSpace.fourteen),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      data.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: AppFontSize.f15,
                        fontWeight: FontWeight.w700,
                        height: 1.15,
                      ),
                    ),
                    const SizedBox(height: AppSpace.xs),
                    Text(
                      data.subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.textMutedLight,
                        fontSize: AppFontSize.f12,
                        fontWeight: FontWeight.w500,
                        height: 1.15,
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
                    data.amount,
                    style: const TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: AppFontSize.f15,
                      fontWeight: FontWeight.w700,
                      fontFeatures: [FontFeature.tabularFigures()],
                    ),
                  ),
                  if (data.secondaryAmount != null) ...[
                    const SizedBox(height: AppSpace.xs),
                    Text(
                      data.secondaryAmount!,
                      style: const TextStyle(
                        color: AppColors.textMutedLight,
                        fontSize: AppFontSize.f12,
                        fontWeight: FontWeight.w500,
                        fontFeatures: [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CopyDetailRow extends StatelessWidget {
  final String label;
  final String value;
  final VoidCallback onCopy;

  const _CopyDetailRow({
    required this.label,
    required this.value,
    required this.onCopy,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpace.lg,
        vertical: AppSpace.fourteen,
      ),
      decoration: BoxDecoration(
        color: AppColors.surfaceSoft,
        borderRadius: BorderRadius.circular(AppRadius.lg),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    color: AppColors.textMutedLight,
                    fontSize: AppFontSize.f12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: AppSpace.xxs),
                Text(
                  value,
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: AppFontSize.f14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: onCopy,
            icon: const Icon(
              Icons.copy_rounded,
              color: AppColors.textPrimary,
              size: 19,
            ),
            tooltip: 'Copy',
          ),
        ],
      ),
    );
  }
}

class _QuickSheetAction extends StatelessWidget {
  final IconData icon;
  final Color badgeColor;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _QuickSheetAction({
    required this.icon,
    required this.badgeColor,
    required this.title,
    required this.subtitle,
    required this.onTap,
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
          padding: const EdgeInsets.all(AppSpace.lg),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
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
                      style: const TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: AppFontSize.f15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: AppSpace.xxs),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        color: AppColors.textMutedLight,
                        fontSize: AppFontSize.f12,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(
                Icons.chevron_right_rounded,
                color: AppColors.textMutedLight,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Smooth area sparkline curve for the dark FX spotlight card.
class _MiniSparklinePainter extends CustomPainter {
  static const _points = [0.58, 0.44, 0.52, 0.38, 0.62, 0.48, 0.30, 0.36, 0.22];

  @override
  void paint(Canvas canvas, Size size) {
    final topPad = size.height * 0.22;
    final chartH = size.height * 0.68;
    final stepX = size.width / (_points.length - 1);

    final linePath = Path();
    for (var i = 0; i < _points.length; i++) {
      final x = i * stepX;
      final y = topPad + _points[i] * chartH;
      if (i == 0) {
        linePath.moveTo(x, y);
      } else {
        final prevX = (i - 1) * stepX;
        final prevY = topPad + _points[i - 1] * chartH;
        final midX = (prevX + x) / 2;
        linePath.cubicTo(midX, prevY, midX, y, x, y);
      }
    }

    final fillPath = Path.from(linePath)
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();

    final fillPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          AppColors.textOnDark.withValues(alpha: 0.20),
          AppColors.textOnDark.withValues(alpha: 0.0),
        ],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height));

    canvas.drawPath(fillPath, fillPaint);

    final strokePaint = Paint()
      ..color = AppColors.textOnDark.withValues(alpha: 0.72)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4
      ..strokeCap = StrokeCap.round;

    canvas.drawPath(linePath, strokePaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
