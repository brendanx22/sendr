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
      scrollable: false,
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : transfers.isEmpty
              ? const _EmptyHistory()
              : RefreshIndicator(
                  onRefresh: _load,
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
                              color: AppColors.textSecondary,
                              fontSize: AppFontSize.f13,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        for (final t in entry.value)
                          _TransferTile(
                            transfer: t,
                            onTap: () =>
                                context.push('/transfer-detail/${t.id}'),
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

  StatusTone _statusTone(TransferStatus s) => switch (s) {
        TransferStatus.paidOut => StatusTone.success,
        TransferStatus.failed ||
        TransferStatus.cancelled ||
        TransferStatus.refunded =>
          StatusTone.error,
        TransferStatus.paymentPending ||
        TransferStatus.paymentReceived ||
        TransferStatus.converting ||
        TransferStatus.sending =>
          StatusTone.info,
        _ => StatusTone.neutral,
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
        color: AppColors.card,
        borderRadius: BorderRadius.circular(AppRadius.xl),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppRadius.xl),
          child: Container(
            padding: const EdgeInsets.all(AppSpace.lg),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(AppRadius.xl),
              border: Border.all(color: AppColors.border),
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
                        ),
                      ),
                      const SizedBox(height: AppSpace.xxs),
                      Text(
                        '${transfer.sendAmount.format()} → '
                        '${transfer.receiveAmount.format()}',
                        style: const TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: AppFontSize.f13,
                        ),
                      ),
                      const SizedBox(height: AppSpace.xs),
                      StatusChip(
                        label: _statusLabel(transfer.status),
                        tone: _statusTone(transfer.status),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: AppSpace.md),
                Text(
                  DateFormat('HH:mm').format(transfer.createdAt),
                  style: const TextStyle(
                    color: AppColors.textHint,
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
                color: AppColors.primary.withValues(alpha: 0.10),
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
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: AppSpace.sm),
            const Text(
              'Your transfers will show up here.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: AppColors.textSecondary,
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
