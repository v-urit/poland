package com.example.ui.components

import androidx.activity.compose.BackHandler
import androidx.compose.animation.core.FastOutSlowInEasing
import androidx.compose.animation.core.LinearEasing
import androidx.compose.animation.core.RepeatMode
import androidx.compose.animation.core.Spring
import androidx.compose.animation.core.animateDpAsState
import androidx.compose.animation.core.animateFloat
import androidx.compose.animation.core.infiniteRepeatable
import androidx.compose.animation.core.rememberInfiniteTransition
import androidx.compose.animation.core.spring
import androidx.compose.animation.core.tween
import androidx.compose.foundation.BorderStroke
import androidx.compose.foundation.Canvas
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.interaction.MutableInteractionSource
import androidx.compose.foundation.interaction.collectIsPressedAsState
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxHeight
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.offset
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.AutoAwesome
import androidx.compose.material.icons.filled.Book
import androidx.compose.material.icons.filled.CardGiftcard
import androidx.compose.material.icons.filled.ChatBubble
import androidx.compose.material.icons.filled.Check
import androidx.compose.material.icons.filled.EmojiEvents
import androidx.compose.material.icons.filled.Favorite
import androidx.compose.material.icons.filled.Headphones
import androidx.compose.material.icons.filled.LocalFireDepartment
import androidx.compose.material.icons.filled.Lock
import androidx.compose.material.icons.automirrored.filled.MenuBook
import androidx.compose.material.icons.filled.School
import androidx.compose.material.icons.filled.Star
import androidx.compose.material.icons.filled.Timer
import androidx.compose.material3.HorizontalDivider
import androidx.compose.material3.Icon
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Surface
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.remember
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.draw.scale
import androidx.compose.ui.geometry.CornerRadius
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.geometry.Size
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.Path
import androidx.compose.ui.graphics.StrokeCap
import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.compose.ui.hapticfeedback.HapticFeedbackType
import androidx.compose.ui.platform.LocalHapticFeedback
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import com.example.data.local.UserProfileEntity
import com.example.data.model.LanguageCourse
import com.example.data.model.LessonIconType
import com.example.ui.theme.LocalPolandColors
import kotlin.math.PI
import kotlin.math.cos
import kotlin.math.sin

/**
 * Chunky Duolingo-style 3D tactile CTA button with solid bottom lip that physically depresses.
 */
@Composable
fun TactileButton(
    text: String,
    onClick: () -> Unit,
    modifier: Modifier = Modifier,
    containerColor: Color = MaterialTheme.colorScheme.primary,
    shadowColor: Color = LocalPolandColors.current.primaryShadow,
    contentColor: Color = MaterialTheme.colorScheme.onPrimary,
    enabled: Boolean = true,
    testTagName: String = "tactile_button"
) {
    val haptic = LocalHapticFeedback.current
    val interactionSource = remember { MutableInteractionSource() }
    val isPressed by interactionSource.collectIsPressedAsState()
    val lipHeight = 5.dp
    val pressOffset by animateDpAsState(
        targetValue = if (isPressed && enabled) lipHeight else 0.dp,
        animationSpec = spring(stiffness = Spring.StiffnessHigh),
        label = "tactile_press"
    )

    val effectiveBg = if (enabled) containerColor else MaterialTheme.colorScheme.surfaceVariant
    val effectiveShadow = if (enabled) shadowColor else MaterialTheme.colorScheme.outline
    val effectiveFg = if (enabled) contentColor else MaterialTheme.colorScheme.onSurfaceVariant

    Box(
        modifier = modifier
            .height(54.dp)
            .testTag(testTagName)
            .clickable(
                enabled = enabled,
                interactionSource = interactionSource,
                indication = null
            ) {
                haptic.performHapticFeedback(HapticFeedbackType.TextHandleMove)
                onClick()
            }
    ) {
        Box(
            modifier = Modifier
                .fillMaxSize()
                .padding(top = lipHeight)
                .clip(RoundedCornerShape(16.dp))
                .background(effectiveShadow)
        )
        Box(
            modifier = Modifier
                .fillMaxSize()
                .padding(bottom = lipHeight)
                .offset(y = pressOffset)
                .clip(RoundedCornerShape(16.dp))
                .background(effectiveBg),
            contentAlignment = Alignment.Center
        ) {
            Text(
                text = text,
                style = MaterialTheme.typography.labelLarge,
                fontWeight = FontWeight.ExtraBold,
                color = effectiveFg,
                maxLines = 1,
                overflow = TextOverflow.Ellipsis
            )
        }
    }
}

