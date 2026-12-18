import 'dart:async';

import 'package:flutter/material.dart';
import '../../core/theme/tokens.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../shared/widgets/app_widgets.dart';
import 'package:intl/intl.dart';
import '../history/history_service.dart';
import '../history/transaction.dart';
import '../recipients/recipient.dart';

class PaymentMethodScreen extends StatefulWidget {
  final Recipient recipient;
  final double amountUsd;

  const PaymentMethodScreen({
    super.key,
    required this.recipient,
    required this.amountUsd,
  });

  @override
  State<PaymentMethodScreen> createState() => _PaymentMethodScreenState();
}

class _PaymentMethodScreenState extends State<PaymentMethodScreen> {
  String _selectedMethod = 'Bank transfer';

  @override
  Widget build(BuildContext context) {
    final methods = [
      (
        'Bank transfer',
        'Usually arrives in minutes',
        Icons.account_balance_rounded,
      ),
      ('Debit card', 'Fast and convenient', Icons.credit_card_rounded),
      (
        'Open banking',
        'Connect your bank securely',
        Icons.lock_outline_rounded,
      ),
    ];
    return AppScaffold(
      title: 'Payment method',
      padding: EdgeInsets.zero,
      body: ListView(
          padding: const EdgeInsets.all(AppSpace.xxl),
          children: [
            const Text(
              'How would you like to pay?',
              style: TextStyle(fontSize: AppFontSize.f24, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: AppSpace.sm),
            Text(
              'Sending to ${widget.recipient.name}',
              style: const TextStyle(color: AppColors.textSecondary),
            ),
            const SizedBox(height: AppSpace.xxl),
            for (final method in methods) ...[
              _MethodTile(
                title: method.$1,
                subtitle: method.$2,
                icon: method.$3,
                selected: _selectedMethod == method.$1,
                onTap: () => setState(() => _selectedMethod = method.$1),
              ),
              const SizedBox(height: AppSpace.md),
            ],
            AppButton(
              label: 'Manage saved payment methods',
              icon: Icons.add_rounded,
              variant: AppButtonVariant.outline,
              onPressed: () => context.push('/funding'),
            ),
            const SizedBox(height: AppSpace.xxl),
            AppButton(
              label: 'Continue to review',
              onPressed: () => context.push(
                '/confirm?amount=${widget.amountUsd}&method=${Uri.encodeComponent(_selectedMethod)}',
                extra: widget.recipient,
              ),
            ),
          ],
        ),
    );
  }
}

class _MethodTile extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  const _MethodTile({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) => Material(
    color: AppColors.card,
    borderRadius: BorderRadius.circular(AppRadius.xl),
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.xl),
      child: Container(
        padding: const EdgeInsets.all(AppSpace.eighteen),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(AppRadius.xl),
          border: Border.all(
            color: selected ? AppColors.primary : AppColors.border,
            width: selected ? 2 : 1,
          ),
        ),
        child: Row(
          children: [
            Icon(icon, color: AppColors.primary),
            const SizedBox(width: AppSpace.fourteen),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: AppSpace.xs),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: AppFontSize.f13,
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              selected
                  ? Icons.radio_button_checked_rounded
                  : Icons.radio_button_off_rounded,
              color: selected ? AppColors.primary : AppColors.textSecondary,
            ),
          ],
        ),
      ),
    ),
  );
}

class TransferProcessingScreen extends ConsumerStatefulWidget {
  final Recipient recipient;
  final Transaction transaction;

  const TransferProcessingScreen({
    super.key,
    required this.recipient,
    required this.transaction,
  });

  @override
  ConsumerState<TransferProcessingScreen> createState() =>
      _TransferProcessingScreenState();
}

class _TransferProcessingScreenState
    extends ConsumerState<TransferProcessingScreen> {
  Timer? _timer;
  bool _completed = false;

  @override
  void initState() {
    super.initState();
    _timer = Timer(
      const Duration(seconds: 3),
      () => _complete(TransactionStatus.delivered),
    );
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _complete(TransactionStatus status) {
    if (_completed || !mounted) return;
    _completed = true;
    _timer?.cancel();
    final transaction = ref
        .read(historyServiceProvider.notifier)
        .updateTransferStatus(widget.transaction.id, status);
    if (status == TransactionStatus.failed) {
      context.pushReplacement('/transfer-failed', extra: transaction);
    } else {
      context.pushReplacement(
        '/transfer-success',
        extra: {'recipient': widget.recipient, 'transaction': transaction},
      );
    }
  }

  @override
  Widget build(BuildContext context) => AppScaffold(
    showAppBar: false,
    padding: EdgeInsets.zero,
    body: Center(
        child: Padding(
          padding: const EdgeInsets.all(AppSpace.twentyeight),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(
                width: 68,
                height: 68,
                child: CircularProgressIndicator(strokeWidth: 4),
              ),
              const SizedBox(height: AppSpace.twentyeight),
              const Text(
                'Sending your transfer',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: AppFontSize.f24, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: AppSpace.ten),
              Text(
                'We’re processing your payment to ${widget.recipient.name}. Please keep this screen open.',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: AppColors.textSecondary,
                  height: 1.45,
                ),
              ),
              const SizedBox(height: AppSpace.twentyeight),
              TextButton(
                onPressed: () => _complete(TransactionStatus.failed),
                child: const Text('Show demo failure state'),
              ),
            ],
          ),
        ),
    ),
  );
}

