import 'package:flutter/material.dart';
import 'poland_colors.dart';

class PolandTheme {
  PolandTheme._();

  static const String persianFontFamily = 'Vazirmatn';
  static const String latinFontFamily = 'PlusJakartaSans';
  static const String armenianFontFamily = 'NotoSansArmenian';
  static const List<String> fontFallback = [
    armenianFontFamily,
    persianFontFamily,
    latinFontFamily,
  ];

  static TextTheme _buildTextTheme(Color primaryColor, Color mutedColor) {
    return TextTheme(
      displaySmall: TextStyle(
        fontFamily: persianFontFamily,
        fontFamilyFallback: fontFallback,
        fontWeight: FontWeight.w800,
        fontSize: 30,
        height: 1.33,
        color: primaryColor,
      ),
      headlineMedium: TextStyle(
        fontFamily: persianFontFamily,
        fontFamilyFallback: fontFallback,
        fontWeight: FontWeight.w800,
        fontSize: 24,
        height: 1.41,
        color: primaryColor,
      ),
      headlineSmall: TextStyle(
        fontFamily: persianFontFamily,
        fontFamilyFallback: fontFallback,
        fontWeight: FontWeight.w800,
        fontSize: 20,
        height: 1.4,
        color: primaryColor,
      ),
      titleLarge: TextStyle(
        fontFamily: persianFontFamily,
        fontFamilyFallback: fontFallback,
        fontWeight: FontWeight.w800,
        fontSize: 18,
        height: 1.44,
        color: primaryColor,
      ),
      titleMedium: TextStyle(
        fontFamily: persianFontFamily,
        fontFamilyFallback: fontFallback,
        fontWeight: FontWeight.w700,
        fontSize: 16,
        height: 1.5,
        color: primaryColor,
      ),
      titleSmall: TextStyle(
        fontFamily: persianFontFamily,
        fontFamilyFallback: fontFallback,
        fontWeight: FontWeight.w700,
        fontSize: 14,
        height: 1.43,
        color: primaryColor,
      ),
      bodyLarge: TextStyle(
        fontFamily: persianFontFamily,
        fontFamilyFallback: fontFallback,
        fontWeight: FontWeight.w500,
        fontSize: 16,
        height: 1.62,
        color: primaryColor,
      ),
      bodyMedium: TextStyle(
        fontFamily: persianFontFamily,
        fontFamilyFallback: fontFallback,
        fontWeight: FontWeight.w500,
        fontSize: 14,
        height: 1.57,
        color: primaryColor,
      ),
      bodySmall: TextStyle(
        fontFamily: persianFontFamily,
        fontFamilyFallback: fontFallback,
        fontWeight: FontWeight.w500,
        fontSize: 12,
        height: 1.5,
        color: mutedColor,
      ),
      labelLarge: TextStyle(
        fontFamily: persianFontFamily,
        fontFamilyFallback: fontFallback,
        fontWeight: FontWeight.w800,
        fontSize: 15,
        height: 1.33,
        color: primaryColor,
      ),
      labelMedium: TextStyle(
        fontFamily: persianFontFamily,
        fontFamilyFallback: fontFallback,
        fontWeight: FontWeight.w700,
        fontSize: 12,
        height: 1.33,
        color: primaryColor,
      ),
      labelSmall: TextStyle(
        fontFamily: persianFontFamily,
        fontFamilyFallback: fontFallback,
        fontWeight: FontWeight.w700,
        fontSize: 11,
        height: 1.36,
        color: mutedColor,
      ),
    );
  }

