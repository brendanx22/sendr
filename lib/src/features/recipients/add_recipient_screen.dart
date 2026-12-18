import 'package:flutter/material.dart';
import '../../core/theme/tokens.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../transfer/corridor_config.dart';
import 'recipient_service.dart';
import 'recipient.dart';

class AddRecipientScreen extends ConsumerStatefulWidget {
  const AddRecipientScreen({super.key});

  @override
  ConsumerState<AddRecipientScreen> createState() => _AddRecipientScreenState();
}

class _AddRecipientScreenState extends ConsumerState<AddRecipientScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _accountNumberController = TextEditingController();
  String? _selectedBank;
  final _confirmAccountNumberController = TextEditingController();
  final _bvnController = TextEditingController();
  final _relationshipController = TextEditingController();

  // Use corridor config for Nigeria
  final _corridorConfig = CorridorConfig.nigeria;

  final List<String> _nigerianBanks = [
    'Access Bank',
    'Citibank',
    'Diamond Bank',
    'Ecobank',
    'Fidelity Bank',
    'First Bank of Nigeria',
    'FCMB',
    'GTBank',
    'Heritage Bank',
    'Keystone Bank',
    'Polaris Bank',
    'Providus Bank',
    'Stanbic IBTC',
    'Sterling Bank',
    'Union Bank',
    'United Bank for Africa',
    'Wema Bank',
    'Zenith Bank',
  ];

  @override
  void dispose() {
    _nameController.dispose();
    _accountNumberController.dispose();
    _confirmAccountNumberController.dispose();
    _bvnController.dispose();
    _relationshipController.dispose();
    super.dispose();
  }

  void _handleAddRecipient() {
    if (_formKey.currentState!.validate()) {
      final recipient = Recipient(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        name: _nameController.text,
        bankName: _selectedBank!,
        accountNumber: _accountNumberController.text,
        bvn: _bvnController.text.isNotEmpty ? _bvnController.text : null,
        country: _corridorConfig.recipientCountry,
        relationship: _relationshipController.text.trim().isEmpty
            ? null
            : _relationshipController.text.trim(),
      );
      ref.read(recipientServiceProvider.notifier).addRecipient(recipient);
      context.pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        bottom: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 460),
            child: Column(
              children: [
                const SizedBox(height: AppSpace.lg),
                const _AddRecipientHeader(),
                const SizedBox(height: AppSpace.twentysix),
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(AppSpace.xxl, 0, AppSpace.xxl, AppSpace.bottomNavClearance),
                    child: Form(
                      key: _formKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const Text(
                            'Recipient Details',
                            style: TextStyle(
                              color: AppColors.textPrimary,
                              fontSize: AppFontSize.f22,
                              fontWeight: FontWeight.w900,
                              height: 1,
                            ),
                          ),
                          const SizedBox(height: AppSpace.sm),
                          const Text(
                            'Add a new recipient to send money to.',
                            style: TextStyle(
                              color: AppColors.textSecondary,
                              fontSize: AppFontSize.f14,
                              fontWeight: FontWeight.w500,
                              height: 1.4,
                            ),
                          ),
                          const SizedBox(height: AppSpace.xxxl),
                          _FormField(
                            controller: _nameController,
                            labelText: 'Recipient Name',
                            hintText: 'Enter full name',
                            icon: Icons.person_outline_rounded,
                            validator: (value) {
                              if (value == null || value.isEmpty) {
                                return 'Please enter recipient name';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: AppSpace.eighteen),
                          _BankDropdown(
                            value: _selectedBank,
                            items: _nigerianBanks,
                            onChanged: (value) {
                              setState(() {
                                _selectedBank = value;
                              });
                            },
                            validator: (value) {
                              if (value == null || value.isEmpty) {
                                return 'Please select a bank';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: AppSpace.eighteen),
                          _FormField(
                            controller: _accountNumberController,
                            labelText: 'Account Number',
                            hintText: '10-digit NUBAN',
                            icon: Icons.numbers_rounded,
                            keyboardType: TextInputType.number,
                            maxLength: 10,
                            validator: (value) {
                              if (value == null || value.isEmpty) {
                                return 'Please enter account number';
                              }
                              if (value.length != 10) {
                                return 'Account number must be 10 digits';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: AppSpace.eighteen),
                          _FormField(
                            controller: _confirmAccountNumberController,
                            labelText: 'Confirm Account Number',
                            hintText: 'Re-enter account number',
                            icon: Icons.numbers_rounded,
                            keyboardType: TextInputType.number,
                            maxLength: 10,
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
                          const SizedBox(height: AppSpace.eighteen),
                          _FormField(
                            controller: _bvnController,
                            labelText: 'BVN (Optional)',
                            hintText: '11-digit BVN',
                            icon: Icons.fingerprint_rounded,
                            keyboardType: TextInputType.number,
                            maxLength: 11,
                            validator: (value) {
                              if (value != null &&
                                  value.isNotEmpty &&
                                  value.length != 11) {
                                return 'BVN must be 11 digits';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: AppSpace.eighteen),
                          _FormField(
                            controller: _relationshipController,
                            labelText: 'Relationship (Optional)',
                            hintText: 'e.g. Family, friend',
                            icon: Icons.people_outline_rounded,
                          ),
                          const SizedBox(height: AppSpace.xxxl),
                          const Text(
                            'Double-check the account details before saving. Transfers sent to the wrong account may not be recoverable.',
                            style: TextStyle(
                              color: AppColors.textSecondary,
                              fontSize: AppFontSize.f13,
                              fontWeight: FontWeight.w600,
                              height: 1.4,
                            ),
                          ),
                          const SizedBox(height: AppSpace.xxxl),
                          _SubmitButton(onPressed: _handleAddRecipient),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _AddRecipientHeader extends StatelessWidget {
  const _AddRecipientHeader();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.xxl),
      child: Stack(
        alignment: Alignment.center,
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: Material(
              color: AppColors.card,
              shape: const CircleBorder(),
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: () => context.pop(),
                child: const SizedBox(
                  width: 58,
                  height: 58,
                  child: Icon(
                    Icons.close_rounded,
                    color: AppColors.primary,
                    size: 28,
                  ),
                ),
              ),
            ),
          ),
          const Text(
            'Add Recipient',
            style: TextStyle(
              color: AppColors.textPrimary,
              fontSize: AppFontSize.f22,
              fontWeight: FontWeight.w900,
              height: 1,
            ),
          ),
        ],
      ),
    );
  }
}

class _FormField extends StatelessWidget {
  final TextEditingController controller;
  final String labelText;
  final String hintText;
  final IconData icon;
  final TextInputType? keyboardType;
  final int? maxLength;
  final String? Function(String?)? validator;

  const _FormField({
    required this.controller,
    required this.labelText,
    required this.hintText,
    required this.icon,
    this.keyboardType,
    this.maxLength,
    this.validator,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.card,
      borderRadius: BorderRadius.circular(AppRadius.xl),
      child: TextFormField(
        controller: controller,
        keyboardType: keyboardType,
        maxLength: maxLength,
        decoration: InputDecoration(
          labelText: labelText,
          hintText: hintText,
          prefixIcon: Icon(icon, color: AppColors.primary),
          counterText: '',
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(AppRadius.xl),
            borderSide: BorderSide.none,
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(AppRadius.xl),
            borderSide: BorderSide.none,
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(AppRadius.xl),
            borderSide: BorderSide(color: AppColors.primary, width: AppSpace.xxs),
          ),
          filled: true,
          fillColor: AppColors.surface,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: AppSpace.eighteen,
            vertical: AppSpace.lg,
          ),
        ),
        style: const TextStyle(
          color: AppColors.textPrimary,
          fontSize: AppFontSize.f16,
          fontWeight: FontWeight.w600,
        ),
        validator: validator,
      ),
    );
  }
}

class _BankDropdown extends StatelessWidget {
  final String? value;
  final List<String> items;
  final ValueChanged<String?> onChanged;
  final String? Function(String?)? validator;

  const _BankDropdown({
    required this.value,
    required this.items,
    required this.onChanged,
    this.validator,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.card,
      borderRadius: BorderRadius.circular(AppRadius.xl),
      child: DropdownButtonFormField<String>(
        initialValue: value,
        decoration: InputDecoration(
          labelText: 'Bank',
          prefixIcon: const Icon(
            Icons.account_balance_outlined,
            color: AppColors.primary,
          ),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(AppRadius.xl),
            borderSide: BorderSide.none,
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(AppRadius.xl),
            borderSide: BorderSide.none,
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(AppRadius.xl),
            borderSide: BorderSide(color: AppColors.primary, width: AppSpace.xxs),
          ),
          filled: true,
          fillColor: AppColors.surface,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: AppSpace.eighteen,
            vertical: AppSpace.lg,
          ),
        ),
        style: const TextStyle(
          color: AppColors.textPrimary,
          fontSize: AppFontSize.f16,
          fontWeight: FontWeight.w600,
        ),
        items: items.map((bank) {
          return DropdownMenuItem(value: bank, child: Text(bank));
        }).toList(),
        onChanged: onChanged,
        validator: validator,
      ),
    );
  }
}

class _SubmitButton extends StatelessWidget {
  final VoidCallback onPressed;

  const _SubmitButton({required this.onPressed});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.primary,
      borderRadius: BorderRadius.circular(AppRadius.xl),
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(AppRadius.xl),
        child: Container(
          height: 56,
          alignment: Alignment.center,
          child: const Text(
            'Add Recipient',
            style: TextStyle(
              color: AppColors.textOnDark,
              fontSize: AppFontSize.f17,
              fontWeight: FontWeight.w800,
              height: 1,
            ),
          ),
        ),
      ),
    );
  }
}
