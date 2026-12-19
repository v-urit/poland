package ir.mestra.app

import android.Manifest
import android.content.Context
import android.content.pm.PackageManager
import android.content.res.AssetManager
import android.media.AudioFormat
import android.media.AudioRecord
import android.media.MediaRecorder
import android.os.Handler
import android.os.Looper
import io.flutter.plugin.common.MethodChannel
import org.json.JSONArray
import java.util.concurrent.atomic.AtomicBoolean

// Only private debug builds contain the optional native recognizer and language packs.
class OfflineReader(private val context: Context, private val channel: MethodChannel) {
    private external fun openReader(assets: AssetManager, pack: String, tag: String): Long
    private external fun feed(reader: Long, input: ShortArray, size: Int): ByteArray?
    private external fun closeReader(reader: Long)
    private val ready = runCatching { System.loadLibrary("mestra_asr") }.isSuccess
    private val packs = mapOf("en" to "en-es-it-pt", "es" to "en-es-it-pt", "ru" to "en-ru-uk",
        "fr" to "fr-de", "de" to "fr-de", "tr" to "tr-az", "ar" to "ar", "hy" to "ka-hy", "zh" to "zh")
    private val main = Handler(Looper.getMainLooper())
    private val busy = AtomicBoolean()
    @Volatile private var stop = false
    @Volatile private var generation = 0

    fun cancel() { generation++; stop = true }

    init {
        channel.setMethodCallHandler { call, result ->
            when (call.method) {
                "available" -> result.success(ready)
                "cancel" -> { cancel(); result.success(null) }
                "stop" -> { stop = true; result.success(null) }
                "start" -> {
                    val lang = call.argument<String>("lang") ?: ""
                    val pack = packs[lang]
                    val id = call.argument<Int>("id")
                    if (!ready || pack == null || id == null ||
                        context.checkSelfPermission(Manifest.permission.RECORD_AUDIO) != PackageManager.PERMISSION_GRANTED ||
                        !busy.compareAndSet(false, true)) {
                        result.error("unavailable", null, null)
                    } else {
                        stop = false
                        val token = ++generation
                        Thread({
                            fun notify(kind: String, value: String = "") {
                                main.post {
                                    if (generation == token) channel.invokeMethod(kind, mapOf("id" to id, "text" to value))
                                }
                            }
                            var handle = 0L
                            var mic: AudioRecord? = null
                            var outcome = "error"
                            var finalText = ""
                            try {
                                handle = openReader(context.assets, pack, if (lang == "zh") "zh-Hans" else lang)
                                check(handle != 0L && !stop)
                                val mono = AudioFormat.CHANNEL_IN_MONO
                                val pcm = AudioFormat.ENCODING_PCM_16BIT
                                val buffer = AudioRecord.getMinBufferSize(16000, mono, pcm)
                                check(buffer > 0)
                                val recorder = AudioRecord(MediaRecorder.AudioSource.VOICE_RECOGNITION,
                                    16000, mono, pcm, maxOf(buffer, 32000))
                                mic = recorder
                                check(!stop)
                                recorder.startRecording()
                                check(recorder.recordingState == AudioRecord.RECORDSTATE_RECORDING)
                                notify("listening")
                                val raw = ShortArray(1600)
                                val committed = mutableListOf<String>()
                                val sep = if (lang == "zh") "" else " "
                                fun words(array: JSONArray?): List<String> {
                                    if (array == null) return emptyList()
                                    return (0 until array.length()).map { array.getJSONObject(it).getString("text").trim() }
                                }
                                fun decode(n: Int) {
                                    val events = JSONArray(String(checkNotNull(feed(handle, raw, n)), Charsets.UTF_8))
                                    for (i in 0 until events.length()) {
                                        val e = events.getJSONObject(i)
                                        when (e.getString("type")) {
                                            "commit", "replace" -> {
                                                if (e.getString("type") == "replace") committed.clear()
                                                committed.addAll(words(e.optJSONArray("words")))
                                                notify("partial", committed.joinToString(sep))
                                            }
                                            "partial" -> notify("partial", (committed + words(e.optJSONArray("open")) +
                                                words(e.optJSONArray("tail"))).joinToString(sep))
                                        }
                                    }
                                }
                                var count = 0
                                while (!stop && count < 16000 * 18) {
                                    val n = recorder.read(raw, 0, raw.size)
                                    check(n > 0)
                                    count += n
                                    decode(n)
                                }
                                recorder.stop()
                                if (token == generation) {
                                    decode(0)
                                    finalText = committed.joinToString(sep)
                                    outcome = "final"
                                }
                            } catch (_: Exception) {
                                outcome = "error"
                            } finally {
                                mic?.release()
                                if (handle != 0L) closeReader(handle)
                                busy.set(false)
                                notify(outcome, finalText)
                            }
                        }, "mestra-speech").start()
                        result.success(null)
                    }
                }
                else -> result.notImplemented()
            }
        }
    }
}
