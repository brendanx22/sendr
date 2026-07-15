import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'funding_service.dart';
import 'funding_source.dart';

class FundingScreen extends ConsumerWidget {
  const FundingScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final fundingSources = ref.watch(fundingServiceProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Funding Sources'),
      ),
      body: fundingSources.isEmpty
          ? _buildEmptyState(context)
          : _buildFundingList(fundingSources, ref, context),
    );
  }

  Widget _buildEmptyState(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.account_balance_wallet_outlined,
              size: 64,
              color: Colors.grey.shade400,
            ),
            const SizedBox(height: 16),
            const Text(
              'No Funding Sources',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Add a bank account or card to start sending money',
              style: TextStyle(
                fontSize: 14,
                color: Colors.grey.shade600,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: () => _showAddOptions(context),
              icon: const Icon(Icons.add),
              label: const Text('Add Funding Source'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFundingList(List<FundingSource> sources, WidgetRef ref, BuildContext context) {
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: sources.length,
      itemBuilder: (context, index) {
        final source = sources[index];
        return _buildFundingCard(source, ref, context);
      },
    );
  }

  Widget _buildFundingCard(FundingSource source, WidgetRef ref, BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        leading: Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            color: source.type == FundingSourceType.bankAccount
                ? Colors.blue.shade100
                : Colors.purple.shade100,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(
            source.type == FundingSourceType.bankAccount
                ? Icons.account_balance
                : Icons.credit_card,
            color: source.type == FundingSourceType.bankAccount
                ? Colors.blue
                : Colors.purple,
          ),
        ),
        title: Row(
          children: [
            Text(
              source.displayName,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
            if (source.isDefault) ...[
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: Colors.green.shade100,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Text(
                  'Default',
                  style: TextStyle(
                    fontSize: 10,
                    color: Colors.green,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ],
        ),
        subtitle: source.lastFour != null
            ? Text('•••• ${source.lastFour}')
            : const Text('Connected'),
        trailing: PopupMenuButton<String>(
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
                    Icon(Icons.star_border),
                    SizedBox(width: 8),
                    Text('Set as Default'),
                  ],
                ),
              ),
            const PopupMenuItem(
              value: 'delete',
              child: Row(
                children: [
                  Icon(Icons.delete, color: Colors.red),
                  SizedBox(width: 8),
                  Text('Delete', style: TextStyle(color: Colors.red)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showDeleteDialog(FundingSource source, WidgetRef ref, BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Remove Funding Source'),
        content: Text('Are you sure you want to remove ${source.displayName}?'),
        actions: [
          TextButton(
            onPressed: () => context.pop(),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              ref.read(fundingServiceProvider.notifier).removeFundingSource(source.id);
              context.pop();
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Funding source removed')),
              );
            },
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Remove'),
          ),
        ],
      ),
    );
  }

  void _showAddOptions(BuildContext context) {
    showModalBottomSheet(
      context: context,
      builder: (context) => Container(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Add Funding Source',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 24),
            ListTile(
              leading: const Icon(Icons.account_balance),
              title: const Text('Bank Account'),
              subtitle: const Text('Link via Plaid'),
              onTap: () {
                context.pop();
                context.push('/add-bank');
              },
            ),
            const Divider(),
            ListTile(
              leading: const Icon(Icons.credit_card),
              title: const Text('Debit Card'),
              subtitle: const Text('Add card details'),
              onTap: () {
                context.pop();
                context.push('/add-card');
              },
            ),
          ],
        ),
      ),
    );
  }
}
