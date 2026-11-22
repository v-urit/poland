import 'dart:convert';
import 'package:audioplayers/audioplayers.dart';
import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:http/http.dart' as http;
import '../data/local/app_preferences.dart';
import '../data/local/poland_database.dart';
import '../data/models/coach_models.dart';
import '../data/models/models.dart';
import '../data/remote/poland_api_service.dart';
import 'acoustic_sound_engine.dart';
import 'audio_cache_stub.dart' if (dart.library.io) 'audio_cache_io.dart';

class LanguageNarratorProfile {
  final String languageCode;
  final String voiceName;
  final String displayNameFa;
  final String accentDescriptionFa;
  final String studioPromptSpec;

  const LanguageNarratorProfile({
    required this.languageCode,
    required this.voiceName,
    required this.displayNameFa,
    required this.accentDescriptionFa,
    required this.studioPromptSpec,
  });
}

enum StudioSpeakStatus {
  playedFromCache,
  playedFromBundledAsset,
  playedFromStaticPack,
  playedFromServer,
  playedFromByokGoogleAi,
  skippedDisabled,
  unavailable,
}

class StudioSpeakResult {
  final StudioSpeakStatus status;
  final String voiceName;
  final String? errorMessageFa;

  const StudioSpeakResult({
    required this.status,
    required this.voiceName,
    this.errorMessageFa,
  });

  bool get succeeded =>
      status == StudioSpeakStatus.playedFromCache ||
      status == StudioSpeakStatus.playedFromBundledAsset ||
      status == StudioSpeakStatus.playedFromStaticPack ||
      status == StudioSpeakStatus.playedFromServer ||
      status == StudioSpeakStatus.playedFromByokGoogleAi;
}

class LanguageAudioPackStatus {
  final String languageCode;
  final bool isDownloading;
  final int cachedClips;
  final int totalClips;
  final int cachedBytes;
  final bool staticPackMissingOnServer;

  const LanguageAudioPackStatus({
    required this.languageCode,
    this.isDownloading = false,
    this.cachedClips = 0,
    this.totalClips = 0,
    this.cachedBytes = 0,
    this.staticPackMissingOnServer = false,
  });

  double get progress =>
      totalClips > 0 ? (cachedClips / totalClips).clamp(0.0, 1.0) : 0.0;

  String get sizeLabelFa {
    if (cachedBytes <= 0) return '۰ کیلوبایت';
    if (cachedBytes < 1024 * 1024) {
      return '${(cachedBytes / 1024).round()} کیلوبایت';
    }
    return '${(cachedBytes / (1024 * 1024)).toStringAsFixed(1)} مگابایت';
  }
}

/// Studio-Only Audio & Per-Language Pre-Generated Audio Pack Manager.
/// Zero OS/Browser `FlutterTts` fallback! Every language plays exclusively its own
/// dedicated studio narrator voice with per-language isolated caching:
///   1. Per-language local cache (`cache/<lang>/<clipId>.mp3`)
///   2. Bundled offline static asset (`assets/audio/<lang>/<clipId>.mp3`)
///   3. Pre-generated static HTTP audio pack (`GET /audio/<lang>/<clipId>.mp3`) — zero TTS API calls!
///   4. Optional dynamic studio synthesis ONLY for free-form Coach text or ungenerated packs
/// Slow playback uses `setPlaybackRate(0.72)` on the exact same clip (50% less storage!).
class AudioFeedbackManager {
  AudioFeedbackManager._();

  static final AudioFeedbackManager instance = AudioFeedbackManager._();

  static const double slowPlaybackRate = 0.72;

