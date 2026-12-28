import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/theme/tokens.dart';

class AuthPageFrame extends StatelessWidget {
  final Widget child;
  final VoidCallback onBack;
  final String title;
  final String subtitle;
  final double headingSpacing;
  final Widget? header;
  final double headerHeightFraction;
  final double minHeaderHeight;
  final double maxHeaderHeight;

  const AuthPageFrame({
    super.key,
    required this.child,
    required this.onBack,
    required this.title,
    required this.subtitle,
    this.headingSpacing = 22,
    this.header,
    this.headerHeightFraction = .58,
    this.minHeaderHeight = 360.0,
    this.maxHeaderHeight = 520.0,
  });

  @override
  Widget build(BuildContext context) => AnnotatedRegion<SystemUiOverlayStyle>(
    value: const SystemUiOverlayStyle(
      statusBarColor: AppColors.transparent,
      statusBarIconBrightness: Brightness.light,
      statusBarBrightness: Brightness.dark,
      systemNavigationBarColor: AppColors.warmBase,
      systemNavigationBarIconBrightness: Brightness.light,
    ),
    child: Scaffold(
      backgroundColor: AppColors.warmBase,
      body: LayoutBuilder(
        builder: (context, viewport) {
          final headerHeight = (viewport.maxHeight * headerHeightFraction)
              .clamp(minHeaderHeight, maxHeaderHeight)
              .toDouble();
          final bottomPadding = MediaQuery.viewPaddingOf(context).bottom + 24;

          return ClipRRect(
            borderRadius: BorderRadius.circular(AppRadius.jumbo),
            clipBehavior: Clip.antiAlias,
            child: Stack(
              fit: StackFit.expand,
              children: [
                Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  height: headerHeight,
                  child: AuthMotionHero(onBack: onBack),
                ),
                Positioned.fill(
                  child: ClipPath(
                    clipper: _WavePanelClipper(headerHeight),
                    child: ColoredBox(
                      color: AppColors.authPanel,
                      child: SingleChildScrollView(
                        physics: const ClampingScrollPhysics(),
                        keyboardDismissBehavior:
                            ScrollViewKeyboardDismissBehavior.onDrag,
                        child: Align(
                          alignment: Alignment.topCenter,
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 540),
                            child: Padding(
                              padding: EdgeInsets.fromLTRB(
                                AppSpace.xxl,
                                headerHeight * 0.74,
                                AppSpace.xxl,
                                bottomPadding,
                              ),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                crossAxisAlignment:
                                    CrossAxisAlignment.stretch,
                                children: [
                                  header ??
                                      AuthSectionHeading(
                                        title: title,
                                        subtitle: subtitle,
                                      ),
                                  SizedBox(height: headingSpacing),
                                  child,
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    ),
  );
}

class AuthMotionHero extends StatefulWidget {
  final VoidCallback onBack;

  const AuthMotionHero({super.key, required this.onBack});

  @override
  State<AuthMotionHero> createState() => _AuthMotionHeroState();
}

class _AuthMotionHeroState extends State<AuthMotionHero>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 16),
  )..repeat();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _controller,
    builder: (context, _) {
      final reduceMotion = MediaQuery.disableAnimationsOf(context);
      if (reduceMotion && _controller.isAnimating) {
        _controller.stop();
      } else if (!reduceMotion && !_controller.isAnimating) {
        _controller.repeat();
      }

      return Stack(
        fit: StackFit.expand,
        children: [
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  AppColors.warmTop,
                  AppColors.warmMid,
                  AppColors.warmTransition,
                ],
              ),
            ),
          ),
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: RadialGradient(
                center: Alignment(0.85, -0.85),
                radius: 1.25,
                colors: [
                  AppColors.secondary.withValues(alpha: .4),
                  AppColors.warmAura.withValues(alpha: .13),
                  AppColors.transparent,
                ],
                stops: [0, .48, 1],
              ),
            ),
          ),
          CustomPaint(
            painter: _AuthHeaderPainter(reduceMotion ? .25 : _controller.value),
          ),
          Positioned(
            top: MediaQuery.paddingOf(context).top + 10,
            left: 16,
            child: IconButton.filledTonal(
              tooltip: 'Go back',
              onPressed: widget.onBack,
              style: IconButton.styleFrom(
                backgroundColor: AppColors.textOnDark.withValues(alpha: .10),
                foregroundColor: AppColors.textOnDark,
                fixedSize: const Size(44, 44),
              ),
              icon: const Icon(Icons.arrow_back_rounded, size: 21),
            ),
          ),
          Positioned(
            top: MediaQuery.paddingOf(context).top + 20,
            right: 24,
            child: const Text(
              'sendr',
              style: TextStyle(
                color: AppColors.textOnDark,
                fontSize: AppFontSize.f20,
                fontWeight: FontWeight.w700,
                letterSpacing: -.4,
              ),
            ),
          ),
        ],
      );
    },
  );
}

