import 'dart:math' as math;

import 'package:flutter/material.dart';
import '../../core/theme/tokens.dart';
import '../../features/onboarding/data/onboarding_services.dart' show Gender;

export '../../features/onboarding/data/onboarding_services.dart' show Gender;

/// Compact badge clearly identifying simulated pre-launch mode so test rates
/// and simulated transfers are never mistaken for live money movement.
class SendrTestModeBadge extends StatelessWidget {
  final String label;

  const SendrTestModeBadge({
    super.key,
    this.label = 'TEST MODE',
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpace.sm,
        vertical: AppSpace.xxs,
      ),
      decoration: BoxDecoration(
        color: AppColors.badgeAmber.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(AppRadius.pill),
        border: Border.all(
          color: AppColors.badgeAmber.withValues(alpha: 0.45),
        ),
      ),
      child: Text(
        label,
        style: const TextStyle(
          color: AppColors.warning,
          fontSize: AppFontSize.f10,
          fontWeight: FontWeight.w800,
          letterSpacing: 0.5,
        ),
      ),
    );
  }
}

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

/// Curved warm-brown hero surface shared across dashboard and transfer entry.
class SendrWarmHeroContainer extends StatelessWidget {
  final Widget child;
  final double bottomRadius;

  const SendrWarmHeroContainer({
    super.key,
    required this.child,
    this.bottomRadius = AppRadius.heroSheet,
  });

  @override
  Widget build(BuildContext context) {
    final borderRadius = BorderRadius.vertical(
      bottom: Radius.circular(bottomRadius),
    );

    return Container(
      decoration: BoxDecoration(
        borderRadius: borderRadius,
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            AppColors.warmMid,
            AppColors.warmTransition,
            AppColors.warmDeep,
          ],
          stops: [0.0, 0.52, 1.0],
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.warmBase.withValues(alpha: 0.24),
            blurRadius: 28,
            offset: const Offset(0, 14),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: borderRadius,
        child: Stack(
          children: [
            Positioned.fill(
              child: IgnorePointer(
                child: CustomPaint(
                  painter: SendrHeroContoursPainter(),
                ),
              ),
            ),
            Positioned.fill(
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: RadialGradient(
                      center: const Alignment(0.0, -0.08),
                      radius: 0.90,
                      colors: [
                        AppColors.warmHighlight.withValues(alpha: 0.30),
                        AppColors.warmGlow.withValues(alpha: 0.14),
                        AppColors.transparent,
                      ],
                      stops: const [0.0, 0.55, 1.0],
                    ),
                  ),
                ),
              ),
            ),
            child,
          ],
        ),
      ),
    );
  }
}

/// Delicate topographic contours echoing Sendr's signature corridor motif.
class SendrHeroContoursPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final contourPaint = Paint()
      ..color = AppColors.authHeroLine.withValues(alpha: 0.08)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;

    final centers = [
      Offset(size.width * 0.06, size.height * 0.24),
      Offset(size.width * 0.94, size.height * 0.72),
    ];

    for (var group = 0; group < centers.length; group++) {
      for (var ring = 1; ring <= 5; ring++) {
        final path = Path();
        for (var step = 0; step <= 72; step++) {
          final angle = step / 72 * math.pi * 2;
          final wobble =
              math.sin(angle * 3 + ring * 1.1) * 3.0 +
              math.cos(angle * 5 - ring) * 1.6;
          final radius = ring * 22.0 + wobble;
          final xScale = group == 1 ? 1.15 : 1.0;
          final point = Offset(
            centers[group].dx + math.cos(angle) * radius * xScale,
            centers[group].dy + math.sin(angle) * radius * 0.78,
          );
          if (step == 0) {
            path.moveTo(point.dx, point.dy);
          } else {
            path.lineTo(point.dx, point.dy);
          }
        }
        path.close();
        canvas.drawPath(path, contourPaint);
      }
    }

    final arc = Path()
      ..moveTo(-size.width * 0.05, size.height * 0.82)
      ..cubicTo(
        size.width * 0.28,
        size.height * 0.64,
        size.width * 0.64,
        size.height * 0.94,
        size.width * 1.05,
        size.height * 0.70,
      );
    canvas.drawPath(
      arc,
      Paint()
        ..color = AppColors.authHeroRoute.withValues(alpha: 0.10)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Circular translucent back/close button styled for dark warm-brown hero bars.
class SendrHeroIconButton extends StatelessWidget {
  final VoidCallback onTap;
  final IconData icon;
  final String? tooltip;

  const SendrHeroIconButton({
    super.key,
    required this.onTap,
    this.icon = Icons.chevron_left_rounded,
    this.tooltip,
  });

  @override
  Widget build(BuildContext context) {
    final button = Material(
      color: AppColors.textOnDark.withValues(alpha: 0.08),
      shape: const CircleBorder(),
      child: InkWell(
        onTap: onTap,
        customBorder: const CircleBorder(),
        child: Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(
              color: AppColors.authHeroLine.withValues(alpha: 0.22),
            ),
          ),
          child: Icon(
            icon,
            color: AppColors.textOnDark,
            size: icon == Icons.chevron_left_rounded ? 26 : 21,
          ),
        ),
      ),
    );
    if (tooltip == null) return button;
    return Tooltip(message: tooltip!, child: button);
  }
}

/// Editorial cubist geometric avatar badge shared across Home and Profile.
class SendrGeometricAvatar extends StatelessWidget {
  final double size;
  final VoidCallback? onTap;
  final Gender gender;

  const SendrGeometricAvatar({
    super.key,
    this.size = 48,
    this.onTap,
    this.gender = Gender.other,
  });

