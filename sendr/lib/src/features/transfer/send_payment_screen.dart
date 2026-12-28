import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/config/corridor_config.dart';
import '../../core/l10n/strings.dart';
import '../../core/money/money.dart';
import '../../core/theme/tokens.dart';
import '../../shared/widgets/app_widgets.dart';
import '../funding/funding_service.dart';
import '../funding/funding_source.dart';
import '../wallet/wallet_balance_service.dart';
import 'data/transfer_models.dart';
import 'send_flow_controller.dart';

/// Payment-method step. Prioritizes the user's in-app SendR wallet balance
/// when sufficient (no top-up needed), and otherwise offers saved funding
/// sources or corridor card/bank options.
class SendPaymentScreen extends ConsumerWidget {
  const SendPaymentScreen({super.key});

  String _methodLabel(PaymentMethodType t) => switch (t) {
    PaymentMethodType.card => 'Card',
    PaymentMethodType.bankTransfer => 'Bank transfer',
  };

  String _methodNote(PaymentMethodType t, CorridorConfig corridor) =>
      switch (t) {
        PaymentMethodType.card => 'Pay directly with debit card',
        PaymentMethodType.bankTransfer =>
          'Usually ${corridor.deliveryEstimateCopy.toLowerCase()}',
      };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final corridor = ref.watch(corridorProvider);
    final flow = ref.watch(sendFlowControllerProvider);
    final funding = ref.watch(fundingServiceProvider);

    if (corridor == null || flow?.recipient == null || flow?.quote == null) {
      return const AppScaffold(
        title: AppStrings.sendPaymentTitle,
        body: Center(child: Text('Complete the earlier steps first.')),
      );
    }

    final quote = flow!.quote!;
    final walletBalance = ref.watch(
      currencyBalanceProvider(corridor.sendCurrency),
    );
    final hasEnoughBalance = walletBalance >= quote.totalToPay;
    final walletMethod = PaymentMethodRef(
      kind: PaymentMethodKind.wallet,
      id: 'sendr_wallet_${corridor.sendCurrency}',
      displayName: 'SendR ${corridor.sendCurrency} Balance',
    );
    final walletSelected =
        flow.paymentMethod?.kind == PaymentMethodKind.wallet ||
        (flow.paymentMethod == null && hasEnoughBalance);

    void select(PaymentMethodRef method) {
      ref.read(sendFlowControllerProvider.notifier).setPaymentMethod(method);
      context.push('/send/review');
    }

