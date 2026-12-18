import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/theme/tokens.dart';
import '../../shared/widgets/app_widgets.dart';
import 'funding_service.dart';
import 'funding_source.dart';

class AddBankScreen extends ConsumerStatefulWidget {
  const AddBankScreen({super.key});

  @override
  ConsumerState<AddBankScreen> createState() => _AddBankScreenState();
}

class _AddBankScreenState extends ConsumerState<AddBankScreen> {
  final _formKey = GlobalKey<FormState>();
  final _accountNameController = TextEditingController();
  final _routingNumberController = TextEditingController();
  final _accountNumberController = TextEditingController();
  final _confirmAccountNumberController = TextEditingController();

  @override
  void dispose() {
    _accountNameController.dispose();
    _routingNumberController.dispose();
    _accountNumberController.dispose();
    _confirmAccountNumberController.dispose();
    super.dispose();
  }

  void _handleAddBank() {
    if (_formKey.currentState!.validate()) {
      final source = FundingSource(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        type: FundingSourceType.bankAccount,
        displayName: _accountNameController.text,
        lastFour: _accountNumberController.text.substring(_accountNumberController.text.length - 4),
      );
      ref.read(fundingServiceProvider.notifier).addFundingSource(source);
      context.pop();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Bank account added successfully!')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return AppScaffold(
      title: 'Link Bank Account',
      scrollable: true,
      body: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Bank Account Details',
                  style: TextStyle(
                    fontSize: AppFontSize.f24,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: AppSpace.sm),
                const Text(
                  'Securely link your bank account via Plaid to fund transfers.',
                  style: TextStyle(
                    fontSize: AppFontSize.f14,
                    color: AppColors.textHint,
                  ),
                ),
                const SizedBox(height: AppSpace.xxxl),
                
                // Plaid Link Button (Mock)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(AppSpace.xl),
                  decoration: BoxDecoration(
                    color: AppColors.secondary.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(AppRadius.sm),
                    border: Border.all(
                      color: AppColors.secondary.withValues(alpha: 0.25),
                    ),
                  ),
                  child: Column(
                    children: [
                      const Icon(
                        Icons.account_balance,
                        size: 48,
                        color: AppColors.secondary,
                      ),
                      const SizedBox(height: AppSpace.md),
                      const Text(
                        'Link with Plaid',
                        style: TextStyle(
                          fontSize: AppFontSize.f18,
                          fontWeight: FontWeight.bold,
                          color: AppColors.secondary,
                        ),
                      ),
                      const SizedBox(height: AppSpace.xs),
                      Text(
                        'Securely connect your bank account',
                        style: TextStyle(
                          fontSize: AppFontSize.f12,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: AppSpace.lg),
                      OutlinedButton.icon(
                        onPressed: () {
                          // Mock Plaid link - would integrate actual Plaid SDK
                          _showPlaidMockDialog();
                        },
                        icon: const Icon(Icons.link),
                        label: const Text('Connect Bank'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.secondary,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpace.xxxl),
                const Row(
                  children: [
                    Expanded(child: Divider()),
                    Padding(
                      padding: EdgeInsets.symmetric(horizontal: AppSpace.lg),
                      child: Text('OR ENTER MANUALLY', style: TextStyle(color: AppColors.textHint)),
                    ),
                    Expanded(child: Divider()),
                  ],
                ),
                const SizedBox(height: AppSpace.xxxl),
                
                // Manual Entry
                AppTextField(
                  controller: _accountNameController,
                  labelText: 'Account Holder Name',
                  prefixIcon: Icons.person_outline,
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'Please enter account holder name';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: AppSpace.lg),
                AppTextField(
                  controller: _routingNumberController,
                  keyboardType: TextInputType.number,
                  maxLength: 9,
                  counterText: '',
                  labelText: 'Routing Number',
                  prefixIcon: Icons.numbers,
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'Please enter routing number';
                    }
                    if (value.length != 9) {
                      return 'Routing number must be 9 digits';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: AppSpace.lg),
                AppTextField(
                  controller: _accountNumberController,
                  keyboardType: TextInputType.number,
                  labelText: 'Account Number',
                  prefixIcon: Icons.account_balance,
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'Please enter account number';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: AppSpace.lg),
                AppTextField(
                  controller: _confirmAccountNumberController,
                  keyboardType: TextInputType.number,
                  labelText: 'Confirm Account Number',
                  prefixIcon: Icons.account_balance,
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'Please confirm account number';
                    }
                    if (value != _accountNumberController.text) {
                      return 'Account numbers do not match';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: AppSpace.xxxl),
                AppButton(
                  label: 'Link Bank Account',
                  onPressed: _handleAddBank,
                ),
              ],
            ),
          ),
    );
  }

  void _showPlaidMockDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Plaid Integration'),
        content: const Text('In production, this would open the Plaid Link modal to securely connect your bank account. For this demo, please enter your bank details manually.'),
        actions: [
          TextButton(
            onPressed: () => context.pop(),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }
}
