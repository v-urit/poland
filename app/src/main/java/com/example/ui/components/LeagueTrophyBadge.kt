package com.example.ui.components

import androidx.compose.animation.core.FastOutSlowInEasing
import androidx.compose.animation.core.LinearEasing
import androidx.compose.animation.core.RepeatMode
import androidx.compose.animation.core.animateFloat
import androidx.compose.animation.core.infiniteRepeatable
import androidx.compose.animation.core.rememberInfiniteTransition
import androidx.compose.animation.core.tween
import androidx.compose.foundation.Canvas
import androidx.compose.foundation.layout.size
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.ui.Modifier
import androidx.compose.ui.geometry.CornerRadius
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.geometry.Size
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.Path
import androidx.compose.ui.graphics.StrokeCap
import androidx.compose.ui.graphics.StrokeJoin
import androidx.compose.ui.graphics.drawscope.DrawScope
import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.dp
import com.example.data.model.LeagueTier
import kotlin.math.PI
import kotlin.math.cos
import kotlin.math.sin

/**
 * Custom-drawn 3D sculpted Trophy Cup for all 10 Duolingo-equivalent Poland Leagues:
 * Bronze -> Silver -> Gold -> Sapphire -> Ruby -> Emerald -> Amethyst -> Pearl -> Obsidian -> Diamond.
 * Zero emojis!
 */
