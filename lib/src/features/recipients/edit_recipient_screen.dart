import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../shared/theme/app_theme.dart';
import 'recipient.dart';
import 'recipient_service.dart';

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
    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: AppBar(
        title: const Text('Edit recipient'),
        backgroundColor: AppTheme.backgroundColor,
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            const Text(
              'Recipient details',
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 8),
            const Text('Changes apply to future transfers.'),
            const SizedBox(height: 24),
            _EditField(controller: _name, label: 'Full name'),
            const SizedBox(height: 14),
            _EditField(controller: _bank, label: 'Bank or wallet'),
            const SizedBox(height: 14),
            _EditField(
              controller: _account,
              label: 'Account or wallet number',
              keyboardType: TextInputType.number,
            ),
            const SizedBox(height: 14),
            _EditField(
              controller: _relationship,
              label: 'Relationship (optional)',
            ),
            const SizedBox(height: 28),
            FilledButton(
              onPressed: _save,
              style: FilledButton.styleFrom(
                backgroundColor: AppTheme.primaryColor,
                padding: const EdgeInsets.symmetric(vertical: 16),
              ),
              child: const Text('Save recipient'),
            ),
          ],
        ),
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
      fillColor: Colors.white,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
    ),
  );
}
