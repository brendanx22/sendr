import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/config/corridor_config.dart';
import '../../core/l10n/strings.dart';
import '../../core/money/money.dart';
import '../../core/theme/tokens.dart';
import '../../shared/widgets/app_widgets.dart';
import '../auth/auth_service.dart';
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
    final scale = digits == 0 ? 1 : digits == 2 ? 100 : 1000;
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
      if (corridor == null) return;
      final receive = Money.parse(value, corridor.receiveCurrency);
      if (receive == null || receive.isZero) return;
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
    final canContinue = quote != null &&
        !quote.isExpired &&
        flow?.amountError == null &&
        flow?.quoteLoading != true;

    return AppScaffold(
      title: AppStrings.sendTitle,
      scrollable: true,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _Header(corridor: corridor),
          if (corridors.length > 1) ...[
            const SizedBox(height: AppSpace.lg),
            _ReceiveCountrySelector(corridor: corridor),
          ],
          const SizedBox(height: AppSpace.xxl),
          _AmountCard(
            sendController: _sendController,
            receiveController: _receiveController,
            corridor: corridor,
            quoteLoading: flow?.quoteLoading ?? false,
            onSendChanged: _onSendChanged,
            onReceiveChanged: _onReceiveChanged,
          ),
          const SizedBox(height: AppSpace.xl),
          _QuickAmounts(corridor: corridor),
          const SizedBox(height: AppSpace.xxl),
          if (flow?.amountError != null)
            _ErrorNote(message: flow!.amountError!),
          if (quote != null) ...[
            _QuoteCard(quote: quote, corridor: corridor),
            const SizedBox(height: AppSpace.lg),
            _BreakdownCard(quote: quote, corridor: corridor),
          ] else if (flow?.quoteLoading == true) ...[
            const _QuoteSkeleton(),
          ],
          const SizedBox(height: AppSpace.xxl),
          AppButton(
            label: AppStrings.sendContinue,
            onPressed: canContinue
                ? () => context.push('/send/recipient')
                : null,
          ),
        ],
      ),
    );
  }
}

class _KycGate extends StatelessWidget {
  final KycStatus status;
  const _KycGate({required this.status});

  @override
  Widget build(BuildContext context) {
    return AppScaffold(
      title: AppStrings.sendTitle,
      scrollable: true,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: AppSpace.xxl),
          const Icon(
            Icons.verified_user_outlined,
            size: 64,
            color: AppColors.textHint,
          ),
          const SizedBox(height: AppSpace.xl),
          Text(
            AppStrings.sendVerifyToSend,
            style: Theme.of(context).textTheme.titleLarge,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: AppSpace.md),
          Text(
            status == KycStatus.pending
                ? "We're still checking your details. This usually doesn't take long."
                : 'Complete a quick ID check to unlock transfers.',
            style: Theme.of(context)
                .textTheme
                .bodyMedium
                ?.copyWith(color: AppColors.textHint),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: AppSpace.xxl),
          AppButton(
            label: status == KycStatus.pending
                ? AppStrings.kycPendingTitle
                : AppStrings.kycDocumentTitle,
            onPressed: () => context.go('/kyc-status'),
          ),
        ],
      ),
    );
  }
}

class _Header extends StatelessWidget {
  final CorridorConfig corridor;
  const _Header({required this.corridor});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Flexible(
              child: Text(
                'Send money instantly',
                style: const TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: AppFontSize.f28,
                  fontWeight: FontWeight.w800,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(width: AppSpace.sm),
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpace.ten,
                vertical: AppSpace.xs,
              ),
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(AppRadius.xs),
              ),
              child: Text(
                '${corridor.receiveFlag} ${corridor.receiveCurrency}',
                style: const TextStyle(
                  color: AppColors.primary,
                  fontSize: AppFontSize.f12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpace.sm),
        Text(
          'Best rates, fast transfers to ${corridor.receiveCountryName}',
          style: const TextStyle(
            color: AppColors.textSecondary,
            fontSize: AppFontSize.f15,
            fontWeight: FontWeight.w500,
            height: 1.4,
          ),
        ),
      ],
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
      height: 44,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: corridors.length,
        separatorBuilder: (_, _) => const SizedBox(width: AppSpace.sm),
        itemBuilder: (context, i) {
          final c = corridors[i];
          final selected = c.receiveCountry == corridor.receiveCountry;
          return ChoiceChip(
            label: Text('${c.receiveFlag} ${c.receiveCountryName}'),
            selected: selected,
            onSelected: (_) => ref
                .read(receiveCountryProvider.notifier)
                .select(c.receiveCountry),
          );
        },
      ),
    );
  }
}