@Composable
fun LeagueTrophyBadge(
    tier: LeagueTier,
    modifier: Modifier = Modifier,
    size: Dp = 64.dp,
    isLocked: Boolean = false,
    isCurrent: Boolean = false
) {
    val animateActive = isCurrent && !isLocked
    val shimmer = if (animateActive) {
        val infinite = rememberInfiniteTransition(label = "trophy_${tier.name}")
        val anim by infinite.animateFloat(
            initialValue = 0f,
            targetValue = 1f,
            animationSpec = infiniteRepeatable(tween(2400, easing = LinearEasing), RepeatMode.Restart),
            label = "shimmer"
        )
        anim
    } else {
        0f
    }
    val glowPulse = if (animateActive) {
        val infinite = rememberInfiniteTransition(label = "trophy_glow_${tier.name}")
        val anim by infinite.animateFloat(
            initialValue = 0.88f,
            targetValue = 1.12f,
            animationSpec = infiniteRepeatable(tween(1200, easing = FastOutSlowInEasing), RepeatMode.Reverse),
            label = "glow"
        )
        anim
    } else {
        1f
    }

    val mainColor = if (isLocked) Color(0xFFB5BEC4) else Color(tier.accentHex)
    val lightColor = if (isLocked) Color(0xFFD5DCE0) else Color(tier.highlightHex)
    val darkColor = if (isLocked) Color(0xFF7D8991) else Color(tier.shadowHex)
    val gemColor = if (isLocked) Color(0xFF939FA6) else Color(tier.gemHex)

    Canvas(
        modifier = modifier
            .size(size)
            .semantics { contentDescription = tier.titleFa }
    ) {
        val w = this.size.width
        val h = this.size.height
        val cx = w * 0.5f
        val outlineW = (w * 0.032f).coerceIn(1.6f, 4.5f)
        val strokeColor = if (isLocked) Color(0xFF68747C) else darkColor

        // Subtle glowing aura behind active league trophy
        if (isCurrent && !isLocked) {
            drawCircle(
                brush = Brush.radialGradient(
                    colors = listOf(mainColor.copy(alpha = 0.34f), Color.Transparent),
                    center = Offset(cx, h * 0.45f),
                    radius = w * 0.50f * glowPulse
                ),
                radius = w * 0.50f * glowPulse,
                center = Offset(cx, h * 0.45f)
            )
        }

        // 1. Curved Left & Right Trophy Handles
        val handleStroke = Stroke(width = w * 0.075f, cap = StrokeCap.Round, join = StrokeJoin.Round)
        val leftHandle = Path().apply {
            moveTo(cx - w * 0.24f, h * 0.24f)
            cubicTo(cx - w * 0.45f, h * 0.24f, cx - w * 0.44f, h * 0.54f, cx - w * 0.18f, h * 0.52f)
        }
        val rightHandle = Path().apply {
            moveTo(cx + w * 0.24f, h * 0.24f)
            cubicTo(cx + w * 0.45f, h * 0.24f, cx + w * 0.44f, h * 0.54f, cx + w * 0.18f, h * 0.52f)
        }
        drawPath(leftHandle, color = darkColor, style = handleStroke)
        drawPath(rightHandle, color = darkColor, style = handleStroke)
        val innerHandleStroke = Stroke(width = w * 0.042f, cap = StrokeCap.Round)
        drawPath(leftHandle, color = lightColor, style = innerHandleStroke)
        drawPath(rightHandle, color = lightColor, style = innerHandleStroke)

        // 2. Sculpted Pedestal Stem & Base
        val stemPath = Path().apply {
            moveTo(cx - w * 0.08f, h * 0.62f)
            lineTo(cx + w * 0.08f, h * 0.62f)
            lineTo(cx + w * 0.13f, h * 0.77f)
            lineTo(cx - w * 0.13f, h * 0.77f)
            close()
        }
        drawPath(
            stemPath,
            brush = Brush.horizontalGradient(listOf(darkColor, lightColor, mainColor, darkColor))
        )
        drawPath(stemPath, color = strokeColor, style = Stroke(width = outlineW * 0.8f))

        // Upper pedestal tier
        drawRoundRect(
            brush = Brush.horizontalGradient(listOf(darkColor, mainColor, lightColor, darkColor)),
            topLeft = Offset(cx - w * 0.22f, h * 0.75f),
            size = Size(w * 0.44f, h * 0.08f),
            cornerRadius = CornerRadius(w * 0.04f, w * 0.04f)
        )
        // Lower heavy plinth base
        val baseDark = if (isLocked) Color(0xFF6B7780) else Color(0xFF2F2824)
        val baseMid = if (isLocked) Color(0xFF839099) else Color(0xFF4A3F39)
        drawRoundRect(
            brush = Brush.horizontalGradient(listOf(baseDark, baseMid, baseDark)),
            topLeft = Offset(cx - w * 0.29f, h * 0.82f),
            size = Size(w * 0.58f, h * 0.12f),
            cornerRadius = CornerRadius(w * 0.045f, w * 0.045f)
        )
        // Gold/metal nameplate strip on plinth
        drawRoundRect(
            color = lightColor.copy(alpha = 0.9f),
            topLeft = Offset(cx - w * 0.14f, h * 0.855f),
            size = Size(w * 0.28f, h * 0.045f),
            cornerRadius = CornerRadius(w * 0.02f, w * 0.02f)
        )

        // 3. Main Trophy Goblet Chalice Body
        val cupPath = Path().apply {
            moveTo(cx - w * 0.27f, h * 0.18f)
            lineTo(cx + w * 0.27f, h * 0.18f)
            cubicTo(cx + w * 0.27f, h * 0.48f, cx + w * 0.18f, h * 0.64f, cx, h * 0.65f)
            cubicTo(cx - w * 0.18f, h * 0.64f, cx - w * 0.27f, h * 0.48f, cx - w * 0.27f, h * 0.18f)
            close()
        }
        drawPath(
            cupPath,
            brush = Brush.linearGradient(
                colors = listOf(lightColor, mainColor, darkColor),
                start = Offset(cx - w * 0.28f, h * 0.18f),
                end = Offset(cx + w * 0.28f, h * 0.66f)
            )
        )
        drawPath(cupPath, color = strokeColor, style = Stroke(width = outlineW, join = StrokeJoin.Round))

        // Glossy metallic specular highlight band along left curve of goblet
        val glossPath = Path().apply {
            moveTo(cx - w * 0.18f, h * 0.23f)
            cubicTo(cx - w * 0.18f, h * 0.40f, cx - w * 0.13f, h * 0.52f, cx - w * 0.07f, h * 0.56f)
        }
        drawPath(
            glossPath,
            color = Color.White.copy(alpha = if (isLocked) 0.25f else 0.48f),
            style = Stroke(width = w * 0.048f, cap = StrokeCap.Round)
        )

        // Top sculpted rim lip
        drawRoundRect(
            brush = Brush.horizontalGradient(listOf(darkColor, lightColor, mainColor, darkColor)),
            topLeft = Offset(cx - w * 0.30f, h * 0.14f),
            size = Size(w * 0.60f, h * 0.075f),
            cornerRadius = CornerRadius(w * 0.04f, w * 0.04f)
        )
        drawRoundRect(
            color = strokeColor,
            topLeft = Offset(cx - w * 0.30f, h * 0.14f),
            size = Size(w * 0.60f, h * 0.075f),
            cornerRadius = CornerRadius(w * 0.04f, w * 0.04f),
            style = Stroke(width = outlineW * 0.8f)
        )

        // 4. Center Emblem Jewel (faceted diamond / star / pearl / crown per tier!)
        val emblemCenter = Offset(cx, h * 0.39f)
        val emblemR = w * 0.115f
        when {
            isLocked -> {
                // Clean padlock silhouette on locked future leagues
                drawCircle(Color.White.copy(alpha = 0.8f), emblemR * 0.8f, emblemCenter)
                drawRoundRect(
                    color = Color(0xFF6B7780),
                    topLeft = Offset(emblemCenter.x - emblemR * 0.45f, emblemCenter.y - emblemR * 0.1f),
                    size = Size(emblemR * 0.9f, emblemR * 0.65f),
                    cornerRadius = CornerRadius(3f, 3f)
                )
                drawArc(
                    color = Color(0xFF6B7780),
                    startAngle = 180f,
                    sweepAngle = 180f,
                    useCenter = false,
                    topLeft = Offset(emblemCenter.x - emblemR * 0.30f, emblemCenter.y - emblemR * 0.58f),
                    size = Size(emblemR * 0.60f, emblemR * 0.65f),
                    style = Stroke(width = outlineW * 0.9f, cap = StrokeCap.Round)
                )
            }
            tier == LeagueTier.PEARL -> {
                // Luminous iridescent Pearl orb
                drawCircle(
                    brush = Brush.radialGradient(
                        listOf(Color.White, Color(0xFFFFD6EC), gemColor),
                        center = Offset(emblemCenter.x - emblemR * 0.25f, emblemCenter.y - emblemR * 0.25f),
                        radius = emblemR * 1.1f
                    ),
                    radius = emblemR,
                    center = emblemCenter
                )
                drawCircle(strokeColor, emblemR, emblemCenter, style = Stroke(outlineW * 0.65f))
            }
            tier == LeagueTier.DIAMOND || tier == LeagueTier.SAPPHIRE || tier == LeagueTier.RUBY || tier == LeagueTier.EMERALD || tier == LeagueTier.AMETHYST -> {
                // Faceted Crystal Gem Crest!
                val gemPath = Path().apply {
                    moveTo(emblemCenter.x, emblemCenter.y - emblemR * 1.15f)
                    lineTo(emblemCenter.x + emblemR * 0.95f, emblemCenter.y)
                    lineTo(emblemCenter.x, emblemCenter.y + emblemR * 1.15f)
                    lineTo(emblemCenter.x - emblemR * 0.95f, emblemCenter.y)
                    close()
                }
                drawPath(
                    gemPath,
                    brush = Brush.linearGradient(
                        listOf(Color.White, gemColor, darkColor),
                        start = Offset(emblemCenter.x - emblemR, emblemCenter.y - emblemR),
                        end = Offset(emblemCenter.x + emblemR, emblemCenter.y + emblemR)
                    )
                )
                drawPath(gemPath, color = Color.White.copy(alpha = 0.85f), style = Stroke(outlineW * 0.65f, join = StrokeJoin.Round))
            }
            else -> {
                // Royal 5-point metallic star inlay (Bronze / Silver / Gold / Obsidian)
                drawFivePointStar(emblemCenter, emblemR * 1.15f, gemColor, strokeColor, outlineW * 0.55f)
            }
        }

        // 5. Royal Crown floating above Diamond League Trophy + live shimmer sparkles!
        if (tier == LeagueTier.DIAMOND && !isLocked) {
            val crownPath = Path().apply {
                moveTo(cx - w * 0.16f, h * 0.11f)
                lineTo(cx - w * 0.19f, h * 0.03f)
                lineTo(cx - w * 0.07f, h * 0.075f)
                lineTo(cx, h * 0.01f)
                lineTo(cx + w * 0.07f, h * 0.075f)
                lineTo(cx + w * 0.19f, h * 0.03f)
                lineTo(cx + w * 0.16f, h * 0.11f)
                close()
            }
            drawPath(crownPath, color = Color(0xFFFFD54F))
            drawPath(crownPath, color = Color(0xFFB46900), style = Stroke(outlineW * 0.65f, join = StrokeJoin.Round))
        }

        if (isCurrent && !isLocked) {
            val sparkPulse = 0.65f + 0.4f * sin(shimmer * 2f * PI).toFloat()
            drawTrophySparkle(Offset(w * 0.16f, h * 0.16f), w * 0.07f * sparkPulse, Color(0xFFFFE57F))
            drawTrophySparkle(Offset(w * 0.85f, h * 0.20f), w * 0.055f * (1.4f - sparkPulse * 0.4f), Color.White)
        }
    }
}

