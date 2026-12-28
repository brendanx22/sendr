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

    return AppScaffold(
      title: 'History',
      padding: EdgeInsets.zero,
      body: _loading
          ? const Center(
              child: CircularProgressIndicator(
                color: AppColors.primary,
              ),
            )
          : transfers.isEmpty
              ? const _EmptyHistory()
              : RefreshIndicator(
                  onRefresh: _load,
                  color: AppColors.primary,
                  backgroundColor: AppColors.background,
                  child: ListView(
                    physics: const AlwaysScrollableScrollPhysics(
                      parent: BouncingScrollPhysics(),
                    ),
                    padding: const EdgeInsets.fromLTRB(
                      AppSpace.xl,
                      AppSpace.lg,
                      AppSpace.xl,
                      AppSpace.bottomNavClearance,
                    ),
                    children: [
                      for (final entry in groups.entries) ...[
                        Padding(
                          padding: const EdgeInsets.only(
                            top: AppSpace.md,
                            bottom: AppSpace.sm,
                          ),
                          child: Text(
                            entry.key,
                            style: const TextStyle(
                              color: AppColors.textMutedLight,
                              fontSize: AppFontSize.f13,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        for (final t in entry.value)
                          _TransferTile(
                            transfer: t,
                            onTap: () => context.push('/transfer-detail/${t.id}'),
                          ),
                      ],
                    ],
                  ),
                ),
    );
  }
}

class _TransferTile extends StatelessWidget {
  final Transfer transfer;
  final VoidCallback onTap;

  const _TransferTile({required this.transfer, required this.onTap});

  Color _badgeColor(TransferStatus s) => switch (s) {
        TransferStatus.paidOut => AppColors.badgeTeal,
        TransferStatus.failed || TransferStatus.cancelled => AppColors.badgeCoral,
        TransferStatus.refunded => AppColors.badgeAmber,
        _ => AppColors.badgeIndigo,
      };

  IconData _icon(TransferStatus s) => switch (s) {
        TransferStatus.paidOut => Icons.check_rounded,
        TransferStatus.failed || TransferStatus.cancelled => Icons.close_rounded,
        TransferStatus.refunded => Icons.replay_rounded,
        _ => Icons.north_east_rounded,
      };

  StatusTone _tone(TransferStatus s) => switch (s) {
        TransferStatus.paidOut => StatusTone.success,
        TransferStatus.failed ||
        TransferStatus.cancelled ||
        TransferStatus.refunded =>
          StatusTone.error,
        _ => StatusTone.info,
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
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpace.md),
      child: Material(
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
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: _badgeColor(transfer.status),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    _icon(transfer.status),
                    color: AppColors.textOnDark,
                    size: 20,
                  ),
                ),
                const SizedBox(width: AppSpace.fourteen),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        transfer.recipientName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: AppFontSize.f15,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: AppSpace.xs),
                      Text(
                        '${DateFormat('HH:mm').format(transfer.createdAt)} • ${transfer.payoutMethodLabel}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: AppColors.textMutedLight,
                          fontSize: AppFontSize.f12,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: AppSpace.xs),
                      StatusChip(
                        label: _statusLabel(transfer.status),
                        tone: _tone(transfer.status),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: AppSpace.md),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      transfer.sendAmount.formatSymbol(),
                      style: const TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: AppFontSize.f15,
                        fontWeight: FontWeight.w700,
                        fontFeatures: [FontFeature.tabularFigures()],
                      ),
                    ),
                    const SizedBox(height: AppSpace.xs),
                    Text(
                      transfer.receiveAmount.formatSymbol(),
                      style: const TextStyle(
                        color: AppColors.textMutedLight,
                        fontSize: AppFontSize.f12,
                        fontWeight: FontWeight.w500,
                        fontFeatures: [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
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
        padding: const EdgeInsets.fromLTRB(
          AppSpace.xxl,
          AppSpace.xxl,
          AppSpace.xxl,
          AppSpace.bottomNavClearance,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: const BoxDecoration(
                color: AppColors.surfaceSoft,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.receipt_long_rounded,
                color: AppColors.primary,
                size: 34,
              ),
            ),
            const SizedBox(height: AppSpace.lg),
            const Text(
              'No transfers yet',
              style: TextStyle(
                fontSize: AppFontSize.f20,
                fontWeight: FontWeight.w800,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: AppSpace.sm),
            const Text(
              'Your transfers will show up here.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: AppColors.textMutedLight,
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
