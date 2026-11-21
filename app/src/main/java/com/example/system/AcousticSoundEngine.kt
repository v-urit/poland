package com.example.system

import android.media.AudioAttributes
import android.media.AudioFormat
import android.media.AudioTrack
import android.util.Log
import kotlinx.coroutines.CancellationException
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.SupervisorJob
import kotlinx.coroutines.cancel
import kotlinx.coroutines.currentCoroutineContext
import kotlinx.coroutines.delay
import kotlinx.coroutines.isActive
import kotlinx.coroutines.launch
import java.util.concurrent.atomic.AtomicInteger
import java.util.concurrent.atomic.AtomicReference
import kotlin.math.PI
import kotlin.math.abs
import kotlin.math.exp
import kotlin.math.sin
import kotlin.math.tanh

/**
 * Studio-quality acoustic instrument synthesizer (felt-marimba + celesta + warm room shimmer)
 * & reliable AudioTrack player for Poland.
 *
 * Key design & reliability guarantees:
 * - Warm, organic acoustic chimes (soft mallet transient, progressive harmonic rolloff, subtle chorus
 *   detune, and warm early-reflection room tail) — zero harsh synthetic beeps.
 * - Always respects `AudioTrack.getMinBufferSize(...)` and uses `MODE_STREAM` + `USAGE_MEDIA`.
 * - Normalizes & de-clicks neural PCM speech cleanly so every single word and sentence from A1 to C2
 *   has uniform clarity and loudness with zero clicks or premature cutoffs.
 */
class AcousticSoundEngine {

    private val sampleRate = 44100
    private val scope = CoroutineScope(SupervisorJob() + Dispatchers.IO)
    private val activeSfxCount = AtomicInteger(0)
    private val activeSpeechTrack = AtomicReference<AudioTrack?>(null)

    private data class AcousticNote(
        val freqHz: Double,
        val startSec: Double,
        val durationSec: Double,
        val gain: Double,
        val warmth: Double = 0.22,
        val sparkle: Double = 0.10,
        val decayRate: Double = 6.2,
        val chorusCents: Double = 0.0,
        val malletKnock: Double = 0.08
    )

    // --- Handcrafted Acoustic Sound Effects ---

    /**
     * Warm, lush, deeply satisfying Duolingo-inspired 2-step "ba-DING!" (Felt-Marimba -> Celesta Bloom).
     * Note 1: Soft warm E5 (+ gentle E4 body) wooden pickup.
     * Note 2: Sparkling, velvety E-major celesta/vibraphone bloom (B5 + G#5 + E5 + soft E6 shimmer)
     *         with delicate chorus warmth and silky room resonance.
     */
    internal val correctBuffer: ShortArray by lazy {
        renderAcoustic(
            totalDurationSec = 0.62,
            reverbMix = 0.18,
            notes = listOf(
                // Step 1: Cozy wooden pickup note (0ms)
                AcousticNote(659.25, 0.000, 0.18, gain = 0.44, warmth = 0.24, sparkle = 0.08, decayRate = 11.0, malletKnock = 0.11), // E5
                AcousticNote(329.63, 0.000, 0.14, gain = 0.16, warmth = 0.10, sparkle = 0.02, decayRate = 13.0, malletKnock = 0.04), // E4 warm body
                // Step 2: Lush ascending celesta/marimba bloom (82ms)
                AcousticNote(987.77, 0.082, 0.46, gain = 0.56, warmth = 0.20, sparkle = 0.14, decayRate = 5.4, chorusCents = 4.0, malletKnock = 0.09), // B5 hero bell
                AcousticNote(830.61, 0.084, 0.42, gain = 0.30, warmth = 0.16, sparkle = 0.08, decayRate = 6.2, chorusCents = 3.0, malletKnock = 0.04), // G#5 lush major 3rd
                AcousticNote(659.25, 0.082, 0.38, gain = 0.24, warmth = 0.14, sparkle = 0.04, decayRate = 6.8, malletKnock = 0.03), // E5 root cushion
                AcousticNote(1318.51, 0.086, 0.30, gain = 0.14, warmth = 0.08, sparkle = 0.12, decayRate = 8.5, chorusCents = 5.0, malletKnock = 0.02) // E6 silky sparkle
            )
        )
    }

