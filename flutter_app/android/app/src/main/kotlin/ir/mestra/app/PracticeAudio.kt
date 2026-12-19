package ir.mestra.app

import android.Manifest
import android.content.Context
import android.content.pm.PackageManager
import android.media.AudioFormat
import android.media.AudioTrack
import android.media.AudioManager
import android.media.AudioRecord
import android.media.MediaRecorder
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import android.speech.tts.TextToSpeech
import android.speech.tts.UtteranceProgressListener
import io.flutter.plugin.common.MethodChannel
import java.io.ByteArrayOutputStream
import java.io.File
import java.util.Locale
import java.util.concurrent.atomic.AtomicBoolean

// Reference synthesis and microphone sampling are separate, explicitly requested operations.
// Only the synthetic prompt uses a temporary file. Microphone PCM stays in memory.
class PracticeAudio(private val context: Context, private val channel: MethodChannel) {
    private val ui = Handler(Looper.getMainLooper())
    private var playback: AudioTrack? = null
    private var engine: TextToSpeech? = null
    private var file: File? = null
    private var pending: MethodChannel.Result? = null
    @Volatile private var generation = 0
    @Volatile private var stop = false
    private val recording = AtomicBoolean()

    init {
        channel.setMethodCallHandler { call, result ->
            when (call.method) {
                "cancel" -> { cancel(); result.success(null) }
                "play" -> {
                    val pcm = call.argument<ByteArray>("pcm")
                    val rate = call.argument<Int>("rate") ?: 0
                    if (pending != null || pcm == null || pcm.size !in 2..1200000 || rate !in 8000..48000) {
                        result.error("invalid", null, null)
                    } else {
                        val id = ++generation
                        pending = result
                        try {
                            val track = AudioTrack(AudioManager.STREAM_MUSIC, rate, AudioFormat.CHANNEL_OUT_MONO,
                                AudioFormat.ENCODING_PCM_16BIT, pcm.size, AudioTrack.MODE_STATIC)
                            playback = track
                            check(track.write(pcm, 0, pcm.size) == pcm.size)
                            track.play()
                            ui.postDelayed({ finish(id, null) }, pcm.size * 500L / rate + 160)
                        } catch (_: Exception) { finish(id, null, "playback") }
                    }
                }
                "stop" -> { stop = true; result.success(null) }
                "reference", "capture" -> {
                    if (pending != null || recording.get()) {
                        result.error("busy", null, null)
                    } else {
                        val id = ++generation
                        pending = result
                        stop = false
                        ui.postDelayed({ if (id == generation) finish(id, null, "timeout") }, 15000)
                        try {
                            if (call.method == "reference") {
                                reference(id, call.argument<String>("text").orEmpty(),
                                    call.argument<String>("locale").orEmpty())
                            } else if (context.checkSelfPermission(Manifest.permission.RECORD_AUDIO) ==
                                PackageManager.PERMISSION_GRANTED) {
                                capture(id)
                            } else finish(id, null, "permission")
                        } catch (_: Exception) { finish(id, null, "unavailable") }
                    }
                }
                else -> result.notImplemented()
            }
        }
    }

    private fun finish(id: Int, value: Any?, error: String? = null) {
        if (id != generation) return
        generation++
        stop = true
        val reply = pending
        pending = null
        playback?.release()
        playback = null
        engine?.stop()
        engine?.shutdown()
        engine = null
        file?.delete()
        file = null
        if (error == null) reply?.success(value) else reply?.error(error, null, null)
    }

    fun cancel() = finish(generation, null, "cancelled")
    fun close() { cancel(); channel.setMethodCallHandler(null) }

    private fun reference(id: Int, text: String, locale: String) {
        val tag = Locale.forLanguageTag(locale.replace('_', '-'))
        if (text.isBlank() || text.length > 300 || tag.language.isEmpty()) {
            finish(id, null, "invalid")
            return
        }
        engine = TextToSpeech(context) { status ->
            ui.post {
                if (id != generation) return@post
                try {
                    val tts = checkNotNull(engine)
                    check(status == TextToSpeech.SUCCESS)
                    val voice = tts.voices.orEmpty().filter {
                        it.locale.language == tag.language && !it.isNetworkConnectionRequired &&
                            !it.features.orEmpty().contains("notInstalled")
                    }.maxByOrNull { it.quality + if (it.locale == tag) 1000 else 0 }
                    if (voice == null || tts.setVoice(voice) != TextToSpeech.SUCCESS) {
                        finish(id, null, "voice")
                        return@post
                    }
                    val output = File.createTempFile("lesson-", ".wav", context.cacheDir)
                    file = output
                    tts.setOnUtteranceProgressListener(object: UtteranceProgressListener() {
                        val pcm = ByteArrayOutputStream()
                        var rate = 0
                        override fun onStart(utteranceId: String) {}
                        override fun onBeginSynthesis(utteranceId: String, sampleRateInHz: Int,
                            audioFormat: Int, channelCount: Int) {
                            if (audioFormat == AudioFormat.ENCODING_PCM_16BIT && channelCount == 1)
                                rate = sampleRateInHz
                        }
                        override fun onAudioAvailable(utteranceId: String, audio: ByteArray) {
                            if (pcm.size() + audio.size <= 1200000) pcm.write(audio) else rate = 0
                        }
                        override fun onDone(utteranceId: String) {
                            ui.post {
                                if (pcm.size() == 0 || rate !in 8000..48000) finish(id, null, "voice")
                                else finish(id, mapOf("rate" to rate, "pcm" to pcm.toByteArray()))
                            }
                        }
                        @Deprecated("Android legacy TTS callback")
                        override fun onError(utteranceId: String) { ui.post { finish(id, null, "voice") } }
                    })
                    check(tts.synthesizeToFile(text, Bundle(), output, id.toString()) == TextToSpeech.SUCCESS)
                } catch (_: Exception) { finish(id, null, "voice") }
            }
        }
    }

    private fun capture(id: Int) {
        recording.set(true)
        Thread({
            var mic: AudioRecord? = null
            var data: ByteArray? = null
            try {
                val mono = AudioFormat.CHANNEL_IN_MONO
                val pcm = AudioFormat.ENCODING_PCM_16BIT
                val min = AudioRecord.getMinBufferSize(16000, mono, pcm)
                check(min > 0)
                val recorder = AudioRecord(MediaRecorder.AudioSource.VOICE_RECOGNITION,
                    16000, mono, pcm, maxOf(min, 16000))
                mic = recorder
                check(id == generation && !stop)
                recorder.startRecording()
                check(recorder.recordingState == AudioRecord.RECORDSTATE_RECORDING)
                val frame = ByteArray(1600)
                val out = ByteArrayOutputStream()
                while (id == generation && !stop && out.size() < 320000) {
                    val n = recorder.read(frame, 0, frame.size)
                    check(n > 0)
                    out.write(frame, 0, n)
                }
                recorder.stop()
                data = out.toByteArray()
            } catch (_: Exception) {
                // Return an explicit failed recording, never reuse the previous utterance.
            } finally {
                mic?.release()
                recording.set(false)
                ui.post {
                    if (data == null) finish(id, null, "mic") else finish(id, data)
                }
            }
        }, "lesson-capture").start()
    }
}
