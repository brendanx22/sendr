import 'package:flutter/material.dart';
import '../../core/theme/tokens.dart';
import 'package:intl/intl.dart';
import '../../shared/widgets/app_widgets.dart';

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

    return AppScaffold(
      title: 'Billing & Fees',
      titleStyle: const TextStyle(
        color: AppColors.textPrimary,
        fontSize: AppFontSize.f20,
        fontWeight: FontWeight.w900,
      ),
      padding: EdgeInsets.zero,
      actions: [
        IconButton(
          icon: const Icon(Icons.download_rounded, color: AppColors.primary),
          onPressed: () {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Exporting fees history...')),
            );
          },
        ),
      ],
      body: Column(
          children: [
            // Summary Card
            Padding(
              padding: const EdgeInsets.fromLTRB(AppSpace.xxl, AppSpace.sm, AppSpace.xxl, AppSpace.xxl),
              child: Container(
                padding: const EdgeInsets.all(AppSpace.xxl),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [AppColors.primary, AppColors.primaryDark],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(AppRadius.card),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.primary.withValues(alpha: 0.15),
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
                        color: AppColors.textOnDarkBright,
                        fontSize: AppFontSize.f14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: AppSpace.md),
                    Text(
                      currencyFormat.format(totalFees),
                      style: const TextStyle(
                        color: AppColors.textOnDark,
                        fontSize: AppFontSize.f36,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: AppSpace.sm),
                    Text(
                      '${_feeRecords.length} transactions',
                      style: const TextStyle(
                        color: AppColors.textOnDarkLight,
                        fontSize: AppFontSize.f13,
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
                padding: const EdgeInsets.fromLTRB(AppSpace.xxl, 0, AppSpace.xxl, AppSpace.xxxl),
                itemCount: _feeRecords.length,
                separatorBuilder: (_, _) => const SizedBox(height: AppSpace.md),
                itemBuilder: (context, index) {
                  final record = _feeRecords[index];
                  return _FeeTile(record: record);
                },
              ),
            ),
          ],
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
      padding: const EdgeInsets.all(AppSpace.xl),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(AppRadius.xl),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: AppColors.error.withValues(alpha: 0.10),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.receipt_long_rounded,
              color: AppColors.error,
              size: 24,
            ),
          ),
          const SizedBox(width: AppSpace.lg),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  record.description,
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: AppFontSize.f15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: AppSpace.xs),
                Text(
                  dateFormat.format(record.date),
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: AppFontSize.f12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: AppSpace.xs),
                Text(
                  'ID: ${record.transferId}',
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: AppFontSize.f11,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpace.md),
          Text(
            currencyFormat.format(record.feeAmount),
            style: const TextStyle(
              color: AppColors.textPrimary,
              fontSize: AppFontSize.f18,
              fontWeight: FontWeight.w900,
            ),
          ),
        ],
      ),
    );
  }
}