    /**
     * Tasteful, unmistakable, warm acoustic descending wooden double-note (E4 -> C4).
     * Clearly audible on all phone/emulator speakers while staying warm and encouraging.
     */
    internal val wrongBuffer: ShortArray by lazy {
        renderAcoustic(
            totalDurationSec = 0.44,
            reverbMix = 0.10,
            notes = listOf(
                AcousticNote(329.63, 0.000, 0.16, gain = 0.54, warmth = 0.42, sparkle = 0.16, decayRate = 12.0, malletKnock = 0.14), // E4 muted wood
                AcousticNote(261.63, 0.115, 0.28, gain = 0.58, warmth = 0.46, sparkle = 0.18, decayRate = 8.8, malletKnock = 0.12),  // C4 descending drop
                AcousticNote(246.94, 0.115, 0.18, gain = 0.15, warmth = 0.22, sparkle = 0.06, decayRate = 13.0, malletKnock = 0.04)  // subtle minor tension
            )
        )
    }

    /**
     * Celebratory warm marimba & celesta fanfare when completing a lesson / 4/4 Mastery.
     */
    internal val masteryFanfareBuffer: ShortArray by lazy {
        renderAcoustic(
            totalDurationSec = 1.05,
            reverbMix = 0.22,
            notes = listOf(
                AcousticNote(523.25, 0.000, 0.42, gain = 0.38, warmth = 0.24, sparkle = 0.08, decayRate = 6.0, malletKnock = 0.09), // C5
                AcousticNote(659.25, 0.085, 0.44, gain = 0.42, warmth = 0.24, sparkle = 0.10, decayRate = 5.8, malletKnock = 0.09), // E5
                AcousticNote(783.99, 0.170, 0.48, gain = 0.46, warmth = 0.22, sparkle = 0.12, decayRate = 5.4, malletKnock = 0.09), // G5
                AcousticNote(1046.50, 0.265, 0.68, gain = 0.56, warmth = 0.20, sparkle = 0.16, decayRate = 4.2, chorusCents = 4.5, malletKnock = 0.08), // C6 hero
                AcousticNote(659.25, 0.268, 0.60, gain = 0.26, warmth = 0.16, sparkle = 0.06, decayRate = 4.8, chorusCents = 3.0, malletKnock = 0.03), // E5 chord
                AcousticNote(783.99, 0.268, 0.60, gain = 0.26, warmth = 0.16, sparkle = 0.08, decayRate = 4.8, chorusCents = 3.0, malletKnock = 0.03), // G5 chord
                AcousticNote(1567.98, 0.275, 0.44, gain = 0.14, warmth = 0.08, sparkle = 0.14, decayRate = 6.5, chorusCents = 5.0, malletKnock = 0.02) // G6 sparkle
            )
        )
    }

    /**
     * Crisp, joyful wooden kalimba/celesta pair-match ping (G5 -> C6).
     */
    internal val pairMatchBuffer: ShortArray by lazy {
        renderAcoustic(
            totalDurationSec = 0.32,
            reverbMix = 0.14,
            notes = listOf(
                AcousticNote(783.99, 0.000, 0.14, gain = 0.46, warmth = 0.22, sparkle = 0.10, decayRate = 13.0, malletKnock = 0.10), // G5
                AcousticNote(1046.50, 0.062, 0.24, gain = 0.54, warmth = 0.20, sparkle = 0.14, decayRate = 9.0, chorusCents = 3.5, malletKnock = 0.08) // C6
            )
        )
    }

