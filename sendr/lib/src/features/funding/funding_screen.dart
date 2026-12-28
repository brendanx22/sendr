import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/money/money.dart';
import '../../core/network/api_client.dart';
import '../../core/theme/tokens.dart';
import '../../shared/ui/sendr_ui.dart';
import '../../shared/widgets/app_widgets.dart';
import '../wallet/wallet_balance_service.dart';
import 'funding_service.dart';
import 'funding_source.dart';

class FundingScreen extends ConsumerStatefulWidget {
  const FundingScreen({super.key});

  @override
  ConsumerState<FundingScreen> createState() => _FundingScreenState();
}

class _FundingScreenState extends ConsumerState<FundingScreen> {
  bool _toppingUp = false;

  Future<void> _topUp(int minorUnits) async {
    if (_toppingUp) return;
    setState(() => _toppingUp = true);
    final amount = Money(minorUnits, 'GBP');
    try {
      await ref.read(walletBalanceProvider.notifier).topUpSimulated(amount);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Added ${amount.formatSymbol()} to simulated GBP test wallet.',
          ),
        ),
      );
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(e.message)));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not top up test wallet: $e')),
      );
    } finally {
      if (mounted) setState(() => _toppingUp = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final fundingSources = ref.watch(fundingServiceProvider);
    final gbpBalance = ref.watch(currencyBalanceProvider('GBP'));

    return AppScaffold(
      title: 'Funding Sources',
      padding: EdgeInsets.zero,
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          AppSpace.xl,
          AppSpace.sm,
          AppSpace.xl,
          AppSpace.fabClearance,
        ),
        children: [
          _SimulatedWalletCard(
            balance: gbpBalance,
            busy: _toppingUp,
            onTopUp: _topUp,
          ),
          const SizedBox(height: AppSpace.lg),
          if (fundingSources.isEmpty)
            _buildEmptyState(context)
          else
            for (final source in fundingSources)
              _buildFundingCard(source, ref, context),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showAddOptions(context),
        backgroundColor: AppColors.primary,
        foregroundColor: AppColors.textOnDark,
        elevation: 4,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.pill),
        ),
        icon: const Icon(Icons.add_rounded),
        label: const Text(
          'Add Source',
          style: TextStyle(
            fontWeight: FontWeight.w800,
            fontSize: AppFontSize.f15,
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpace.lg,
        vertical: AppSpace.xl,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 68,
            height: 68,
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.08),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.account_balance_wallet_outlined,
              size: 34,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(height: AppSpace.lg),
          const Text(
            'No Funding Sources',
            style: TextStyle(
              color: AppColors.textPrimary,
              fontSize: AppFontSize.f18,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: AppSpace.xs),
          const Text(
            'Add a UK bank account or debit card to start sending money.',
            style: TextStyle(
              color: AppColors.textSecondary,
              fontSize: AppFontSize.f13,
              fontWeight: FontWeight.w500,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: AppSpace.lg),
          SizedBox(
            width: 220,
            child: ElevatedButton.icon(
              onPressed: () => _showAddOptions(context),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: AppColors.textOnDark,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                ),
                minimumSize: const Size.fromHeight(46),
              ),
              icon: const Icon(Icons.add_rounded, size: 20),
              label: const Text(
                'Add Source',
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: AppFontSize.f15,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFundingCard(
    FundingSource source,
    WidgetRef ref,
    BuildContext context,
  ) {
    final isBank = source.type == FundingSourceType.bankAccount;

    return Container(
      margin: const EdgeInsets.only(bottom: AppSpace.fourteen),
      decoration: BoxDecoration(
        color: AppColors.surfaceSoft,
        borderRadius: BorderRadius.circular(AppRadius.xl),
        border: Border.all(color: AppColors.warmLineSoft),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpace.lg,
          vertical: AppSpace.ten,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.xl),
        ),
        leading: Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            color: isBank
                ? AppColors.primary.withValues(alpha: 0.08)
                : AppColors.secondary.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(AppRadius.md),
          ),
          child: Icon(
            isBank ? Icons.account_balance_rounded : Icons.credit_card_rounded,
            color: isBank ? AppColors.primary : AppColors.secondary,
            size: 24,
          ),
        ),
        title: Row(
          children: [
            Expanded(
              child: Text(
                source.displayName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: AppColors.textPrimary,
                  fontWeight: FontWeight.w800,
                  fontSize: AppFontSize.f16,
                ),
              ),
            ),
            if (source.isDefault) ...[
              const SizedBox(width: AppSpace.sm),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpace.ten,
                  vertical: AppSpace.xs,
                ),
                decoration: BoxDecoration(
                  color: AppColors.success.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(AppRadius.sm),
                ),
                child: const Text(
                  'Default',
                  style: TextStyle(
                    fontSize: AppFontSize.f11,
                    color: AppColors.success,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ],
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: AppSpace.xs),
          child: Text(
            [
              if (source.sortCodeMasked != null) source.sortCodeMasked!,
              source.lastFour != null ? '•••• ${source.lastFour}' : 'Connected',
              source.currency,
            ].join(' · '),
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: AppFontSize.f13,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
        trailing: PopupMenuButton<String>(
          color: AppColors.card,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.lg),
          ),
          icon: const Icon(
            Icons.more_vert_rounded,
            color: AppColors.textSecondary,
          ),
          onSelected: (value) {
            switch (value) {
              case 'default':
                ref.read(fundingServiceProvider.notifier).setDefault(source.id);
                break;
              case 'delete':
                _showDeleteDialog(source, ref, context);
                break;
            }
          },
          itemBuilder: (context) => [
            if (!source.isDefault)
              const PopupMenuItem(
                value: 'default',
                child: Row(
                  children: [
                    Icon(
                      Icons.star_border_rounded,
                      color: AppColors.textPrimary,
                    ),
                    SizedBox(width: AppSpace.ten),
                    Text(
                      'Set as Default',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ],
                ),
              ),
            const PopupMenuItem(
              value: 'delete',
              child: Row(
                children: [
                  Icon(Icons.delete_outline_rounded, color: AppColors.error),
                  SizedBox(width: AppSpace.ten),
                  Text(
                    'Delete',
                    style: TextStyle(
                      color: AppColors.error,
                      fontWeight: FontWeight.w700,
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

  void _showDeleteDialog(
    FundingSource source,
    WidgetRef ref,
    BuildContext context,
  ) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Remove Funding Source'),
        content: Text('Are you sure you want to remove ${source.displayName}?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            style: TextButton.styleFrom(
              foregroundColor: AppColors.textSecondary,
            ),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () async {
              Navigator.of(dialogContext).pop();
              try {
                await ref
                    .read(fundingServiceProvider.notifier)
                    .removeFundingSource(source.id);
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Funding source removed')),
                  );
                }
              } catch (e) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Could not remove source: $e')),
                  );
                }
              }
            },
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.error,
              foregroundColor: AppColors.textOnDark,
            ),
            child: const Text('Remove'),
          ),
        ],
      ),
    );
  }

  void _showAddOptions(BuildContext context) {
    showSendrBottomSheet<void>(
      context: context,
      builder: (sheetContext) => Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'Add Funding Source',
            style: TextStyle(
              color: AppColors.textPrimary,
              fontSize: AppFontSize.f18,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: AppSpace.lg),
          _FundingOptionTile(
            icon: Icons.account_balance_rounded,
            badgeColor: AppColors.badgeTeal,
            title: 'Bank Account',
            subtitle: 'UK GBP sort code & account (simulated)',
            onTap: () {
              Navigator.of(sheetContext).pop();
              context.push('/add-bank');
            },
          ),
          const SizedBox(height: AppSpace.md),
          _FundingOptionTile(
            icon: Icons.credit_card_rounded,
            badgeColor: AppColors.badgeIndigo,
            title: 'Debit Card',
            subtitle: 'Add card details',
            onTap: () {
              Navigator.of(sheetContext).pop();
              context.push('/add-card');
            },
          ),
        ],
      ),
    );
  }
}

