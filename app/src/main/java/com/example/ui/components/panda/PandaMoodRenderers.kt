package com.example.ui.components.panda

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
import androidx.compose.ui.graphics.drawscope.clipRect
import androidx.compose.ui.graphics.drawscope.rotate
import androidx.compose.ui.graphics.drawscope.withTransform
import kotlin.math.PI
import kotlin.math.cos
import kotlin.math.sin

internal data class PandaRigState(
    val breathe: Float,    // 0..1 smooth sinusoidal breathing
    val action: Float,     // 0..1 primary mood animation cycle (chew, strike, tap, huff, jump)
    val secondary: Float,  // 0..1 secondary subtle sway / head tilt / look scan
    val blink: Float,      // 0..1 natural eyelid blink spike
    val particle: Float    // 0..1 continuous linear particle/glint cycle
)

/**
 * 1. EATING BAMBOO (Reference: Chubby sitting baby panda munching a green bamboo stalk!)
 */
internal fun DrawScope.drawEatingBambooPanda(rig: PandaRigState) {
    val w = size.width
    val h = size.height
    val u = minOf(w, h)
    val stroke = inkStroke(u)

    val chewWave = sin(rig.action * 2f * PI).toFloat() // -1..1
    val chewUp = (chewWave * 0.5f + 0.5f)              // 0..1
    val breathWave = sin(rig.breathe * 2f * PI).toFloat()
    val breathDy = breathWave * u * 0.005f

    // Ground shadow
    drawOval(
        color = Color.Black.copy(alpha = 0.11f),
        topLeft = Offset(w * 0.16f, h * 0.78f),
        size = Size(w * 0.66f, h * 0.13f)
    )

    // Fluffy little white pom-pom tail (calm gentle breath sway)
    withTransform({
        rotate(breathWave * 3f, pivot = Offset(w * 0.25f, h * 0.74f))
    }) {
        val tx = w * 0.21f
        val ty = h * 0.75f
        val tr = u * 0.055f
        drawCircle(PandaPalette.FurLight, tr, Offset(tx, ty))
        drawCircle(PandaPalette.FurLight, tr * 0.75f, Offset(tx - tr * 0.45f, ty - tr * 0.25f))
        drawCircle(PandaPalette.Ink, tr, Offset(tx, ty), style = stroke)
    }

    // Chubby round mochi sitting body
    val bodyCx = w * 0.44f
    val bodyCy = h * 0.68f + breathDy
    val bodyRx = u * 0.24f
    val bodyRy = u * 0.20f

    drawOval(
        brush = Brush.verticalGradient(
            listOf(PandaPalette.FurLight, PandaPalette.FurCream),
            startY = bodyCy - bodyRy,
            endY = bodyCy + bodyRy
        ),
        topLeft = Offset(bodyCx - bodyRx, bodyCy - bodyRy),
        size = Size(bodyRx * 2f, bodyRy * 2f)
    )
    // Black panda shoulder wrap band
    val shoulderBand = Path().apply {
        moveTo(bodyCx - bodyRx * 0.94f, bodyCy - bodyRy * 0.45f)
        quadraticTo(bodyCx, bodyCy - bodyRy * 0.12f, bodyCx + bodyRx * 0.94f, bodyCy - bodyRy * 0.48f)
        lineTo(bodyCx + bodyRx * 0.85f, bodyCy - bodyRy * 0.88f)
        quadraticTo(bodyCx, bodyCy - bodyRy * 0.64f, bodyCx - bodyRx * 0.85f, bodyCy - bodyRy * 0.88f)
        close()
    }
    drawPath(shoulderBand, color = PandaPalette.DarkFur)
    drawOval(
        color = PandaPalette.Ink,
        topLeft = Offset(bodyCx - bodyRx, bodyCy - bodyRy),
        size = Size(bodyRx * 2f, bodyRy * 2f),
        style = stroke
    )

    // Back-right chubby dark hind foot planted steadily
    drawChubbyPaw(
        center = Offset(w * 0.70f, h * 0.77f),
        rx = u * 0.088f,
        ry = u * 0.10f,
        angleDeg = 18f,
        unit = u
    )

    // Articulated chubby mochi head (calm, cozy chewing motion — no exaggerated bobbing!)
    val headCx = w * 0.49f
    val headCy = h * 0.42f + breathDy + chewUp * u * 0.008f
    val headRx = u * 0.255f
    val headRy = u * 0.215f
    val headTilt = -2.5f + chewWave * 1.4f

    withTransform({
        rotate(degrees = headTilt, pivot = Offset(headCx, headCy + headRy * 0.5f))
    }) {
        // Gentle subtle ear motion while chewing
        drawPandaEar(
            center = Offset(headCx - headRx * 0.78f, headCy - headRy * 0.68f),
            radiusX = u * 0.072f,
            radiusY = u * 0.068f,
            angleDeg = -28f - chewWave * 1.6f,
            unit = u
        )
        drawPandaEar(
            center = Offset(headCx + headRx * 0.66f, headCy - headRy * 0.74f),
            radiusX = u * 0.068f,
            radiusY = u * 0.064f,
            angleDeg = 22f + chewWave * 1.4f,
            unit = u
        )

        // Mochi head with cozy puffing cheeks on every chew
        drawMochiHeadBase(headCx, headCy, headRx, headRy, u, cheekPuff = chewUp * 0.85f)
        drawCheekBlush(headCx + headRx * 0.08f, headCy, headRx, headRy, alpha = 0.62f, offsetXFrac = 0.56f, offsetYFrac = 0.28f)

        // Innocent shiny eyes looking toward the bamboo (occasionally content happy squint)
        val happyMunch = sin(rig.secondary * 2f * PI).toFloat() > 0.76f
        drawPandaEyes(
            cx = headCx + headRx * 0.11f,
            cy = headCy,
            rx = headRx * 0.94f,
            ry = headRy,
            unit = u,
            expression = if (happyMunch) EyeExpression.HAPPY_ARC else EyeExpression.WIDE_CURIOUS,
            blinkAmount = rig.blink,
            lookX = 0.22f,
            lookY = -0.10f,
            patchOffsetXFrac = 0.40f,
            patchOffsetYFrac = 0.04f
        )

        // Animated munching snout chewing its bamboo
        drawPandaSnout(
            cx = headCx + headRx * 0.14f,
            cy = headCy,
            rx = headRx,
            ry = headRy,
            unit = u,
            mouthStyle = MouthStyle.CHEWING_MUNCH,
            chewPhase = rig.action,
            yFrac = 0.24f
        )
    }

    // Thick segmented juicy green Bamboo Stalk held STEADILY while panda munches
    val bamX = w * 0.62f
    val bamTop = h * 0.53f + breathDy * 0.3f
    val bamW = u * 0.135f
    val bamH = u * 0.30f

    withTransform({
        rotate(degrees = 6f, pivot = Offset(bamX, bamTop + bamH * 0.7f))
    }) {
        // Bamboo stalk body
        val bamPath = Path().apply {
            moveTo(bamX - bamW * 0.46f, bamTop + bamW * 0.18f)
            // Cute bite mark curves across top
            quadraticTo(bamX - bamW * 0.12f, bamTop + bamW * 0.34f, bamX + bamW * 0.10f, bamTop + bamW * 0.14f)
            quadraticTo(bamX + bamW * 0.34f, bamTop + bamW * 0.04f, bamX + bamW * 0.48f, bamTop + bamW * 0.20f)
            lineTo(bamX + bamW * 0.44f, bamTop + bamH)
            quadraticTo(bamX, bamTop + bamH + u * 0.022f, bamX - bamW * 0.44f, bamTop + bamH)
            close()
        }
        drawPath(
            path = bamPath,
            brush = Brush.horizontalGradient(
                listOf(PandaPalette.BambooDark, PandaPalette.BambooMain, PandaPalette.BambooLight),
                startX = bamX - bamW * 0.5f,
                endX = bamX + bamW * 0.5f
            )
        )
        // Fresh lighter green bitten interior rim at top
        drawOval(
            color = PandaPalette.BambooInside,
            topLeft = Offset(bamX - bamW * 0.38f, bamTop + bamW * 0.10f),
            size = Size(bamW * 0.76f, bamW * 0.20f)
        )
        // Bamboo node joint ring
        drawLine(
            color = PandaPalette.BambooDark,
            start = Offset(bamX - bamW * 0.45f, bamTop + bamH * 0.52f),
            end = Offset(bamX + bamW * 0.45f, bamTop + bamH * 0.50f),
            strokeWidth = (u * 0.017f).coerceAtLeast(1.8f),
            cap = StrokeCap.Round
        )
        drawPath(bamPath, color = PandaPalette.Ink, style = stroke)

        // Subtle gently swaying side bamboo leaf
        drawBambooLeaf(
            origin = Offset(bamX + bamW * 0.40f, bamTop + bamH * 0.50f),
            length = u * 0.11f,
            angleDeg = -28f + breathWave * 3f,
            unit = u
        )
    }

    // Front chubby dark paws calmly holding the bamboo stalk steady (no up/down pumping!)
    drawChubbyPaw(
        center = Offset(w * 0.53f, h * 0.65f + breathDy * 0.3f),
        rx = u * 0.088f,
        ry = u * 0.056f,
        angleDeg = 16f,
        unit = u
    )
    drawChubbyPaw(
        center = Offset(w * 0.68f, h * 0.64f + breathDy * 0.3f),
        rx = u * 0.062f,
        ry = u * 0.050f,
        angleDeg = -18f,
        unit = u
    )

    // Front-left chubby dark hind foot
    drawChubbyPaw(
        center = Offset(w * 0.50f, h * 0.79f),
        rx = u * 0.105f,
        ry = u * 0.082f,
        angleDeg = -16f,
        unit = u
    )
}