    /**
     * Subtle, pleasant wooden bubble tap for interactive UI elements.
     */
    internal val softTapBuffer: ShortArray by lazy {
        val activeCount = (sampleRate * 0.042).toInt()
        val tailSamples = (sampleRate * 0.065).toInt()
        val out = ShortArray(activeCount + tailSamples)
        var phase = 0.0
        for (i in 0 until activeCount) {
            val t = i.toDouble() / sampleRate
            val freq = 520.0 + (t / 0.042) * 240.0
            phase += 2.0 * PI * freq / sampleRate
            val attack = (t / 0.003).coerceAtMost(1.0)
            val env = attack * exp(-t * 78.0)
            val sample = sin(phase) * env * 0.32
            out[i] = (tanh(sample) * Short.MAX_VALUE).toInt().toShort()
        }
        out
    }

    /**
     * Clean wooden clock tick for timed challenge countdown.
     */
    internal val tickBuffer: ShortArray by lazy {
        renderAcoustic(
            totalDurationSec = 0.09,
            reverbMix = 0.04,
            notes = listOf(
                AcousticNote(880.0, 0.000, 0.06, gain = 0.34, warmth = 0.18, sparkle = 0.10, decayRate = 45.0, malletKnock = 0.18)
            )
        )
    }

    fun playCorrect() = playAsync(correctBuffer)
    fun playWrong() = playAsync(wrongBuffer)
    fun playMasteryFanfare() = playAsync(masteryFanfareBuffer)
    fun playPairMatch() = playAsync(pairMatchBuffer)
    fun playSoftTap() = playAsync(softTapBuffer)
    fun playTickWarning() = playAsync(tickBuffer)

    private fun playAsync(pcm: ShortArray) {
        if (activeSfxCount.get() >= 4) return
        scope.launch {
            activeSfxCount.incrementAndGet()
            try {
                playPcmSamples(pcm, sampleRate)
            } finally {
                activeSfxCount.decrementAndGet()
            }
        }
    }

    private fun renderAcoustic(
        totalDurationSec: Double,
        reverbMix: Double,
        notes: List<AcousticNote>
    ): ShortArray {
        val activeSamples = (sampleRate * totalDurationSec).toInt().coerceAtLeast(1)
        val tailPadding = (sampleRate * 0.08).toInt()
        val dry = DoubleArray(activeSamples)

        for (n in notes) {
            val startIdx = (n.startSec * sampleRate).toInt().coerceAtLeast(0)
            val lenSamples = (n.durationSec * sampleRate).toInt()
            val endIdx = (startIdx + lenSamples).coerceAtMost(activeSamples)
            val attackSec = 0.0045
            val detuneRatio = if (n.chorusCents > 0.0) {
                Math.pow(2.0, n.chorusCents / 1200.0)
            } else {
                1.0
            }

            for (i in startIdx until endIdx) {
                val t = (i - startIdx).toDouble() / sampleRate
                val attack = (t / attackSec).coerceAtMost(1.0)
                val env = attack * exp(-t * n.decayRate)

                // Warm fundamental + optional lush chorus shimmer
                val fundamental = if (detuneRatio != 1.0) {
                    (sin(2.0 * PI * n.freqHz * t) * 0.72) +
                        (sin(2.0 * PI * (n.freqHz * detuneRatio) * t) * 0.14) +
                        (sin(2.0 * PI * (n.freqHz / detuneRatio) * t) * 0.14)
                } else {
                    sin(2.0 * PI * n.freqHz * t)
                }

                // Natural acoustic overtone decay (upper partials fade faster like real wood/celesta)
                val second = sin(2.0 * PI * (n.freqHz * 2.0) * t) * n.warmth * exp(-t * (n.decayRate * 1.45))
                val third = sin(2.0 * PI * (n.freqHz * 3.0) * t) * n.sparkle * exp(-t * (n.decayRate * 2.4))
                val fourth = sin(2.0 * PI * (n.freqHz * 4.0) * t) * (n.sparkle * 0.45) * exp(-t * (n.decayRate * 3.2))

                // Soft wooden felt mallet transient (very short 7ms organic thump)
                val mallet = if (n.malletKnock > 0.0 && t < 0.014) {
                    sin(2.0 * PI * (n.freqHz * 1.5) * t) * exp(-t * 320.0) * n.malletKnock
                } else {
                    0.0
                }

                dry[i] += ((fundamental + second + third + fourth) * env + mallet) * n.gain
            }
        }

        // Subtle warm studio room early reflections (26ms & 54ms)
        val tap1 = (sampleRate * 0.026).toInt()
        val tap2 = (sampleRate * 0.054).toInt()
        val pcm = ShortArray(activeSamples + tailPadding)
        for (i in 0 until activeSamples) {
            var sample = dry[i]
            if (reverbMix > 0.0) {
                if (i >= tap1) sample += dry[i - tap1] * (reverbMix * 0.75)
                if (i >= tap2) sample += dry[i - tap2] * (reverbMix * 0.42)
            }
            // Smooth 12ms end fade to guarantee zero end click
            val rem = activeSamples - 1 - i
            if (rem < 520) {
                sample *= (rem.toDouble() / 520.0)
            }
            val limited = tanh(sample * 0.94)
            pcm[i] = (limited * Short.MAX_VALUE).toInt()
                .coerceIn(Short.MIN_VALUE.toInt(), Short.MAX_VALUE.toInt())
                .toShort()
        }
        return pcm
    }

