import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../shared/theme/app_theme.dart';
import '../../shared/ui/sendr_ui.dart';
import 'fee_comparison_widget.dart';
import 'fx_service.dart';

class AmountEntryScreen extends ConsumerStatefulWidget {
  const AmountEntryScreen({super.key});

  @override
  ConsumerState<AmountEntryScreen> createState() => _AmountEntryScreenState();
}

class _AmountEntryScreenState extends ConsumerState<AmountEntryScreen> {
  final TextEditingController _usdController = TextEditingController(
    text: '100',
  );
  final NumberFormat _ngnFormat = NumberFormat.currency(
    symbol: 'NGN ',
    decimalDigits: 0,
  );

  @override
  void dispose() {
    _usdController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final fxRateAsync = ref.watch(fxServiceProvider);
    final amountUsd = double.tryParse(_usdController.text) ?? 0;

    return Scaffold(
      appBar: AppBar(title: const Text('Send money')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const _SendHeader(),
              const SizedBox(height: 20),
              _AmountCard(
                controller: _usdController,
                onChanged: () => setState(() {}),
              ),
              const SizedBox(height: 14),
              fxRateAsync.when(
                data: (fx) {
                  final amountNgn = amountUsd * fx.rate;
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _RateCard(rate: fx.rate, timestamp: fx.timestamp),
                      const SizedBox(height: 14),
                      _RecipientAmountCard(
                        amount: _ngnFormat.format(amountNgn),
                      ),
                      const SizedBox(height: 14),
                      FeeComparisonWidget(amount: amountUsd),
                    ],
                  );
                },
                loading: () => const _LoadingRatesCard(),
                error: (err, stack) => _ErrorRatesCard(message: err.toString()),
              ),
              const SizedBox(height: 22),
              ElevatedButton.icon(
                onPressed: amountUsd > 0
                    ? () => context.push('/select-recipient', extra: amountUsd)
                    : null,
                icon: const Icon(Icons.arrow_forward_rounded),
                label: const Text('Choose recipient'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SendHeader extends StatelessWidget {
  const _SendHeader();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Live rate, clear fee, fast payout.',
          style: Theme.of(context).textTheme.bodyLarge?.copyWith(
            color: AppTheme.textSecondary,
          ),
        ),
        const SizedBox(height: 14),
        SendrPill(
          label: 'Best route today: USD to NGN',
          backgroundColor: AppTheme.primarySoft ?? AppTheme.kMint,
          textColor: AppTheme.primaryColor,
          icon: Icons.auto_graph_rounded,
        ),
      ],
    );
  }
}

class _AmountCard extends StatelessWidget {
  final TextEditingController controller;
  final VoidCallback onChanged;

  const _AmountCard({required this.controller, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppTheme.primaryColor, AppTheme.primaryLight],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(28),
      ),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'You send',
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.75),
                fontSize: 13,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 9,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: const Text(
                    'USD',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextField(
                    controller: controller,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    onChanged: (_) => onChanged(),
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 34,
                      fontWeight: FontWeight.w800,
                    ),
                    decoration: InputDecoration(
                      prefixText: '\$ ',
                      prefixStyle: TextStyle(
                        color: Colors.white.withValues(alpha: 0.64),
                        fontSize: 34,
                        fontWeight: FontWeight.w700,
                      ),
                      filled: false,
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                      contentPadding: EdgeInsets.zero,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Text(
              'Transfer estimate updates as you type.',
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.68),
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RateCard extends StatelessWidget {
  final double rate;
  final DateTime timestamp;

  const _RateCard({required this.rate, required this.timestamp});

  @override
  Widget build(BuildContext context) {
    return SendrSurfaceCard(
      padding: const EdgeInsets.all(18),
      child: Padding(
        padding: EdgeInsets.zero,
        child: Row(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: AppTheme.primarySoft,
                borderRadius: BorderRadius.circular(14),
              ),
              child: const Icon(
                Icons.currency_exchange_rounded,
                color: AppTheme.primaryColor,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '1 USD = ${rate.toStringAsFixed(2)} NGN',
                    style: const TextStyle(
                      color: AppTheme.textPrimary,
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Updated ${DateFormat.Hm().format(timestamp)}',
                    style: const TextStyle(
                      color: AppTheme.textSecondary,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RecipientAmountCard extends StatelessWidget {
  final String amount;

  const _RecipientAmountCard({required this.amount});

  @override
  Widget build(BuildContext context) {
    return SendrSurfaceCard(
      color: AppTheme.primarySoft,
      padding: const EdgeInsets.all(18),
      child: Padding(
        padding: EdgeInsets.zero,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Recipient gets',
              style: TextStyle(
                color: AppTheme.textSecondary,
                fontSize: 13,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              amount,
              style: const TextStyle(
                color: AppTheme.primaryColor,
                fontSize: 28,
                fontWeight: FontWeight.w900,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LoadingRatesCard extends StatelessWidget {
  const _LoadingRatesCard();

  @override
  Widget build(BuildContext context) {
    return const SendrSurfaceCard(
      padding: EdgeInsets.all(18),
      child: Padding(
        padding: EdgeInsets.zero,
        child: Row(
          children: [
            SizedBox(
              width: 22,
              height: 22,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
            SizedBox(width: 14),
            Text('Loading live rate...'),
          ],
        ),
      ),
    );
  }
}

class _ErrorRatesCard extends StatelessWidget {
  final String message;

  const _ErrorRatesCard({required this.message});

  @override
  Widget build(BuildContext context) {
    return SendrSurfaceCard(
      color: AppTheme.errorColor.withValues(alpha: 0.08),
      padding: const EdgeInsets.all(16),
      child: Padding(
        padding: EdgeInsets.zero,
        child: Text(
          'Could not load rates: $message',
          style: const TextStyle(
            color: AppTheme.errorColor,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}
