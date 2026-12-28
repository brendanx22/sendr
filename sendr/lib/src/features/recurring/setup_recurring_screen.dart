import 'package:flutter/material.dart';
import '../../core/theme/tokens.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../core/config/corridors.dart';
import '../../core/money/money.dart';
import '../../core/network/api_client.dart';
import '../recipients/recipient_service.dart';
import '../recipients/recipient.dart';
import 'recurring_service.dart';
import '../../shared/ui/sendr_ui.dart';
import '../../shared/widgets/app_widgets.dart';
import 'recurring_transfer.dart';

class SetupRecurringScreen extends ConsumerStatefulWidget {
  final RecurringTransfer? existingTransfer;

  const SetupRecurringScreen({super.key, this.existingTransfer});

  @override
  ConsumerState<SetupRecurringScreen> createState() =>
      _SetupRecurringScreenState();
}

class _SetupRecurringScreenState extends ConsumerState<SetupRecurringScreen> {
  final _formKey = GlobalKey<FormState>();
  final _amountController = TextEditingController(text: '100.00');
  Recipient? _selectedRecipient;
  RecurringFrequency _frequency = RecurringFrequency.monthly;
  DateTime _startDate = DateTime.now();
  bool _submitting = false;

  bool get _isEditing => widget.existingTransfer != null;

  @override
  void initState() {
    super.initState();
    final existing = widget.existingTransfer;
    if (existing != null) {
      _selectedRecipient = existing.recipient;
      _amountController.text = existing.sendAmount.majorUnits.toStringAsFixed(2);
      _frequency = existing.frequency;
      _startDate = existing.startDate;
    }
  }

  @override
  void dispose() {
    _amountController.dispose();
    super.dispose();
  }