    fun stopSpeech() {
        val previous = activeSpeechTrack.getAndSet(null) ?: return
        try {
            if (previous.state == AudioTrack.STATE_INITIALIZED) {
                previous.pause()
                previous.flush()
                previous.stop()
            }
            previous.release()
        } catch (_: Exception) {
        }
    }

    /**
     * Applies consistent studio loudness leveling + click-free 6ms fade-in / 10ms fade-out
     * so every spoken word and sentence has identical clarity and volume with zero edge pops.
     */
    internal fun normalizeAndDeClickPcm16(rawPcm16Mono: ByteArray, pcmSampleRate: Int): ByteArray {
        val validByteLen = rawPcm16Mono.size and -2
        val sampleCount = validByteLen / 2
        if (sampleCount < 16) return rawPcm16Mono

        var peak = 0
        for (i in 0 until sampleCount) {
            val lo = rawPcm16Mono[i * 2].toInt() and 0xFF
            val hi = rawPcm16Mono[i * 2 + 1].toInt()
            val sample = (hi shl 8) or lo
            val absVal = abs(sample)
            if (absVal > peak) peak = absVal
        }
        val gain = if (peak > 400) {
            (26800.0 / peak.toDouble()).coerceIn(0.65, 2.4)
        } else {
            1.0
        }

        val fadeInSamples = ((pcmSampleRate * 0.006).toInt()).coerceIn(1, sampleCount / 4)
        val fadeOutSamples = ((pcmSampleRate * 0.010).toInt()).coerceIn(1, sampleCount / 4)
        val out = ByteArray(validByteLen)

        for (i in 0 until sampleCount) {
            val lo = rawPcm16Mono[i * 2].toInt() and 0xFF
            val hi = rawPcm16Mono[i * 2 + 1].toInt()
            val rawSample = ((hi shl 8) or lo).toShort().toDouble()

            var env = 1.0
            if (i < fadeInSamples) {
                env = i.toDouble() / fadeInSamples.toDouble()
            } else if (i >= sampleCount - fadeOutSamples) {
                env = (sampleCount - 1 - i).toDouble() / fadeOutSamples.toDouble()
            }

            val scaled = (rawSample * gain * env) / Short.MAX_VALUE.toDouble()
            val limited = tanh(scaled * 1.02)
            val clamped = (limited * Short.MAX_VALUE)
                .toInt()
                .coerceIn(Short.MIN_VALUE.toInt(), Short.MAX_VALUE.toInt())
            out[i * 2] = (clamped and 0xFF).toByte()
            out[i * 2 + 1] = ((clamped shr 8) and 0xFF).toByte()
        }
        return out
    }