class TransferFailedScreen extends StatelessWidget {
  final Transaction transaction;

  const TransferFailedScreen({super.key, required this.transaction});

  @override
  Widget build(BuildContext context) => AppScaffold(
    title: 'Transfer failed',
    padding: const EdgeInsets.all(AppSpace.xxl),
    body: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.error_outline_rounded,
              size: 76,
              color: AppColors.error,
            ),
            const SizedBox(height: AppSpace.xl),
            const Text(
              'We couldn’t complete this transfer',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: AppFontSize.f24, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: AppSpace.ten),
            Text(
              'Your payment has not been sent. Reference ${transaction.id}. You can try again or contact support.',
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: AppColors.textSecondary,
                height: 1.5,
              ),
            ),
            const SizedBox(height: AppSpace.twentyeight),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: () => context.go('/send'),
                child: const Text('Try another transfer'),
              ),
            ),
            TextButton(
              onPressed: () => context.go('/history'),
              child: const Text('View transaction history'),
            ),
            TextButton(
              onPressed: () => context.push('/support'),
              child: const Text('Contact support'),
            ),
          ],
        ),
  );
}

class ReceiptScreen extends StatelessWidget {
  final Transaction transaction;

  const ReceiptScreen({super.key, required this.transaction});

  @override
  Widget build(BuildContext context) {
    final usd = NumberFormat.currency(
      symbol: '\$',
      decimalDigits: 2,
    ).format(transaction.amountUsd);
    final ngn = NumberFormat.currency(
      symbol: '₦',
      decimalDigits: 2,
    ).format(transaction.amountNgn);
    final date = DateFormat('MMM d, y • HH:mm').format(transaction.timestamp);
    final receipt =
        'SendR transfer receipt\nReference: ${transaction.id}\nRecipient: ${transaction.recipientName}\nSent: $usd\nReceived: $ngn\nStatus: ${transaction.status.name}\nDate: $date';
    return AppScaffold(
      title: 'Transfer receipt',
      padding: EdgeInsets.zero,
      body: ListView(
          padding: const EdgeInsets.all(AppSpace.xxl),
          children: [
            Container(
              padding: const EdgeInsets.all(AppSpace.xxl),
              decoration: BoxDecoration(
                color: AppColors.card,
                borderRadius: BorderRadius.circular(AppRadius.card),
                border: Border.all(color: AppColors.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(
                    Icons.receipt_long_rounded,
                    color: AppColors.primary,
                    size: 34,
                  ),
                  const SizedBox(height: AppSpace.xl),
                  const Text(
                    'Transfer receipt',
                    style: TextStyle(fontSize: AppFontSize.f21, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: AppSpace.xl),
                  _ReceiptRow('Reference', transaction.id),
                  _ReceiptRow('Recipient', transaction.recipientName),
                  _ReceiptRow('Amount sent', usd),
                  _ReceiptRow('Recipient received', ngn),
                  _ReceiptRow('Status', transaction.status.name.toUpperCase()),
                  _ReceiptRow('Date', date),
                ],
              ),
            ),
            const SizedBox(height: AppSpace.xl),
            AppButton(
              icon: Icons.copy_rounded,
              label: 'Copy receipt details',
              onPressed: () async {
                await Clipboard.setData(ClipboardData(text: receipt));
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Receipt details copied.')),
                  );
                }
              },
            ),
          ],
        ),
    );
  }
}

class _ReceiptRow extends StatelessWidget {
  final String label;
  final String value;

  const _ReceiptRow(this.label, this.value);

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: AppSpace.ten),
    child: Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: const TextStyle(color: AppColors.textSecondary),
          ),
        ),
        const SizedBox(width: AppSpace.md),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.right,
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
        ),
      ],
    ),
  );
}
