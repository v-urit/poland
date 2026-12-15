import 'package:flutter/material.dart';

/// Poland (پولند) unified shadcn/ui Zinc Light & Dark color system.
/// Pure monochrome neutral surfaces with zero indigo/blue cast in Dark Mode,
/// paired with restrained, non-jarring editorial & semantic accents.
class PolandColors {
  PolandColors._();

  // ── Light Mode Surfaces (shadcn/ui Zinc Light) ────────────────────────────
  static const Color bgLight = Color(0xFFFAFAFA); // zinc-50 canvas
  static const Color surfaceLight = Color(0xFFFFFFFF); // pure white card
  static const Color surfaceVariantLight = Color(0xFFF4F4F5); // zinc-100 muted
  static const Color borderLight = Color(0xFFE4E4E7); // zinc-200 hairline
  static const Color borderShadowLight = Color(0xFFD4D4D8); // zinc-300 tactile lip
  static const Color onBgLight = Color(0xFF09090B); // zinc-950 foreground
  static const Color onSurfaceVariantLight = Color(0xFF71717A); // zinc-500 muted-foreground
  static const Color secondaryInkLight = Color(0xFF71717A);

  // ── Dark Mode Surfaces (shadcn/ui Zinc Dark — zero indigo cast) ───────────
  static const Color bgDark = Color(0xFF09090B); // zinc-950 pure obsidian canvas
  static const Color surfaceDark = Color(0xFF121215); // elevated zinc-925 card
  static const Color surfaceVariantDark = Color(0xFF18181B); // zinc-900 recessed
  static const Color borderDark = Color(0xFF27272A); // zinc-800 hairline
  static const Color borderShadowDark = Color(0xFF18181B); // zinc-900 tactile lip
  static const Color onBgDark = Color(0xFFFAFAFA); // zinc-50 foreground
  static const Color onSurfaceVariantDark = Color(0xFFA1A1AA); // zinc-400 muted-foreground

  // ── Primary Interactive Monochrome Accent (shadcn/ui Primary) ─────────────
  static const Color accentLight = Color(0xFF18181B); // zinc-900
  static const Color accentDark = Color(0xFFFAFAFA); // zinc-50
  static const Color accentShadow = Color(0xFF09090B);

  // ── Liquid Glass & Presence Tokens (Monochrome Zinc Glass) ────────────────
  static const Color glassFillLight = Color(0x1409090B); // rgba(9,9,11,0.08)
  static const Color glassFillDark = Color(0x2E27272A); // zinc-800 translucent
  static const Color glassSeparatorLight = Color(0x2609090B); // crisp 15% zinc border
  static const Color glassSeparatorDark = Color(0xFF2E2E33); // crisp zinc-800+ border
  static const Color glassShadowLight = Color(0x1A000000); // soft neutral shadow
  static const Color glassShadowDark = Color(0x88000000); // deep obsidian shadow
  static const Color tabSelectionLight = Color(0x1209090B); // subtle zinc pill
  static const Color tabSelectionDark = Color(0x1FFAFAFA); // subtle luminous zinc pill

  // Presence / Status Inks & Tints (Calm, Non-Jarring)
  static const Color onlineInkLight = Color(0xFF15803D);
  static const Color onlineTintLight = Color(0xFFDCFCE7);
  static const Color onlineInkDark = Color(0xFF86EFAC);
  static const Color onlineTintDark = Color(0xFF14291D);

  static const Color idleInkLight = Color(0xFF9A6700);
  static const Color idleTintLight = Color(0xFFFEF9C3);
  static const Color idleInkDark = Color(0xFFFACC15);
  static const Color idleTintDark = Color(0xFF261F0B);

  static const Color busyInkLight = Color(0xFFB91C1C);
  static const Color busyTintLight = Color(0xFFFEE2E2);
  static const Color busyInkDark = Color(0xFFFCA5A5);
  static const Color busyTintDark = Color(0xFF2F1517);

  static const Color offlineInkLight = Color(0xFF52525B);
  static const Color offlineTintLight = Color(0xFFF4F4F5);
  static const Color offlineInkDark = Color(0xFFA1A1AA);
  static const Color offlineTintDark = Color(0xFF27272A);

  // ── Editorial Unit & Lesson Path Tones (No Neon Green, No Indigo) ─────────
  // Tone 1: Flagship shadcn Graphite
  static const Color unitGraphiteLight = Color(0xFF18181B);
  static const Color unitGraphiteLightShadow = Color(0xFF09090B);
  static const Color unitGraphiteDark = Color(0xFF27272A);
  static const Color unitGraphiteDarkShadow = Color(0xFF18181B);