  static ThemeData light() {
    const colorScheme = ColorScheme.light(
      primary: PolandColors.accentLight,
      onPrimary: Color(0xFFFAFAFA),
      primaryContainer: PolandColors.surfaceVariantLight,
      onPrimaryContainer: PolandColors.onBgLight,
      secondary: Color(0xFF3F3F46),
      onSecondary: Colors.white,
      secondaryContainer: PolandColors.surfaceVariantLight,
      onSecondaryContainer: PolandColors.onBgLight,
      tertiary: PolandColors.duoGold,
      onTertiary: Color(0xFF3C2700),
      tertiaryContainer: PolandColors.duoGoldGlowLight,
      onTertiaryContainer: PolandColors.idleInkLight,
      error: PolandColors.heartRuby,
      onError: Colors.white,
      errorContainer: PolandColors.heartLightContainer,
      onErrorContainer: PolandColors.busyInkLight,
      surface: PolandColors.surfaceLight,
      onSurface: PolandColors.onBgLight,
      surfaceContainerHighest: PolandColors.surfaceVariantLight,
      onSurfaceVariant: PolandColors.onSurfaceVariantLight,
      outline: PolandColors.borderLight,
      outlineVariant: PolandColors.borderShadowLight,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      fontFamily: persianFontFamily,
      fontFamilyFallback: fontFallback,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: PolandColors.bgLight,
      textTheme: _buildTextTheme(PolandColors.onBgLight, PolandColors.onSurfaceVariantLight),
      dividerColor: PolandColors.borderLight,
      appBarTheme: const AppBarTheme(
        backgroundColor: PolandColors.bgLight,
        foregroundColor: PolandColors.onBgLight,
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
      ),
      cardTheme: CardThemeData(
        color: PolandColors.surfaceLight,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: PolandColors.borderLight, width: 1),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: PolandColors.surfaceLight,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(26)),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: PolandColors.surfaceLight,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: PolandColors.onBgLight,
        contentTextStyle: const TextStyle(
          fontFamily: persianFontFamily,
          color: Colors.white,
          fontWeight: FontWeight.w600,
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        behavior: SnackBarBehavior.floating,
        insetPadding: const EdgeInsets.fromLTRB(16, 0, 16, 88),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: PolandColors.surfaceVariantLight,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: PolandColors.borderLight),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: PolandColors.borderLight),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: PolandColors.accentLight, width: 1.8),
        ),
      ),
      extensions: const [PolandExtraColors.light],
    );
  }

  static ThemeData dark() {
    const colorScheme = ColorScheme.dark(
      primary: PolandColors.accentDark,
      onPrimary: Color(0xFF09090B),
      primaryContainer: Color(0xFF27272A),
      onPrimaryContainer: PolandColors.onBgDark,
      secondary: Color(0xFFD4D4D8),
      onSecondary: Color(0xFF09090B),
      secondaryContainer: Color(0xFF27272A),
      onSecondaryContainer: PolandColors.onBgDark,
      tertiary: PolandColors.duoGold,
      onTertiary: Color(0xFF2B1B00),
      tertiaryContainer: PolandColors.duoGoldGlowDark,
      onTertiaryContainer: PolandColors.idleInkDark,
      error: PolandColors.heartRuby,
      onError: Colors.white,
      errorContainer: PolandColors.heartDarkContainer,
      onErrorContainer: PolandColors.busyInkDark,
      surface: PolandColors.surfaceDark,
      onSurface: PolandColors.onBgDark,
      surfaceContainerHighest: PolandColors.surfaceVariantDark,
      onSurfaceVariant: PolandColors.onSurfaceVariantDark,
      outline: PolandColors.borderDark,
      outlineVariant: PolandColors.borderShadowDark,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      fontFamily: persianFontFamily,
      fontFamilyFallback: fontFallback,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: PolandColors.bgDark,
      textTheme: _buildTextTheme(PolandColors.onBgDark, PolandColors.onSurfaceVariantDark),
      dividerColor: PolandColors.borderDark,
      appBarTheme: const AppBarTheme(
        backgroundColor: PolandColors.bgDark,
        foregroundColor: PolandColors.onBgDark,
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
      ),
      cardTheme: CardThemeData(
        color: PolandColors.surfaceDark,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: PolandColors.borderDark, width: 1),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: PolandColors.surfaceDark,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(26)),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: PolandColors.surfaceDark,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: PolandColors.surfaceVariantDark,
        contentTextStyle: const TextStyle(
          fontFamily: persianFontFamily,
          color: PolandColors.onBgDark,
          fontWeight: FontWeight.w600,
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        behavior: SnackBarBehavior.floating,
        insetPadding: const EdgeInsets.fromLTRB(16, 0, 16, 88),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: PolandColors.surfaceVariantDark,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: PolandColors.borderDark),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: PolandColors.borderDark),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: PolandColors.accentDark, width: 1.8),
        ),
      ),
      extensions: const [PolandExtraColors.dark],
    );
  }
}
