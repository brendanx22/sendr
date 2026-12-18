import 'package:flutter/material.dart';
import '../../core/theme/tokens.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../history/transaction.dart';
import '../recipients/recipient.dart';
import '../../shared/widgets/app_widgets.dart';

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

    return AppScaffold(
      showAppBar: false,
      padding: EdgeInsets.zero,
      body: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 460),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(AppSpace.xxl, AppSpace.huge, AppSpace.xxl, AppSpace.xxxl),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  // Success Animation
                  Container(
                    width: 100,
                    height: 100,
                    decoration: BoxDecoration(
                      color: AppColors.success.withValues(alpha: 0.15),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.check_rounded,
                      color: AppColors.success,
                      size: 56,
                    ),
                  ),
                  const SizedBox(height: AppSpace.xxxl),

                  // Success Message
                  const Text(
                    'Transfer Sent!',
                    style: TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: AppFontSize.f28,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: AppSpace.md),
                  Text(
                    transaction.status == TransactionStatus.delivered
                        ? 'Your transfer to ${recipient.name} has been delivered.'
                        : 'Your transfer to ${recipient.name} is being processed.',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: AppFontSize.f15,
                      fontWeight: FontWeight.w500,
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: AppSpace.huge),

                  // Transfer Details Card
                  Container(
                    padding: const EdgeInsets.all(AppSpace.xxl),
                    decoration: BoxDecoration(
                      color: AppColors.card,
                      borderRadius: BorderRadius.circular(AppRadius.card),
                      border: Border.all(color: AppColors.border),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.primary.withValues(alpha: 0.04),
                          blurRadius: 16,
                          offset: const Offset(0, 8),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _DetailRow(label: 'Recipient', value: recipient.name),
                        const Divider(height: AppSpace.xxl),
                        _DetailRow(
                          label: 'Amount sent',
                          value: usdFormat.format(transaction.amountUsd),
                        ),
                        const Divider(height: AppSpace.xxl),
                        _DetailRow(
                          label: 'Recipient receives',
                          value: currencyFormat.format(transaction.amountNgn),
                        ),
                        const Divider(height: AppSpace.xxl),
                        _DetailRow(
                          label: 'Exchange rate',
                          value:
                              '1 USD = ${transaction.rate.toStringAsFixed(2)} NGN',
                        ),
                        const Divider(height: AppSpace.xxl),
                        _DetailRow(
                          label: 'Transaction ID',
                          value: transaction.id,
                        ),
                        const Divider(height: AppSpace.xxl),
                        _DetailRow(
                          label: 'Status',
                          value: transaction.status.name.toUpperCase(),
                          valueColor:
                              transaction.status == TransactionStatus.delivered
                              ? AppColors.success
                              : AppColors.primary,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpace.xxxl),

                  // Action Buttons
                  AppButton(
                    icon: Icons.receipt_long_rounded,
                    label: 'View receipt',
                    variant: AppButtonVariant.outline,
                    height: 56,
                    onPressed: () =>
                        context.push('/receipt', extra: transaction),
                  ),
                  const SizedBox(height: AppSpace.lg),
                  AppButton(
                    icon: Icons.track_changes_rounded,
                    label: 'Track transfer',
                    variant: AppButtonVariant.outline,
                    height: 56,
                    onPressed: () =>
                        context.push('/transfer-detail', extra: transaction),
                  ),
                  const SizedBox(height: AppSpace.lg),
                  AppButton(
                    icon: Icons.replay_rounded,
                    label: 'Send another',
                    variant: AppButtonVariant.outline,
                    height: 56,
                    onPressed: () => context.go('/send'),
                  ),
                  const SizedBox(height: AppSpace.xxl),

                  // Home Button
                  AppButton(
                    label: 'Back to Home',
                    height: 56,
                    onPressed: () => context.go('/'),
                  ),
                ],
              ),
            ),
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
              fontSize: AppFontSize.f15,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
      ],
    );
  }
}
