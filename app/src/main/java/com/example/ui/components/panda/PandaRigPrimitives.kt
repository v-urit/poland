package com.example.ui.components.panda

import androidx.compose.ui.geometry.CornerRadius
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.geometry.Rect
import androidx.compose.ui.geometry.Size
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.Path
import androidx.compose.ui.graphics.PathEffect
import androidx.compose.ui.graphics.StrokeCap
import androidx.compose.ui.graphics.StrokeJoin
import androidx.compose.ui.graphics.drawscope.DrawScope
import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.compose.ui.graphics.drawscope.rotate
import androidx.compose.ui.graphics.drawscope.withTransform
import kotlin.math.PI
import kotlin.math.cos
import kotlin.math.sin

/**
 * Shared storybook palette and rigged anatomical primitives for Poland Panda.
 * Carefully proportioned with chubby mochi cheeks, warm espresso ink outlines,
 * and soft cel-shading so every limb, ear, eyelid, cheek, and prop animates independently.
 */
internal object PandaPalette {
    val Ink = Color(0xFF2B231E)
    val FurLight = Color(0xFFFDFBF6)
    val FurCream = Color(0xFFF6F1E5)
    val FurShade = Color(0xFFE7DFCE)
    val DarkFur = Color(0xFF39302B)
    val DarkFurDeep = Color(0xFF28211D)
    val DarkFurHi = Color(0xFF52463F)
    val PawPad = Color(0xFF8C7365)
    val Blush = Color(0xFFF49D9C)
    val Tongue = Color(0xFFFF7B8A)

    // Khaki bucket hat (Peeking & Grumpy)
    val HatMain = Color(0xFFD8C48B)
    val HatHighlight = Color(0xFFEBDCA9)
    val HatUnder = Color(0xFFB59E62)
    val HatStitch = Color(0xFF8C7743)

    // Brown Hoodie (Cool Sunglasses)
    val HoodieMain = Color(0xFF936D4B)
    val HoodieDark = Color(0xFF705034)
    val HoodieLight = Color(0xFFB08965)
    val GlassesLens = Color(0xFF1A1818)

    // Kung-Fu Gi & Props
    val GiMain = Color(0xFFC9A678)
    val GiShadow = Color(0xFFA68255)
    val BeltBlack = Color(0xFF2C2623)
    val HeadbandWhite = Color(0xFFFAF7F0)
    val StoneMain = Color(0xFFA59C90)
    val StoneShadow = Color(0xFF857B70)

    // Bamboo
    val BambooMain = Color(0xFF6BA644)
    val BambooLight = Color(0xFF88C45E)
    val BambooDark = Color(0xFF47752A)
    val BambooInside = Color(0xFFAEDB7E)

    // Gaming Pillow & Console
    val PillowMain = Color(0xFFFAF6EE)
    val PillowShade = Color(0xFFE2DACE)
    val ConsoleBody = Color(0xFFD9C7A7)
    val ConsoleDark = Color(0xFFB5A180)
    val ConsoleGlow = Color(0xFF7CE8FF)

    // Wood Desk (Peeking)
    val WoodTop = Color(0xFFB48C63)
    val WoodGrain = Color(0xFF8D6843)
    val WoodHighlight = Color(0xFFC9A279)

    // FX
    val GoldStar = Color(0xFFFFC800)
    val PinkHeart = Color(0xFFFF6B8B)
    val SteamTint = Color(0xFFE9E2D4)
}

internal enum class EyeExpression {
    NORMAL,
    HAPPY_ARC,
    GRUMPY,
    DETERMINED,
    WIDE_CURIOUS
}

internal enum class MouthStyle {
    TINY_CURIOUS,
    GRUMPY_POUT,
    CHEWING_MUNCH,
    COOL_SMIRK,
    HAPPY_OPEN
}

