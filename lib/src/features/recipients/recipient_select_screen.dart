import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'recipient_service.dart';

class RecipientSelectScreen extends ConsumerWidget {
  const RecipientSelectScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final recipients = ref.watch(recipientServiceProvider);
    final amount = GoRouterState.of(context).extra as double?;

    return Scaffold(
      appBar: AppBar(title: const Text('Select Recipient')),
      body: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: recipients.length + 1,
        itemBuilder: (context, index) {
          if (index == recipients.length) {
            return Card(
              child: ListTile(
                leading: CircleAvatar(
                  backgroundColor: Theme.of(
                    context,
                  ).colorScheme.primary.withValues(alpha: 0.1),
                  child: Icon(
                    Icons.add,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                ),
                title: const Text('Add New Recipient'),
                onTap: () {
                  context.push('/add-recipient');
                },
              ),
            );
          }

          final recipient = recipients[index];
          return Card(
            margin: const EdgeInsets.only(bottom: 12),
            child: ListTile(
              leading: CircleAvatar(
                backgroundColor: Theme.of(context).colorScheme.primary,
                child: Text(
                  recipient.name[0].toUpperCase(),
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              title: Text(
                recipient.name,
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
              subtitle: Text(
                '${recipient.bankName} • ${recipient.accountNumber}',
              ),
              trailing: const Icon(Icons.chevron_right),
              onTap: () {
                if (amount != null) {
                  context.push('/confirm?amount=$amount', extra: recipient);
                }
              },
            ),
          );
        },
      ),
    );
  }
}