/**
 * 2. NO HAPPY (Reference: Ultra-chubby round mochi panda in Khaki Bucket Hat, grumpy brows, NO text!)
 */
internal fun DrawScope.drawNoHappyPanda(rig: PandaRigState) {
    val w = size.width
    val h = size.height
    val u = minOf(w, h)
    val stroke = inkStroke(u)

    // Seamless grumpy inflate/deflate huff rhythm (0->1->0 C∞ smooth!)
    val huff = 0.5f - 0.5f * cos(rig.action * 2f * PI).toFloat()
    val tremble = sin(rig.action * 8f * PI).toFloat() * u * 0.006f * huff
    val cx = w * 0.5f + tremble

    // Ground shadow oval
    drawOval(
        color = Color.Black.copy(alpha = 0.15f),
        topLeft = Offset(w * 0.20f, h * 0.83f),
        size = Size(w * 0.60f, h * 0.09f)
    )

    // Stubby dark legs planted firmly
    drawChubbyPaw(Offset(cx - u * 0.14f, h * 0.82f), u * 0.095f, u * 0.072f, -8f, u)
    drawChubbyPaw(Offset(cx + u * 0.14f, h * 0.82f), u * 0.095f, u * 0.072f, 8f, u)

    // Plump round belly + black shoulder wrap (inflates angrily on huff!)
    val bodyCy = h * 0.69f - huff * u * 0.012f
    val bodyRx = u * (0.245f + huff * 0.014f)
    val bodyRy = u * (0.185f + huff * 0.008f)

    // Stubby arms flaring slightly outward in stubborn huff!
    val armFlare = huff * 12f
    drawChubbyPaw(Offset(cx - bodyRx * 1.02f, bodyCy + u * 0.01f), u * 0.082f, u * 0.115f, 22f + armFlare, u)
    drawChubbyPaw(Offset(cx + bodyRx * 1.02f, bodyCy + u * 0.01f), u * 0.082f, u * 0.115f, -22f - armFlare, u)

    // White chubby torso + upper dark band
    drawOval(
        brush = Brush.verticalGradient(listOf(PandaPalette.FurLight, PandaPalette.FurCream)),
        topLeft = Offset(cx - bodyRx, bodyCy - bodyRy),
        size = Size(bodyRx * 2f, bodyRy * 2f)
    )
    // Thick dark shoulder band across upper chest (exact match to Image 2!)
    val chestBand = Path().apply {
        moveTo(cx - bodyRx * 0.96f, bodyCy - bodyRy * 0.18f)
        quadraticTo(cx, bodyCy - bodyRy * 0.34f, cx + bodyRx * 0.96f, bodyCy - bodyRy * 0.18f)
        lineTo(cx + bodyRx * 0.84f, bodyCy - bodyRy * 0.96f)
        lineTo(cx - bodyRx * 0.84f, bodyCy - bodyRy * 0.96f)
        close()
    }
    drawPath(chestBand, color = PandaPalette.DarkFur)
    drawOval(
        color = PandaPalette.Ink,
        topLeft = Offset(cx - bodyRx, bodyCy - bodyRy),
        size = Size(bodyRx * 2f, bodyRy * 2f),
        style = stroke
    )

    // Articulated chubby head + Khaki Bucket Hat!
    val headCy = h * 0.45f - huff * u * 0.018f
    val headRx = u * 0.27f
    val headRy = u * 0.21f
    val headTilt = sin(rig.secondary * 2f * PI).toFloat() * 2.6f - huff * 2.2f

    withTransform({
        rotate(headTilt, pivot = Offset(cx, headCy + headRy * 0.6f))
    }) {
        // Dark fuzzy ears poking cleanly out the sides of the bucket hat!
        drawPandaEar(
            center = Offset(cx - headRx * 0.82f, headCy - headRy * 0.72f),
            radiusX = u * 0.070f,
            radiusY = u * 0.068f,
            angleDeg = -32f - huff * 9f,
            unit = u
        )
        drawPandaEar(
            center = Offset(cx + headRx * 0.82f, headCy - headRy * 0.76f),
            radiusX = u * 0.066f,
            radiusY = u * 0.064f,
            angleDeg = 28f + huff * 9f,
            unit = u
        )

        drawMochiHeadBase(cx, headCy, headRx, headRy, u, cheekPuff = huff * 0.45f)

        // Grumpy furrowed brows & glaring eyes!
        val glareX = sin(rig.secondary * 2f * PI).toFloat() * 0.32f
        drawPandaEyes(
            cx = cx,
            cy = headCy + headRy * 0.06f,
            rx = headRx,
            ry = headRy,
            unit = u,
            expression = EyeExpression.GRUMPY,
            blinkAmount = rig.blink,
            lookX = glareX,
            lookY = 0.08f,
            patchOffsetXFrac = 0.40f,
            patchOffsetYFrac = 0.06f
        )

        drawPandaSnout(
            cx = cx,
            cy = headCy + headRy * 0.04f,
            rx = headRx,
            ry = headRy,
            unit = u,
            mouthStyle = MouthStyle.GRUMPY_POUT,
            yFrac = 0.26f
        )

        // Signature Khaki Stitched Explorer Bucket Hat tilted snugly over crown!
        drawKhakiBucketHat(
            cx = cx,
            topY = headCy - headRy * 0.86f,
            rx = headRx * 0.94f,
            ry = headRy * 0.82f,
            unit = u,
            tiltDeg = -7f + huff * 3f
        )
    }

    // Sketched grumpy steam puffs rising smoothly above the bucket hat (fade in/out & zero top clip!)
    val steamT1 = rig.particle
    val steamT2 = (rig.particle + 0.5f) % 1f
    val a1 = sin(steamT1 * PI).toFloat().coerceIn(0f, 1f)
    val a2 = sin(steamT2 * PI).toFloat().coerceIn(0f, 1f)
    drawStoryPuffCloud(
        center = Offset(w * 0.30f, h * 0.17f - steamT1 * u * 0.085f),
        radius = u * 0.030f,
        fillColor = PandaPalette.SteamTint.copy(alpha = 0.55f * a1),
        strokeColor = PandaPalette.Ink.copy(alpha = 0.72f * a1),
        unit = u
    )
    drawStoryPuffCloud(
        center = Offset(w * 0.72f, h * 0.18f - steamT2 * u * 0.085f),
        radius = u * 0.025f,
        fillColor = PandaPalette.SteamTint.copy(alpha = 0.55f * a2),
        strokeColor = PandaPalette.Ink.copy(alpha = 0.72f * a2),
        unit = u
    )
}

