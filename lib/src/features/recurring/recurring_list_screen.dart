import 'package:flutter/material.dart';
import '../../core/theme/tokens.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:go_router/go_router.dart';
import 'recurring_service.dart';
import 'recurring_transfer.dart';
import '../../shared/widgets/app_widgets.dart';

class RecurringListScreen extends ConsumerWidget {
  const RecurringListScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final transfers = ref.watch(recurringServiceProvider);

    return AppScaffold(
      title: 'Recurring Transfers',
      titleStyle: const TextStyle(
        color: AppColors.textPrimary,
        fontSize: AppFontSize.f20,
        fontWeight: FontWeight.w900,
      ),
      padding: EdgeInsets.zero,
      actions: [
        IconButton(
          icon: const Icon(Icons.info_outline_rounded, color: AppColors.primary),
          onPressed: () {
            _showInfoDialog(context);
          },
        ),
      ],
      body: transfers.isEmpty
          ? _buildEmptyState(context)
          : _buildTransferList(transfers, ref, context),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          context.push('/setup-recurring');
        },
        backgroundColor: AppColors.primary,
        foregroundColor: AppColors.textOnDark,
        elevation: 4,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.lg)),
        icon: const Icon(Icons.add_rounded),
        label: const Text(
          'New Recurring',
          style: TextStyle(fontWeight: FontWeight.w800, fontSize: AppFontSize.f15),
        ),
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpace.xxxl),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 100,
              height: 100,
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.08),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.autorenew_rounded,
                size: 48,
                color: AppColors.primary,
              ),
            ),
            const SizedBox(height: AppSpace.xxl),
            const Text(
              'No Recurring Transfers',
              style: TextStyle(
                color: AppColors.textPrimary,
                fontSize: AppFontSize.f20,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: AppSpace.sm),
            const Text(
              'Set up automatic transfers to send money regularly.',
              style: TextStyle(
                color: AppColors.textSecondary,
                fontSize: AppFontSize.f14,
                fontWeight: FontWeight.w500,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppSpace.twentyeight),
            SizedBox(
              width: 220,
              child: ElevatedButton.icon(
                onPressed: () => context.push('/setup-recurring'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: AppColors.textOnDark,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppRadius.xl),
                  ),
                  minimumSize: const Size.fromHeight(50),
                ),
                icon: const Icon(Icons.add_rounded, size: 20),
                label: const Text(
                  'Set Up Recurring',
                  style: TextStyle(fontWeight: FontWeight.w800, fontSize: AppFontSize.f15),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTransferList(
    List<RecurringTransfer> transfers,
    WidgetRef ref,
    BuildContext context,
  ) {
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(AppSpace.xl, AppSpace.sm, AppSpace.xl, AppSpace.fabClearance),
      itemCount: transfers.length,
      itemBuilder: (context, index) {
        final t = transfers[index];
        return _buildTransferCard(t, ref, context);
      },
    );
  }

  Widget _buildTransferCard(
    RecurringTransfer transfer,
    WidgetRef ref,
    BuildContext context,
  ) {
    return Container(
      margin: const EdgeInsets.only(bottom: AppSpace.lg),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(AppRadius.xl),
        border: Border.all(color: AppColors.border),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.04),
            blurRadius: 16,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpace.eighteen),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.08),
                    shape: BoxShape.circle,
                  ),
                  child: Center(
                    child: Text(
                      transfer.recipient.name[0].toUpperCase(),
                      style: const TextStyle(
                        color: AppColors.primary,
                        fontSize: AppFontSize.f18,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: AppSpace.fourteen),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        transfer.recipient.name,
                        style: const TextStyle(
                          color: AppColors.textPrimary,
                          fontWeight: FontWeight.w800,
                          fontSize: AppFontSize.f16,
                        ),
                      ),
                      const SizedBox(height: AppSpace.xs),
                      Text(
                        transfer.recipient.bankName,
                        style: const TextStyle(
                          fontSize: AppFontSize.f12,
                          color: AppColors.textSecondary,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
                Switch(
                  value: transfer.isActive,
                  activeThumbColor: AppColors.primary,
                  activeTrackColor: AppColors.primary.withValues(alpha: 0.2),
                  inactiveThumbColor: AppColors.textHint,
                  inactiveTrackColor: AppColors.border,
                  onChanged: (value) {
                    ref
                        .read(recurringServiceProvider.notifier)
                        .toggleStatus(transfer.id);
                  },
                ),
              ],
            ),
            const Divider(height: AppSpace.twentyeight),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _buildInfoItem(
                  Icons.attach_money_rounded,
                  'Amount',
                  '\$${transfer.amount.toStringAsFixed(2)}',
                ),
                _buildInfoItem(
                  Icons.calendar_today_outlined,
                  'Frequency',
                  transfer.frequency.name.toUpperCase(),
                ),
                _buildInfoItem(
                  Icons.event_outlined,
                  'Start Date',
                  DateFormat.MMMd().format(transfer.startDate),
                ),
              ],
            ),
            const SizedBox(height: AppSpace.md),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton.icon(
                  onPressed: () {
                    // Edit recurring transfer
                  },
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.primary,
                  ),
                  icon: const Icon(Icons.edit_outlined, size: 18),
                  label: const Text(
                    'Edit',
                    style: TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
                const SizedBox(width: AppSpace.sm),
                TextButton.icon(
                  onPressed: () {
                    _showDeleteDialog(transfer, ref, context);
                  },
                  icon: const Icon(Icons.delete_outline_rounded, size: 18),
                  label: const Text(
                    'Delete',
                    style: TextStyle(fontWeight: FontWeight.w800),
                  ),
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.error,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoItem(IconData icon, String label, String value) {
    return Column(
      children: [
        Icon(icon, size: 20, color: AppColors.textSecondary),
        const SizedBox(height: AppSpace.five),
        Text(
          label,
          style: const TextStyle(
            fontSize: AppFontSize.f10,
            color: AppColors.textSecondary,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          value,
          style: const TextStyle(
            color: AppColors.textPrimary,
            fontWeight: FontWeight.w800,
            fontSize: AppFontSize.f13,
          ),
        ),
      ],
    );
  }

  void _showInfoDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.card,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.xl)),
        title: const Text(
          'Recurring Transfers',
          style: TextStyle(
            color: AppColors.textPrimary,
            fontWeight: FontWeight.w900,
          ),
        ),
        content: const Text(
          'With recurring transfers, Sendr will automatically send money to your selected recipient at the scheduled intervals.\n\nYou can pause, edit, or cancel these transfers at any time.',
          style: TextStyle(color: AppColors.textSecondary, height: 1.4),
        ),
        actions: [
          TextButton(
            onPressed: () => context.pop(),
            style: TextButton.styleFrom(foregroundColor: AppColors.primary),
            child: const Text(
              'Got it',
              style: TextStyle(fontWeight: FontWeight.w800),
            ),
          ),
        ],
      ),
    );
  }

  void _showDeleteDialog(
    RecurringTransfer transfer,
    WidgetRef ref,
    BuildContext context,
  ) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.card,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.xl)),
        title: const Text(
          'Delete Recurring Transfer',
          style: TextStyle(
            color: AppColors.textPrimary,
            fontWeight: FontWeight.w900,
          ),
        ),
        content: Text(
          'Are you sure you want to stop sending \$${transfer.amount.toStringAsFixed(2)} to ${transfer.recipient.name}?',
          style: const TextStyle(color: AppColors.textSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => context.pop(),
            style: TextButton.styleFrom(
              foregroundColor: AppColors.textSecondary,
            ),
            child: const Text(
              'Cancel',
              style: TextStyle(fontWeight: FontWeight.w800),
            ),
          ),
          TextButton(
            onPressed: () {
              ref
                  .read(recurringServiceProvider.notifier)
                  .deleteTransfer(transfer.id);
              context.pop();
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Recurring transfer deleted')),
              );
            },
            style: TextButton.styleFrom(foregroundColor: AppColors.error),
            child: const Text(
              'Delete',
              style: TextStyle(fontWeight: FontWeight.w800),
            ),
          ),
        ],
      ),
    );
  }
}
