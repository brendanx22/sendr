import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/config/corridor_config.dart';
import '../../core/l10n/strings.dart';
import '../../core/theme/tokens.dart';
import '../../shared/widgets/app_widgets.dart';
import 'recipient.dart';
import 'recipient_service.dart';
import '../transfer/send_flow_controller.dart';

/// Recipient picker for the send flow. Reads the active corridor from
/// [corridorProvider] and only offers recipients whose payout method the
/// corridor supports.
class RecipientSelectScreen extends ConsumerStatefulWidget {
  const RecipientSelectScreen({super.key});

  @override
  ConsumerState<RecipientSelectScreen> createState() =>
      _RecipientSelectScreenState();
}

class _RecipientSelectScreenState
    extends ConsumerState<RecipientSelectScreen> {
  final _searchController = TextEditingController();
  String _query = '';
  List<Recipient> _recipients = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final list = await ref.read(recipientServiceProvider).list();
    if (mounted) {
      setState(() {
        _recipients = list;
        _loading = false;
      });
    }
  }

  Future<void> _delete(Recipient r) async {
    await ref.read(recipientServiceProvider).remove(r.id);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Removed ${r.displayName}'),
        action: SnackBarAction(
          label: 'Undo',
          onPressed: () async {
            await ref.read(recipientServiceProvider).add(
                  NewRecipient(
                    name: r.name,
                    payoutMethod: r.payoutMethod,
                    receiveCountry: r.receiveCountry,
                    bankId: r.bankId ?? '',
                    bankName: r.bankName,
                    accountNumber: r.accountNumber,
                    provider: r.provider,
                    phoneNumber: r.phoneNumber,
                    relationship: r.relationship,
                    nickname: r.nickname,
                  ),
                );
            _load();
          },
        ),
      ),
    );
    _load();
  }

  @override
  Widget build(BuildContext context) {
    final corridor = ref.watch(corridorProvider);
    final flow = ref.watch(sendFlowControllerProvider);

    if (corridor == null || flow?.quote == null) {
      // Guard should have redirected; show a safe fallback.
      return const AppScaffold(
        title: AppStrings.sendRecipientTitle,
        body: Center(child: Text('Start a new transfer first.')),
      );
    }

    final query = _query.toLowerCase();
    final visible = [
      for (final r in _recipients)
        if ((query.isEmpty ||
                r.name.toLowerCase().contains(query) ||
                r.bankName.toLowerCase().contains(query) ||
                r.maskedAccount.contains(query)) &&
            corridor.payoutMethods.contains(r.payoutMethod) &&
            r.receiveCountry == corridor.receiveCountry)
          r,
    ];
    final favourites =
        visible.where((r) => r.isFavourite).toList();
    final rest = visible.where((r) => !r.isFavourite).toList();

    return AppScaffold(
      title: AppStrings.sendRecipientTitle,
      scrollable: true,
      padding: const EdgeInsets.fromLTRB(
        AppSpace.xl,
        AppSpace.xl,
        AppSpace.xl,
        AppSpace.bottomNavClearance,
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppTextField(
            controller: _searchController,
            hintText: 'Search name or account',
            prefixIcon: Icons.search_rounded,
            onChanged: (v) => setState(() => _query = v),
          ),
          const SizedBox(height: AppSpace.lg),
          if (_loading)
            const Center(
              child: Padding(
                padding: EdgeInsets.all(AppSpace.xxxl),
                child: CircularProgressIndicator(),
              ),
            )
          else if (visible.isEmpty)
            _EmptyState(onAdd: () => context.push('/send/recipient/add'))
          else ...[
            if (favourites.isNotEmpty) ...[
              _SectionLabel('Favourites'),
              for (final r in favourites)
                _RecipientTile(
                  recipient: r,
                  selected: flow?.recipient?.id == r.id,
                  onTap: () => _select(r, corridor),
                  onDelete: () => _delete(r),
                ),
              const SizedBox(height: AppSpace.lg),
            ],
            _SectionLabel('All recipients'),
            for (final r in rest)
              _RecipientTile(
                recipient: r,
                selected: flow?.recipient?.id == r.id,
                onTap: () => _select(r, corridor),
                onDelete: () => _delete(r),
              ),
          ],
          const SizedBox(height: AppSpace.xxl),
          AppButton(
            label: AppStrings.sendAddRecipient,
            icon: Icons.person_add_alt_1_rounded,
            variant: AppButtonVariant.outline,
            onPressed: () async {
              await context.push('/send/recipient/add');
              _load();
            },
          ),
        ],
      ),
    );
  }

  void _select(Recipient r, CorridorConfig corridor) {
    // Selecting a recipient also sets its payout method in the flow.
    ref
        .read(sendFlowControllerProvider.notifier)
        .setRecipient(r, r.payoutMethod);
    context.push('/send/payment');
  }
}

