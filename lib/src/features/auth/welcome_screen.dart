import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../core/theme/tokens.dart';

class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.warmBase,
      body: Stack(
        children: [
          // 1. Base dark warm linear gradient with smooth multi-stop transition
          Positioned.fill(
            child: Container(
              decoration: const BoxDecoration(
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

          // 2. Full-screen top-right radial warm glow (seamlessly blended aura)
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
                    AppColors.warmAura.withValues(
                      alpha: 0.25,
                    ), // Soft aura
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

          // 2. Main Content Layout
          SafeArea(
            child: Column(
              children: [
                const Spacer(flex: 2),

                // Centered near top: SendR Logo & Text
                Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // SendR Logo with Drop Shadow
                      Image.asset(
                        'assets/images/sendr_arrow_transparent.png',
                        width: 260,
                        fit: BoxFit.contain,
                        errorBuilder: (context, error, stackTrace) {
                          return const Icon(
                            Icons.send_rounded,
                            size: 100,
                            color: AppColors.textOnDark,
                          );
                        },
                      ),
                      const SizedBox(height: AppSpace.md),
                      // "SendR" Brand Text
                      const Text(
                        'SendR',
                        style: TextStyle(
                          color: AppColors.textOnDark,
                          fontSize: AppFontSize.f38,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 2.0,
                          fontFamily: 'Plus Jakarta Sans',
                        ),
                      ),
                    ],
                  ),
                ),

                const Spacer(flex: 2),

                // Bottom Content Section with Gradient Overlay
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.fromLTRB(AppSpace.xxl, AppSpace.xxl, AppSpace.xxl, AppSpace.xxl),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        AppColors.transparent,
                        AppColors.warmBase.withValues(alpha: 0.8),
                        AppColors.warmBase,
                      ],
                      stops: const [0.0, 0.3, 1.0],
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Headline
                      const Text(
                        'Send money home.\nNot weeks. Minutes.',
                        style: TextStyle(
                          color: AppColors.textOnDark,
                          fontSize: AppFontSize.f32,
                          fontWeight: FontWeight.w800,
                          height: 1.15,
                          letterSpacing: -0.5,
                          fontFamily: 'Plus Jakarta Sans',
                        ),
                      ),
                      const SizedBox(height: AppSpace.thirtysix),

                      // Full-width black pill button: "Open an account"
                      _WelcomePillButton(
                        label: 'Open an account',
                        onPressed: () => context.push('/signup'),
                      ),
                      const SizedBox(height: AppSpace.fourteen),

                      // Full-width outline pill button: "Sign in"
                      _WelcomePillButton(
                        label: 'Sign in',
                        isOutlined: true,
                        onPressed: () => context.push('/login'),
                      ),
                      const SizedBox(height: AppSpace.sm),
                      Center(
                        child: TextButton(
                          onPressed: () => context.push('/intro'),
                          style: TextButton.styleFrom(
                            foregroundColor: AppColors.textOnDarkMuted,
                          ),
                          child: const Text('See how SendR works'),
                        ),
                      ),
                      const SizedBox(height: AppSpace.xxl),

                      // Small centered underlined text link: "Have a referral code?"
                      Center(
                        child: GestureDetector(
                          onTap: () {
                            _showReferralDialog(context);
                          },
                          child: const Text(
                            'Have a referral code?',
                            style: TextStyle(
                              color: AppColors.textOnDarkMuted,
                              fontSize: AppFontSize.f13,
                              fontWeight: FontWeight.w500,
                              decoration: TextDecoration.underline,
                              decorationColor: AppColors.textOnDarkMuted,
                              fontFamily: 'Plus Jakarta Sans',
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: AppSpace.sm),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _showReferralDialog(BuildContext context) {
    final controller = TextEditingController();
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.warmDialog,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.xl),
          side: BorderSide(color: AppColors.textOnDark.withValues(alpha: 0.15)),
        ),
        title: const Text(
          'Enter Referral Code',
          style: TextStyle(
            color: AppColors.textOnDark,
            fontWeight: FontWeight.bold,
          ),
        ),
        content: TextField(
          controller: controller,
          style: const TextStyle(color: AppColors.textOnDark),
          decoration: InputDecoration(
            hintText: 'e.g. SENDR2026',
            hintStyle: const TextStyle(color: AppColors.textOnDarkFaint),
            enabledBorder: UnderlineInputBorder(
              borderSide: BorderSide(
                color: AppColors.textOnDark.withValues(alpha: 0.3),
              ),
            ),
            focusedBorder: const UnderlineInputBorder(
              borderSide: BorderSide(color: AppColors.surfaceMuted),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text(
              'Cancel',
              style: TextStyle(color: AppColors.textOnDarkMuted),
            ),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              context.push('/signup');
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppRadius.sm),
              ),
            ),
            child: const Text(
              'Apply & Sign Up',
              style: TextStyle(color: AppColors.textOnDark),
            ),
          ),
        ],
      ),
    );
  }
}

class _WelcomePillButton extends StatelessWidget {
  final String label;
  final VoidCallback onPressed;
  final bool isOutlined;

  const _WelcomePillButton({
    required this.label,
    required this.onPressed,
    this.isOutlined = false,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 58,
      child: isOutlined
          ? OutlinedButton(
              onPressed: onPressed,
              style: OutlinedButton.styleFrom(
                backgroundColor: AppColors.transparent,
                foregroundColor: AppColors.textOnDark,
                elevation: 0,
                side: BorderSide(
                  color: AppColors.textOnDark.withValues(alpha: 0.25),
                  width: 1.2,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppRadius.hero),
                ),
              ),
              child: Text(
                label,
                style: const TextStyle(
                  fontSize: AppFontSize.f16,
                  fontWeight: FontWeight.w700,
                  fontFamily: 'Plus Jakarta Sans',
                ),
              ),
            )
          : ElevatedButton(
              onPressed: onPressed,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.warmButtonDark,
                foregroundColor: AppColors.textOnDark,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppRadius.hero),
                  side: BorderSide(
                    color: AppColors.textOnDark.withValues(alpha: 0.15),
                    width: 1,
                  ),
                ),
              ),
              child: Text(
                label,
                style: const TextStyle(
                  fontSize: AppFontSize.f16,
                  fontWeight: FontWeight.w700,
                  fontFamily: 'Plus Jakarta Sans',
                ),
              ),
            ),
    );
  }
}