/**
 * 3. COOL SUNGLASSES (Reference: Chubby panda in Brown Hoodie, folded arms, sleek Black Sunglasses!)
 */
internal fun DrawScope.drawCoolSunglassesPanda(rig: PandaRigState) {
    val w = size.width
    val h = size.height
    val u = minOf(w, h)
    val stroke = inkStroke(u)

    val swagger = sin(rig.action * 2f * PI).toFloat() // -1..1 seamless
    val breathDy = sin(rig.breathe * 2f * PI).toFloat() * u * 0.008f
    val cx = w * 0.50f

    // Crisp ground shadow line
    drawLine(
        color = PandaPalette.Ink.copy(alpha = 0.5f),
        start = Offset(w * 0.25f, h * 0.88f),
        end = Offset(w * 0.75f, h * 0.88f),
        strokeWidth = (u * 0.016f).coerceAtLeast(1.8f),
        cap = StrokeCap.Round
    )

    // Stubby dark legs standing cool
    drawRoundRect(
        color = PandaPalette.DarkFur,
        topLeft = Offset(cx - u * 0.175f, h * 0.74f),
        size = Size(u * 0.135f, u * 0.145f),
        cornerRadius = CornerRadius(u * 0.05f, u * 0.05f)
    )
    drawRoundRect(
        color = PandaPalette.Ink,
        topLeft = Offset(cx - u * 0.175f, h * 0.74f),
        size = Size(u * 0.135f, u * 0.145f),
        cornerRadius = CornerRadius(u * 0.05f, u * 0.05f),
        style = stroke
    )
    drawRoundRect(
        color = PandaPalette.DarkFur,
        topLeft = Offset(cx + u * 0.04f, h * 0.74f),
        size = Size(u * 0.135f, u * 0.145f),
        cornerRadius = CornerRadius(u * 0.05f, u * 0.05f)
    )
    drawRoundRect(
        color = PandaPalette.Ink,
        topLeft = Offset(cx + u * 0.04f, h * 0.74f),
        size = Size(u * 0.135f, u * 0.145f),
        cornerRadius = CornerRadius(u * 0.05f, u * 0.05f),
        style = stroke
    )

    // Cute creamy white belly peeking cleanly beneath hoodie hem!
    drawOval(
        color = PandaPalette.FurCream,
        topLeft = Offset(cx - u * 0.175f, h * 0.67f),
        size = Size(u * 0.35f, u * 0.12f)
    )
    drawOval(
        color = PandaPalette.Ink,
        topLeft = Offset(cx - u * 0.175f, h * 0.67f),
        size = Size(u * 0.35f, u * 0.12f),
        style = stroke
    )

    // Warm Brown Pullover Hoodie body!
    val hoodTop = h * 0.49f + breathDy
    val hoodPath = Path().apply {
        moveTo(cx - u * 0.19f, hoodTop)
        cubicTo(cx - u * 0.24f, hoodTop + u * 0.08f, cx - u * 0.23f, hoodTop + u * 0.20f, cx - u * 0.20f, hoodTop + u * 0.24f)
        quadraticTo(cx, hoodTop + u * 0.265f, cx + u * 0.20f, hoodTop + u * 0.24f)
        cubicTo(cx + u * 0.23f, hoodTop + u * 0.20f, cx + u * 0.24f, hoodTop + u * 0.08f, cx + u * 0.19f, hoodTop)
        close()
    }
    drawPath(
        path = hoodPath,
        brush = Brush.verticalGradient(
            listOf(PandaPalette.HoodieLight, PandaPalette.HoodieMain, PandaPalette.HoodieDark),
            startY = hoodTop,
            endY = hoodTop + u * 0.26f
        )
    )
    // Hoodie kangaroo pocket stitch
    drawLine(
        color = PandaPalette.HoodieDark,
        start = Offset(cx - u * 0.12f, hoodTop + u * 0.22f),
        end = Offset(cx + u * 0.12f, hoodTop + u * 0.22f),
        strokeWidth = (u * 0.015f).coerceAtLeast(1.6f),
        cap = StrokeCap.Round
    )
    drawPath(hoodPath, color = PandaPalette.Ink, style = stroke)

    // Bunched hoodie collar around neck
    val collarPath = Path().apply {
        moveTo(cx - u * 0.21f, hoodTop + u * 0.02f)
        quadraticTo(cx, hoodTop + u * 0.09f, cx + u * 0.21f, hoodTop + u * 0.02f)
        quadraticTo(cx + u * 0.22f, hoodTop - u * 0.04f, cx, hoodTop - u * 0.02f)
        quadraticTo(cx - u * 0.22f, hoodTop - u * 0.04f, cx - u * 0.21f, hoodTop + u * 0.02f)
        close()
    }
    drawPath(collarPath, color = PandaPalette.HoodieMain)
    drawPath(collarPath, color = PandaPalette.Ink, style = stroke)

    // Confidently folded/crossed hoodie arms rising slightly with swagger breaths!
    val armLift = -swagger * u * 0.008f
    // Right tucked arm (underneath)
    rotate(-10f, pivot = Offset(cx + u * 0.06f, hoodTop + u * 0.14f + armLift)) {
        drawRoundRect(
            color = PandaPalette.HoodieMain,
            topLeft = Offset(cx - u * 0.11f, hoodTop + u * 0.09f + armLift),
            size = Size(u * 0.34f, u * 0.095f),
            cornerRadius = CornerRadius(u * 0.048f, u * 0.048f)
        )
        drawRoundRect(
            color = PandaPalette.Ink,
            topLeft = Offset(cx - u * 0.11f, hoodTop + u * 0.09f + armLift),
            size = Size(u * 0.34f, u * 0.095f),
            cornerRadius = CornerRadius(u * 0.048f, u * 0.048f),
            style = stroke
        )
    }
    // Left overlapping arm on top + dark paw tucked!
    rotate(11f, pivot = Offset(cx - u * 0.05f, hoodTop + u * 0.14f + armLift)) {
        drawRoundRect(
            color = PandaPalette.HoodieLight,
            topLeft = Offset(cx - u * 0.23f, hoodTop + u * 0.095f + armLift),
            size = Size(u * 0.34f, u * 0.095f),
            cornerRadius = CornerRadius(u * 0.048f, u * 0.048f)
        )
        drawRoundRect(
            color = PandaPalette.Ink,
            topLeft = Offset(cx - u * 0.23f, hoodTop + u * 0.095f + armLift),
            size = Size(u * 0.34f, u * 0.095f),
            cornerRadius = CornerRadius(u * 0.048f, u * 0.048f),
            style = stroke
        )
    }
    // Little dark paw peeking at elbow fold
    drawChubbyPaw(Offset(cx + u * 0.09f, hoodTop + u * 0.115f + armLift), u * 0.045f, u * 0.036f, -15f, u)

    // Articulated cool-nodding head + glossy black Wayfarer sunglasses!
    val headCx = cx
    val headCy = h * 0.36f + breathDy - swagger * u * 0.012f
    val headRx = u * 0.235f
    val headRy = u * 0.195f
    val headTilt = -5f + swagger * 5.5f

    withTransform({
        rotate(headTilt, pivot = Offset(headCx, headCy + headRy * 0.7f))
    }) {
        drawPandaEar(Offset(headCx - headRx * 0.80f, headCy - headRy * 0.76f), u * 0.066f, u * 0.062f, -26f, u)
        drawPandaEar(Offset(headCx + headRx * 0.76f, headCy - headRy * 0.80f), u * 0.066f, u * 0.062f, 24f, u)

        drawMochiHeadBase(headCx, headCy, headRx, headRy, u)
        drawCheekBlush(headCx, headCy, headRx, headRy, alpha = 0.45f, offsetXFrac = 0.64f, offsetYFrac = 0.26f)

        drawPandaSnout(
            cx = headCx + headRx * 0.04f,
            cy = headCy,
            rx = headRx,
            ry = headRy,
            unit = u,
            mouthStyle = MouthStyle.COOL_SMIRK,
            yFrac = 0.22f
        )

        // Sleek glossy black Wayfarer sunglasses tilted slightly cool!
        val gy = headCy - headRy * 0.06f
        val lensW = headRx * 0.82f
        val lensH = headRy * 0.56f
        val bridgeW = headRx * 0.18f

        rotate(-4f, pivot = Offset(headCx, gy)) {
            // Left & right frames
            val leftRect = Offset(headCx - bridgeW * 0.5f - lensW, gy - lensH * 0.48f)
            val rightRect = Offset(headCx + bridgeW * 0.5f, gy - lensH * 0.48f)

            // Bridge bar
            drawLine(
                color = PandaPalette.GlassesLens,
                start = Offset(headCx - bridgeW * 0.8f, gy - lensH * 0.24f),
                end = Offset(headCx + bridgeW * 0.8f, gy - lensH * 0.24f),
                strokeWidth = (u * 0.028f).coerceAtLeast(3f),
                cap = StrokeCap.Round
            )
            // Left lens
            drawRoundRect(
                color = PandaPalette.GlassesLens,
                topLeft = leftRect,
                size = Size(lensW, lensH),
                cornerRadius = CornerRadius(lensH * 0.36f, lensH * 0.45f)
            )
            // Right lens
            drawRoundRect(
                color = PandaPalette.GlassesLens,
                topLeft = rightRect,
                size = Size(lensW, lensH),
                cornerRadius = CornerRadius(lensH * 0.36f, lensH * 0.45f)
            )

            // Live animated diagonal white specular glint sweeping smoothly across lenses!
            val glintPos = rig.particle * 2.2f - 0.4f
            if (glintPos in -0.15f..1.15f) {
                for (rectStart in listOf(leftRect, rightRect)) {
                    val gx = rectStart.x + glintPos * lensW
                    clipRect(rectStart.x + 2f, rectStart.y + 2f, rectStart.x + lensW - 2f, rectStart.y + lensH - 2f) {
                        drawLine(
                            color = Color.White.copy(alpha = 0.72f),
                            start = Offset(gx - lensH * 0.35f, rectStart.y + lensH),
                            end = Offset(gx + lensH * 0.35f, rectStart.y),
                            strokeWidth = (u * 0.024f).coerceAtLeast(2.2f),
                            cap = StrokeCap.Round
                        )
                    }
                }
            }
            // Subtle static lens highlight dot
            drawLine(
                color = Color.White.copy(alpha = 0.25f),
                start = Offset(leftRect.x + lensW * 0.18f, leftRect.y + lensH * 0.25f),
                end = Offset(leftRect.x + lensW * 0.42f, leftRect.y + lensH * 0.25f),
                strokeWidth = (u * 0.012f).coerceAtLeast(1.4f),
                cap = StrokeCap.Round
            )
            drawLine(
                color = Color.White.copy(alpha = 0.25f),
                start = Offset(rightRect.x + lensW * 0.18f, rightRect.y + lensH * 0.25f),
                end = Offset(rightRect.x + lensW * 0.42f, rightRect.y + lensH * 0.25f),
                strokeWidth = (u * 0.012f).coerceAtLeast(1.4f),
                cap = StrokeCap.Round
            )
        }
    }

    // Storybook twinkling gold star + outlined mini hearts (matching Image 4!)
    val pulse = 0.80f + 0.25f * sin(rig.particle * 2f * PI).toFloat()
    drawStorySparkle(Offset(w * 0.82f, h * 0.28f), u * 0.056f * pulse, PandaPalette.GoldStar, u)
    drawStorySparkle(Offset(w * 0.85f, h * 0.46f), u * 0.036f * (1.5f - pulse * 0.5f), PandaPalette.FurCream, u)
    drawStorySparkle(Offset(w * 0.16f, h * 0.26f), u * 0.038f * pulse, PandaPalette.GoldStar.copy(alpha = 0.85f), u)
    drawStoryHeart(Offset(w * 0.17f, h * 0.62f - swagger * u * 0.02f), u * 0.030f, PandaPalette.Ink.copy(alpha = 0.72f), u, outlineOnly = true)
    drawStoryHeart(Offset(w * 0.83f, h * 0.68f + swagger * u * 0.02f), u * 0.026f, PandaPalette.Ink.copy(alpha = 0.72f), u, outlineOnly = true)
}

