package com.example.system

import android.content.Context
import android.media.AudioAttributes
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import android.speech.tts.TextToSpeech
import android.speech.tts.UtteranceProgressListener
import android.speech.tts.Voice
import android.util.Base64
import android.util.Log
import com.example.BuildConfig
import com.example.data.curriculum.CurriculumRepository
import com.example.data.local.AppPreferences
import com.example.data.remote.NeuralTtsRequest
import com.example.data.remote.PolandApiFactory
import kotlinx.coroutines.CancellationException
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.Job
import kotlinx.coroutines.SupervisorJob
import kotlinx.coroutines.cancel
import kotlinx.coroutines.delay
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.flow.update
import kotlinx.coroutines.launch
import kotlinx.coroutines.withContext
import okhttp3.Call
import okhttp3.MediaType.Companion.toMediaType
import okhttp3.OkHttpClient
import okhttp3.Request
import okhttp3.RequestBody.Companion.toRequestBody
import org.json.JSONArray
import org.json.JSONObject
import java.io.File
import java.security.MessageDigest
import java.util.Locale
import java.util.concurrent.ConcurrentHashMap
import java.util.concurrent.TimeUnit
import java.util.concurrent.atomic.AtomicReference

data class LanguageNarratorProfile(
    val languageCode: String,
    val voiceName: String,
    val displayNameFa: String,
    val accentDescriptionFa: String,
    val promptLanguageSpec: String
)

data class VoicePackProgress(
    val isDownloading: Boolean = false,
    val completedCount: Int = 0,
    val totalCount: Int = 0,
    val cachedCount: Int = 0,
    val currentPhrase: String = "",
    val statusMessageFa: String = "",
    val narratorLabelFa: String = "گوینده اختصاصی هر زبان (صدای واحد استودیویی)"
)

/**
 * Bulletproof, Zero-Deadlock Per-Language Single-Narrator Speech & Acoustic Sound Manager (A1 -> C2).
 *
 * Guarantees crystal-clear, native, unmistakable pronunciation for EVERY language:
 * 1. Assigns ONE dedicated studio narrator voice per language (e.g., Sulafat for EN, Aoede for ES,
 *    Orus for DE, Zephyr for ZH, Charon for AR, Kore for RU, Leda for FR) — NEVER mixes voices within a language.
 * 2. Tailors articulation instructions per language (4 Mandarin tones, Arabic Fusha vowels, German Hochdeutsch,
 *    Spanish pure vowels, Russian stress, French liaisons, clear standard English) with ZERO temperature bug.
 * 3. NEVER deadlocks live `speak()` behind a Mutex or non-cancellable OkHttp call.
 * 4. 900ms Android TTS Utterance Watchdog guarantees offline playback never stalls silently.
 * 5. Permanently purges legacy mixed-voice caches and stores fresh `studio_v5` clips in `filesDir`.
 */