  static const Map<String, LanguageNarratorProfile> narratorsByLang = {
    'en': LanguageNarratorProfile(
      languageCode: 'en',
      voiceName: 'Sulafat',
      displayNameFa: 'سولافات',
      accentDescriptionFa: 'تلفظ استاندارد و شفاف انگلیسی (A1–C2)',
      studioPromptSpec: 'standard American English with crisp, natural studio articulation',
    ),
    'es': LanguageNarratorProfile(
      languageCode: 'es',
      voiceName: 'Aoede',
      displayNameFa: 'آئوده',
      accentDescriptionFa: 'تلفظ شفاف و استاندارد اسپانیایی DELE',
      studioPromptSpec: 'standard clear Spanish with pure vowels and distinct, natural consonant pronunciation',
    ),
    'de': LanguageNarratorProfile(
      languageCode: 'de',
      voiceName: 'Orus',
      displayNameFa: 'اوروس',
      accentDescriptionFa: 'تلفظ معیار و دقیق آلمانی (Hochdeutsch)',
      studioPromptSpec: 'standard Hochdeutsch German with crisp consonant endings and exact umlaut pronunciation',
    ),
    'zh': LanguageNarratorProfile(
      languageCode: 'zh',
      voiceName: 'Zephyr',
      displayNameFa: 'زفیر',
      accentDescriptionFa: 'ماندارین استاندارد پکن با ۴ لحن دقیق (HSK)',
      studioPromptSpec: 'standard Putonghua Mandarin Chinese with accurate, crystal-clear tones and natural pacing',
    ),
    'ar': LanguageNarratorProfile(
      languageCode: 'ar',
      voiceName: 'Charon',
      displayNameFa: 'کارون',
      accentDescriptionFa: 'عربی فصیح معیار با تلفظ دقیق و گویا',
      studioPromptSpec: 'clear Modern Standard Arabic (Al-Fusha) with accurate vowel articulation and distinct consonants',
    ),
    'ru': LanguageNarratorProfile(
      languageCode: 'ru',
      voiceName: 'Kore',
      displayNameFa: 'کوره',
      accentDescriptionFa: 'روسی معیار با استرس و تلفظ واضح مسکو',
      studioPromptSpec: 'standard Moscow Russian with accurate word stress and crisp consonant pronunciation',
    ),
    'fr': LanguageNarratorProfile(
      languageCode: 'fr',
      voiceName: 'Leda',
      displayNameFa: 'لِدا',
      accentDescriptionFa: 'فرانسوی استاندارد و گویا (DELF/DALF)',
      studioPromptSpec: 'standard Metropolitan French with natural liaisons, clear nasal vowels, and crisp enunciation',
    ),
    'tr': LanguageNarratorProfile(
      languageCode: 'tr',
      voiceName: 'Puck',
      displayNameFa: 'پاک',
      accentDescriptionFa: 'ترکی استانبولی معیار با هماهنگی آوایی دقیق (TÖMER)',
      studioPromptSpec: 'standard Istanbul Turkish with pure vowel harmony, crisp consonants, and natural soft-g lengthening',
    ),
    'hy': LanguageNarratorProfile(
      languageCode: 'hy',
      voiceName: 'Vindemiatrix',
      displayNameFa: 'ویندِمیاتریکس',
      accentDescriptionFa: 'ارمنی معیار شرقی (ایروان) با تلفظ شفاف و اصیل',
      studioPromptSpec: 'standard Eastern Armenian (Yerevan) with clear consonant distinctions and natural intonation',
    ),
  };

  static const List<String> studioTtsModels = [
    'gemini-3.8-flash-lite-tts',
    'gemini-2.5-flash-preview-tts',
  ];

  static LanguageNarratorProfile narratorForLanguage(String languageTag) {
    final code = languageTag.trim().toLowerCase().split('-').first;
    return narratorsByLang[code] ?? narratorsByLang['en']!;
  }

  static bool disableNativeAudioForTest = false;

  AudioPlayer? _sfxPlayerInstance;
  AudioPlayer? _voicePlayerInstance;

  AudioPlayer get _sfxPlayer => _sfxPlayerInstance ??= AudioPlayer();
  AudioPlayer get _voicePlayer => _voicePlayerInstance ??= AudioPlayer();

  final PolandApiClient _api = PolandApiClient();
  final http.Client _http = http.Client();
  final AudioFileCache _cache = AudioFileCache();

  bool soundEffectsEnabled = true;
  bool autoSpeechEnabled = true;

  /// Scoped to currently signed-in account (or 'guest') so BYOK Google AI Studio TTS is isolated per account.
  String activeAccountKey = 'guest';

  /// Live per-language audio pack download & cache statistics for the UI.
  final ValueNotifier<Map<String, LanguageAudioPackStatus>> languagePacksNotifier =
      ValueNotifier<Map<String, LanguageAudioPackStatus>>({});

  final Set<String> _activePrefetches = {};

  /// Optional UI hook invoked ONLY when manual playback cannot reach any studio voice source.
  void Function(String messageFa)? onStudioAudioUnavailable;

  String? lastStudioErrorFa;