/**
 * Authentic Duolingo glossy pill progress bar with inner white highlight streak.
 */
@Composable
fun DuolingoProgressBar(
    progress: Float,
    color: Color = MaterialTheme.colorScheme.primary,
    trackColor: Color = MaterialTheme.colorScheme.surfaceVariant,
    height: Dp = 16.dp,
    modifier: Modifier = Modifier
) {
    val clamped = progress.coerceIn(0.06f, 1f)
    Canvas(
        modifier = modifier
            .height(height)
            .clip(RoundedCornerShape(height / 2))
    ) {
        val r = size.height / 2f
        // Track
        drawRoundRect(
            color = trackColor,
            size = size,
            cornerRadius = CornerRadius(r, r)
        )
        // Active bar
        val fillW = (size.width * clamped).coerceAtLeast(size.height)
        drawRoundRect(
            color = color,
            size = Size(fillW, size.height),
            cornerRadius = CornerRadius(r, r)
        )
        // Signature Duolingo glossy inner highlight stripe
        val glossInsetX = size.height * 0.45f
        val glossW = (fillW - glossInsetX * 2f).coerceAtLeast(0f)
        if (glossW > 4f) {
            drawRoundRect(
                color = Color.White.copy(alpha = 0.28f),
                topLeft = Offset(glossInsetX, size.height * 0.20f),
                size = Size(glossW, size.height * 0.26f),
                cornerRadius = CornerRadius(r, r)
            )
        }
    }
}

/**
 * Clean flat Duolingo-style Top HUD Bar with interactive Flag, Streak, Gems, and Hearts.
 */
@Composable
fun TopHudBar(
    course: LanguageCourse,
    profile: UserProfileEntity,
    onCourseClick: () -> Unit,
    onStreakClick: () -> Unit = {},
    onGemsClick: () -> Unit = {},
    onHeartsClick: () -> Unit,
    modifier: Modifier = Modifier
) {
    val extra = LocalPolandColors.current
    val boostActive = profile.doubleXpUntilMs > System.currentTimeMillis()

    Column(
        modifier = modifier
            .fillMaxWidth()
            .background(MaterialTheme.colorScheme.background)
    ) {
        Row(
            modifier = Modifier
                .fillMaxWidth()
                .padding(horizontal = 14.dp, vertical = 10.dp),
            verticalAlignment = Alignment.CenterVertically,
            horizontalArrangement = Arrangement.SpaceBetween
        ) {
            // Flag / Course switcher pill
            Surface(
                shape = RoundedCornerShape(12.dp),
                color = MaterialTheme.colorScheme.surface,
                border = BorderStroke(2.dp, extra.cardBorder),
                modifier = Modifier
                    .testTag("course_switcher_button")
                    .clickable(onClick = onCourseClick)
            ) {
                Row(
                    modifier = Modifier.padding(horizontal = 10.dp, vertical = 5.dp),
                    verticalAlignment = Alignment.CenterVertically
                ) {
                    Text(text = course.flagEmoji, fontSize = 22.sp)
                    Spacer(Modifier.width(5.dp))
                    Text(
                        text = course.nameFa,
                        style = MaterialTheme.typography.labelLarge,
                        fontWeight = FontWeight.ExtraBold,
                        color = MaterialTheme.colorScheme.onSurface
                    )
                }
            }

            // Streak Flame
            Row(
                verticalAlignment = Alignment.CenterVertically,
                modifier = Modifier
                    .clip(RoundedCornerShape(10.dp))
                    .clickable(onClick = onStreakClick)
                    .padding(horizontal = 6.dp, vertical = 4.dp)
                    .testTag("streak_hud_button")
            ) {
                Icon(
                    imageVector = Icons.Default.LocalFireDepartment,
                    contentDescription = "روزهای متوالی",
                    tint = extra.streakFlame,
                    modifier = Modifier.size(24.dp)
                )
                Spacer(Modifier.width(3.dp))
                Text(
                    text = "${profile.streakDays}",
                    style = MaterialTheme.typography.titleSmall,
                    fontWeight = FontWeight.ExtraBold,
                    color = extra.streakFlame
                )
            }

            // Gems (or 2x badge)
            Row(
                verticalAlignment = Alignment.CenterVertically,
                modifier = Modifier
                    .clip(RoundedCornerShape(10.dp))
                    .clickable(onClick = onGemsClick)
                    .padding(horizontal = 6.dp, vertical = 4.dp)
                    .testTag("gems_hud_button")
            ) {
                Text(text = if (boostActive) "⚡" else "💎", fontSize = 18.sp)
                Spacer(Modifier.width(4.dp))
                Text(
                    text = "${profile.gems}",
                    style = MaterialTheme.typography.titleSmall,
                    fontWeight = FontWeight.ExtraBold,
                    color = if (boostActive) extra.gold else extra.gem
                )
            }

            // Hearts
            Row(
                verticalAlignment = Alignment.CenterVertically,
                modifier = Modifier
                    .clip(RoundedCornerShape(10.dp))
                    .clickable(onClick = onHeartsClick)
                    .padding(horizontal = 6.dp, vertical = 4.dp)
                    .testTag("hearts_hud_button")
            ) {
                Icon(
                    imageVector = Icons.Default.Favorite,
                    contentDescription = "قلب‌ها",
                    tint = extra.heart,
                    modifier = Modifier.size(23.dp)
                )
                Spacer(Modifier.width(4.dp))
                Text(
                    text = "${profile.hearts}",
                    style = MaterialTheme.typography.titleSmall,
                    fontWeight = FontWeight.ExtraBold,
                    color = extra.heart
                )
            }
        }
        HorizontalDivider(thickness = 2.dp, color = extra.cardBorder)
    }
}

