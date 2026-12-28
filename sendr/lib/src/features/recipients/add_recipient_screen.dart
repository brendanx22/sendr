import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/config/corridor_config.dart';
import '../../core/theme/tokens.dart';
import '../../shared/widgets/app_widgets.dart';
import '../transfer/data/transfer_models.dart';
import '../transfer/send_flow_controller.dart';
import 'recipient.dart';
import 'recipient_service.dart';

/// Config-driven recipient form. Payout method and fields come entirely
/// from the active [CorridorConfig] — nothing country-specific is hardcoded.
class AddRecipientScreen extends ConsumerStatefulWidget {
  const AddRecipientScreen({super.key});

  @override
  ConsumerState<AddRecipientScreen> createState() => _AddRecipientScreenState();
}

class _AddRecipientScreenState extends ConsumerState<AddRecipientScreen> {
  final _formKey = GlobalKey<FormState>();
  final Map<String, TextEditingController> _controllers = {};
  final Map<String, String?> _errors = {};
  final Map<String, String?> _values = {};

  PayoutMethodType? _payoutMethod;
  List<Bank> _banks = [];
  bool _loadingBanks = false;
  bool _resolving = false;
  String? _resolvedName;
  bool _saveForNextTime = true;
  bool _submitting = false;

  static const _relationships = ['Family', 'Friend', 'Business', 'Other'];

  CorridorConfig? get _corridor => ref.read(corridorProvider);

  List<RecipientField> get _fields {
    final corridor = _corridor;
    if (corridor == null || _payoutMethod == null) return const [];
    return corridor.recipientFields[_payoutMethod] ?? const [];
  }

  @override
  void dispose() {
    for (final c in _controllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  TextEditingController _controllerFor(String key) {
    return _controllers.putIfAbsent(key, TextEditingController.new);
  }

  Future<void> _loadBanks() async {
    final corridor = _corridor;
    if (corridor == null) return;
    setState(() => _loadingBanks = true);
    final banks = await ref
        .read(recipientServiceProvider)
        .banksFor(corridor.receiveCountry);
    if (mounted) {
      setState(() {
        _banks = banks;
        _loadingBanks = false;
      });
    }
  }

  void _selectPayoutMethod(PayoutMethodType method) {
    setState(() {
      _payoutMethod = method;
      _resolvedName = null;
      _errors.clear();
      _values.clear();
    });
    if (_fields.any((f) => f.inputKind == 'bankPicker')) {
      _loadBanks();
    }
  }

  bool _isFieldValid(RecipientField f) {
    final value = _values[f.key] ?? '';
    if (f.required && value.trim().isEmpty) return false;
    if (!f.required && value.trim().isEmpty) return true;
    if (f.pattern != null && !f.pattern!.hasMatch(value.trim())) {
      return false;
    }
    return true;
  }

  bool get _formValid =>
      _payoutMethod != null &&
      _fields.every(_isFieldValid) &&
      (_resolvedName != null ||
          !_fields.any((f) => f.inputKind == 'verifiedName'));

  Future<void> _resolveName() async {
    final corridor = _corridor;
    if (corridor == null) return;
    final bankId = _values['bankId'] ?? '';
    final account = _values['accountNumber'] ?? '';
    if (bankId.isEmpty || account.isEmpty) return;
    setState(() {
      _resolving = true;
      _resolvedName = null;
      _errors['accountNumber'] = null;
    });
    try {
      final result = await ref
          .read(recipientServiceProvider)
          .resolveAccountName(bankId: bankId, accountNumber: account);
      if (mounted) {
        setState(() {
          _resolving = false;
          _resolvedName = result.accountName;
          _values['accountName'] = result.accountName;
        });
      }
    } on TransferException catch (e) {
      if (mounted) {
        setState(() {
          _resolving = false;
          _errors['accountNumber'] = e.message;
        });
      }
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate() || !_formValid || _submitting) {
      return;
    }
    final corridor = _corridor;
    if (corridor == null) return;

    // Duplicate check: same bank + account already saved.
    final existing = await ref.read(recipientServiceProvider).list();
    final account = _values['accountNumber'] ?? '';
    final bankId = _values['bankId'] ?? '';
    final duplicate = existing.any(
      (r) =>
          r.bankId == bankId &&
          r.accountNumber.replaceAll(RegExp(r'\D'), '') ==
              account.replaceAll(RegExp(r'\D'), ''),
    );
    if (duplicate && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('This recipient is already saved.')),
      );
    }

    setState(() => _submitting = true);
    final bankName = _banks
        .where((b) => b.id == bankId)
        .map((b) => b.name)
        .firstOrNull;
    final recipient = await ref
        .read(recipientServiceProvider)
        .add(
          NewRecipient(
            name: _values['accountName']?.isNotEmpty == true
                ? _values['accountName']!
                : account,
            payoutMethod: _payoutMethod!,
            receiveCountry: corridor.receiveCountry,
            bankId: bankId,
            bankName: bankName ?? '',
            accountNumber: account,
            provider: _values['provider'],
            phoneNumber: _values['phoneNumber'],
            relationship: _values['relationship'],
            nickname: _values['nickname'],
            saveForNextTime: _saveForNextTime,
          ),
        );

    // Auto-select the new recipient and continue the flow.
    ref
        .read(sendFlowControllerProvider.notifier)
        .setRecipient(recipient, recipient.payoutMethod);
    if (mounted) {
      // Pop both add + select screens back to payment step.
      context.go('/send/payment');
    }
  }

