import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/config/corridor_config.dart';
import '../../core/l10n/strings.dart';
import '../../core/money/money.dart';
import '../../core/theme/tokens.dart';
import '../../shared/ui/sendr_ui.dart';
import '../../shared/widgets/app_widgets.dart';
import '../auth/auth_service.dart';
import '../wallet/wallet_balance_service.dart';
import 'data/transfer_models.dart';
import 'send_flow_controller.dart';

class AmountEntryScreen extends ConsumerStatefulWidget {
  const AmountEntryScreen({super.key});

  @override
  ConsumerState<AmountEntryScreen> createState() => _AmountEntryScreenState();
}

class _AmountEntryScreenState extends ConsumerState<AmountEntryScreen> {
  final TextEditingController _sendController = TextEditingController();
  final TextEditingController _receiveController = TextEditingController();
  Timer? _debounce;
  bool _editingReceive = false;

  static _AmountEntryScreenState? of(BuildContext context) =>
      context.findAncestorStateOfType<_AmountEntryScreenState>();

  /// Quick-amount chips set the send field through here.
  void setAmountText(String text) {
    _sendController.text = text;
    _onSendChanged(text);
  }

  @override
  void initState() {
    super.initState();
    // Restore an in-progress amount when returning to this step.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final state = ref.read(sendFlowControllerProvider);
      final amount = state?.sendAmount;
      if (amount != null && _sendController.text.isEmpty) {
        _sendController.text = _majorText(amount);
        _onSendChanged(_sendController.text);
      }
    });
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _sendController.dispose();
    _receiveController.dispose();
    super.dispose();
  }

  String _majorText(Money m) {
    final digits = Money.decimalPlaces(m.currencyCode);
    final scale = digits == 0
        ? 1
        : digits == 2
        ? 100
        : 1000;
    final whole = m.minorUnits ~/ scale;
    final frac = (m.minorUnits % scale).abs();
    if (digits == 0) return '$whole';
    return '$whole.${frac.toString().padLeft(digits, '0')}';
  }

  void _onSendChanged(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 400), () async {
      final corridor = ref.read(corridorProvider);
      if (corridor == null) return;
      final amount = Money.parse(value, corridor.sendCurrency);
      if (amount == null || amount.isZero) {
        ref.read(sendFlowControllerProvider.notifier).clearAmountOnly();
        if (mounted && _receiveController.text.isNotEmpty) {
          _receiveController.clear();
        }
        return;
      }
      await ref
          .read(sendFlowControllerProvider.notifier)
          .setAmount(amount, corridor);
      _syncReceiveFromQuote();
    });
  }

  void _onReceiveChanged(String value) {
    _editingReceive = true;
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 400), () async {
      final corridor = ref.read(corridorProvider);
      if (corridor == null) {
        _editingReceive = false;
        return;
      }
      final receive = Money.parse(value, corridor.receiveCurrency);
      if (receive == null || receive.isZero) {
        _editingReceive = false;
        return;
      }
      await ref
          .read(sendFlowControllerProvider.notifier)
          .setReceiveAmount(receive, corridor);
      final send = ref.read(sendFlowControllerProvider)?.sendAmount;
      if (send != null) {
        _sendController.text = _majorText(send);
      }
      _editingReceive = false;
      _syncReceiveFromQuote();
    });
  }

  void _syncReceiveFromQuote() {
    if (_editingReceive) return;
    final quote = ref.read(sendFlowControllerProvider)?.quote;
    if (quote == null) return;
    _receiveController.text = _majorText(quote.receiveAmount);
  }

  @override
  Widget build(BuildContext context) {
    final corridor = ref.watch(corridorProvider);
    final flow = ref.watch(sendFlowControllerProvider);
    final corridors = ref.watch(liveCorridorsProvider);
    final kycStatus = ref.watch(authServiceProvider).kycStatus;

    if (kycStatus != KycStatus.approved) {
      return _KycGate(status: kycStatus);
    }
    if (corridor == null) {
      return const AppScaffold(
        title: AppStrings.sendTitle,
        body: Center(child: Text('No corridors available yet.')),
      );
    }

    final quote = flow?.quote;
    final quoteLoading = flow?.quoteLoading ?? false;
    final walletBalance = ref.watch(
      currencyBalanceProvider(corridor.sendCurrency),
    );
    final canContinue =
        quote != null &&
        !quote.isExpired &&
        flow?.amountError == null &&
        !quoteLoading;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: AppColors.background,
        body: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.only(bottom: AppSpace.bottomNavClearance),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _TransferHero(
                corridor: corridor,
                corridors: corridors,
                walletBalance: walletBalance,
                quote: quote,
                quoteLoading: quoteLoading,
                sendController: _sendController,
                receiveController: _receiveController,
                onBack: () =>
                    context.canPop() ? context.pop() : context.go('/'),
                onSendChanged: _onSendChanged,
                onReceiveChanged: _onReceiveChanged,
              ),
              Center(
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
                        const Text(
                          'Quick amounts',
                          style: TextStyle(
                            color: AppColors.textPrimary,
                            fontSize: AppFontSize.f15,
                            fontWeight: FontWeight.w700,
                            letterSpacing: -0.1,
                          ),
                        ),
                        const SizedBox(height: AppSpace.md),
                        _QuickAmounts(
                          corridor: corridor,
                          selectedAmount: flow?.sendAmount,
                        ),
                        const SizedBox(height: AppSpace.xxl),
                        if (flow?.amountError != null)
                          _ErrorNote(message: flow!.amountError!),
                        if (quote != null) ...[
                          _BreakdownCard(quote: quote, corridor: corridor),
                          const SizedBox(height: AppSpace.xxl),
                        ] else if (quoteLoading) ...[
                          const _QuoteSkeleton(),
                          const SizedBox(height: AppSpace.xxl),
                        ],
                        _ContinueButton(
                          enabled: canContinue,
                          onPressed: canContinue
                              ? () => context.push('/send/recipient')
                              : null,
                        ),
                      ],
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

class _TransferHero extends StatelessWidget {
  final CorridorConfig corridor;
  final List<CorridorConfig> corridors;
  final Money walletBalance;
  final Quote? quote;
  final bool quoteLoading;
  final TextEditingController sendController;
  final TextEditingController receiveController;
  final VoidCallback onBack;
  final ValueChanged<String> onSendChanged;
  final ValueChanged<String> onReceiveChanged;

  const _TransferHero({
    required this.corridor,
    required this.corridors,
    required this.walletBalance,
    required this.quote,
    required this.quoteLoading,
    required this.sendController,
    required this.receiveController,
    required this.onBack,
    required this.onSendChanged,
    required this.onReceiveChanged,
  });

  @override
  Widget build(BuildContext context) {
    return SendrWarmHeroContainer(
      bottomRadius: AppRadius.heroSheet,
      child: SafeArea(
        bottom: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 460),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpace.xl,
                AppSpace.md,
                AppSpace.xl,
                AppSpace.twentyeight,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Top bar: Back button + Title + Corridor pill
                  Row(
                    children: [
                      _HeroBackButton(onTap: onBack),
                      const Expanded(
                        child: Text(
                          AppStrings.sendTitle,
                          textAlign: TextAlign.center,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: AppColors.textOnDark,
                            fontSize: AppFontSize.f18,
                            fontWeight: FontWeight.w700,
                            letterSpacing: -0.2,
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpace.md,
                          vertical: AppSpace.seven,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.textOnDark.withValues(alpha: 0.08),
                          borderRadius: BorderRadius.circular(AppRadius.pill),
                          border: Border.all(
                            color: AppColors.authHeroLine.withValues(
                              alpha: 0.18,
                            ),
                          ),
                        ),
                        child: Text(
                          '${corridor.sendFlag} → ${corridor.receiveFlag}',
                          style: const TextStyle(
                            color: AppColors.textOnDarkSoft,
                            fontSize: AppFontSize.f13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (corridors.length > 1) ...[
                    const SizedBox(height: AppSpace.lg),
                    _ReceiveCountrySelector(corridor: corridor),
                  ],
                  const SizedBox(height: AppSpace.xl),

                  // You Send input surface
                  _CurrencyInputBox(
                    label: AppStrings.sendYouSend,
                    currency: corridor.sendCurrency,
                    flag: corridor.sendFlag,
                    balanceHint: walletBalance.isPositive
                        ? 'Balance: ${walletBalance.formatSymbol()}'
                        : null,
                    controller: sendController,
                    onChanged: onSendChanged,
                  ),
                  const SizedBox(height: AppSpace.md),

                  // Live rate & lock connector bar
                  _RateConnectorRow(
                    corridor: corridor,
                    quote: quote,
                    quoteLoading: quoteLoading,
                  ),
                  const SizedBox(height: AppSpace.md),

                  // They Receive input surface
                  _CurrencyInputBox(
                    label: AppStrings.sendTheyReceive,
                    currency: corridor.receiveCurrency,
                    flag: corridor.receiveFlag,
                    controller: receiveController,
                    onChanged: onReceiveChanged,
                    readOnly: quoteLoading,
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

class _HeroBackButton extends StatelessWidget {
  final VoidCallback onTap;

  const _HeroBackButton({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.textOnDark.withValues(alpha: 0.08),
      shape: const CircleBorder(),
      child: InkWell(
        onTap: onTap,
        customBorder: const CircleBorder(),
        child: Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(
              color: AppColors.authHeroLine.withValues(alpha: 0.22),
            ),
          ),
          child: const Icon(
            Icons.chevron_left_rounded,
            color: AppColors.textOnDark,
            size: 26,
          ),
        ),
      ),
    );
  }
}

class _CurrencyInputBox extends StatelessWidget {
  final String label;
  final String currency;
  final String flag;
  final String? balanceHint;
  final TextEditingController controller;
  final ValueChanged<String> onChanged;
  final bool readOnly;

  const _CurrencyInputBox({
    required this.label,
    required this.currency,
    required this.flag,
    this.balanceHint,
    required this.controller,
    required this.onChanged,
    this.readOnly = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpace.lg,
        vertical: AppSpace.fourteen,
      ),
      decoration: BoxDecoration(
        color: AppColors.textOnDark.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(AppRadius.xl),
        border: Border.all(
          color: AppColors.authHeroLine.withValues(alpha: 0.16),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    label,
                    style: const TextStyle(
                      color: AppColors.textOnDarkMuted,
                      fontSize: AppFontSize.f12,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: AppSpace.six),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpace.ten,
                      vertical: AppSpace.five,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.heroPillBottom.withValues(alpha: 0.75),
                      borderRadius: BorderRadius.circular(AppRadius.pill),
                      border: Border.all(
                        color: AppColors.authHeroLine.withValues(alpha: 0.16),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          flag,
                          style: const TextStyle(fontSize: AppFontSize.f14),
                        ),
                        const SizedBox(width: AppSpace.six),
                        Text(
                          currency,
                          style: const TextStyle(
                            color: AppColors.textOnDark,
                            fontSize: AppFontSize.f13,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(width: AppSpace.md),
              Expanded(
                child: TextField(
                  controller: controller,
                  readOnly: readOnly,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(RegExp('[0-9.]')),
                  ],
                  onChanged: onChanged,
                  textAlign: TextAlign.right,
                  style: const TextStyle(
                    color: AppColors.textOnDark,
                    fontSize: AppFontSize.f28,
                    fontWeight: FontWeight.w700,
                    height: 1.1,
                    letterSpacing: -0.6,
                    fontFeatures: [FontFeature.tabularFigures()],
                  ),
                  decoration: InputDecoration(
                    filled: false,
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    contentPadding: EdgeInsets.zero,
                    hintText: '0.00',
                    hintStyle: TextStyle(
                      color: AppColors.textOnDark.withValues(alpha: 0.28),
                      fontSize: AppFontSize.f28,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ],
          ),
          if (balanceHint != null) ...[
            const SizedBox(height: AppSpace.sm),
            Align(
              alignment: Alignment.centerLeft,
              child: Text(
                balanceHint!,
                style: const TextStyle(
                  color: AppColors.authHeroLine,
                  fontSize: AppFontSize.f12,
                  fontWeight: FontWeight.w600,
                  fontFeatures: [FontFeature.tabularFigures()],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _RateConnectorRow extends StatefulWidget {
  final CorridorConfig corridor;
  final Quote? quote;
  final bool quoteLoading;

  const _RateConnectorRow({
    required this.corridor,
    required this.quote,
    required this.quoteLoading,
  });

  @override
  State<_RateConnectorRow> createState() => _RateConnectorRowState();
}

class _RateConnectorRowState extends State<_RateConnectorRow> {
  Timer? _ticker;

  @override
  void initState() {
    super.initState();
    _syncTicker();
  }

  @override
  void didUpdateWidget(covariant _RateConnectorRow oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.quote?.id != widget.quote?.id) {
      _syncTicker();
    }
  }

  void _syncTicker() {
    _ticker?.cancel();
    if (widget.quote != null) {
      _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
        if (mounted) setState(() {});
      });
    }
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  String _remaining() {
    final d = widget.quote!.timeToExpiry;
    if (d.isNegative) return '0:00';
    final m = d.inMinutes;
    final s = d.inSeconds % 60;
    return '$m:${s.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final quote = widget.quote;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.xs),
      child: Row(
        children: [
          Container(
            width: 28,
            height: 28,
            decoration: BoxDecoration(
              color: AppColors.heroPillTop,
              shape: BoxShape.circle,
              border: Border.all(
                color: AppColors.authHeroLine.withValues(alpha: 0.22),
              ),
            ),
            child: widget.quoteLoading
                ? const Padding(
                    padding: EdgeInsets.all(AppSpace.six),
                    child: CircularProgressIndicator(
                      strokeWidth: 1.8,
                      color: AppColors.textOnDark,
                    ),
                  )
                : const Icon(
                    Icons.south_rounded,
                    color: AppColors.authHeroLine,
                    size: 15,
                  ),
          ),
          const SizedBox(width: AppSpace.sm),
          Expanded(
            child: Text(
              quote != null
                  ? quote.rateLabel
                  : widget.quoteLoading
                  ? 'Fetching live rate…'
                  : 'Instant payout to ${widget.corridor.receiveCountryName}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: AppColors.textOnDarkBright,
                fontSize: AppFontSize.f13,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          if (quote != null) ...[
            const SizedBox(width: AppSpace.sm),
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpace.ten,
                vertical: AppSpace.xs,
              ),
              decoration: BoxDecoration(
                color: AppColors.textOnDark.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(AppRadius.pill),
                border: Border.all(
                  color: AppColors.authHeroLine.withValues(alpha: 0.16),
                ),
              ),
              child: Text(
                AppStrings.sendRateLocked.replaceAll('{time}', _remaining()),
                style: const TextStyle(
                  color: AppColors.authHeroLine,
                  fontSize: AppFontSize.f11,
                  fontWeight: FontWeight.w600,
                  fontFeatures: [FontFeature.tabularFigures()],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _ReceiveCountrySelector extends ConsumerWidget {
  final CorridorConfig corridor;
  const _ReceiveCountrySelector({required this.corridor});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final corridors = ref.watch(liveCorridorsProvider);
    return SizedBox(
      height: 40,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: corridors.length,
        separatorBuilder: (_, _) => const SizedBox(width: AppSpace.sm),
        itemBuilder: (context, i) {
          final c = corridors[i];
          final selected = c.receiveCountry == corridor.receiveCountry;
          return GestureDetector(
            onTap: () => ref
                .read(receiveCountryProvider.notifier)
                .select(c.receiveCountry),
            child: Container(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpace.lg,
                vertical: AppSpace.sm,
              ),
              decoration: BoxDecoration(
                color: selected
                    ? AppColors.textOnDark
                    : AppColors.textOnDark.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(AppRadius.pill),
                border: Border.all(
                  color: AppColors.authHeroLine.withValues(alpha: 0.18),
                ),
              ),
              child: Text(
                '${c.receiveFlag} ${c.receiveCountryName}',
                style: TextStyle(
                  color: selected ? AppColors.warmBase : AppColors.textOnDark,
                  fontSize: AppFontSize.f13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _QuickAmounts extends ConsumerWidget {
  final CorridorConfig corridor;
  final Money? selectedAmount;

  const _QuickAmounts({required this.corridor, required this.selectedAmount});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final amounts = corridor.quickAmounts;
    return Row(
      children: [
        for (var i = 0; i < amounts.length; i++)
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(
                right: i < amounts.length - 1 ? AppSpace.sm : 0,
              ),
              child: _QuickChip(
                label: amounts[i].formatSymbol(),
                selected: selectedAmount == amounts[i],
                onTap: () {
                  final digits = Money.decimalPlaces(amounts[i].currencyCode);
                  final scale = digits == 0
                      ? 1
                      : digits == 2
                      ? 100
                      : 1000;
                  final whole = amounts[i].minorUnits ~/ scale;
                  final frac = (amounts[i].minorUnits % scale).abs();
                  final text = digits == 0
                      ? '$whole'
                      : '$whole.${frac.toString().padLeft(digits, '0')}';
                  _AmountEntryScreenState.of(context)?.setAmountText(text);
                },
              ),
            ),
          ),
      ],
    );
  }
}

class _QuickChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _QuickChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? AppColors.primary : AppColors.surfaceSoft,
      borderRadius: BorderRadius.circular(AppRadius.pill),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.pill),
        child: Container(
          height: 44,
          padding: const EdgeInsets.symmetric(horizontal: AppSpace.sm),
          child: Center(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                label,
                style: TextStyle(
                  color: selected
                      ? AppColors.textOnDark
                      : AppColors.textPrimary,
                  fontSize: AppFontSize.f14,
                  fontWeight: FontWeight.w700,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _BreakdownCard extends StatelessWidget {
  final Quote quote;
  final CorridorConfig corridor;

  const _BreakdownCard({required this.quote, required this.corridor});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpace.xl),
      decoration: BoxDecoration(
        color: AppColors.surfaceSoft,
        borderRadius: BorderRadius.circular(AppRadius.xl),
      ),
      child: Column(
        children: [
          _BreakdownRow(
            label: AppStrings.sendFee,
            value: quote.fee.formatSymbol(),
          ),
          const SizedBox(height: AppSpace.md),
          Divider(height: 1, color: AppColors.warmLineSoft),
          const SizedBox(height: AppSpace.md),
          _BreakdownRow(
            label: AppStrings.sendTotalToPay,
            value: quote.totalToPay.formatSymbol(),
            bold: true,
          ),
          const SizedBox(height: AppSpace.md),
          Divider(height: 1, color: AppColors.warmLineSoft),
          const SizedBox(height: AppSpace.md),
          _BreakdownRow(
            label: AppStrings.sendEstimatedArrival,
            value: corridor.deliveryEstimateCopy,
          ),
        ],
      ),
    );
  }
}

class _BreakdownRow extends StatelessWidget {
  final String label;
  final String value;
  final bool bold;

  const _BreakdownRow({
    required this.label,
    required this.value,
    this.bold = false,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: const TextStyle(
              color: AppColors.textMutedLight,
              fontSize: AppFontSize.f14,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
        const SizedBox(width: AppSpace.lg),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.right,
            style: TextStyle(
              color: AppColors.textPrimary,
              fontSize: bold ? AppFontSize.f16 : AppFontSize.f14,
              fontWeight: bold ? FontWeight.w800 : FontWeight.w600,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ),
      ],
    );
  }
}

class _ContinueButton extends StatelessWidget {
  final bool enabled;
  final VoidCallback? onPressed;

  const _ContinueButton({required this.enabled, required this.onPressed});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 54,
      child: ElevatedButton(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: AppColors.textOnDark,
          disabledBackgroundColor: AppColors.surfaceSoft,
          disabledForegroundColor: AppColors.textMutedLight,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.pill),
          ),
        ),
        onPressed: onPressed,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text(
              AppStrings.sendContinue,
              style: TextStyle(
                fontSize: AppFontSize.f16,
                fontWeight: FontWeight.w700,
              ),
            ),
            if (enabled) ...[
              const SizedBox(width: AppSpace.sm),
              const Icon(Icons.arrow_forward_rounded, size: 19),
            ],
          ],
        ),
      ),
    );
  }
}

class _ErrorNote extends StatelessWidget {
  final String message;
  const _ErrorNote({required this.message});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: AppSpace.xl),
      padding: const EdgeInsets.all(AppSpace.lg),
      decoration: BoxDecoration(
        color: AppColors.error.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: AppColors.error.withValues(alpha: 0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            message,
            style: const TextStyle(
              color: AppColors.error,
              fontSize: AppFontSize.f14,
              fontWeight: FontWeight.w700,
            ),
          ),
          if (message.toLowerCase().contains('limit')) ...[
            const SizedBox(height: AppSpace.xs),
            TextButton(
              onPressed: () => context.push('/kyc-status'),
              style: TextButton.styleFrom(padding: EdgeInsets.zero),
              child: const Text(AppStrings.sendDailyLimitHint),
            ),
          ],
        ],
      ),
    );
  }
}

class _QuoteSkeleton extends StatelessWidget {
  const _QuoteSkeleton();

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 112,
      decoration: BoxDecoration(
        color: AppColors.surfaceSoft,
        borderRadius: BorderRadius.circular(AppRadius.xl),
      ),
      child: const Center(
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
}

class _KycGate extends StatelessWidget {
  final KycStatus status;
  const _KycGate({required this.status});

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: AppColors.background,
        body: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SendrWarmHeroContainer(
              bottomRadius: AppRadius.heroSheet,
              child: SafeArea(
                bottom: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpace.xl,
                    AppSpace.md,
                    AppSpace.xl,
                    AppSpace.thirtysix,
                  ),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          _HeroBackButton(
                            onTap: () => context.canPop()
                                ? context.pop()
                                : context.go('/'),
                          ),
                          const Expanded(
                            child: Text(
                              AppStrings.sendTitle,
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: AppColors.textOnDark,
                                fontSize: AppFontSize.f18,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          const SizedBox(width: 44),
                        ],
                      ),
                      const SizedBox(height: AppSpace.xxxl),
                      Container(
                        width: 68,
                        height: 68,
                        decoration: BoxDecoration(
                          color: AppColors.textOnDark.withValues(alpha: 0.08),
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: AppColors.authHeroLine.withValues(
                              alpha: 0.22,
                            ),
                          ),
                        ),
                        child: const Icon(
                          Icons.verified_user_outlined,
                          size: 32,
                          color: AppColors.textOnDark,
                        ),
                      ),
                      const SizedBox(height: AppSpace.xl),
                      const Text(
                        AppStrings.sendVerifyToSend,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: AppColors.textOnDark,
                          fontSize: AppFontSize.f22,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: AppSpace.sm),
                      Text(
                        status == KycStatus.pending
                            ? "We're still checking your details. This usually doesn't take long."
                            : 'Complete a quick ID check to unlock transfers.',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: AppColors.textOnDarkMuted,
                          fontSize: AppFontSize.f14,
                          height: 1.4,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpace.xl,
                  AppSpace.xxxl,
                  AppSpace.xl,
                  AppSpace.bottomNavClearance,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SizedBox(
                      height: 54,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          foregroundColor: AppColors.textOnDark,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(AppRadius.pill),
                          ),
                        ),
                        onPressed: () => context.go('/kyc-status'),
                        child: Text(
                          status == KycStatus.pending
                              ? AppStrings.kycPendingTitle
                              : AppStrings.kycDocumentTitle,
                          style: const TextStyle(
                            fontSize: AppFontSize.f15,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