/**
 * Authentic Duolingo bold color-coded Unit Banner with 3D bottom lip and dedicated Guidebook icon button.
 */
@Composable
fun UnitSectionBanner(
    unitLabelFa: String,
    titleFa: String,
    subtitleFa: String,
    bannerColor: Color,
    bannerShadow: Color,
    onGuideClick: () -> Unit,
    guideTag: String,
    modifier: Modifier = Modifier
) {
    val lip = 4.dp
    Box(
        modifier = modifier
            .fillMaxWidth()
            .padding(horizontal = 16.dp)
    ) {
        // 3D bottom shadow lip
        Box(
            modifier = Modifier
                .matchParentSize()
                .padding(top = lip)
                .clip(RoundedCornerShape(18.dp))
                .background(bannerShadow)
        )
        // Main colored banner body
        Row(
            modifier = Modifier
                .fillMaxWidth()
                .padding(bottom = lip)
                .clip(RoundedCornerShape(18.dp))
                .background(bannerColor)
                .padding(horizontal = 16.dp, vertical = 14.dp),
            verticalAlignment = Alignment.CenterVertically
        ) {
            Column(modifier = Modifier.weight(1f)) {
                Text(
                    text = unitLabelFa,
                    style = MaterialTheme.typography.labelMedium,
                    fontWeight = FontWeight.Bold,
                    color = Color.White.copy(alpha = 0.85f)
                )
                Spacer(Modifier.height(2.dp))
                Text(
                    text = titleFa,
                    style = MaterialTheme.typography.titleLarge,
                    fontWeight = FontWeight.ExtraBold,
                    color = Color.White
                )
                Text(
                    text = subtitleFa,
                    style = MaterialTheme.typography.bodySmall,
                    color = Color.White.copy(alpha = 0.9f),
                    maxLines = 1,
                    overflow = TextOverflow.Ellipsis
                )
            }
            Spacer(Modifier.width(10.dp))
            // Vertical separator + Duolingo Guidebook square button
            Box(
                modifier = Modifier
                    .width(2.dp)
                    .height(44.dp)
                    .background(Color.Black.copy(alpha = 0.14f))
            )
            Spacer(Modifier.width(10.dp))
            Surface(
                shape = RoundedCornerShape(14.dp),
                color = bannerShadow.copy(alpha = 0.45f),
                border = BorderStroke(2.dp, Color.White.copy(alpha = 0.35f)),
                modifier = Modifier
                    .size(48.dp)
                    .testTag(guideTag)
                    .clickable(onClick = onGuideClick)
            ) {
                Box(contentAlignment = Alignment.Center) {
                    Icon(
                        imageVector = Icons.AutoMirrored.Filled.MenuBook,
                        contentDescription = "دفترچه راهنمای یونیت",
                        tint = Color.White,
                        modifier = Modifier.size(24.dp)
                    )
                }
            }
        }
    }
}

