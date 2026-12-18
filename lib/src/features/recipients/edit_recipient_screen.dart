import 'package:flutter/material.dart';
import '../../core/theme/tokens.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'recipient.dart';
import 'recipient_service.dart';
import '../../shared/widgets/app_widgets.dart';

class EditRecipientScreen extends ConsumerStatefulWidget {
  final Recipient recipient;

  const EditRecipientScreen({super.key, required this.recipient});

  @override
  ConsumerState<EditRecipientScreen> createState() =>
      _EditRecipientScreenState();
}

class _EditRecipientScreenState extends ConsumerState<EditRecipientScreen> {
  late final TextEditingController _name;
  late final TextEditingController _bank;
  late final TextEditingController _account;
  late final TextEditingController _relationship;

  @override
  void initState() {
    super.initState();
    _name = TextEditingController(text: widget.recipient.name);
    _bank = TextEditingController(text: widget.recipient.bankName);
    _account = TextEditingController(text: widget.recipient.accountNumber);
    _relationship = TextEditingController(text: widget.recipient.relationship);
  }

  @override
  void dispose() {
    _name.dispose();
    _bank.dispose();
    _account.dispose();
    _relationship.dispose();
    super.dispose();
  }

  void _save() {
    if (_name.text.trim().isEmpty ||
        _bank.text.trim().isEmpty ||
        _account.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Name, bank, and account are required.')),
      );
      return;
    }
    ref
        .read(recipientServiceProvider.notifier)
        .updateRecipient(
          widget.recipient.copyWith(
            name: _name.text.trim(),
            bankName: _bank.text.trim(),
            accountNumber: _account.text.trim(),
            relationship: _relationship.text.trim(),
          ),
        );
    context.pop();
  }

  @override
  Widget build(BuildContext context) {
    return AppScaffold(
      title: 'Edit recipient',
      padding: EdgeInsets.zero,
      body: ListView(
          padding: const EdgeInsets.all(AppSpace.xxl),
          children: [
            const Text(
              'Recipient details',
              style: TextStyle(fontSize: AppFontSize.f24, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: AppSpace.sm),
            const Text('Changes apply to future transfers.'),
            const SizedBox(height: AppSpace.xxl),
            _EditField(controller: _name, label: 'Full name'),
            const SizedBox(height: AppSpace.fourteen),
            _EditField(controller: _bank, label: 'Bank or wallet'),
            const SizedBox(height: AppSpace.fourteen),
            _EditField(
              controller: _account,
              label: 'Account or wallet number',
              keyboardType: TextInputType.number,
            ),
            const SizedBox(height: AppSpace.fourteen),
            _EditField(
              controller: _relationship,
              label: 'Relationship (optional)',
            ),
            const SizedBox(height: AppSpace.twentyeight),
            AppButton(label: 'Save recipient', onPressed: _save),
          ],
        ),
    );
  }
}

class _EditField extends StatelessWidget {
  final TextEditingController controller;
  final String label;
  final TextInputType? keyboardType;

  const _EditField({
    required this.controller,
    required this.label,
    this.keyboardType,
  });

  @override
  Widget build(BuildContext context) => TextField(
    controller: controller,
    keyboardType: keyboardType,
    decoration: InputDecoration(
      labelText: label,
      filled: true,
      fillColor: AppColors.surface,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(AppRadius.lg)),
    ),
  );
}
