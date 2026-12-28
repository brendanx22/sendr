import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:share_plus/share_plus.dart';

import '../../core/l10n/strings.dart';
import '../../core/theme/tokens.dart';
import '../../shared/ui/sendr_ui.dart';
import '../../shared/widgets/app_widgets.dart';
import 'data/transfer_models.dart';
import 'data/transfer_service.dart';
import 'send_flow_controller.dart';

/// Result screen for both outcomes. Failed transfers route here with
/// `?failed=1`; the specific reason comes from the transfer record.
class SendResultScreen extends ConsumerStatefulWidget {
  final String transferId;
  final bool failed;

  const SendResultScreen({
    super.key,
    required this.transferId,
    this.failed = false,
  });

  @override
  ConsumerState<SendResultScreen> createState() => _SendResultScreenState();
}

class _SendResultScreenState extends ConsumerState<SendResultScreen> {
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

  bool get _isFailure =>
      widget.failed ||
      _transfer?.status == TransferStatus.failed ||
      _transfer?.status == TransferStatus.cancelled;

  void _share() {
    final t = _transfer;
    if (t == null) return;
    final date = DateFormat('MMM d, y • HH:mm').format(t.createdAt);
    final text =
        'SendR transfer receipt\n'
        'Reference: ${t.reference}\n'
        'To: ${t.recipientName}\n'
        'Sent: ${t.sendAmount.format()}\n'
        'Received: ${t.receiveAmount.format()}\n'
        'Status: ${t.status.name}\n'
        'Date: $date';
    SharePlus.instance.share(ShareParams(text: text));
  }

  void _sendAgain() {
    ref.read(sendFlowControllerProvider.notifier).resetForAnother();
    context.go('/send');
  }

  @override
  Widget build(BuildContext context) {
    final t = _transfer;

    if (!_loaded) {
      return const AppScaffold(
        title: 'Transfer',
        showBackButton: false,
        body: Center(child: CircularProgressIndicator()),
      );
    }
    if (t == null) {
      return AppScaffold(
        title: 'Transfer',
        body: Center(
          child: AppButton(
            label: 'Back to send',
            onPressed: () => context.go('/send'),
          ),
        ),
      );
    }

    if (_isFailure) {
      return _FailureView(transfer: t, onRetry: _sendAgain);
    }
    return _SuccessView(
      transfer: t,
      onShare: _share,
      onTrack: () => context.go('/transfer-detail/${t.id}'),
      onSendAgain: _sendAgain,
      onDone: () => context.go('/'),
    );
  }
}

class _SuccessView extends StatelessWidget {
  final Transfer transfer;
  final VoidCallback onShare;
  final VoidCallback onTrack;
  final VoidCallback onSendAgain;
  final VoidCallback onDone;

  const _SuccessView({
    required this.transfer,
    required this.onShare,
    required this.onTrack,
    required this.onSendAgain,
    required this.onDone,
  });

