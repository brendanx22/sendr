// sendr_splash_screen.dart
//
// Flutter port of the Sendr splash animation.
// No extra packages needed, pure Flutter (AnimationController + CustomPainter).
//
// Usage:
//   Show this as your first screen on app launch. Call onFinish (or just
//   navigate after a fixed delay) once the animation completes, then push
//   your main app screen.
//
//   MaterialApp(
//     home: SendrSplashScreen(
//       onFinish: () => Navigator.pushReplacement(...),
//     ),
//   );

import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';

// Sendr palette
const Color kTeal = Color(0xFF0B3D3A);
const Color kCoral = Color(0xFFFF7A59);
const Color kCream = Color(0xFFF7F3ED);

class SendrSplashScreen extends StatefulWidget {
  final VoidCallback? onFinish;

  const SendrSplashScreen({super.key, this.onFinish});

  @override
  State<SendrSplashScreen> createState() => _SendrSplashScreenState();
}

class _SendrSplashScreenState extends State<SendrSplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  Timer? _launchHandoffTimer;

  // total runtime ~3.1s, matches the web version's timeline
  static const Duration _totalDuration = Duration(milliseconds: 3100);
  static const Duration _androidLaunchHandoffDelay = Duration(
    milliseconds: 1700,
  );

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: _totalDuration);
    _launchHandoffTimer = Timer(_androidLaunchHandoffDelay, () async {
      if (!mounted) return;
      await _controller.forward();
      if (!mounted) return;
      widget.onFinish?.call();
    });
  }

  @override
  void dispose() {
    _launchHandoffTimer?.cancel();
    _launchHandoffTimer = null;
    _controller.dispose();
    super.dispose();
  }

  // helper: maps the overall 0-1 controller value into a 0-1 progress
  // for a sub-animation that runs between startMs and endMs.
  double _seg(double t, int startMs, int endMs) {
    final totalMs = _totalDuration.inMilliseconds;
    final start = startMs / totalMs;
    final end = endMs / totalMs;
    if (t <= start) return 0;
    if (t >= end) return 1;
    return (t - start) / (end - start);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kTeal,
      body: Center(
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, _) {
            final t = _controller.value;

            // --- globe stage timings (ms) ---
            final globeOpacity = _seg(t, 0, 400);
            final globeRotate = Curves.linear.transform(_seg(t, 0, 1900));
            final routeDraw = Curves.easeInOut.transform(_seg(t, 350, 1200));
            final senderDotOpacity = _seg(t, 350, 600);
            final landPulseT = _seg(t, 1100, 1800);
            final coinLandT = Curves.elasticOut.transform(_seg(t, 1100, 1600));
            final coinLandOpacity = _seg(t, 1100, 1300);
            final globeFadeOut = _seg(t, 1500, 2000);

            // --- final logo stage timings (ms) ---
            final finalStageOpacity = _seg(t, 1700, 1750);
            final finalPathDraw = Curves.easeInOut.transform(
              _seg(t, 1750, 2450),
            );
            final finalDotOpacity = _seg(t, 1750, 2000);
            final finalCoinT = Curves.elasticOut.transform(_seg(t, 2350, 2850));
            final finalCoinOpacity = _seg(t, 2350, 2550);
            final finalPulseT = _seg(t, 2350, 3050);

            final wordmarkOpacity = _seg(t, 2600, 3100);
            final wordmarkOffset = (1 - wordmarkOpacity) * 8;

            return SizedBox(
              width: 300,
              height: 320,
              child: Stack(
                alignment: Alignment.topCenter,
                children: [
                  // globe stage
                  Opacity(
                    opacity: (1 - globeFadeOut).clamp(0.0, 1.0),
                    child: Transform.scale(
                      scale: 1 - (globeFadeOut * 0.15),
                      child: SizedBox(
                        width: 300,
                        height: 180,
                        child: CustomPaint(
                          painter: _GlobePainter(
                            globeOpacity: globeOpacity,
                            rotateDeg: globeRotate * 18,
                            routeDraw: routeDraw,
                            senderDotOpacity: senderDotOpacity,
                            landPulseT: landPulseT,
                            coinScale: coinLandT.clamp(0.0, 1.4),
                            coinOpacity: coinLandOpacity,
                          ),
                        ),
                      ),
                    ),
                  ),

                  // resolved logo stage
                  Positioned(
                    top: 40,
                    child: Opacity(
                      opacity: finalStageOpacity,
                      child: SizedBox(
                        width: 120,
                        height: 80,
                        child: CustomPaint(
                          painter: _FinalMarkPainter(
                            pathDraw: finalPathDraw,
                            dotOpacity: finalDotOpacity,
                            coinScale: finalCoinT.clamp(0.0, 1.4),
                            coinOpacity: finalCoinOpacity,
                            pulseT: finalPulseT,
                          ),
                        ),
                      ),
                    ),
                  ),

                  // wordmark + tagline
                  Positioned(
                    top: 170,
                    child: Opacity(
                      opacity: wordmarkOpacity,
                      child: Transform.translate(
                        offset: Offset(0, wordmarkOffset),
                        child: Column(
                          children: const [
                            Text(
                              'sendr',
                              style: TextStyle(
                                fontSize: 30,
                                fontWeight: FontWeight.w700,
                                color: kCream,
                                letterSpacing: 0.5,
                              ),
                            ),
                            SizedBox(height: 8),
                            Text(
                              'SEND HOME. INSTANTLY.',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w500,
                                color: kCoral,
                                letterSpacing: 2,
                              ),
                            ),
                          ],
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
}

/// Draws the globe, its grid, the route arcing across it, the sender dot,
/// and the coin landing at the destination.
class _GlobePainter extends CustomPainter {
  final double globeOpacity;
  final double rotateDeg;
  final double routeDraw; // 0-1
  final double senderDotOpacity;
  final double landPulseT; // 0-1
  final double coinScale;
  final double coinOpacity;

  _GlobePainter({
    required this.globeOpacity,
    required this.rotateDeg,
    required this.routeDraw,
    required this.senderDotOpacity,
    required this.landPulseT,
    required this.coinScale,
    required this.coinOpacity,
  });

  static const Offset center = Offset(150, 90);
  static const double radius = 70;
  static const Offset senderPoint = Offset(100, 55);
  static const Offset landPoint = Offset(195, 115);

  @override
  void paint(Canvas canvas, Size size) {
    // globe outline + grid, rotated slightly
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(rotateDeg * math.pi / 180);
    canvas.translate(-center.dx, -center.dy);

    final outlinePaint = Paint()
      ..color = kCream.withValues(alpha: 0.35 * globeOpacity)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    canvas.drawCircle(center, radius, outlinePaint);

    final gridPaint = Paint()
      ..color = kCream.withValues(alpha: 0.18 * globeOpacity)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;

    // vertical meridian ellipses
    canvas.drawOval(
      Rect.fromCenter(center: center, width: 48, height: 140),
      gridPaint,
    );
    canvas.drawOval(
      Rect.fromCenter(center: center, width: 94, height: 140),
      gridPaint,
    );
    // horizontal latitude band
    canvas.drawOval(
      Rect.fromCenter(center: center, width: 140, height: 70),
      gridPaint,
    );
    // equator line
    canvas.drawLine(
      Offset(center.dx - 70, center.dy),
      Offset(center.dx + 70, center.dy),
      gridPaint,
    );

    canvas.restore();

    // route path (not rotated with the globe, sits above it)
    final routePath = Path()
      ..moveTo(senderPoint.dx, senderPoint.dy)
      ..quadraticBezierTo(150, 10, landPoint.dx, landPoint.dy);

    final metrics = routePath.computeMetrics().toList();
    if (metrics.isNotEmpty) {
      final metric = metrics.first;
      final drawLength = metric.length * routeDraw;
      final partial = metric.extractPath(0, drawLength);

      final routePaint = Paint()
        ..color = kCoral
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.round;

      canvas.drawPath(partial, routePaint);
    }

    // sender dot
    final senderPaint = Paint()
      ..color = kCream.withValues(alpha: senderDotOpacity);
    canvas.drawCircle(senderPoint, 5, senderPaint);

    // landing pulse ring
    if (landPulseT > 0) {
      final pulseScale = 0.3 + (landPulseT * 2.1);
      final pulseOpacity = (0.8 * (1 - landPulseT)).clamp(0.0, 0.8);
      final pulsePaint = Paint()
        ..color = kCoral.withValues(alpha: pulseOpacity)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2;
      canvas.drawCircle(landPoint, 10 * pulseScale, pulsePaint);
    }

    // landing coin
    if (coinOpacity > 0) {
      final coinPaint = Paint()..color = kCoral.withValues(alpha: coinOpacity);
      canvas.drawCircle(landPoint, 8 * coinScale.clamp(0.0, 1.35), coinPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _GlobePainter oldDelegate) => true;
}

/// Draws the final resolved Sendr logo mark: the swoosh drawing itself
/// from the sender dot to the coin, same motion language as the globe route.
class _FinalMarkPainter extends CustomPainter {
  final double pathDraw; // 0-1
  final double dotOpacity;
  final double coinScale;
  final double coinOpacity;
  final double pulseT;

  _FinalMarkPainter({
    required this.pathDraw,
    required this.dotOpacity,
    required this.coinScale,
    required this.coinOpacity,
    required this.pulseT,
  });

  static const Offset start = Offset(14, 58);
  static const Offset end = Offset(58, 28);

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..moveTo(start.dx, start.dy)
      ..cubicTo(26, 28, 48, 18, end.dx, end.dy);

    final metrics = path.computeMetrics().toList();
    if (metrics.isNotEmpty) {
      final metric = metrics.first;
      final partial = metric.extractPath(0, metric.length * pathDraw);

      final strokePaint = Paint()
        ..color = kCoral
        ..style = PaintingStyle.stroke
        ..strokeWidth = 6
        ..strokeCap = StrokeCap.round;

      canvas.drawPath(partial, strokePaint);
    }

    final dotPaint = Paint()..color = kCream.withValues(alpha: dotOpacity);
    canvas.drawCircle(start, 4, dotPaint);

    if (pulseT > 0) {
      final pulseScale = 0.3 + (pulseT * 2.1);
      final pulseOpacity = (0.8 * (1 - pulseT)).clamp(0.0, 0.8);
      final pulsePaint = Paint()
        ..color = kCoral.withValues(alpha: pulseOpacity)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2;
      canvas.drawCircle(end, 10 * pulseScale, pulsePaint);
    }

    if (coinOpacity > 0) {
      final coinPaint = Paint()..color = kCoral.withValues(alpha: coinOpacity);
      canvas.drawCircle(end, 7.5 * coinScale.clamp(0.0, 1.35), coinPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _FinalMarkPainter oldDelegate) => true;
}