class _SectionLabel extends StatelessWidget {
  final String text;
  const _SectionLabel(this.text);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpace.sm),
      child: Text(
        text,
        style: const TextStyle(
          color: AppColors.textSecondary,
          fontSize: AppFontSize.f13,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _RecipientTile extends StatelessWidget {
  final Recipient recipient;
  final bool selected;
  final VoidCallback onTap;
  final VoidCallback onDelete;

  const _RecipientTile({
    required this.recipient,
    required this.selected,
    required this.onTap,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final initials = recipient.name
        .split(' ')
        .where((p) => p.isNotEmpty)
        .take(2)
        .map((p) => p[0].toUpperCase())
        .join();
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpace.md),
      child: Dismissible(
        key: ValueKey(recipient.id),
        direction: DismissDirection.endToStart,
        background: Container(
          alignment: Alignment.centerRight,
          padding: const EdgeInsets.only(right: AppSpace.xl),
          decoration: BoxDecoration(
            color: AppColors.error.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(AppRadius.xl),
          ),
          child: const Icon(Icons.delete_outline, color: AppColors.error),
        ),
        onDismissed: (_) => onDelete(),
        child: Material(
          color: AppColors.surfaceSoft,
          borderRadius: BorderRadius.circular(AppRadius.xl),
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(AppRadius.xl),
            child: Container(
              padding: const EdgeInsets.all(AppSpace.lg),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(AppRadius.xl),
                border: Border.all(
                  color: selected ? AppColors.primary : AppColors.warmLineSoft,
                  width: selected ? 2 : 1,
                ),
              ),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 24,
                    backgroundColor:
                        AppColors.primary.withValues(alpha: 0.12),
                    child: Text(
                      initials,
                      style: const TextStyle(
                        color: AppColors.primary,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpace.lg),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Flexible(
                              child: Text(
                                recipient.displayName,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontSize: AppFontSize.f16,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            if (recipient.isFavourite) ...[
                              const SizedBox(width: AppSpace.xs),
                              const Icon(
                                Icons.star_rounded,
                                size: 16,
                                color: AppColors.warning,
                              ),
                            ],
                          ],
                        ),
                        const SizedBox(height: AppSpace.xxs),
                        Text(
                          '${recipient.bankName} • ${recipient.maskedAccount}',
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
                        : Icons.chevron_right_rounded,
                    color: selected
                        ? AppColors.primary
                        : AppColors.textHint,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  final VoidCallback onAdd;
  const _EmptyState({required this.onAdd});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpace.xxxl),
      child: Column(
        children: [
          const Icon(
            Icons.group_add_outlined,
            size: 64,
            color: AppColors.textHint,
          ),
          const SizedBox(height: AppSpace.lg),
          const Text(
            AppStrings.sendEmptyRecipients,
            style: TextStyle(
              color: AppColors.textSecondary,
              fontSize: AppFontSize.f16,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: AppSpace.xxl),
          AppButton(label: AppStrings.sendAddRecipient, onPressed: onAdd),
        ],
      ),
    );
  }
}
