import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/l10n/strings.dart';
import '../../core/theme/tokens.dart';
import '../../shared/widgets/app_widgets.dart';
import 'data/transfer_models.dart';
import 'data/transfer_service.dart';

/// Non-dismissable processing screen. Timeline advances from
/// [TransferService.watch]; Back is disabled. If the app is killed and
/// reopened, [TransferService.get] resumes the real status — no stuck
/// spinner.
class SendProcessingScreen extends ConsumerStatefulWidget {
  final String transferId;
  const SendProcessingScreen({super.key, required this.transferId});

  @override
  ConsumerState<SendProcessingScreen> createState() =>
      _SendProcessingScreenState();
}

class _SendProcessingScreenState
    extends ConsumerState<SendProcessingScreen> {
  StreamSubscription<TransferStatus>? _sub;
  Transfer? _transfer;
  bool _finished = false;

  static const _steps = [
    (TransferStatus.paymentReceived, 'Payment received'),
    (TransferStatus.converting, 'Converting'),
    (TransferStatus.sending, 'Sending'),
    (TransferStatus.paidOut, 'Paid out'),
  ];

  @override
  void initState() {
    super.initState();
    _boot();
  }

  Future<void> _boot() async {
    final service = ref.read(transferServiceProvider);
    final transfer = await service.get(widget.transferId);
    if (!mounted) return;
    if (transfer == null) {
      context.go('/send');
      return;
    }
    setState(() => _transfer = transfer);
    _routeIfTerminal(transfer.status);
    _sub = service.watch(widget.transferId).listen((status) {
      if (!mounted) return;
      setState(() {
        _transfer = _transfer?.copyWith(status: status);
      });
      _routeIfTerminal(status);
    });
  }

  void _routeIfTerminal(TransferStatus status) {
    if (_finished) return;
    if (status == TransferStatus.paidOut) {
      _finished = true;
      context.go('/send/result/${widget.transferId}');
    } else if (status == TransferStatus.failed ||
        status == TransferStatus.refunded ||
        status == TransferStatus.cancelled) {
      _finished = true;
      context.go('/send/result/${widget.transferId}?failed=1');
    }
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }

  int _stepIndex(TransferStatus status) {
    final order = [
      TransferStatus.created,
      TransferStatus.paymentPending,
      TransferStatus.paymentReceived,
      TransferStatus.converting,
      TransferStatus.sending,
      TransferStatus.paidOut,
    ];
    final si = order.indexOf(status);
    if (si < 2) return -1;
    // Map service status to display step.
    return switch (status) {
      TransferStatus.paymentReceived => 0,
      TransferStatus.converting => 1,
      TransferStatus.sending => 2,
      TransferStatus.paidOut => 3,
      _ => -1,
    };
  }

  @override
  Widget build(BuildContext context) {
    final transfer = _transfer;
    final current = transfer?.status ?? TransferStatus.paymentPending;
    final activeStep = _stepIndex(current);

    return PopScope(
      canPop: false,
      child: AppScaffold(
        showAppBar: false,
        padding: EdgeInsets.zero,
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(AppSpace.xxl),
            child: Column(
              children: [
                const Spacer(),
                const SizedBox(
                  width: 68,
                  height: 68,
                  child: CircularProgressIndicator(strokeWidth: 4),
                ),
                const SizedBox(height: AppSpace.xxl),
                const Text(
                  AppStrings.sendProcessingTitle,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: AppFontSize.f24,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: AppSpace.sm),
                Text(
                  transfer == null
                      ? 'Preparing your transfer…'
                      : '${transfer.sendAmount.format()} to '
                          '${transfer.recipientName}',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    height: 1.45,
                  ),
                ),
                const SizedBox(height: AppSpace.xxxl),
                for (var i = 0; i < _steps.length; i++)
                  _TimelineRow(
                    label: _steps[i].$2,
                    state: i < activeStep
                        ? _RowState.done
                        : i == activeStep
                            ? _RowState.active
                            : _RowState.pending,
                  ),
                const Spacer(),
                const Text(
                  'You can leave this screen — we\'ll keep track for you.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: AppColors.textHint,
                    fontSize: AppFontSize.f13,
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

enum _RowState { done, active, pending }

class _TimelineRow extends StatelessWidget {
  final String label;
  final _RowState state;

  const _TimelineRow({required this.label, required this.state});

  @override
  Widget build(BuildContext context) {
    final color = switch (state) {
      _RowState.done => AppColors.success,
      _RowState.active => AppColors.primary,
      _RowState.pending => AppColors.border,
    };
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpace.sm),
      child: Row(
        children: [
          Container(
            width: 18,
            height: 18,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: color,
            ),
            child: state == _RowState.done
                ? const Icon(Icons.check, size: 12, color: Colors.white)
                : null,
          ),
          const SizedBox(width: AppSpace.lg),
          Text(
            label,
            style: TextStyle(
              fontWeight: state == _RowState.pending
                  ? FontWeight.w500
                  : FontWeight.w700,
              color: state == _RowState.pending
                  ? AppColors.textHint
                  : AppColors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}