/**
 * Authentic Duolingo 3D circular/oval stepping-stone lesson node:
 * - 4-segment outer progress ring (0/4..4/4)
 * - Floating bouncing "شروع" speech bubble tooltip with downward arrow above active node
 * - Squishy 7dp bottom 3D cylinder lip + glossy specular crescent
 * - Smoothly transforms from Vibrant Green to Shimmering Legendary Gold at 4/4!
 */
@Composable
fun LessonPathNode(
    titleFa: String,
    iconType: LessonIconType,
    completions: Int,
    unlocked: Boolean,
    isCurrentNext: Boolean,
    unitAccentColor: Color = MaterialTheme.colorScheme.primary,
    unitAccentShadow: Color = LocalPolandColors.current.primaryShadow,
    onClick: () -> Unit,
    modifier: Modifier = Modifier,
    nodeTag: String = "lesson_node"
) {
    val extra = LocalPolandColors.current
    val haptic = LocalHapticFeedback.current
    val interactionSource = remember { MutableInteractionSource() }
    val isPressed by interactionSource.collectIsPressedAsState()
    val isGolden = completions >= 4

    val shouldBob = isCurrentNext && unlocked
    val tooltipBob = if (shouldBob) {
        val infinite = rememberInfiniteTransition(label = "node_bob_$nodeTag")
        val anim by infinite.animateFloat(
            initialValue = 0f,
            targetValue = -6f,
            animationSpec = infiniteRepeatable(tween(750, easing = FastOutSlowInEasing), RepeatMode.Reverse),
            label = "bob"
        )
        anim
    } else {
        0f
    }

    val shimmerAngle = if (isGolden) {
        val infinite = rememberInfiniteTransition(label = "node_shimmer_$nodeTag")
        val anim by infinite.animateFloat(
            initialValue = 0f,
            targetValue = 360f,
            animationSpec = infiniteRepeatable(tween(3400, easing = LinearEasing), RepeatMode.Restart),
            label = "shimmer"
        )
        anim
    } else {
        0f
    }

    val lipDp = 7.dp
    val pressOffset by animateDpAsState(
        targetValue = if (isPressed && unlocked) 5.dp else 0.dp,
        animationSpec = spring(stiffness = Spring.StiffnessHigh),
        label = "node_press"
    )

    val faceColor = when {
        !unlocked -> if (extra.isDark) Color(0xFF2B3E47) else Color(0xFFE5E5E5)
        isGolden -> extra.gold
        else -> unitAccentColor
    }
    val lipColor = when {
        !unlocked -> if (extra.isDark) Color(0xFF1F2E35) else Color(0xFFB7B7B7)
        isGolden -> extra.goldShadow
        else -> unitAccentShadow
    }
    val iconColor = when {
        !unlocked -> if (extra.isDark) Color(0xFF566B75) else Color(0xFFAFAFAF)
        isGolden -> Color(0xFF5A3700)
        else -> Color.White
    }
    val ringActiveColor = if (isGolden) extra.gold else unitAccentColor
    val ringTrackColor = extra.cardBorder

    Column(
        horizontalAlignment = Alignment.CenterHorizontally,
        modifier = modifier
    ) {
        // Duolingo's iconic bouncing "شروع" floating speech bubble tooltip!
        if (isCurrentNext && unlocked) {
            Column(
                horizontalAlignment = Alignment.CenterHorizontally,
                modifier = Modifier.offset(y = tooltipBob.dp)
            ) {
                Surface(
                    shape = RoundedCornerShape(14.dp),
                    color = MaterialTheme.colorScheme.surface,
                    border = BorderStroke(2.dp, extra.cardBorder),
                    shadowElevation = 3.dp
                ) {
                    Text(
                        text = when (completions) {
                            0 -> "معرفی"
                            1 -> "تمرین"
                            2 -> "تثبیت"
                            3 -> "چالش استادی! 🔥"
                            else -> "مرور"
                        },
                        style = MaterialTheme.typography.labelLarge,
                        fontWeight = FontWeight.ExtraBold,
                        color = if (isGolden) extra.goldShadow else unitAccentColor,
                        modifier = Modifier.padding(horizontal = 14.dp, vertical = 6.dp)
                    )
                }
                // Downward speech-bubble triangle pointer
                Canvas(modifier = Modifier.size(14.dp, 8.dp)) {
                    val tri = Path().apply {
                        moveTo(0f, 0f)
                        lineTo(size.width, 0f)
                        lineTo(size.width / 2f, size.height)
                        close()
                    }
                    drawPath(tri, color = extra.cardBorder)
                }
            }
            Spacer(Modifier.height(4.dp))
        }

        Box(
            modifier = Modifier
                .size(100.dp)
                .testTag(nodeTag)
                .clickable(
                    enabled = unlocked,
                    interactionSource = interactionSource,
                    indication = null
                ) {
                    haptic.performHapticFeedback(HapticFeedbackType.TextHandleMove)
                    onClick()
                },
            contentAlignment = Alignment.Center
        ) {
            // 4-segment repetition ring (0/4 -> 4/4 Golden!)
            Canvas(modifier = Modifier.fillMaxSize()) {
                val strokeWidth = 8.dp.toPx()
                val pad = strokeWidth / 2f + 2.dp.toPx()
                val arcSize = Size(size.width - pad * 2, size.height - pad * 2)
                val topLeft = Offset(pad, pad)
                val gapDegrees = 14f
                val sweepPerSegment = (360f - gapDegrees * 4) / 4f

                for (seg in 0 until 4) {
                    val startAngle = -90f + seg * (sweepPerSegment + gapDegrees) + gapDegrees / 2f
                    val filled = seg < completions
                    drawArc(
                        color = if (filled) ringActiveColor else ringTrackColor,
                        startAngle = startAngle,
                        sweepAngle = sweepPerSegment,
                        useCenter = false,
                        topLeft = topLeft,
                        size = arcSize,
                        style = Stroke(width = strokeWidth, cap = StrokeCap.Round)
                    )
                }

                // Golden orbiting star glint at 4/4
                if (isGolden) {
                    val rad = shimmerAngle * PI / 180.0
                    val r = size.width / 2f - 4.dp.toPx()
                    val cx = size.width / 2f + (r * cos(rad)).toFloat()
                    val cy = size.height / 2f + (r * sin(rad)).toFloat()
                    drawCircle(
                        color = Color.White,
                        radius = 4.5.dp.toPx(),
                        center = Offset(cx, cy)
                    )
                }
            }

            // 3D squishy stepping-stone disc
            Box(
                modifier = Modifier
                    .width(74.dp)
                    .height(68.dp),
                contentAlignment = Alignment.Center
            ) {
                // Bottom 3D lip
                Box(
                    modifier = Modifier
                        .fillMaxSize()
                        .padding(top = lipDp)
                        .clip(CircleShape)
                        .background(lipColor)
                )
                // Top button face
                Box(
                    modifier = Modifier
                        .fillMaxSize()
                        .padding(bottom = lipDp)
                        .offset(y = pressOffset)
                        .clip(CircleShape)
                        .background(
                            if (isGolden) {
                                Brush.linearGradient(listOf(Color(0xFFFFE57F), extra.gold, Color(0xFFFFB300)))
                            } else {
                                Brush.linearGradient(listOf(faceColor, faceColor))
                            }
                        ),
                    contentAlignment = Alignment.Center
                ) {
                    // Subtle top specular highlight crescent (Duolingo tactile shine)
                    if (unlocked) {
                        Canvas(modifier = Modifier.fillMaxSize()) {
                            drawOval(
                                color = Color.White.copy(alpha = 0.22f),
                                topLeft = Offset(size.width * 0.20f, size.height * 0.08f),
                                size = Size(size.width * 0.60f, size.height * 0.28f)
                            )
                        }
                    }

                    val icon = when {
                        !unlocked -> Icons.Default.Lock
                        isGolden -> Icons.Default.AutoAwesome
                        iconType == LessonIconType.BOOK -> Icons.Default.Book
                        iconType == LessonIconType.CHAT -> Icons.Default.ChatBubble
                        iconType == LessonIconType.HEADPHONES -> Icons.Default.Headphones
                        iconType == LessonIconType.GRAMMAR -> Icons.Default.School
                        iconType == LessonIconType.TROPHY -> Icons.Default.EmojiEvents
                        else -> Icons.Default.Star
                    }
                    Icon(
                        imageVector = icon,
                        contentDescription = titleFa,
                        tint = iconColor,
                        modifier = Modifier.size(31.dp)
                    )
                }
            }
        }

        Spacer(Modifier.height(3.dp))
        Text(
            text = titleFa,
            style = MaterialTheme.typography.titleSmall,
            fontWeight = FontWeight.Bold,
            color = if (unlocked) MaterialTheme.colorScheme.onBackground else MaterialTheme.colorScheme.onSurfaceVariant,
            textAlign = TextAlign.Center
        )
        Text(
            text = if (isGolden) "تسلط کامل ✨ ۴/۴" else "$completions از ۴",
            style = MaterialTheme.typography.labelSmall,
            fontWeight = FontWeight.Bold,
            color = if (isGolden) extra.goldShadow else MaterialTheme.colorScheme.onSurfaceVariant
        )
    }
}