/**
 * 4. CHILL GAMING (Reference: Chubby panda lounging back on fluffy pillow playing handheld!)
 */
internal fun DrawScope.drawChillGamingPanda(rig: PandaRigState) {
    val w = size.width
    val h = size.height
    val u = minOf(w, h)
    val stroke = inkStroke(u)

    val tapWave = sin(rig.action * 2f * PI).toFloat() // -1..1
    val breathDy = sin(rig.breathe * 2f * PI).toFloat() * u * 0.008f

    // Cozy floor baseline
    drawLine(
        color = PandaPalette.Ink.copy(alpha = 0.65f),
        start = Offset(w * 0.06f, h * 0.84f),
        end = Offset(w * 0.94f, h * 0.84f),
        strokeWidth = (u * 0.018f).coerceAtLeast(1.8f),
        cap = StrokeCap.Round
    )

    // Big plush fluffy cream-white pillow with corner pom-pom tassels!
    val pillowPath = Path().apply {
        moveTo(w * 0.15f, h * 0.78f)
        cubicTo(w * 0.13f, h * 0.55f, w * 0.25f, h * 0.44f, w * 0.52f, h * 0.45f)
        cubicTo(w * 0.78f, h * 0.44f, w * 0.91f, h * 0.52f, w * 0.87f, h * 0.76f)
        cubicTo(w * 0.85f, h * 0.85f, w * 0.68f, h * 0.86f, w * 0.50f, h * 0.84f)
        cubicTo(w * 0.32f, h * 0.86f, w * 0.16f, h * 0.85f, w * 0.15f, h * 0.78f)
        close()
    }
    drawPath(
        path = pillowPath,
        brush = Brush.verticalGradient(
            listOf(PandaPalette.PillowMain, PandaPalette.PillowShade),
            startY = h * 0.44f,
            endY = h * 0.86f
        )
    )
    // Soft pillow fold crease lines
    drawLine(PandaPalette.Ink.copy(alpha = 0.35f), Offset(w * 0.72f, h * 0.60f), Offset(w * 0.83f, h * 0.56f), u * 0.012f, StrokeCap.Round)
    drawLine(PandaPalette.Ink.copy(alpha = 0.35f), Offset(w * 0.73f, h * 0.70f), Offset(w * 0.84f, h * 0.72f), u * 0.012f, StrokeCap.Round)
    drawPath(pillowPath, color = PandaPalette.Ink, style = stroke)

    // Cute pillow corner tassels (matching Image 1!)
    for (pt in listOf(Offset(w * 0.88f, h * 0.56f), Offset(w * 0.85f, h * 0.82f))) {
        drawCircle(PandaPalette.PillowMain, u * 0.024f, pt)
        drawCircle(PandaPalette.Ink, u * 0.024f, pt, style = inkStroke(u, 0.015f))
    }

    // Chubby pear-shaped lounging belly
    val bodyCx = w * 0.44f
    val bodyCy = h * 0.70f + breathDy
    val bodyRx = u * 0.24f
    val bodyRy = u * 0.175f
    drawOval(
        brush = Brush.verticalGradient(listOf(PandaPalette.FurLight, PandaPalette.FurCream)),
        topLeft = Offset(bodyCx - bodyRx, bodyCy - bodyRy),
        size = Size(bodyRx * 2f, bodyRy * 2f)
    )
    drawOval(
        color = PandaPalette.Ink,
        topLeft = Offset(bodyCx - bodyRx, bodyCy - bodyRy),
        size = Size(bodyRx * 2f, bodyRy * 2f),
        style = stroke
    )

    // Lazy wiggling chubby dark feet sticking up with paw pads!
    val footWiggle = sin(rig.secondary * 2f * PI).toFloat() * 7f
    drawChubbyPaw(Offset(w * 0.22f, h * 0.76f), u * 0.088f, u * 0.098f, -26f + footWiggle, u, showPads = true)
    drawChubbyPaw(Offset(w * 0.56f, h * 0.80f), u * 0.105f, u * 0.088f, 18f - footWiggle, u, showPads = true)

    // Articulated head peeking behind the game console!
    val headCx = w * 0.48f
    val headCy = h * 0.47f + breathDy * 0.8f
    val headRx = u * 0.225f
    val headRy = u * 0.185f
    val headTilt = sin(rig.secondary * 2f * PI).toFloat() * 3.2f

    withTransform({
        rotate(headTilt, pivot = Offset(headCx, headCy + headRy * 0.6f))
    }) {
        drawPandaEar(Offset(headCx - headRx * 0.76f, headCy - headRy * 0.78f), u * 0.064f, u * 0.060f, -24f, u)
        drawPandaEar(Offset(headCx + headRx * 0.74f, headCy - headRy * 0.80f), u * 0.064f, u * 0.060f, 24f, u)
        drawMochiHeadBase(headCx, headCy, headRx, headRy, u)

        // Soft animated console screen glow lighting the lower cheeks!
        val glowAlpha = 0.18f + 0.10f * sin(rig.particle * 4f * PI).toFloat()
        drawOval(
            color = PandaPalette.ConsoleGlow.copy(alpha = glowAlpha),
            topLeft = Offset(headCx - headRx * 0.55f, headCy + headRy * 0.05f),
            size = Size(headRx * 1.1f, headRy * 0.65f)
        )

        // Focused eyes scanning left & right across the game screen + natural blinks!
        val scanX = sin(rig.secondary * 2f * PI).toFloat() * 0.48f
        drawPandaEyes(
            cx = headCx,
            cy = headCy,
            rx = headRx,
            ry = headRy,
            unit = u,
            expression = EyeExpression.NORMAL,
            blinkAmount = rig.blink,
            lookX = scanX,
            lookY = 0.26f,
            patchOffsetXFrac = 0.42f,
            patchOffsetYFrac = 0.08f
        )
    }

    // Beige handheld gaming console / phone tilting gently as panda plays!
    val consoleTilt = -5f + tapWave * 3.5f
    val consoleCx = w * 0.45f
    val consoleCy = h * 0.57f + breathDy * 0.5f
    val consoleW = u * 0.22f
    val consoleH = u * 0.13f

    withTransform({
        rotate(consoleTilt, pivot = Offset(consoleCx, consoleCy))
    }) {
        drawRoundRect(
            brush = Brush.verticalGradient(listOf(PandaPalette.ConsoleBody, PandaPalette.ConsoleDark)),
            topLeft = Offset(consoleCx - consoleW * 0.5f, consoleCy - consoleH * 0.5f),
            size = Size(consoleW, consoleH),
            cornerRadius = CornerRadius(u * 0.028f, u * 0.028f)
        )
        // Little camera pill / detail on back of device (just like Image 1!)
        drawRoundRect(
            color = PandaPalette.ConsoleDark,
            topLeft = Offset(consoleCx + consoleW * 0.26f, consoleCy - consoleH * 0.30f),
            size = Size(u * 0.022f, u * 0.044f),
            cornerRadius = CornerRadius(u * 0.01f, u * 0.01f)
        )
        drawRoundRect(
            color = PandaPalette.Ink,
            topLeft = Offset(consoleCx - consoleW * 0.5f, consoleCy - consoleH * 0.5f),
            size = Size(consoleW, consoleH),
            cornerRadius = CornerRadius(u * 0.028f, u * 0.028f),
            style = stroke
        )
    }

    // Both dark stubby arms holding & rhythmically tapping the console!
    val leftTap = tapWave * u * 0.012f
    val rightTap = -tapWave * u * 0.012f
    drawChubbyPaw(Offset(w * 0.33f, h * 0.62f + leftTap), u * 0.105f, u * 0.052f, -34f + tapWave * 5f, u)
    drawChubbyPaw(Offset(w * 0.58f, h * 0.64f + rightTap), u * 0.115f, u * 0.054f, 32f - tapWave * 5f, u)

    // Rising tiny storybook hearts floating smoothly above top-left (zero pop-in!)
    val heartT1 = rig.particle
    val heartT2 = (rig.particle + 0.52f) % 1f
    val a1 = sin(heartT1 * PI).toFloat().coerceIn(0f, 1f)
    val a2 = sin(heartT2 * PI).toFloat().coerceIn(0f, 1f)
    drawStoryHeart(Offset(w * 0.25f, h * 0.34f - heartT1 * u * 0.14f), u * 0.028f, PandaPalette.Ink.copy(alpha = a1 * 0.85f), u)
    drawStoryHeart(Offset(w * 0.29f, h * 0.28f - heartT2 * u * 0.14f), u * 0.020f, PandaPalette.PinkHeart.copy(alpha = a2 * 0.90f), u)
}