/**
 * Custom miniature sculpted Rank Cup for leaderboard Top 3 (Gold #1, Silver #2, Bronze #3) — ZERO emojis!
 */
@Composable
fun RankCupBadge(
    rank: Int,
    modifier: Modifier = Modifier,
    size: Dp = 36.dp
) {
    val tier = when (rank) {
        1 -> LeagueTier.GOLD
        2 -> LeagueTier.SILVER
        else -> LeagueTier.BRONZE
    }
    LeagueTrophyBadge(
        tier = tier,
        size = size,
        isLocked = false,
        isCurrent = rank == 1,
        modifier = modifier
    )
}

private fun DrawScope.drawFivePointStar(
    center: Offset,
    outerR: Float,
    fill: Color,
    stroke: Color,
    strokeW: Float
) {
    val innerR = outerR * 0.46f
    val path = Path()
    for (i in 0 until 10) {
        val r = if (i % 2 == 0) outerR else innerR
        val angle = (-90.0 + i * 36.0) * PI / 180.0
        val x = center.x + (r * cos(angle)).toFloat()
        val y = center.y + (r * sin(angle)).toFloat()
        if (i == 0) path.moveTo(x, y) else path.lineTo(x, y)
    }
    path.close()
    drawPath(path, color = fill)
    drawPath(path, color = stroke, style = Stroke(width = strokeW, join = StrokeJoin.Round))
}

private fun DrawScope.drawTrophySparkle(center: Offset, r: Float, color: Color) {
    val p = Path().apply {
        moveTo(center.x, center.y - r)
        quadraticTo(center.x, center.y, center.x + r, center.y)
        quadraticTo(center.x, center.y, center.x, center.y + r)
        quadraticTo(center.x, center.y, center.x - r, center.y)
        quadraticTo(center.x, center.y, center.x, center.y - r)
        close()
    }
    drawPath(p, color = color)
}
