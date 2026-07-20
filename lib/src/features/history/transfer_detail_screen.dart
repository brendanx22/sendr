import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../shared/theme/app_theme.dart';
import 'transaction.dart';

class TransferDetailScreen extends StatelessWidget {
  final Transaction transaction;

  const TransferDetailScreen({
    super.key,
    required this.transaction,
  });

  @override
  Widget build(BuildContext context) {
    final currencyFormat = NumberFormat.currency(symbol: '₦', decimalDigits: 2);
    final usdFormat = NumberFormat.currency(symbol: '\$', decimalDigits: 2);
    final fee = 5.99;

    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: AppBar(
        backgroundColor: AppTheme.backgroundColor,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back_rounded,
            color: AppTheme.textPrimary,
            size: 28,
          ),
          onPressed: () => context.pop(),
        ),
        title: const Text(
          'Transfer Details',
          style: TextStyle(
            color: AppTheme.textPrimary,
            fontSize: 20,
            fontWeight: FontWeight.w900,
          ),
        ),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(
              Icons.share_rounded,
              color: AppTheme.primaryColor,
            ),
            onPressed: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Share receipt...')),
              );
            },
          ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Status Card
              _StatusCard(transaction: transaction),
              const SizedBox(height: 24),

              // Recipient Info
              _RecipientInfoCard(
                recipientName: transaction.recipientName,
                bankName: 'Access Bank',
                accountNumber: '**** 4521',
              ),
              const SizedBox(height: 24),

              // Transfer Details
              const Text(
                'Transfer Details',
                style: TextStyle(
                  color: AppTheme.textPrimary,
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: AppTheme.dividerColor),
                ),
                child: Column(
                  children: [
                    _DetailRow(
                      label: 'Amount sent',
                      value: usdFormat.format(transaction.amountUsd),
                    ),
                    const Divider(height: 24),
                    _DetailRow(
                      label: 'Exchange rate',
                      value: '1 USD = ${transaction.rate.toStringAsFixed(2)} NGN',
                    ),
                    const Divider(height: 24),
                    _DetailRow(
                      label: 'Fee',
                      value: usdFormat.format(fee),
                    ),
                    const Divider(height: 24),
                    _DetailRow(
                      label: 'Total charged',
                      value: usdFormat.format(transaction.amountUsd + fee),
                      isBold: true,
                    ),
                    const Divider(height: 24),
                    _DetailRow(
                      label: 'Recipient received',
                      value: currencyFormat.format(transaction.amountNgn),
                      isBold: true,
                      valueColor: AppTheme.successColor,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              // Timeline
              const Text(
                'Status Timeline',
                style: TextStyle(
                  color: AppTheme.textPrimary,
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 16),
              _TimelineCard(transaction: transaction),
              const SizedBox(height: 24),

              // Additional Info
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: AppTheme.dividerColor),
                ),
                child: Column(
                  children: [
                    _DetailRow(
                      label: 'Transaction ID',
                      value: transaction.id,
                    ),
                    const Divider(height: 24),
                    _DetailRow(
                      label: 'Date & Time',
                      value: DateFormat('MMM d, y • HH:mm').format(transaction.timestamp),
                    ),
                    const Divider(height: 24),
                    _DetailRow(
                      label: 'Funding source',
                      value: 'MasterCard **** 9918',
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 32),

              // Action Buttons
              _ActionButton(
                icon: Icons.replay_rounded,
                label: 'Send Again',
                onPressed: () {
                  context.push('/send');
                },
              ),
              const SizedBox(height: 12),
              _ActionButton(
                icon: Icons.download_rounded,
                label: 'Download Receipt',
                onPressed: () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Downloading receipt...')),
                  );
                },
              ),
              const SizedBox(height: 12),
              _ActionButton(
                icon: Icons.support_agent_rounded,
                label: 'Contact Support',
                onPressed: () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Opening support...')),
                  );
                },
                isSecondary: true,
              ),
            ],
          ),
        ),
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
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: statusColor.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: statusColor.withValues(alpha: 0.3),
        ),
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
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  statusLabel,
                  style: TextStyle(
                    color: statusColor,
                    fontSize: 20,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  _statusDescription(transaction.status),
                  style: TextStyle(
                    color: AppTheme.textSecondary,
                    fontSize: 13,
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
        return AppTheme.successColor;
      case TransactionStatus.processing:
        return AppTheme.primaryColor;
      case TransactionStatus.failed:
        return AppTheme.errorColor;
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
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppTheme.dividerColor),
      ),
      child: Row(
        children: [
          Container(
            width: 50,
            height: 50,
            decoration: BoxDecoration(
              color: AppTheme.primaryColor.withValues(alpha: 0.10),
              shape: BoxShape.circle,
            ),
            child: Center(
              child: Text(
                recipientName[0].toUpperCase(),
                style: const TextStyle(
                  color: AppTheme.primaryColor,
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  recipientName,
                  style: const TextStyle(
                    color: AppTheme.textPrimary,
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '$bankName • $accountNumber',
                  style: const TextStyle(
                    color: AppTheme.textSecondary,
                    fontSize: 13,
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
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppTheme.dividerColor),
      ),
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
            time: DateFormat('HH:mm').format(transaction.timestamp.add(const Duration(minutes: 2))),
            isCompleted: transaction.status != TransactionStatus.failed,
            isLast: transaction.status == TransactionStatus.processing,
          ),
          _TimelineStep(
            title: transaction.status == TransactionStatus.delivered ? 'Delivered' : 'Failed',
            time: transaction.status == TransactionStatus.delivered
                ? DateFormat('HH:mm').format(transaction.timestamp.add(const Duration(minutes: 5)))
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
              width: 24,
              height: 24,
              decoration: BoxDecoration(
                color: isError
                    ? AppTheme.errorColor
                    : isCompleted
                        ? AppTheme.successColor
                        : AppTheme.dividerColor,
                shape: BoxShape.circle,
              ),
              child: isCompleted && !isError
                  ? const Icon(
                      Icons.check_rounded,
                      color: Colors.white,
                      size: 14,
                    )
                  : null,
            ),
            if (!isLast)
              Container(
                width: 2,
                height: 32,
                color: isCompleted ? AppTheme.successColor : AppTheme.dividerColor,
              ),
          ],
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.only(bottom: 32),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    color: isError
                        ? AppTheme.errorColor
                        : isCompleted
                            ? AppTheme.textPrimary
                            : AppTheme.textSecondary,
                    fontSize: 15,
                    fontWeight: isCompleted ? FontWeight.w700 : FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  time,
                  style: const TextStyle(
                    color: AppTheme.textSecondary,
                    fontSize: 12,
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
              color: AppTheme.textSecondary,
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        const SizedBox(width: 18),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.right,
            style: TextStyle(
              color: valueColor ?? AppTheme.textPrimary,
              fontSize: isBold ? 16 : 15,
              fontWeight: isBold ? FontWeight.w900 : FontWeight.w700,
            ),
          ),
        ),
      ],
    );
  }
}

class _ActionButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onPressed;
  final bool isSecondary;

  const _ActionButton({
    required this.icon,
    required this.label,
    required this.onPressed,
    this.isSecondary = false,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: isSecondary ? Colors.white : AppTheme.primaryColor,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          height: 56,
          padding: const EdgeInsets.symmetric(horizontal: 20),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: isSecondary ? Border.all(color: AppTheme.dividerColor) : null,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                color: isSecondary ? AppTheme.primaryColor : Colors.white,
                size: 20,
              ),
              const SizedBox(width: 12),
              Text(
                label,
                style: TextStyle(
                  color: isSecondary ? AppTheme.primaryColor : Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