/**
 * 5. KUNG FU (Reference: Chubby martial arts panda in Tan Gi, Black Belt, White Yin-Yang Headband!)
 */
internal fun DrawScope.drawKungFuPanda(rig: PandaRigState) {
    val w = size.width
    val h = size.height
    val u = minOf(w, h)
    val stroke = inkStroke(u)

    // Sharp Kung-Fu palm-strike punch cycle (0 = guard, 1 = full palm thrust, seamless 0->1->0!)
    val rawStrike = 0.5f - 0.5f * cos(rig.action * 2f * PI).toFloat()
    val strike = (rawStrike * rawStrike).coerceIn(0f, 1f)
    val stanceDip = strike * u * 0.026f
    val wind = sin(rig.particle * 2f * PI).toFloat()
    val cx = w * 0.52f

    // Ground shadow
    drawOval(
        color = Color.Black.copy(alpha = 0.12f),
        topLeft = Offset(w * 0.26f, h * 0.80f),
        size = Size(w * 0.52f, h * 0.08f)
    )

    // Left prop: 3 stacked smooth Zen balancing stones (matching Image 3!)
    val stoneX = w * 0.15f
    drawOval(PandaPalette.StoneShadow, Offset(stoneX - u * 0.072f, h * 0.76f), Size(u * 0.144f, u * 0.068f))
    drawOval(PandaPalette.Ink, Offset(stoneX - u * 0.072f, h * 0.76f), Size(u * 0.144f, u * 0.068f), style = inkStroke(u, 0.015f))
    drawOval(PandaPalette.StoneMain, Offset(stoneX - u * 0.056f, h * 0.705f), Size(u * 0.112f, u * 0.056f))
    drawOval(PandaPalette.Ink, Offset(stoneX - u * 0.056f, h * 0.705f), Size(u * 0.112f, u * 0.056f), style = inkStroke(u, 0.015f))
    drawOval(PandaPalette.StoneMain, Offset(stoneX - u * 0.036f, h * 0.665f), Size(u * 0.072f, u * 0.042f))
    drawOval(PandaPalette.Ink, Offset(stoneX - u * 0.036f, h * 0.665f), Size(u * 0.072f, u * 0.042f), style = inkStroke(u, 0.015f))

    // Right prop: Tiny fresh bamboo shoot (matching Image 3!)
    val shootX = w * 0.87f
    drawLine(PandaPalette.BambooDark, Offset(shootX, h * 0.83f), Offset(shootX, h * 0.65f), u * 0.018f, StrokeCap.Round)
    drawBambooLeaf(Offset(shootX, h * 0.72f), u * 0.07f, -35f + wind * 8f, u)
    drawBambooLeaf(Offset(shootX, h * 0.68f), u * 0.065f, 210f + wind * 8f, u)

    // Wide Kung-Fu horse-stance dark legs!
    val leftLeg = Path().apply {
        moveTo(cx - u * 0.08f, h * 0.68f + stanceDip)
        quadraticTo(cx - u * 0.22f, h * 0.70f + stanceDip, cx - u * 0.25f, h * 0.82f)
        lineTo(cx - u * 0.13f, h * 0.83f)
        quadraticTo(cx - u * 0.11f, h * 0.74f + stanceDip, cx - u * 0.01f, h * 0.74f + stanceDip)
        close()
    }
    val rightLeg = Path().apply {
        moveTo(cx + u * 0.08f, h * 0.68f + stanceDip)
        quadraticTo(cx + u * 0.21f, h * 0.70f + stanceDip, cx + u * 0.22f, h * 0.82f)
        lineTo(cx + u * 0.10f, h * 0.83f)
        quadraticTo(cx + u * 0.09f, h * 0.74f + stanceDip, cx + u * 0.01f, h * 0.74f + stanceDip)
        close()
    }
    drawPath(leftLeg, PandaPalette.DarkFur)
    drawPath(leftLeg, PandaPalette.Ink, style = stroke)
    drawPath(rightLeg, PandaPalette.DarkFur)
    drawPath(rightLeg, PandaPalette.Ink, style = stroke)

    // Striking Front-Left Kung-Fu Arm thrusting dynamically forward with open palm!
    val strikeReach = strike * u * 0.075f
    val palmX = cx - u * 0.28f - strikeReach
    val palmY = h * 0.54f - strike * u * 0.03f + stanceDip
    val armPath = Path().apply {
        moveTo(cx - u * 0.12f, h * 0.56f + stanceDip)
        lineTo(palmX + u * 0.03f, palmY - u * 0.03f)
        lineTo(palmX + u * 0.01f, palmY + u * 0.055f)
        lineTo(cx - u * 0.12f, h * 0.65f + stanceDip)
        close()
    }
    drawPath(armPath, PandaPalette.DarkFur)
    drawPath(armPath, PandaPalette.Ink, style = stroke)
    // Open striking palm showing cute paw pads!
    drawChubbyPaw(Offset(palmX, palmY), u * 0.048f, u * 0.068f, -24f - strike * 10f, u, showPads = true)

    // Subtle Chi energy arc during peak palm thrust!
    if (strike > 0.35f) {
        drawArc(
            color = PandaPalette.GoldStar.copy(alpha = (strike - 0.35f) * 1.1f),
            startAngle = 140f,
            sweepAngle = 78f,
            useCenter = false,
            topLeft = Offset(palmX - u * 0.11f, palmY - u * 0.10f),
            size = Size(u * 0.18f, u * 0.20f),
            style = Stroke(width = (u * 0.020f).coerceAtLeast(2f), cap = StrokeCap.Round)
        )
    }

    // Tan/Camel Martial Arts Gi Tunic!
    val giTop = h * 0.52f + stanceDip
    val giPath = Path().apply {
        moveTo(cx - u * 0.15f, giTop)
        lineTo(cx - u * 0.21f, giTop + u * 0.22f)
        quadraticTo(cx, giTop + u * 0.26f, cx + u * 0.21f, giTop + u * 0.22f)
        lineTo(cx + u * 0.15f, giTop)
        close()
    }
    drawPath(
        path = giPath,
        brush = Brush.verticalGradient(listOf(PandaPalette.GiMain, PandaPalette.GiShadow))
    )
    // Crossed Gi lapel V-lines
    drawLine(PandaPalette.Ink, Offset(cx - u * 0.09f, giTop + u * 0.01f), Offset(cx + u * 0.08f, giTop + u * 0.15f), u * 0.016f, StrokeCap.Round)
    drawLine(PandaPalette.Ink, Offset(cx + u * 0.09f, giTop + u * 0.01f), Offset(cx - u * 0.02f, giTop + u * 0.10f), u * 0.016f, StrokeCap.Round)
    drawPath(giPath, PandaPalette.Ink, style = stroke)

    // Black Martial Arts Belt + fluttering belt tails!
    val beltY = giTop + u * 0.155f
    drawRoundRect(
        color = PandaPalette.BeltBlack,
        topLeft = Offset(cx - u * 0.19f, beltY),
        size = Size(u * 0.38f, u * 0.038f),
        cornerRadius = CornerRadius(u * 0.012f, u * 0.012f)
    )
    // Fluttering belt tails
    val beltSway = wind * u * 0.018f + strike * u * 0.02f
    drawLine(PandaPalette.BeltBlack, Offset(cx + u * 0.02f, beltY + u * 0.02f), Offset(cx - u * 0.01f + beltSway, beltY + u * 0.12f), u * 0.030f, StrokeCap.Round)
    drawLine(PandaPalette.BeltBlack, Offset(cx + u * 0.05f, beltY + u * 0.02f), Offset(cx + u * 0.09f + beltSway, beltY + u * 0.11f), u * 0.028f, StrokeCap.Round)

    // Right Guard Fist chambered tightly at hip (snapping back on strike!)
    val fistX = cx + u * 0.16f + strike * u * 0.025f
    val fistY = giTop + u * 0.12f
    drawChubbyPaw(Offset(fistX, fistY), u * 0.068f, u * 0.058f, 16f, u)

    // Articulated Determined Head + White Yin-Yang Headband with fluttering ribbon tails!
    val headCx = cx - strike * u * 0.02f
    val headCy = h * 0.36f + stanceDip
    val headRx = u * 0.22f
    val headRy = u * 0.185f

    withTransform({
        rotate(-3f - strike * 4f, pivot = Offset(headCx, headCy + headRy * 0.7f))
    }) {
        drawPandaEar(Offset(headCx - headRx * 0.76f, headCy - headRy * 0.78f), u * 0.062f, u * 0.058f, -26f, u)
        drawPandaEar(Offset(headCx + headRx * 0.76f, headCy - headRy * 0.78f), u * 0.062f, u * 0.058f, 26f, u)

        // Fluttering white headband ribbon tails blowing to the right!
        val tailBase = Offset(headCx + headRx * 0.88f, headCy - headRy * 0.28f)
        val tail1 = Path().apply {
            moveTo(tailBase.x, tailBase.y)
            quadraticTo(tailBase.x + u * 0.08f, tailBase.y - u * 0.04f + wind * u * 0.03f, tailBase.x + u * 0.16f, tailBase.y - u * 0.01f + wind * u * 0.05f)
            lineTo(tailBase.x + u * 0.14f, tailBase.y + u * 0.045f + wind * u * 0.05f)
            quadraticTo(tailBase.x + u * 0.07f, tailBase.y + u * 0.02f + wind * u * 0.02f, tailBase.x, tailBase.y + u * 0.04f)
            close()
        }
        val tail2 = Path().apply {
            moveTo(tailBase.x, tailBase.y + u * 0.02f)
            quadraticTo(tailBase.x + u * 0.06f, tailBase.y + u * 0.08f - wind * u * 0.02f, tailBase.x + u * 0.12f, tailBase.y + u * 0.12f + wind * u * 0.03f)
            lineTo(tailBase.x + u * 0.08f, tailBase.y + u * 0.14f + wind * u * 0.03f)
            quadraticTo(tailBase.x + u * 0.03f, tailBase.y + u * 0.08f, tailBase.x - u * 0.01f, tailBase.y + u * 0.05f)
            close()
        }
        drawPath(tail1, PandaPalette.HeadbandWhite)
        drawPath(tail1, PandaPalette.Ink, style = inkStroke(u, 0.015f))
        drawPath(tail2, PandaPalette.HeadbandWhite)
        drawPath(tail2, PandaPalette.Ink, style = inkStroke(u, 0.015f))

        drawMochiHeadBase(headCx, headCy, headRx, headRy, u)
        drawCheekBlush(headCx - headRx * 0.06f, headCy, headRx, headRy, alpha = 0.52f, offsetXFrac = 0.62f, offsetYFrac = 0.28f)

        drawPandaEyes(
            cx = headCx - headRx * 0.08f,
            cy = headCy + headRy * 0.04f,
            rx = headRx,
            ry = headRy,
            unit = u,
            expression = EyeExpression.DETERMINED,
            blinkAmount = rig.blink,
            lookX = -0.35f,
            lookY = 0f,
            patchOffsetXFrac = 0.39f,
            patchOffsetYFrac = 0.06f
        )

        drawPandaSnout(
            cx = headCx - headRx * 0.10f,
            cy = headCy + headRy * 0.04f,
            rx = headRx,
            ry = headRy,
            unit = u,
            mouthStyle = MouthStyle.GRUMPY_POUT,
            yFrac = 0.24f
        )

        // Crisp White Martial Arts Headband wrapped across forehead + Yin-Yang emblem!
        val hbTop = headCy - headRy * 0.56f
        val hbPath = Path().apply {
            moveTo(headCx - headRx * 0.90f, hbTop + headRy * 0.04f)
            quadraticTo(headCx, hbTop - headRy * 0.12f, headCx + headRx * 0.92f, hbTop + headRy * 0.06f)
            lineTo(headCx + headRx * 0.95f, hbTop + headRy * 0.32f)
            quadraticTo(headCx, hbTop + headRy * 0.14f, headCx - headRx * 0.94f, hbTop + headRy * 0.30f)
            close()
        }
        drawPath(hbPath, PandaPalette.HeadbandWhite)
        drawPath(hbPath, PandaPalette.Ink, style = inkStroke(u, 0.016f))

        // Mini Yin-Yang emblem on headband
        val yyCenter = Offset(headCx - headRx * 0.08f, hbTop + headRy * 0.10f)
        val yyR = u * 0.032f
        drawCircle(PandaPalette.Ink, yyR, yyCenter)
        drawArc(PandaPalette.HeadbandWhite, -90f, 180f, true, Offset(yyCenter.x - yyR, yyCenter.y - yyR), Size(yyR * 2f, yyR * 2f))
        drawCircle(PandaPalette.HeadbandWhite, yyR * 0.48f, Offset(yyCenter.x, yyCenter.y - yyR * 0.48f))
        drawCircle(PandaPalette.Ink, yyR * 0.48f, Offset(yyCenter.x, yyCenter.y + yyR * 0.48f))
        drawCircle(PandaPalette.Ink, yyR * 0.18f, Offset(yyCenter.x, yyCenter.y - yyR * 0.48f))
        drawCircle(PandaPalette.HeadbandWhite, yyR * 0.18f, Offset(yyCenter.x, yyCenter.y + yyR * 0.48f))
        drawCircle(PandaPalette.Ink, yyR, yyCenter, style = inkStroke(u, 0.010f))
    }
}

