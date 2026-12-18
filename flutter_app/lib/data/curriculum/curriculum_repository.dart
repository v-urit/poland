import 'dart:convert';
import 'package:flutter/foundation.dart' show compute;
import 'package:flutter/services.dart' show rootBundle;
import '../models/models.dart';
import 'distractor_quality_filter.dart';

/// On-Demand Per-Language Curriculum Repository (Duolingo-style sharded loader).
///
/// Startup loads ONLY the tiny `assets/curriculum/manifest.json` (~7 KB) plus the single
/// active language shard (`assets/curriculum/courses/<lang>.json`, ~0.8–1.3 MB raw).
/// Other languages are fetched lazily when the user switches courses.
class CurriculumRepository {
  CurriculumRepository._();

  static final Map<String, LanguageCourse> _loadedCourses = {};
  static List<CourseSummary> _courseSummaries = const [];
  static List<CoachScenario> _coachScenarios = const [];
  static List<ShopOffer> _shopOffers = const [];
  static bool _manifestLoaded = false;
  static Future<void>? _manifestRequest;
  static final _courseRequests = <String, Future<LanguageCourse>>{};

  static bool get isLoaded => _manifestLoaded && _loadedCourses.isNotEmpty;
  static bool get isManifestLoaded => _manifestLoaded;

  /// Lightweight summaries for all 9 languages (available immediately after manifest load).
  static List<CourseSummary> get courseSummaries => _courseSummaries;

  /// Full loaded [LanguageCourse] instances in manifest order.
  static List<LanguageCourse> get allCourses {
    if (_courseSummaries.isNotEmpty) {
      return _courseSummaries
          .map((s) => _loadedCourses[s.id])
          .whereType<LanguageCourse>()
          .toList(growable: false);
    }
    return _loadedCourses.values.toList(growable: false);
  }

  static List<CoachScenario> get coachScenarios => _coachScenarios;
  static List<ShopOffer> get shopOffers => _shopOffers;

  static bool isCourseLoaded(String courseId) =>
      _loadedCourses.containsKey(courseId.trim().toLowerCase());

  static LanguageCourse? getCourseIfLoaded(String courseId) =>
      _loadedCourses[courseId.trim().toLowerCase()];

  static CourseSummary? getSummary(String courseId) {
    final cleanId = courseId.trim().toLowerCase();
    for (final s in _courseSummaries) {
      if (s.id.trim().toLowerCase() == cleanId) return s;
    }
    return null;
  }

  /// Loads the tiny manifest (~7 KB). If [activeCourseId] is provided, loads ONLY that
  /// single language shard (fast Duolingo startup). If omitted (e.g., full test suite),
  /// loads all language shards so synchronous multi-course access remains compatible.
  static Future<void> ensureLoaded({String? activeCourseId}) async {
    await ensureManifestLoaded();
    if (activeCourseId != null && activeCourseId.trim().isNotEmpty) {
      await ensureCourseLoaded(activeCourseId.trim());
    } else {
      await Future.wait(_courseSummaries.map((s) => ensureCourseLoaded(s.id)));
    }
  }

  static Future<void> ensureManifestLoaded() async {
    if (_manifestLoaded) return;
    await (_manifestRequest ??= _readManifest().whenComplete(() => _manifestRequest = null));
  }

  static Future<void> _readManifest() async {
    try {
      final raw = await rootBundle.loadString('assets/curriculum/manifest.json');
      loadManifestFromJsonString(raw);
      return;
    } catch (_) {
      // Fallback to legacy monolithic courses.json if manifest isn't bundled in a test harness
      final raw = await rootBundle.loadString('assets/curriculum/courses.json');
      loadFromJsonString(raw);
    }
  }

  static void loadManifestFromJsonString(String rawJson) {
    final decoded = jsonDecode(rawJson) as Map<String, dynamic>;
    _courseSummaries = ((decoded['courseSummaries'] as List<dynamic>?) ?? const [])
        .map((c) => CourseSummary.fromJson(c as Map<String, dynamic>))
        .toList(growable: false);
    _coachScenarios = ((decoded['coachScenarios'] as List<dynamic>?) ?? const [])
        .map((s) => CoachScenario.fromJson(s as Map<String, dynamic>))
        .toList(growable: false);
    _shopOffers = ((decoded['shopOffers'] as List<dynamic>?) ?? const [])
        .map((o) => ShopOffer.fromJson(o as Map<String, dynamic>))
        .toList(growable: false);
    _manifestLoaded = true;
  }

  static Future<LanguageCourse> ensureCourseLoaded(String courseId) async {
    final cleanId = courseId.trim().toLowerCase();
    final existing = _loadedCourses[cleanId];
    if (existing != null) return existing;

    await ensureManifestLoaded();
    final targetId = _courseSummaries.any((s) => s.id == cleanId)
        ? cleanId
        : (_courseSummaries.isNotEmpty ? _courseSummaries.first.id : 'en');
    final cached = _loadedCourses[targetId];
    if (cached != null) return cached;

    return _courseRequests.putIfAbsent(
      targetId,
      () => _readCourse(targetId).whenComplete(() {
        _courseRequests.remove(targetId);
      }),
    );
  }