    /**
     * Streams 16-bit mono PCM speech completely to the end without premature cutoff,
     * and cancels immediately if [stopSpeech] or coroutine cancellation occurs.
     */
    suspend fun playRawPcmBytes(rawPcm16Mono: ByteArray, pcmSampleRate: Int = 24000): Boolean {
        if (rawPcm16Mono.size < 4) return false
        stopSpeech()

        // Safely strip 44-byte RIFF/WAV header if returned in WAV container format
        val pcmOnly = if (
            rawPcm16Mono.size > 44 &&
            rawPcm16Mono[0] == 'R'.code.toByte() &&
            rawPcm16Mono[1] == 'I'.code.toByte() &&
            rawPcm16Mono[2] == 'F'.code.toByte() &&
            rawPcm16Mono[3] == 'F'.code.toByte()
        ) {
            rawPcm16Mono.copyOfRange(44, rawPcm16Mono.size)
        } else {
            rawPcm16Mono
        }

        val processedPcm = normalizeAndDeClickPcm16(pcmOnly, pcmSampleRate)
        val validByteLen = processedPcm.size and -2
        val tailSilenceBytes = ((pcmSampleRate * 0.14).toInt() * 2) and -2
        val totalFrames = (validByteLen + tailSilenceBytes) / 2
        val expectedDurationMs = ((totalFrames.toDouble() / pcmSampleRate) * 1000.0).toLong().coerceIn(120L, 25000L)

        var track: AudioTrack? = null
        try {
            val attrs = AudioAttributes.Builder()
                .setUsage(AudioAttributes.USAGE_MEDIA)
                .setContentType(AudioAttributes.CONTENT_TYPE_SPEECH)
                .build()
            val format = AudioFormat.Builder()
                .setEncoding(AudioFormat.ENCODING_PCM_16BIT)
                .setSampleRate(pcmSampleRate)
                .setChannelMask(AudioFormat.CHANNEL_OUT_MONO)
                .build()
            val minBuf = AudioTrack.getMinBufferSize(
                pcmSampleRate,
                AudioFormat.CHANNEL_OUT_MONO,
                AudioFormat.ENCODING_PCM_16BIT
            )
            if (minBuf <= 0) {
                Log.w("AcousticSound", "Invalid minBuf=$minBuf for rate=$pcmSampleRate")
                return false
            }
            val bufferBytes = maxOf(minBuf * 2, 8192) and -2

            track = AudioTrack.Builder()
                .setAudioAttributes(attrs)
                .setAudioFormat(format)
                .setBufferSizeInBytes(bufferBytes)
                .setTransferMode(AudioTrack.MODE_STREAM)
                .build()

            if (track.state != AudioTrack.STATE_INITIALIZED) {
                Log.w("AcousticSound", "Speech AudioTrack failed to initialize")
                return false
            }

            activeSpeechTrack.set(track)
            track.setVolume(1.0f)

            // Non-blocking pre-fill before play() avoids both HAL underruns and pre-play write deadlocks
            val chunkBytes = 4096
            var offset = 0
            val initialChunk = minOf(bufferBytes / 2, validByteLen) and -2
            if (initialChunk > 0) {
                val w = track.write(processedPcm, 0, initialChunk, AudioTrack.WRITE_NON_BLOCKING)
                if (w > 0) offset += w
            }

            val startWallMs = System.currentTimeMillis()
            track.play()

            while (offset < validByteLen && currentCoroutineContext().isActive) {
                val toWrite = minOf(chunkBytes, validByteLen - offset)
                val written = track.write(processedPcm, offset, toWrite, AudioTrack.WRITE_BLOCKING)
                if (written <= 0) break
                offset += written
            }

            if (currentCoroutineContext().isActive && tailSilenceBytes > 0) {
                val silence = ByteArray(minOf(chunkBytes, tailSilenceBytes))
                var rem = tailSilenceBytes
                while (rem > 0 && currentCoroutineContext().isActive) {
                    val toWrite = minOf(silence.size, rem)
                    val written = track.write(silence, 0, toWrite, AudioTrack.WRITE_BLOCKING)
                    if (written <= 0) break
                    rem -= written
                }
            }

            val deadlineMs = startWallMs + expectedDurationMs + 220L
            while (currentCoroutineContext().isActive && System.currentTimeMillis() < deadlineMs) {
                val headPos = try {
                    track.playbackHeadPosition
                } catch (_: Exception) {
                    totalFrames
                }
                if (headPos >= totalFrames - (pcmSampleRate / 25)) break
                delay(24L)
            }
            return true
        } catch (ce: CancellationException) {
            throw ce
        } catch (e: Exception) {
            Log.w("AcousticSound", "Speech PCM playback error: ${e.message}")
            return false
        } finally {
            activeSpeechTrack.compareAndSet(track, null)
            try {
                if (track != null && track.state == AudioTrack.STATE_INITIALIZED) {
                    track.stop()
                }
                track?.release()
            } catch (_: Exception) {
            }
        }
    }

