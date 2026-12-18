import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../core/theme/tokens.dart';
import '../../shared/widgets/app_widgets.dart';
import 'fx_service.dart';
import '../auth/auth_service.dart';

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

    // Explicit in-flow gate: unverified users must not reach the amount
    // step. The router also restricts pending users, but this check lives
    // inside the flow so it can't be bypassed by deep links or future
    // routes.
    final kycStatus = ref.watch(authServiceProvider).kycStatus;
    if (kycStatus != KycStatus.approved) {
      return AppScaffold(
        title: 'Send',
        scrollable: true,
        body: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: AppSpace.xxl),
            const Icon(
              Icons.verified_user_outlined,
              size: 64,
              color: AppColors.textHint,
            ),
            const SizedBox(height: AppSpace.xl),
            Text(
              'Verify your identity to send money',
              style: Theme.of(context).textTheme.titleLarge,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppSpace.md),
            Text(
              kycStatus == KycStatus.pending
                  ? "We're still checking your details. This usually doesn't take long."
                  : 'Complete a quick ID check to unlock transfers.',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: AppColors.textHint,
                  ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppSpace.xxl),
            AppButton(
              label: kycStatus == KycStatus.pending
                  ? 'Check status'
                  : 'Verify now',
              onPressed: () => context.go('/kyc-status'),
            ),
          ],
        ),
      );
    }

    return AppScaffold(
      title: 'Send',
      titleStyle: const TextStyle(
        color: AppColors.textPrimary,
        fontSize: AppFontSize.f18,
        fontWeight: FontWeight.w800,
      ),
      scrollable: true,
      body: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const _HeaderSection(),
              const SizedBox(height: AppSpace.xxl),
              _AmountCard(
                controller: _usdController,
                onChanged: () => setState(() {}),
              ),
              const SizedBox(height: AppSpace.xl),
              _QuickAmountButtons(
                controller: _usdController,
                onChanged: () => setState(() {}),
              ),
              const SizedBox(height: AppSpace.xxl),
              fxRateAsync.when(
                data: (fx) {
                  final amountNgn = amountUsd * fx.rate;
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _RateInfoCard(rate: fx.rate),
                      const SizedBox(height: AppSpace.lg),
                      _RecipientAmountCard(
                        amount: _ngnFormat.format(amountNgn),
                      ),
                      const SizedBox(height: AppSpace.xxl),
                      AppButton(
                        onPressed: amountUsd > 0
                            ? () => context.push('/select-recipient', extra: amountUsd)
                            : null,
                        label: 'Continue',
                        height: 56,
                      ),
                    ],
                  );
                },
                loading: () => const _LoadingRatesCard(),
                error: (err, stack) => _ErrorRatesCard(message: err.toString()),
              ),
            ],
          ),
    );
  }
}

class _HeaderSection extends StatelessWidget {
  const _HeaderSection();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Text(
              'Send money instantly',
              style: TextStyle(
                color: AppColors.textPrimary,
                fontSize: AppFontSize.f28,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(width: AppSpace.sm),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: AppSpace.ten, vertical: AppSpace.xs),
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(AppRadius.xs),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    '🇳🇬',
                    style: TextStyle(fontSize: AppFontSize.f14),
                  ),
                  const SizedBox(width: AppSpace.xs),
                  const Text(
                    'NGN',
                    style: TextStyle(
                      color: AppColors.primary,
                      fontSize: AppFontSize.f12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpace.sm),
        const Text(
          'Best rates, fast transfers to Nigeria',
          style: TextStyle(
            color: AppColors.textSecondary,
            fontSize: AppFontSize.f15,
            fontWeight: FontWeight.w500,
            height: 1.4,
          ),
        ),
      ],
    );
  }
}

class _QuickAmountButtons extends StatelessWidget {
  final TextEditingController controller;
  final VoidCallback onChanged;

  const _QuickAmountButtons({
    required this.controller,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final amounts = ['50', '100', '200', '500'];
    
    return Row(
      children: amounts.map((amount) {
        return Expanded(
          child: Padding(
            padding: EdgeInsets.only(right: amount != amounts.last ? AppSpace.md : 0),
            child: _AmountButton(
              label: '\$$amount',
              onTap: () {
                controller.text = amount;
                onChanged();
              },
            ),
          ),
        );
      }).toList(),
    );
  }
}

class _AmountButton extends StatelessWidget {
  final String label;
  final VoidCallback onTap;