    return AppScaffold(
      title: AppStrings.sendPaymentTitle,
      scrollable: true,
      bottomNavigationBar: hasEnoughBalance && walletSelected
          ? SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpace.xxl,
                  AppSpace.sm,
                  AppSpace.xxl,
                  AppSpace.xl,
                ),
                child: AppButton(
                  label: 'Pay with SendR Balance',
                  icon: Icons.account_balance_wallet_rounded,
                  onPressed: () => select(walletMethod),
                ),
              ),
            )
          : null,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'How would you like to pay?',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: AppSpace.xs),
          Text(
            'Sending ${quote.totalToPay.format()}',
            style: const TextStyle(color: AppColors.textSecondary),
          ),
          const SizedBox(height: AppSpace.xxl),

          // Primary option: existing SendR wallet balance (no top-up needed)
          _WalletBalanceTile(
            currencyCode: corridor.sendCurrency,
            balance: walletBalance,
            totalToPay: quote.totalToPay,
            hasEnoughBalance: hasEnoughBalance,
            selected: walletSelected,
            onTap: hasEnoughBalance ? () => select(walletMethod) : null,
            onTopUp: () => context.push('/funding'),
          ),

          const SizedBox(height: AppSpace.lg),
          const Text(
            'Or pay another way',
            style: TextStyle(
              color: AppColors.textSecondary,
              fontSize: AppFontSize.f13,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: AppSpace.md),

          // Saved methods matching the corridor's allowed types.
          for (final source in funding)
            if (corridor.paymentMethods.any(
              (t) => t == PaymentMethodType.card
                  ? source.type == FundingSourceType.card
                  : source.type == FundingSourceType.bankAccount,
            ))
              _MethodTile(
                icon: source.type == FundingSourceType.card
                    ? Icons.credit_card_rounded
                    : Icons.account_balance_rounded,
                title: source.displayName,
                subtitle:
                    '${source.type == FundingSourceType.card ? 'Card' : 'Bank'} •••• ${source.lastFour ?? '••••'}',
                selected: flow.paymentMethod?.id == source.id,
                onTap: () => select(
                  PaymentMethodRef(
                    kind: source.type == FundingSourceType.card
                        ? PaymentMethodKind.card
                        : PaymentMethodKind.bankTransfer,
                    id: source.id,
                    displayName: source.displayName,
                    lastFour: source.lastFour,
                    brand: source.displayName,
                  ),
                ),
              ),

          // Corridor-allowed generic methods.
          for (final type in corridor.paymentMethods)
            _MethodTile(
              icon: type == PaymentMethodType.card
                  ? Icons.credit_card_rounded
                  : Icons.account_balance_rounded,
              title: _methodLabel(type),
              subtitle: _methodNote(type, corridor),
              selected: flow.paymentMethod?.id == 'new_${type.name}',
              onTap: () => select(
                PaymentMethodRef(
                  kind: type == PaymentMethodType.card
                      ? PaymentMethodKind.card
                      : PaymentMethodKind.bankTransfer,
                  id: 'new_${type.name}',
                  displayName: _methodLabel(type),
                ),
              ),
            ),

          const SizedBox(height: AppSpace.xl),
          Row(
            children: [
              if (corridor.paymentMethods.contains(PaymentMethodType.card))
                Expanded(
                  child: AppButton(
                    label: 'Add card',
                    icon: Icons.add_card_rounded,
                    variant: AppButtonVariant.outline,
                    onPressed: () async {
                      await context.push('/add-card');
                    },
                  ),
                ),
              if (corridor.paymentMethods.contains(PaymentMethodType.card) &&
                  corridor.paymentMethods.contains(
                    PaymentMethodType.bankTransfer,
                  ))
                const SizedBox(width: AppSpace.md),
              if (corridor.paymentMethods.contains(
                PaymentMethodType.bankTransfer,
              ))
                Expanded(
                  child: AppButton(
                    label: 'Add bank',
                    icon: Icons.add_rounded,
                    variant: AppButtonVariant.outline,
                    onPressed: () async {
                      await context.push('/add-bank');
                    },
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _WalletBalanceTile extends StatelessWidget {
  final String currencyCode;
  final Money balance;
  final Money totalToPay;
  final bool hasEnoughBalance;
  final bool selected;
  final VoidCallback? onTap;
  final VoidCallback onTopUp;

  const _WalletBalanceTile({
    required this.currencyCode,
    required this.balance,
    required this.totalToPay,
    required this.hasEnoughBalance,
    required this.selected,
    required this.onTap,
    required this.onTopUp,
  });

  @override
  Widget build(BuildContext context) {
    final shortfall = hasEnoughBalance
        ? null
        : (totalToPay - balance).formatSymbol();

    return Material(
      color: hasEnoughBalance ? AppColors.card : AppColors.surfaceSoft,
      borderRadius: BorderRadius.circular(AppRadius.xl),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.xl),
        child: Container(
          padding: const EdgeInsets.all(AppSpace.lg),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadius.xl),
            border: Border.all(
              color: selected && hasEnoughBalance
                  ? AppColors.primary
                  : AppColors.warmLine,
              width: selected && hasEnoughBalance ? 2 : 1,
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: hasEnoughBalance
                      ? AppColors.warmMid
                      : AppColors.warmLineSoft,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.account_balance_wallet_rounded,
                  color: hasEnoughBalance
                      ? AppColors.textOnDark
                      : AppColors.textMutedLight,
                  size: 21,
                ),
              ),
              const SizedBox(width: AppSpace.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            'SendR $currencyCode Balance',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: hasEnoughBalance
                                  ? AppColors.textPrimary
                                  : AppColors.textMutedLight,
                              fontWeight: FontWeight.w800,
                              fontSize: AppFontSize.f15,
                            ),
                          ),
                        ),
                        if (hasEnoughBalance) ...[
                          const SizedBox(width: AppSpace.sm),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppSpace.sm,
                              vertical: AppSpace.xxs,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.successSoft,
                              borderRadius: BorderRadius.circular(
                                AppRadius.pill,
                              ),
                              border: Border.all(
                                color: AppColors.successBorder,
                              ),
                            ),
                            child: const Text(
                              'No top-up needed',
                              style: TextStyle(
                                color: AppColors.success,
                                fontSize: AppFontSize.f10,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: AppSpace.xs),
                    Text(
                      hasEnoughBalance
                          ? '${balance.formatSymbol()} available • Instant'
                          : '${balance.formatSymbol()} available ($shortfall short)',
                      style: const TextStyle(
                        color: AppColors.textMutedLight,
                        fontSize: AppFontSize.f13,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpace.sm),
              if (hasEnoughBalance)
                Icon(
                  selected
                      ? Icons.radio_button_checked_rounded
                      : Icons.radio_button_off_rounded,
                  color: selected ? AppColors.primary : AppColors.textHint,
                )
              else
                TextButton(
                  onPressed: onTopUp,
                  child: const Text(
                    'Top up',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MethodTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final bool selected;
  final VoidCallback onTap;

  const _MethodTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpace.md),
      child: Material(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(AppRadius.xl),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppRadius.xl),
          child: Container(
            padding: const EdgeInsets.all(AppSpace.lg),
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
                const SizedBox(width: AppSpace.lg),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(fontWeight: FontWeight.w800),
                      ),
                      const SizedBox(height: AppSpace.xxs),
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
                  color: selected ? AppColors.primary : AppColors.textHint,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
