package com.example.ui.components

import androidx.compose.animation.core.LinearEasing
import androidx.compose.animation.core.RepeatMode
import androidx.compose.animation.core.animateFloat
import androidx.compose.animation.core.infiniteRepeatable
import androidx.compose.animation.core.keyframes
import androidx.compose.animation.core.rememberInfiniteTransition
import androidx.compose.animation.core.tween
import androidx.compose.foundation.Canvas
import androidx.compose.foundation.layout.size
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.key
import androidx.compose.ui.Modifier
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.dp
import com.example.ui.components.panda.PandaRigState
import com.example.ui.components.panda.drawChillGamingPanda
import com.example.ui.components.panda.drawCoolSunglassesPanda
import com.example.ui.components.panda.drawEatingBambooPanda
import com.example.ui.components.panda.drawHappyJumpPanda
import com.example.ui.components.panda.drawKungFuPanda
import com.example.ui.components.panda.drawNoHappyPanda
import com.example.ui.components.panda.drawPeekingCuriousPanda

/**
 * Articulated Duolingo-grade skeletal vector mascot for Poland Panda.
 * Every anatomical part (ears, mochi cheeks, eyelids, pupils, brows, paws, outfits, props, FX)
 * animates independently on C∞-continuous multi-channel 60fps phase clocks — zero reversal hitches!
 */
enum class PandaMood(val descriptionFa: String) {
    EATING_BAMBOO("پاندا در حال خوردن بامبو"),
    NO_HAPPY("پاندای ناراحت با کلاه"),
    COOL_SUNGLASSES("پاندای باحال با عینک آفتابی و هودی"),
    CHILL_GAMING("پاندای ریلکس لم‌داده روی بالش با گوشی"),
    KUNG_FU("پاندای کونگ‌فوکار آماده چالش"),
    PEEKING_CURIOUS("پاندای کنجکاو با کلاه"),
    HAPPY_JUMP("پاندای خوشحال در حال جشن گرفتن")
}

@Composable
fun AnimatedPolandPanda(
    mood: PandaMood,
    modifier: Modifier = Modifier,
    size: Dp = 140.dp
) {
    // Key by mood so mood transitions start cleanly at phase 0 with zero mid-cycle jump!
    key(mood) {
        val infinite = rememberInfiniteTransition(label = "panda_rig_${mood.name}")

        // All periodic phase clocks run linearly 0f..1f with RepeatMode.Restart so every
        // sin(2π·t), cos(2π·t), and sin(π·t) curve is mathematically seamless with ZERO double-bounce hitches!
        val breathe by infinite.animateFloat(
            initialValue = 0f,
            targetValue = 1f,
            animationSpec = infiniteRepeatable(
                animation = tween(durationMillis = 3600, easing = LinearEasing),
                repeatMode = RepeatMode.Restart
            ),
            label = "breathe"
        )

        val action by infinite.animateFloat(
            initialValue = 0f,
            targetValue = 1f,
            animationSpec = infiniteRepeatable(
                animation = tween(
                    durationMillis = when (mood) {
                        PandaMood.EATING_BAMBOO -> 960     // calm, natural bamboo munch & cheek puff
                        PandaMood.NO_HAPPY -> 1850         // full grumpy inflate-huff-deflate breath
                        PandaMood.COOL_SUNGLASSES -> 2600  // smooth swagger head-nod
                        PandaMood.CHILL_GAMING -> 580      // rhythmic alternating thumb button taps
                        PandaMood.KUNG_FU -> 1900          // snappy martial arts palm thrust & guard recovery
                        PandaMood.PEEKING_CURIOUS -> 3600  // soulful eye glance left/right + ear twitch
                        PandaMood.HAPPY_JUMP -> 880        // springy joyful celebration leap
                    },
                    easing = LinearEasing
                ),
                repeatMode = RepeatMode.Restart
            ),
            label = "action"
        )

        // Asynchronous secondary phase (prime-ish duration avoids mechanical looping)
        val secondary by infinite.animateFloat(
            initialValue = 0f,
            targetValue = 1f,
            animationSpec = infiniteRepeatable(
                animation = tween(durationMillis = 5300, easing = LinearEasing),
                repeatMode = RepeatMode.Restart
            ),
            label = "secondary"
        )

        // Lifelike Duolingo-style eyelid blink keyframes (open most of the time, crisp 180ms blink)
        val blink by infinite.animateFloat(
            initialValue = 0f,
            targetValue = 0f,
            animationSpec = infiniteRepeatable(
                animation = keyframes {
                    durationMillis = 3600
                    0f at 0
                    0f at 3050
                    1f at 3150
                    0f at 3270
                    0f at 3600
                },
                repeatMode = RepeatMode.Restart
            ),
            label = "blink"
        )

        // Continuous particle / glint / wind ribbon phase (0..1 linear)
        val particle by infinite.animateFloat(
            initialValue = 0f,
            targetValue = 1f,
            animationSpec = infiniteRepeatable(
                animation = tween(durationMillis = 2800, easing = LinearEasing),
                repeatMode = RepeatMode.Restart
            ),
            label = "particle"
        )

        val rig = PandaRigState(
            breathe = breathe,
            action = action,
            secondary = secondary,
            blink = blink,
            particle = particle
        )

        Canvas(
            modifier = modifier
                .size(size)
                .semantics { contentDescription = mood.descriptionFa }
        ) {
            when (mood) {
                PandaMood.EATING_BAMBOO -> drawEatingBambooPanda(rig)
                PandaMood.NO_HAPPY -> drawNoHappyPanda(rig)
                PandaMood.COOL_SUNGLASSES -> drawCoolSunglassesPanda(rig)
                PandaMood.CHILL_GAMING -> drawChillGamingPanda(rig)
                PandaMood.KUNG_FU -> drawKungFuPanda(rig)
                PandaMood.PEEKING_CURIOUS -> drawPeekingCuriousPanda(rig)
                PandaMood.HAPPY_JUMP -> drawHappyJumpPanda(rig)
            }
        }
    }
}