  @override
  Widget build(BuildContext context) {
    final avatar = Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(
          color: AppColors.authHeroLine.withValues(alpha: 0.35),
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.warmBase.withValues(alpha: 0.35),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ClipOval(
        child: CustomPaint(
          painter: _SendrGeometricAvatarPainter(gender: gender),
        ),
      ),
    );
    if (onTap == null) return avatar;
    return GestureDetector(onTap: onTap, child: avatar);
  }
}

class _SendrGeometricAvatarPainter extends CustomPainter {
  final Gender gender;

  _SendrGeometricAvatarPainter({this.gender = Gender.other});

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // Warm espresso / bronze / champagne palette from SendR tokens.
    final (bgColor, iconColor) = switch (gender) {
      Gender.male => (AppColors.secondaryLight, AppColors.authPanel),
      Gender.female => (AppColors.authHeroLine, AppColors.warmMid),
      Gender.other => (AppColors.warmHighlight, AppColors.authPanel),
    };

    final bgPaint = Paint()..color = bgColor;

    canvas.drawRect(
      Rect.fromLTWH(0, 0, w, h),
      bgPaint,
    );

    // Draw gender-specific icon
    final iconPaint = Paint()
      ..color = iconColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final center = Offset(w * 0.5, h * 0.5);
    final iconSize = w * 0.4;

    switch (gender) {
      case Gender.male:
        _drawMaleIcon(canvas, center, iconSize, iconPaint);
        break;
      case Gender.female:
        _drawFemaleIcon(canvas, center, iconSize, iconPaint);
        break;
      case Gender.other:
        _drawPersonIcon(canvas, center, iconSize, iconPaint);
        break;
    }
  }

  void _drawMaleIcon(Canvas canvas, Offset center, double size, Paint paint) {
    // Circle head
    canvas.drawCircle(
      Offset(center.dx, center.dy - size * 0.25),
      size * 0.3,
      paint,
    );
    // Body
    canvas.drawPath(
      Path()
        ..moveTo(center.dx - size * 0.3, center.dy + size * 0.15)
        ..lineTo(center.dx + size * 0.3, center.dy + size * 0.15)
        ..lineTo(center.dx + size * 0.35, center.dy + size * 0.5)
        ..lineTo(center.dx - size * 0.35, center.dy + size * 0.5)
        ..close(),
      paint,
    );
  }

  void _drawFemaleIcon(Canvas canvas, Offset center, double size, Paint paint) {
    // Circle head
    canvas.drawCircle(
      Offset(center.dx, center.dy - size * 0.2),
      size * 0.28,
      paint,
    );
    // Body with triangle dress
    canvas.drawPath(
      Path()
        ..moveTo(center.dx - size * 0.3, center.dy + size * 0.1)
        ..lineTo(center.dx + size * 0.3, center.dy + size * 0.1)
        ..lineTo(center.dx + size * 0.35, center.dy + size * 0.55)
        ..lineTo(center.dx, center.dy + size * 0.55)
        ..lineTo(center.dx - size * 0.35, center.dy + size * 0.55)
        ..close(),
      paint,
    );
  }

  void _drawPersonIcon(Canvas canvas, Offset center, double size, Paint paint) {
    // Circle head
    canvas.drawCircle(
      Offset(center.dx, center.dy - size * 0.25),
      size * 0.3,
      paint,
    );
    // Rounded body
    canvas.drawPath(
      Path()
        ..moveTo(center.dx - size * 0.3, center.dy + size * 0.15)
        ..lineTo(center.dx + size * 0.3, center.dy + size * 0.15)
        ..arcToPoint(
          Offset(center.dx + size * 0.3, center.dy + size * 0.45),
          radius: const Radius.circular(10),
          clockwise: true,
        )
        ..lineTo(center.dx - size * 0.3, center.dy + size * 0.45)
        ..arcToPoint(
          Offset(center.dx - size * 0.3, center.dy + size * 0.15),
          radius: const Radius.circular(10),
          clockwise: true,
        )
        ..close(),
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant _SendrGeometricAvatarPainter oldDelegate) {
    return oldDelegate.gender != gender;
  }
}

/// Drag handle pill displayed at the top of Sendr modal bottom sheets.
class SendrSheetHandle extends StatelessWidget {
  final Color color;

  const SendrSheetHandle({super.key, this.color = AppColors.warmLine});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        width: 40,
        height: 4,
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(AppRadius.pill),
        ),
      ),
    );
  }
}

/// Opens a Sendr-styled bottom sheet with a crisp white surface, `AppRadius.hero`
/// top curve, warm barrier scrim, and keyboard-safe scrolling.
Future<T?> showSendrBottomSheet<T>({
  required BuildContext context,
  required Widget Function(BuildContext sheetContext) builder,
  bool isDismissible = true,
  bool enableDrag = true,
  bool showHandle = true,
}) {
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    isDismissible: isDismissible,
    enableDrag: enableDrag,
    backgroundColor: AppColors.background,
    barrierColor: AppColors.warmDeep.withValues(alpha: 0.55),
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.hero)),
    ),
    builder: (sheetContext) {
      return SafeArea(
        child: Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(sheetContext).viewInsets.bottom,
          ),
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(
              AppSpace.xxl,
              AppSpace.md,
              AppSpace.xxl,
              AppSpace.xxl,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (showHandle) ...[
                  const SendrSheetHandle(),
                  const SizedBox(height: AppSpace.xl),
                ],
                builder(sheetContext),
              ],
            ),
          ),
        ),
      );
    },
  );
}
