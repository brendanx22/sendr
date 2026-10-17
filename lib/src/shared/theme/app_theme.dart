import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart';

// SendR brand colors - Dark warm brown theme (matching welcome screen)
class AppTheme {
  // Welcome screen colors
  static const Color kDarkBase = Color(0xFF0A0806);
  static const Color kDarkWarmTop = Color(0xFF3A2F28);
  static const Color kDarkWarmMid = Color(0xFF29201B);
  static const Color kDarkWarmTransition = Color(0xFF1B1410);
  static const Color kDarkDeep = Color(0xFF110D09);
  static const Color kWarmHighlight = Color(0xFF705646);
  static const Color kWarmAura = Color(0xFF574235);
  static const Color kWarmGlow = Color(0xFF3D2C22);
  static const Color kWarmOuter = Color(0xFF241811);
  static const Color kButtonDark = Color(0xFF141210);
  static const Color kDialogBg = Color(0xFF1E1915);

  static const Color kWhite = Color(0xFFFFFFFF);
  static const Color kDarkGray = Color(0xFF1A1A1A);
  static const Color kGray = Color(0xFF666666);
  static const Color kLightGray = Color(0xFFCCCCCC);
  static const Color kVeryLightGray = Color(0xFFF5F5F5);

  // Legacy color aliases for backward compatibility
  static const Color kTeal = kDarkBase;
  static const Color kCoral = kWarmHighlight;
  static const Color kCream = kWhite;
  static const Color kInk = kDarkBase;
  static const Color kMint = kVeryLightGray;
  static const Color kGold = kGray;

  static const Color primaryColor = kDarkBase;
  static const Color primaryDark = Color(0xFF080604);
  static const Color primaryLight = kDarkWarmTop;

  static const Color secondaryColor = kWarmHighlight;
  static const Color secondaryDark = Color(0xFF5A4536);
  static const Color secondaryLight = Color(0xFF8A6A56);

  static const Color successColor = Color(0xFF4A7056);
  static const Color warningColor = Color(0xFF8A6A2A);
  static const Color errorColor = Color(0xFF8A4A4A);

  static const Color backgroundColor = kWhite;
  static const Color surfaceColor = kWhite;
  static const Color cardColor = kWhite;

  static const Color textPrimary = kDarkBase;
  static const Color textSecondary = kDarkGray;
  static const Color textHint = kGray;

  static const Color dividerColor = Color(0xFF3A2F28);
  static const Color borderColor = Color(0xFF4A3F38);

  static const Color primarySoft = kDarkWarmMid;

  static ThemeData get lightTheme {
    const buttonTextStyle = TextStyle(
      inherit: false,
      fontSize: 15,
      fontWeight: FontWeight.w700,
      fontFamily: 'Roboto',
      height: 1.2,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(
        seedColor: primaryColor,
        primary: primaryColor,
        onPrimary: Colors.white,
        secondary: secondaryColor,
        tertiary: kDarkGray,
        surface: surfaceColor,
        error: errorColor,
        brightness: Brightness.light,
      ),
      scaffoldBackgroundColor: backgroundColor,
      appBarTheme: const AppBarTheme(
        backgroundColor: backgroundColor,
        foregroundColor: textPrimary,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          color: textPrimary,
          fontSize: 22,
          fontWeight: FontWeight.w800,
        ),
      ),
      cardTheme: CardThemeData(
        color: cardColor,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: const BorderSide(color: dividerColor),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: secondaryColor,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          minimumSize: const Size.fromHeight(54),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          elevation: 0,
          textStyle: buttonTextStyle,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: primaryColor,
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          minimumSize: const Size.fromHeight(54),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          side: const BorderSide(color: dividerColor),
          textStyle: buttonTextStyle,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: primaryColor,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          textStyle: buttonTextStyle.copyWith(fontSize: 14),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: surfaceColor,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: dividerColor),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: secondaryColor, width: 2),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: errorColor),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: errorColor, width: 2),
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 16,
        ),
        hintStyle: const TextStyle(color: textHint),
        labelStyle: const TextStyle(color: textSecondary),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: surfaceColor,
        indicatorColor: kVeryLightGray,
        labelTextStyle: WidgetStateProperty.resolveWith(
          (states) => TextStyle(
            inherit: false,
            fontFamily: 'Roboto',
            fontSize: 12,
            fontWeight: states.contains(WidgetState.selected)
                ? FontWeight.w700
                : FontWeight.w500,
            color: states.contains(WidgetState.selected)
                ? secondaryColor
                : textSecondary,
          ),
        ),
        iconTheme: WidgetStateProperty.resolveWith(
          (states) => IconThemeData(
            color: states.contains(WidgetState.selected)
                ? secondaryColor
                : textSecondary,
          ),
        ),
      ),
      bottomNavigationBarTheme: const BottomNavigationBarThemeData(
        backgroundColor: surfaceColor,
        selectedItemColor: secondaryColor,
        unselectedItemColor: textSecondary,
        selectedLabelStyle: TextStyle(fontWeight: FontWeight.w600),
        type: BottomNavigationBarType.fixed,
        elevation: 8,
      ),
      dividerTheme: const DividerThemeData(color: dividerColor, thickness: 1),
      textTheme: const TextTheme(
        displayLarge: TextStyle(
          fontSize: 32,
          fontWeight: FontWeight.w800,
          color: primaryColor,
        ),
        displayMedium: TextStyle(
          fontSize: 28,
          fontWeight: FontWeight.bold,
          color: primaryColor,
        ),
        displaySmall: TextStyle(
          fontSize: 24,
          fontWeight: FontWeight.bold,
          color: primaryColor,
        ),
        headlineMedium: TextStyle(
          fontSize: 20,
          fontWeight: FontWeight.w600,
          color: textPrimary,
        ),
        headlineSmall: TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.w600,
          color: textPrimary,
        ),
        titleLarge: TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.w600,
          color: textPrimary,
        ),
        titleMedium: TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w500,
          color: textPrimary,
        ),
        bodyLarge: TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.normal,
          color: textPrimary,
        ),
        bodyMedium: TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.normal,
          color: textPrimary,
        ),
        bodySmall: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.normal,
          color: textSecondary,
        ),
        labelLarge: TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w600,
          color: textPrimary,
        ),
      ),
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.android: CupertinoPageTransitionsBuilder(),
          TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
          TargetPlatform.fuchsia: CupertinoPageTransitionsBuilder(),
          TargetPlatform.linux: CupertinoPageTransitionsBuilder(),
          TargetPlatform.macOS: CupertinoPageTransitionsBuilder(),
          TargetPlatform.windows: CupertinoPageTransitionsBuilder(),
        },
      ),
    );
  }
}
