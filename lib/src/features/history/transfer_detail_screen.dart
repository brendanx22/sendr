import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../core/theme/tokens.dart';
import '../../shared/widgets/app_widgets.dart';
import 'transaction.dart';

class TransferDetailScreen extends StatelessWidget {
  final Transaction transaction;

  const TransferDetailScreen({super.key, required this.transaction});

  @override
  Widget build(BuildContext context) {
    final currencyFormat = NumberFormat.currency(symbol: '₦', decimalDigits: 2);
    final usdFormat = NumberFormat.currency(symbol: '\$', decimalDigits: 2);
    final fee = 5.99;

    return AppScaffold(
      title: 'Transfer Details',
      titleStyle: const TextStyle(
        color: AppColors.textPrimary,
        fontSize: AppFontSize.f20,
        fontWeight: FontWeight.w900,
      ),
      scrollable: true,
      padding: const EdgeInsets.fromLTRB(AppSpace.xxl, AppSpace.sm, AppSpace.xxl, AppSpace.xxxl),
      actions: [
        IconButton(
          icon: const Icon(Icons.share_rounded, color: AppColors.primary),
          onPressed: () {
            context.push('/receipt', extra: transaction);
          },
        ),
      ],
      body: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Status Card
              _StatusCard(transaction: transaction),
              const SizedBox(height: AppSpace.xxl),

              // Recipient Info
              _RecipientInfoCard(
                recipientName: transaction.recipientName,
                bankName: 'Access Bank',
                accountNumber: '**** 4521',
              ),
              const SizedBox(height: AppSpace.xxl),

              // Transfer Details
              const Text(
                'Transfer Details',
                style: TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: AppFontSize.f18,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: AppSpace.lg),
              AppCard(
                child: Column(
                  children: [
                    _DetailRow(
                      label: 'Amount sent',
                      value: usdFormat.format(transaction.amountUsd),
                    ),
                    const Divider(height: AppSpace.xxl),
                    _DetailRow(
                      label: 'Exchange rate',
                      value:
                          '1 USD = ${transaction.rate.toStringAsFixed(2)} NGN',
                    ),
                    const Divider(height: AppSpace.xxl),
                    _DetailRow(label: 'Fee', value: usdFormat.format(fee)),
                    const Divider(height: AppSpace.xxl),
                    _DetailRow(
                      label: 'Total charged',
                      value: usdFormat.format(transaction.amountUsd + fee),
                      isBold: true,
                    ),
                    const Divider(height: AppSpace.xxl),
                    _DetailRow(
                      label: 'Recipient received',
                      value: currencyFormat.format(transaction.amountNgn),
                      isBold: true,
                      valueColor: AppColors.success,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpace.xxl),

              // Timeline
              const Text(
                'Status Timeline',
                style: TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: AppFontSize.f18,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: AppSpace.lg),
              _TimelineCard(transaction: transaction),
              const SizedBox(height: AppSpace.xxl),

              // Additional Info
              AppCard(
                child: Column(
                  children: [
                    _DetailRow(label: 'Transaction ID', value: transaction.id),
                    const Divider(height: AppSpace.xxl),
                    _DetailRow(
                      label: 'Date & Time',
                      value: DateFormat(
                        'MMM d, y • HH:mm',
                      ).format(transaction.timestamp),
                    ),
                    const Divider(height: AppSpace.xxl),
                    _DetailRow(
                      label: 'Funding source',
                      value: 'MasterCard **** 9918',
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpace.xxxl),

              // Action Buttons
              AppButton(
                icon: Icons.replay_rounded,
                label: 'Send Again',
                height: 56,
                onPressed: () {
                  context.push('/send');
                },
              ),
              const SizedBox(height: AppSpace.md),
              AppButton(
                icon: Icons.download_rounded,
                label: 'View Receipt',
                height: 56,
                onPressed: () => context.push('/receipt', extra: transaction),
              ),
              const SizedBox(height: AppSpace.md),
              AppButton(
                icon: Icons.support_agent_rounded,
                label: 'Contact Support',
                variant: AppButtonVariant.outline,
                height: 56,
                onPressed: () => context.push('/support'),
              ),
            ],
          ),
    );
  }
}

class _StatusCard extends StatelessWidget {
  final Transaction transaction;

  const _StatusCard({required this.transaction});

  @override
  Widget build(BuildContext context) {
    final statusColor = _statusColor(transaction.status);
    final statusLabel = _statusLabel(transaction.status);

    return Container(
      padding: const EdgeInsets.all(AppSpace.xxl),
      decoration: BoxDecoration(
        color: statusColor.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: statusColor.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: statusColor.withValues(alpha: 0.2),
              shape: BoxShape.circle,
            ),
            child: Icon(
              _statusIcon(transaction.status),
              color: statusColor,
              size: 28,
            ),
          ),
          const SizedBox(width: AppSpace.lg),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  statusLabel,
                  style: TextStyle(
                    color: statusColor,
                    fontSize: AppFontSize.f20,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: AppSpace.xs),
                Text(
                  _statusDescription(transaction.status),
                  style: TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: AppFontSize.f13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  IconData _statusIcon(TransactionStatus status) {
    switch (status) {
      case TransactionStatus.delivered:
        return Icons.check_circle_rounded;
      case TransactionStatus.processing:
        return Icons.pending_rounded;
      case TransactionStatus.failed:
        return Icons.cancel_rounded;
    }
  }

  Color _statusColor(TransactionStatus status) {
    switch (status) {
      case TransactionStatus.delivered:
        return AppColors.success;
      case TransactionStatus.processing:
        return AppColors.primary;
      case TransactionStatus.failed:
        return AppColors.error;
    }
  }

  String _statusLabel(TransactionStatus status) {
    switch (status) {
      case TransactionStatus.delivered:
        return 'Delivered';
      case TransactionStatus.processing:
        return 'Processing';
      case TransactionStatus.failed:
        return 'Failed';
    }
  }

  String _statusDescription(TransactionStatus status) {
    switch (status) {
      case TransactionStatus.delivered:
        return 'Transfer completed successfully';
      case TransactionStatus.processing:
        return 'Transfer is being processed';
      case TransactionStatus.failed:
        return 'Transfer could not be completed';
    }
  }
}

class _RecipientInfoCard extends StatelessWidget {
  final String recipientName;
  final String bankName;
  final String accountNumber;

  const _RecipientInfoCard({
    required this.recipientName,
    required this.bankName,
    required this.accountNumber,
  });

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Row(
        children: [
          Container(
            width: 50,
            height: 50,
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.10),
              shape: BoxShape.circle,
            ),
            child: Center(
              child: Text(
                recipientName[0].toUpperCase(),
                style: const TextStyle(
                  color: AppColors.primary,
                  fontSize: AppFontSize.f20,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ),
          const SizedBox(width: AppSpace.lg),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  recipientName,
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: AppFontSize.f16,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: AppSpace.xs),
                Text(
                  '$bankName • $accountNumber',
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: AppFontSize.f13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _TimelineCard extends StatelessWidget {
  final Transaction transaction;

  const _TimelineCard({required this.transaction});

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Column(
        children: [
          _TimelineStep(
            title: 'Transfer Initiated',
            time: DateFormat('HH:mm').format(transaction.timestamp),
            isCompleted: true,
            isLast: false,
          ),
          _TimelineStep(
            title: 'Processing',
            time: DateFormat(
              'HH:mm',
            ).format(transaction.timestamp.add(const Duration(minutes: 2))),
            isCompleted: transaction.status != TransactionStatus.failed,
            isLast: transaction.status == TransactionStatus.processing,
          ),
          _TimelineStep(
            title: transaction.status == TransactionStatus.delivered
                ? 'Delivered'
                : 'Failed',
            time: transaction.status == TransactionStatus.delivered
                ? DateFormat('HH:mm').format(
                    transaction.timestamp.add(const Duration(minutes: 5)),
                  )
                : 'N/A',
            isCompleted: transaction.status == TransactionStatus.delivered,
            isLast: true,
            isError: transaction.status == TransactionStatus.failed,
          ),
        ],
      ),
    );
  }
}

class _TimelineStep extends StatelessWidget {
  final String title;
  final String time;
  final bool isCompleted;
  final bool isLast;
  final bool isError;

  const _TimelineStep({
    required this.title,
    required this.time,
    required this.isCompleted,
    required this.isLast,
    this.isError = false,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Column(
          children: [
            Container(
              width: AppSpace.xxl,
              height: AppSpace.xxl,
              decoration: BoxDecoration(
                color: isError
                    ? AppColors.error
                    : isCompleted
                    ? AppColors.success
                    : AppColors.border,
                shape: BoxShape.circle,
              ),
              child: isCompleted && !isError
                  ? const Icon(
                      Icons.check_rounded,
                      color: AppColors.textOnDark,
                      size: 14,
                    )
                  : null,
            ),
            if (!isLast)
              Container(
                width: AppSpace.xxs,
                height: AppSpace.xxxl,
                color: isCompleted
                    ? AppColors.success
                    : AppColors.border,
              ),
          ],
        ),
        const SizedBox(width: AppSpace.lg),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.only(bottom: AppSpace.xxxl),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    color: isError
                        ? AppColors.error
                        : isCompleted
                        ? AppColors.textPrimary
                        : AppColors.textSecondary,
                    fontSize: AppFontSize.f15,
                    fontWeight: isCompleted ? FontWeight.w700 : FontWeight.w600,
                  ),
                ),
                const SizedBox(height: AppSpace.xs),
                Text(
                  time,
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: AppFontSize.f12,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _DetailRow extends StatelessWidget {
  final String label;
  final String value;
  final bool isBold;
  final Color? valueColor;

  const _DetailRow({
    required this.label,
    required this.value,
    this.isBold = false,
    this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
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
        const SizedBox(width: AppSpace.eighteen),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.right,
            style: TextStyle(
              color: valueColor ?? AppColors.textPrimary,
              fontSize: isBold ? 16 : 15,
              fontWeight: isBold ? FontWeight.w900 : FontWeight.w700,
            ),
          ),
        ),
      ],
    );
  }
}


