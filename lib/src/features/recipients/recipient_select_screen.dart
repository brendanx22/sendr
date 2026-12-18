import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/theme/tokens.dart';
import '../../shared/widgets/app_widgets.dart';
import 'recipient.dart';
import 'recipient_service.dart';

class RecipientSelectScreen extends ConsumerWidget {
  const RecipientSelectScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final recipients = ref.watch(recipientServiceProvider);
    final amount = GoRouterState.of(context).extra as double?;

    return AppScaffold(
      title: 'Select Recipient',
      titleStyle: const TextStyle(
        color: AppColors.textPrimary,
        fontSize: AppFontSize.f18,
        fontWeight: FontWeight.w800,
      ),
      padding: EdgeInsets.zero,
      body: recipients.isEmpty
          ? const _EmptyRecipients()
          : SingleChildScrollView(
              padding: AppSpace.pagePadding,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const _HeaderSection(),
                  const SizedBox(height: AppSpace.xxl),
                  ...recipients.map((recipient) {
                    return Padding(
                      padding: const EdgeInsets.only(bottom: AppSpace.lg),
                      child: RecipientTile(
                        name: recipient.name,
                        flag: '🇳🇬',
                        subtitle:
                            '${recipient.bankName} • ${recipient.accountNumber}',
                        onTap: () {
                          if (amount != null) {
                            context.push(
                              '/payment-method?amount=$amount',
                              extra: recipient,
                            );
                          } else {
                            context.push('/edit-recipient', extra: recipient);
                          }
                        },
                        trailing: PopupMenuButton<String>(
                          tooltip: 'Recipient options',
                          onSelected: (value) => value == 'edit'
                              ? context.push('/edit-recipient', extra: recipient)
                              : _confirmDelete(context, ref, recipient),
                          itemBuilder: (context) => const [
                            PopupMenuItem(value: 'edit', child: Text('Edit')),
                            PopupMenuItem(
                              value: 'delete',
                              child: Text('Delete'),
                            ),
                          ],
                          icon: const Icon(
                            Icons.more_vert_rounded,
                            color: AppColors.textSecondary,
                            size: 22,
                          ),
                        ),
                      ),
                    );
                  }),
                  _AddRecipientTile(
                    onTap: () => context.push('/add-recipient'),
                  ),
                ],
              ),
            ),
    );
  }

  Future<void> _confirmDelete(
    BuildContext context,
    WidgetRef ref,
    Recipient recipient,
  ) async {
    final shouldDelete = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete recipient?'),
        content: Text('Remove ${recipient.name} from your saved recipients?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (shouldDelete == true) {
      ref.read(recipientServiceProvider.notifier).removeRecipient(recipient.id);
    }
  }
}

class _HeaderSection extends StatelessWidget {
  const _HeaderSection();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Choose recipient',
          style: TextStyle(
            color: AppColors.textPrimary,
            fontSize: AppFontSize.f24,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: AppSpace.sm),
        const Text(
          'Select who you want to send money to',
          style: TextStyle(
            color: AppColors.textSecondary,
            fontSize: AppFontSize.f14,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }
}

class _AddRecipientTile extends StatelessWidget {
  final VoidCallback onTap;

  const _AddRecipientTile({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.card,
      borderRadius: BorderRadius.circular(AppRadius.xl),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.xl),
        child: Container(
          padding: const EdgeInsets.all(AppSpace.xl),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadius.xl),
            border: Border.all(
              color: AppColors.primary.withValues(alpha: 0.3),
              width: AppSpace.xxs,
            ),
            boxShadow: [
              BoxShadow(
                color: AppColors.primary.withValues(alpha: 0.08),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Row(
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.1),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.add_rounded,
                  color: AppColors.primary,
                  size: 28,
                ),
              ),
              const SizedBox(width: AppSpace.lg),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Add New Recipient',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: AppFontSize.f16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    SizedBox(height: AppSpace.six),
                    Text(
                      'Create a new recipient',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: AppFontSize.f13,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpace.md),
              const Icon(
                Icons.chevron_right_rounded,
                color: AppColors.textSecondary,
                size: 22,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EmptyRecipients extends StatelessWidget {
  const _EmptyRecipients();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpace.xxxl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [AppColors.primary, AppColors.primaryDark],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.person_add_rounded,
                color: AppColors.textOnDark,
                size: 40,
              ),
            ),
            const SizedBox(height: AppSpace.xxl),
            const Text(
              'No recipients yet',
              style: TextStyle(
                color: AppColors.textPrimary,
                fontSize: AppFontSize.f22,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: AppSpace.md),
            const Text(
              'Add your first recipient to start sending money to Nigeria.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: AppColors.textSecondary,
                fontSize: AppFontSize.f15,
                fontWeight: FontWeight.w500,
                height: 1.4,
              ),
            ),
            const SizedBox(height: AppSpace.xxxl),
            _AddRecipientTile(onTap: () => context.push('/add-recipient')),
          ],
        ),
      ),
    );
  }
}