/**
 * Interactive Duolingo Path Treasure Chest node placed mid-unit along the winding trail.
 */
@Composable
fun PathTreasureChestNode(
    unlocked: Boolean,
    claimed: Boolean,
    onClick: () -> Unit,
    modifier: Modifier = Modifier,
    nodeTag: String = "path_chest"
) {
    val extra = LocalPolandColors.current
    val wiggleScale = if (unlocked && !claimed) {
        val infinite = rememberInfiniteTransition(label = "chest_wiggle_$nodeTag")
        val anim by infinite.animateFloat(
            initialValue = 1f,
            targetValue = 1.08f,
            animationSpec = infiniteRepeatable(tween(680, easing = FastOutSlowInEasing), RepeatMode.Reverse),
            label = "chest_scale"
        )
        anim
    } else {
        1f
    }

    val bg = when {
        claimed -> MaterialTheme.colorScheme.surfaceVariant
        unlocked -> extra.gold
        else -> if (extra.isDark) Color(0xFF2B3E47) else Color(0xFFE5E5E5)
    }
    val lip = when {
        claimed -> extra.cardBorder
        unlocked -> extra.goldShadow
        else -> if (extra.isDark) Color(0xFF1F2E35) else Color(0xFFB7B7B7)
    }

    Column(
        horizontalAlignment = Alignment.CenterHorizontally,
        modifier = modifier
    ) {
        Box(
            modifier = Modifier
                .size(66.dp)
                .scale(wiggleScale)
                .testTag(nodeTag)
                .clickable(enabled = unlocked && !claimed, onClick = onClick)
        ) {
            Box(
                modifier = Modifier
                    .fillMaxSize()
                    .padding(top = 6.dp)
                    .clip(RoundedCornerShape(18.dp))
                    .background(lip)
            )
            Box(
                modifier = Modifier
                    .fillMaxSize()
                    .padding(bottom = 6.dp)
                    .clip(RoundedCornerShape(18.dp))
                    .background(bg),
                contentAlignment = Alignment.Center
            ) {
                Icon(
                    imageVector = if (claimed) Icons.Default.Check else Icons.Default.CardGiftcard,
                    contentDescription = "صندوقچه الماس مسیر",
                    tint = when {
                        claimed -> MaterialTheme.colorScheme.primary
                        unlocked -> Color(0xFF5A3700)
                        else -> MaterialTheme.colorScheme.onSurfaceVariant
                    },
                    modifier = Modifier.size(30.dp)
                )
            }
        }
        Spacer(Modifier.height(3.dp))
        Text(
            text = when {
                claimed -> "باز شد ✓"
                unlocked -> "جایزه +۲۵ 💎"
                else -> "صندوقچه مسیر"
            },
            style = MaterialTheme.typography.labelSmall,
            fontWeight = FontWeight.Bold,
            color = if (unlocked && !claimed) extra.goldShadow else MaterialTheme.colorScheme.onSurfaceVariant
        )
    }
}

