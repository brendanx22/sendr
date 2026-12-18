import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/theme/tokens.dart';
import '../../shared/widgets/app_widgets.dart';
import 'funding_service.dart';
import 'funding_source.dart';

class AddCardScreen extends ConsumerStatefulWidget {
  const AddCardScreen({super.key});

  @override
  ConsumerState<AddCardScreen> createState() => _AddCardScreenState();
}

class _AddCardScreenState extends ConsumerState<AddCardScreen> {
  final _formKey = GlobalKey<FormState>();
  final _cardNumberController = TextEditingController();
  final _expiryController = TextEditingController();
  final _cvvController = TextEditingController();
  final _cardNameController = TextEditingController();
  final _zipController = TextEditingController();
  bool _saveCard = true;

  @override
  void dispose() {
    _cardNumberController.dispose();
    _expiryController.dispose();
    _cvvController.dispose();
    _cardNameController.dispose();
    _zipController.dispose();
    super.dispose();
  }

  void _handleAddCard() {
    if (_formKey.currentState!.validate()) {
      final source = FundingSource(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        type: FundingSourceType.card,
        displayName:
            'Card ending in ${_cardNumberController.text.substring(_cardNumberController.text.length - 4)}',
        lastFour: _cardNumberController.text.substring(
          _cardNumberController.text.length - 4,
        ),
      );
      ref.read(fundingServiceProvider.notifier).addFundingSource(source);
      context.pop();
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Card added successfully!')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return AppScaffold(
      title: 'Add Debit Card',
      scrollable: true,
      body: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Card Details',
                  style: TextStyle(fontSize: AppFontSize.f24, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: AppSpace.sm),
                const Text(
                  'Add your debit card to fund transfers instantly.',
                  style: TextStyle(fontSize: AppFontSize.f14, color: AppColors.textHint),
                ),
                const SizedBox(height: AppSpace.xxxl),

                // Card Preview
                Container(
                  width: double.infinity,
                  height: 180,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [
                        AppColors.warmMid,
                        AppColors.warmTransition,
                        AppColors.warmDeep,
                      ],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(AppRadius.card),
                  ),
                  padding: const EdgeInsets.all(AppSpace.xl),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Icon(
                        Icons.credit_card,
                        color: AppColors.textOnDark,
                        size: 32,
                      ),
                      Text(
                        _cardNumberController.text.isNotEmpty
                            ? _formatCardNumber(_cardNumberController.text)
                            : '•••• •••• •••• ••••',
                        style: const TextStyle(
                          color: AppColors.textOnDark,
                          fontSize: AppFontSize.f22,
                          letterSpacing: 2,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Card Holder',
                                style: TextStyle(
                                  color: AppColors.textOnDark,
                                  fontSize: AppFontSize.f10,
                                ),
                              ),
                              const SizedBox(height: AppSpace.xs),
                              Text(
                                _cardNameController.text.toUpperCase(),
                                style: const TextStyle(
                                  color: AppColors.textOnDark,
                                  fontSize: AppFontSize.f14,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Expires',
                                style: TextStyle(
                                  color: AppColors.textOnDark,
                                  fontSize: AppFontSize.f10,
                                ),
                              ),
                              const SizedBox(height: AppSpace.xs),
                              Text(
                                _expiryController.text.isNotEmpty
                                    ? _expiryController.text
                                    : 'MM/YY',
                                style: const TextStyle(
                                  color: AppColors.textOnDark,
                                  fontSize: AppFontSize.f14,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpace.xxxl),

                AppTextField(
                  controller: _cardNumberController,
                  keyboardType: TextInputType.number,
                  maxLength: 19,
                  counterText: '',
                  labelText: 'Card Number',
                  prefixIcon: Icons.credit_card,
                  hintText: '1234 5678 9012 3456',
                  onChanged: (value) {
                    setState(() {});
                  },
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'Please enter card number';
                    }
                    if (value.replaceAll(' ', '').length < 16) {
                      return 'Please enter a valid card number';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: AppSpace.lg),
                Row(
                  children: [
                    Expanded(
                      child: AppTextField(
                        controller: _expiryController,
                        keyboardType: TextInputType.number,
                        maxLength: 5,
                        counterText: '',
                        labelText: 'MM/YY',
                        hintText: '12/25',
                        validator: (value) {
                          if (value == null || value.isEmpty) {
                            return 'Required';
                          }
                          return null;
                        },
                      ),
                    ),
                    const SizedBox(width: AppSpace.lg),
                    Expanded(
                      child: AppTextField(
                        controller: _cvvController,
                        keyboardType: TextInputType.number,
                        maxLength: 4,
                        obscureText: true,
                        counterText: '',
                        labelText: 'CVV',
                        hintText: '123',
                        validator: (value) {
                          if (value == null || value.isEmpty) {
                            return 'Required';
                          }
                          if (value.length < 3) {
                            return 'Invalid CVV';
                          }
                          return null;
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpace.lg),
                AppTextField(
                  controller: _cardNameController,
                  labelText: 'Cardholder Name',
                  prefixIcon: Icons.person_outline,
                  textCapitalization: TextCapitalization.characters,
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'Please enter cardholder name';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: AppSpace.lg),
                AppTextField(
                  controller: _zipController,
                  keyboardType: TextInputType.number,
                  maxLength: 5,
                  counterText: '',
                  labelText: 'ZIP Code',
                  prefixIcon: Icons.location_on_outlined,
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'Please enter ZIP code';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: AppSpace.lg),
                Row(
                  children: [
                    Checkbox(
                      value: _saveCard,
                      onChanged: (value) {
                        setState(() {
                          _saveCard = value ?? true;
                        });
                      },
                    ),
                    Expanded(
                      child: GestureDetector(
                        onTap: () {
                          setState(() {
                            _saveCard = !_saveCard;
                          });
                        },
                        child: const Text('Save card for future transfers'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpace.xxxl),
                AppButton(
                  label: 'Add Card',
                  onPressed: _handleAddCard,
                ),
                const SizedBox(height: AppSpace.lg),
                Center(
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(
                        Icons.lock,
                        size: 16,
                        color: AppColors.textHint,
                      ),
                      const SizedBox(width: AppSpace.sm),
                      Text(
                        'Secured by 256-bit encryption',
                        style: TextStyle(
                          fontSize: AppFontSize.f12,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
    );
  }

  String _formatCardNumber(String number) {
    final cleaned = number.replaceAll(' ', '');
    if (cleaned.length >= 16) {
      return '${cleaned.substring(0, 4)} ${cleaned.substring(4, 8)} ${cleaned.substring(8, 12)} ${cleaned.substring(12, 16)}';
    }
    return cleaned;
  }
}