  // Lazy-cached SFX WAV bytes
  late final Uint8List _correctWav = AcousticSoundEngine.buildCorrectChimeWav();
  late final Uint8List _wrongWav = AcousticSoundEngine.buildWrongChimeWav();
  late final Uint8List _goldenWav = AcousticSoundEngine.buildGoldenFanfareWav();
  late final Uint8List _pairWav = AcousticSoundEngine.buildPairMatchWav();
  late final Uint8List _tapWav = AcousticSoundEngine.buildSoftTapWav();
  late final Uint8List _tickWav = AcousticSoundEngine.buildTickWarningWav();

  static String narratorVoiceForLanguage(String languageTag) =>
      narratorForLanguage(languageTag).voiceName;

  Future<void> playCorrect() => _playSfxBytes(_correctWav);
  Future<void> playWrong() => _playSfxBytes(_wrongWav);
  Future<void> playGoldenCelebration() => _playSfxBytes(_goldenWav);
  Future<void> playPairMatch() => _playSfxBytes(_pairWav);
  Future<void> playSoftTap() => _playSfxBytes(_tapWav);
  Future<void> playTickWarning() => _playSfxBytes(_tickWav);

  Future<void> _playSfxBytes(Uint8List wav) async {
    if (!soundEffectsEnabled || disableNativeAudioForTest) return;
    try {
      await _sfxPlayer.stop();
      await _sfxPlayer.play(BytesSource(wav));
    } catch (_) {}
  }

  Future<void> stopSpeaking() async {
    if (disableNativeAudioForTest) return;
    try {
      await _voicePlayerInstance?.stop();
    } catch (_) {}
  }

  /// Deterministic canonical clip ID shared across Flutter client, static audio packs,
  /// Go backend, and the one-time generator script (`scripts/generate_studio_audio_packs.mjs`).
  /// Intentionally excludes `slow` because slow playback uses `setPlaybackRate(0.72)`.
  static String buildClipId(String text, String languageTag, String voiceName) {
    final langCode = languageTag.trim().toLowerCase().split('-').first;
    final normalized = text.trim();
    return sha256
        .convert(utf8.encode('$langCode|$voiceName|$normalized'))
        .toString()
        .substring(0, 24);
  }

  /// Extracts all unique spoken phrases belonging to a course for per-language audio pack syncing.
  static List<String> extractCoursePhrases(LanguageCourse course) {
    final seen = <String>{};
    final out = <String>[];
    void addPhrase(String raw) {
      final clean = raw.trim();
      if (clean.isNotEmpty && seen.add(clean)) {
        out.add(clean);
      }
    }

    for (final sec in course.sections) {
      for (final unit in sec.units) {
        for (final lesson in unit.lessons) {
          for (final ex in lesson.exercises) {
            if (ex is VocabIntroExercise ||
                ex is ListeningExercise ||
                ex is SpeakingExercise) {
              addPhrase(ex.targetText);
            } else if (ex is MultipleChoiceExercise && !ex.isReverseFaToEn) {
              addPhrase(ex.targetText);
            } else if (ex is MatchingPairsExercise) {
              for (final pair in ex.pairs) {
                addPhrase(pair.$1);
              }
            }
          }
        }
      }
    }
    return out;
  }

  static bool isMp3Bytes(Uint8List rawBytes) =>
      rawBytes.length >= 3 &&
      ((rawBytes[0] == 0x49 && rawBytes[1] == 0x44 && rawBytes[2] == 0x33) || // ID3
          (rawBytes[0] == 0xFF && (rawBytes[1] & 0xE0) == 0xE0)); // MPEG frame

  static bool isWavBytes(Uint8List rawBytes) =>
      rawBytes.length >= 4 &&
      rawBytes[0] == 0x52 &&
      rawBytes[1] == 0x49 &&
      rawBytes[2] == 0x46 &&
      rawBytes[3] == 0x46;

  static Uint8List ensurePlayableAudioBytes(Uint8List rawBytes, {int sampleRate = 24000}) {
    if (isWavBytes(rawBytes) || isMp3Bytes(rawBytes)) return rawBytes;
    return AcousticSoundEngine.wrapPcm16ToWav(rawBytes, sampleRate: sampleRate);
  }

  /// Resolves which server base URL hosts `/audio/<lang>/<clipId>.mp3` and `/api/v1/tts`.
  static String resolveStudioBaseUrl(String configuredApiBaseUrl, {bool isWeb = kIsWeb}) {
    final configured = PolandApiClient.normalizeBaseUrl(configuredApiBaseUrl);
    if (configured.isNotEmpty) return configured;
    if (isWeb) {
      final origin = Uri.base.origin;
      if (origin.startsWith('http://') || origin.startsWith('https://')) {
        return PolandApiClient.normalizeBaseUrl(origin);
      }
    }
    return '';
  }