internal fun inkStroke(unit: Float, weight: Float = 0.022f): Stroke = Stroke(
    width = (unit * weight).coerceIn(1.8f, 4.4f),
    cap = StrokeCap.Round,
    join = StrokeJoin.Round
)

/**
 * Iconic chubby mochi-cheek head path: gently domed top, plump lower cheeks, soft rounded chin.
 */
internal fun createMochiHeadPath(cx: Float, cy: Float, rx: Float, ry: Float, cheekPuff: Float = 0f): Path {
    val puff = rx * 0.08f * cheekPuff
    return Path().apply {
        moveTo(cx, cy - ry * 0.94f)
        // Top-right crown to wide chubby right cheek
        cubicTo(
            cx + rx * 0.62f, cy - ry * 0.94f,
            cx + rx * 0.98f + puff * 0.4f, cy - ry * 0.34f,
            cx + rx * 1.05f + puff, cy + ry * 0.24f
        )
        // Right cheek rounding smoothly into soft chin
        cubicTo(
            cx + rx * 1.08f + puff, cy + ry * 0.78f,
            cx + rx * 0.56f, cy + ry * 0.97f,
            cx, cy + ry * 0.96f
        )
        // Left chin to plump left cheek
        cubicTo(
            cx - rx * 0.56f, cy + ry * 0.97f,
            cx - rx * 1.08f - puff, cy + ry * 0.78f,
            cx - rx * 1.05f - puff, cy + ry * 0.24f
        )
        // Left cheek back up to soft crown
        cubicTo(
            cx - rx * 0.98f - puff * 0.4f, cy - ry * 0.34f,
            cx - rx * 0.62f, cy - ry * 0.94f,
            cx, cy - ry * 0.94f
        )
        close()
    }
}

/**
 * Draws one articulated round fuzzy panda ear with subtle highlight and ink outline.
 */
internal fun DrawScope.drawPandaEar(
    center: Offset,
    radiusX: Float,
    radiusY: Float,
    angleDeg: Float,
    unit: Float
) {
    rotate(degrees = angleDeg, pivot = center) {
        drawOval(
            color = PandaPalette.DarkFur,
            topLeft = Offset(center.x - radiusX, center.y - radiusY),
            size = Size(radiusX * 2f, radiusY * 2f)
        )
        // Soft fur rim highlight
        drawOval(
            color = PandaPalette.DarkFurHi.copy(alpha = 0.55f),
            topLeft = Offset(center.x - radiusX * 0.62f, center.y - radiusY * 0.70f),
            size = Size(radiusX * 1.05f, radiusY * 0.78f)
        )
        drawOval(
            color = PandaPalette.Ink,
            topLeft = Offset(center.x - radiusX, center.y - radiusY),
            size = Size(radiusX * 2f, radiusY * 2f),
            style = inkStroke(unit)
        )
    }
}

/**
 * Draws the chubby mochi head base with soft lower shadow and warm storybook outline.
 */
internal fun DrawScope.drawMochiHeadBase(
    cx: Float,
    cy: Float,
    rx: Float,
    ry: Float,
    unit: Float,
    cheekPuff: Float = 0f
) {
    val headPath = createMochiHeadPath(cx, cy, rx, ry, cheekPuff)
    drawPath(
        path = headPath,
        brush = Brush.verticalGradient(
            colors = listOf(PandaPalette.FurLight, PandaPalette.FurCream),
            startY = cy - ry,
            endY = cy + ry
        )
    )
    // Gentle bottom chin shadow arc for soft 2D volume
    val shadePath = Path().apply {
        moveTo(cx - rx * 0.88f, cy + ry * 0.52f)
        cubicTo(
            cx - rx * 0.45f, cy + ry * 0.88f,
            cx + rx * 0.45f, cy + ry * 0.88f,
            cx + rx * 0.88f, cy + ry * 0.52f
        )
        cubicTo(
            cx + rx * 0.55f, cy + ry * 0.99f,
            cx - rx * 0.55f, cy + ry * 0.99f,
            cx - rx * 0.88f, cy + ry * 0.52f
        )
        close()
    }
    drawPath(shadePath, color = PandaPalette.FurShade.copy(alpha = 0.55f))
    drawPath(headPath, color = PandaPalette.Ink, style = inkStroke(unit))
}

