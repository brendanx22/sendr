import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../core/theme/tokens.dart';
import '../../shared/widgets/app_widgets.dart';
import '../transfer/data/transfer_models.dart';
import '../transfer/data/transfer_service.dart';

/// Transfer history backed by [TransferService] — survives restarts via
/// the mock's persistence layer.
class HistoryScreen extends ConsumerStatefulWidget {
  const HistoryScreen({super.key});

  @override
  ConsumerState<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends ConsumerState<HistoryScreen> {
  List<Transfer>? _transfers;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final list = await ref.read(transferServiceProvider).list();
    if (mounted) {
      setState(() {
        _transfers = list;
        _loading = false;
      });
    }
  }

  Map<String, List<Transfer>> _groupByDate(List<Transfer> items) {
    final groups = <String, List<Transfer>>{};
    final fmt = DateFormat('EEEE, d MMMM y');
    for (final t in items) {
      groups.putIfAbsent(fmt.format(t.createdAt), () => []).add(t);
    }
    return groups;
  }

  @override
  Widget build(BuildContext context) {
    final transfers = _transfers ?? [];
    final groups = _groupByDate(transfers);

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
                        'History',
                        style: TextStyle(
                          color: AppColors.textOnDark,
                          fontSize: AppFontSize.f20,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ],
                  ),
                ),
                // Content
                Expanded(
                  child: _loading
                      ? const Center(
                          child: CircularProgressIndicator(
                            valueColor: AlwaysStoppedAnimation(AppColors.textOnDark),
                          ),
                        )
                      : transfers.isEmpty
                          ? const _EmptyHistory()
                          : RefreshIndicator(
                              onRefresh: _load,
                              color: AppColors.textOnDark,
                              backgroundColor: AppColors.warmBase,
                              child: ListView(
                                padding: const EdgeInsets.fromLTRB(
                                  AppSpace.xxl,
                                  AppSpace.sm,
                                  AppSpace.xxl,
                                  AppSpace.bottomNavClearance,
                                ),
                                children: [
                                  for (final entry in groups.entries) ...[
                                    Padding(
                                      padding: const EdgeInsets.only(
                                        top: AppSpace.lg,
                                        bottom: AppSpace.sm,
                                      ),
                                      child: Text(
                                        entry.key,
                                        style: const TextStyle(
                                          color: AppColors.textOnDarkMuted,
                                          fontSize: AppFontSize.f13,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ),
                                    for (final t in entry.value)
                                      _TransferTile(
                                        transfer: t,
                                        onTap: () => context.push(
                                          '/transfer-detail/${t.id}',
                                        ),
                                      ),
                                  ],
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

class _TransferTile extends StatelessWidget {
  final Transfer transfer;
  final VoidCallback onTap;

  const _TransferTile({required this.transfer, required this.onTap});

  Color _statusColor(TransferStatus s) => switch (s) {
        TransferStatus.paidOut => AppColors.success,
        TransferStatus.failed ||
        TransferStatus.cancelled =>
          AppColors.error,
        _ => AppColors.warmHighlight,
      };

  String _statusLabel(TransferStatus s) => switch (s) {
        TransferStatus.created => 'Created',
        TransferStatus.paymentPending => 'Payment pending',
        TransferStatus.paymentReceived => 'Payment received',
        TransferStatus.converting => 'Converting',
        TransferStatus.sending => 'Sending',
        TransferStatus.paidOut => 'Paid out',
        TransferStatus.failed => 'Failed',
        TransferStatus.refunded => 'Refunded',
        TransferStatus.cancelled => 'Cancelled',
      };

  @override
  Widget build(BuildContext context) {
    final color = _statusColor(transfer.status);
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpace.md),
      child: Material(
        color: AppColors.warmBase.withValues(alpha: 0.25),
        borderRadius: BorderRadius.circular(AppRadius.xl),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppRadius.xl),
          child: Container(
            padding: const EdgeInsets.all(AppSpace.lg),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(AppRadius.xl),
              border: Border.all(
                color: AppColors.textOnDark.withValues(alpha: 0.08),
              ),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        transfer.recipientName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: AppFontSize.f16,
                          color: AppColors.textOnDark,
                        ),
                      ),
                      const SizedBox(height: AppSpace.xxs),
                      Text(
                        '${transfer.sendAmount.format()} → '
                        '${transfer.receiveAmount.format()}',
                        style: const TextStyle(
                          color: AppColors.textOnDarkMuted,
                          fontSize: AppFontSize.f13,
                        ),
                      ),
                      const SizedBox(height: AppSpace.xs),
                      StatusChip(
                        label: _statusLabel(transfer.status),
                        tone: color == AppColors.success
                            ? StatusTone.success
                            : color == AppColors.error
                                ? StatusTone.error
                                : StatusTone.info,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: AppSpace.md),
                Text(
                  DateFormat('HH:mm').format(transfer.createdAt),
                  style: const TextStyle(
                    color: AppColors.textOnDarkMuted,
                    fontSize: AppFontSize.f12,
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

class _EmptyHistory extends StatelessWidget {
  const _EmptyHistory();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpace.xxl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                color: AppColors.warmHighlight.withValues(alpha: 0.15),
                shape: BoxShape.circle,
                border: Border.all(
                  color: AppColors.textOnDark.withValues(alpha: 0.1),
                ),
              ),
              child: const Icon(
                Icons.receipt_long_rounded,
                color: AppColors.textOnDark,
                size: 34,
              ),
            ),
            const SizedBox(height: AppSpace.lg),
            const Text(
              'No transfers yet',
              style: TextStyle(
                fontSize: AppFontSize.f20,
                fontWeight: FontWeight.w900,
                color: AppColors.textOnDark,
              ),
            ),
            const SizedBox(height: AppSpace.sm),
            const Text(
              'Your transfers will show up here.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: AppColors.textOnDarkMuted,
                fontSize: AppFontSize.f14,
              ),
            ),
            const SizedBox(height: AppSpace.xxl),
            AppButton(
              label: 'Send money',
              onPressed: () => context.go('/send'),
            ),
          ],
        ),
      ),
    );
  }
}
