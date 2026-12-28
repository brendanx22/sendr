import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/network/api_client.dart';
import '../../core/theme/tokens.dart';
import '../../shared/widgets/app_widgets.dart';
import 'funding_service.dart';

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
  final _postcodeController = TextEditingController();
  bool _saveCard = true;
  bool _submitting = false;

  @override
  void dispose() {
    _cardNumberController.dispose();
    _expiryController.dispose();
    _cvvController.dispose();
    _cardNameController.dispose();
    _postcodeController.dispose();
    super.dispose();
  }

  Future<void> _handleAddCard() async {
    if (_submitting || !_formKey.currentState!.validate()) return;
    final cleanedCard = _cardNumberController.text.replaceAll(
      RegExp(r'\D'),
      '',
    );
    final lastFour = cleanedCard.substring(cleanedCard.length - 4);
    final expiryParts = _expiryController.text.trim().split('/');
    final month = int.tryParse(expiryParts.firstOrNull ?? '') ?? 12;
    final rawYear = int.tryParse(expiryParts.length > 1 ? expiryParts[1] : '') ?? 28;
    final year = rawYear < 100 ? 2000 + rawYear : rawYear;

    setState(() => _submitting = true);
    try {
      await ref
          .read(fundingServiceProvider.notifier)
          .addCardSource(
            label: '${_cardNameController.text.trim()} (••$lastFour)',
            lastFour: lastFour,
            expiryMonth: month.clamp(1, 12),
            expiryYear: year.clamp(2025, 2050),
            institution: 'UK Debit Card',
          );
      if (!mounted) return;
      context.pop();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Simulated debit card added!')),
      );
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message)),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not add card: $e')),
      );
    } finally {
      if (mounted) setState(() => _submitting = false);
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
                        hintText: '08/28',
                        validator: (value) {
                          final v = (value ?? '').trim();
                          final match = RegExp(r'^(\d{2})/(\d{2})$').firstMatch(v);
                          if (match == null) {
                            return 'Use MM/YY';
                          }
                          final m = int.parse(match.group(1)!);
                          if (m < 1 || m > 12) return 'Invalid month';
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
                  controller: _postcodeController,
                  textCapitalization: TextCapitalization.characters,
                  maxLength: 10,
                  counterText: '',
                  labelText: 'UK Billing Postcode',
                  hintText: 'SW1A 1AA',
                  prefixIcon: Icons.location_on_outlined,
                  validator: (value) {
                    if (value == null || value.trim().length < 4) {
                      return 'Please enter your billing postcode';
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
                  label: _submitting ? 'Saving...' : 'Add Card',
                  onPressed: _submitting ? null : _handleAddCard,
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