class _FundingOptionTile extends StatelessWidget {
  final IconData icon;
  final Color badgeColor;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _FundingOptionTile({
    required this.icon,
    required this.badgeColor,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surfaceSoft,
      borderRadius: BorderRadius.circular(AppRadius.xl),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.xl),
        child: Container(
          padding: const EdgeInsets.all(AppSpace.lg),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadius.xl),
            border: Border.all(color: AppColors.warmLineSoft),
          ),
          child: Row(
            children: [
              Container(
                width: AppSpace.huge,
                height: AppSpace.huge,
                decoration: BoxDecoration(
                  color: badgeColor,
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: AppColors.textOnDark, size: 20),
              ),
              const SizedBox(width: AppSpace.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: AppFontSize.f15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: AppSpace.xxs),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        color: AppColors.textMutedLight,
                        fontSize: AppFontSize.f12,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(
                Icons.chevron_right_rounded,
                color: AppColors.textMutedLight,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SimulatedWalletCard extends StatelessWidget {
  final Money balance;
  final bool busy;
  final Future<void> Function(int minorUnits) onTopUp;

  const _SimulatedWalletCard({
    required this.balance,
    required this.busy,
    required this.onTopUp,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpace.md),
      decoration: BoxDecoration(
        color: AppColors.surfaceSoft,
        borderRadius: BorderRadius.circular(AppRadius.xl),
        border: Border.all(color: AppColors.warmLineSoft),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Simulated GBP Test Wallet',
                      style: TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: AppFontSize.f12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: AppSpace.xxs),
                    Text(
                      balance.formatSymbol(),
                      style: const TextStyle(
                        color: AppColors.primary,
                        fontSize: AppFontSize.f22,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ],
                ),
              ),
              const SendrTestModeBadge(label: 'TEST FUNDS'),
            ],
          ),
          const SizedBox(height: AppSpace.sm),
          Row(
            children: [
              Expanded(
                child: _TopUpPresetChip(
                  label: 'Top up +£50',
                  onTap: busy ? null : () => onTopUp(5000),
                ),
              ),
              const SizedBox(width: AppSpace.sm),
              Expanded(
                child: _TopUpPresetChip(
                  label: 'Top up +£100',
                  onTap: busy ? null : () => onTopUp(10000),
                ),
              ),
              const SizedBox(width: AppSpace.sm),
              Expanded(
                child: _TopUpPresetChip(
                  label: 'Top up +£250',
                  onTap: busy ? null : () => onTopUp(25000),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _TopUpPresetChip extends StatelessWidget {
  final String label;
  final VoidCallback? onTap;

  const _TopUpPresetChip({required this.label, this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.card,
      borderRadius: BorderRadius.circular(AppRadius.pill),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.pill),
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpace.sm,
            vertical: AppSpace.sm,
          ),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadius.pill),
            border: Border.all(color: AppColors.warmLine),
          ),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              label,
              style: const TextStyle(
                color: AppColors.primary,
                fontSize: AppFontSize.f12,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