  // Tone 2: Calm Slate Steel
  static const Color unitSlate = Color(0xFF334155);
  static const Color unitSlateShadow = Color(0xFF1E293B);

  // Tone 3: Warm Amber Clay
  static const Color unitAmber = Color(0xFFB45309);
  static const Color unitAmberShadow = Color(0xFF92400E);

  // Tone 4: Muted Deep Petrol
  static const Color unitPetrol = Color(0xFF115E59);
  static const Color unitPetrolShadow = Color(0xFF0F4C48);

  // ── Restrained Semantic Accents (Reserved for Feedback & Status Only) ─────
  // Success / Correct Answer Feedback
  static const Color duoGreen = Color(0xFF16A34A); // calm emerald-600
  static const Color duoGreenShadow = Color(0xFF15803D);
  static const Color duoGreenLightContainer = Color(0xFFF0FDF4);
  static const Color duoGreenDarkContainer = Color(0xFF122319);

  // Info / Gems / Links (Calm Steel Blue)
  static const Color duoSkyBlue = Color(0xFF2563EB);
  static const Color duoSkyBlueShadow = Color(0xFF1D4ED8);
  static const Color duoSkyBlueLightContainer = Color(0xFFEFF6FF);
  static const Color duoSkyBlueDarkContainer = Color(0xFF172033);

  // Mastered Gold / XP — Authentic Duolingo Legendary Gold (bright sunlit #FFC800, never muddy olive)
  static const Color duoGold = Color(0xFFFFC800);
  static const Color duoGoldHighlight = Color(0xFFFFF07A);
  static const Color duoGoldDeep = Color(0xFFFFB100);
  static const Color duoGoldShadow = Color(0xFFCC8E00);
  static const Color duoGoldGlowLight = Color(0xFFFFFBEB);
  static const Color duoGoldGlowDark = Color(0xFF221A05);

  // Streak Flame
  static const Color streakFlame = Color(0xFFEA580C);
  static const Color streakFlameShadow = Color(0xFFC2410C);

  // Hearts / Error Feedback
  static const Color heartRuby = Color(0xFFDC2626);
  static const Color heartRubyShadow = Color(0xFFB91C1C);
  static const Color heartLightContainer = Color(0xFFFEF2F2);
  static const Color heartDarkContainer = Color(0xFF2C1516);

  // Neutralized Chat Accent (Pure shadcn Zinc — ZERO purple/indigo!)
  static const Color coachViolet = Color(0xFF27272A);
  static const Color coachVioletShadow = Color(0xFF18181B);

  static const Color timedBossCrimson = Color(0xFFDC2626);
  static const Color timedBossCrimsonShadow = Color(0xFFB91C1C);

  static const Color unitTeal = Color(0xFF27272A);
  static const Color unitTealShadow = Color(0xFF18181B);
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

  // Liquid Glass & shadcn Adaptive Tokens
  final Color accent;
  final Color indigo; // retained field name for compatibility, mapped to neutral zinc
  final Color glassSurface;
  final Color glassBorder;
  final Color glassHighlight;
  final Color glassShadow;
  final Color tabSelection;
  final Color surfaceFill;
  final Color ring;
  final Color onlineInk;
  final Color onlineTint;
  final Color idleInk;
  final Color idleTint;
  final Color busyInk;
  final Color busyTint;
  final Color offlineInk;
  final Color offlineTint;

