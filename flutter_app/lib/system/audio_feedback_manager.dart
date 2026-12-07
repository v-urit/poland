import 'dart:convert';
import 'package:audioplayers/audioplayers.dart';
import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:http/http.dart' as http;
import '../data/curriculum/dynamic_vocab_path_builder.dart';
import '../data/local/app_preferences.dart';
import '../data/local/poland_database.dart';
import '../data/models/coach_models.dart';
import '../data/models/models.dart';
import '../data/remote/poland_api_service.dart';
import 'acoustic_sound_engine.dart';
import 'audio_cache_stub.dart'
    if (dart.library.js_interop) 'audio_cache_web.dart'
    if (dart.library.io) 'audio_cache_io.dart';
import 'audio_pack_downloader.dart';
import 'audio_web_player_stub.dart'
    if (dart.library.js_interop) 'audio_web_player_web.dart';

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
      status == StudioSpeakStatus.playedFromByokGoogleAi;
}

class LanguageAudioPackStatus {
  final String languageCode;
  final bool isDownloading;
  final int cachedClips;
  final int totalClips;
  final int cachedBytes;
  final int failedClips;
  final bool staticPackMissingOnServer;

  const LanguageAudioPackStatus({
    required this.languageCode,
    this.isDownloading = false,
    this.cachedClips = 0,
    this.totalClips = 0,
    this.cachedBytes = 0,
    this.failedClips = 0,
    this.staticPackMissingOnServer = false,
  });

  double get progress =>
      totalClips > 0 ? (cachedClips / totalClips).clamp(0.0, 1.0) : 0.0;

  bool get isComplete => !isDownloading && totalClips > 0 && cachedClips >= totalClips;

  bool get hasError =>
      staticPackMissingOnServer ||
      (!isDownloading && failedClips > 0 && cachedClips < totalClips);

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

  final http.Client _http = http.Client();
  final AudioFileCache _cache = AudioFileCache();
  late final ResumableAudioPackDownloader _packDownloader =
      ResumableAudioPackDownloader(cache: _cache, httpClient: _http);

  bool soundEffectsEnabled = true;
  bool autoSpeechEnabled = true;

  /// Scoped to currently signed-in account (or 'guest') so BYOK Google AI Studio TTS is isolated per account.
  String activeAccountKey = 'guest';

  /// Live per-language audio pack download & cache statistics for the UI.
  final ValueNotifier<Map<String, LanguageAudioPackStatus>> languagePacksNotifier =
      ValueNotifier<Map<String, LanguageAudioPackStatus>>({});

  /// Live per-(language, CEFR level) single-bundle resumable download & unpack progress (`"es:a1"`).
  final ValueNotifier<Map<String, LevelPackProgress>> levelPacksNotifier =
      ValueNotifier<Map<String, LevelPackProgress>>({});

  /// Live cross-language global cache footprint (bounded at 50 MB LRU).
  final ValueNotifier<TotalAudioCacheStat> globalCacheStatNotifier =
      ValueNotifier<TotalAudioCacheStat>(const TotalAudioCacheStat());