/**
 * 6. PEEKING CURIOUS (Reference: Close-up adorable Bucket Hat Panda resting chin on paws over desk!)
 */
internal fun DrawScope.drawPeekingCuriousPanda(rig: PandaRigState) {
    val w = size.width
    val h = size.height
    val u = minOf(w, h)
    val stroke = inkStroke(u)

    val tiltDeg = sin(rig.secondary * 2f * PI).toFloat() * 5.0f
    val breathDy = sin(rig.breathe * 2f * PI).toFloat() * u * 0.007f
    val lookX = sin(rig.action * 2f * PI).toFloat() * 0.42f
    val lookY = sin(rig.action * 2f * PI + PI / 2.0).toFloat() * 0.12f
    val earTwitch = sin(rig.action * 4f * PI).toFloat() * 5.5f

    val cx = w * 0.50f
    val headCy = h * 0.52f + breathDy
    val headRx = u * 0.34f
    val headRy = u * 0.27f

    // Soft round dark shoulders peeking behind the wooden desk
    drawOval(
        color = PandaPalette.DarkFur,
        topLeft = Offset(cx - u * 0.38f, h * 0.66f),
        size = Size(u * 0.76f, u * 0.28f)
    )
    drawOval(
        color = PandaPalette.Ink,
        topLeft = Offset(cx - u * 0.38f, h * 0.66f),
        size = Size(u * 0.76f, u * 0.28f),
        style = stroke
    )

    // Articulated curious head tilting gently on its paws!
    withTransform({
        rotate(tiltDeg, pivot = Offset(cx, h * 0.76f))
    }) {
        // Fuzzy dark ears peeking out beside the khaki bucket hat
        drawPandaEar(
            center = Offset(cx - headRx * 0.86f, headCy - headRy * 0.74f),
            radiusX = u * 0.095f,
            radiusY = u * 0.088f,
            angleDeg = -32f + earTwitch,
            unit = u
        )
        drawPandaEar(
            center = Offset(cx + headRx * 0.86f, headCy - headRy * 0.78f),
            radiusX = u * 0.092f,
            radiusY = u * 0.086f,
            angleDeg = 28f - earTwitch * 0.6f,
            unit = u
        )

        // Large adorable close-up mochi face!
        drawMochiHeadBase(cx, headCy, headRx, headRy, u)
        drawCheekBlush(cx, headCy, headRx, headRy, alpha = 0.65f, offsetXFrac = 0.64f, offsetYFrac = 0.26f)

        // Big soulful glancing & blinking eyes (exact charm of Image 6!)
        drawPandaEyes(
            cx = cx,
            cy = headCy + headRy * 0.04f,
            rx = headRx,
            ry = headRy,
            unit = u,
            expression = EyeExpression.WIDE_CURIOUS,
            blinkAmount = rig.blink,
            lookX = lookX,
            lookY = lookY,
            patchOffsetXFrac = 0.42f,
            patchOffsetYFrac = 0.04f,
            scale = 1.04f
        )

        drawPandaSnout(
            cx = cx,
            cy = headCy + headRy * 0.04f,
            rx = headRx,
            ry = headRy,
            unit = u,
            mouthStyle = MouthStyle.TINY_CURIOUS,
            yFrac = 0.26f
        )

        // Signature Stitched Khaki Bucket Hat (matching Image 6!)
        drawKhakiBucketHat(
            cx = cx,
            topY = headCy - headRy * 0.86f,
            rx = headRx * 0.98f,
            ry = headRy * 0.84f,
            unit = u,
            tiltDeg = -6f
        )
    }

    // Warm hand-drawn wooden ledge/desk across bottom (matching Image 6!)
    val deskY = h * 0.81f
    drawRoundRect(
        brush = Brush.verticalGradient(listOf(PandaPalette.WoodHighlight, PandaPalette.WoodTop, PandaPalette.WoodGrain)),
        topLeft = Offset(w * 0.04f, deskY),
        size = Size(w * 0.92f, h * 0.13f),
        cornerRadius = CornerRadius(u * 0.03f, u * 0.03f)
    )
    // Wood grain strokes
    drawLine(PandaPalette.WoodGrain.copy(alpha = 0.55f), Offset(w * 0.10f, deskY + h * 0.055f), Offset(w * 0.36f, deskY + h * 0.055f), u * 0.012f, StrokeCap.Round)
    drawLine(PandaPalette.WoodGrain.copy(alpha = 0.55f), Offset(w * 0.62f, deskY + h * 0.085f), Offset(w * 0.88f, deskY + h * 0.085f), u * 0.012f, StrokeCap.Round)
    drawRoundRect(
        color = PandaPalette.Ink,
        topLeft = Offset(w * 0.04f, deskY),
        size = Size(w * 0.92f, h * 0.13f),
        cornerRadius = CornerRadius(u * 0.03f, u * 0.03f),
        style = stroke
    )

    // Both cute furry paws with toe crease lines propped right on the desk holding up the chubby cheeks!
    val pawSquish = sin(rig.secondary * 2f * PI).toFloat() * u * 0.008f
    drawChubbyPaw(
        center = Offset(cx - u * 0.20f, deskY - u * 0.025f + pawSquish),
        rx = u * 0.115f,
        ry = u * 0.095f,
        angleDeg = -14f,
        unit = u,
        showToeLines = true
    )
    drawChubbyPaw(
        center = Offset(cx + u * 0.20f, deskY - u * 0.025f - pawSquish),
        rx = u * 0.115f,
        ry = u * 0.095f,
        angleDeg = 14f,
        unit = u,
        showToeLines = true
    )
}