  const PolandExtraColors({
    required this.border,
    required this.borderShadow,
    required this.cardElevated,
    required this.goldGlow,
    required this.successContainer,
    required this.errorContainer,
    required this.infoContainer,
    required this.onMuted,
    required this.accent,
    required this.indigo,
    required this.glassSurface,
    required this.glassBorder,
    required this.glassHighlight,
    required this.glassShadow,
    required this.tabSelection,
    required this.surfaceFill,
    required this.ring,
    required this.onlineInk,
    required this.onlineTint,
    required this.idleInk,
    required this.idleTint,
    required this.busyInk,
    required this.busyTint,
    required this.offlineInk,
    required this.offlineTint,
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
    accent: PolandColors.accentLight,
    indigo: Color(0xFF3F3F46), // zinc-700 neutral (no indigo!)
    glassSurface: Color(0xEBFFFFFF),
    glassBorder: PolandColors.glassSeparatorLight,
    glassHighlight: Color(0xB3FFFFFF),
    glassShadow: PolandColors.glassShadowLight,
    tabSelection: PolandColors.tabSelectionLight,
    surfaceFill: PolandColors.glassFillLight,
    ring: Color(0xFFFFFFFF),
    onlineInk: PolandColors.onlineInkLight,
    onlineTint: PolandColors.onlineTintLight,
    idleInk: PolandColors.idleInkLight,
    idleTint: PolandColors.idleTintLight,
    busyInk: PolandColors.busyInkLight,
    busyTint: PolandColors.busyTintLight,
    offlineInk: PolandColors.offlineInkLight,
    offlineTint: PolandColors.offlineTintLight,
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
    accent: PolandColors.accentDark,
    indigo: Color(0xFFD4D4D8), // zinc-300 neutral (no indigo!)
    glassSurface: Color(0xEB141417),
    glassBorder: PolandColors.glassSeparatorDark,
    glassHighlight: Color(0x14FFFFFF),
    glassShadow: PolandColors.glassShadowDark,
    tabSelection: PolandColors.tabSelectionDark,
    surfaceFill: PolandColors.glassFillDark,
    ring: Color(0xFF121215),
    onlineInk: PolandColors.onlineInkDark,
    onlineTint: PolandColors.onlineTintDark,
    idleInk: PolandColors.idleInkDark,
    idleTint: PolandColors.idleTintDark,
    busyInk: PolandColors.busyInkDark,
    busyTint: PolandColors.busyTintDark,
    offlineInk: PolandColors.offlineInkDark,
    offlineTint: PolandColors.offlineTintDark,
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
    Color? accent,
    Color? indigo,
    Color? glassSurface,
    Color? glassBorder,
    Color? glassHighlight,
    Color? glassShadow,
    Color? tabSelection,
    Color? surfaceFill,
    Color? ring,
    Color? onlineInk,
    Color? onlineTint,
    Color? idleInk,
    Color? idleTint,
    Color? busyInk,
    Color? busyTint,
    Color? offlineInk,
    Color? offlineTint,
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
      accent: accent ?? this.accent,
      indigo: indigo ?? this.indigo,
      glassSurface: glassSurface ?? this.glassSurface,
      glassBorder: glassBorder ?? this.glassBorder,
      glassHighlight: glassHighlight ?? this.glassHighlight,
      glassShadow: glassShadow ?? this.glassShadow,
      tabSelection: tabSelection ?? this.tabSelection,
      surfaceFill: surfaceFill ?? this.surfaceFill,
      ring: ring ?? this.ring,
      onlineInk: onlineInk ?? this.onlineInk,
      onlineTint: onlineTint ?? this.onlineTint,
      idleInk: idleInk ?? this.idleInk,
      idleTint: idleTint ?? this.idleTint,
      busyInk: busyInk ?? this.busyInk,
      busyTint: busyTint ?? this.busyTint,
      offlineInk: offlineInk ?? this.offlineInk,
      offlineTint: offlineTint ?? this.offlineTint,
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
      accent: Color.lerp(accent, other.accent, t)!,
      indigo: Color.lerp(indigo, other.indigo, t)!,
      glassSurface: Color.lerp(glassSurface, other.glassSurface, t)!,
      glassBorder: Color.lerp(glassBorder, other.glassBorder, t)!,
      glassHighlight: Color.lerp(glassHighlight, other.glassHighlight, t)!,
      glassShadow: Color.lerp(glassShadow, other.glassShadow, t)!,
      tabSelection: Color.lerp(tabSelection, other.tabSelection, t)!,
      surfaceFill: Color.lerp(surfaceFill, other.surfaceFill, t)!,
      ring: Color.lerp(ring, other.ring, t)!,
      onlineInk: Color.lerp(onlineInk, other.onlineInk, t)!,
      onlineTint: Color.lerp(onlineTint, other.onlineTint, t)!,
      idleInk: Color.lerp(idleInk, other.idleInk, t)!,
      idleTint: Color.lerp(idleTint, other.idleTint, t)!,
      busyInk: Color.lerp(busyInk, other.busyInk, t)!,
      busyTint: Color.lerp(busyTint, other.busyTint, t)!,
      offlineInk: Color.lerp(offlineInk, other.offlineInk, t)!,
      offlineTint: Color.lerp(offlineTint, other.offlineTint, t)!,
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
