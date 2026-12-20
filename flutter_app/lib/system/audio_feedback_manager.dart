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
import 'level_art_pack.dart';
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

  /// Calibrated pitch-preserved slow playback rate (0.74x makes slow mode clearly
  /// slower and syllable-distinct on top of our calmer natural-speed studio masters).
  static const double slowPlaybackRate = 0.74;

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

  final List<AudioPlayer?> _sfxPool = List<AudioPlayer?>.filled(3, null);
  int _sfxPoolIdx = 0;
  AudioPlayer? _voicePlayerInstance;

  AudioPlayer _nextNativeSfxPlayer() {
    final idx = _sfxPoolIdx;
    _sfxPoolIdx = (_sfxPoolIdx + 1) % _sfxPool.length;
    return _sfxPool[idx] ??= AudioPlayer();
  }

  AudioPlayer get _voicePlayer => _voicePlayerInstance ??= AudioPlayer();

  final http.Client _http = http.Client();
  final AudioFileCache _cache = LevelArtPack.storage;
  final _art = LevelArtPack.shared;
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

  /// Live cross-language offline audio footprint (unlimited, no automatic eviction).
  final ValueNotifier<TotalAudioCacheStat> globalCacheStatNotifier =
      ValueNotifier<TotalAudioCacheStat>(const TotalAudioCacheStat());

  final Set<String> _activePrefetches = {};
  final Map<String, PackDownloadCancelToken> _activeLevelCancelTokens = {};
  int _speakToken = 0;

  /// Optional UI hook invoked ONLY when manual playback cannot reach any studio voice source.
  void Function(String messageFa)? onStudioAudioUnavailable;

  String? lastStudioErrorFa;

  // Lazy-cached SFX WAV bytes
  int _correctIndex = 0, _wrongIndex = 0;
  late final _correctSounds = List.generate(3, AcousticSoundEngine.buildCorrectChimeWav);
  late final _wrongSounds = List.generate(3, AcousticSoundEngine.buildWrongChimeWav);
  final _effectsClock = Stopwatch()..start();
  int _quietUntil = 0;
  late final Uint8List _lessonCompleteWav = AcousticSoundEngine.buildLessonCompleteFanfareWav();
  late final Uint8List _goldenWav = AcousticSoundEngine.buildGoldenFanfareWav();
  late final Uint8List _chestOpenWav = AcousticSoundEngine.buildChestOpenFanfareWav();
  late final Uint8List _streakIgniteWav = AcousticSoundEngine.buildStreakIgniteWav();
  late final List<Uint8List> _statPopWavs = [
    AcousticSoundEngine.buildStatCardPopWav(0),
    AcousticSoundEngine.buildStatCardPopWav(1),
    AcousticSoundEngine.buildStatCardPopWav(2),
  ];
  late final Uint8List _pairWav = AcousticSoundEngine.buildPairMatchWav();
  late final Uint8List _tapWav = AcousticSoundEngine.buildSoftTapWav();
  late final Uint8List _tickWav = AcousticSoundEngine.buildTickWarningWav();

  static String narratorVoiceForLanguage(String languageTag) =>
      narratorForLanguage(languageTag).voiceName;

  Future<void> playCorrect() => _playSfxBytes(_correctSounds[_correctIndex++ % 3]);
  Future<void> playWrong() => _playSfxBytes(_wrongSounds[_wrongIndex++ % 3]);
  Future<void> playLessonCompleteFanfare() => _playSfxBytes(_lessonCompleteWav);
  Future<void> playGoldenCelebration() => _playSfxBytes(_goldenWav);
  Future<void> playChestOpenFanfare() => _playSfxBytes(_chestOpenWav);
  Future<void> playStreakIgnite() => _playSfxBytes(_streakIgniteWav);
  Future<void> playStatCardPop(int step) =>
      _playSfxBytes(_statPopWavs[step.clamp(0, _statPopWavs.length - 1)], subtle: true);
  Future<void> playPairMatch() => _playSfxBytes(_pairWav);
  Future<void> playSoftTap() => _playSfxBytes(_tapWav, subtle: true);
  Future<void> playTickWarning() => _playSfxBytes(_tickWav, subtle: true);

  Future<void> _playSfxBytes(Uint8List wav, {bool subtle = false}) async {
    if (!soundEffectsEnabled || disableNativeAudioForTest) return;
    // Suppress incidental taps and ticks while more important feedback plays.
    final now = _effectsClock.elapsedMilliseconds;
    if (subtle && now < _quietUntil) return;
    _quietUntil = now + (wav.length - 44) ~/ 48;
    if (WebNativeAudioPlayer.instance.isSupported) {
      await WebNativeAudioPlayer.instance.playSfxBytes(wav, mimeType: 'audio/wav');
      return;
    }
    try {
      final player = _nextNativeSfxPlayer();
      await player.stop();
      await player.play(BytesSource(wav, mimeType: 'audio/wav'));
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
              ex is SpeakingExercise ||
              ex is ImageSelectExercise) {
            addPhrase(ex.targetText);
          } else if (ex is MultipleChoiceExercise && !ex.isReverseFaToEn) {
            addPhrase(ex.targetText);
          } else if (ex is ChatCompleteExercise) {
            addPhrase(ex.speakerLineTarget);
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
          } else if (ex is ImageSelectExercise) {
            addPhrase(ex.targetText);
          } else if (ex is ChatCompleteExercise) {
            addPhrase(ex.speakerLineTarget);
            for (final opt in ex.options) {
              addPhrase(opt);
            }
          }
        }
      }
    }
    return out;
  }

  /// Returns all expected canonical studio clip keys for a single CEFR section
  /// (1 natural-speed studio master per phrase; slow mode uses pitch-preserved 0.76x playback).
  static List<String> expectedClipKeysForSection(
    LanguageCourse course,
    CourseSection section,
  ) {
    final narrator = narratorForLanguage(course.ttsLanguageTag);
    final phrases = extractSectionPhrases(section);
    final keys = <String>[];
    for (final phrase in phrases) {
      keys.add(buildClipId(phrase, course.ttsLanguageTag, narrator.voiceName));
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

  /// Returns true when the language's full studio audio pack is already cached locally.
  Future<bool> isLanguagePackCached(LanguageCourse course) async {
    final lang = course.id.trim().toLowerCase();
    final phrases = extractCoursePhrases(course);
    if (phrases.isEmpty) return true;
    final stat = await _cache.languageStat(lang);
    return stat.clips >= phrases.length;
  }

  /// Smart-scans persistent storage to check whether a specific CEFR level (`A1`..`C2`)
  /// already has all of its normal + slow audio clips extracted locally.
  Future<bool> isLevelPackCached(LanguageCourse course, CourseLevel level) async {
    final section = course.sections.firstWhere(
      (s) => s.level == level,
      orElse: () => course.sections.first,
    );
    final expectedKeys = expectedClipKeysForSection(course, section);
    final audioReady = await _packDownloader.isLevelFullyCached(
      courseId: course.id,
      expectedClipKeys: expectedKeys,
    );
    return audioReady && await _art.ready(await LevelArtPack.forSection(course.id, section));
  }

  void _emitLevelProgress(LevelPackProgress state) {
    final updated = Map<String, LevelPackProgress>.from(levelPacksNotifier.value);
    updated[state.packId] = state;
    levelPacksNotifier.value = updated;
  }

  /// Pauses an active CEFR level download cleanly without discarding saved bytes
  /// or already-unpacked sub-packs.
  void pauseLevelPackDownload(String courseId, CourseLevel level) {
    final packId = '${courseId.trim().toLowerCase()}:${levelToPackCode(level)}';
    _activeLevelCancelTokens[packId]?.cancel();
  }

  /// Pauses all active level downloads (e.g. before clearing cache or switching course).
  void pauseAllLevelDownloads({String? exceptPackId}) {
    for (final entry in _activeLevelCancelTokens.entries) {
      if (exceptPackId != null && entry.key == exceptPackId) continue;
      entry.value.cancel();
    }
  }

  /// Inspects local storage for `(course, level)` and publishes its current status
  /// (`complete`, `paused`, or `idle`) without starting network downloads.
  Future<LevelPackProgress?> scanLevelPackStatus(
    LanguageCourse course,
    CourseLevel level,
  ) async {
    if (disableNativeAudioForTest) return null;
    final lang = course.id.trim().toLowerCase();
    final levelCode = levelToPackCode(level);
    final packId = '$lang:$levelCode';
    if (_activeLevelCancelTokens.containsKey(packId)) {
      return levelPacksNotifier.value[packId];
    }
    final settings = await AppPreferences.instance.load();
    final baseUrl = resolveStudioBaseUrl(settings.apiBaseUrl);
    if (baseUrl.isEmpty) return null;
    final manifest = await _packDownloader.fetchLevelManifest(
      baseUrl: baseUrl,
      courseId: lang,
      levelCode: levelCode,
    );
    final status = await _packDownloader.inspectLocalLevelStatus(manifest: manifest);
    if (_activeLevelCancelTokens.containsKey(packId)) return levelPacksNotifier.value[packId];
    var combined = status;
    if (status.isComplete) {
      final section = course.sections.firstWhere((s) => s.level == level);
      final ids = await LevelArtPack.forSection(lang, section);
      final ready = await _art.ready(ids);
      combined = _withImages(status, ready ? PackDownloadPhase.complete : PackDownloadPhase.paused,
          ready ? ids.length : 0, ids.length);
    }
    if (_activeLevelCancelTokens.containsKey(packId)) return levelPacksNotifier.value[packId];
    _emitLevelProgress(combined);
    return combined;
  }

  LevelPackProgress _withImages(LevelPackProgress audio, PackDownloadPhase phase,
      int saved, int total, {String? error}) {
    return LevelPackProgress(
      courseId: audio.courseId, levelCode: audio.levelCode, phase: phase,
      totalClips: audio.totalClips, unpackedClips: audio.unpackedClips,
      totalBundles: audio.totalBundles, completedBundles: audio.completedBundles,
      savedImages: saved, imageCount: total, errorMessageFa: error,
    );
  }

  /// Downloads ALL `.polpack` bundles for an entire CEFR level (`A1`..`C2`) using
  /// HTTP Range (`206`) resumable chunks and unpacks every normal + slow MP3 locally.
  ///
  /// - If already complete on device: returns immediately with 0 HTTP requests.
  /// - If previously interrupted or paused: skips already-unpacked sub-packs and
  ///   resumes the interrupted sub-pack from the exact saved byte offset.
  /// - Never triggers automatic LRU eviction or 50 MB capping.
  Future<LevelPackProgress> downloadLevelPack(
    LanguageCourse course,
    CourseLevel level, {
    bool cancelOtherLevels = true,
  }) async {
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
        completedBundles: 1,
        totalBundles: 1,
      );
      _emitLevelProgress(done);
      return done;
    }

    if (cancelOtherLevels) {
      pauseAllLevelDownloads(exceptPackId: packId);
    }

    if (_activeLevelCancelTokens.containsKey(packId)) {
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

    if (_activeLevelCancelTokens.containsKey(packId)) {
      return levelPacksNotifier.value[packId] ?? LevelPackProgress(
          courseId: lang, levelCode: levelCode, phase: PackDownloadPhase.scanning);
    }
    final cancelToken = PackDownloadCancelToken();
    _activeLevelCancelTokens[packId] = cancelToken;
    try {
      await refreshLanguageStat(lang, totalClips: courseTotalClips, isDownloading: true);
      final audio = await _packDownloader.downloadLevelBundles(
        baseUrl: baseUrl,
        courseId: lang,
        levelCode: levelCode,
        cancelToken: cancelToken,
        onProgress: (p) {
          if (!p.isComplete) _emitLevelProgress(p);
        },
      );
      var result = audio;
      if (audio.isComplete) {
        var saved = 0;
        var count = 0;
        try {
          _emitLevelProgress(_withImages(audio, PackDownloadPhase.scanning, 0, 0));
          final ids = await LevelArtPack.forSection(lang, section);
          count = ids.length;
          await _art.download(baseUrl, ids, cancelToken, (done, total) {
            saved = done;
            _emitLevelProgress(_withImages(audio, PackDownloadPhase.downloading, done, total));
          });
          result = _withImages(audio, cancelToken.isCancelled
              ? PackDownloadPhase.paused : PackDownloadPhase.complete, saved, count);
        } catch (_) {
          result = _withImages(audio, cancelToken.isCancelled
              ? PackDownloadPhase.paused : PackDownloadPhase.error, saved, count,
              error: 'صداها ذخیره شدند. برای ادامهٔ دریافت تصاویر، اینترنت و فضای خالی را بررسی کن.');
        }
        _emitLevelProgress(result);
      }
      await refreshLanguageStat(
        lang,
        totalClips: courseTotalClips,
        isDownloading: false,
        failedClips: result.hasError ? 1 : 0,
      );
      await refreshGlobalCacheStat();
      return result;
    } finally {
      if (_activeLevelCancelTokens[packId] == cancelToken) {
        _activeLevelCancelTokens.remove(packId);
      }
    }
  }

  Future<void> clearLanguageCache(String languageCode, {int totalClips = 0}) async {
    final lang = languageCode.trim().toLowerCase().split('-').first;
    // Cancel any active downloads for this language first so nothing writes back
    for (final entry in _activeLevelCancelTokens.entries) {
      if (entry.key.startsWith('$lang:')) {
        entry.value.cancel();
      }
    }
    if (lang == LevelArtPack.namespace) {
      pauseAllLevelDownloads();
      await _art.drain();
      await _cache.clearLanguage(lang);
      _art.revision.value++;
      levelPacksNotifier.value = {};
      await refreshGlobalCacheStat();
      return;
    }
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

  /// Refreshes global cross-language offline audio storage statistics for Profile UI.
  Future<TotalAudioCacheStat> refreshGlobalCacheStat() async {
    final stat = await _cache.globalStat();
    globalCacheStatNotifier.value = stat;
    return stat;
  }

  /// Clears every cached audio clip across all languages and resets live stats.
  Future<void> clearAllAudioCache() async {
    pauseAllLevelDownloads();
    await _art.drain();
    await _cache.clearAll();
    _art.revision.value++;
    languagePacksNotifier.value = {};
    levelPacksNotifier.value = {};
    await refreshGlobalCacheStat();
  }

  /// Extracts unique speakable phrases for a list of lessons.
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
            ex is SpeakingExercise ||
            ex is ImageSelectExercise) {
          addPhrase(ex.targetText);
        } else if (ex is MultipleChoiceExercise && !ex.isReverseFaToEn) {
          addPhrase(ex.targetText);
        } else if (ex is ChatCompleteExercise) {
          addPhrase(ex.speakerLineTarget);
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

  /// Deprecated no-op: per-lesson rolling prefetching has been replaced by full
  /// resumable CEFR level pack downloads (`downloadLevelPack`).
  Future<void> prefetchRollingLessons({
    required LanguageCourse course,
    required List<LessonItem> windowLessons,
    UnifiedLevelPath? unifiedPath,
    int maxConcurrency = 4,
  }) async {}

  /// Downloads ALL CEFR level `.polpack` bundles sequentially for the selected language.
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
        final res = await downloadLevelPack(
          course,
          section.level,
          cancelOtherLevels: false,
        );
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

      // Slow mode: play our crystal-clear studio master at pitch-preserved 0.76x
      // (zero extra network 404s for legacy `_slow.mp3` when studio single-speed packs are active;
      // if a legacy `_slow` clip is already in local cache, still allow instant offline reuse).
      if (slow) {
        final slowKey = buildClipFileKey(clipId, slow: true);
        final hasCachedNormal =
            (await _cache.cachedFilePath(langCode, clipId)) != null ||
            (await _cache.readBytes(langCode, clipId)) != null;
        if (!hasCachedNormal) {
          final cachedSlowPath = await _cache.cachedFilePath(langCode, slowKey);
          final cachedSlowBytes =
              cachedSlowPath == null ? await _cache.readBytes(langCode, slowKey) : null;
          if (cachedSlowPath != null || cachedSlowBytes != null) {
            final slowResult = await tryPlayStaticKey(slowKey, applyTimeStretchSlow: false);
            if (slowResult != null) return slowResult;
          }
        }
      }

      // Play natural-speed studio master (at 1.0x for normal, or pitch-preserved 0.76x for slow)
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
