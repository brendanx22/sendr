import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../shared/theme/app_theme.dart';

class FeeRecord {
  final String id;
  final String description;
  final double feeAmount;
  final DateTime date;
  final String transferId;

  FeeRecord({
    required this.id,
    required this.description,
    required this.feeAmount,
    required this.date,
    required this.transferId,
  });
}

class BillingScreen extends StatefulWidget {
  const BillingScreen({super.key});

  @override
  State<BillingScreen> createState() => _BillingScreenState();
}

class _BillingScreenState extends State<BillingScreen> {
  final List<FeeRecord> _feeRecords = [
    FeeRecord(
      id: '1',
      description: 'Transfer fee - Aisha Bello',
      feeAmount: 5.99,
      date: DateTime.now().subtract(const Duration(hours: 2)),
      transferId: 'TXN-2024-001',
    ),
    FeeRecord(
      id: '2',
      description: 'Transfer fee - Mobile top-up',
      feeAmount: 2.99,
      date: DateTime.now().subtract(const Duration(days: 1)),
      transferId: 'TXN-2024-002',
    ),
    FeeRecord(
      id: '3',
      description: 'Transfer fee - Card funding',
      feeAmount: 3.50,
      date: DateTime.now().subtract(const Duration(days: 3)),
      transferId: 'TXN-2024-003',
    ),
    FeeRecord(
      id: '4',
      description: 'Transfer fee - Recurring send',
      feeAmount: 4.99,
      date: DateTime.now().subtract(const Duration(days: 5)),
      transferId: 'TXN-2024-004',
    ),
    FeeRecord(
      id: '5',
      description: 'Transfer fee - Bank transfer',
      feeAmount: 5.99,
      date: DateTime.now().subtract(const Duration(days: 7)),
      transferId: 'TXN-2024-005',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final totalFees = _feeRecords.fold<double>(0, (sum, record) => sum + record.feeAmount);
    final currencyFormat = NumberFormat.currency(symbol: '\$', decimalDigits: 2);

    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: AppBar(
        backgroundColor: AppTheme.backgroundColor,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back_rounded,
            color: AppTheme.textPrimary,
            size: 28,
          ),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Billing & Fees',
          style: TextStyle(
            color: AppTheme.textPrimary,
            fontSize: 20,
            fontWeight: FontWeight.w900,
          ),
        ),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(
              Icons.download_rounded,
              color: AppTheme.primaryColor,
            ),
            onPressed: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Exporting fees history...')),
              );
            },
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            // Summary Card
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
              child: Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [AppTheme.primaryColor, AppTheme.primaryDark],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(24),
                  boxShadow: [
                    BoxShadow(
                      color: AppTheme.primaryColor.withValues(alpha: 0.15),
                      blurRadius: 20,
                      offset: const Offset(0, 10),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Total Fees (This Month)',
                      style: TextStyle(
                        color: Color(0xD9FFFFFF),
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      currencyFormat.format(totalFees),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 36,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '${_feeRecords.length} transactions',
                      style: const TextStyle(
                        color: Color(0xC7FFFFFF),
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // Fee History List
            Expanded(
              child: ListView.separated(
                padding: const EdgeInsets.fromLTRB(24, 0, 24, 32),
                itemCount: _feeRecords.length,
                separatorBuilder: (_, _) => const SizedBox(height: 12),
                itemBuilder: (context, index) {
                  final record = _feeRecords[index];
                  return _FeeTile(record: record);
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FeeTile extends StatelessWidget {
  final FeeRecord record;

  const _FeeTile({required this.record});

  @override
  Widget build(BuildContext context) {
    final currencyFormat = NumberFormat.currency(symbol: '\$', decimalDigits: 2);
    final dateFormat = DateFormat('MMM d, yyyy');

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppTheme.dividerColor),
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: AppTheme.errorColor.withValues(alpha: 0.10),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.receipt_long_rounded,
              color: AppTheme.errorColor,
              size: 24,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  record.description,
                  style: const TextStyle(
                    color: AppTheme.textPrimary,
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  dateFormat.format(record.date),
                  style: const TextStyle(
                    color: AppTheme.textSecondary,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'ID: ${record.transferId}',
                  style: const TextStyle(
                    color: AppTheme.textSecondary,
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Text(
            currencyFormat.format(record.feeAmount),
            style: const TextStyle(
              color: AppTheme.textPrimary,
              fontSize: 18,
              fontWeight: FontWeight.w900,
            ),
          ),
        ],
      ),
    );
  }
}