  @override
  Widget build(BuildContext context) {
    final corridor = ref.watch(corridorProvider);
    if (corridor == null) {
      return const AppScaffold(
        title: 'Add recipient',
        body: Center(child: Text('No corridor selected.')),
      );
    }

    return AppScaffold(
      title: 'Add recipient',
      scrollable: true,
      body: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Payout method',
              style: TextStyle(
                fontWeight: FontWeight.w800,
                fontSize: AppFontSize.f16,
              ),
            ),
            const SizedBox(height: AppSpace.md),
            Wrap(
              spacing: AppSpace.sm,
              runSpacing: AppSpace.sm,
              children: [
                for (final m in corridor.payoutMethods)
                  ChoiceChip(
                    label: Text(_payoutLabel(m)),
                    selected: _payoutMethod == m,
                    onSelected: (_) => _selectPayoutMethod(m),
                  ),
              ],
            ),
            if (_payoutMethod != null) ...[
              const SizedBox(height: AppSpace.xxl),
              for (final field in _fields) ...[
                _buildField(field),
                const SizedBox(height: AppSpace.lg),
              ],
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Save for next time'),
                value: _saveForNextTime,
                onChanged: (v) => setState(() => _saveForNextTime = v),
              ),
              const SizedBox(height: AppSpace.xl),
              AppButton(
                label: 'Save recipient',
                isLoading: _submitting,
                onPressed: _formValid && !_submitting ? _submit : null,
              ),
            ],
          ],
        ),
      ),
    );
  }

  String _payoutLabel(PayoutMethodType m) => switch (m) {
    PayoutMethodType.bank => 'Bank account',
    PayoutMethodType.mobileWallet => 'Mobile wallet',
    PayoutMethodType.cashPickup => 'Cash pickup',
  };

  Widget _buildField(RecipientField f) {
    switch (f.inputKind) {
      case 'bankPicker':
        return _BankPicker(
          banks: _banks,
          loading: _loadingBanks,
          selectedId: _values['bankId'],
          onSelected: (bank) {
            setState(() {
              _values['bankId'] = bank.id;
              _resolvedName = null;
            });
            _maybeResolve();
          },
        );
      case 'verifiedName':
        return _VerifiedNameField(
          resolvedName: _resolvedName,
          resolving: _resolving,
        );
      case 'dropdown':
        if (f.key == 'relationship') {
          return DropdownButtonFormField<String>(
            initialValue: _values['relationship'],
            decoration: InputDecoration(labelText: f.label),
            items: [
              for (final r in _relationships)
                DropdownMenuItem(value: r, child: Text(r)),
            ],
            onChanged: (v) => setState(() => _values['relationship'] = v),
          );
        }
        return DropdownButtonFormField<String>(
          initialValue: _values[f.key],
          decoration: InputDecoration(labelText: f.label),
          items: const [],
          onChanged: (v) => setState(() => _values[f.key] = v),
        );
      default:
        final controller = _controllerFor(f.key);
        return AppTextField(
          controller: controller,
          labelText: f.label,
          hintText: f.hint,
          keyboardType: f.keyboard,
          errorText: _errors[f.key],
          onChanged: (v) {
            _values[f.key] = v;
            setState(() {});
            if (f.key == 'accountNumber') _maybeResolve();
          },
          validator: (v) {
            if (f.required && (v == null || v.trim().isEmpty)) {
              return '${f.label} is required';
            }
            if (f.pattern != null &&
                v != null &&
                v.trim().isNotEmpty &&
                !f.pattern!.hasMatch(v.trim())) {
              return f.patternError ?? 'Invalid ${f.label.toLowerCase()}';
            }
            return null;
          },
        );
    }
  }

  void _maybeResolve() {
    final hasBank = _values['bankId']?.isNotEmpty == true;
    final hasAccount = _values['accountNumber']?.isNotEmpty == true;
    if (hasBank && hasAccount && _resolvedName == null && !_resolving) {
      _resolveName();
    }
  }
}