/**
 * 7. HAPPY JUMP (Joyful celebratory mascot leap in the exact same adorable storybook mochi style!)
 */
internal fun DrawScope.drawHappyJumpPanda(rig: PandaRigState) {
    val w = size.width
    val h = size.height
    val u = minOf(w, h)
    val stroke = inkStroke(u)

    val jumpArc = sin(rig.action * PI).toFloat() // 0..1 smooth parabolic hop!
    val liftY = -jumpArc * u * 0.14f
    val cx = w * 0.50f

    // Shrinking ground shadow while airborne!
    val shadowScale = 1f - jumpArc * 0.34f
    drawOval(
        color = Color.Black.copy(alpha = 0.14f * shadowScale),
        topLeft = Offset(cx - u * 0.26f * shadowScale, h * 0.84f),
        size = Size(u * 0.52f * shadowScale, u * 0.085f * shadowScale)
    )

    withTransform({
        translate(top = liftY)
        rotate(sin(rig.secondary * 2f * PI).toFloat() * 5.5f, pivot = Offset(cx, h * 0.60f))
    }) {
        // Kicking joyful feet
        drawChubbyPaw(Offset(cx - u * 0.13f, h * 0.77f - jumpArc * u * 0.03f), u * 0.082f, u * 0.070f, -26f - jumpArc * 20f, u, showPads = true)
        drawChubbyPaw(Offset(cx + u * 0.13f, h * 0.77f - jumpArc * u * 0.03f), u * 0.082f, u * 0.070f, 26f + jumpArc * 20f, u, showPads = true)

        // Arms flung HIGH in victory cheer! \o/
        val cheerDeg = 28f + jumpArc * 38f
        drawChubbyPaw(Offset(cx - u * 0.25f, h * 0.53f - jumpArc * u * 0.07f), u * 0.068f, u * 0.11f, cheerDeg, u)
        drawChubbyPaw(Offset(cx + u * 0.25f, h * 0.53f - jumpArc * u * 0.07f), u * 0.068f, u * 0.11f, -cheerDeg, u)

        // Chubby mochi torso + dark shoulder band
        val bodyCy = h * 0.65f
        val bodyRx = u * 0.215f
        val bodyRy = u * 0.175f
        drawOval(
            brush = Brush.verticalGradient(listOf(PandaPalette.FurLight, PandaPalette.FurCream)),
            topLeft = Offset(cx - bodyRx, bodyCy - bodyRy),
            size = Size(bodyRx * 2f, bodyRy * 2f)
        )
        val band = Path().apply {
            moveTo(cx - bodyRx * 0.94f, bodyCy - bodyRy * 0.24f)
            quadraticTo(cx, bodyCy - bodyRy * 0.42f, cx + bodyRx * 0.94f, bodyCy - bodyRy * 0.24f)
            lineTo(cx + bodyRx * 0.80f, bodyCy - bodyRy * 0.96f)
            lineTo(cx - bodyRx * 0.80f, bodyCy - bodyRy * 0.96f)
            close()
        }
        drawPath(band, PandaPalette.DarkFur)
        drawOval(PandaPalette.Ink, Offset(cx - bodyRx, bodyCy - bodyRy), Size(bodyRx * 2f, bodyRy * 2f), style = stroke)

        // Joyful head with flopping ears & happy ^ ^ smiling eyes!
        val headCy = h * 0.41f
        val headRx = u * 0.245f
        val headRy = u * 0.20f
        drawPandaEar(Offset(cx - headRx * 0.78f, headCy - headRy * 0.76f), u * 0.068f, u * 0.064f, -26f - jumpArc * 16f, u)
        drawPandaEar(Offset(cx + headRx * 0.78f, headCy - headRy * 0.76f), u * 0.068f, u * 0.064f, 26f + jumpArc * 16f, u)

        drawMochiHeadBase(cx, headCy, headRx, headRy, u)
        drawCheekBlush(cx, headCy, headRx, headRy, alpha = 0.72f)
        drawPandaEyes(
            cx = cx,
            cy = headCy,
            rx = headRx,
            ry = headRy,
            unit = u,
            expression = EyeExpression.HAPPY_ARC,
            blinkAmount = 0f
        )
        drawPandaSnout(cx, headCy, headRx, headRy, u, mouthStyle = MouthStyle.HAPPY_OPEN, yFrac = 0.22f)
    }

    // Orbiting celebratory confetti stars!
    for (i in 0 until 6) {
        val angle = (rig.particle * 360f + i * 60f) * PI / 180.0
        val rx = u * 0.42f
        val ry = u * 0.36f
        val px = w * 0.5f + (rx * cos(angle)).toFloat()
        val py = h * 0.44f + (ry * sin(angle)).toFloat()
        val col = when (i % 3) {
            0 -> PandaPalette.GoldStar
            1 -> Color(0xFF58CC02)
            else -> Color(0xFF1CB0F6)
        }
        drawStorySparkle(Offset(px, py), u * 0.040f, col, u, outlined = false)
    }
}