class _AuthHeaderPainter extends CustomPainter {
  final double progress;

  const _AuthHeaderPainter(this.progress);

  @override
  void paint(Canvas canvas, Size size) {
    final contourPaint = Paint()
      ..color = AppColors.authHeroLine.withValues(alpha: .15)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    final centers = [
      Offset(size.width * .08, size.height * .28),
      Offset(size.width * .91, size.height * .42),
      Offset(size.width * .48, size.height * .96),
    ];

    for (var group = 0; group < centers.length; group++) {
      for (var ring = 1; ring <= 6; ring++) {
        final path = Path();
        for (var step = 0; step <= 88; step++) {
          final angle = step / 88 * math.pi * 2;
          final wobble =
              math.sin(angle * 3 + ring * 1.2 + progress * math.pi * 2) * 2.2 +
              math.cos(angle * 5 - ring) * 1.3;
          final radius = ring * 12.5 + wobble;
          final xScale = group == 1 ? 1.12 : 1.0;
          final point = Offset(
            centers[group].dx + math.cos(angle) * radius * xScale,
            centers[group].dy + math.sin(angle) * radius * .72,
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

    final route = Path()
      ..moveTo(size.width * -.05, size.height * .68)
      ..cubicTo(
        size.width * .25,
        size.height * .47,
        size.width * .55,
        size.height * .93,
        size.width * 1.05,
        size.height * .62,
      );
    canvas.drawPath(
      route,
      Paint()
        ..color = AppColors.authHeroRoute.withValues(alpha: .18)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2,
    );
    final metric = route.computeMetrics().first;
    final position = metric.getTangentForOffset(metric.length * progress);
    if (position != null) {
      canvas.drawCircle(
        position.position,
        3,
        Paint()..color = AppColors.authHeroRoute.withValues(alpha: .9),
      );
      canvas.drawCircle(
        position.position,
        8,
        Paint()..color = AppColors.authHeroRoute.withValues(alpha: .16),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _AuthHeaderPainter oldDelegate) =>
      oldDelegate.progress != progress;
}

class _WavePanelClipper extends CustomClipper<Path> {
  final double headerHeight;

  const _WavePanelClipper(this.headerHeight);

  @override
  Path getClip(Size size) {
    const lowerCurveRadius = 44.0;
    const quarterCircleHandle = 0.55228475;
    final radius = math.min(lowerCurveRadius, size.width / 2);
    final handle = radius * quarterCircleHandle;

    // Matches the animated route line in the hero:
    // moveTo(w * -.05, h * .68)
    // cubicTo(w * .25, h * .47, w * .55, h * .93, w * 1.05, h * .62)
    return Path()
      ..moveTo(size.width * -.05, headerHeight * .68)
      ..cubicTo(
        size.width * .25,
        headerHeight * .47,
        size.width * .55,
        headerHeight * .93,
        size.width * 1.05,
        headerHeight * .62,
      )
      // Right edge → bottom-right (with rounded corner)
      ..lineTo(size.width, size.height - radius)
      ..cubicTo(
        size.width,
        size.height - radius + handle,
        size.width - radius + handle,
        size.height,
        size.width - radius,
        size.height,
      )
      // Bottom edge
      ..lineTo(radius, size.height)
      // Bottom-left rounded corner
      ..cubicTo(
        radius - handle,
        size.height,
        0,
        size.height - radius + handle,
        0,
        size.height - radius,
      )
      ..close();
  }

  @override
  bool shouldReclip(covariant _WavePanelClipper oldClipper) =>
      oldClipper.headerHeight != headerHeight;
}

class AuthSectionHeading extends StatelessWidget {
  final String title;
  final String subtitle;

  const AuthSectionHeading({
    super.key,
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        title,
        style: const TextStyle(
          color: AppColors.authText,
          fontSize: AppFontSize.f27,
          height: 1.15,
          fontWeight: FontWeight.w800,
          letterSpacing: -.5,
        ),
      ),
      const SizedBox(height: AppSpace.six),
      Container(
        width: 42,
        height: AppSpace.xxs,
        decoration: BoxDecoration(
          color: AppColors.secondary,
          borderRadius: BorderRadius.circular(AppRadius.xxs),
        ),
      ),
      if (subtitle.isNotEmpty) ...[
        const SizedBox(height: AppSpace.sm),
        Text(
          subtitle,
          style: const TextStyle(
            color: AppColors.authMutedText,
            fontSize: AppFontSize.f14,
            height: 1.4,
          ),
        ),
      ],
    ],
  );
}

class AuthFormCard extends StatelessWidget {
  final Widget child;

  const AuthFormCard({super.key, required this.child});

  @override
  Widget build(BuildContext context) => child;
}

class AuthTextField extends StatelessWidget {
  final TextEditingController controller;
  final String label;
  final String hint;
  final IconData icon;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final Iterable<String>? autofillHints;
  final String? Function(String?)? validator;
  final bool obscureText;
  final VoidCallback? onToggleVisibility;
  final int? maxLength;
  final Widget? prefixWidget;
  final BoxConstraints? prefixConstraints;

  const AuthTextField({
    super.key,
    required this.controller,
    required this.label,
    required this.hint,
    required this.icon,
    this.keyboardType,
    this.textInputAction,
    this.autofillHints,
    this.validator,
    this.obscureText = false,
    this.onToggleVisibility,
    this.maxLength,
    this.prefixWidget,
    this.prefixConstraints,
  });

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text(
        label,
        style: const TextStyle(
          color: AppColors.authText,
          fontSize: AppFontSize.f12,
          fontWeight: FontWeight.w600,
        ),
      ),
      const SizedBox(height: AppSpace.xxs),
      TextFormField(
        controller: controller,
        keyboardType: keyboardType,
        textInputAction: textInputAction,
        autofillHints: autofillHints,
        validator: validator,
        obscureText: obscureText,
        maxLength: maxLength,
        cursorColor: AppColors.secondary,
        style: const TextStyle(
          color: AppColors.authText,
          fontSize: AppFontSize.f13,
          fontWeight: FontWeight.w500,
        ),
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: const TextStyle(color: AppColors.authHint, fontSize: AppFontSize.f12),
          prefixIcon: prefixWidget ?? Icon(icon, color: AppColors.authIcon, size: 15),
          prefixIconConstraints: prefixConstraints ??
              const BoxConstraints(
                minWidth: 22,
                minHeight: 34,
              ),
          suffixIcon: onToggleVisibility == null
              ? null
              : IconButton(
                  tooltip: obscureText ? 'Show password' : 'Hide password',
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(
                    minWidth: 32,
                    minHeight: 32,
                  ),
                  onPressed: onToggleVisibility,
                  icon: Icon(
                    obscureText
                        ? Icons.visibility_outlined
                        : Icons.visibility_off_outlined,
                    color: AppColors.authIcon,
                    size: 17,
                  ),
                ),
          counterText: '',
          isDense: true,
          filled: false,
          contentPadding: const EdgeInsets.symmetric(vertical: AppSpace.seven),
          border: UnderlineInputBorder(
            borderSide: const BorderSide(color: AppColors.authFieldBorder),
          ),
          enabledBorder: const UnderlineInputBorder(
            borderSide: BorderSide(color: AppColors.authFieldBorder),
          ),
          focusedBorder: const UnderlineInputBorder(
            borderSide: BorderSide(color: AppColors.secondary, width: 1.5),
          ),
          errorBorder: const UnderlineInputBorder(
            borderSide: BorderSide(color: AppColors.authError),
          ),
          focusedErrorBorder: const UnderlineInputBorder(
            borderSide: BorderSide(color: AppColors.authError, width: 1.5),
          ),
          errorStyle: const TextStyle(color: AppColors.authError, fontSize: AppFontSize.f11),
        ),
      ),
    ],
  );
}

class AuthPrimaryButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final bool isLoading;

  const AuthPrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.isLoading = false,
  });

  @override
  Widget build(BuildContext context) => SizedBox(
    width: double.infinity,
    height: 54,
    child: Material(
      color: AppColors.transparent,
      borderRadius: BorderRadius.circular(AppRadius.sm),
      child: InkWell(
        onTap: isLoading ? null : onPressed,
        borderRadius: BorderRadius.circular(AppRadius.sm),
        child: Ink(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadius.sm),
            gradient: const LinearGradient(
              begin: Alignment.centerLeft,
              end: Alignment.centerRight,
              colors: [AppColors.secondary, AppColors.warmTop],
            ),
          ),
          child: Center(
            child: isLoading
                ? const SizedBox(
                    width: AppSpace.twentytwo,
                    height: AppSpace.twentytwo,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: AppColors.textOnDark,
                    ),
                  )
                : Text(
                    label,
                    style: const TextStyle(
                      color: AppColors.textOnDark,
                      fontSize: AppFontSize.f15,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
          ),
        ),
      ),
    ),
  );
}

Color get authAccentColor => AppColors.secondary;
Color get authTextColor => AppColors.authText;
Color get authMutedTextColor => AppColors.authMutedText;
