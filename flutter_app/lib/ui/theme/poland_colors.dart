import 'package:flutter/material.dart';

/// Exact Poland (پولند) Duolingo-style tactile color tokens
class PolandColors {
  PolandColors._();

  // Light Surfaces
  static const Color bgLight = Color(0xFFFFFFFF);
  static const Color surfaceLight = Color(0xFFFFFFFF);
  static const Color surfaceVariantLight = Color(0xFFF7F7F7);
  static const Color borderLight = Color(0xFFE5E5E5);
  static const Color borderShadowLight = Color(0xFFD0D0D0);
  static const Color onBgLight = Color(0xFF3C3C3C);
  static const Color onSurfaceVariantLight = Color(0xFF777777);

  // Dark Surfaces
  static const Color bgDark = Color(0xFF131F24);
  static const Color surfaceDark = Color(0xFF1B2B32);
  static const Color surfaceVariantDark = Color(0xFF20333B);
  static const Color borderDark = Color(0xFF37464F);
  static const Color borderShadowDark = Color(0xFF25353D);
  static const Color onBgDark = Color(0xFFF1F7FB);
  static const Color onSurfaceVariantDark = Color(0xFFA2B5C0);

  // Primary Green
  static const Color duoGreen = Color(0xFF58CC02);
  static const Color duoGreenShadow = Color(0xFF58A700);
  static const Color duoGreenLightContainer = Color(0xFFD7FFB8);
  static const Color duoGreenDarkContainer = Color(0xFF1E3A1A);

  // Sky Blue
  static const Color duoSkyBlue = Color(0xFF1CB0F6);
  static const Color duoSkyBlueShadow = Color(0xFF1899D6);
  static const Color duoSkyBlueLightContainer = Color(0xFFDDF4FF);
  static const Color duoSkyBlueDarkContainer = Color(0xFF123347);

  // Golden Mastery & Bamboo
  static const Color duoGold = Color(0xFFFFC800);
  static const Color duoGoldShadow = Color(0xFFE5A400);
  static const Color duoGoldGlowLight = Color(0xFFFFF4C2);
  static const Color duoGoldGlowDark = Color(0xFF4C3A05);

  // Semantic Accents
  static const Color streakFlame = Color(0xFFFF9600);
  static const Color streakFlameShadow = Color(0xFFCC7700);
  static const Color heartRuby = Color(0xFFFF4B4B);
  static const Color heartRubyShadow = Color(0xFFEA2B2B);
  static const Color heartLightContainer = Color(0xFFFFDFE0);
  static const Color heartDarkContainer = Color(0xFF4A1C1E);
  static const Color coachViolet = Color(0xFFCE82FF);
  static const Color coachVioletShadow = Color(0xFFA568CC);
  static const Color timedBossCrimson = Color(0xFFFF4B4B);
  static const Color timedBossCrimsonShadow = Color(0xFFD33131);
  static const Color unitTeal = Color(0xFF00CD9C);
  static const Color unitTealShadow = Color(0xFF00A87E);
}

@immutable
class PolandExtraColors extends ThemeExtension<PolandExtraColors> {
  final Color border;
  final Color borderShadow;
  final Color cardElevated;
  final Color goldGlow;
  final Color successContainer;
  final Color errorContainer;
  final Color infoContainer;
  final Color onMuted;

  const PolandExtraColors({
    required this.border,
    required this.borderShadow,
    required this.cardElevated,
    required this.goldGlow,
    required this.successContainer,
    required this.errorContainer,
    required this.infoContainer,
    required this.onMuted,
  });

  static const light = PolandExtraColors(
    border: PolandColors.borderLight,
    borderShadow: PolandColors.borderShadowLight,
    cardElevated: PolandColors.surfaceLight,
    goldGlow: PolandColors.duoGoldGlowLight,
    successContainer: PolandColors.duoGreenLightContainer,
    errorContainer: PolandColors.heartLightContainer,
    infoContainer: PolandColors.duoSkyBlueLightContainer,
    onMuted: PolandColors.onSurfaceVariantLight,
  );

  static const dark = PolandExtraColors(
    border: PolandColors.borderDark,
    borderShadow: PolandColors.borderShadowDark,
    cardElevated: PolandColors.surfaceDark,
    goldGlow: PolandColors.duoGoldGlowDark,
    successContainer: PolandColors.duoGreenDarkContainer,
    errorContainer: PolandColors.heartDarkContainer,
    infoContainer: PolandColors.duoSkyBlueDarkContainer,
    onMuted: PolandColors.onSurfaceVariantDark,
  );

  @override
  PolandExtraColors copyWith({
    Color? border,
    Color? borderShadow,
    Color? cardElevated,
    Color? goldGlow,
    Color? successContainer,
    Color? errorContainer,
    Color? infoContainer,
    Color? onMuted,
  }) {
    return PolandExtraColors(
      border: border ?? this.border,
      borderShadow: borderShadow ?? this.borderShadow,
      cardElevated: cardElevated ?? this.cardElevated,
      goldGlow: goldGlow ?? this.goldGlow,
      successContainer: successContainer ?? this.successContainer,
      errorContainer: errorContainer ?? this.errorContainer,
      infoContainer: infoContainer ?? this.infoContainer,
      onMuted: onMuted ?? this.onMuted,
    );
  }

  @override
  PolandExtraColors lerp(ThemeExtension<PolandExtraColors>? other, double t) {
    if (other is! PolandExtraColors) return this;
    return PolandExtraColors(
      border: Color.lerp(border, other.border, t)!,
      borderShadow: Color.lerp(borderShadow, other.borderShadow, t)!,
      cardElevated: Color.lerp(cardElevated, other.cardElevated, t)!,
      goldGlow: Color.lerp(goldGlow, other.goldGlow, t)!,
      successContainer: Color.lerp(successContainer, other.successContainer, t)!,
      errorContainer: Color.lerp(errorContainer, other.errorContainer, t)!,
      infoContainer: Color.lerp(infoContainer, other.infoContainer, t)!,
      onMuted: Color.lerp(onMuted, other.onMuted, t)!,
    );
  }
}

extension PolandThemeContext on BuildContext {
  PolandExtraColors get polandColors =>
      Theme.of(this).extension<PolandExtraColors>() ?? PolandExtraColors.light;

  ColorScheme get cs => Theme.of(this).colorScheme;
  TextTheme get tt => Theme.of(this).textTheme;
  bool get isDark => Theme.of(this).brightness == Brightness.dark;
}
