// sendr_splash_screen.dart
//
// Animated splash screen for SendR.
// Draws the brand mark progressively — origin dot, direct connecting line,
// destination dot, then the recurring orbit ring — before revealing the
// wordmark, tagline, and a loading indicator.
//
// Drop this file into lib/screens/ (or wherever your screens live) and
// navigate to `SendrSplashScreen()` as your app's initial route.
//
// No external packages required — pure Flutter SDK.

import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../core/theme/tokens.dart';

class SendrSplashScreen extends StatefulWidget {
  /// Called once the full intro animation has finished playing.
  /// Use this to navigate to your onboarding/home screen.
  final VoidCallback? onComplete;

  /// Total duration of the mark + text reveal animation.
  final Duration duration;

  /// How long to hold on the fully-revealed screen before calling
  /// [onComplete].
  final Duration holdDuration;

  const SendrSplashScreen({
    super.key,
    this.onComplete,
    this.duration = const Duration(milliseconds: 1800),
    this.holdDuration = const Duration(milliseconds: 700),
  });

  @override
  State<SendrSplashScreen> createState() => _SendrSplashScreenState();
}

class _SendrSplashScreenState extends State<SendrSplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  // Individual animation phases, each mapped to a slice of the
  // controller's 0.0 -> 1.0 timeline.
  late final Animation<double> _originDot;
  late final Animation<double> _line;
  late final Animation<double> _destDot;
  late final Animation<double> _orbit;
  late final Animation<double> _wordmark;
  late final Animation<double> _tagline;
  late final Animation<double> _spinner;

  final List<Timer> _timers = [];

  void _later(Duration delay, VoidCallback callback) {
    _timers.add(
      Timer(delay, () {
        if (mounted) callback();
      }),
    );
  }

  @override
  void initState() {
    super.initState();

    _controller = AnimationController(vsync: this, duration: widget.duration);

    _originDot = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.00, 0.15, curve: Curves.easeOut),
    );
    _line = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.12, 0.45, curve: Curves.easeInOut),
    );
    _destDot = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.40, 0.55, curve: Curves.easeOut),
    );
    _orbit = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.50, 0.85, curve: Curves.easeInOut),
    );
    _wordmark = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.65, 0.90, curve: Curves.easeOut),
    );
    _tagline = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.78, 1.00, curve: Curves.easeOut),
    );
    _spinner = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.90, 1.00, curve: Curves.easeOut),
    );

    _controller.addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        _later(widget.holdDuration, () => widget.onComplete?.call());
      }
    });

    // Start the animation only once frames are actually flowing. On cold
    // start the engine spends several hundred ms getting to its first
    // Flutter frame; starting the controller earlier eats the opening of
    // the intro before the user ever sees it.
    void start() {
      if (mounted && _controller.status == AnimationStatus.dismissed) {
        _controller.forward();
      }
    }

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _later(const Duration(milliseconds: 250), start);
    });

    // Fallbacks so the user can never get stuck on a frozen splash:
    // retry the animation shortly after, and force-complete the intro if
    // the ticker still hasn't finished within a generous window.
    _later(const Duration(milliseconds: 900), start);
    _later(
      const Duration(seconds: 3) + widget.duration + widget.holdDuration,
      () {
        if (_controller.status != AnimationStatus.completed) {
          widget.onComplete?.call();
        }
      },
    );
  }

  @override
  void dispose() {
    for (final timer in _timers) {
      timer.cancel();
    }
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          // Base dark warm linear gradient (matching welcome screen)
          Positioned.fill(
            child: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    AppColors.warmTop, // Warm dark top
                    AppColors.warmMid, // Smooth transition
                    AppColors.warmTransition, // Mid dark transition
                    AppColors.warmDeep, // Deep dark transition
                    AppColors.warmBase, // Pure dark bottom
                  ],
                  stops: [0.0, 0.28, 0.55, 0.80, 1.0],
                ),
              ),
            ),
          ),

          // Top-right radial warm glow (matching welcome screen)
          Positioned.fill(
            child: Container(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: const Alignment(0.85, -0.85), // Top-right corner
                  radius: 1.35,
                  colors: [
                    AppColors.warmHighlight.withValues(
                      alpha: 0.42,
                    ), // Warm highlight core
                    AppColors.warmAura.withValues(alpha: 0.25), // Soft aura
                    AppColors.warmGlow.withValues(
                      alpha: 0.10,
                    ), // Outer subtle glow
                    AppColors.warmOuter.withValues(
                      alpha: 0.03,
                    ), // Fading transition
                    AppColors.transparent, // Seamless blend
                  ],
                  stops: const [0.0, 0.30, 0.60, 0.85, 1.0],
                ),
              ),
            ),
          ),

          // Center content
          Center(
            child: AnimatedBuilder(
              animation: _controller,
              builder: (context, _) {
                return Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SizedBox(
                      width: 200,
                      height: 130,
                      child: CustomPaint(
                        painter: _SendrMarkPainter(
                          originProgress: _originDot.value,
                          lineProgress: _line.value,
                          destProgress: _destDot.value,
                          orbitProgress: _orbit.value,
                          color: AppColors.textOnDark,
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpace.sm),
                    Opacity(
                      opacity: _wordmark.value,
                      child: Transform.translate(
                        offset: Offset(0, 8 * (1 - _wordmark.value)),
                        child: const Text(
                          'SendR',
                          style: TextStyle(
                            color: AppColors.textOnDark,
                            fontSize: AppFontSize.f32,
                            fontWeight: FontWeight.w600,
                            letterSpacing: -1,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpace.sm),
                    Opacity(
                      opacity: _tagline.value,
                      child: const Text(
                        'SEND MONEY, NOT TIME',
                        style: TextStyle(
                          color: AppColors.warmMuted,
                          fontSize: AppFontSize.f12,
                          letterSpacing: 2.5,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
          // Bottom spinner
          Positioned(
            bottom: 48,
            left: 0,
            right: 0,
            child: Opacity(
              opacity: _spinner.value,
              child: const Center(
                child: SizedBox(
                  width: AppSpace.twentysix,
                  height: AppSpace.twentysix,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.4,
                    valueColor: AlwaysStoppedAnimation<Color>(
                      AppColors.textOnDark,
                    ),
                    backgroundColor: AppColors.darkTrack,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Draws the SendR mark: a solid origin dot, a straight direct line,
/// a solid destination dot, and an open orbit ring — each revealed in
/// sequence rather than all at once.
class _SendrMarkPainter extends CustomPainter {
  final double originProgress;
  final double lineProgress;
  final double destProgress;
  final double orbitProgress;
  final Color color;

  _SendrMarkPainter({
    required this.originProgress,
    required this.lineProgress,
    required this.destProgress,
    required this.orbitProgress,
    required this.color,
  });

  @override
  void paint(Canvas canvas, Size size) {
    // Layout constants, scaled to the widget's size (base design: 260x160).
    const baseW = 260.0;
    const baseH = 160.0;
    final sx = size.width / baseW;
    final sy = size.height / baseH;

    final originCenter = Offset(40 * sx, 80 * sy);
    final destCenter = Offset(205 * sx, 80 * sy);
    final originRadius = 13.0 * ((sx + sy) / 2);
    final destRadius = 18.0 * ((sx + sy) / 2);
    final orbitRadius = 40.0 * ((sx + sy) / 2);

    final dotPaint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;

    final linePaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4 * ((sx + sy) / 2)
      ..strokeCap = StrokeCap.round;

    // 1. Origin dot — scales in.
    if (originProgress > 0) {
      canvas.drawCircle(originCenter, originRadius * originProgress, dotPaint);
    }

    // 2. Direct connecting line — draws left to right.
    if (lineProgress > 0) {
      final start = Offset(originCenter.dx + originRadius, originCenter.dy);
      final end = Offset(destCenter.dx - destRadius, destCenter.dy);
      final current = Offset.lerp(start, end, lineProgress)!;
      canvas.drawLine(start, current, linePaint);
    }

    // 3. Destination dot — scales in once the line has mostly landed.
    if (destProgress > 0) {
      canvas.drawCircle(destCenter, destRadius * destProgress, dotPaint);
    }

    // 4. Orbit ring — draws clockwise from the top, ~300 degrees of a
    //    full circle, leaving a deliberate gap (the "recurring" motif).
    if (orbitProgress > 0) {
      final orbitPaint = Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.2 * ((sx + sy) / 2)
        ..strokeCap = StrokeCap.round;

      const totalSweep = 300 * 3.14159265 / 180; // ~300 degrees, in radians
      final sweep = totalSweep * orbitProgress;
      final rect = Rect.fromCircle(center: destCenter, radius: orbitRadius);

      final path = Path()
        ..addArc(rect, -3.14159265 / 2, sweep); // start at top, sweep clockwise

      canvas.drawPath(path, orbitPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _SendrMarkPainter oldDelegate) {
    return originProgress != oldDelegate.originProgress ||
        lineProgress != oldDelegate.lineProgress ||
        destProgress != oldDelegate.destProgress ||
        orbitProgress != oldDelegate.orbitProgress;
  }
}
