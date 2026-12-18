import 'package:flutter/material.dart';

/// Design tokens — the single source of truth for color, spacing, radii,
/// typography and elevation. Screens must never hardcode raw values; if a
/// new value is needed, add it here first.
abstract final class AppColors {
  // Brand — warm dark palette (auth, splash, hero surfaces)
  static const warmBase = Color(0xFF0A0806);
  static const warmTop = Color(0xFF3A2F28);
  static const warmMid = Color(0xFF29201B);
  static const warmTransition = Color(0xFF1B1410);
  static const warmDeep = Color(0xFF110D09);
  static const warmHighlight = Color(0xFF705646);
  static const warmAura = Color(0xFF574235);
  static const warmGlow = Color(0xFF3D2C22);
  static const warmOuter = Color(0xFF241811);
  static const warmButtonDark = Color(0xFF141210);
  static const warmDialog = Color(0xFF1E1915);

  // Surfaces (light theme)
  static const background = Color(0xFFFFFFFF);
  static const surface = Color(0xFFFFFFFF);
  static const surfaceMuted = Color(0xFFF5F5F5);
  static const card = Color(0xFFFFFFFF);
  static const dialog = warmDialog;

  // Borders & dividers
  static const border = Color(0xFF3A2F28);
  static const borderStrong = Color(0xFF4A3F38);

  // Text
  static const textPrimary = warmBase;
  static const textSecondary = Color(0xFF1A1A1A);
  static const textHint = Color(0xFF666666);
  static const textLight = Color(0xFFCCCCCC);
  static const textOnDark = Color(0xFFFFFFFF);
  static const textOnDarkMuted = Color(0xB3FFFFFF); // white @ 70%
  static const textOnDarkFaint = Color(0x61FFFFFF); // white @ 38%

  // Brand accents
  static const primary = warmBase;
  static const primaryDark = Color(0xFF080604);
  static const primaryLight = warmTop;
  static const secondary = warmHighlight;
  static const secondaryDark = Color(0xFF5A4536);
  static const secondaryLight = Color(0xFF8A6A56);
  static const primarySoft = warmMid;

  // Semantic
  static const success = Color(0xFF4A7056);
  static const successSoft = Color(0xFFEFFAF5);
  static const successBorder = Color(0xFFBCE9D5);
  static const warning = Color(0xFF8A6A2A);
  static const error = Color(0xFF8A4A4A);

  // Auth flow palette (light panel over dark hero)
  static const authPanel = Color(0xFFF3F1ED);
  static const authFieldBorder = Color(0xFFBEB6AF);
  static const authText = Color(0xFF2A211C);
  static const authMutedText = Color(0xFF766E67);
  static const authHint = Color(0xFF928A83);
  static const authIcon = Color(0xFF8A8179);
  static const authError = Color(0xFFB34943);
  static const authHeroLine = Color(0xFFD8C2AB);
  static const authHeroRoute = Color(0xFFE1CBB4);

  // Warm neutral lines used on light auth panels
  static const warmLine = Color(0xFFD4CDC5);
  static const warmLineSoft = Color(0xFFE5E0DA);
  static const warmLineStrong = Color(0xFF9A8F84);

  // Text/icons on dark warm backgrounds
  static const textOnDarkSoft = Color(0xFFF5F4F2);
  static const textOnDarkDim = Color(0xFF888888);
  static const textOnDarkBright = Color(0xD9FFFFFF);
  static const textOnDarkLight = Color(0xC7FFFFFF);
  static const textOnDarkSubtle = Color(0xA8FFFFFF);

  // Wallet card deep gradient stop
  static const walletDeep = Color(0xFF123E3C);

  // Splash / hero accents
  static const warmMuted = Color(0xFFB0A8A0);
  static const darkTrack = Color(0xFF262626);

  // Bright danger (snackbars, alerts)
  static const danger = Color(0xFFF44336);

  // ── Neon dark theme (homepage, post-login) ───────────────────────
  static const neonBackground = Color(0xFF050505);
  static const neonSurface = Color(0xFF0F0F0F);
  static const neonCard = Color(0xFF151515);
  static const neonCardLight = Color(0xFF1A1A1A);
  static const neonAccent = Color(0xFF00FF7F); // neon green
  static const neonAccentDim = Color(0x3D00FF7F);
  static const neonAccentFaint = Color(0x1E00FF7F);
  static const neonTextPrimary = Color(0xFFFFFFFF);
  static const neonTextSecondary = Color(0xFFA0A0A0);
  static const neonTextMuted = Color(0xFF606060);
  static const neonBorder = Color(0xFF252525);
  static const neonBorderLight = Color(0xFF333333);
  static const neonGlow = Color(0x4000FF7F);
  static const neonSuccess = Color(0xFF00FF7F);
  static const neonError = Color(0xFFFF4D4D);

