import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/config/corridor_config.dart';
import '../../core/l10n/strings.dart';
import '../../core/theme/tokens.dart';
import '../../shared/ui/sendr_ui.dart';
import '../../shared/widgets/app_widgets.dart';
import 'data/transfer_models.dart';
import 'send_flow_controller.dart';

/// Review step: full summary, purpose, rate-lock countdown, edit shortcuts.
class SendReviewScreen extends ConsumerStatefulWidget {
  const SendReviewScreen({super.key});

  @override
  ConsumerState<SendReviewScreen> createState() => _SendReviewScreenState();
}

class _SendReviewScreenState extends ConsumerState<SendReviewScreen> {
  Timer? _ticker;
  bool _expiryShown = false;

  static const _purposes = [
    'Family support',
    'Education',
    'Rent',
    'Savings',
    'Gift',
    'Other',
  ];

  static const _sources = [
    'Salary',
    'Savings',
    'Business income',
    'Pension',
    'Other',
  ];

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

  @override
  Widget build(BuildContext context) {
    final corridor = ref.watch(corridorProvider);
    final flow = ref.watch(sendFlowControllerProvider);

    final quote = flow?.quote;
    final recipient = flow?.recipient;
    final method = flow?.paymentMethod;
    if (corridor == null ||
        quote == null ||
        recipient == null ||
        method == null) {
      return const AppScaffold(
        title: AppStrings.sendReviewTitle,
        body: Center(child: Text('Complete the earlier steps first.')),
      );
    }

    final expired = quote.isExpired;
    if (expired && !_expiryShown) {
      _expiryShown = true;
      WidgetsBinding.instance.addPostFrameCallback((_) => _showExpirySheet());
    }

    final f = flow!;
    final needsSourceOfFunds =
        quote.sendAmount > corridor.sourceOfFundsThreshold;
    final canConfirm =
        f.purpose.isNotEmpty &&
        !expired &&
        (!needsSourceOfFunds || (f.sourceOfFunds?.isNotEmpty ?? false));

    return AppScaffold(
      title: AppStrings.sendReviewTitle,
      scrollable: true,
      heroContent: Column(
        children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              '${quote.sendAmount.formatSymbol()} → ${quote.receiveAmount.formatSymbol()}',
              style: const TextStyle(
                color: AppColors.textOnDark,
                fontSize: AppFontSize.f25,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.5,
                fontFeatures: [FontFeature.tabularFigures()],
              ),
            ),
          ),
          const SizedBox(height: AppSpace.xs),
          Text(
            'To ${recipient.displayName} • ${method.displayName}',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: AppColors.textOnDarkMuted,
              fontSize: AppFontSize.f13,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpace.xxl,
            AppSpace.sm,
            AppSpace.xxl,
            AppSpace.xl,
          ),
          child: AppButton(
            label: AppStrings.sendConfirmButton(
              quote.totalToPay.formatSymbol(),
            ),
            isLoading: false,
            onPressed: canConfirm ? () => context.push('/send/confirm') : null,
          ),
        ),
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            margin: const EdgeInsets.only(bottom: AppSpace.md),
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpace.md,
              vertical: AppSpace.sm,
            ),
            decoration: BoxDecoration(
              color: AppColors.badgeAmber.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(AppRadius.lg),
              border: Border.all(
                color: AppColors.badgeAmber.withValues(alpha: 0.35),
              ),
            ),
            child: const Row(
              children: [
                SendrTestModeBadge(label: 'SIMULATED'),
                SizedBox(width: AppSpace.sm),
                Expanded(
                  child: Text(
                    'Test transfer only — mock rate, no real funds moved.',
                    style: TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: AppFontSize.f12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
          _RateLockBar(quote: quote),
          const SizedBox(height: AppSpace.xl),
          _SummaryCard(
            corridor: corridor,
            quote: quote,
            recipientName: recipient.displayName,
            recipientBank: recipient.bankName,
            recipientAccount: recipient.maskedAccount,
            payoutMethod: recipient.payoutMethod.name,
            paymentMethod: method.displayName,
          ),
          const SizedBox(height: AppSpace.xl),
          _EditRow(
            label: 'Recipient',
            value: recipient.displayName,
            onEdit: () => context.go('/send/recipient'),
          ),
          _EditRow(
            label: 'Payment method',
            value: method.displayName,
            onEdit: () => context.go('/send/payment'),
          ),
          _EditRow(
            label: 'Amount',
            value:
                '${quote.sendAmount.format()} → ${quote.receiveAmount.format()}',
            onEdit: () => context.go('/send'),
          ),
          const SizedBox(height: AppSpace.xxl),
          const Text(
            AppStrings.sendPurposeLabel,
            style: TextStyle(
              fontWeight: FontWeight.w800,
              fontSize: AppFontSize.f16,
            ),
          ),
          const SizedBox(height: AppSpace.md),
          Wrap(
            spacing: AppSpace.sm,
            runSpacing: AppSpace.sm,
            children: [
              for (final p in _purposes)
                ChoiceChip(
                  label: Text(p),
                  selected: f.purpose == p,
                  onSelected: (_) => ref
                      .read(sendFlowControllerProvider.notifier)
                      .setPurpose(p),
                ),
            ],
          ),
          if (needsSourceOfFunds) ...[
            const SizedBox(height: AppSpace.xxl),
            const Text(
              AppStrings.sendSourceOfFunds,
              style: TextStyle(
                fontWeight: FontWeight.w800,
                fontSize: AppFontSize.f16,
              ),
            ),
            const SizedBox(height: AppSpace.md),
            Wrap(
              spacing: AppSpace.sm,
              runSpacing: AppSpace.sm,
              children: [
                for (final s in _sources)
                  ChoiceChip(
                    label: Text(s),
                    selected: f.sourceOfFunds == s,
                    onSelected: (_) => ref
                        .read(sendFlowControllerProvider.notifier)
                        .setSourceOfFunds(s),
                  ),
              ],
            ),
          ],
          const SizedBox(height: AppSpace.xxl),
          Text(
            AppStrings.sendTerms,
            style: const TextStyle(
              color: AppColors.textHint,
              fontSize: AppFontSize.f12,
            ),
          ),
        ],
      ),
    );
  }

  void _showExpirySheet() {
    final corridor = ref.read(corridorProvider);
    final amount = ref.read(sendFlowControllerProvider)?.sendAmount;
    if (corridor == null || amount == null) return;
    showSendrBottomSheet<void>(
      context: context,
      isDismissible: false,
      enableDrag: false,
      builder: (ctx) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: const BoxDecoration(
              color: AppColors.surfaceSoft,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.schedule_rounded,
              size: 28,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(height: AppSpace.lg),
          const Text(
            AppStrings.sendRateExpiredTitle,
            style: TextStyle(
              fontSize: AppFontSize.f20,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: AppSpace.sm),
          const Text(
            AppStrings.sendRateExpiredBody,
            textAlign: TextAlign.center,
            style: TextStyle(color: AppColors.textSecondary),
          ),
          const SizedBox(height: AppSpace.xxl),
          SizedBox(
            width: double.infinity,
            child: AppButton(
              label: AppStrings.sendGetNewRate,
              onPressed: () async {
                Navigator.of(ctx).pop();
                await ref
                    .read(sendFlowControllerProvider.notifier)
                    .setAmount(amount, corridor);
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _RateLockBar extends StatefulWidget {
  final Quote quote;
  const _RateLockBar({required this.quote});

  @override
  State<_RateLockBar> createState() => _RateLockBarState();
}

class _RateLockBarState extends State<_RateLockBar> {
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

  @override
  Widget build(BuildContext context) {
    final d = widget.quote.timeToExpiry;
    final expired = d.isNegative;
    final text = expired
        ? AppStrings.sendRateExpiredTitle
        : AppStrings.sendRateLocked.replaceAll(
            '{time}',
            '${d.inMinutes}:${(d.inSeconds % 60).toString().padLeft(2, '0')}',
          );
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpace.lg,
        vertical: AppSpace.md,
      ),
      decoration: BoxDecoration(
        color: expired
            ? AppColors.error.withValues(alpha: 0.08)
            : AppColors.primary.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(AppRadius.md),
      ),
      child: Row(
        children: [
          Icon(
            expired ? Icons.error_outline : Icons.lock_clock_rounded,
            size: 18,
            color: expired ? AppColors.error : AppColors.primary,
          ),
          const SizedBox(width: AppSpace.sm),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                color: expired ? AppColors.error : AppColors.primary,
                fontWeight: FontWeight.w700,
                fontSize: AppFontSize.f13,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  final CorridorConfig corridor;
  final Quote quote;
  final String recipientName;
  final String recipientBank;
  final String recipientAccount;
  final String payoutMethod;
  final String paymentMethod;

  const _SummaryCard({
    required this.corridor,
    required this.quote,
    required this.recipientName,
    required this.recipientBank,
    required this.recipientAccount,
    required this.payoutMethod,
    required this.paymentMethod,
  });

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            recipientName,
            style: const TextStyle(
              fontSize: AppFontSize.f18,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: AppSpace.xxs),
          Text(
            '$recipientBank • $recipientAccount • $payoutMethod',
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: AppFontSize.f13,
            ),
          ),
          const Divider(height: AppSpace.xxl),
          _Line(
            label: AppStrings.sendYouSend,
            value: quote.sendAmount.format(),
          ),
          _Line(label: AppStrings.sendFee, value: quote.fee.format()),
          _Line(
            label: AppStrings.sendTotalToPay,
            value: quote.totalToPay.format(),
            bold: true,
          ),
          _Line(label: AppStrings.sendExchangeRate, value: quote.rateLabel),
          _Line(
            label: AppStrings.sendTheyReceive,
            value: quote.receiveAmount.format(),
            bold: true,
            highlight: true,
          ),
          _Line(
            label: AppStrings.sendEstimatedArrival,
            value: corridor.deliveryEstimateCopy,
          ),
          _Line(label: 'Payment method', value: paymentMethod),
        ],
      ),
    );
  }
}

class _Line extends StatelessWidget {
  final String label;
  final String value;
  final bool bold;
  final bool highlight;

  const _Line({
    required this.label,
    required this.value,
    this.bold = false,
    this.highlight = false,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpace.sm),
      child: Row(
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
          const SizedBox(width: AppSpace.lg),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: TextStyle(
                color: highlight ? AppColors.success : AppColors.textPrimary,
                fontSize: bold ? 16 : 14,
                fontWeight: bold ? FontWeight.w900 : FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _EditRow extends StatelessWidget {
  final String label;
  final String value;
  final VoidCallback onEdit;

  const _EditRow({
    required this.label,
    required this.value,
    required this.onEdit,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpace.sm),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    color: AppColors.textHint,
                    fontSize: AppFontSize.f12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  value,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          TextButton(onPressed: onEdit, child: const Text(AppStrings.sendEdit)),
        ],
      ),
    );
  }
}
