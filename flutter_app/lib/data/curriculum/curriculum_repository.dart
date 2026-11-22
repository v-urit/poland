import 'dart:convert';
import 'package:flutter/services.dart' show rootBundle;
import '../models/models.dart';

class CurriculumRepository {
  CurriculumRepository._();

  static List<LanguageCourse> _courses = const [];
  static List<CoachScenario> _coachScenarios = const [];
  static List<ShopOffer> _shopOffers = const [];
  static bool _loaded = false;

  static bool get isLoaded => _loaded;
  static List<LanguageCourse> get allCourses => _courses;
  static List<CoachScenario> get coachScenarios => _coachScenarios;
  static List<ShopOffer> get shopOffers => _shopOffers;

  static Future<void> ensureLoaded() async {
    if (_loaded) return;
    final raw = await rootBundle.loadString('assets/curriculum/courses.json');
    loadFromJsonString(raw);
  }

  static void loadFromJsonString(String rawJson) {
    final decoded = jsonDecode(rawJson) as Map<String, dynamic>;
    _courses = (decoded['courses'] as List<dynamic>)
        .map((c) => LanguageCourse.fromJson(c as Map<String, dynamic>))
        .toList(growable: false);
    _coachScenarios = ((decoded['coachScenarios'] as List<dynamic>?) ?? const [])
        .map((s) => CoachScenario.fromJson(s as Map<String, dynamic>))
        .toList(growable: false);
    _shopOffers = ((decoded['shopOffers'] as List<dynamic>?) ?? const [])
        .map((o) => ShopOffer.fromJson(o as Map<String, dynamic>))
        .toList(growable: false);
    _loaded = true;
  }

  static LanguageCourse getCourse(String courseId) {
    if (_courses.isEmpty) {
      throw StateError('CurriculumRepository has not been loaded yet.');
    }
    return _courses.firstWhere(
      (c) => c.id == courseId,
      orElse: () => _courses.first,
    );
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
