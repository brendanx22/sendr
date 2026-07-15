import 'package:flutter/material.dart';
import '../../shared/theme/app_theme.dart';
import '../../shared/ui/sendr_ui.dart';

class FeeComparisonWidget extends StatelessWidget {
  final double amount;

  const FeeComparisonWidget({super.key, required this.amount});

  @override
  Widget build(BuildContext context) {
    return SendrSurfaceCard(
      padding: const EdgeInsets.all(18),
      child: Padding(
        padding: EdgeInsets.zero,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(Icons.receipt_long_outlined, color: AppTheme.kTeal),
                SizedBox(width: 10),
                Text(
                  'Fee comparison',
                  style: TextStyle(
                    color: AppTheme.textPrimary,
                    fontWeight: FontWeight.w800,
                    fontSize: 16,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            _ComparisonRow(
              provider: 'Sendr',
              fee: '\$0.00',
              color: AppTheme.primaryColor,
              highlighted: true,
            ),
            const Divider(height: 22),
            const _ComparisonRow(
              provider: 'Western Union',
              fee: '\$4.99',
              color: AppTheme.textSecondary,
            ),
            const SizedBox(height: 10),
            const _ComparisonRow(
              provider: 'Typical bank',
              fee: '\$25.00',
              color: AppTheme.textSecondary,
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
                  fontSize: 14,
                  fontWeight: highlighted ? FontWeight.w800 : FontWeight.w600,
                ),
              ),
              if (highlighted) ...[
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: AppTheme.kCoral.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Text(
                    'BEST',
                    style: TextStyle(
                      color: AppTheme.kCoral,
                      fontSize: 10,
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
            fontSize: 14,
            fontWeight: highlighted ? FontWeight.w800 : FontWeight.w600,
          ),
        ),
      ],
    );
  }
}
