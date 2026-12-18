import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/config/corridor_config.dart';
import '../../core/l10n/strings.dart';
import '../../core/theme/tokens.dart';
import '../../shared/widgets/app_widgets.dart';
import '../funding/funding_service.dart';
import '../funding/funding_source.dart';
import 'data/transfer_models.dart';
import 'send_flow_controller.dart';

/// Payment-method step. Methods come from the corridor config; saved
/// funding sources come from [fundingServiceProvider].
class SendPaymentScreen extends ConsumerWidget {
  const SendPaymentScreen({super.key});

  String _methodLabel(PaymentMethodType t) => switch (t) {
        PaymentMethodType.card => 'Card',
        PaymentMethodType.bankTransfer => 'Bank transfer',
      };

  String _methodNote(PaymentMethodType t, CorridorConfig corridor) =>
      switch (t) {
        PaymentMethodType.card => 'Fastest option',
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

    void select(PaymentMethodRef method) {
      ref.read(sendFlowControllerProvider.notifier).setPaymentMethod(method);
      context.push('/send/review');
    }

    return AppScaffold(
      title: AppStrings.sendPaymentTitle,
      scrollable: true,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'How would you like to pay?',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: AppSpace.xs),
          Text(
            'Sending ${flow!.quote!.totalToPay.format()}',
            style: const TextStyle(color: AppColors.textSecondary),
          ),
          const SizedBox(height: AppSpace.xxl),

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
              selected: flow.paymentMethod?.kind.name == type.name &&
                  funding.isEmpty,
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
              if (corridor.paymentMethods
                  .contains(PaymentMethodType.card))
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
              if (corridor.paymentMethods
                      .contains(PaymentMethodType.card) &&
                  corridor.paymentMethods
                      .contains(PaymentMethodType.bankTransfer))
                const SizedBox(width: AppSpace.md),
              if (corridor.paymentMethods
                  .contains(PaymentMethodType.bankTransfer))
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