/**
 * Draws rosy peach-pink cheek blush ovals on both cheeks.
 */
internal fun DrawScope.drawCheekBlush(
    cx: Float,
    cy: Float,
    rx: Float,
    ry: Float,
    alpha: Float = 0.55f,
    offsetXFrac: Float = 0.62f,
    offsetYFrac: Float = 0.30f
) {
    val bx = rx * offsetXFrac
    val by = cy + ry * offsetYFrac
    val brx = rx * 0.22f
    val bry = ry * 0.14f
    for (dir in listOf(-1f, 1f)) {
        drawOval(
            brush = Brush.radialGradient(
                colors = listOf(PandaPalette.Blush.copy(alpha = alpha), Color.Transparent),
                center = Offset(cx + dir * bx, by),
                radius = brx * 1.25f
            ),
            topLeft = Offset(cx + dir * bx - brx * 1.2f, by - bry * 1.3f),
            size = Size(brx * 2.4f, bry * 2.6f)
        )
    }
}

/**
 * Draws tilted panda eye patches + live animated pupils + eyelids (blinking) + expressive brows!
 */
internal fun DrawScope.drawPandaEyes(
    cx: Float,
    cy: Float,
    rx: Float,
    ry: Float,
    unit: Float,
    expression: EyeExpression = EyeExpression.NORMAL,
    blinkAmount: Float = 0f,
    lookX: Float = 0f,
    lookY: Float = 0f,
    patchOffsetXFrac: Float = 0.41f,
    patchOffsetYFrac: Float = 0.06f,
    scale: Float = 1f
) {
    val patchW = rx * 0.44f * scale
    val patchH = ry * 0.48f * scale

    for (dir in listOf(-1f, 1f)) {
        val px = cx + dir * rx * patchOffsetXFrac
        val py = cy + ry * patchOffsetYFrac
        val patchTilt = dir * -22f

        // 1. Dark tilted oval eye patch
        rotate(degrees = patchTilt, pivot = Offset(px, py)) {
            drawOval(
                color = PandaPalette.DarkFur,
                topLeft = Offset(px - patchW * 0.54f, py - patchH * 0.52f),
                size = Size(patchW * 1.08f, patchH * 1.04f)
            )
            // Subtle darker edge
            drawOval(
                color = PandaPalette.Ink.copy(alpha = 0.55f),
                topLeft = Offset(px - patchW * 0.54f, py - patchH * 0.52f),
                size = Size(patchW * 1.08f, patchH * 1.04f),
                style = inkStroke(unit, 0.011f)
            )
        }

        // 2. Eye center (slightly inward inside the patch — true cute panda anatomy!)
        val ex = px - dir * patchW * 0.08f + lookX * patchW * 0.16f
        val ey = py - patchH * 0.02f + lookY * patchH * 0.12f
        val eyeR = (patchW * if (expression == EyeExpression.WIDE_CURIOUS) 0.27f else 0.23f)

        val isClosed = blinkAmount > 0.72f || expression == EyeExpression.HAPPY_ARC

        if (isClosed) {
            // Happy squinting arc ^ or soft blink line
            val arcPath = Path().apply {
                if (expression == EyeExpression.HAPPY_ARC) {
                    moveTo(ex - eyeR * 1.2f, ey + eyeR * 0.25f)
                    quadraticTo(ex, ey - eyeR * 1.15f, ex + eyeR * 1.2f, ey + eyeR * 0.25f)
                } else {
                    moveTo(ex - eyeR * 1.1f, ey + eyeR * 0.1f)
                    quadraticTo(ex, ey + eyeR * 0.55f, ex + eyeR * 1.1f, ey + eyeR * 0.1f)
                }
            }
            drawPath(
                path = arcPath,
                color = PandaPalette.FurLight,
                style = Stroke(
                    width = (unit * 0.018f).coerceAtLeast(1.8f),
                    cap = StrokeCap.Round
                )
            )
        } else {
            // Open shiny soulful black eye with vertical squeeze during partial blink
            val openY = (1f - blinkAmount * 0.85f).coerceIn(0.15f, 1f)
            withTransform({
                scale(scaleX = 1f, scaleY = openY, pivot = Offset(ex, ey))
            }) {
                // Deep glossy black iris
                drawCircle(color = Color(0xFF14100E), radius = eyeR, center = Offset(ex, ey))
                // Crisp primary white catchlight (top-left)
                drawCircle(
                    color = Color.White,
                    radius = eyeR * 0.42f,
                    center = Offset(ex - eyeR * 0.28f, ey - eyeR * 0.28f)
                )
                // Tiny secondary catchlight (bottom-right) for soulful sparkle
                drawCircle(
                    color = Color.White.copy(alpha = 0.75f),
                    radius = eyeR * 0.17f,
                    center = Offset(ex + eyeR * 0.30f, ey + eyeR * 0.32f)
                )
            }
        }

        // 3. Expressive Furrowed Brows (for Grumpy NO_HAPPY and Kung-Fu DETERMINED!)
        if (expression == EyeExpression.GRUMPY || expression == EyeExpression.DETERMINED) {
            // Fur-colored eyelid cut neatly inside the eye-patch bounds (never pokes outside head!)
            val cutPath = Path().apply {
                val outerX = px + dir * patchW * 0.52f
                val innerX = px - dir * patchW * 0.52f
                val outerY = py - patchH * 0.56f
                val innerY = py - patchH * (if (expression == EyeExpression.GRUMPY) 0.08f else 0.17f)
                moveTo(outerX, outerY - patchH * 0.24f)
                lineTo(innerX, outerY - patchH * 0.24f)
                lineTo(innerX, innerY)
                lineTo(outerX, outerY)
                close()
            }
            drawPath(
                path = cutPath,
                brush = Brush.verticalGradient(
                    colors = listOf(PandaPalette.FurLight, PandaPalette.FurCream),
                    startY = cy - ry,
                    endY = cy + ry
                )
            )
            // Bold angled ink eyebrow stroke right along the cut!
            val browStart = Offset(px + dir * patchW * 0.44f, py - patchH * 0.52f)
            val browEnd = Offset(px - dir * patchW * 0.46f, py - patchH * (if (expression == EyeExpression.GRUMPY) 0.08f else 0.17f))
            drawLine(
                color = PandaPalette.Ink,
                start = browStart,
                end = browEnd,
                strokeWidth = (unit * 0.025f).coerceIn(2.0f, 4.8f),
                cap = StrokeCap.Round
            )
        }
    }
}

