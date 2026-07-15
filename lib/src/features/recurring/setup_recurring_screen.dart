import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../recipients/recipient_service.dart';
import '../recipients/recipient.dart';
import 'recurring_service.dart';
import 'recurring_transfer.dart';

class SetupRecurringScreen extends ConsumerStatefulWidget {
  const SetupRecurringScreen({super.key});

  @override
  ConsumerState<SetupRecurringScreen> createState() =>
      _SetupRecurringScreenState();
}

class _SetupRecurringScreenState extends ConsumerState<SetupRecurringScreen> {
  final _formKey = GlobalKey<FormState>();
  final _amountController = TextEditingController(text: '100');
  Recipient? _selectedRecipient;
  RecurringFrequency _frequency = RecurringFrequency.monthly;
  DateTime _startDate = DateTime.now();

  @override
  void dispose() {
    _amountController.dispose();
    super.dispose();
  }

  void _handleSetup() {
    if (_formKey.currentState!.validate() && _selectedRecipient != null) {
      final transfer = RecurringTransfer(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        recipient: _selectedRecipient!,
        amount: double.tryParse(_amountController.text) ?? 0,
        frequency: _frequency,
        startDate: _startDate,
      );
      ref.read(recurringServiceProvider.notifier).addTransfer(transfer);
      context.pop();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Recurring transfer set up successfully!'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final recipients = ref.watch(recipientServiceProvider);

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.close),
          onPressed: () => context.pop(),
        ),
        title: const Text('Set Up Recurring Transfer'),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Recurring Transfer Details',
                  style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Set up automatic transfers to send money regularly.',
                  style: TextStyle(fontSize: 14, color: Colors.grey),
                ),
                const SizedBox(height: 32),

                // Recipient Selection
                const Text(
                  'Recipient',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 8),
                if (recipients.isEmpty)
                  Card(
                    child: ListTile(
                      leading: const Icon(Icons.person_add_outlined),
                      title: const Text('Add a recipient first'),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => context.push('/add-recipient'),
                    ),
                  )
                else
                  DropdownButtonFormField<Recipient>(
                    initialValue: _selectedRecipient,
                    decoration: const InputDecoration(
                      hintText: 'Select recipient',
                      prefixIcon: Icon(Icons.person_outline),
                    ),
                    items: recipients.map((recipient) {
                      return DropdownMenuItem(
                        value: recipient,
                        child: Text(
                          '${recipient.name} - ${recipient.bankName}',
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
                const SizedBox(height: 24),

                // Amount
                const Text(
                  'Amount',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _amountController,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Amount (USD)',
                    prefixText: '\$ ',
                    hintText: 'Enter amount',
                  ),
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'Please enter an amount';
                    }
                    final amount = double.tryParse(value);
                    if (amount == null || amount <= 0) {
                      return 'Please enter a valid amount';
                    }
                    if (amount < 10) {
                      return 'Minimum amount is \$10';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 24),

                // Frequency
                const Text(
                  'Frequency',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 8),
                SegmentedButton<RecurringFrequency>(
                  segments: const [
                    ButtonSegment(
                      value: RecurringFrequency.weekly,
                      label: Text('Weekly'),
                      icon: Icon(Icons.calendar_view_week),
                    ),
                    ButtonSegment(
                      value: RecurringFrequency.monthly,
                      label: Text('Monthly'),
                      icon: Icon(Icons.calendar_view_month),
                    ),
                  ],
                  selected: {_frequency},
                  onSelectionChanged: (Set<RecurringFrequency> selected) {
                    setState(() {
                      _frequency = selected.first;
                    });
                  },
                ),
                const SizedBox(height: 24),

                // Start Date
                const Text(
                  'Start Date',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 8),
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
                  child: Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      border: Border.all(color: Colors.grey.shade300),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.calendar_today),
                        const SizedBox(width: 12),
                        Text(
                          DateFormat.yMMMd().format(_startDate),
                          style: const TextStyle(fontSize: 16),
                        ),
                        const Spacer(),
                        const Icon(Icons.chevron_right),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 32),

                // Info Card
                Card(
                  color: Colors.blue.shade50,
                  child: const Padding(
                    padding: EdgeInsets.all(16.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(Icons.info_outline, color: Colors.blue),
                            SizedBox(width: 8),
                            Text(
                              'Important Information',
                              style: TextStyle(
                                fontWeight: FontWeight.w600,
                                color: Colors.blue,
                              ),
                            ),
                          ],
                        ),
                        SizedBox(height: 12),
                        Text(
                          '• Exchange rates are locked at the time of each transfer',
                          style: TextStyle(fontSize: 13, color: Colors.blue),
                        ),
                        SizedBox(height: 4),
                        Text(
                          '• You will be notified before each transfer is processed',
                          style: TextStyle(fontSize: 13, color: Colors.blue),
                        ),
                        SizedBox(height: 4),
                        Text(
                          '• You can pause or cancel recurring transfers at any time',
                          style: TextStyle(fontSize: 13, color: Colors.blue),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 32),

                // Setup Button
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: _handleSetup,
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                    ),
                    child: const Text('Set Up Recurring Transfer'),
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