    private suspend fun playPcmSamples(samples: ShortArray, rate: Int) {
        if (samples.isEmpty()) return
        var track: AudioTrack? = null
        try {
            val attrs = AudioAttributes.Builder()
                .setUsage(AudioAttributes.USAGE_MEDIA)
                .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
                .build()
            val format = AudioFormat.Builder()
                .setEncoding(AudioFormat.ENCODING_PCM_16BIT)
                .setSampleRate(rate)
                .setChannelMask(AudioFormat.CHANNEL_OUT_MONO)
                .build()
            val minBuf = AudioTrack.getMinBufferSize(
                rate,
                AudioFormat.CHANNEL_OUT_MONO,
                AudioFormat.ENCODING_PCM_16BIT
            )
            if (minBuf <= 0) return

            val byteLen = samples.size * 2
            val bufferBytes = maxOf(minBuf * 2, byteLen.coerceAtMost(16384), 8192) and -2

            track = AudioTrack.Builder()
                .setAudioAttributes(attrs)
                .setAudioFormat(format)
                .setBufferSizeInBytes(bufferBytes)
                .setTransferMode(AudioTrack.MODE_STREAM)
                .build()

            if (track.state != AudioTrack.STATE_INITIALIZED) {
                Log.w("AcousticSound", "SFX AudioTrack failed to initialize")
                return
            }

            track.setVolume(1.0f)

            // Non-blocking pre-fill before play() avoids pre-play write deadlocks and HAL underruns
            var offset = 0
            val initialShorts = minOf(bufferBytes / 4, samples.size)
            if (initialShorts > 0) {
                val w = track.write(samples, 0, initialShorts, AudioTrack.WRITE_NON_BLOCKING)
                if (w > 0) offset += w
            }

            val startWallMs = System.currentTimeMillis()
            track.play()

            val chunkShorts = 2048
            while (offset < samples.size && currentCoroutineContext().isActive) {
                val count = minOf(chunkShorts, samples.size - offset)
                val written = track.write(samples, offset, count, AudioTrack.WRITE_BLOCKING)
                if (written <= 0) break
                offset += written
            }

            val totalDurationMs = ((samples.size.toDouble() / rate) * 1000.0).toLong() + 90L
            val remaining = (startWallMs + totalDurationMs) - System.currentTimeMillis()
            if (remaining > 0L) {
                delay(remaining)
            }
        } catch (ce: CancellationException) {
            throw ce
        } catch (e: Exception) {
            Log.w("AcousticSound", "SFX playback error: ${e.message}")
        } finally {
            try {
                if (track != null && track.state == AudioTrack.STATE_INITIALIZED) {
                    track.stop()
                }
                track?.release()
            } catch (_: Exception) {
            }
        }
    }

    fun release() {
        stopSpeech()
        scope.cancel()
    }
}
