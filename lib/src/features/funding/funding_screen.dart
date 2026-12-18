import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/theme/tokens.dart';
import '../../shared/widgets/app_widgets.dart';
import 'funding_service.dart';
import 'funding_source.dart';

class FundingScreen extends ConsumerWidget {
  const FundingScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final fundingSources = ref.watch(fundingServiceProvider);

    return AppScaffold(
      title: 'Funding Sources',
      titleStyle: const TextStyle(
        color: AppColors.textPrimary,
        fontSize: AppFontSize.f20,
        fontWeight: FontWeight.w900,
      ),
      padding: EdgeInsets.zero,
      body: fundingSources.isEmpty
          ? _buildEmptyState(context)
          : _buildFundingList(fundingSources, ref, context),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showAddOptions(context),
        backgroundColor: AppColors.primary,
        foregroundColor: AppColors.textOnDark,
        elevation: 4,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.lg)),
        icon: const Icon(Icons.add_rounded),
        label: const Text(
          'Add Source',
          style: TextStyle(fontWeight: FontWeight.w800, fontSize: AppFontSize.f15),
        ),
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpace.xxxl),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 100,
              height: 100,
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.08),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.account_balance_wallet_outlined,
                size: 48,
                color: AppColors.primary,
              ),
            ),
            const SizedBox(height: AppSpace.xxl),
            const Text(
              'No Funding Sources',
              style: TextStyle(
                color: AppColors.textPrimary,
                fontSize: AppFontSize.f20,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: AppSpace.sm),
            const Text(
              'Add a bank account or card to start sending money.',
              style: TextStyle(
                color: AppColors.textSecondary,
                fontSize: AppFontSize.f14,
                fontWeight: FontWeight.w500,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppSpace.twentyeight),
            SizedBox(
              width: 220,
              child: ElevatedButton.icon(
                onPressed: () => _showAddOptions(context),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: AppColors.textOnDark,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppRadius.xl),
                  ),
                  minimumSize: const Size.fromHeight(50),
                ),
                icon: const Icon(Icons.add_rounded, size: 20),
                label: const Text(
                  'Add Source',
                  style: TextStyle(fontWeight: FontWeight.w800, fontSize: AppFontSize.f15),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFundingList(
    List<FundingSource> sources,
    WidgetRef ref,
    BuildContext context,
  ) {
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(AppSpace.xl, AppSpace.sm, AppSpace.xl, AppSpace.fabClearance),
      itemCount: sources.length,
      itemBuilder: (context, index) {
        final source = sources[index];
        return _buildFundingCard(source, ref, context);
      },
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
        color: AppColors.card,
        borderRadius: BorderRadius.circular(AppRadius.xl),
        border: Border.all(color: AppColors.border),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.04),
            blurRadius: 16,
            offset: const Offset(0, 8),
          ),
        ],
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
            source.lastFour != null ? '•••• ${source.lastFour}' : 'Connected',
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
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.card,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.xl)),
        title: const Text(
          'Remove Funding Source',
          style: TextStyle(
            color: AppColors.textPrimary,
            fontWeight: FontWeight.w900,
          ),
        ),
        content: Text(
          'Are you sure you want to remove ${source.displayName}?',
          style: const TextStyle(color: AppColors.textSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => context.pop(),
            style: TextButton.styleFrom(foregroundColor: AppColors.textSecondary),
            child: const Text(
              'Cancel',
              style: TextStyle(fontWeight: FontWeight.w800),
            ),
          ),
          TextButton(
            onPressed: () {
              ref
                  .read(fundingServiceProvider.notifier)
                  .removeFundingSource(source.id);
              context.pop();
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Funding source removed')),
              );
            },
            style: TextButton.styleFrom(foregroundColor: AppColors.error),
            child: const Text(
              'Remove',
              style: TextStyle(fontWeight: FontWeight.w800),
            ),
          ),
        ],
      ),
    );
  }

  void _showAddOptions(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.card,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.hero)),
      ),
      builder: (context) => Container(
        padding: const EdgeInsets.fromLTRB(AppSpace.xxl, AppSpace.xxl, AppSpace.xxl, AppSpace.huge),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Add Funding Source',
              style: TextStyle(
                color: AppColors.textPrimary,
                fontSize: AppFontSize.f20,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: AppSpace.xxl),
            Material(
              color: AppColors.card,
              borderRadius: BorderRadius.circular(AppRadius.lg),
              child: ListTile(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppRadius.lg),
                ),
                leading: Container(
                  width: AppSpace.huge,
                  height: AppSpace.huge,
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.08),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.account_balance_rounded,
                    color: AppColors.primary,
                  ),
                ),
                title: const Text(
                  'Bank Account',
                  style: TextStyle(
                    color: AppColors.textPrimary,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                subtitle: const Text(
                  'Link via Plaid',
                  style: TextStyle(
                    color: AppColors.textSecondary,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                onTap: () {
                  context.pop();
                  context.push('/add-bank');
                },
              ),
            ),
            const SizedBox(height: AppSpace.md),
            Material(
              color: AppColors.card,
              borderRadius: BorderRadius.circular(AppRadius.lg),
              child: ListTile(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppRadius.lg),
                ),
                leading: Container(
                  width: AppSpace.huge,
                  height: AppSpace.huge,
                  decoration: BoxDecoration(
                    color: AppColors.secondary.withValues(alpha: 0.08),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.credit_card_rounded,
                    color: AppColors.secondary,
                  ),
                ),
                title: const Text(
                  'Debit Card',
                  style: TextStyle(
                    color: AppColors.textPrimary,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                subtitle: const Text(
                  'Add card details',
                  style: TextStyle(
                    color: AppColors.textSecondary,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                onTap: () {
                  context.pop();
                  context.push('/add-card');
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