/**
 * Draws the cute glossy tiny oval panda nose + animated mouth & chewing cheek puffs.
 */
internal fun DrawScope.drawPandaSnout(
    cx: Float,
    cy: Float,
    rx: Float,
    ry: Float,
    unit: Float,
    mouthStyle: MouthStyle = MouthStyle.TINY_CURIOUS,
    chewPhase: Float = 0f,
    yFrac: Float = 0.24f
) {
    val ny = cy + ry * yFrac
    val noseW = rx * 0.18f
    val noseH = ry * 0.115f

    // Cute rounded inverted-triangle/oval nose
    drawOval(
        color = PandaPalette.DarkFurDeep,
        topLeft = Offset(cx - noseW * 0.5f, ny - noseH * 0.5f),
        size = Size(noseW, noseH)
    )
    drawOval(
        color = Color.White.copy(alpha = 0.55f),
        topLeft = Offset(cx - noseW * 0.24f, ny - noseH * 0.34f),
        size = Size(noseW * 0.34f, noseH * 0.26f)
    )

    val stroke = inkStroke(unit, 0.017f)
    val my = ny + noseH * 0.55f

    when (mouthStyle) {
        MouthStyle.TINY_CURIOUS -> {
            // Classic delicate ㅅ panda mouth (like Image 6!)
            drawLine(PandaPalette.Ink, Offset(cx, ny + noseH * 0.42f), Offset(cx, my + ry * 0.05f), stroke.width, StrokeCap.Round)
            drawLine(PandaPalette.Ink, Offset(cx, my + ry * 0.04f), Offset(cx - rx * 0.08f, my + ry * 0.11f), stroke.width, StrokeCap.Round)
            drawLine(PandaPalette.Ink, Offset(cx, my + ry * 0.04f), Offset(cx + rx * 0.08f, my + ry * 0.11f), stroke.width, StrokeCap.Round)
        }
        MouthStyle.GRUMPY_POUT -> {
            // Tiny stubby frown ^ (like Image 2!)
            val frown = Path().apply {
                moveTo(cx - rx * 0.09f, my + ry * 0.13f)
                quadraticTo(cx, my + ry * 0.01f, cx + rx * 0.09f, my + ry * 0.13f)
            }
            drawLine(PandaPalette.Ink, Offset(cx, ny + noseH * 0.40f), Offset(cx, my + ry * 0.05f), stroke.width, StrokeCap.Round)
            drawPath(frown, color = PandaPalette.Ink, style = stroke)
        }
        MouthStyle.COOL_SMIRK -> {
            // Confident tiny tilted mouth (like Image 4!)
            val path = Path().apply {
                moveTo(cx - rx * 0.08f, my + ry * 0.12f)
                lineTo(cx, my + ry * 0.03f)
                lineTo(cx + rx * 0.09f, my + ry * 0.11f)
            }
            drawPath(path, color = PandaPalette.Ink, style = stroke)
        }
        MouthStyle.CHEWING_MUNCH -> {
            // Adorable puffing munching cheeks ( ) around animated ω mouth (like Image 5!)
            val munchOpen = sin(chewPhase * PI).toFloat().coerceAtLeast(0f)
            val wPath = Path().apply {
                moveTo(cx - rx * 0.13f, my + ry * 0.06f)
                quadraticTo(cx - rx * 0.06f, my + ry * (0.14f + munchOpen * 0.05f), cx, my + ry * 0.03f)
                quadraticTo(cx + rx * 0.06f, my + ry * (0.14f + munchOpen * 0.05f), cx + rx * 0.13f, my + ry * 0.06f)
            }
            if (munchOpen > 0.35f) {
                drawOval(
                    color = PandaPalette.Tongue.copy(alpha = 0.85f),
                    topLeft = Offset(cx - rx * 0.065f, my + ry * 0.05f),
                    size = Size(rx * 0.13f, ry * (0.09f * munchOpen))
                )
            }
            drawPath(wPath, color = PandaPalette.Ink, style = stroke)
            // Little curved cheek-puff parentheses (   ) popping outward on chew!
            val puffOut = rx * (0.20f + munchOpen * 0.05f)
            val puffStroke = inkStroke(unit, 0.013f)
            val leftPuff = Path().apply {
                moveTo(cx - puffOut, my - ry * 0.03f)
                quadraticTo(cx - puffOut - rx * 0.06f, my + ry * 0.07f, cx - puffOut + rx * 0.02f, my + ry * 0.15f)
            }
            val rightPuff = Path().apply {
                moveTo(cx + puffOut, my - ry * 0.03f)
                quadraticTo(cx + puffOut + rx * 0.06f, my + ry * 0.07f, cx + puffOut - rx * 0.02f, my + ry * 0.15f)
            }
            drawPath(leftPuff, color = PandaPalette.Ink.copy(alpha = 0.78f), style = puffStroke)
            drawPath(rightPuff, color = PandaPalette.Ink.copy(alpha = 0.78f), style = puffStroke)
        }
        MouthStyle.HAPPY_OPEN -> {
            // Joyful D-shaped open laugh with rosy tongue!
            val mouthPath = Path().apply {
                moveTo(cx - rx * 0.16f, my + ry * 0.04f)
                quadraticTo(cx, my + ry * 0.08f, cx + rx * 0.16f, my + ry * 0.04f)
                cubicTo(
                    cx + rx * 0.16f, my + ry * 0.28f,
                    cx - rx * 0.16f, my + ry * 0.28f,
                    cx - rx * 0.16f, my + ry * 0.04f
                )
                close()
            }
            drawPath(mouthPath, color = Color(0xFF5D2A2C))
            drawOval(
                color = PandaPalette.Tongue,
                topLeft = Offset(cx - rx * 0.09f, my + ry * 0.13f),
                size = Size(rx * 0.18f, ry * 0.11f)
            )
            drawPath(mouthPath, color = PandaPalette.Ink, style = stroke)
        }
    }
}