  Future<void> _handleSetup() async {
    if (_submitting) return;
    if (!_formKey.currentState!.validate() || _selectedRecipient == null) {
      return;
    }

    final corridor = kCorridors.first;
    final parsed = Money.parse(_amountController.text, corridor.sendCurrency);
    if (parsed == null) return;

    setState(() => _submitting = true);
    try {
      final notifier = ref.read(recurringServiceProvider.notifier);
      if (_isEditing) {
        final updated = widget.existingTransfer!.copyWith(
          recipient: _selectedRecipient!,
          sendAmount: parsed,
          frequency: _frequency,
          startDate: _startDate,
        );
        await notifier.updateTransfer(updated);
      } else {
        final transfer = RecurringTransfer(
          id: DateTime.now().millisecondsSinceEpoch.toString(),
          recipient: _selectedRecipient!,
          sendAmount: parsed,
          destinationCurrency: corridor.receiveCurrency,
          frequency: _frequency,
          startDate: _startDate,
          isSimulated: true,
        );
        await notifier.addTransfer(transfer);
      }
      if (!mounted) return;
      context.pop();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _isEditing
                ? 'Recurring transfer updated!'
                : 'Recurring transfer set up successfully!',
          ),
        ),
      );
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message)),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not save recurring transfer: $e')),
      );
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final recipients = ref.watch(recipientsListProvider).valueOrNull ?? const <Recipient>[];
    final corridor = kCorridors.first;
    final matchedInitialRecipient = _selectedRecipient == null
        ? null
        : recipients.where((r) => r.id == _selectedRecipient!.id).firstOrNull;

    return AppScaffold(
      title: _isEditing ? 'Edit Recurring' : 'Set Up Recurring',
      scrollable: true,
      padding: const EdgeInsets.fromLTRB(AppSpace.xl, AppSpace.xl, AppSpace.xl, AppSpace.xxxl),
      leading: SendrHeroIconButton(
        icon: Icons.close_rounded,
        tooltip: 'Close',
        onTap: () => context.pop(),
      ),
      body: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'Recurring Transfer Details',
                  style: TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: AppFontSize.f22,
                    fontWeight: FontWeight.w900,
                    height: 1.1,
                  ),
                ),
                const SizedBox(height: AppSpace.sm),
                const Text(
                  'Set up automatic transfers to send money regularly.',
                  style: TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: AppFontSize.f14,
                    fontWeight: FontWeight.w500,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: AppSpace.xxxl),

                // Recipient Selection
                const Text(
                  'Recipient',
                  style: TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: AppFontSize.f16,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: AppSpace.ten),
                if (recipients.isEmpty)
                  Material(
                    color: AppColors.card,
                    borderRadius: BorderRadius.circular(AppRadius.xl),
                    child: ListTile(
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(AppRadius.xl),
                      ),
                      leading: const Icon(
                        Icons.person_add_outlined,
                        color: AppColors.primary,
                      ),
                      title: const Text(
                        'Add a recipient first',
                        style: TextStyle(
                          color: AppColors.textPrimary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      trailing: const Icon(
                        Icons.chevron_right_rounded,
                        color: AppColors.textSecondary,
                      ),
                      onTap: () => context.push('/add-recipient'),
                    ),
                  )
                else
                  Material(
                    color: AppColors.card,
                    borderRadius: BorderRadius.circular(AppRadius.xl),
                    child: DropdownButtonFormField<Recipient>(
                      dropdownColor: AppColors.card,
                      borderRadius: BorderRadius.circular(AppRadius.xl),
                      initialValue: matchedInitialRecipient,
                      decoration: InputDecoration(
                        hintText: 'Select recipient',
                        prefixIcon: const Icon(
                          Icons.person_outline,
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
                          borderSide: const BorderSide(
                            color: AppColors.primary,
                            width: AppSpace.xxs,
                          ),
                        ),
                        filled: true,
                        fillColor: AppColors.surfaceSoft,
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
                      items: recipients.map((recipient) {
                        return DropdownMenuItem(
                          value: recipient,
                          child: Text(
                            '${recipient.name} (${recipient.bankName})',
                          ),
                        );
                      }).toList(),
                      onChanged: (value) {
                        setState(() {
                          _selectedRecipient = value;
                        });
                      },
                      validator: (value) {
                        if (value == null) {
                          return 'Please select a recipient';
                        }
                        return null;
                      },
                    ),
                  ),
                const SizedBox(height: AppSpace.xxl),

                // Amount
                const Text(
                  'Amount',
                  style: TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: AppFontSize.f16,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: AppSpace.ten),
                Material(
                  color: AppColors.card,
                  borderRadius: BorderRadius.circular(AppRadius.xl),
                  child: TextFormField(
                    controller: _amountController,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: InputDecoration(
                      labelText: 'Amount (${corridor.sendCurrency})',
                      prefixText: '£ ',
                      prefixStyle: const TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: AppFontSize.f16,
                        fontWeight: FontWeight.w700,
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
                        borderSide: const BorderSide(
                          color: AppColors.primary,
                          width: AppSpace.xxs,
                        ),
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
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Please enter an amount';
                      }
                      final money = Money.parse(value, corridor.sendCurrency);
                      if (money == null || !money.isPositive) {
                        return 'Please enter a valid amount';
                      }
                      if (money < corridor.minSend) {
                        return 'Minimum amount is ${corridor.minSend.formatSymbol()}';
                      }
                      if (money > corridor.maxSendPerTransfer) {
                        return 'Maximum amount is ${corridor.maxSendPerTransfer.formatSymbol()}';
                      }
                      return null;
                    },
                  ),
                ),
                const SizedBox(height: AppSpace.xxl),

                // Frequency
                const Text(
                  'Frequency',
                  style: TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: AppFontSize.f16,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: AppSpace.ten),
                Row(
                  children: [
                    Expanded(
                      child: _FrequencyOption(
                        label: 'Weekly',
                        icon: Icons.calendar_view_week_rounded,
                        isSelected: _frequency == RecurringFrequency.weekly,
                        onTap: () => setState(
                          () => _frequency = RecurringFrequency.weekly,
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSpace.lg),
                    Expanded(
                      child: _FrequencyOption(
                        label: 'Monthly',
                        icon: Icons.calendar_view_month_rounded,
                        isSelected: _frequency == RecurringFrequency.monthly,
                        onTap: () => setState(
                          () => _frequency = RecurringFrequency.monthly,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpace.xxl),

                // Start Date
                const Text(
                  'Start Date',
                  style: TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: AppFontSize.f16,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: AppSpace.ten),
                InkWell(
                  onTap: () async {
                    final date = await showDatePicker(
                      context: context,
                      initialDate: _startDate,
                      firstDate: DateTime.now(),
                      lastDate: DateTime.now().add(const Duration(days: 365)),
                    );
                    if (date != null) {
                      setState(() {
                        _startDate = date;
                      });
                    }
                  },
                  borderRadius: BorderRadius.circular(AppRadius.xl),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpace.eighteen,
                      vertical: AppSpace.lg,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceSoft,
                      borderRadius: BorderRadius.circular(AppRadius.xl),
                      border: Border.all(color: AppColors.warmLineSoft),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.calendar_today_outlined,
                          color: AppColors.primary,
                          size: 20,
                        ),
                        const SizedBox(width: AppSpace.md),
                        Text(
                          DateFormat.yMMMd().format(_startDate),
                          style: const TextStyle(
                            color: AppColors.textPrimary,
                            fontSize: AppFontSize.f16,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const Spacer(),
                        const Icon(
                          Icons.chevron_right_rounded,
                          color: AppColors.textSecondary,
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: AppSpace.xxxl),

                // Info Card
                Container(
                  decoration: BoxDecoration(
                    color: AppColors.surfaceMuted.withValues(alpha: 0.3),
                    borderRadius: BorderRadius.circular(AppRadius.xl),
                    border: Border.all(
                      color: AppColors.primary.withValues(alpha: 0.15),
                    ),
                  ),
                  child: const Padding(
                    padding: EdgeInsets.all(AppSpace.xl),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(
                              Icons.info_outline_rounded,
                              color: AppColors.primary,
                            ),
                            SizedBox(width: AppSpace.ten),
                            Text(
                              'Important Information',
                              style: TextStyle(
                                fontWeight: FontWeight.w800,
                                color: AppColors.primary,
                                fontSize: AppFontSize.f15,
                              ),
                            ),
                          ],
                        ),
                        SizedBox(height: AppSpace.fourteen),
                        Text(
                          '• Exchange rates are locked at the time of each transfer',
                          style: TextStyle(
                            fontSize: AppFontSize.f13,
                            color: AppColors.textSecondary,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        SizedBox(height: AppSpace.six),
                        Text(
                          '• You will be notified before each transfer is processed',
                          style: TextStyle(
                            fontSize: AppFontSize.f13,
                            color: AppColors.textSecondary,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        SizedBox(height: AppSpace.six),
                        Text(
                          '• You can pause or cancel recurring transfers at any time',
                          style: TextStyle(
                            fontSize: AppFontSize.f13,
                            color: AppColors.textSecondary,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: AppSpace.xxxl),

                // Setup / Update Button
                _SubmitButton(
                  onPressed: _handleSetup,
                  label: _submitting
                      ? 'Saving...'
                      : (_isEditing
                            ? 'Save Recurring Transfer'
                            : 'Set Up Recurring Transfer'),
                ),
              ],
            ),
          ),
    );
  }
}

class _FrequencyOption extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool isSelected;
  final VoidCallback onTap;

  const _FrequencyOption({
    required this.label,
    required this.icon,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: isSelected ? AppColors.primary : AppColors.surfaceSoft,
      borderRadius: BorderRadius.circular(AppRadius.pill),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.pill),
        child: Container(
          height: 54,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadius.pill),
            border: Border.all(
              color: isSelected ? Colors.transparent : AppColors.warmLineSoft,
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                color: isSelected ? AppColors.card : AppColors.textPrimary,
                size: 20,
              ),
              const SizedBox(width: AppSpace.ten),
              Text(
                label,
                style: TextStyle(
                  color: isSelected ? AppColors.card : AppColors.textPrimary,
                  fontSize: AppFontSize.f15,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SubmitButton extends StatelessWidget {
  final VoidCallback onPressed;
  final String label;

  const _SubmitButton({required this.onPressed, required this.label});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.primary,
      borderRadius: BorderRadius.circular(AppRadius.pill),
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(AppRadius.pill),
        child: Container(
          height: 56,
          alignment: Alignment.center,
          child: Text(
            label,
            style: const TextStyle(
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
