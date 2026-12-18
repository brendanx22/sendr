import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:share_plus/share_plus.dart';

import '../../core/theme/tokens.dart';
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

class _TransferDetailScreenState
    extends ConsumerState<TransferDetailScreen> {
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

  StatusTone _tone(TransferStatus s) => switch (s) {
        TransferStatus.paidOut => StatusTone.success,
        TransferStatus.failed ||
        TransferStatus.cancelled ||
        TransferStatus.refunded =>
          StatusTone.error,
        TransferStatus.created ||
        TransferStatus.paymentPending =>
          StatusTone.neutral,
        _ => StatusTone.info,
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
      return Scaffold(
        backgroundColor: AppColors.warmBase,
        body: const Center(
          child: CircularProgressIndicator(
            valueColor: AlwaysStoppedAnimation(AppColors.textOnDark),
          ),
        ),
      );
    }
    if (t == null) {
      return Scaffold(
        backgroundColor: AppColors.warmBase,
        body: Center(
          child: AppButton(
            label: 'Back to history',
            onPressed: () => context.go('/history'),
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: AppColors.warmBase,
      body: SafeArea(
        bottom: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 460),
            child: Column(
              children: [
                // Header
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpace.xxl,
                    AppSpace.xxl,
                    AppSpace.xxl,
                    AppSpace.lg,
                  ),
                  child: Row(
                    children: [
                      GestureDetector(
                        onTap: () => context.pop(),
                        child: Container(
                          width: 48,
                          height: 48,
                          decoration: BoxDecoration(
                            color: AppColors.warmBase.withValues(alpha: 0.3),
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: AppColors.textOnDark.withValues(alpha: 0.12),
                            ),
                          ),
                          child: const Icon(
                            Icons.chevron_left_rounded,
                            color: AppColors.textOnDark,
                            size: 28,
                          ),
                        ),
                      ),
                      const SizedBox(width: AppSpace.lg),
                      const Text(
                        'Transfer details',
                        style: TextStyle(
                          color: AppColors.textOnDark,
                          fontSize: AppFontSize.f20,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const Spacer(),
                      IconButton(
                        icon: const Icon(
                          Icons.share_rounded,
                          color: AppColors.textOnDark,
                        ),
                        onPressed: _share,
                      ),
                    ],
                  ),
                ),
                // Content
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpace.xxl,
                      AppSpace.sm,
                      AppSpace.xxl,
                      AppSpace.bottomNavClearance,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // Status header
                        Container(
                          padding: const EdgeInsets.all(AppSpace.xxl),
                          decoration: BoxDecoration(
                            color: AppColors.warmBase.withValues(alpha: 0.3),
                            borderRadius: BorderRadius.circular(AppRadius.card),
                            border: Border.all(
                              color: AppColors.textOnDark.withValues(alpha: 0.1),
                            ),
                          ),
                          child: Column(
                            children: [
                              StatusChip(
                                label: _label(t.status),
                                tone: _tone(t.status),
                              ),
                              const SizedBox(height: AppSpace.lg),
                              Text(
                                t.sendAmount.format(),
                                style: const TextStyle(
                                  fontSize: AppFontSize.f32,
                                  fontWeight: FontWeight.w900,
                                  color: AppColors.textOnDark,
                                ),
                              ),
                              Text(
                                '${t.receiveAmount.format()} to ${t.recipientName}',
                                style: const TextStyle(
                                  color: AppColors.textOnDarkMuted,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: AppSpace.xxl),

                        const Text(
                          'Recipient',
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: AppFontSize.f16,
                            color: AppColors.textOnDark,
                          ),
                        ),
                        const SizedBox(height: AppSpace.md),
                        _InfoCard(
                          children: [
                            _Row(label: 'Name', value: t.recipientName),
                            _Row(label: 'Bank', value: t.recipientBankName),
                            _Row(
                              label: 'Account',
                              value: t.recipientMaskedAccount,
                            ),
                            _Row(
                              label: 'Payout',
                              value: t.payoutMethodLabel,
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpace.xxl),

                        const Text(
                          'Amounts',
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: AppFontSize.f16,
                            color: AppColors.textOnDark,
                          ),
                        ),
                        const SizedBox(height: AppSpace.md),
                        _InfoCard(
                          children: [
                            _Row(label: 'You sent', value: t.sendAmount.format()),
                            _Row(label: 'Fee', value: t.fee.format()),
                            _Row(
                              label: 'Total charged',
                              value: t.totalToPay.format(),
                              bold: true,
                            ),
                            _Row(label: 'Exchange rate', value: t.rateLabel),
                            _Row(
                              label: 'Recipient received',
                              value: t.receiveAmount.format(),
                              bold: true,
                              highlight: true,
                            ),
                            _Row(label: 'Purpose', value: t.purpose),
                            if (t.sourceOfFunds != null)
                              _Row(
                                label: 'Source of funds',
                                value: t.sourceOfFunds!,
                              ),
                          ],
                        ),
                        const SizedBox(height: AppSpace.xxl),

                        const Text(
                          'Timeline',
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: AppFontSize.f16,
                            color: AppColors.textOnDark,
                          ),
                        ),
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
                            _Row(
                              label: 'Payment method',
                              value: t.paymentMethodLabel,
                            ),
                            _Row(
                              label: 'Date',
                              value: DateFormat('MMM d, y • HH:mm')
                                  .format(t.createdAt),
                            ),
                          ],
                        ),
                        if (t.refundStatus == 'completed') ...[
                          const SizedBox(height: AppSpace.md),
                          const Text(
                            'Refund completed',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: AppColors.textOnDarkMuted,
                            ),
                          ),
                        ],
                        const SizedBox(height: AppSpace.xxxl),

                        AppButton(
                          icon: Icons.replay_rounded,
                          label: 'Send again',
                          height: 56,
                          onPressed: () {
                            ref
                                .read(sendFlowControllerProvider.notifier)
                                .resetForAnother();
                            context.go('/send');
                          },
                        ),
                        const SizedBox(height: AppSpace.md),
                        AppButton(
                          icon: Icons.support_agent_rounded,
                          label: 'Need help?',
                          variant: AppButtonVariant.outline,
                          height: 56,
                          onPressed: () => context.push('/support'),
                        ),
                      ],
                    ),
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

class _InfoCard extends StatelessWidget {
  final List<Widget> children;

  const _InfoCard({required this.children});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpace.lg),
      decoration: BoxDecoration(
        color: AppColors.warmBase.withValues(alpha: 0.25),
        borderRadius: BorderRadius.circular(AppRadius.xl),
        border: Border.all(
          color: AppColors.textOnDark.withValues(alpha: 0.08),
        ),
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
                color: AppColors.textOnDarkMuted,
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
                color: highlight
                    ? AppColors.success
                    : AppColors.textOnDark,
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
    final color = failed ? AppColors.error : AppColors.success;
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
                    color: AppColors.textOnDark.withValues(alpha: 0.15),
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
                      color: failed
                          ? AppColors.error
                          : AppColors.textOnDark,
                    ),
                  ),
                  Text(
                    time,
                    style: const TextStyle(
                      color: AppColors.textOnDarkMuted,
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