/**
 * Draws the signature Khaki Stitched Explorer Bucket Hat (matching Image 2 & Image 6!)
 * Drawn AFTER the ears (or with ears poking cleanly from the side curves).
 */
internal fun DrawScope.drawKhakiBucketHat(
    cx: Float,
    topY: Float,
    rx: Float,
    ry: Float,
    unit: Float,
    tiltDeg: Float = -6f
) {
    rotate(degrees = tiltDeg, pivot = Offset(cx, topY + ry * 0.35f)) {
        val stroke = inkStroke(unit)
        val thinStroke = Stroke(
            width = (unit * 0.011f).coerceIn(1f, 2.2f),
            cap = StrokeCap.Round,
            pathEffect = PathEffect.dashPathEffect(floatArrayOf(unit * 0.025f, unit * 0.02f))
        )

        // 1. Underside shadow brim peeking beneath front curve
        val underBrim = Path().apply {
            moveTo(cx - rx * 1.24f, topY + ry * 0.62f)
            quadraticTo(cx, topY + ry * 0.12f, cx + rx * 1.24f, topY + ry * 0.62f)
            quadraticTo(cx, topY + ry * 0.44f, cx - rx * 1.24f, topY + ry * 0.62f)
            close()
        }
        drawPath(underBrim, color = PandaPalette.HatUnder)

        // 2. Main dome + flaring floppy brim silhouette
        val hatPath = Path().apply {
            moveTo(cx - rx * 1.26f, topY + ry * 0.60f)
            // Left brim flaring smoothly up into dome
            cubicTo(
                cx - rx * 1.12f, topY + ry * 0.25f,
                cx - rx * 0.92f, topY - ry * 0.05f,
                cx - rx * 0.72f, topY - ry * 0.36f
            )
            // Rounded top dome
            cubicTo(
                cx - rx * 0.36f, topY - ry * 0.68f,
                cx + rx * 0.36f, topY - ry * 0.68f,
                cx + rx * 0.72f, topY - ry * 0.36f
            )
            // Right dome flaring out to brim
            cubicTo(
                cx + rx * 0.92f, topY - ry * 0.05f,
                cx + rx * 1.12f, topY + ry * 0.25f,
                cx + rx * 1.26f, topY + ry * 0.60f
            )
            // Front curving rim edge
            quadraticTo(cx, topY + ry * 0.14f, cx - rx * 1.26f, topY + ry * 0.60f)
            close()
        }
        drawPath(
            path = hatPath,
            brush = Brush.verticalGradient(
                colors = listOf(PandaPalette.HatHighlight, PandaPalette.HatMain, PandaPalette.HatUnder.copy(alpha = 0.85f)),
                startY = topY - ry * 0.65f,
                endY = topY + ry * 0.62f
            )
        )

        // Hat crown band seam line
        val bandPath = Path().apply {
            moveTo(cx - rx * 0.86f, topY + ry * 0.08f)
            quadraticTo(cx, topY - ry * 0.22f, cx + rx * 0.86f, topY + ry * 0.08f)
        }
        drawPath(bandPath, color = PandaPalette.Ink.copy(alpha = 0.55f), style = inkStroke(unit, 0.012f))

        // Vertical crown panel stitch (like Image 6!)
        val crownStitch = Path().apply {
            moveTo(cx - rx * 0.14f, topY - ry * 0.56f)
            quadraticTo(cx - rx * 0.05f, topY - ry * 0.26f, cx - rx * 0.08f, topY - ry * 0.08f)
        }
        drawPath(crownStitch, color = PandaPalette.HatStitch.copy(alpha = 0.65f), style = thinStroke)

        // Brim curved stitch line
        val brimStitch = Path().apply {
            moveTo(cx - rx * 1.06f, topY + ry * 0.36f)
            quadraticTo(cx, topY - ry * 0.02f, cx + rx * 1.06f, topY + ry * 0.36f)
        }
        drawPath(brimStitch, color = PandaPalette.HatStitch.copy(alpha = 0.6f), style = thinStroke)

        // Crisp ink outline around whole hat
        drawPath(hatPath, color = PandaPalette.Ink, style = stroke)
    }
}