/**
 * Dramatic End-of-Unit Timed Boss Challenge node styled like Duolingo's Unit Trophy Gate.
 */
@Composable
fun TimedBossNode(
    titleFa: String,
    unlocked: Boolean,
    completed: Boolean,
    bestSecondsRemaining: Int,
    onClick: () -> Unit,
    modifier: Modifier = Modifier,
    nodeTag: String = "timed_boss_node"
) {
    val extra = LocalPolandColors.current
    val scale = if (unlocked && !completed) {
        val infinite = rememberInfiniteTransition(label = "boss_pulse_$nodeTag")
        val anim by infinite.animateFloat(
            initialValue = 1f,
            targetValue = 1.035f,
            animationSpec = infiniteRepeatable(tween(820, easing = FastOutSlowInEasing), RepeatMode.Reverse),
            label = "boss_scale"
        )
        anim
    } else {
        1f
    }

    val accent = when {
        !unlocked -> MaterialTheme.colorScheme.outline
        completed -> extra.gold
        else -> extra.timedBoss
    }
    val shadow = when {
        !unlocked -> extra.cardBorderShadow
        completed -> extra.goldShadow
        else -> extra.timedBossShadow
    }

    Box(
        modifier = modifier
            .fillMaxWidth(0.90f)
            .scale(scale)
            .testTag(nodeTag)
            .clickable(enabled = unlocked, onClick = onClick)
    ) {
        // Bottom 3D lip
        Box(
            modifier = Modifier
                .matchParentSize()
                .padding(top = 5.dp)
                .clip(RoundedCornerShape(22.dp))
                .background(shadow)
        )
        Surface(
            modifier = Modifier
                .fillMaxWidth()
                .padding(bottom = 5.dp),
            shape = RoundedCornerShape(22.dp),
            color = MaterialTheme.colorScheme.surface,
            border = BorderStroke(2.dp, accent)
        ) {
            Row(
                modifier = Modifier.padding(horizontal = 14.dp, vertical = 12.dp),
                verticalAlignment = Alignment.CenterVertically
            ) {
                if (unlocked) {
                    AnimatedPolandPanda(mood = PandaMood.KUNG_FU, size = 64.dp)
                } else {
                    Box(
                        modifier = Modifier
                            .size(56.dp)
                            .clip(CircleShape)
                            .background(MaterialTheme.colorScheme.surfaceVariant),
                        contentAlignment = Alignment.Center
                    ) {
                        Icon(
                            imageVector = Icons.Default.Lock,
                            contentDescription = "قفل",
                            tint = MaterialTheme.colorScheme.onSurfaceVariant,
                            modifier = Modifier.size(26.dp)
                        )
                    }
                }
                Spacer(Modifier.width(12.dp))
                Column(modifier = Modifier.weight(1f)) {
                    Row(verticalAlignment = Alignment.CenterVertically) {
                        Icon(
                            imageVector = if (completed) Icons.Default.EmojiEvents else Icons.Default.Timer,
                            contentDescription = null,
                            tint = accent,
                            modifier = Modifier.size(18.dp)
                        )
                        Spacer(Modifier.width(5.dp))
                        Text(
                            text = titleFa,
                            style = MaterialTheme.typography.titleSmall,
                            fontWeight = FontWeight.ExtraBold,
                            color = MaterialTheme.colorScheme.onSurface
                        )
                    }
                    Spacer(Modifier.height(3.dp))
                    Text(
                        text = when {
                            !unlocked -> "درس‌های این یونیت را کامل کن تا چالش تایمی باز شود"
                            completed -> "برنده شدی! بهترین رکورد: $bestSecondsRemaining ثانیه باقی‌مانده 🏆"
                            else -> "درس تایمی پایان یونیت! قبل از اتمام وقت تمامش کن ⏱️"
                        },
                        style = MaterialTheme.typography.bodySmall,
                        color = MaterialTheme.colorScheme.onSurfaceVariant
                    )
                }
            }
        }
    }
}

