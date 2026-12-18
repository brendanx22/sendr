import 'package:flutter/material.dart';
import '../../core/theme/tokens.dart';
import '../../shared/ui/sendr_ui.dart';

class FeeComparisonWidget extends StatelessWidget {
  final double amount;

  const FeeComparisonWidget({super.key, required this.amount});

  @override
  Widget build(BuildContext context) {
    return SendrSurfaceCard(
      padding: const EdgeInsets.all(AppSpace.eighteen),
      child: Padding(
        padding: EdgeInsets.zero,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(Icons.receipt_long_outlined, color: AppColors.primary),
                SizedBox(width: AppSpace.ten),
                Text(
                  'Fee comparison',
                  style: TextStyle(
                    color: AppColors.textPrimary,
                    fontWeight: FontWeight.w800,
                    fontSize: AppFontSize.f16,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpace.fourteen),
            _ComparisonRow(
              provider: 'Sendr',
              fee: '\$0.00',
              color: AppColors.primary,
              highlighted: true,
            ),
            const Divider(height: AppSpace.twentytwo),
            const _ComparisonRow(
              provider: 'Western Union',
              fee: '\$4.99',
              color: AppColors.textSecondary,
            ),
            const SizedBox(height: AppSpace.ten),
            const _ComparisonRow(
              provider: 'Typical bank',
              fee: '\$25.00',
              color: AppColors.textSecondary,
            ),
          ],
        ),
      ),
    );
  }
}

class _ComparisonRow extends StatelessWidget {
  final String provider;
  final String fee;
  final Color color;
  final bool highlighted;

  const _ComparisonRow({
    required this.provider,
    required this.fee,
    required this.color,
    this.highlighted = false,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Row(
            children: [
              Text(
                provider,
                style: TextStyle(
                  color: color,
                  fontSize: AppFontSize.f14,
                  fontWeight: highlighted ? FontWeight.w800 : FontWeight.w600,
                ),
              ),
              if (highlighted) ...[
                const SizedBox(width: AppSpace.sm),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpace.sm,
                    vertical: AppSpace.xs,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.secondary.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(AppRadius.xs),
                  ),
                  child: const Text(
                    'BEST',
                    style: TextStyle(
                      color: AppColors.secondary,
                      fontSize: AppFontSize.f10,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
        Text(
          fee,
          style: TextStyle(
            color: color,
            fontSize: AppFontSize.f14,
            fontWeight: highlighted ? FontWeight.w800 : FontWeight.w600,
          ),
        ),
      ],
    );
  }
}