  static Future<LanguageCourse> _readCourse(String id) async {
    final raw = await rootBundle.loadString('assets/curriculum/courses/$id.json', cache: false);
    final course = await compute(_parseCourse, raw, debugLabel: 'course-$id');
    _loadedCourses[course.id] = course;
    return course;
  }

  static LanguageCourse _parseCourse(String raw) => DistractorQualityFilter.sanitizeCourse(
        LanguageCourse.fromJson(jsonDecode(raw) as Map<String, dynamic>),
      );

  /// Legacy / unit-test loader accepting a full monolithic `courses.json` string.
  static void loadFromJsonString(String rawJson) {
    final decoded = jsonDecode(rawJson) as Map<String, dynamic>;
    final list = (decoded['courses'] as List<dynamic>)
        .map((c) => DistractorQualityFilter.sanitizeCourse(
              LanguageCourse.fromJson(c as Map<String, dynamic>),
            ))
        .toList(growable: false);
    _loadedCourses
      ..clear()
      ..addEntries(list.map((c) => MapEntry(c.id, c)));
    _courseSummaries = list.map(CourseSummary.fromCourse).toList(growable: false);
    _coachScenarios = ((decoded['coachScenarios'] as List<dynamic>?) ?? const [])
        .map((s) => CoachScenario.fromJson(s as Map<String, dynamic>))
        .toList(growable: false);
    _shopOffers = ((decoded['shopOffers'] as List<dynamic>?) ?? const [])
        .map((o) => ShopOffer.fromJson(o as Map<String, dynamic>))
        .toList(growable: false);
    _manifestLoaded = true;
  }

  static void resetForTest() {
    _loadedCourses.clear();
    _courseSummaries = const [];
    _coachScenarios = const [];
    _shopOffers = const [];
    _manifestLoaded = false;
  }

  static LanguageCourse getCourse(String courseId) {
    final cleanId = courseId.trim().toLowerCase();
    final direct = _loadedCourses[cleanId];
    if (direct != null) return direct;

    // Never substitute another loaded language (e.g., Spanish) when manifest already knows
    // the requested course's exact flag, Persian name, native name, and TTS tag (e.g., English).
    final summary = getSummary(cleanId);
    if (summary != null) {
      return LanguageCourse(
        id: summary.id,
        nameFa: summary.nameFa,
        nativeName: summary.nativeName,
        flagEmoji: summary.flagEmoji,
        ttsLanguageTag: summary.ttsLanguageTag,
        sections: const [],
      );
    }

    if (_loadedCourses.isNotEmpty) {
      return _loadedCourses.values.first;
    }
    if (_courseSummaries.isNotEmpty) {
      final first = _courseSummaries.first;
      return LanguageCourse(
        id: first.id,
        nameFa: first.nameFa,
        nativeName: first.nativeName,
        flagEmoji: first.flagEmoji,
        ttsLanguageTag: first.ttsLanguageTag,
        sections: const [],
      );
    }
    throw StateError('CurriculumRepository has not been loaded yet.');
  }

  static LessonItem? findLesson(String courseId, String lessonId) {
    final course = getCourse(courseId);
    for (final unit in course.units) {
      for (final lesson in unit.lessons) {
        if (lesson.id == lessonId) return lesson;
      }
    }
    return null;
  }

  static UnitItem? findUnit(String courseId, String unitId) {
    final course = getCourse(courseId);
    for (final unit in course.units) {
      if (unit.id == unitId) return unit;
    }
    return null;
  }

  static List<String> extractAllSpeakablePhrases(String courseId) {
    final course = getCourse(courseId);
    final seen = <String>{};
    final ordered = <String>[];

    void addPhrase(String text) {
      final clean = text.trim();
      if (clean.isEmpty || clean.contains('___')) return;
      if (seen.add(clean)) ordered.add(clean);
    }

    for (final unit in course.units) {
      for (final lesson in unit.lessons) {
        for (final ex in lesson.exercises) {
          switch (ex) {
            case ChatCompleteExercise():
              addPhrase(ex.speakerLineTarget);
              for (final option in ex.options) {
                addPhrase(option);
              }
            case ImageSelectExercise():
            case VocabIntroExercise():
              addPhrase(ex.targetText);
            case MultipleChoiceExercise():
              if (ex.speakTarget && !ex.isReverseFaToEn) {
                addPhrase(ex.targetText);
              }
              if (ex.isReverseFaToEn) {
                addPhrase(ex.correctAnswer);
              }
            case WordBankExercise():
              addPhrase(ex.correctAnswer);
            case MatchingPairsExercise():
              for (final p in ex.pairs) {
                addPhrase(p.$1);
              }
            case ListeningExercise():
              addPhrase(ex.targetText);
            case FillBlankExercise():
              addPhrase(ex.targetText);
            case TypeTranslationExercise():
              if (ex.acceptedAnswers.isNotEmpty) {
                addPhrase(ex.acceptedAnswers.first);
              }
            case SpeakingExercise():
              addPhrase(ex.targetText);
          }
        }
      }
    }
    return ordered;
  }
}
