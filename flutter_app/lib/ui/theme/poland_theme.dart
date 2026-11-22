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
      primary: PolandColors.duoGreen,
      onPrimary: Colors.white,
      primaryContainer: PolandColors.duoGreenLightContainer,
      onPrimaryContainer: Color(0xFF1F4D00),
      secondary: PolandColors.duoSkyBlue,
      onSecondary: Colors.white,
      secondaryContainer: PolandColors.duoSkyBlueLightContainer,
      onSecondaryContainer: Color(0xFF004569),
      tertiary: PolandColors.duoGold,
      onTertiary: Color(0xFF3C2D00),
      tertiaryContainer: PolandColors.duoGoldGlowLight,
      onTertiaryContainer: Color(0xFF4D3900),
      error: PolandColors.heartRuby,
      onError: Colors.white,
      errorContainer: PolandColors.heartLightContainer,
      onErrorContainer: Color(0xFF8C1414),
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
      dialogTheme: DialogThemeData(
        backgroundColor: PolandColors.surfaceLight,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: PolandColors.surfaceLight,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
      ),
      extensions: const [PolandExtraColors.light],
    );
  }

  static ThemeData dark() {
    const colorScheme = ColorScheme.dark(
      primary: PolandColors.duoGreen,
      onPrimary: Color(0xFF0E2900),
      primaryContainer: PolandColors.duoGreenDarkContainer,
      onPrimaryContainer: Color(0xFFA7F56E),
      secondary: PolandColors.duoSkyBlue,
      onSecondary: Color(0xFF002438),
      secondaryContainer: PolandColors.duoSkyBlueDarkContainer,
      onSecondaryContainer: Color(0xFF8FD9FF),
      tertiary: PolandColors.duoGold,
      onTertiary: Color(0xFF3C2D00),
      tertiaryContainer: PolandColors.duoGoldGlowDark,
      onTertiaryContainer: Color(0xFFFFE585),
      error: PolandColors.heartRuby,
      onError: Colors.white,
      errorContainer: PolandColors.heartDarkContainer,
      onErrorContainer: Color(0xFFFFB2B4),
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
      dialogTheme: DialogThemeData(
        backgroundColor: PolandColors.surfaceDark,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: PolandColors.surfaceDark,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
      ),
      extensions: const [PolandExtraColors.dark],
    );
  }
}