/**
 * Draws a cute chubby rounded dark paw with optional lighter paw pads or toe creases.
 */
internal fun DrawScope.drawChubbyPaw(
    center: Offset,
    rx: Float,
    ry: Float,
    angleDeg: Float,
    unit: Float,
    showPads: Boolean = false,
    showToeLines: Boolean = false
) {
    rotate(degrees = angleDeg, pivot = center) {
        drawOval(
            color = PandaPalette.DarkFur,
            topLeft = Offset(center.x - rx, center.y - ry),
            size = Size(rx * 2f, ry * 2f)
        )
        drawOval(
            color = PandaPalette.DarkFurHi.copy(alpha = 0.42f),
            topLeft = Offset(center.x - rx * 0.62f, center.y - ry * 0.68f),
            size = Size(rx * 1.0f, ry * 0.72f)
        )
        if (showPads) {
            drawOval(
                color = PandaPalette.PawPad,
                topLeft = Offset(center.x - rx * 0.36f, center.y - ry * 0.06f),
                size = Size(rx * 0.72f, ry * 0.56f)
            )
            for (i in -1..1) {
                drawCircle(
                    color = PandaPalette.PawPad,
                    radius = rx * 0.16f,
                    center = Offset(center.x + i * rx * 0.34f, center.y - ry * 0.38f + (if (i == 0) -ry * 0.08f else 0f))
                )
            }
        }
        if (showToeLines) {
            val toeStroke = inkStroke(unit, 0.013f)
            for (i in listOf(-0.28f, 0.0f, 0.28f)) {
                drawLine(
                    color = PandaPalette.Ink,
                    start = Offset(center.x + rx * i, center.y - ry * 0.92f),
                    end = Offset(center.x + rx * i * 0.85f, center.y - ry * 0.35f),
                    strokeWidth = toeStroke.width,
                    cap = StrokeCap.Round
                )
            }
        }
        drawOval(
            color = PandaPalette.Ink,
            topLeft = Offset(center.x - rx, center.y - ry),
            size = Size(rx * 2f, ry * 2f),
            style = inkStroke(unit)
        )
    }
}

