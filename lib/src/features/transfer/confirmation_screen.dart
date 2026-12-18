import 'package:flutter/material.dart';
import '../../core/theme/tokens.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../history/history_service.dart';
import '../history/transaction.dart';
import '../recipients/recipient.dart';
import 'fx_service.dart';
import '../../shared/widgets/app_widgets.dart';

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

    return AppScaffold(
      title: 'Confirm Transfer',
      titleStyle: const TextStyle(
        color: AppColors.textPrimary,
        fontSize: AppFontSize.f20,
        fontWeight: FontWeight.w900,
      ),
      padding: EdgeInsets.zero,
      body: fxRateAsync.when(
          data: (fx) {
            final amountNgn = amountUsd * fx.rate;
            const fee = 5.99; // Flat fee for MVP
            final totalDeduction = amountUsd + fee;
            final recipientGets = amountNgn;

            return SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(AppSpace.xl, AppSpace.sm, AppSpace.xl, AppSpace.xxxl),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Summary Card
                  Container(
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
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpace.xl,
                        vertical: AppSpace.xxl,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Container(
                            width: 72,
                            height: 72,
                            decoration: BoxDecoration(
                              color: AppColors.primary.withValues(alpha: 0.08),
                              shape: BoxShape.circle,
                            ),
                            child: Center(
                              child: Text(
                                recipient.name[0].toUpperCase(),
                                style: const TextStyle(
                                  color: AppColors.primary,
                                  fontSize: AppFontSize.f28,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: AppSpace.lg),
                          Text(
                            recipient.name,
                            style: const TextStyle(
                              color: AppColors.textPrimary,
                              fontSize: AppFontSize.f20,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                          const SizedBox(height: AppSpace.six),
                          Text(
                            '${recipient.bankName} • ${recipient.accountNumber}',
                            style: const TextStyle(
                              fontSize: AppFontSize.f13,
                              color: AppColors.textSecondary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpace.twentyeight),

                  // Amount Details Header
                  const Text(
                    'Transfer Details',
                    style: TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: AppFontSize.f18,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: AppSpace.lg),

                  // Details rows card
                  Container(
                    padding: const EdgeInsets.all(AppSpace.xl),
                    decoration: BoxDecoration(
                      color: AppColors.card,
                      borderRadius: BorderRadius.circular(AppRadius.xl),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Column(
                      children: [
                        _buildDetailRow(
                          'You send',
                          usdFormat.format(amountUsd),
                          isBold: true,
                        ),
                        const Divider(height: AppSpace.xxl),
                        _buildDetailRow(
                          'Exchange rate',
                          '1 USD = ${fx.rate.toStringAsFixed(2)} NGN',
                          color: AppColors.textSecondary,
                        ),
                        const Divider(height: AppSpace.xxl),
                        _buildDetailRow(
                          'Fee',
                          usdFormat.format(fee),
                          color: AppColors.textSecondary,
                        ),
                        const Divider(height: AppSpace.xxl),
                        _buildDetailRow(
                          'Payment method',
                          paymentMethod,
                          color: AppColors.textSecondary,
                        ),
                        const Divider(height: AppSpace.xxl),
                        _buildDetailRow(
                          'Total to pay',
                          usdFormat.format(totalDeduction),
                          isBold: true,
                          color: AppColors.primary,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpace.xl),

                  // Recipient Gets Card
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(AppSpace.xl),
                    decoration: BoxDecoration(
                      color: AppColors.card,
                      borderRadius: BorderRadius.circular(AppRadius.xl),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Recipient receives',
                          style: TextStyle(
                            fontSize: AppFontSize.f13,
                            color: AppColors.textSecondary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: AppSpace.sm),
                        Text(
                          currencyFormat.format(recipientGets),
                          style: const TextStyle(
                            fontSize: AppFontSize.f28,
                            fontWeight: FontWeight.w900,
                            color: AppColors.success,
                          ),
                        ),
                        const SizedBox(height: AppSpace.six),
                        const Text(
                          'Estimated delivery: 2-5 minutes',
                          style: TextStyle(
                            fontSize: AppFontSize.f12,
                            color: AppColors.textSecondary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpace.xl),
                  _buildMetaItem(
                    Icons.lock_clock_outlined,
                    'Rate will be locked when you submit this transfer.',
                  ),
                  const SizedBox(height: AppSpace.ten),
                  _buildMetaItem(
                    Icons.shield_outlined,
                    'Protected by Sendr security checks before payout.',
                  ),
                  const SizedBox(height: AppSpace.xxxl),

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
              valueColor: AlwaysStoppedAnimation<Color>(AppColors.primary),
            ),
          ),
          error: (err, stack) => Center(
            child: Padding(
              padding: const EdgeInsets.all(AppSpace.xxl),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(
                    Icons.error_outline_rounded,
                    size: 48,
                    color: AppColors.error,
                  ),
                  const SizedBox(height: AppSpace.lg),
                  Text(
                    'Error loading rates: $err',
                    style: const TextStyle(
                      color: AppColors.textPrimary,
                      fontWeight: FontWeight.w700,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: AppSpace.xxl),
                  _SubmitButton(
                    onPressed: () => context.pop(),
                    label: 'Go Back',
                  ),
                ],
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
            fontSize: AppFontSize.f14,
            fontWeight: isBold ? FontWeight.w800 : FontWeight.w600,
            color: color ?? AppColors.textPrimary,
          ),
        ),
        Text(
          value,
          style: TextStyle(
            fontSize: AppFontSize.f16,
            fontWeight: isBold ? FontWeight.w900 : FontWeight.w700,
            color: color ?? AppColors.textPrimary,
          ),
        ),
      ],
    );
  }

  Widget _buildMetaItem(IconData icon, String label) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: AppColors.textSecondary, size: 18),
        const SizedBox(width: AppSpace.ten),
        Expanded(
          child: Text(
            label,
            style: const TextStyle(
              fontSize: AppFontSize.f13,
              color: AppColors.textSecondary,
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
      color: AppColors.primary,
      borderRadius: BorderRadius.circular(AppRadius.xl),
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(AppRadius.xl),
        child: Container(
          height: 56,
          alignment: Alignment.center,
          child: Text(
            label,
            style: const TextStyle(
              color: AppColors.textOnDark,
              fontSize: AppFontSize.f17,
              fontWeight: FontWeight.w800,
              height: 1,
            ),
          ),
        ),
      ),
    );
  }
}
