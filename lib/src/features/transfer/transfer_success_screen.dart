import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../shared/theme/app_theme.dart';
import '../history/transaction.dart';
import '../recipients/recipient.dart';

class TransferSuccessScreen extends StatelessWidget {
  final Recipient recipient;
  final Transaction transaction;

  const TransferSuccessScreen({
    super.key,
    required this.recipient,
    required this.transaction,
  });

  @override
  Widget build(BuildContext context) {
    final currencyFormat = NumberFormat.currency(symbol: '₦', decimalDigits: 2);
    final usdFormat = NumberFormat.currency(symbol: '\$', decimalDigits: 2);

    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      body: SafeArea(
        child: Stack(
          children: [
            Center(
              child: SingleChildScrollView(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 460),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(24, 56, 24, 32),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        // Success Animation
                        Container(
                          width: 100,
                          height: 100,
                          decoration: BoxDecoration(
                            color: AppTheme.successColor.withValues(
                              alpha: 0.15,
                            ),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.check_rounded,
                            color: AppTheme.successColor,
                            size: 56,
                          ),
                        ),
                        const SizedBox(height: 32),

                        // Success Message
                        const Text(
                          'Transfer Sent!',
                          style: TextStyle(
                            color: AppTheme.textPrimary,
                            fontSize: 28,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          transaction.status == TransactionStatus.delivered
                              ? 'Your transfer to ${recipient.name} has been delivered.'
                              : 'Your transfer to ${recipient.name} is being processed.',
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: AppTheme.textSecondary,
                            fontSize: 15,
                            fontWeight: FontWeight.w500,
                            height: 1.4,
                          ),
                        ),
                        const SizedBox(height: 40),

                        // Transfer Details Card
                        Container(
                          padding: const EdgeInsets.all(24),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(24),
                            border: Border.all(color: AppTheme.dividerColor),
                            boxShadow: [
                              BoxShadow(
                                color: AppTheme.primaryColor.withValues(
                                  alpha: 0.04,
                                ),
                                blurRadius: 16,
                                offset: const Offset(0, 8),
                              ),
                            ],
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _DetailRow(
                                label: 'Recipient',
                                value: recipient.name,
                              ),
                              const Divider(height: 24),
                              _DetailRow(
                                label: 'Amount sent',
                                value: usdFormat.format(transaction.amountUsd),
                              ),
                              const Divider(height: 24),
                              _DetailRow(
                                label: 'Recipient receives',
                                value: currencyFormat.format(
                                  transaction.amountNgn,
                                ),
                              ),
                              const Divider(height: 24),
                              _DetailRow(
                                label: 'Exchange rate',
                                value:
                                    '1 USD = ${transaction.rate.toStringAsFixed(2)} NGN',
                              ),
                              const Divider(height: 24),
                              _DetailRow(
                                label: 'Transaction ID',
                                value: transaction.id,
                              ),
                              const Divider(height: 24),
                              _DetailRow(
                                label: 'Status',
                                value: transaction.status.name.toUpperCase(),
                                valueColor:
                                    transaction.status ==
                                        TransactionStatus.delivered
                                    ? AppTheme.successColor
                                    : AppTheme.primaryColor,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 32),

                        // Action Buttons
                        _ActionButton(
                          icon: Icons.receipt_long_rounded,
                          label: 'View receipt',
                          onPressed: () =>
                              context.push('/receipt', extra: transaction),
                        ),
                        const SizedBox(height: 16),
                        _ActionButton(
                          icon: Icons.track_changes_rounded,
                          label: 'Track transfer',
                          onPressed: () => context.push(
                            '/transfer-detail',
                            extra: transaction,
                          ),
                        ),
                        const SizedBox(height: 16),
                        _ActionButton(
                          icon: Icons.replay_rounded,
                          label: 'Send another',
                          onPressed: () => context.go('/send'),
                        ),
                        const SizedBox(height: 24),

                        // Home Button
                        Material(
                          color: AppTheme.primaryColor,
                          borderRadius: BorderRadius.circular(20),
                          child: InkWell(
                            onTap: () => context.go('/'),
                            borderRadius: BorderRadius.circular(20),
                            child: Container(
                              height: 56,
                              alignment: Alignment.center,
                              child: const Text(
                                'Back to Home',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 17,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            Positioned(
              top: 4,
              left: 12,
              child: Material(
                color: Colors.transparent,
                shape: const CircleBorder(),
                child: InkWell(
                  onTap: () => context.go('/'),
                  customBorder: const CircleBorder(),
                  child: const Padding(
                    padding: EdgeInsets.all(10),
                    child: Icon(
                      Icons.close_rounded,
                      color: AppTheme.textPrimary,
                      size: 24,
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

class _DetailRow extends StatelessWidget {
  final String label;
  final String value;
  final Color? valueColor;

  const _DetailRow({required this.label, required this.value, this.valueColor});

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
              fontSize: 15,
              fontWeight: FontWeight.w800,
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

  const _ActionButton({
    required this.icon,
    required this.label,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          height: 56,
          padding: const EdgeInsets.symmetric(horizontal: 20),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppTheme.dividerColor),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: AppTheme.primaryColor, size: 20),
              const SizedBox(width: 12),
              Text(
                label,
                style: const TextStyle(
                  color: AppTheme.textPrimary,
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