/**
 * Hand-drawn 4-point storybook sparkle star (matching Image 4!).
 */
internal fun DrawScope.drawStorySparkle(
    center: Offset,
    radius: Float,
    fillColor: Color,
    unit: Float,
    outlined: Boolean = true
) {
    val path = Path().apply {
        moveTo(center.x, center.y - radius)
        quadraticTo(center.x, center.y, center.x + radius * 0.82f, center.y)
        quadraticTo(center.x, center.y, center.x, center.y + radius)
        quadraticTo(center.x, center.y, center.x - radius * 0.82f, center.y)
        quadraticTo(center.x, center.y, center.x, center.y - radius)
        close()
    }
    drawPath(path, color = fillColor)
    if (outlined) {
        drawPath(path, color = PandaPalette.Ink.copy(alpha = 0.78f), style = inkStroke(unit, 0.011f))
    }
}

/**
 * Hand-drawn tiny storybook heart (filled or sketched outline, matching Images 1 & 4!).
 */
internal fun DrawScope.drawStoryHeart(
    center: Offset,
    size: Float,
    color: Color,
    unit: Float,
    outlineOnly: Boolean = false
) {
    val path = Path().apply {
        moveTo(center.x, center.y + size * 0.55f)
        cubicTo(
            center.x - size * 1.15f, center.y - size * 0.08f,
            center.x - size * 0.58f, center.y - size * 0.95f,
            center.x, center.y - size * 0.24f
        )
        cubicTo(
            center.x + size * 0.58f, center.y - size * 0.95f,
            center.x + size * 1.15f, center.y - size * 0.08f,
            center.x, center.y + size * 0.55f
        )
        close()
    }
    if (outlineOnly) {
        drawPath(path, color = color, style = inkStroke(unit, 0.012f))
    } else {
        drawPath(path, color = color)
    }
}