  Future<void> _playBytesWithRate(Uint8List bytes, {required bool slow}) async {
    await _voicePlayer.setPlaybackRate(slow ? slowPlaybackRate : 1.0);
    await _voicePlayer.play(BytesSource(bytes));
  }

  Future<void> _playFileWithRate(String path, {required bool slow}) async {
    await _voicePlayer.setPlaybackRate(slow ? slowPlaybackRate : 1.0);
    await _voicePlayer.play(DeviceFileSource(path));
  }

  Future<void> _playAndCache(
    String langCode,
    String clipId,
    Uint8List playableBytes, {
    required bool slow,
  }) async {
    final ext = isMp3Bytes(playableBytes) ? 'mp3' : 'wav';
    final savedPath = await _cache.writeBytes(langCode, clipId, playableBytes, ext: ext);
    if (savedPath != null) {
      try {
        await _playFileWithRate(savedPath, slow: slow);
        return;
      } catch (_) {}
    }
    await _playBytesWithRate(playableBytes, slow: slow);
  }

  /// Refreshes cached size & clip count for a single language (for Language Picker UI).
  Future<LanguageAudioPackStatus> refreshLanguageStat(
    String languageCode, {
    int? totalClips,
    bool? isDownloading,
    bool? staticPackMissingOnServer,
  }) async {
    final lang = languageCode.trim().toLowerCase().split('-').first;
    final stat = await _cache.languageStat(lang);
    final prev = languagePacksNotifier.value[lang];
    final next = LanguageAudioPackStatus(
      languageCode: lang,
      isDownloading: isDownloading ?? prev?.isDownloading ?? false,
      cachedClips: stat.clips,
      totalClips: totalClips ?? prev?.totalClips ?? 0,
      cachedBytes: stat.bytes,
      staticPackMissingOnServer:
          staticPackMissingOnServer ?? prev?.staticPackMissingOnServer ?? false,
    );
    final updated = Map<String, LanguageAudioPackStatus>.from(languagePacksNotifier.value);
    updated[lang] = next;
    languagePacksNotifier.value = updated;
    return next;
  }

  Future<void> clearLanguageCache(String languageCode, {int totalClips = 0}) async {
    final lang = languageCode.trim().toLowerCase().split('-').first;
    await _cache.clearLanguage(lang);
    await refreshLanguageStat(lang, totalClips: totalClips, isDownloading: false);
  }

  /// Downloads ONLY the pre-generated static `.mp3` clips for the selected language
  /// into that language's isolated cache folder (zero TTS API calls!).
  Future<void> prefetchLanguagePack(LanguageCourse course) async {
    if (disableNativeAudioForTest) return;
    final lang = course.id.trim().toLowerCase();
    if (_activePrefetches.contains(lang)) return;

    final narrator = narratorForLanguage(course.ttsLanguageTag);
    final phrases = extractCoursePhrases(course);
    if (phrases.isEmpty) return;

    final settings = await AppPreferences.instance.load();
    final baseUrl = resolveStudioBaseUrl(settings.apiBaseUrl);
    if (baseUrl.isEmpty) {
      await refreshLanguageStat(lang, totalClips: phrases.length, isDownloading: false);
      return;
    }

    _activePrefetches.add(lang);
    await refreshLanguageStat(
      lang,
      totalClips: phrases.length,
      isDownloading: true,
      staticPackMissingOnServer: false,
    );

    try {
      // Probe first missing clip so we stop immediately if static audio pack hasn't been uploaded yet
      final missingIds = <String>[];
      for (final phrase in phrases) {
        final id = buildClipId(phrase, course.ttsLanguageTag, narrator.voiceName);
        if (!await _cache.hasClip(lang, id)) {
          missingIds.add(id);
        }
      }
      if (missingIds.isEmpty) {
        await refreshLanguageStat(lang, totalClips: phrases.length, isDownloading: false);
        return;
      }

      final firstClipBytes = await _fetchStaticMp3(baseUrl, lang, missingIds.first);
      if (firstClipBytes == null) {
        await refreshLanguageStat(
          lang,
          totalClips: phrases.length,
          isDownloading: false,
          staticPackMissingOnServer: true,
        );
        return;
      }
      await _cache.writeBytes(lang, missingIds.first, firstClipBytes, ext: 'mp3');
      await refreshLanguageStat(lang, totalClips: phrases.length, isDownloading: true);

      // Download remaining static MP3 files in gentle 4-way batches (static HTTP, zero API calls)
      const batchSize = 4;
      for (var i = 1; i < missingIds.length; i += batchSize) {
        final batch = missingIds.sublist(
          i,
          (i + batchSize > missingIds.length) ? missingIds.length : i + batchSize,
        );
        await Future.wait(
          batch.map((clipId) async {
            final bytes = await _fetchStaticMp3(baseUrl, lang, clipId);
            if (bytes != null && bytes.isNotEmpty) {
              await _cache.writeBytes(lang, clipId, bytes, ext: 'mp3');
            }
          }),
        );
        await refreshLanguageStat(lang, totalClips: phrases.length, isDownloading: true);
      }
    } catch (_) {
      // Keep any downloaded clips safely cached
    } finally {
      _activePrefetches.remove(lang);
      await refreshLanguageStat(lang, totalClips: phrases.length, isDownloading: false);
    }
  }

