import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../shared/theme/app_theme.dart';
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
    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: AppBar(
        title: const Text('Payment method'),
        backgroundColor: AppTheme.backgroundColor,
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            const Text(
              'How would you like to pay?',
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 8),
            Text(
              'Sending to ${widget.recipient.name}',
              style: const TextStyle(color: AppTheme.textSecondary),
            ),
            const SizedBox(height: 24),
            for (final method in methods) ...[
              _MethodTile(
                title: method.$1,
                subtitle: method.$2,
                icon: method.$3,
                selected: _selectedMethod == method.$1,
                onTap: () => setState(() => _selectedMethod = method.$1),
              ),
              const SizedBox(height: 12),
            ],
            OutlinedButton.icon(
              onPressed: () => context.push('/funding'),
              icon: const Icon(Icons.add_rounded),
              label: const Text('Manage saved payment methods'),
            ),
            const SizedBox(height: 24),
            FilledButton(
              onPressed: () => context.push(
                '/confirm?amount=${widget.amountUsd}&method=${Uri.encodeComponent(_selectedMethod)}',
                extra: widget.recipient,
              ),
              style: FilledButton.styleFrom(
                backgroundColor: AppTheme.primaryColor,
                padding: const EdgeInsets.symmetric(vertical: 16),
              ),
              child: const Text('Continue to review'),
            ),
          ],
        ),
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
    color: Colors.white,
    borderRadius: BorderRadius.circular(18),
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: selected ? AppTheme.primaryColor : AppTheme.dividerColor,
            width: selected ? 2 : 1,
          ),
        ),
        child: Row(
          children: [
            Icon(icon, color: AppTheme.primaryColor),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      color: AppTheme.textSecondary,
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              selected
                  ? Icons.radio_button_checked_rounded
                  : Icons.radio_button_off_rounded,
              color: selected ? AppTheme.primaryColor : AppTheme.textSecondary,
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
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: AppTheme.backgroundColor,
    body: SafeArea(
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(
                width: 68,
                height: 68,
                child: CircularProgressIndicator(strokeWidth: 4),
              ),
              const SizedBox(height: 28),
              const Text(
                'Sending your transfer',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 10),
              Text(
                'We’re processing your payment to ${widget.recipient.name}. Please keep this screen open.',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: AppTheme.textSecondary,
                  height: 1.45,
                ),
              ),
              const SizedBox(height: 28),
              TextButton(
                onPressed: () => _complete(TransactionStatus.failed),
                child: const Text('Show demo failure state'),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

class TransferFailedScreen extends StatelessWidget {
  final Transaction transaction;

  const TransferFailedScreen({super.key, required this.transaction});

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: AppTheme.backgroundColor,
    body: SafeArea(
      child: Stack(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 24, 24, 24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Text(
                  'Transfer failed',
                  style: TextStyle(
                    color: AppTheme.errorColor,
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 12),
                const Icon(
                  Icons.error_outline_rounded,
                  size: 76,
                  color: AppTheme.errorColor,
                ),
                const SizedBox(height: 20),
                const Text(
                  'We couldn’t complete this transfer',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 10),
                Text(
                  'Your payment has not been sent. Reference ${transaction.id}. You can try again or contact support.',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: AppTheme.textSecondary,
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: 28),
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
    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: AppBar(
        title: const Text('Transfer receipt'),
        backgroundColor: AppTheme.backgroundColor,
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: AppTheme.dividerColor),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(
                    Icons.receipt_long_rounded,
                    color: AppTheme.primaryColor,
                    size: 34,
                  ),
                  const SizedBox(height: 20),
                  const Text(
                    'Transfer receipt',
                    style: TextStyle(fontSize: 21, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 20),
                  _ReceiptRow('Reference', transaction.id),
                  _ReceiptRow('Recipient', transaction.recipientName),
                  _ReceiptRow('Amount sent', usd),
                  _ReceiptRow('Recipient received', ngn),
                  _ReceiptRow('Status', transaction.status.name.toUpperCase()),
                  _ReceiptRow('Date', date),
                ],
              ),
            ),
            const SizedBox(height: 20),
            FilledButton.icon(
              onPressed: () async {
                await Clipboard.setData(ClipboardData(text: receipt));
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Receipt details copied.')),
                  );
                }
              },
              icon: const Icon(Icons.copy_rounded),
              label: const Text('Copy receipt details'),
            ),
          ],
        ),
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
    padding: const EdgeInsets.symmetric(vertical: 10),
    child: Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: const TextStyle(color: AppTheme.textSecondary),
          ),
        ),
        const SizedBox(width: 12),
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