  // Utilities
  static const transparent = Color(0x00000000);
}

/// Spacing scale. Use these instead of raw EdgeInsets numbers.
abstract final class AppSpace {
  static const xxs = 2.0;
  static const five = 5.0;
  static const six = 6.0;
  static const seven = 7.0;
  static const xs = 4.0;
  static const sm = 8.0;
  static const md = 12.0;
  static const fourteen = 14.0;
  static const ten = 10.0;
  static const nine = 9.0;
  static const lg = 16.0;
  static const xl = 20.0;
  static const eighteen = 18.0;
  static const twentytwo = 22.0;
  static const twentysix = 26.0;
  static const xxl = 24.0;
  static const twentyeight = 28.0;
  static const thirtysix = 36.0;
  static const thirtyeight = 38.0;
  static const xxxl = 32.0;
  static const huge = 40.0;

  /// Standard horizontal page padding.
  static const pageHorizontal = xxl;

  /// Standard vertical gap between major sections.
  static const sectionGap = xxl;

  /// Standard page padding used by AppScaffold.
  static const pagePadding = EdgeInsets.fromLTRB(
    pageHorizontal,
    lg,
    pageHorizontal,
    xxxl,
  );

  /// Extra bottom padding so scroll content clears the floating nav bar.
  static const bottomNavClearance = 132.0;

  /// Extra bottom padding so scroll content clears a floating action button.
  static const fabClearance = 100.0;
}

/// Corner radii.
abstract final class AppRadius {
  static const xxs = 2.0;
  static const xs = 8.0;
  static const sm = 12.0;
  static const md = 14.0;
  static const lg = 16.0;
  static const xl = 20.0;
  static const card = 24.0;
  static const hero = 28.0;
  static const xxxl = 32.0;
  static const jumbo = 42.0;
  static const pill = 999.0;
}

/// Type scale. Prefer Theme text styles; use these for one-off emphasis.
abstract final class AppText {
  static const display = TextStyle(
    fontSize: 28,
    fontWeight: FontWeight.w800,
    color: AppColors.textPrimary,
  );
  static const title = TextStyle(
    fontSize: 24,
    fontWeight: FontWeight.w800,
    color: AppColors.textPrimary,
  );
  static const heading = TextStyle(
    fontSize: 20,
    fontWeight: FontWeight.w800,
    color: AppColors.textPrimary,
  );
  static const subheading = TextStyle(
    fontSize: 18,
    fontWeight: FontWeight.w700,
    color: AppColors.textPrimary,
  );
  static const body = TextStyle(
    fontSize: 15,
    fontWeight: FontWeight.w500,
    color: AppColors.textSecondary,
    height: 1.4,
  );
  static const bodySmall = TextStyle(
    fontSize: 13,
    fontWeight: FontWeight.w500,
    color: AppColors.textSecondary,
  );
  static const label = TextStyle(
    fontSize: 12,
    fontWeight: FontWeight.w700,
    color: AppColors.textHint,
    letterSpacing: 0.5,
  );
  static const amountLarge = TextStyle(
    fontSize: 48,
    fontWeight: FontWeight.w800,
    height: 1,
  );
  static const amount = TextStyle(
    fontSize: 32,
    fontWeight: FontWeight.w800,
    color: AppColors.textPrimary,
  );
  static const button = TextStyle(
    fontSize: 15,
    fontWeight: FontWeight.w700,
    fontFamily: 'Roboto',
    height: 1.2,
  );
}

/// Font-size scale. Screens reference these instead of raw numbers.
abstract final class AppFontSize {
  static const f1 = 1.0;
  static const f10 = 10.0;
  static const f11 = 11.0;
  static const f12 = 12.0;
  static const f13 = 13.0;
  static const f14 = 14.0;
  static const f15 = 15.0;
  static const f16 = 16.0;
  static const f17 = 17.0;
  static const f18 = 18.0;
  static const f19 = 19.0;
  static const f20 = 20.0;
  static const f21 = 21.0;
  static const f22 = 22.0;
  static const f24 = 24.0;
  static const f25 = 25.0;
  static const f27 = 27.0;
  static const f28 = 28.0;
  static const f32 = 32.0;
  static const f34 = 34.0;
  static const f36 = 36.0;
  static const f38 = 38.0;
  static const f48 = 48.0;
}

/// Reusable elevation recipes.
abstract final class AppShadows {
  static const card = [
    BoxShadow(
      color: Color(0x1207294D),
      blurRadius: 24,
      offset: Offset(0, 12),
    ),
  ];
  static const cardSoft = [
    BoxShadow(
      color: Color(0x120B2E59),
      blurRadius: 28,
      offset: Offset(0, 14),
    ),
  ];
  static const tile = [
    BoxShadow(
      color: Color(0x0A0A0806),
      blurRadius: 12,
      offset: Offset(0, 4),
    ),
  ];
}
