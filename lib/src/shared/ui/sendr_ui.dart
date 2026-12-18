import 'package:flutter/material.dart';
import '../../core/theme/tokens.dart';

class SendrLogoBadge extends StatelessWidget {
  final double size;
  final Color backgroundColor;
  final Color strokeColor;
  final bool showWordmark;

  const SendrLogoBadge({
    super.key,
    this.size = 56,
    this.backgroundColor = AppColors.primary,
    this.strokeColor = AppColors.textOnDark,
    this.showWordmark = false,
  });

  @override
  Widget build(BuildContext context) {
    final badge = Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(size * 0.32),
        boxShadow: AppShadows.card,
      ),
      child: CustomPaint(
        painter: _SendrLogoPainter(strokeColor: strokeColor),
      ),
    );

    if (!showWordmark) {
      return badge;
    }

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        badge,
        const SizedBox(width: AppSpace.md),
        const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'sendr',
              style: TextStyle(
                color: AppColors.textPrimary,
                fontSize: AppFontSize.f22,
                fontWeight: FontWeight.w900,
                letterSpacing: -0.4,
              ),
            ),
            SizedBox(height: AppSpace.xxs),
            Text(
              'FAST CROSS-BORDER PAYMENTS',
              style: TextStyle(
                color: AppColors.textSecondary,
                fontSize: AppFontSize.f10,
                fontWeight: FontWeight.w700,
                letterSpacing: 1.1,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class SendrSurfaceCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color? color;
  final BorderRadius? borderRadius;

  const SendrSurfaceCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(AppSpace.xl),
    this.color,
    this.borderRadius,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: color ?? AppColors.card,
        borderRadius: borderRadius ?? BorderRadius.circular(AppRadius.card),
        border: Border.all(color: AppColors.borderStrong),
        boxShadow: AppShadows.cardSoft,
      ),
      child: Padding(padding: padding, child: child),
    );
  }
}

class SendrSectionTitle extends StatelessWidget {
  final String title;
  final String? actionLabel;
  final VoidCallback? onActionTap;

  const SendrSectionTitle({
    super.key,
    required this.title,
    this.actionLabel,
    this.onActionTap,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            title,
            style: Theme.of(context).textTheme.headlineSmall,
          ),
        ),
        if (actionLabel != null && onActionTap != null)
          TextButton(
            onPressed: onActionTap,
            child: Text(actionLabel!),
          ),
      ],
    );
  }
}

class SendrInfoRow extends StatelessWidget {
  final String label;
  final String value;
  final Color? valueColor;
  final bool emphasize;

  const SendrInfoRow({
    super.key,
    required this.label,
    required this.value,
    this.valueColor,
    this.emphasize = false,
  });

  @override
  Widget build(BuildContext context) {
    final valueStyle = Theme.of(context).textTheme.titleMedium?.copyWith(
      fontWeight: emphasize ? FontWeight.w800 : FontWeight.w700,
      color: valueColor ?? AppColors.textPrimary,
    );

    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
        ),
        const SizedBox(width: AppSpace.md),
        Flexible(
          child: Text(
            value,
            style: valueStyle,
            textAlign: TextAlign.right,
          ),
        ),
      ],
    );
  }
}

class SendrEmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String message;
  final Widget? action;

  const SendrEmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.action,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: SendrSurfaceCard(
          padding: const EdgeInsets.all(AppSpace.twentyeight),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 72,
                height: 72,
                decoration: BoxDecoration(
                  color: AppColors.primarySoft,
                  borderRadius: BorderRadius.circular(AppRadius.xl),
                ),
                child: Icon(icon, color: AppColors.primary, size: 34),
              ),
              const SizedBox(height: AppSpace.eighteen),
              Text(
                title,
                style: Theme.of(context).textTheme.headlineSmall,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: AppSpace.sm),
              Text(
                message,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: AppColors.textSecondary,
                  height: 1.5,
                ),
                textAlign: TextAlign.center,
              ),
              if (action != null) ...[
                const SizedBox(height: AppSpace.twentytwo),
                action!,
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class SendrPill extends StatelessWidget {
  final String label;
  final Color backgroundColor;
  final Color textColor;
  final IconData? icon;

  const SendrPill({
    super.key,
    required this.label,
    required this.backgroundColor,
    required this.textColor,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.md, vertical: AppSpace.sm),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(AppRadius.pill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 14, color: textColor),
            const SizedBox(width: AppSpace.six),
          ],
          Text(
            label,
            style: TextStyle(
              color: textColor,
              fontSize: AppFontSize.f12,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}

class _SendrLogoPainter extends CustomPainter {
  final Color strokeColor;

  const _SendrLogoPainter({required this.strokeColor});

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..moveTo(size.width * 0.24, size.height * 0.69)
      ..cubicTo(
        size.width * 0.39,
        size.height * 0.28,
        size.width * 0.68,
        size.height * 0.2,
        size.width * 0.79,
        size.height * 0.4,
      );

    final strokePaint = Paint()
      ..color = strokeColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = size.width * 0.075
      ..strokeCap = StrokeCap.round;

    canvas.drawPath(path, strokePaint);
    canvas.drawCircle(
      Offset(size.width * 0.24, size.height * 0.69),
      size.width * 0.045,
      Paint()..color = AppColors.background,
    );
    canvas.drawCircle(
      Offset(size.width * 0.79, size.height * 0.4),
      size.width * 0.085,
      Paint()..color = strokeColor,
    );
  }

  @override
  bool shouldRepaint(covariant _SendrLogoPainter oldDelegate) {
    return oldDelegate.strokeColor != strokeColor;
  }
}