  const _AmountButton({
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 48,
        decoration: BoxDecoration(
          color: AppColors.textOnDark,
          borderRadius: BorderRadius.circular(AppRadius.md),
          border: Border.all(color: AppColors.border),
          boxShadow: [
            BoxShadow(
              color: AppColors.primary.withValues(alpha: 0.04),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Center(
          child: Text(
            label,
            style: const TextStyle(
              color: AppColors.textPrimary,
              fontSize: AppFontSize.f15,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ),
    );
  }
}

class _RateInfoCard extends StatelessWidget {
  final double rate;

  const _RateInfoCard({required this.rate});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpace.lg),
      decoration: BoxDecoration(
        color: AppColors.primary.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: AppColors.primary.withValues(alpha: 0.2)),
      ),
      child: Row(
        children: [
          Container(
            width: AppSpace.huge,
            height: AppSpace.huge,
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(AppRadius.sm),
            ),
            child: const Icon(
              Icons.trending_up_rounded,
              color: AppColors.primary,
              size: 20,
            ),
          ),
          const SizedBox(width: AppSpace.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Live exchange rate',
                  style: TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: AppFontSize.f12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: AppSpace.xxs),
                Text(
                  '1 USD = ${rate.toStringAsFixed(2)} NGN',
                  style: const TextStyle(
                    color: AppColors.primary,
                    fontSize: AppFontSize.f16,
                    fontWeight: FontWeight.w800,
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

class _AmountCard extends StatelessWidget {
  final TextEditingController controller;
  final VoidCallback onChanged;

  const _AmountCard({required this.controller, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppColors.primary, AppColors.primaryDark],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(AppRadius.hero),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.22),
            blurRadius: 30,
            offset: const Offset(0, 18),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpace.xxxl),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'You send',
              style: TextStyle(
                color: AppColors.textOnDarkMuted,
                fontSize: AppFontSize.f14,
                fontWeight: FontWeight.w600,
                letterSpacing: 0.5,
              ),
            ),
            const SizedBox(height: AppSpace.lg),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  '\$',
                  style: TextStyle(
                    color: AppColors.textOnDarkMuted,
                    fontSize: AppFontSize.f48,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(width: AppSpace.sm),
                Expanded(
                  child: TextField(
                    controller: controller,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    onChanged: (_) => onChanged(),
                    style: const TextStyle(
                      color: AppColors.textOnDark,
                      fontSize: AppFontSize.f48,
                      fontWeight: FontWeight.w800,
                      height: 1,
                    ),
                    decoration: const InputDecoration(
                      filled: false,
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                      contentPadding: EdgeInsets.zero,
                      hintText: '0',
                      hintStyle: TextStyle(
                        color: AppColors.textOnDarkFaint,
                        fontSize: AppFontSize.f48,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
              ],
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
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpace.xxl),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(
          color: AppColors.border,
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.05),
            blurRadius: 22,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Text(
                'Recipient receives',
                style: TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: AppFontSize.f14,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(width: AppSpace.sm),
              const Text(
                '🇳🇬',
                style: TextStyle(fontSize: AppFontSize.f14),
              ),
            ],
          ),
          const SizedBox(height: AppSpace.md),
          Text(
            amount,
            style: const TextStyle(
              color: AppColors.textPrimary,
              fontSize: AppFontSize.f32,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}

class _LoadingRatesCard extends StatelessWidget {
  const _LoadingRatesCard();

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: CircularProgressIndicator(
        strokeWidth: 2.5,
        valueColor: AlwaysStoppedAnimation<Color>(AppColors.primary),
      ),
    );
  }
}

class _ErrorRatesCard extends StatelessWidget {
  final String message;

  const _ErrorRatesCard({required this.message});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpace.xl),
      decoration: BoxDecoration(
        color: AppColors.error.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(AppRadius.xl),
        border: Border.all(color: AppColors.error.withValues(alpha: 0.2)),
      ),
      child: Text(
        'Could not load rates',
        style: const TextStyle(
          color: AppColors.error,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}


