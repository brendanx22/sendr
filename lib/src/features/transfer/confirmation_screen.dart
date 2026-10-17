import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../history/history_service.dart';
import '../history/transaction.dart';
import '../recipients/recipient.dart';
import '../../shared/theme/app_theme.dart';
import 'fx_service.dart';

class ConfirmationScreen extends ConsumerWidget {
  final Recipient recipient;
  final double amountUsd;
  final String paymentMethod;

  const ConfirmationScreen({
    super.key,
    required this.recipient,
    required this.amountUsd,
    this.paymentMethod = 'Bank transfer',
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final fxRateAsync = ref.watch(fxServiceProvider);
    final currencyFormat = NumberFormat.currency(symbol: '₦', decimalDigits: 2);
    final usdFormat = NumberFormat.currency(symbol: '\$', decimalDigits: 2);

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
          'Confirm Transfer',
          style: TextStyle(
            color: AppTheme.textPrimary,
            fontSize: 20,
            fontWeight: FontWeight.w900,
          ),
        ),
        centerTitle: true,
      ),
      body: SafeArea(
        child: fxRateAsync.when(
          data: (fx) {
            final amountNgn = amountUsd * fx.rate;
            const fee = 5.99; // Flat fee for MVP
            final totalDeduction = amountUsd + fee;
            final recipientGets = amountNgn;

            return SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Summary Card
                  Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(color: AppTheme.dividerColor),
                      boxShadow: [
                        BoxShadow(
                          color: AppTheme.primaryColor.withValues(alpha: 0.04),
                          blurRadius: 16,
                          offset: const Offset(0, 8),
                        ),
                      ],
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 20.0,
                        vertical: 24.0,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Container(
                            width: 72,
                            height: 72,
                            decoration: BoxDecoration(
                              color: AppTheme.kTeal.withValues(alpha: 0.08),
                              shape: BoxShape.circle,
                            ),
                            child: Center(
                              child: Text(
                                recipient.name[0].toUpperCase(),
                                style: const TextStyle(
                                  color: AppTheme.kTeal,
                                  fontSize: 28,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 16),
                          Text(
                            recipient.name,
                            style: const TextStyle(
                              color: AppTheme.textPrimary,
                              fontSize: 20,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            '${recipient.bankName} • ${recipient.accountNumber}',
                            style: const TextStyle(
                              fontSize: 13,
                              color: AppTheme.textSecondary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 28),

                  // Amount Details Header
                  const Text(
                    'Transfer Details',
                    style: TextStyle(
                      color: AppTheme.textPrimary,
                      fontSize: 18,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Details rows card
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: AppTheme.dividerColor),
                    ),
                    child: Column(
                      children: [
                        _buildDetailRow(
                          'You send',
                          usdFormat.format(amountUsd),
                          isBold: true,
                        ),
                        const Divider(height: 24),
                        _buildDetailRow(
                          'Exchange rate',
                          '1 USD = ${fx.rate.toStringAsFixed(2)} NGN',
                          color: AppTheme.textSecondary,
                        ),
                        const Divider(height: 24),
                        _buildDetailRow(
                          'Fee',
                          usdFormat.format(fee),
                          color: AppTheme.textSecondary,
                        ),
                        const Divider(height: 24),
                        _buildDetailRow(
                          'Payment method',
                          paymentMethod,
                          color: AppTheme.textSecondary,
                        ),
                        const Divider(height: 24),
                        _buildDetailRow(
                          'Total to pay',
                          usdFormat.format(totalDeduction),
                          isBold: true,
                          color: AppTheme.primaryColor,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),

                  // Recipient Gets Card
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: AppTheme.dividerColor),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Recipient receives',
                          style: TextStyle(
                            fontSize: 13,
                            color: AppTheme.textSecondary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          currencyFormat.format(recipientGets),
                          style: const TextStyle(
                            fontSize: 28,
                            fontWeight: FontWeight.w900,
                            color: AppTheme.successColor,
                          ),
                        ),
                        const SizedBox(height: 6),
                        const Text(
                          'Estimated delivery: 2-5 minutes',
                          style: TextStyle(
                            fontSize: 12,
                            color: AppTheme.textSecondary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  _buildMetaItem(
                    Icons.lock_clock_outlined,
                    'Rate will be locked when you submit this transfer.',
                  ),
                  const SizedBox(height: 10),
                  _buildMetaItem(
                    Icons.shield_outlined,
                    'Protected by Sendr security checks before payout.',
                  ),
                  const SizedBox(height: 32),

                  // Confirm Button
                  _SubmitButton(
                    onPressed: () {
                      final transaction = Transaction(
                        id: 'TX-${DateTime.now().millisecondsSinceEpoch.toString().substring(5)}',
                        recipientName: recipient.name,
                        amountUsd: amountUsd,
                        amountNgn: amountNgn,
                        rate: fx.rate,
                        timestamp: DateTime.now(),
                        status: TransactionStatus.processing,
                        direction: TransactionDirection.withdrawal,
                      );
                      ref
                          .read(historyServiceProvider.notifier)
                          .addTransfer(transaction);
                      context.pushReplacement(
                        '/transfer-processing',
                        extra: {
                          'recipient': recipient,
                          'transaction': transaction,
                        },
                      );
                    },
                    label: 'Confirm & Send',
                  ),
                ],
              ),
            );
          },
          loading: () => const Center(
            child: CircularProgressIndicator(
              valueColor: AlwaysStoppedAnimation<Color>(AppTheme.kTeal),
            ),
          ),
          error: (err, stack) => Center(
            child: Padding(
              padding: const EdgeInsets.all(24.0),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(
                    Icons.error_outline_rounded,
                    size: 48,
                    color: AppTheme.errorColor,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Error loading rates: $err',
                    style: const TextStyle(
                      color: AppTheme.textPrimary,
                      fontWeight: FontWeight.w700,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 24),
                  _SubmitButton(
                    onPressed: () => context.pop(),
                    label: 'Go Back',
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildDetailRow(
    String label,
    String value, {
    bool isBold = false,
    Color? color,
  }) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 14,
            fontWeight: isBold ? FontWeight.w800 : FontWeight.w600,
            color: color ?? AppTheme.textPrimary,
          ),
        ),
        Text(
          value,
          style: TextStyle(
            fontSize: 16,
            fontWeight: isBold ? FontWeight.w900 : FontWeight.w700,
            color: color ?? AppTheme.textPrimary,
          ),
        ),
      ],
    );
  }

  Widget _buildMetaItem(IconData icon, String label) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: AppTheme.textSecondary, size: 18),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            label,
            style: const TextStyle(
              fontSize: 13,
              color: AppTheme.textSecondary,
              fontWeight: FontWeight.w600,
              height: 1.35,
            ),
          ),
        ),
      ],
    );
  }
}

class _SubmitButton extends StatelessWidget {
  final VoidCallback onPressed;
  final String label;

  const _SubmitButton({required this.onPressed, required this.label});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppTheme.primaryColor,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          height: 56,
          alignment: Alignment.center,
          child: Text(
            label,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 17,
              fontWeight: FontWeight.w800,
              height: 1,
            ),
          ),
        ),
      ),
    );
  }
}
