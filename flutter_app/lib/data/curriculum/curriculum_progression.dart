import '../models/models.dart';

/// Strict anti-leak progression rules for Poland's CEFR A1-C2 learning path.
class CurriculumProgression {
  CurriculumProgression._();

  /// Every CEFR level (A1..C2) is freely accessible so learners can start at
  /// A2, B2, C1, etc. without being blocked by earlier levels.
  static bool isSectionUnlocked(
    LanguageCourse course,
    int sectionIndex,
    Map<String, int> lessonCompletions,
  ) {
    return sectionIndex >= 0 && sectionIndex < course.sections.length;
  }

  static bool isUnitUnlocked(
    LanguageCourse course,
    int sectionIndex,
    int unitIndexInSection,
    Map<String, int> lessonCompletions,
  ) {
    if (!isSectionUnlocked(course, sectionIndex, lessonCompletions)) return false;
    if (unitIndexInSection <= 0) return true;

    final section = course.sections[sectionIndex];
    final targetUnit =
        (unitIndexInSection < section.units.length) ? section.units[unitIndexInSection] : null;
    if (targetUnit == null) return false;

    if (targetUnit.lessons.any((l) => (lessonCompletions[l.id] ?? 0) >= 1)) {
      return true;
    }

    final prevUnit = section.units[unitIndexInSection - 1];
    return prevUnit.lessons.every((l) => (lessonCompletions[l.id] ?? 0) >= 1);
  }

  static bool isLessonUnlocked(
    LanguageCourse course,
    int sectionIndex,
    int unitIndexInSection,
    int lessonIndexInUnit,
    Map<String, int> lessonCompletions,
  ) {
    if (!isUnitUnlocked(course, sectionIndex, unitIndexInSection, lessonCompletions)) {
      return false;
    }
    if (lessonIndexInUnit <= 0) return true;

    final unit = course.sections[sectionIndex].units[unitIndexInSection];
    final targetLesson =
        (lessonIndexInUnit < unit.lessons.length) ? unit.lessons[lessonIndexInUnit] : null;
    if (targetLesson == null) return false;

    if ((lessonCompletions[targetLesson.id] ?? 0) >= 1) return true;
    final prevLesson = unit.lessons[lessonIndexInUnit - 1];
    return (lessonCompletions[prevLesson.id] ?? 0) >= 1;
  }

  static bool isTimedBossUnlocked(
    LanguageCourse course,
    int sectionIndex,
    int unitIndexInSection,
    Map<String, int> lessonCompletions,
  ) {
    if (!isUnitUnlocked(course, sectionIndex, unitIndexInSection, lessonCompletions)) {
      return false;
    }
    final unit = course.sections[sectionIndex].units[unitIndexInSection];
    return unit.lessons.every((l) => (lessonCompletions[l.id] ?? 0) >= 1);
  }

  static List<LessonItem> unlockedLessonsFor(
    LanguageCourse course,
    Map<String, int> lessonCompletions,
  ) {
    final result = <LessonItem>[];
    for (var sIdx = 0; sIdx < course.sections.length; sIdx++) {
      final section = course.sections[sIdx];
      if (!isSectionUnlocked(course, sIdx, lessonCompletions)) continue;
      for (var uIdx = 0; uIdx < section.units.length; uIdx++) {
        final unit = section.units[uIdx];
        if (!isUnitUnlocked(course, sIdx, uIdx, lessonCompletions)) continue;
        for (var lIdx = 0; lIdx < unit.lessons.length; lIdx++) {
          if (isLessonUnlocked(course, sIdx, uIdx, lIdx, lessonCompletions)) {
            result.add(unit.lessons[lIdx]);
          }
        }
      }
    }
    return result;
  }

  static List<LessonItem> completedOrStarterLessonsFor(
    LanguageCourse course,
    Map<String, int> lessonCompletions,
  ) {
    final completed = course.units
        .expand((u) => u.lessons)
        .where((l) => (lessonCompletions[l.id] ?? 0) >= 1)
        .toList();
    if (completed.isNotEmpty) return completed;
    final first = course.sections.isNotEmpty &&
            course.sections.first.units.isNotEmpty &&
            course.sections.first.units.first.lessons.isNotEmpty
        ? course.sections.first.units.first.lessons.first
        : null;
    return first != null ? [first] : const [];
  }

  /// Returns the highest CEFR section index where the user has recorded progress
  /// (or 0 / A1 when starting fresh), so returning users resume right where they left off.
  static int highestUnlockedSectionIndex(
    LanguageCourse course,
    Map<String, int> lessonCompletions,
  ) {
    var highest = 0;
    for (var i = 0; i < course.sections.length; i++) {
      final hasProgress = course.sections[i].units.any(
        (u) => u.lessons.any((l) => (lessonCompletions[l.id] ?? 0) >= 1),
      );
      if (hasProgress) {
        highest = i;
      }
    }
    return highest;
  }
}
