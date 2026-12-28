import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../core/config/app_config.dart';
import '../../core/theme/tokens.dart';
import '../../shared/ui/sendr_ui.dart';
import '../../shared/widgets/app_widgets.dart';
import '../transfer/data/transfer_models.dart';
import '../transfer/data/transfer_service.dart';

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

class BillingScreen extends ConsumerStatefulWidget {
  const BillingScreen({super.key});

  @override
  ConsumerState<BillingScreen> createState() => _BillingScreenState();
}

class _BillingScreenState extends ConsumerState<BillingScreen> {
  bool _isLoading = false;
  late List<FeeRecord> _feeRecords = [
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
  void initState() {
    super.initState();
    if (ref.read(useBackendApiProvider)) {
      _feeRecords = const [];
      _isLoading = true;
    }
    Future.microtask(_loadFeeHistory);
  }

  Future<void> _loadFeeHistory() async {
    if (!ref.read(useBackendApiProvider)) return;
    try {
      final transfers = await ref.read(transferServiceProvider).list();
      if (!mounted) return;
      setState(() {
        _feeRecords = [
          for (final t in transfers)
            if (t.status != TransferStatus.cancelled)
              FeeRecord(
                id: t.id,
                description: 'Transfer fee - ${t.recipientName}',
                feeAmount: t.fee.majorUnits,
                date: t.createdAt,
                transferId: t.reference,
              ),
        ];
      });
    } catch (_) {
      // Keep empty/previous fee history on transient offline failure.
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final totalFees = _feeRecords.fold<double>(0, (sum, record) => sum + record.feeAmount);
    final currencyFormat = NumberFormat.currency(symbol: '£', decimalDigits: 2);

    return AppScaffold(
      title: 'Billing & Fees',
      padding: EdgeInsets.zero,
      actions: [
        SendrHeroIconButton(
          icon: Icons.download_rounded,
          tooltip: 'Export',
          onTap: () {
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
              child: _isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : _feeRecords.isEmpty
                  ? const Center(
                      child: Padding(
                        padding: EdgeInsets.all(AppSpace.xxl),
                        child: Text(
                          'No transfer fees recorded yet.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: AppFontSize.f14,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(
                        AppSpace.xxl,
                        0,
                        AppSpace.xxl,
                        AppSpace.xxxl,
                      ),
                      itemCount: _feeRecords.length,
                      separatorBuilder: (_, _) =>
                          const SizedBox(height: AppSpace.md),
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
    final currencyFormat = NumberFormat.currency(symbol: '£', decimalDigits: 2);
    final dateFormat = DateFormat('MMM d, yyyy');

    return Container(
      padding: const EdgeInsets.all(AppSpace.xl),
      decoration: BoxDecoration(
        color: AppColors.surfaceSoft,
        borderRadius: BorderRadius.circular(AppRadius.xl),
        border: Border.all(color: AppColors.warmLineSoft),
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
