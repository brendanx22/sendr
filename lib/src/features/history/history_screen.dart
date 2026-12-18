import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../core/theme/tokens.dart';
import '../transfer/data/transfer_models.dart';
import '../transfer/data/transfer_service.dart';

/// Transfer history backed by [TransferService] — survives restarts via
/// the mock's persistence layer. Styled with neon dark theme.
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
      backgroundColor: AppColors.neonBackground,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            // Header
            Padding(
              padding: const EdgeInsets.fromLTRB(AppSpace.xxl, AppSpace.xl, AppSpace.xxl, AppSpace.md),
              child: Row(
                children: [
                  GestureDetector(
                    onTap: () => context.go('/'),
                    child: const Icon(Icons.chevron_left_rounded, color: AppColors.neonTextPrimary, size: 28),
                  ),
                  const SizedBox(width: AppSpace.lg),
                  const Text(
                    'History',
                    style: TextStyle(
                      color: AppColors.neonTextPrimary,
                      fontSize: AppFontSize.f22,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ],
              ),
            ),
            // Content
            Expanded(
              child: _loading
                  ? const Center(child: CircularProgressIndicator(color: AppColors.neonAccent))
                  : transfers.isEmpty
                      ? const _EmptyHistory()
                      : RefreshIndicator(
                          onRefresh: _load,
                          color: AppColors.neonAccent,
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
                                      color: AppColors.neonTextMuted,
                                      fontSize: AppFontSize.f12,
                                      fontWeight: FontWeight.w700,
                                      letterSpacing: 1,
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
            ),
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
    final isDelivered = transfer.status == TransferStatus.paidOut;
    final isFailed = transfer.status == TransferStatus.failed ||
        transfer.status == TransferStatus.cancelled;
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpace.md),
      child: Material(
        color: AppColors.neonCard,
        borderRadius: BorderRadius.circular(AppRadius.xl),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppRadius.xl),
          child: Container(
            padding: const EdgeInsets.all(AppSpace.lg),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(AppRadius.xl),
              border: Border.all(color: AppColors.neonBorder),
            ),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: AppColors.neonCardLight,
                    shape: BoxShape.circle,
                  ),
                  child: Center(
                    child: Text(
                      transfer.recipientName[0],
                      style: const TextStyle(
                        color: AppColors.neonTextPrimary,
                        fontSize: AppFontSize.f16,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: AppSpace.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        transfer.recipientName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: AppColors.neonTextPrimary,
                          fontWeight: FontWeight.w800,
                          fontSize: AppFontSize.f15,
                        ),
                      ),
                      const SizedBox(height: AppSpace.xxs),
                      Text(
                        '${transfer.sendAmount.format()} → '
                        '${transfer.receiveAmount.format()}',
                        style: const TextStyle(
                          color: AppColors.neonTextMuted,
                          fontSize: AppFontSize.f12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: AppSpace.md),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      DateFormat('HH:mm').format(transfer.createdAt),
                      style: const TextStyle(
                        color: AppColors.neonTextMuted,
                        fontSize: AppFontSize.f12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: AppSpace.xxs),
                    Text(
                      _statusLabel(transfer.status),
                      style: TextStyle(
                        color: isDelivered
                            ? AppColors.neonAccent
                            : isFailed
                                ? AppColors.neonError
                                : AppColors.neonTextSecondary,
                        fontSize: AppFontSize.f12,
                        fontWeight: FontWeight.w700,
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
        padding: const EdgeInsets.all(AppSpace.xxl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                color: AppColors.neonAccentDim,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.receipt_long_rounded,
                color: AppColors.neonAccent,
                size: 34,
              ),
            ),
            const SizedBox(height: AppSpace.lg),
            const Text(
              'No transfers yet',
              style: TextStyle(
                color: AppColors.neonTextPrimary,
                fontSize: AppFontSize.f20,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: AppSpace.sm),
            const Text(
              'Your transfers will show up here.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: AppColors.neonTextSecondary,
                fontSize: AppFontSize.f14,
              ),
            ),
            const SizedBox(height: AppSpace.xxl),
            Material(
              color: AppColors.neonAccent,
              borderRadius: BorderRadius.circular(AppRadius.xl),
              child: InkWell(
                onTap: () => context.go('/send'),
                borderRadius: BorderRadius.circular(AppRadius.xl),
                child: Container(
                  height: 48,
                  padding: const EdgeInsets.symmetric(horizontal: AppSpace.xxl),
                  alignment: Alignment.center,
                  child: const Text(
                    'Send money',
                    style: TextStyle(
                      color: AppColors.neonBackground,
                      fontSize: AppFontSize.f15,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