/**
 * Full-screen Golden Transformation Celebration when a green lesson completes 4/4!
 */
@Composable
fun GoldenCelebrationOverlay(
    lessonTitle: String,
    onDismiss: () -> Unit
) {
    BackHandler(onBack = onDismiss)

    val extra = LocalPolandColors.current
    val infinite = rememberInfiniteTransition(label = "gold_celebration")
    val spin by infinite.animateFloat(
        initialValue = 0f,
        targetValue = 360f,
        animationSpec = infiniteRepeatable(tween(6000, easing = LinearEasing), RepeatMode.Restart),
        label = "rays"
    )

    Box(
        modifier = Modifier
            .fillMaxSize()
            .background(Color.Black.copy(alpha = 0.78f))
            .clickable(onClick = onDismiss),
        contentAlignment = Alignment.Center
    ) {
        Canvas(modifier = Modifier.fillMaxSize()) {
            val center = Offset(size.width / 2f, size.height * 0.42f)
            val rayCount = 14
            for (i in 0 until rayCount) {
                val angle = (spin + i * (360f / rayCount)) * PI / 180.0
                val endX = center.x + (size.width * 0.65f * cos(angle)).toFloat()
                val endY = center.y + (size.width * 0.65f * sin(angle)).toFloat()
                drawLine(
                    color = Color(0xFFFFD54F).copy(alpha = 0.25f),
                    start = center,
                    end = Offset(endX, endY),
                    strokeWidth = 10.dp.toPx(),
                    cap = StrokeCap.Round
                )
            }
            for (p in 0 until 24) {
                val a = (spin * 1.4f + p * 15f) * PI / 180.0
                val radius = (95 + (p % 4) * 38).dp.toPx()
                val px = center.x + (radius * cos(a)).toFloat()
                val py = center.y + (radius * sin(a)).toFloat()
                drawCircle(
                    color = if (p % 2 == 0) Color(0xFFFFE57F) else Color(0xFFFFC800),
                    radius = (3 + (p % 3) * 2).dp.toPx(),
                    center = Offset(px, py)
                )
            }
        }

        Surface(
            modifier = Modifier
                .fillMaxWidth(0.88f)
                .clickable(
                    interactionSource = remember { MutableInteractionSource() },
                    indication = null
                ) {},
            shape = RoundedCornerShape(28.dp),
            color = MaterialTheme.colorScheme.surface,
            border = BorderStroke(3.dp, extra.gold)
        ) {
            Column(
                modifier = Modifier.padding(24.dp),
                horizontalAlignment = Alignment.CenterHorizontally
            ) {
                AnimatedPolandPanda(
                    mood = PandaMood.HAPPY_JUMP,
                    size = 148.dp
                )
                Spacer(Modifier.height(12.dp))
                Text(
                    text = "تبریک! به این درس کاملاً مسلط شدی 🌟",
                    style = MaterialTheme.typography.headlineSmall,
                    color = extra.goldShadow,
                    fontWeight = FontWeight.ExtraBold,
                    textAlign = TextAlign.Center
                )
                Spacer(Modifier.height(8.dp))
                Text(
                    text = "فوق‌العاده بود! هر ۴ مرحله معرفی، تمرین، تثبیت و چالش «$lessonTitle» را با استادی پشت سر گذاشتی و ۴۵ الماس جایزه گرفتی! یک قدم واقعی به استادی زبان نزدیک‌تر شدی 🚀",
                    style = MaterialTheme.typography.bodyMedium,
                    color = MaterialTheme.colorScheme.onSurfaceVariant,
                    textAlign = TextAlign.Center
                )
                Spacer(Modifier.height(20.dp))
                TactileButton(
                    text = "بزن بریم درس بعدی! 🚀",
                    onClick = onDismiss,
                    containerColor = extra.gold,
                    shadowColor = extra.goldShadow,
                    contentColor = Color(0xFF422800),
                    modifier = Modifier.fillMaxWidth(),
                    testTagName = "golden_celebration_dismiss"
                )
            }
        }
    }
}