  Future<Uint8List?> _fetchStaticMp3(String baseUrl, String langCode, String clipId) async {
    try {
      final uri = Uri.parse('${baseUrl}audio/$langCode/$clipId.mp3');
      final res = await _http.get(uri).timeout(const Duration(seconds: 12));
      if (res.statusCode == 200 && res.bodyBytes.length > 64) {
        return res.bodyBytes;
      }
    } catch (_) {}
    return null;
  }

  Future<Uint8List?> _loadBundledStaticAsset(String langCode, String clipId) async {
    try {
      final data = await rootBundle.load('assets/audio/$langCode/$clipId.mp3');
      if (data.lengthInBytes > 64) {
        return data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
      }
    } catch (_) {}
    return null;
  }

  Future<StudioSpeakResult> speak(
    String text, {
    required String languageTag,
    bool slow = false,
    bool isAuto = false,
  }) async {
    final narrator = narratorForLanguage(languageTag);
    final langCode = narrator.languageCode;
    final voiceName = narrator.voiceName;

    if (disableNativeAudioForTest) {
      return StudioSpeakResult(
        status: StudioSpeakStatus.skippedDisabled,
        voiceName: voiceName,
      );
    }
    final clean = text.trim();
    if (clean.isEmpty || (isAuto && !autoSpeechEnabled)) {
      return StudioSpeakResult(
        status: StudioSpeakStatus.skippedDisabled,
        voiceName: voiceName,
      );
    }

    await stopSpeaking();
    lastStudioErrorFa = null;

    final clipId = buildClipId(clean, languageTag, voiceName);

    // 1. Per-language local cache (instant offline playback, zero network)
    final cachedPath = await _cache.cachedFilePath(langCode, clipId);
    if (cachedPath != null) {
      try {
        await _playFileWithRate(cachedPath, slow: slow);
        return StudioSpeakResult(
          status: StudioSpeakStatus.playedFromCache,
          voiceName: voiceName,
        );
      } catch (_) {}
    } else {
      final memBytes = await _cache.readBytes(langCode, clipId);
      if (memBytes != null) {
        try {
          await _playBytesWithRate(memBytes, slow: slow);
          return StudioSpeakResult(
            status: StudioSpeakStatus.playedFromCache,
            voiceName: voiceName,
          );
        } catch (_) {}
      }
    }

    // 2. Bundled offline static MP3 asset (if packaged directly in assets/audio/<lang>/)
    final bundledBytes = await _loadBundledStaticAsset(langCode, clipId);
    if (bundledBytes != null) {
      await _playAndCache(langCode, clipId, bundledBytes, slow: slow);
      return StudioSpeakResult(
        status: StudioSpeakStatus.playedFromBundledAsset,
        voiceName: voiceName,
      );
    }

    // 3. Pre-generated static MP3 from server (`/audio/<lang>/<clipId>.mp3` — zero TTS API calls!)
    final settings = await AppPreferences.instance.load();
    final serverBaseUrl = resolveStudioBaseUrl(settings.apiBaseUrl);
    if (serverBaseUrl.isNotEmpty) {
      final staticBytes = await _fetchStaticMp3(serverBaseUrl, langCode, clipId);
      if (staticBytes != null) {
        await _playAndCache(langCode, clipId, staticBytes, slow: slow);
        await refreshLanguageStat(langCode);
        return StudioSpeakResult(
          status: StudioSpeakStatus.playedFromStaticPack,
          voiceName: voiceName,
        );
      }
    }

    // 4. Optional dynamic studio TTS ONLY if static clip doesn't exist (e.g. Coach free chat)
    if (serverBaseUrl.isNotEmpty) {
      try {
        final res = await _api.synthesizeSpeech(
          serverBaseUrl,
          text: clean,
          languageTag: languageTag,
          slow: false, // Always cache normal speed; apply 0.72x playback rate locally
          voiceName: voiceName,
        );
        if (res.audioBase64.isNotEmpty) {
          final playableBytes = ensurePlayableAudioBytes(
            base64Decode(res.audioBase64),
            sampleRate: res.sampleRate,
          );
          await _playAndCache(langCode, clipId, playableBytes, slow: slow);
          await refreshLanguageStat(langCode);
          return StudioSpeakResult(
            status: StudioSpeakStatus.playedFromServer,
            voiceName: voiceName,
          );
        }
      } catch (_) {}
    }

    // 5. Optional BYOK Google AI Studio key (if user configured it in Smart Coach)
    try {
      final coachSettings = await PolandDatabase.instance.getCoachSettings(activeAccountKey);
      final googleKey = coachSettings.configFor(AiProviderType.googleAiStudio).localApiKey.trim();
      if (googleKey.isNotEmpty) {
        final byokAudio = await _synthesizeDirectWithUserGoogleKey(
          apiKey: googleKey,
          text: clean,
          narrator: narrator,
        );
        if (byokAudio != null && byokAudio.isNotEmpty) {
          final playableBytes = ensurePlayableAudioBytes(byokAudio);
          await _playAndCache(langCode, clipId, playableBytes, slow: slow);
          await refreshLanguageStat(langCode);
          return StudioSpeakResult(
            status: StudioSpeakStatus.playedFromByokGoogleAi,
            voiceName: voiceName,
          );
        }
      }
    } catch (_) {}

    // Never fall back to robotic OS TTS!
    final errMsg =
        'فایل صوتی گوینده «${narrator.displayNameFa}» هنوز ساخته نشده است. بسته صوتی استاتیک این زبان را بسازید یا کلید Google AI Studio را متصل کنید.';
    lastStudioErrorFa = errMsg;
    if (!isAuto) {
      onStudioAudioUnavailable?.call(errMsg);
    }
    return StudioSpeakResult(
      status: StudioSpeakStatus.unavailable,
      voiceName: voiceName,
      errorMessageFa: errMsg,
    );
  }

