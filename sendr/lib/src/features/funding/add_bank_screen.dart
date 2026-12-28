import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/network/api_client.dart';
import '../../core/theme/tokens.dart';
import '../../shared/ui/sendr_ui.dart';
import '../../shared/widgets/app_widgets.dart';
import 'funding_service.dart';

class AddBankScreen extends ConsumerStatefulWidget {
  const AddBankScreen({super.key});

  @override
  ConsumerState<AddBankScreen> createState() => _AddBankScreenState();
}

class _AddBankScreenState extends ConsumerState<AddBankScreen> {
  final _formKey = GlobalKey<FormState>();
  final _bankNameController = TextEditingController();
  final _accountLabelController = TextEditingController();
  final _sortCodeController = TextEditingController();
  final _accountNumberController = TextEditingController();
  final _confirmAccountNumberController = TextEditingController();
  bool _submitting = false;

  @override
  void dispose() {
    _bankNameController.dispose();
    _accountLabelController.dispose();
    _sortCodeController.dispose();
    _accountNumberController.dispose();
    _confirmAccountNumberController.dispose();
    super.dispose();
  }

  Future<void> _handleAddBank() async {
    if (_submitting || !_formKey.currentState!.validate()) return;
    setState(() => _submitting = true);

    final institution = _bankNameController.text.trim();
    final label = _accountLabelController.text.trim().isNotEmpty
        ? _accountLabelController.text.trim()
        : '$institution (GBP)';
    final sortCodeDigits = _sortCodeController.text.replaceAll(
      RegExp(r'\D'),
      '',
    );
    final accountDigits = _accountNumberController.text.replaceAll(
      RegExp(r'\D'),
      '',
    );

    try {
      await ref
          .read(fundingServiceProvider.notifier)
          .addBankSource(
            label: label,
            institution: institution,
            sortCode: sortCodeDigits,
            accountNumber: accountDigits,
          );
      if (!mounted) return;
      context.pop();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Simulated UK bank account linked successfully!'),
        ),
      );
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(e.message)));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Could not add bank account: $e')));
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AppScaffold(
      title: 'Link UK Bank Account',
      scrollable: true,
      body: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SendrTestModeBadge(
              label: 'SANDBOX BANK LINK · SIMULATED GBP',
            ),
            const SizedBox(height: AppSpace.xl),
            const Text(
              'UK Bank Details (GBP)',
              style: TextStyle(
                fontSize: AppFontSize.f24,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: AppSpace.sm),
            const Text(
              'Add a UK Faster Payments bank account using your 6-digit sort code and 8-digit account number.',
              style: TextStyle(
                fontSize: AppFontSize.f14,
                color: AppColors.textHint,
              ),
            ),
            const SizedBox(height: AppSpace.xxl),
            AppTextField(
              controller: _bankNameController,
              labelText: 'UK Bank Name',
              hintText: 'e.g. Monzo, Barclays, Lloyds, Starling',
              prefixIcon: Icons.account_balance_outlined,
              validator: (value) {
                if (value == null || value.trim().length < 2) {
                  return 'Please enter your UK bank name';
                }
                return null;
              },
            ),
            const SizedBox(height: AppSpace.lg),
            AppTextField(
              controller: _accountLabelController,
              labelText: 'Account Holder / Label',
              hintText: 'e.g. Personal Current Account',
              prefixIcon: Icons.person_outline,
              validator: (value) {
                if (value == null || value.trim().length < 2) {
                  return 'Please enter an account holder name or label';
                }
                return null;
              },
            ),
            const SizedBox(height: AppSpace.lg),
            AppTextField(
              controller: _sortCodeController,
              keyboardType: TextInputType.number,
              maxLength: 8,
              counterText: '',
              labelText: 'UK Sort Code (6 digits)',
              hintText: '04-00-04',
              prefixIcon: Icons.numbers,
              validator: (value) {
                final digits = (value ?? '').replaceAll(RegExp(r'\D'), '');
                if (digits.length != 6) {
                  return 'UK sort code must be 6 digits';
                }
                return null;
              },
            ),
            const SizedBox(height: AppSpace.lg),
            AppTextField(
              controller: _accountNumberController,
              keyboardType: TextInputType.number,
              maxLength: 8,
              counterText: '',
              labelText: 'Account Number (8 digits)',
              hintText: '12345678',
              prefixIcon: Icons.account_balance,
              validator: (value) {
                final digits = (value ?? '').replaceAll(RegExp(r'\D'), '');
                if (digits.length != 8) {
                  return 'UK account number must be 8 digits';
                }
                return null;
              },
            ),
            const SizedBox(height: AppSpace.lg),
            AppTextField(
              controller: _confirmAccountNumberController,
              keyboardType: TextInputType.number,
              maxLength: 8,
              counterText: '',
              labelText: 'Confirm Account Number',
              hintText: '12345678',
              prefixIcon: Icons.account_balance,
              validator: (value) {
                final digits = (value ?? '').replaceAll(RegExp(r'\D'), '');
                final primary = _accountNumberController.text.replaceAll(
                  RegExp(r'\D'),
                  '',
                );
                if (digits.isEmpty) {
                  return 'Please confirm your account number';
                }
                if (digits != primary) {
                  return 'Account numbers do not match';
                }
                return null;
              },
            ),
            const SizedBox(height: AppSpace.xxxl),
            AppButton(
              label: _submitting ? 'Linking...' : 'Link UK Bank Account',
              onPressed: _submitting ? null : _handleAddBank,
            ),
          ],
        ),
      ),
    );
  }
}
