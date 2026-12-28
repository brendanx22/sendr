import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:share_plus/share_plus.dart';

import '../../core/theme/tokens.dart';
import '../../shared/ui/sendr_ui.dart';
import '../../shared/widgets/app_widgets.dart';
import '../transfer/data/transfer_models.dart';
import '../transfer/data/transfer_service.dart';
import '../transfer/send_flow_controller.dart';

/// Transfer tracking detail. Loads the [Transfer] by id so it works after
/// an app restart; the timeline is built from the recorded status history.
class TransferDetailScreen extends ConsumerStatefulWidget {
  final String transferId;

  const TransferDetailScreen({super.key, required this.transferId});

  @override
  ConsumerState<TransferDetailScreen> createState() =>
      _TransferDetailScreenState();
}

class _TransferDetailScreenState extends ConsumerState<TransferDetailScreen> {
  Transfer? _transfer;
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final t = await ref.read(transferServiceProvider).get(widget.transferId);
    if (mounted) {
      setState(() {
        _transfer = t;
        _loaded = true;
      });
    }
  }

  Color _badgeColor(TransferStatus s) => switch (s) {
        TransferStatus.paidOut => AppColors.statusLive,
        TransferStatus.failed || TransferStatus.cancelled => AppColors.badgeCoral,
        TransferStatus.refunded => AppColors.badgeAmber,
        _ => AppColors.authHeroLine,
      };

  String _label(TransferStatus s) => switch (s) {
        TransferStatus.created => 'Transfer created',
        TransferStatus.paymentPending => 'Payment pending',
        TransferStatus.paymentReceived => 'Payment received',
        TransferStatus.converting => 'Converting currency',
        TransferStatus.sending => 'Sending to recipient',
        TransferStatus.paidOut => 'Paid out',
        TransferStatus.failed => 'Failed',
        TransferStatus.refunded => 'Refunded',
        TransferStatus.cancelled => 'Cancelled',
      };

  void _share() {
    final t = _transfer;
    if (t == null) return;
    final date = DateFormat('MMM d, y • HH:mm').format(t.createdAt);
    SharePlus.instance.share(
      ShareParams(
        text: 'SendR transfer ${t.reference}\n'
            '${t.recipientName} • ${t.sendAmount.format()} → '
            '${t.receiveAmount.format()}\n'
            'Status: ${_label(t.status)}\n$date',
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = _transfer;
    if (!_loaded) {
      return const AppScaffold(
        title: 'Transfer details',
        body: Center(
          child: CircularProgressIndicator(color: AppColors.primary),
        ),
      );
    }
    if (t == null) {
      return AppScaffold(
        title: 'Transfer details',
        body: Center(
          child: AppButton(
            label: 'Back to history',
            onPressed: () => context.go('/history'),
          ),
        ),
      );
    }

    return AppScaffold(
      title: 'Transfer details',
      scrollable: true,
      actions: [
        SendrHeroIconButton(
          icon: Icons.share_rounded,
          tooltip: 'Share receipt',
          onTap: _share,
        ),
      ],
      heroContent: Column(
        children: [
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
                Container(
                  width: 7,
                  height: 7,
                  decoration: BoxDecoration(
                    color: _badgeColor(t.status),
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: AppSpace.sm),
                Text(
                  _label(t.status),
                  style: const TextStyle(
                    color: AppColors.textOnDark,
                    fontSize: AppFontSize.f12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpace.lg),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              t.sendAmount.formatSymbol(),
              style: const TextStyle(
                fontSize: AppFontSize.f34,
                fontWeight: FontWeight.w700,
                color: AppColors.textOnDark,
                letterSpacing: -0.8,
                fontFeatures: [FontFeature.tabularFigures()],
              ),
            ),
          ),
          const SizedBox(height: AppSpace.xs),
          Text(
            '${t.receiveAmount.formatSymbol()} to ${t.recipientName}',
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: AppColors.textOnDarkMuted,
              fontSize: AppFontSize.f14,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const _SectionTitle('Recipient'),
          const SizedBox(height: AppSpace.md),
          _InfoCard(
            children: [
              _Row(label: 'Name', value: t.recipientName),
              _Row(label: 'Bank', value: t.recipientBankName),
              _Row(label: 'Account', value: t.recipientMaskedAccount),
              _Row(label: 'Payout', value: t.payoutMethodLabel),
            ],
          ),
          const SizedBox(height: AppSpace.xxl),

          const _SectionTitle('Amounts'),
          const SizedBox(height: AppSpace.md),
          _InfoCard(
            children: [
              _Row(label: 'You sent', value: t.sendAmount.formatSymbol()),
              _Row(label: 'Fee', value: t.fee.formatSymbol()),
              _Row(
                label: 'Total charged',
                value: t.totalToPay.formatSymbol(),
                bold: true,
              ),
              _Row(label: 'Exchange rate', value: t.rateLabel),
              _Row(
                label: 'Recipient received',
                value: t.receiveAmount.formatSymbol(),
                bold: true,
                highlight: true,
              ),
              _Row(label: 'Purpose', value: t.purpose),
              if (t.sourceOfFunds != null)
                _Row(label: 'Source of funds', value: t.sourceOfFunds!),
            ],
          ),
          const SizedBox(height: AppSpace.xxl),

          const _SectionTitle('Timeline'),
          const SizedBox(height: AppSpace.md),
          _InfoCard(
            children: [
              for (var i = 0; i < t.history.length; i++)
                _TimelineItem(
                  label: _label(t.history[i].status),
                  time: DateFormat('HH:mm').format(t.history[i].at),
                  isLast: i == t.history.length - 1,
                  failed: t.history[i].status == TransferStatus.failed,
                ),
            ],
          ),
          const SizedBox(height: AppSpace.xxl),

          _InfoCard(
            children: [
              _Row(label: 'Reference', value: t.reference),
              _Row(label: 'Payment method', value: t.paymentMethodLabel),
              _Row(
                label: 'Date',
                value: DateFormat('MMM d, y • HH:mm').format(t.createdAt),
              ),
            ],
          ),
          if (t.refundStatus == 'completed') ...[
            const SizedBox(height: AppSpace.md),
            const Text(
              'Refund completed',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: AppColors.textMutedLight,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
          const SizedBox(height: AppSpace.xxxl),

          AppButton(
            icon: Icons.replay_rounded,
            label: 'Send again',
            onPressed: () {
              ref.read(sendFlowControllerProvider.notifier).resetForAnother();
              context.go('/send');
            },
          ),
          const SizedBox(height: AppSpace.md),
          AppButton(
            icon: Icons.support_agent_rounded,
            label: 'Need help?',
            variant: AppButtonVariant.outline,
            onPressed: () => context.push('/support'),
          ),
        ],
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final String text;
  const _SectionTitle(this.text);

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(
        fontWeight: FontWeight.w700,
        fontSize: AppFontSize.f16,
        color: AppColors.textPrimary,
      ),
    );
  }
}

class _InfoCard extends StatelessWidget {
  final List<Widget> children;

  const _InfoCard({required this.children});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpace.lg),
      decoration: BoxDecoration(
        color: AppColors.surfaceSoft,
        borderRadius: BorderRadius.circular(AppRadius.xl),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: children,
      ),
    );
  }
}

class _Row extends StatelessWidget {
  final String label;
  final String value;
  final bool bold;
  final bool highlight;

  const _Row({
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
                color: highlight ? AppColors.success : AppColors.textPrimary,
                fontSize: bold ? AppFontSize.f16 : AppFontSize.f14,
                fontWeight: bold ? FontWeight.w800 : FontWeight.w600,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TimelineItem extends StatelessWidget {
  final String label;
  final String time;
  final bool isLast;
  final bool failed;

  const _TimelineItem({
    required this.label,
    required this.time,
    required this.isLast,
    this.failed = false,
  });

  @override
  Widget build(BuildContext context) {
    final color = failed ? AppColors.error : AppColors.badgeTeal;
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Column(
            children: [
              Container(
                width: AppSpace.xl,
                height: AppSpace.xl,
                decoration: BoxDecoration(
                  color: color,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  failed ? Icons.close_rounded : Icons.check_rounded,
                  color: AppColors.textOnDark,
                  size: 14,
                ),
              ),
              if (!isLast)
                Expanded(
                  child: Container(
                    width: 2,
                    color: AppColors.warmLineSoft,
                  ),
                ),
            ],
          ),
          const SizedBox(width: AppSpace.lg),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(
                bottom: isLast ? 0 : AppSpace.xl,
                top: AppSpace.xxs,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: failed ? AppColors.error : AppColors.textPrimary,
                    ),
                  ),
                  Text(
                    time,
                    style: const TextStyle(
                      color: AppColors.textMutedLight,
                      fontSize: AppFontSize.f12,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