  Future<Uint8List?> _synthesizeDirectWithUserGoogleKey({
    required String apiKey,
    required String text,
    required LanguageNarratorProfile narrator,
  }) async {
    final ttsPrompt =
        'Read the following text warmly, clearly, and naturally in ${narrator.studioPromptSpec}. Output only the spoken phrase: $text';

    for (final model in studioTtsModels) {
      final uri = Uri.parse(
        'https://generativelanguage.googleapis.com/v1beta/models/$model:generateContent?key=${Uri.encodeQueryComponent(apiKey)}',
      );
      final body = jsonEncode({
        'contents': [
          {
            'role': 'user',
            'parts': [
              {'text': ttsPrompt},
            ],
          },
        ],
        'generationConfig': {
          'responseModalities': ['AUDIO'],
          'speechConfig': {
            'voiceConfig': {
              'prebuiltVoiceConfig': {'voiceName': narrator.voiceName},
            },
          },
        },
      });
      final res = await _http
          .post(uri, headers: const {'Content-Type': 'application/json'}, body: body)
          .timeout(const Duration(seconds: 25));

      if (res.statusCode == 404 || res.statusCode == 400) continue;
      if (res.statusCode < 200 || res.statusCode >= 300) return null;

      final parsed = jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
      final candidates = (parsed['candidates'] as List<dynamic>?) ?? const [];
      for (final c in candidates.whereType<Map<String, dynamic>>()) {
        final content = c['content'] as Map<String, dynamic>?;
        final parts = (content?['parts'] as List<dynamic>?) ?? const [];
        for (final p in parts.whereType<Map<String, dynamic>>()) {
          final inline = p['inlineData'] as Map<String, dynamic>?;
          final b64 = (inline?['data'] as String?) ?? '';
          if (b64.isNotEmpty) {
            return base64Decode(b64);
          }
        }
      }
    }
    return null;
  }
}
