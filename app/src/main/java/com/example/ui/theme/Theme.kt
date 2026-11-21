package com.example.ui.theme

import androidx.compose.foundation.isSystemInDarkTheme
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.darkColorScheme
import androidx.compose.material3.lightColorScheme
import androidx.compose.runtime.Composable
import androidx.compose.runtime.CompositionLocalProvider
import androidx.compose.runtime.Immutable
import androidx.compose.runtime.staticCompositionLocalOf
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.platform.LocalLayoutDirection
import androidx.compose.ui.unit.LayoutDirection
import com.example.data.model.ThemeMode

@Immutable
data class PolandExtraColors(
    val primaryShadow: Color,
    val secondaryShadow: Color,
    val gold: Color,
    val goldShadow: Color,
    val goldGlow: Color,
    val streakFlame: Color,
    val streakShadow: Color,
    val heart: Color,
    val heartShadow: Color,
    val gem: Color,
    val coachViolet: Color,
    val coachShadow: Color,
    val timedBoss: Color,
    val timedBossShadow: Color,
    val unitTeal: Color,
    val unitTealShadow: Color,
    val cardBorder: Color,
    val cardBorderShadow: Color,
    val isDark: Boolean
)

val LocalPolandColors = staticCompositionLocalOf {
    PolandExtraColors(
        primaryShadow = DuoGreenShadow,
        secondaryShadow = DuoSkyBlueShadow,
        gold = DuoGold,
        goldShadow = DuoGoldShadow,
        goldGlow = DuoGoldGlowLight,
        streakFlame = StreakFlameOrange,
        streakShadow = StreakFlameShadow,
        heart = HeartRuby,
        heartShadow = HeartRubyShadow,
        gem = GemCyan,
        coachViolet = CoachViolet,
        coachShadow = CoachVioletShadow,
        timedBoss = TimedBossRose,
        timedBossShadow = TimedBossRoseShadow,
        unitTeal = UnitTeal,
        unitTealShadow = UnitTealShadow,
        cardBorder = DuoLightBorder,
        cardBorderShadow = DuoLightBorderShadow,
        isDark = false
    )
}

private val LightColors = lightColorScheme(
    primary = DuoGreen,
    onPrimary = Color.White,
    primaryContainer = DuoGreenLightContainer,
    onPrimaryContainer = DuoGreenOnLightContainer,
    secondary = DuoSkyBlue,
    onSecondary = Color.White,
    secondaryContainer = DuoSkyLightContainer,
    onSecondaryContainer = Color(0xFF0E6894),
    tertiary = DuoGold,
    onTertiary = Color(0xFF3A2500),
    tertiaryContainer = DuoGoldGlowLight,
    onTertiaryContainer = Color(0xFF7A5300),
    background = DuoLightBackground,
    onBackground = DuoLightOnBackground,
    surface = DuoLightSurface,
    onSurface = DuoLightOnBackground,
    surfaceVariant = DuoLightSurfaceVariant,
    onSurfaceVariant = DuoLightOnSurfaceVariant,
    outline = DuoLightBorder,
    error = HeartRuby,
    onError = Color.White
)

private val DarkColors = darkColorScheme(
    primary = DuoGreen,
    onPrimary = Color.White,
    primaryContainer = DuoGreenDarkContainer,
    onPrimaryContainer = DuoGreenOnDarkContainer,
    secondary = DuoSkyBlue,
    onSecondary = Color(0xFF062333),
    secondaryContainer = DuoSkyDarkContainer,
    onSecondaryContainer = Color(0xFF84D8FF),
    tertiary = DuoGold,
    onTertiary = Color(0xFF2E1D00),
    tertiaryContainer = DuoGoldGlowDark,
    onTertiaryContainer = Color(0xFFFFE066),
    background = DuoDarkBackground,
    onBackground = DuoDarkOnBackground,
    surface = DuoDarkSurface,
    onSurface = DuoDarkOnBackground,
    surfaceVariant = DuoDarkSurfaceVariant,
    onSurfaceVariant = DuoDarkOnSurfaceVariant,
    outline = DuoDarkBorder,
    error = HeartRuby,
    onError = Color.White
)

@Composable
fun PolandTheme(
    themeMode: ThemeMode = ThemeMode.SYSTEM,
    content: @Composable () -> Unit
) {
    val darkTheme = when (themeMode) {
        ThemeMode.LIGHT -> false
        ThemeMode.DARK -> true
        ThemeMode.SYSTEM -> isSystemInDarkTheme()
    }
    val colorScheme = if (darkTheme) DarkColors else LightColors
    val extraColors = if (darkTheme) {
        PolandExtraColors(
            primaryShadow = DuoGreenShadow,
            secondaryShadow = DuoSkyBlueShadow,
            gold = DuoGold,
            goldShadow = DuoGoldShadow,
            goldGlow = DuoGoldGlowDark,
            streakFlame = StreakFlameOrange,
            streakShadow = StreakFlameShadow,
            heart = HeartRuby,
            heartShadow = HeartRubyShadow,
            gem = GemCyan,
            coachViolet = CoachViolet,
            coachShadow = CoachVioletShadow,
            timedBoss = TimedBossRose,
            timedBossShadow = TimedBossRoseShadow,
            unitTeal = UnitTeal,
            unitTealShadow = UnitTealShadow,
            cardBorder = DuoDarkBorder,
            cardBorderShadow = DuoDarkBorderShadow,
            isDark = true
        )
    } else {
        PolandExtraColors(
            primaryShadow = DuoGreenShadow,
            secondaryShadow = DuoSkyBlueShadow,
            gold = DuoGold,
            goldShadow = DuoGoldShadow,
            goldGlow = DuoGoldGlowLight,
            streakFlame = StreakFlameOrange,
            streakShadow = StreakFlameShadow,
            heart = HeartRuby,
            heartShadow = HeartRubyShadow,
            gem = GemCyan,
            coachViolet = CoachViolet,
            coachShadow = CoachVioletShadow,
            timedBoss = TimedBossRose,
            timedBossShadow = TimedBossRoseShadow,
            unitTeal = UnitTeal,
            unitTealShadow = UnitTealShadow,
            cardBorder = DuoLightBorder,
            cardBorderShadow = DuoLightBorderShadow,
            isDark = false
        )
    }

    CompositionLocalProvider(
        LocalLayoutDirection provides LayoutDirection.Rtl,
        LocalPolandColors provides extraColors
    ) {
        MaterialTheme(
            colorScheme = colorScheme,
            typography = PolandTypography,
            content = content
        )
    }
}