class _BankPicker extends StatelessWidget {
  final List<Bank> banks;
  final bool loading;
  final String? selectedId;
  final ValueChanged<Bank> onSelected;

  const _BankPicker({
    required this.banks,
    required this.loading,
    required this.selectedId,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    if (loading) {
      return const Padding(
        padding: EdgeInsets.all(AppSpace.lg),
        child: Center(child: CircularProgressIndicator()),
      );
    }
    return DropdownButtonFormField<String>(
      initialValue: selectedId,
      decoration: const InputDecoration(labelText: 'Bank'),
      items: [
        for (final b in banks)
          DropdownMenuItem(value: b.id, child: Text(b.name)),
      ],
      onChanged: (id) {
        final bank = banks.where((b) => b.id == id).firstOrNull;
        if (bank != null) onSelected(bank);
      },
      validator: (v) => v == null ? 'Select a bank' : null,
    );
  }
}

class _VerifiedNameField extends StatelessWidget {
  final String? resolvedName;
  final bool resolving;

  const _VerifiedNameField({
    required this.resolvedName,
    required this.resolving,
  });

  @override
  Widget build(BuildContext context) {
    if (resolving) {
      return const ListTile(
        leading: SizedBox(
          width: 20,
          height: 20,
          child: CircularProgressIndicator(strokeWidth: 2),
        ),
        title: Text('Checking account name…'),
      );
    }
    if (resolvedName == null) {
      return const SizedBox.shrink();
    }
    return Container(
      padding: const EdgeInsets.all(AppSpace.lg),
      decoration: BoxDecoration(
        color: AppColors.success.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(AppRadius.xl),
        border: Border.all(color: AppColors.success.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.verified_rounded,
                color: AppColors.success,
                size: 20,
              ),
              const SizedBox(width: AppSpace.sm),
              Expanded(
                child: Text(
                  'Account name: $resolvedName',
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpace.xs),
          const Text(
            'Is this who you\'re sending to?',
            style: TextStyle(
              color: AppColors.textSecondary,
              fontSize: AppFontSize.f13,
            ),
          ),
        ],
      ),
    );
  }
}