class _AmountCard extends StatelessWidget {
  final TextEditingController sendController;
  final TextEditingController receiveController;
  final CorridorConfig corridor;
  final bool quoteLoading;
  final void Function(String) onSendChanged;
  final void Function(String) onReceiveChanged;

  const _AmountCard({
    required this.sendController,
    required this.receiveController,
    required this.corridor,
    required this.quoteLoading,
    required this.onSendChanged,
    required this.onReceiveChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppColors.primary, AppColors.primaryDark],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(AppRadius.hero),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.22),
            blurRadius: 30,
            offset: const Offset(0, 18),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpace.xxxl),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _AmountField(
              label: AppStrings.sendYouSend,
              currency: corridor.sendCurrency,
              flag: corridor.sendFlag,
              controller: sendController,
              onChanged: (v) => onSendChanged(v),
              dark: true,
            ),
            const SizedBox(height: AppSpace.xxl),
            _AmountField(
              label: AppStrings.sendTheyReceive,
              currency: corridor.receiveCurrency,
              flag: corridor.receiveFlag,
              controller: receiveController,
              onChanged: onReceiveChanged,
              dark: true,
              readOnly: quoteLoading,
            ),
          ],
        ),
      ),
    );
  }
}

class _AmountField extends StatelessWidget {
  final String label;
  final String currency;
  final String flag;
  final TextEditingController controller;
  final ValueChanged<String> onChanged;
  final bool dark;
  final bool readOnly;

  const _AmountField({
    required this.label,
    required this.currency,
    required this.flag,
    required this.controller,
    required this.onChanged,
    required this.dark,
    this.readOnly = false,
  });