/**
 * Hand-drawn puffy little cloud / flower puff (matching Images 2 & 5!).
 */
internal fun DrawScope.drawStoryPuffCloud(
    center: Offset,
    radius: Float,
    fillColor: Color,
    strokeColor: Color,
    unit: Float
) {
    val stroke = inkStroke(unit, 0.012f)
    val path = Path().apply {
        val lobes = 5
        for (i in 0 until lobes) {
            val a1 = (i * 360f / lobes) * PI / 180.0
            val a2 = ((i + 0.5f) * 360f / lobes) * PI / 180.0
            val a3 = ((i + 1) * 360f / lobes) * PI / 180.0
            val x1 = center.x + (radius * 0.72f * cos(a1)).toFloat()
            val y1 = center.y + (radius * 0.72f * sin(a1)).toFloat()
            val cx = center.x + (radius * 1.22f * cos(a2)).toFloat()
            val cy = center.y + (radius * 1.22f * sin(a2)).toFloat()
            val x3 = center.x + (radius * 0.72f * cos(a3)).toFloat()
            val y3 = center.y + (radius * 0.72f * sin(a3)).toFloat()
            if (i == 0) moveTo(x1, y1)
            quadraticTo(cx, cy, x3, y3)
        }
        close()
    }
    drawPath(path, color = fillColor)
    drawPath(path, color = strokeColor, style = stroke)
}

/**
 * Small segmented bamboo leaf for chewing/kung-fu accents.
 */
internal fun DrawScope.drawBambooLeaf(
    origin: Offset,
    length: Float,
    angleDeg: Float,
    unit: Float,
    alpha: Float = 1f
) {
    rotate(degrees = angleDeg, pivot = origin) {
        val leaf = Path().apply {
            moveTo(origin.x, origin.y)
            quadraticTo(origin.x + length * 0.45f, origin.y - length * 0.42f, origin.x + length, origin.y - length * 0.08f)
            quadraticTo(origin.x + length * 0.55f, origin.y + length * 0.36f, origin.x, origin.y)
            close()
        }
        drawPath(leaf, color = PandaPalette.BambooLight.copy(alpha = alpha))
        drawPath(leaf, color = PandaPalette.Ink.copy(alpha = alpha * 0.85f), style = inkStroke(unit, 0.011f))
    }
}