  final Set<String> _activePrefetches = {};
  final Set<String> _activeLevelDownloads = {};
  int _speakToken = 0;
  int _rollingPrefetchGeneration = 0;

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
    if (WebNativeAudioPlayer.instance.isSupported) {
      await WebNativeAudioPlayer.instance.playSfxBytes(wav, mimeType: 'audio/wav');
      return;
    }
    try {
      await _sfxPlayer.stop();
      await _sfxPlayer.play(BytesSource(wav, mimeType: 'audio/wav'));
    } catch (_) {}
  }

  Future<void> stopSpeaking() async {
    _speakToken++;
    if (disableNativeAudioForTest) return;
    if (WebNativeAudioPlayer.instance.isSupported) {
      await WebNativeAudioPlayer.instance.stopVoice();
      return;
    }
    try {
      await _voicePlayerInstance?.stop();
    } catch (_) {}
  }

  /// Deterministic canonical clip ID shared across Flutter client, static audio packs,
  /// Go backend, and the one-time generator script (`scripts/generate_studio_audio_packs.mjs`).
  static String buildClipId(String text, String languageTag, String voiceName) {
    final langCode = languageTag.trim().toLowerCase().split('-').first;
    final normalized = text.trim();
    return sha256
        .convert(utf8.encode('$langCode|$voiceName|$normalized'))
        .toString()
        .substring(0, 24);
  }

  /// Returns the cache/file stem for normal (`<clipId>`) or dedicated natural slow (`<clipId>_slow`).
  static String buildClipFileKey(String clipId, {bool slow = false}) =>
      slow ? '${clipId}_slow' : clipId;

  /// Maps a [CourseLevel] enum to canonical lowercase CEFR pack filename stem (`a1`..`c2`).
  static String levelToPackCode(CourseLevel level) => level.badge.toLowerCase();

  /// Extracts the core spoken phrases packaged in `<level>.polpack` (with dedicated `_slow` clips).
  static List<String> extractSectionPhrases(CourseSection section) {
    final seen = <String>{};
    final out = <String>[];
    void addPhrase(String raw) {
      final clean = raw.trim();
      if (clean.isNotEmpty && seen.add(clean)) {
        out.add(clean);
      }
    }

    for (final unit in section.units) {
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
    return out;
  }

  /// Extracts EVERY interactive spoken phrase, sentence, option, and word-bank token
  /// belonging to a single CEFR section (e.g. A1) so no interactive chip or sentence is silent.
  static List<String> extractAllLessonSpeakables(CourseSection section, {String courseId = 'en'}) {
    final seen = <String>{};
    final out = <String>[];
    final persianRe = RegExp(r'[\u0600-\u06FF]');
    void addPhrase(String raw) {
      final clean = raw.trim();
      if (clean.isEmpty) return;
      if (courseId != 'ar' && persianRe.hasMatch(clean)) return;
      if (seen.add(clean)) {
        out.add(clean);
      }
    }

    for (final unit in section.units) {
      for (final lesson in unit.lessons) {
        for (final ex in lesson.exercises) {
          if (ex is VocabIntroExercise ||
              ex is ListeningExercise ||
              ex is SpeakingExercise) {
            addPhrase(ex.targetText);
          } else if (ex is MultipleChoiceExercise) {
            if (ex.isReverseFaToEn) {
              for (final opt in ex.options) {
                addPhrase(opt);
              }
            } else {
              addPhrase(ex.targetText);
            }
          } else if (ex is MatchingPairsExercise) {
            for (final pair in ex.pairs) {
              addPhrase(pair.$1);
            }
          } else if (ex is WordBankExercise) {
            addPhrase(ex.targetText);
            addPhrase(ex.correctAnswer);
            if (!ex.isLetterSpelling) {
              for (final tok in ex.orderedTokens) {
                addPhrase(tok);
              }
              for (final d in ex.distractors) {
                addPhrase(d);
              }
            }
          } else if (ex is FillBlankExercise) {
            if (ex.sentenceWithBlank.isNotEmpty && ex.correctAnswer.isNotEmpty) {
              addPhrase(ex.sentenceWithBlank.replaceAll('___', ex.correctAnswer));
            }
            for (final opt in ex.options) {
              addPhrase(opt);
            }
          } else if (ex is TypeTranslationExercise) {
            addPhrase(ex.targetText);
            for (final ans in ex.acceptedAnswers) {
              addPhrase(ans);
            }
          }
        }
      }
    }
    return out;
  }

  /// Returns all expected normal + dedicated slow clip keys for a single CEFR section.
  static List<String> expectedClipKeysForSection(
    LanguageCourse course,
    CourseSection section,
  ) {
    final narrator = narratorForLanguage(course.ttsLanguageTag);
    final phrases = extractSectionPhrases(section);
    final keys = <String>[];
    for (final phrase in phrases) {
      final id = buildClipId(phrase, course.ttsLanguageTag, narrator.voiceName);
      keys.add(id);
      keys.add(buildClipFileKey(id, slow: true));
    }
    return keys;
  }

  /// Extracts all unique spoken phrases belonging to a course for per-language audio pack syncing.
  static List<String> extractCoursePhrases(LanguageCourse course) {
    final seen = <String>{};
    final out = <String>[];
    for (final sec in course.sections) {
      for (final p in extractSectionPhrases(sec)) {
        if (seen.add(p)) out.add(p);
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

  /// Resolves which server base URL hosts static pre-generated `/audio/<lang>/<clipId>.mp3` and `.polpack` packs.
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

  Future<bool> _playBytesWithRate(
    Uint8List bytes, {
    required bool slow,
    required int token,
    String? fallbackUrl,
  }) async {
    if (token != _speakToken) return false;
    final mimeType = isMp3Bytes(bytes) ? 'audio/mpeg' : 'audio/wav';
    final rate = slow ? slowPlaybackRate : 1.0;

    if (WebNativeAudioPlayer.instance.isSupported) {
      final ok = await WebNativeAudioPlayer.instance.playVoiceBytes(
        bytes,
        mimeType: mimeType,
        playbackRate: rate,
      );
      if (ok || token != _speakToken) return ok;
      if (fallbackUrl != null && fallbackUrl.isNotEmpty) {
        return WebNativeAudioPlayer.instance.playVoiceUrl(
          fallbackUrl,
          playbackRate: rate,
        );
      }
      return false;
    }

    try {
      await _voicePlayer.setPlaybackRate(rate);
    } catch (_) {}
    if (token != _speakToken) return false;
    try {
      await _voicePlayer.play(BytesSource(bytes, mimeType: mimeType));
      if (slow && token == _speakToken) {
        try {
          await _voicePlayer.setPlaybackRate(rate);
        } catch (_) {}
      }
      return true;
    } catch (_) {
      if (fallbackUrl != null && fallbackUrl.isNotEmpty && token == _speakToken) {
        try {
          await _voicePlayer.setPlaybackRate(rate);
        } catch (_) {}
        try {
          await _voicePlayer.play(UrlSource(fallbackUrl, mimeType: mimeType));
          if (slow && token == _speakToken) {
            try {
              await _voicePlayer.setPlaybackRate(rate);
            } catch (_) {}
          }
          return true;
        } catch (_) {}
      }
      return false;
    }
  }

  Future<bool> _playFileWithRate(
    String path, {
    required bool slow,
    required int token,
  }) async {
    if (token != _speakToken) return false;
    final rate = slow ? slowPlaybackRate : 1.0;
    try {
      await _voicePlayer.setPlaybackRate(rate);
    } catch (_) {}
    if (token != _speakToken) return false;
    try {
      await _voicePlayer.play(DeviceFileSource(path));
      if (slow && token == _speakToken) {
        try {
          await _voicePlayer.setPlaybackRate(rate);
        } catch (_) {}
      }
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<bool> _playAndCache(
    String langCode,
    String clipKey,
    Uint8List playableBytes, {
    required bool slow,
    required int token,
    String? fallbackUrl,
  }) async {
    final ext = isMp3Bytes(playableBytes) ? 'mp3' : 'wav';
    String? savedPath;
    try {
      savedPath = await _cache.writeBytes(langCode, clipKey, playableBytes, ext: ext);
    } catch (_) {}
    if (token != _speakToken) return false;
    if (savedPath != null) {
      if (await _playFileWithRate(savedPath, slow: slow, token: token)) {
        return true;
      }
    }
    return _playBytesWithRate(
      playableBytes,
      slow: slow,
      token: token,
      fallbackUrl: fallbackUrl,
    );
  }

  /// Refreshes cached size & clip count for a single language (for Language Picker & Download UI).
  Future<LanguageAudioPackStatus> refreshLanguageStat(
    String languageCode, {
    int? totalClips,
    bool? isDownloading,
    int? failedClips,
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
      failedClips: failedClips ?? prev?.failedClips ?? 0,
      staticPackMissingOnServer:
          staticPackMissingOnServer ?? prev?.staticPackMissingOnServer ?? false,
    );
    final updated = Map<String, LanguageAudioPackStatus>.from(languagePacksNotifier.value);
    updated[lang] = next;
    languagePacksNotifier.value = updated;
    return next;
  }

  /// Returns true when the language's full audio pack (normal + dedicated slow) is already cached locally.
  Future<bool> isLanguagePackCached(LanguageCourse course) async {
    final lang = course.id.trim().toLowerCase();
    final phrases = extractCoursePhrases(course);
    if (phrases.isEmpty) return true;
    final stat = await _cache.languageStat(lang);
    return stat.clips >= phrases.length * 2;
  }

  /// Smart-scans persistent storage to check whether a specific CEFR level (`A1`..`C2`)
  /// already has all of its normal + slow audio clips extracted locally.
  Future<bool> isLevelPackCached(LanguageCourse course, CourseLevel level) async {
    final section = course.sections.firstWhere(
      (s) => s.level == level,
      orElse: () => course.sections.first,
    );
    final expectedKeys = expectedClipKeysForSection(course, section);
    return _packDownloader.isLevelFullyCached(
      courseId: course.id,
      expectedClipKeys: expectedKeys,
    );
  }

  void _emitLevelProgress(LevelPackProgress state) {
    final updated = Map<String, LevelPackProgress>.from(levelPacksNotifier.value);
    updated[state.packId] = state;
    levelPacksNotifier.value = updated;
  }

  /// Downloads ONE single resumable `.polpack` bundle for `(course, level)` using HTTP Range (`206`)
  /// and unpacks all normal + slow MP3 clips locally into persistent IndexedDB / disk cache.
  /// If previously interrupted, scans saved bytes and resumes cleanly from where it stopped!
  Future<LevelPackProgress> downloadLevelPack(
    LanguageCourse course,
    CourseLevel level,
  ) async {
    final lang = course.id.trim().toLowerCase();
    final levelCode = levelToPackCode(level);
    final packId = '$lang:$levelCode';
    final section = course.sections.firstWhere(
      (s) => s.level == level,
      orElse: () => course.sections.first,
    );
    final expectedKeys = expectedClipKeysForSection(course, section);
    final courseTotalClips = extractCoursePhrases(course).length * 2;

    if (disableNativeAudioForTest) {
      final done = LevelPackProgress(
        courseId: lang,
        levelCode: levelCode,
        phase: PackDownloadPhase.complete,
        unpackedClips: expectedKeys.length,
        totalClips: expectedKeys.length,
      );
      _emitLevelProgress(done);
      return done;
    }

    if (_activeLevelDownloads.contains(packId)) {
      return levelPacksNotifier.value[packId] ??
          LevelPackProgress(
            courseId: lang,
            levelCode: levelCode,
            phase: PackDownloadPhase.downloading,
            totalClips: expectedKeys.length,
          );
    }

    final settings = await AppPreferences.instance.load();
    final baseUrl = resolveStudioBaseUrl(settings.apiBaseUrl);
    if (baseUrl.isEmpty) {
      final err = LevelPackProgress(
        courseId: lang,
        levelCode: levelCode,
        phase: PackDownloadPhase.error,
        totalClips: expectedKeys.length,
        errorMessageFa: 'آدرس سرور برای دانلود بسته صوتی تنظیم نشده است.',
      );
      _emitLevelProgress(err);
      return err;
    }

    _activeLevelDownloads.add(packId);
    await refreshLanguageStat(lang, totalClips: courseTotalClips, isDownloading: true);
    try {
      final result = await _packDownloader.downloadAndUnpack(
        baseUrl: baseUrl,
        courseId: lang,
        levelCode: levelCode,
        expectedClipKeys: expectedKeys,
        onProgress: (p) {
          _emitLevelProgress(p);
        },
      );
      await refreshLanguageStat(
        lang,
        totalClips: courseTotalClips,
        isDownloading: false,
        failedClips: result.hasError ? 1 : 0,
      );
      return result;
    } finally {
      _activeLevelDownloads.remove(packId);
    }
  }

  Future<void> clearLanguageCache(String languageCode, {int totalClips = 0}) async {
    final lang = languageCode.trim().toLowerCase().split('-').first;
    await _cache.clearLanguage(lang);
    for (final lvl in CourseLevel.values) {
      await _cache.clearPartialPack('$lang:${levelToPackCode(lvl)}');
    }
    final nextLevels = Map<String, LevelPackProgress>.from(levelPacksNotifier.value)
      ..removeWhere((k, _) => k.startsWith('$lang:'));
    levelPacksNotifier.value = nextLevels;
    await refreshLanguageStat(
      lang,
      totalClips: totalClips,
      isDownloading: false,
      failedClips: 0,
      staticPackMissingOnServer: false,
    );
    await refreshGlobalCacheStat();
  }

  /// Refreshes global cross-language 50 MB LRU cache usage for Profile / Settings UI.
  Future<TotalAudioCacheStat> refreshGlobalCacheStat() async {
    final stat = await _cache.globalStat();
    globalCacheStatNotifier.value = stat;
    return stat;
  }

  /// Clears every cached audio clip across all languages and resets live cache stats.
  Future<void> clearAllAudioCache() async {
    _rollingPrefetchGeneration++;
    await _cache.clearAll();
    languagePacksNotifier.value = {};
    levelPacksNotifier.value = {};
    await refreshGlobalCacheStat();
  }

  /// Extracts unique speakable phrases for a small rolling window of lessons
  /// (current lesson + next 2 lessons), supporting both curated core lessons
  /// and auto-generated CEFR dynamic vocabulary lessons.
  static List<String> extractPhrasesForLessons({
    required List<LessonItem> lessons,
    UnifiedLevelPath? unifiedPath,
  }) {
    final seen = <String>{};
    final out = <String>[];

    void addPhrase(String raw) {
      final clean = raw.trim();
      if (clean.isNotEmpty && seen.add(clean)) {
        out.add(clean);
      }
    }

    for (final lesson in lessons) {
      if (lesson.isDynamicVocab && unifiedPath != null) {
        final entries = unifiedPath.entriesForLesson(lesson.id);
        for (final entry in entries) {
          addPhrase(entry.word);
          if (entry.exampleTarget.trim().isNotEmpty) {
            addPhrase(entry.exampleTarget);
          }
        }
        continue;
      }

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
        } else if (ex is WordBankExercise) {
          addPhrase(ex.targetText);
        }
      }
    }
    return out;
  }

  /// Duolingo-style silent rolling background prefetcher:
  /// Fetches ONLY the missing audio clips for `[currentLesson, next1, next2]`,
  /// cancels any older language/level prefetch immediately via generation token,
  /// and enforces the global 50 MB LRU cap while protecting the active window.
  Future<void> prefetchRollingLessons({
    required LanguageCourse course,
    required List<LessonItem> windowLessons,
    UnifiedLevelPath? unifiedPath,
    int maxConcurrency = 4,
  }) async {
    if (disableNativeAudioForTest || windowLessons.isEmpty) return;

    final gen = ++_rollingPrefetchGeneration;
    final narrator = narratorForLanguage(course.ttsLanguageTag);
    final langCode = narrator.languageCode;
    final voiceName = narrator.voiceName;

    final settings = await AppPreferences.instance.load();
    final baseUrl = resolveStudioBaseUrl(settings.apiBaseUrl);
    if (baseUrl.isEmpty || gen != _rollingPrefetchGeneration) return;

    final phrases = extractPhrasesForLessons(
      lessons: windowLessons.take(3).toList(),
      unifiedPath: unifiedPath,
    );
    if (phrases.isEmpty || gen != _rollingPrefetchGeneration) return;

    final clipIds = <String>[];
    final seenIds = <String>{};
    for (final phrase in phrases) {
      final id = buildClipId(phrase, course.ttsLanguageTag, voiceName);
      if (seenIds.add(id)) clipIds.add(id);
    }

    final protectedKeys = <String>{
      for (final id in clipIds) '$langCode:$id',
      for (final id in clipIds) '$langCode:${id}_slow',
    };

    final cachedKeys = await _cache.listCachedKeys(langCode);
    if (gen != _rollingPrefetchGeneration) return;

    final missing = clipIds.where((id) => !cachedKeys.contains(id)).toList();
    if (missing.isEmpty) {
      await _cache.evictGlobalLru(
        maxBytes: TotalAudioCacheStat.defaultMaxTotalBytes,
        protectedFullKeys: protectedKeys,
      );
      await refreshGlobalCacheStat();
      return;
    }

    var cursor = 0;
    final downloaded = <String, Uint8List>{};
    final workerCount = missing.length < maxConcurrency ? missing.length : maxConcurrency;

    Future<void> worker() async {
      while (true) {
        if (gen != _rollingPrefetchGeneration) return;
        final idx = cursor++;
        if (idx >= missing.length) return;
        final id = missing[idx];
        final bytes = await _fetchStaticMp3(baseUrl, langCode, id);
        if (gen != _rollingPrefetchGeneration) return;
        if (bytes != null && bytes.isNotEmpty) {
          downloaded[id] = bytes;
        }
      }
    }

    await Future.wait(List.generate(workerCount, (_) => worker()));
    if (gen != _rollingPrefetchGeneration) return;

    if (downloaded.isNotEmpty) {
      await _cache.writeBatch(langCode, downloaded);
    }
    await _cache.evictGlobalLru(
      maxBytes: TotalAudioCacheStat.defaultMaxTotalBytes,
      protectedFullKeys: protectedKeys,
    );
    await refreshLanguageStat(langCode);
    await refreshGlobalCacheStat();
  }

  /// Downloads ALL CEFR level `.polpack` bundles sequentially for the selected language
  /// (using single-file resumable downloads instead of hundreds of individual MP3 requests!).
  Future<void> prefetchLanguagePack(LanguageCourse course) async {
    if (disableNativeAudioForTest) return;
    final lang = course.id.trim().toLowerCase();
    if (_activePrefetches.contains(lang)) return;

    final targetTotal = extractCoursePhrases(course).length * 2;
    if (targetTotal == 0) return;

    _activePrefetches.add(lang);
    var failedCount = 0;
    await refreshLanguageStat(
      lang,
      totalClips: targetTotal,
      isDownloading: true,
      failedClips: 0,
      staticPackMissingOnServer: false,
    );

    try {
      for (final section in course.sections) {
        final res = await downloadLevelPack(course, section.level);
        if (res.hasError) {
          failedCount++;
        }
        await refreshLanguageStat(
          lang,
          totalClips: targetTotal,
          isDownloading: true,
          failedClips: failedCount,
        );
      }
    } catch (_) {
      failedCount++;
    } finally {
      _activePrefetches.remove(lang);
      await refreshLanguageStat(
        lang,
        totalClips: targetTotal,
        isDownloading: false,
        failedClips: failedCount,
      );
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

    try {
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
      final token = _speakToken;
      lastStudioErrorFa = null;

      final clipId = buildClipId(clean, languageTag, voiceName);
      final settings = await AppPreferences.instance.load();
      final serverBaseUrl = resolveStudioBaseUrl(settings.apiBaseUrl);

      // Helper to resolve cache -> bundled asset -> static pack for a specific key
      Future<StudioSpeakResult?> tryPlayStaticKey(
        String key, {
        required bool applyTimeStretchSlow,
      }) async {
        final staticUrl =
            serverBaseUrl.isNotEmpty ? '${serverBaseUrl}audio/$langCode/$key.mp3' : null;

        // 1. Per-language local cache (instant offline playback, zero network)
        final cachedPath = await _cache.cachedFilePath(langCode, key);
        if (cachedPath != null) {
          final played = await _playFileWithRate(
            cachedPath,
            slow: applyTimeStretchSlow,
            token: token,
          );
          if (played || token != _speakToken || isAuto) {
            return StudioSpeakResult(
              status: StudioSpeakStatus.playedFromCache,
              voiceName: voiceName,
            );
          }
        } else {
          final memBytes = await _cache.readBytes(langCode, key);
          if (memBytes != null) {
            final played = await _playBytesWithRate(
              memBytes,
              slow: applyTimeStretchSlow,
              token: token,
              fallbackUrl: staticUrl,
            );
            if (played || token != _speakToken || isAuto) {
              return StudioSpeakResult(
                status: StudioSpeakStatus.playedFromCache,
                voiceName: voiceName,
              );
            }
          }
        }

        if (token != _speakToken) {
          return StudioSpeakResult(
            status: StudioSpeakStatus.skippedDisabled,
            voiceName: voiceName,
          );
        }

        // 2. Bundled offline static MP3 asset
        final bundledBytes = await _loadBundledStaticAsset(langCode, key);
        if (bundledBytes != null) {
          await _playAndCache(
            langCode,
            key,
            bundledBytes,
            slow: applyTimeStretchSlow,
            token: token,
            fallbackUrl: staticUrl,
          );
          return StudioSpeakResult(
            status: StudioSpeakStatus.playedFromBundledAsset,
            voiceName: voiceName,
          );
        }

        // 3. Pre-generated static MP3 from server (`/audio/<lang>/<key>.mp3`)
        if (serverBaseUrl.isNotEmpty) {
          final staticBytes = await _fetchStaticMp3(serverBaseUrl, langCode, key);
          if (staticBytes != null) {
            await _playAndCache(
              langCode,
              key,
              staticBytes,
              slow: applyTimeStretchSlow,
              token: token,
              fallbackUrl: staticUrl,
            );
            await refreshLanguageStat(langCode);
            await refreshGlobalCacheStat();
            return StudioSpeakResult(
              status: StudioSpeakStatus.playedFromStaticPack,
              voiceName: voiceName,
            );
          }
        }
        return null;
      }

      // If slow mode requested, prefer dedicated natural slow clip (`<clipId>_slow.mp3`) at 1.0x!
      if (slow) {
        final slowKey = buildClipFileKey(clipId, slow: true);
        final slowResult = await tryPlayStaticKey(slowKey, applyTimeStretchSlow: false);
        if (slowResult != null) return slowResult;
      }

      // Normal clip (or fallback for slow when dedicated `_slow.mp3` isn't available yet)
      final normalResult = await tryPlayStaticKey(clipId, applyTimeStretchSlow: slow);
      if (normalResult != null) return normalResult;

      // Secondary normalized lookup: lowercase and edge-punctuation-stripped forms
      // (ensures capitalized chips like "Hello" or punctuated tokens like "you?" match vocab clips too)
      final candidates = <String>{};
      final stripped = clean.replaceAll(RegExp(r'^[?!.,;:«»"¡¿]+|[?!.,;:«»"¡¿]+$'), '').trim();
      if (stripped.isNotEmpty && stripped != clean) candidates.add(stripped);
      final lower = clean.toLowerCase();
      if (lower != clean) candidates.add(lower);
      final strippedLower = stripped.toLowerCase();
      if (strippedLower.isNotEmpty && strippedLower != clean) candidates.add(strippedLower);

      for (final alt in candidates) {
        if (token != _speakToken) break;
        final altId = buildClipId(alt, languageTag, voiceName);
        if (altId == clipId) continue;
        final altResult = await tryPlayStaticKey(altId, applyTimeStretchSlow: slow);
        if (altResult != null) return altResult;
      }

      if (token != _speakToken) {
        return StudioSpeakResult(
          status: StudioSpeakStatus.skippedDisabled,
          voiceName: voiceName,
        );
      }

      // 4. Optional BYOK Google AI Studio key ONLY for free-form Coach chat (never server-side TTS)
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
            await _playAndCache(langCode, clipId, playableBytes, slow: slow, token: token);
            await refreshLanguageStat(langCode);
            return StudioSpeakResult(
              status: StudioSpeakStatus.playedFromByokGoogleAi,
              voiceName: voiceName,
            );
          }
        }
      } catch (_) {}

      // Never fall back to robotic OS TTS or server-side runtime TTS!
      final errMsg =
          'فایل صوتی استاتیک گوینده «${narrator.displayNameFa}» برای این واژه در بسته پروژه یافت نشد.';
      lastStudioErrorFa = errMsg;
      if (!isAuto && token == _speakToken) {
        onStudioAudioUnavailable?.call(errMsg);
      }
      return StudioSpeakResult(
        status: StudioSpeakStatus.unavailable,
        voiceName: voiceName,
        errorMessageFa: errMsg,
      );
    } catch (_) {
      return StudioSpeakResult(
        status: StudioSpeakStatus.unavailable,
        voiceName: voiceName,
      );
    }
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