  @override
  Widget build(BuildContext context) {
    final hintColor = dark ? AppColors.textOnDarkFaint : AppColors.textHint;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              label,
              style: TextStyle(
                color: dark
                    ? AppColors.textOnDarkMuted
                    : AppColors.textSecondary,
                fontSize: AppFontSize.f14,
                fontWeight: FontWeight.w600,
                letterSpacing: 0.5,
              ),
            ),
            const SizedBox(width: AppSpace.sm),
            Text(flag, style: const TextStyle(fontSize: AppFontSize.f14)),
            const SizedBox(width: AppSpace.xs),
            Text(
              currency,
              style: TextStyle(
                color: dark
                    ? AppColors.textOnDarkMuted
                    : AppColors.textSecondary,
                fontSize: AppFontSize.f12,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpace.md),
        TextField(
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
          style: TextStyle(
            color: dark ? AppColors.textOnDark : AppColors.textPrimary,
            fontSize: AppFontSize.f36,
            fontWeight: FontWeight.w800,
            height: 1,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
          decoration: InputDecoration(
            filled: false,
            border: InputBorder.none,
            enabledBorder: InputBorder.none,
            focusedBorder: InputBorder.none,
            contentPadding: EdgeInsets.zero,
            hintText: '0',
            hintStyle: TextStyle(
              color: hintColor,
              fontSize: AppFontSize.f36,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
      ],
    );
  }
}

class _QuickAmounts extends ConsumerWidget {
  final CorridorConfig corridor;
  const _QuickAmounts({required this.corridor});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final amounts = corridor.quickAmounts;
    return Row(
      children: [
        for (var i = 0; i < amounts.length; i++)
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(
                right: i < amounts.length - 1 ? AppSpace.md : 0,
              ),
              child: _QuickChip(
                label: amounts[i].formatSymbol(),
                onTap: () {
                  final digits = Money.decimalPlaces(amounts[i].currencyCode);
                  final scale = digits == 0 ? 1 : digits == 2 ? 100 : 1000;
                  final whole = amounts[i].minorUnits ~/ scale;
                  final frac = (amounts[i].minorUnits % scale).abs();
                  final text = digits == 0
                      ? '$whole'
                      : '$whole.${frac.toString().padLeft(digits, '0')}';
                  // Find the screen's controller via a key is awkward; use
                  // the controller registered on the state through context.
                  _AmountEntryScreenState.of(context)
                      ?.setAmountText(text);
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
  final VoidCallback onTap;
  const _QuickChip({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 48,
        decoration: BoxDecoration(
          color: AppColors.card,
          borderRadius: BorderRadius.circular(AppRadius.md),
          border: Border.all(color: AppColors.border),
          boxShadow: [
            BoxShadow(
              color: AppColors.primary.withValues(alpha: 0.04),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Center(
          child: Text(
            label,
            style: const TextStyle(
              color: AppColors.textPrimary,
              fontSize: AppFontSize.f15,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ),
    );
  }
}

class _QuoteCard extends StatefulWidget {
  final Quote quote;
  final CorridorConfig corridor;
  const _QuoteCard({required this.quote, required this.corridor});

  @override
  State<_QuoteCard> createState() => _QuoteCardState();
}

class _QuoteCardState extends State<_QuoteCard> {
  Timer? _ticker;

  @override
  void initState() {
    super.initState();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  String _remaining() {
    final d = widget.quote.timeToExpiry;
    if (d.isNegative) return '0:00';
    final m = d.inMinutes;
    final s = d.inSeconds % 60;
    return '$m:${s.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpace.lg),
      decoration: BoxDecoration(
        color: AppColors.primary.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: AppColors.primary.withValues(alpha: 0.2)),
      ),
      child: Row(
        children: [
          Container(
            width: AppSpace.huge,
            height: AppSpace.huge,
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(AppRadius.sm),
            ),
            child: const Icon(
              Icons.trending_up_rounded,
              color: AppColors.primary,
              size: 20,
            ),
          ),
          const SizedBox(width: AppSpace.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Live exchange rate',
                  style: TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: AppFontSize.f12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: AppSpace.xxs),
                Text(
                  widget.quote.rateLabel,
                  style: const TextStyle(
                    color: AppColors.primary,
                    fontSize: AppFontSize.f16,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: AppSpace.xxs),
                Text(
                  AppStrings.sendRateLocked.replaceAll('{time}', _remaining()),
                  style: const TextStyle(
                    color: AppColors.textHint,
                    fontSize: AppFontSize.f12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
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
    return AppCard(
      child: Column(
        children: [
          _Row(label: AppStrings.sendFee, value: quote.fee.format()),
          const Divider(height: AppSpace.xxl),
          _Row(
            label: AppStrings.sendTotalToPay,
            value: quote.totalToPay.format(),
            bold: true,
          ),
          const Divider(height: AppSpace.xxl),
          _Row(
            label: AppStrings.sendEstimatedArrival,
            value: corridor.deliveryEstimateCopy,
          ),
        ],
      ),
    );
  }
}

class _Row extends StatelessWidget {
  final String label;
  final String value;
  final bool bold;
  const _Row({required this.label, required this.value, this.bold = false});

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
            style: TextStyle(
              color: AppColors.textPrimary,
              fontSize: bold ? 16 : 15,
              fontWeight: bold ? FontWeight.w900 : FontWeight.w700,
            ),
          ),
        ),
      ],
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
        borderRadius: BorderRadius.circular(AppRadius.xl),
        border: Border.all(color: AppColors.error.withValues(alpha: 0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            message,
            style: const TextStyle(
              color: AppColors.error,
              fontWeight: FontWeight.w700,
            ),
          ),
          if (message.toLowerCase().contains('limit'))
            TextButton(
              onPressed: () => context.push('/kyc-status'),
              child: const Text(AppStrings.sendDailyLimitHint),
            ),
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
      height: 92,
      decoration: BoxDecoration(
        color: AppColors.surfaceMuted,
        borderRadius: BorderRadius.circular(AppRadius.lg),
      ),
      child: const Center(
        child: SizedBox(
          width: 24,
          height: 24,
          child: CircularProgressIndicator(strokeWidth: 2.5),
        ),
      ),
    );
  }
}