  @override
  Widget build(BuildContext context) {
    final delivered = transfer.status == TransferStatus.paidOut;
    return AppScaffold(
      title: AppStrings.sendResultSuccessTitle,
      showBackButton: false,
      scrollable: true,
      heroContent: Column(
        children: [
          TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: 1),
            duration: const Duration(milliseconds: 450),
            curve: Curves.easeOutBack,
            builder: (context, t, child) => Opacity(
              opacity: t.clamp(0, 1),
              child: Transform.scale(
                scale: 0.6 + 0.4 * t,
                child: child,
              ),
            ),
            child: Container(
              width: 68,
              height: 68,
              decoration: BoxDecoration(
                color: AppColors.statusLive.withValues(alpha: 0.16),
                shape: BoxShape.circle,
                border: Border.all(
                  color: AppColors.statusLive.withValues(alpha: 0.4),
                ),
              ),
              child: const Icon(
                Icons.check_rounded,
                size: 38,
                color: AppColors.statusLive,
              ),
            ),
          ),
          const SizedBox(height: AppSpace.lg),
          Text(
            '${transfer.sendAmount.formatSymbol()} sent • '
            '${transfer.receiveAmount.formatSymbol()} received',
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: AppColors.textOnDarkBright,
              fontSize: AppFontSize.f14,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          const Padding(
            padding: EdgeInsets.only(bottom: AppSpace.md),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                SendrTestModeBadge(label: 'TEST RECEIPT'),
                SizedBox(width: AppSpace.sm),
                Flexible(
                  child: Text(
                    'Simulated transfer — no real money moved',
                    overflow: TextOverflow.ellipsis,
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
          AppCard(
            child: Column(
              children: [
                _KV('To', transfer.recipientName),
                _KV('Reference', transfer.reference),
                _KV(
                  'Status',
                  delivered ? 'Delivered' : 'On its way',
                ),
                _KV(
                  'Date',
                  DateFormat('MMM d, y • HH:mm').format(transfer.createdAt),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpace.xxl),
          AppButton(label: AppStrings.sendShareReceipt, icon: Icons.share_rounded, onPressed: onShare),
          const SizedBox(height: AppSpace.md),
          AppButton(
            label: AppStrings.sendTrackTransfer,
            variant: AppButtonVariant.outline,
            onPressed: onTrack,
          ),
          const SizedBox(height: AppSpace.md),
          AppButton(
            label: AppStrings.sendAgain,
            variant: AppButtonVariant.outline,
            onPressed: onSendAgain,
          ),
          const SizedBox(height: AppSpace.md),
          TextButton(onPressed: onDone, child: const Text(AppStrings.sendDone)),
        ],
      ),
    );
  }
}

class _FailureView extends StatelessWidget {
  final Transfer transfer;
  final VoidCallback onRetry;

  const _FailureView({required this.transfer, required this.onRetry});

  ({String title, String body, String action}) _copy() {
    final reason = transfer.failureReason ?? '';
    if (reason.isEmpty) {
      return (
        title: AppStrings.sendResultFailureTitle,
        body: 'The transfer could not be completed.',
        action: 'Try again',
      );
    }
    return (
      title: AppStrings.sendResultFailureTitle,
      body: reason,
      action: 'Try again',
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = _copy();
    final refunded = transfer.refundStatus == 'completed';
    return AppScaffold(
      title: c.title,
      showBackButton: false,
      scrollable: true,
      heroContent: Column(
        children: [
          Container(
            width: 68,
            height: 68,
            decoration: BoxDecoration(
              color: AppColors.badgeCoral.withValues(alpha: 0.16),
              shape: BoxShape.circle,
              border: Border.all(
                color: AppColors.badgeCoral.withValues(alpha: 0.4),
              ),
            ),
            child: const Icon(
              Icons.error_outline_rounded,
              size: 38,
              color: AppColors.badgeCoral,
            ),
          ),
          const SizedBox(height: AppSpace.lg),
          Text(
            c.body,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: AppColors.textOnDarkBright,
              fontSize: AppFontSize.f14,
              height: 1.45,
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          if (refunded) ...[
            const AppCard(
              child: Text(
                'Your payment is being refunded. This usually takes a few days.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: AppColors.textMutedLight,
                  fontSize: AppFontSize.f13,
                ),
              ),
            ),
            const SizedBox(height: AppSpace.xxl),
          ],
          AppButton(label: c.action, onPressed: onRetry),
          const SizedBox(height: AppSpace.md),
          AppButton(
            label: 'Edit recipient',
            variant: AppButtonVariant.outline,
            onPressed: () => context.go('/send/recipient'),
          ),
          const SizedBox(height: AppSpace.md),
          TextButton(
            onPressed: () => context.push('/support'),
            child: const Text(AppStrings.kycContactSupport),
          ),
        ],
      ),
    );
  }
}

class _KV extends StatelessWidget {
  final String k;
  final String v;
  const _KV(this.k, this.v);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpace.sm),
      child: Row(
        children: [
          Expanded(
            child: Text(
              k,
              style: const TextStyle(color: AppColors.textSecondary),
            ),
          ),
          Flexible(
            child: Text(
              v,
              textAlign: TextAlign.right,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }
}