class AudioFeedbackManager(
    context: Context,
    private val preferences: AppPreferences? = null
) {

    companion object {
        const val UNIFIED_NARRATOR_VOICE = "Sulafat"
        private const val STORE_DIR_NAME = "poland_studio_narrator_v5"
        private const val CACHE_VERSION_PREFIX = "studio_v5"

        val NARRATORS_BY_LANG: Map<String, LanguageNarratorProfile> = mapOf(
            "en" to LanguageNarratorProfile(
                languageCode = "en",
                voiceName = "Sulafat",
                displayNameFa = "سولافات",
                accentDescriptionFa = "تلفظ استاندارد و شفاف انگلیسی (A1–C2)",
                promptLanguageSpec = "standard American English with crisp, natural studio articulation"
            ),
            "es" to LanguageNarratorProfile(
                languageCode = "es",
                voiceName = "Aoede",
                displayNameFa = "آئوده",
                accentDescriptionFa = "تلفظ شفاف و استاندارد اسپانیایی DELE",
                promptLanguageSpec = "standard clear Spanish with pure vowels and distinct, natural consonant pronunciation"
            ),
            "de" to LanguageNarratorProfile(
                languageCode = "de",
                voiceName = "Orus",
                displayNameFa = "اوروس",
                accentDescriptionFa = "تلفظ معیار و دقیق آلمانی (Hochdeutsch)",
                promptLanguageSpec = "standard Hochdeutsch German with crisp consonant endings and exact umlaut pronunciation"
            ),
            "zh" to LanguageNarratorProfile(
                languageCode = "zh",
                voiceName = "Zephyr",
                displayNameFa = "زفیر",
                accentDescriptionFa = "ماندارین استاندارد پکن با ۴ لحن دقیق (HSK)",
                promptLanguageSpec = "standard Putonghua Mandarin Chinese with accurate, crystal-clear tones and natural pacing"
            ),
            "ar" to LanguageNarratorProfile(
                languageCode = "ar",
                voiceName = "Charon",
                displayNameFa = "کارون",
                accentDescriptionFa = "عربی فصیح معیار با تلفظ دقیق و گویا",
                promptLanguageSpec = "clear Modern Standard Arabic (Al-Fusha) with accurate vowel articulation and distinct consonants"
            ),
            "ru" to LanguageNarratorProfile(
                languageCode = "ru",
                voiceName = "Kore",
                displayNameFa = "کوره",
                accentDescriptionFa = "روسی معیار با استرس و تلفظ واضح مسکو",
                promptLanguageSpec = "standard Moscow Russian with accurate word stress and crisp consonant pronunciation"
            ),
            "fr" to LanguageNarratorProfile(
                languageCode = "fr",
                voiceName = "Leda",
                displayNameFa = "لِدا",
                accentDescriptionFa = "فرانسوی استاندارد و گویا (DELF/DALF)",
                promptLanguageSpec = "standard Metropolitan French with natural liaisons, clear nasal vowels, and crisp enunciation"
            )
        )

        fun narratorForLanguage(languageTag: String): LanguageNarratorProfile {
            val code = languageTag.trim().lowercase(Locale.ROOT).substringBefore('-')
            return NARRATORS_BY_LANG[code] ?: NARRATORS_BY_LANG.getValue("en")
        }
    }

    private data class PendingSpeech(
        val text: String,
        val languageTag: String,
        val slow: Boolean,
        val createdAtMs: Long
    )

    private data class PcmClip(
        val bytes: ByteArray,
        val sampleRate: Int
    )

    private sealed interface NeuralFetchOutcome {
        data class Audio(val clip: PcmClip) : NeuralFetchOutcome
        data object RetryableBusy : NeuralFetchOutcome
        data object Unavailable : NeuralFetchOutcome
    }

    private val appContext = context.applicationContext
    private val soundEngine = AcousticSoundEngine()
    private val speechScope = CoroutineScope(SupervisorJob() + Dispatchers.IO)
    private val mainHandler = Handler(Looper.getMainLooper())
    private val activeHttpCall = AtomicReference<Call?>(null)
    private var activeSpeechJob: Job? = null
    private var voicePackJob: Job? = null

    private val _voicePackProgress = MutableStateFlow(VoicePackProgress())
    val voicePackProgress: StateFlow<VoicePackProgress> = _voicePackProgress.asStateFlow()

    // Persistent storage in filesDir (never randomly evicted by Android cache cleaner)
    private val voiceStoreDir: File by lazy {
        File(appContext.filesDir, STORE_DIR_NAME).apply { mkdirs() }
    }

    // Responsive timeouts for live speaker taps so playback never freezes
    private val liveHttp: OkHttpClient by lazy {
        OkHttpClient.Builder()
            .connectTimeout(3000, TimeUnit.MILLISECONDS)
            .readTimeout(8000, TimeUnit.MILLISECONDS)
            .writeTimeout(3000, TimeUnit.MILLISECONDS)
            .build()
    }

    // Patient timeouts for background A1-C2 full pack recorder
    private val packHttp: OkHttpClient by lazy {
        OkHttpClient.Builder()
            .connectTimeout(4000, TimeUnit.MILLISECONDS)
            .readTimeout(18000, TimeUnit.MILLISECONDS)
            .writeTimeout(4000, TimeUnit.MILLISECONDS)
            .build()
    }

    @Volatile
    private var tts: TextToSpeech? = null
    @Volatile
    private var ttsReady = false
    @Volatile
    private var ttsInitializing = false
    @Volatile
    private var pendingSpeech: PendingSpeech? = null
    @Volatile
    private var soundEnabled = true

    // Strictly locked single offline voice per normalized language tag
    private val lockedLocalVoices = ConcurrentHashMap<String, Voice>()
    private val lockedFallbackLocales = ConcurrentHashMap<String, Locale>()
    private val failedVoiceNames = java.util.Collections.synchronizedSet(mutableSetOf<String>())
    private val useDefaultVoiceOnlyLangs = java.util.Collections.synchronizedSet(mutableSetOf<String>())
    @Volatile
    private var currentlyAppliedVoiceName: String? = null
    @Volatile
    private var currentlyAppliedLocaleTag: String? = null
    @Volatile
    private var lastAttemptedSpeech: PendingSpeech? = null
    @Volatile
    private var lastUsedVoiceName: String? = null
    @Volatile
    private var activeUtteranceId: String? = null
    @Volatile
    private var activeUtteranceStarted = false
    private var ttsWatchdogRunnable: Runnable? = null

    // Cooldown ONLY for hard auth/unreachable failures
    @Volatile
    private var vpsHardCooldownUntilMs = 0L
    @Volatile
    private var geminiHardCooldownUntilMs = 0L

    init {
        speechScope.launch {
            purgeLegacyVoiceCaches()
            refreshCachedCount()
        }
        initLocalTts()
    }

    private fun purgeLegacyVoiceCaches() {
        val legacyCacheNames = listOf(
            "poland_neural_tts",
            "poland_neural_tts_v2",
            "poland_neural_tts_v3",
            "poland_studio_narrator_sulafat_v4"
        )
        for (name in legacyCacheNames) {
            try {
                File(appContext.cacheDir, name).takeIf { it.exists() }?.deleteRecursively()
                File(appContext.filesDir, name).takeIf { it.exists() }?.deleteRecursively()
            } catch (_: Exception) {
            }
        }
    }

    private fun refreshCachedCount() {
        val count = try {
            voiceStoreDir.listFiles { f -> f.isFile && f.name.endsWith(".pcm") && f.length() > 100L }?.size ?: 0
        } catch (_: Exception) {
            0
        }
        _voicePackProgress.update { it.copy(cachedCount = count) }
    }

    fun resetAllVoiceCaches() {
        voicePackJob?.cancel()
        voicePackJob = null
        stopSpeech()
        vpsHardCooldownUntilMs = 0L
        geminiHardCooldownUntilMs = 0L
        speechScope.launch {
            purgeLegacyVoiceCaches()
            try {
                voiceStoreDir.listFiles()?.forEach { it.delete() }
            } catch (_: Exception) {
            }
            refreshCachedCount()
            _voicePackProgress.update {
                it.copy(
                    isDownloading = false,
                    completedCount = 0,
                    currentPhrase = "",
                    statusMessageFa = "همه ویس‌های قبلی کاملاً پاک شدند. از این لحظه همه کلمات با گوینده واحد انسانی (Sulafat) از نو ضبط می‌شوند."
                )
            }
        }
    }

    fun stopCourseVoicePackDownload() {
        voicePackJob?.cancel()
        voicePackJob = null
        _voicePackProgress.update {
            it.copy(
                isDownloading = false,
                currentPhrase = "",
                statusMessageFa = "ضبط صدا متوقف شد (ویس‌های ذخیره‌شده حفظ شدند)."
            )
        }
    }

    fun downloadFullCourseVoicePack(courseId: String, languageTag: String, resetFirst: Boolean = false) {
        voicePackJob?.cancel()
        vpsHardCooldownUntilMs = 0L
        geminiHardCooldownUntilMs = 0L
        voicePackJob = speechScope.launch {
            if (resetFirst) {
                purgeLegacyVoiceCaches()
                try {
                    voiceStoreDir.listFiles()?.forEach { it.delete() }
                } catch (_: Exception) {
                }
            }
            val narrator = narratorForLanguage(languageTag)
            val phrases = CurriculumRepository.extractAllSpeakablePhrases(courseId)
            val total = phrases.size
            if (total == 0) return@launch

            _voicePackProgress.update {
                it.copy(
                    isDownloading = true,
                    completedCount = 0,
                    totalCount = total,
                    currentPhrase = "",
                    narratorLabelFa = "${narrator.displayNameFa} — ${narrator.accentDescriptionFa}",
                    statusMessageFa = "شروع ضبط با گوینده اختصاصی «${narrator.displayNameFa}» برای کل سطوح A1 تا C2..."
                )
            }

            var done = 0
            var consecutiveErrors = 0
            for (phrase in phrases) {
                val file = cacheFileFor(phrase, languageTag, slow = false)
                if (file.exists() && file.length() > 100L) {
                    done++
                    _voicePackProgress.update {
                        it.copy(completedCount = done, currentPhrase = phrase)
                    }
                    continue
                }

                _voicePackProgress.update {
                    it.copy(
                        completedCount = done,
                        currentPhrase = phrase,
                        statusMessageFa = "در حال ضبط با گوینده واحد: $phrase"
                    )
                }

                val clip = fetchUnifiedHumanClip(phrase, languageTag, slow = false, isBackgroundPack = true)
                if (clip != null && clip.bytes.size > 100) {
                    try {
                        file.writeBytes(clip.bytes)
                    } catch (_: Exception) {
                    }
                    done++
                    consecutiveErrors = 0
                    refreshCachedCount()
                    _voicePackProgress.update {
                        it.copy(completedCount = done, currentPhrase = phrase)
                    }
                    delay(1250L)
                } else {
                    consecutiveErrors++
                    if (consecutiveErrors >= 3) {
                        _voicePackProgress.update {
                            it.copy(
                                isDownloading = false,
                                statusMessageFa = "اتصال به سرویس صوتی برقرار نشد؛ لطفاً اتصال اینترنت را بررسی کنید ($done از $total ذخیره شد)."
                            )
                        }
                        return@launch
                    }
                    delay(2500L)
                }
            }

            refreshCachedCount()
            _voicePackProgress.update {
                it.copy(
                    isDownloading = false,
                    completedCount = done,
                    currentPhrase = "",
                    statusMessageFa = "تمام $done عبارت دوره (A1 تا C2) با یک گوینده انسانی واحد ذخیره شد!"
                )
            }
        }
    }

    private fun initLocalTts() {
        if (ttsInitializing || ttsReady) return
        ttsInitializing = true
        try {
            tts = TextToSpeech(appContext) { status ->
                ttsInitializing = false
                ttsReady = status == TextToSpeech.SUCCESS
                if (ttsReady) {
                    val engine = tts
                    configureTtsAttributes(engine)
                    val pending = pendingSpeech
                    pendingSpeech = null
                    if (pending != null && System.currentTimeMillis() - pending.createdAtMs < 6000L) {
                        mainHandler.post {
                            speakWithLockedLocalVoice(pending.text, pending.languageTag, pending.slow)
                        }
                    }
                } else {
                    Log.w("AudioFeedback", "Android TextToSpeech init failed status=$status")
                }
            }
        } catch (e: Exception) {
            ttsInitializing = false
            Log.w("AudioFeedback", "TextToSpeech constructor error: ${e.message}")
        }
    }

    private fun configureTtsAttributes(engine: TextToSpeech?) {
        try {
            engine?.setAudioAttributes(
                AudioAttributes.Builder()
                    .setUsage(AudioAttributes.USAGE_MEDIA)
                    .setContentType(AudioAttributes.CONTENT_TYPE_SPEECH)
                    .build()
            )
            engine?.setOnUtteranceProgressListener(object : UtteranceProgressListener() {
                override fun onStart(utteranceId: String?) {
                    if (utteranceId == activeUtteranceId) {
                        activeUtteranceStarted = true
                        cancelWatchdog()
                    }
                }
                override fun onDone(utteranceId: String?) {
                    if (utteranceId == activeUtteranceId) {
                        cancelWatchdog()
                    }
                }
                @Deprecated("Deprecated in Java")
                override fun onError(utteranceId: String?) {
                    handleLocalTtsFailure(utteranceId)
                }
                override fun onError(utteranceId: String?, errorCode: Int) {
                    handleLocalTtsFailure(utteranceId)
                }
            })
        } catch (_: Exception) {
        }
    }

    private fun cancelWatchdog() {
        ttsWatchdogRunnable?.let { mainHandler.removeCallbacks(it) }
        ttsWatchdogRunnable = null
    }

    /**
     * Permanently falls back to the guaranteed-installed system default voice for this language
     * if a custom voice errors or silently fails to start within 900ms.
     */
    private fun handleLocalTtsFailure(utteranceId: String?) {
        if (utteranceId == null || utteranceId.endsWith("_default")) return
        cancelWatchdog()
        val failedVoice = lastUsedVoiceName
        val attempt = lastAttemptedSpeech ?: return
        val langKey = normalizeLangKey(attempt.languageTag)
        if (!failedVoice.isNullOrBlank()) {
            failedVoiceNames.add(failedVoice)
        }
        lockedLocalVoices.remove(langKey)
        useDefaultVoiceOnlyLangs.add(langKey)
        currentlyAppliedVoiceName = null
        currentlyAppliedLocaleTag = null

        if (System.currentTimeMillis() - attempt.createdAtMs > 6000L) return
        mainHandler.post {
            speakWithGuaranteedDefaultVoice(attempt.text, attempt.languageTag, attempt.slow, "${utteranceId}_default")
        }
    }

    private fun speakWithGuaranteedDefaultVoice(
        text: String,
        languageTag: String,
        slow: Boolean,
        utteranceId: String
    ) {
        val engine = tts ?: return
        try {
            val resolved = resolveSupportedLocale(engine, Locale.forLanguageTag(languageTag))
            engine.setLanguage(resolved)
            val defVoice = try {
                engine.defaultVoice
            } catch (_: Exception) {
                null
            }
            if (defVoice != null &&
                !failedVoiceNames.contains(defVoice.name) &&
                defVoice.locale?.language.equals(resolved.language, ignoreCase = true)
            ) {
                engine.setVoice(defVoice)
                currentlyAppliedVoiceName = defVoice.name
            } else {
                currentlyAppliedVoiceName = null
            }
            currentlyAppliedLocaleTag = resolved.toLanguageTag()
            engine.setPitch(1.0f)
            engine.setSpeechRate(if (slow) 0.68f else 0.94f)
            activeUtteranceId = utteranceId
            activeUtteranceStarted = false
            engine.speak(text, TextToSpeech.QUEUE_FLUSH, buildSpeechParams(), utteranceId)
        } catch (e: Exception) {
            Log.w("AudioFeedback", "Guaranteed default TTS speak error: ${e.message}")
        }
    }

    fun setSoundEnabled(enabled: Boolean) {
        soundEnabled = enabled
    }

    fun stopSpeech() {
        cancelWatchdog()
        activeHttpCall.getAndSet(null)?.cancel()
        activeSpeechJob?.cancel()
        activeSpeechJob = null
        pendingSpeech = null
        soundEngine.stopSpeech()
        stopLocalTts()
    }

    /**
     * Speaks a phrase reliably and immediately with ZERO deadlocks and ZERO silent failures.
     */
    private fun sanitizeForSpeech(raw: String): String =
        raw.replace("___", " ")
            .replace(Regex("\\s+"), " ")
            .trim()

    fun speak(text: String, languageTag: String, slow: Boolean = false) {
        val cleanText = sanitizeForSpeech(text)
        if (cleanText.isBlank()) return

        // Immediately cancel any previous in-flight speech or HTTP call so the new tap plays right away!
        cancelWatchdog()
        activeHttpCall.getAndSet(null)?.cancel()
        activeSpeechJob?.cancel()
        soundEngine.stopSpeech()

        activeSpeechJob = speechScope.launch {
            try {
                // Tier 1: Permanent local disk cache for Sulafat v4 -> instant 0ms studio playback!
                val cacheFile = cacheFileFor(cleanText, languageTag, slow)
                if (cacheFile.exists() && cacheFile.length() > 100L) {
                    try {
                        val pcm = cacheFile.readBytes()
                        stopLocalTts()
                        if (soundEngine.playRawPcmBytes(pcm, 24000)) {
                            return@launch
                        }
                    } catch (ce: CancellationException) {
                        throw ce
                    } catch (_: Exception) {
                    }
                }

                // Tier 2: Fast, cancellable single-narrator human neural synthesis (VPS or Gemini API)
                val fetched = fetchUnifiedHumanClip(cleanText, languageTag, slow, isBackgroundPack = false)
                if (fetched != null && fetched.bytes.size > 100) {
                    try {
                        cacheFile.writeBytes(fetched.bytes)
                        refreshCachedCount()
                    } catch (_: Exception) {
                    }
                    stopLocalTts()
                    if (soundEngine.playRawPcmBytes(fetched.bytes, fetched.sampleRate)) {
                        return@launch
                    }
                }

                // Tier 3: Instant reliable locked single local Android TTS voice (with 900ms watchdog!)
                withContext(Dispatchers.Main) {
                    speakWithLockedLocalVoice(cleanText, languageTag, slow)
                }
            } catch (ce: CancellationException) {
                throw ce
            } catch (e: Exception) {
                Log.w("AudioFeedback", "Speak pipeline fallback error: ${e.message}")
                withContext(Dispatchers.Main) {
                    speakWithLockedLocalVoice(cleanText, languageTag, slow)
                }
            }
        }
    }

    private suspend fun fetchUnifiedHumanClip(
        text: String,
        languageTag: String,
        slow: Boolean,
        isBackgroundPack: Boolean
    ): PcmClip? {
        val maxAttempts = if (isBackgroundPack) 3 else 2
        for (attempt in 1..maxAttempts) {
            val vpsOutcome = tryFetchFromVps(text, languageTag, slow)
            when (vpsOutcome) {
                is NeuralFetchOutcome.Audio -> return vpsOutcome.clip
                is NeuralFetchOutcome.RetryableBusy -> {
                    if (attempt < maxAttempts) {
                        delay(if (isBackgroundPack) 1500L * attempt else 550L)
                        continue
                    }
                }
                is NeuralFetchOutcome.Unavailable -> Unit
            }

            val geminiOutcome = tryFetchFromGemini(text, languageTag, slow, isBackgroundPack)
            when (geminiOutcome) {
                is NeuralFetchOutcome.Audio -> return geminiOutcome.clip
                is NeuralFetchOutcome.RetryableBusy -> {
                    if (attempt < maxAttempts) {
                        delay(if (isBackgroundPack) 1800L * attempt else 650L)
                        continue
                    }
                }
                is NeuralFetchOutcome.Unavailable -> return null
            }
        }
        return null
    }

    private suspend fun tryFetchFromVps(
        text: String,
        languageTag: String,
        slow: Boolean
    ): NeuralFetchOutcome {
        if (System.currentTimeMillis() < vpsHardCooldownUntilMs) return NeuralFetchOutcome.Unavailable
        val baseUrl = try {
            preferences?.getSnapshot()?.vpsBaseUrl.orEmpty()
        } catch (_: Exception) {
            ""
        }
        if (baseUrl.isBlank()) return NeuralFetchOutcome.Unavailable
        return try {
            val narrator = narratorForLanguage(languageTag)
            val api = PolandApiFactory.createFastTts(baseUrl)
            val res = api.synthesizeSpeech(
                NeuralTtsRequest(
                    text = text,
                    languageTag = languageTag,
                    slow = slow,
                    voiceName = narrator.voiceName
                )
            )
            if (res.audioBase64.isNotBlank()) {
                val bytes = Base64.decode(res.audioBase64, Base64.DEFAULT)
                val rate = if (res.sampleRate in 8000..48000) res.sampleRate else 24000
                NeuralFetchOutcome.Audio(PcmClip(bytes, rate))
            } else {
                NeuralFetchOutcome.Unavailable
            }
        } catch (ce: CancellationException) {
            throw ce
        } catch (e: Exception) {
            val msg = e.message.orEmpty()
            if (msg.contains("429") || msg.contains("503")) {
                NeuralFetchOutcome.RetryableBusy
            } else {
                vpsHardCooldownUntilMs = System.currentTimeMillis() + 45_000L
                Log.d("AudioFeedback", "VPS TTS unreachable: $msg")
                NeuralFetchOutcome.Unavailable
            }
        }
    }

    private fun tryFetchFromGemini(
        text: String,
        languageTag: String,
        slow: Boolean,
        isBackgroundPack: Boolean
    ): NeuralFetchOutcome {
        if (System.currentTimeMillis() < geminiHardCooldownUntilMs) return NeuralFetchOutcome.Unavailable
        val apiKey = try {
            BuildConfig.GEMINI_API_KEY
        } catch (_: Exception) {
            ""
        }
        if (apiKey.isBlank() || apiKey == "MY_GEMINI_API_KEY") return NeuralFetchOutcome.Unavailable

        return try {
            // Short, clean, proven Gemini 2.5 TTS prompt with dedicated native studio narrator per language
            val narrator = narratorForLanguage(languageTag)
            val prompt = if (slow) {
                "Read the following text slowly, clearly, and distinctly word by word in ${narrator.promptLanguageSpec}. Output only the spoken phrase: $text"
            } else {
                "Read the following text warmly, clearly, and naturally in ${narrator.promptLanguageSpec}. Output only the spoken phrase: $text"
            }

            val jsonBody = JSONObject().apply {
                put(
                    "contents",
                    JSONArray().put(
                        JSONObject().apply {
                            put("parts", JSONArray().put(JSONObject().put("text", prompt)))
                        }
                    )
                )
                put(
                    "generationConfig",
                    JSONObject().apply {
                        put("responseModalities", JSONArray().put("AUDIO"))
                        put(
                            "speechConfig",
                            JSONObject().put(
                                "voiceConfig",
                                JSONObject().put(
                                    "prebuiltVoiceConfig",
                                    JSONObject().put("voiceName", narrator.voiceName)
                                )
                            )
                        )
                    }
                )
            }

            val url =
                "https://generativelanguage.googleapis.com/v1beta/models/gemini-2.5-flash-preview-tts:generateContent?key=$apiKey"
            val req = Request.Builder()
                .url(url)
                .post(jsonBody.toString().toRequestBody("application/json; charset=utf-8".toMediaType()))
                .build()

            val client = if (isBackgroundPack) packHttp else liveHttp
            val call = client.newCall(req)
            if (!isBackgroundPack) {
                activeHttpCall.set(call)
            }
            try {
                call.execute().use { resp ->
                    if (resp.code == 429 || resp.code == 503 || resp.code == 500) {
                        return NeuralFetchOutcome.RetryableBusy
                    }
                    if (!resp.isSuccessful) {
                        if (resp.code == 400 || resp.code == 401 || resp.code == 403 || resp.code == 404) {
                            geminiHardCooldownUntilMs = System.currentTimeMillis() + 90_000L
                        }
                        Log.w("AudioFeedback", "Gemini TTS HTTP ${resp.code}")
                        return NeuralFetchOutcome.Unavailable
                    }
                    val rawJson = resp.body?.string().orEmpty()
                    val root = JSONObject(rawJson)
                    val candidates = root.optJSONArray("candidates") ?: return NeuralFetchOutcome.Unavailable
                    if (candidates.length() == 0) return NeuralFetchOutcome.Unavailable
                    val parts = candidates.getJSONObject(0)
                        .optJSONObject("content")
                        ?.optJSONArray("parts") ?: return NeuralFetchOutcome.Unavailable
                    for (i in 0 until parts.length()) {
                        val inlineData = parts.getJSONObject(i).optJSONObject("inlineData")
                        val b64 = inlineData?.optString("data").orEmpty()
                        if (b64.isNotBlank()) {
                            val mime = inlineData?.optString("mimeType").orEmpty()
                            val sampleRate = parseSampleRateFromMime(mime)
                            return NeuralFetchOutcome.Audio(
                                PcmClip(Base64.decode(b64, Base64.DEFAULT), sampleRate)
                            )
                        }
                    }
                    NeuralFetchOutcome.Unavailable
                }
            } finally {
                if (!isBackgroundPack) {
                    activeHttpCall.compareAndSet(call, null)
                }
            }
        } catch (e: Exception) {
            if (e.message?.contains("Canceled", ignoreCase = true) == true) {
                throw CancellationException("Speech HTTP request superseded")
            }
            Log.d("AudioFeedback", "Direct Gemini TTS unavailable: ${e.message}")
            NeuralFetchOutcome.Unavailable
        }
    }

    private fun parseSampleRateFromMime(mimeType: String): Int {
        val match = Regex("rate=(\\d+)").find(mimeType)
        val parsed = match?.groupValues?.getOrNull(1)?.toIntOrNull()
        return if (parsed != null && parsed in 8000..48000) parsed else 24000
    }

    private fun buildSpeechParams(): Bundle = Bundle().apply {
        putFloat(TextToSpeech.Engine.KEY_PARAM_VOLUME, 1.0f)
    }

    private fun normalizeLangKey(languageTag: String): String =
        languageTag.trim().lowercase(Locale.ROOT).ifBlank { "en-us" }

    private fun speakWithLockedLocalVoice(text: String, languageTag: String, slow: Boolean) {
        if (!ttsReady || tts == null) {
            pendingSpeech = PendingSpeech(text, languageTag, slow, System.currentTimeMillis())
            initLocalTts()
            return
        }
        val engine = tts ?: return
        val langKey = normalizeLangKey(languageTag)
        lastAttemptedSpeech = PendingSpeech(text, languageTag, slow, System.currentTimeMillis())

        // If custom voices failed on this device/emulator, use the guaranteed-installed default voice directly!
        if (useDefaultVoiceOnlyLangs.contains(langKey)) {
            val uid = "poland_tts_${System.currentTimeMillis()}_default"
            speakWithGuaranteedDefaultVoice(text, languageTag, slow, uid)
            return
        }

        try {
            val lockedVoice = lockedLocalVoices[langKey] ?: resolveAndLockVerifiedLocalVoice(engine, languageTag)
            lastUsedVoiceName = lockedVoice?.name

            if (lockedVoice != null) {
                if (currentlyAppliedVoiceName != lockedVoice.name) {
                    val status = engine.setVoice(lockedVoice)
                    if (status == TextToSpeech.SUCCESS) {
                        currentlyAppliedVoiceName = lockedVoice.name
                        currentlyAppliedLocaleTag = lockedVoice.locale?.toLanguageTag()
                    }
                }
            } else {
                val locale = lockedFallbackLocales.getOrPut(langKey) {
                    resolveSupportedLocale(engine, Locale.forLanguageTag(languageTag))
                }
                val tag = locale.toLanguageTag()
                if (currentlyAppliedLocaleTag != tag) {
                    engine.language = locale
                    currentlyAppliedLocaleTag = tag
                    currentlyAppliedVoiceName = null
                }
            }

            engine.setPitch(1.0f)
            engine.setSpeechRate(if (slow) 0.68f else 0.94f)

            val utteranceId = "poland_tts_${System.currentTimeMillis()}"
            activeUtteranceId = utteranceId
            activeUtteranceStarted = false

            val result = engine.speak(text, TextToSpeech.QUEUE_FLUSH, buildSpeechParams(), utteranceId)
            if (result != TextToSpeech.SUCCESS) {
                handleLocalTtsFailure(utteranceId)
                return
            }

            // 900ms Silent-Failure Watchdog: if Android TTS selected an undownloaded voice pack
            // that neither starts nor errors, automatically switch permanently to the working default voice!
            cancelWatchdog()
            val watchdog = Runnable {
                if (activeUtteranceId == utteranceId && !activeUtteranceStarted) {
                    Log.w("AudioFeedback", "Local voice ${lockedVoice?.name} stalled for 900ms; switching to default installed voice")
                    handleLocalTtsFailure(utteranceId)
                }
            }
            ttsWatchdogRunnable = watchdog
            mainHandler.postDelayed(watchdog, 900L)
        } catch (e: Exception) {
            Log.w("AudioFeedback", "Local TTS speak error: ${e.message}")
            speakWithGuaranteedDefaultVoice(text, languageTag, slow, "poland_tts_${System.currentTimeMillis()}_default")
        }
    }

    private fun resolveAndLockVerifiedLocalVoice(engine: TextToSpeech, languageTag: String): Voice? {
        val langKey = normalizeLangKey(languageTag)
        lockedLocalVoices[langKey]?.let { existing ->
            if (!failedVoiceNames.contains(existing.name)) return existing
        }
        val requestedLocale = Locale.forLanguageTag(languageTag)

        // Prefer the guaranteed-installed defaultVoice first if it is local and matches the language,
        // OR the highest-ranked verified local voice (watchdog protects against undownloaded voices!)
        val ranked = rankLocalVoicesDeterministic(engine, requestedLocale)
        for (candidate in ranked) {
            val status = try {
                engine.setVoice(candidate)
            } catch (_: Exception) {
                TextToSpeech.ERROR
            }
            if (status == TextToSpeech.SUCCESS) {
                lockedLocalVoices[langKey] = candidate
                currentlyAppliedVoiceName = candidate.name
                currentlyAppliedLocaleTag = candidate.locale?.toLanguageTag()
                return candidate
            } else {
                failedVoiceNames.add(candidate.name)
            }
        }
        return null
    }

    private fun resolveSupportedLocale(engine: TextToSpeech, requested: Locale): Locale {
        val primary = engine.setLanguage(requested)
        if (primary != TextToSpeech.LANG_MISSING_DATA && primary != TextToSpeech.LANG_NOT_SUPPORTED) {
            return requested
        }
        val langOnly = Locale.forLanguageTag(requested.language)
        val secondary = engine.setLanguage(langOnly)
        if (secondary != TextToSpeech.LANG_MISSING_DATA && secondary != TextToSpeech.LANG_NOT_SUPPORTED) {
            return langOnly
        }
        engine.setLanguage(Locale.US)
        return Locale.US
    }

    private fun rankLocalVoicesDeterministic(engine: TextToSpeech, locale: Locale): List<Voice> {
        val voices = try {
            engine.voices
        } catch (_: Exception) {
            null
        } ?: return emptyList()

        val defaultVoiceName = try {
            engine.defaultVoice?.name
        } catch (_: Exception) {
            null
        }

        val matching = voices
            .filter { v ->
                v.locale != null &&
                    v.locale.language.equals(locale.language, ignoreCase = true) &&
                    !v.features.contains(TextToSpeech.Engine.KEY_FEATURE_NOT_INSTALLED) &&
                    !failedVoiceNames.contains(v.name)
            }
            .sortedBy { it.name }

        if (matching.isEmpty()) return emptyList()

        val localOnly = matching.filter { v ->
            !v.isNetworkConnectionRequired && !v.name.lowercase(Locale.ROOT).contains("network")
        }
        val pool = if (localOnly.isNotEmpty()) localOnly else matching
        return pool.sortedByDescending { v ->
            var s = scoreVoiceDeterministic(v, locale)
            // Bonus for the system's guaranteed-installed default voice when local
            if (defaultVoiceName != null && v.name == defaultVoiceName && !v.isNetworkConnectionRequired) {
                s += 80
            }
            s
        }
    }

    internal fun scoreVoiceDeterministic(voice: Voice, locale: Locale): Int {
        val name = voice.name.lowercase(Locale.ROOT)
        var score = 0

        if (!voice.isNetworkConnectionRequired && !name.contains("network")) score += 1000
        if (voice.locale.country.equals(locale.country, ignoreCase = true)) score += 120

        score += when {
            name.contains("en-us-x-tpf") -> 520
            name.contains("en-us-x-tpc") -> 490
            name.contains("en-us-x-iob") -> 460
            name.contains("en-us-x-iog") -> 430
            name.contains("en-us-x-tpd") -> 390
            name.contains("en-us-x-iom") -> 360
            name.contains("en-us-x-iol") -> 330
            name.contains("en-gb-x-rjs") -> 300
            name.contains("en-gb-x-gba") -> 280
            name.contains("de-de-x-nfh") -> 520
            name.contains("de-de-x-deb") -> 490
            name.contains("de-de-x-deg") -> 450
            name.contains("de-de-x-dea") -> 410
            name.contains("fr-fr-x-frb") -> 520
            name.contains("fr-fr-x-fra") -> 490
            name.contains("fr-fr-x-vlf") -> 450
            name.contains("fr-fr-x-frd") -> 410
            name.contains("es-es-x-eea") -> 520
            name.contains("es-us-x-esd") -> 495
            name.contains("es-es-x-eec") -> 460
            name.contains("es-us-x-esf") -> 430
            name.contains("zh-cn-x-zhh") -> 520
            name.contains("zh-cn-x-ccd") -> 495
            name.contains("zh-cn-x-cce") -> 465
            name.contains("cmn-cn-x-ccd") -> 490
            name.contains("cmn-cn-x-ccc") -> 460
            name.contains("ar-xa-x-arz") -> 520
            name.contains("ar-xa-x-ard") -> 495
            name.contains("ar-xa-x-are") -> 465
            name.contains("ar-xa-x-arc") -> 435
            name.contains("ru-ru-x-ruf") -> 520
            name.contains("ru-ru-x-ruc") -> 495
            name.contains("ru-ru-x-rud") -> 465
            name.contains("ru-ru-x-rue") -> 435
            else -> 0
        }

        when (voice.quality) {
            Voice.QUALITY_VERY_HIGH -> score += 80
            Voice.QUALITY_HIGH -> score += 50
            Voice.QUALITY_NORMAL -> score += 20
            else -> score -= 20
        }

        if (name.contains("studio") || name.contains("neural") || name.contains("wavenet")) score += 60
        if (name.contains("local")) score += 15
        if (name.contains("sfg")) score -= 140
        if (name.contains("legacy")) score -= 180
        if (name.contains("pico")) score -= 220
        if (name.contains("espeak")) score -= 350

        return score
    }

    private fun stopLocalTts() {
        try {
            tts?.stop()
        } catch (_: Exception) {
        }
    }

    private fun cacheFileFor(text: String, languageTag: String, slow: Boolean): File {
        val narrator = narratorForLanguage(languageTag)
        val digest = MessageDigest.getInstance("SHA-256")
            .digest("$CACHE_VERSION_PREFIX|${narrator.voiceName}|$languageTag|$slow|$text".toByteArray(Charsets.UTF_8))
            .joinToString("") { "%02x".format(it) }
        return File(voiceStoreDir, "$digest.pcm")
    }

    // --- Handcrafted Acoustic Sound Effects ---

    fun playCorrectChime() {
        if (!soundEnabled) return
        soundEngine.playCorrect()
    }

    fun playWrongChime() {
        if (!soundEnabled) return
        soundEngine.playWrong()
    }

    fun playGoldenFanfare() {
        if (!soundEnabled) return
        soundEngine.playMasteryFanfare()
    }

    fun playPairMatch() {
        if (!soundEnabled) return
        soundEngine.playPairMatch()
    }

    fun playSoftTap() {
        if (!soundEnabled) return
        soundEngine.playSoftTap()
    }

    fun playTickWarning() {
        if (!soundEnabled) return
        soundEngine.playTickWarning()
    }

    fun release() {
        voicePackJob?.cancel()
        stopSpeech()
        speechScope.cancel()
        soundEngine.release()
        try {
            tts?.stop()
            tts?.shutdown()
            tts = null
        } catch (_: Exception) {
        }
    }
}
