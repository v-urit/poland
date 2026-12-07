import '../models/models.dart';

/// Progression & unlock rules for Poland's unified CEFR A1-C2 learning path
/// (supporting both curated Core Grammar units and dynamic CEFR Vocabulary units).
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

  /// Unlock rule for any unit list (either core-only or unified `[core + vocab]` units).
  /// - Unit 0 (first Core Grammar unit) is always unlocked.
  /// - The FIRST Dynamic Vocab Unit is also unlocked immediately so learners can start
  ///   their CEFR vocabulary path at any time without being blocked behind grammar units.
  /// - Any unit with existing progress or whose preceding unit is completed is unlocked.
  static bool isUnitUnlockedInList(
    List<UnitItem> units,
    int unitIndexInSection,
    Map<String, int> lessonCompletions,
  ) {
    if (unitIndexInSection < 0 || unitIndexInSection >= units.length) return false;
    if (unitIndexInSection == 0) return true;

    final targetUnit = units[unitIndexInSection];
    if (targetUnit.lessons.any((l) => (lessonCompletions[l.id] ?? 0) >= 1)) {
      return true;
    }

    // First dynamic vocabulary unit in a unified level is always open as a parallel entry point
    if (targetUnit.isDynamicVocab && !units[unitIndexInSection - 1].isDynamicVocab) {
      return true;
    }

    final prevUnit = units[unitIndexInSection - 1];
    return prevUnit.lessons.every((l) => (lessonCompletions[l.id] ?? 0) >= 1);
  }

  static bool isLessonUnlockedInList(
    List<UnitItem> units,
    int unitIndexInSection,
    int lessonIndexInUnit,
    Map<String, int> lessonCompletions,
  ) {
    if (!isUnitUnlockedInList(units, unitIndexInSection, lessonCompletions)) {
      return false;
    }
    if (lessonIndexInUnit <= 0) return true;

    final unit = units[unitIndexInSection];
    if (lessonIndexInUnit >= unit.lessons.length) return false;

    final targetLesson = unit.lessons[lessonIndexInUnit];
    if ((lessonCompletions[targetLesson.id] ?? 0) >= 1) return true;

    final prevLesson = unit.lessons[lessonIndexInUnit - 1];
    return (lessonCompletions[prevLesson.id] ?? 0) >= 1;
  }

  static bool isTimedBossUnlockedInList(
    List<UnitItem> units,
    int unitIndexInSection,
    Map<String, int> lessonCompletions,
  ) {
    if (!isUnitUnlockedInList(units, unitIndexInSection, lessonCompletions)) {
      return false;
    }
    final unit = units[unitIndexInSection];
    return unit.lessons.every((l) => (lessonCompletions[l.id] ?? 0) >= 1);
  }

  static bool isUnitUnlocked(
    LanguageCourse course,
    int sectionIndex,
    int unitIndexInSection,
    Map<String, int> lessonCompletions,
  ) {
    if (!isSectionUnlocked(course, sectionIndex, lessonCompletions)) return false;
    return isUnitUnlockedInList(
      course.sections[sectionIndex].units,
      unitIndexInSection,
      lessonCompletions,
    );
  }

  static bool isLessonUnlocked(
    LanguageCourse course,
    int sectionIndex,
    int unitIndexInSection,
    int lessonIndexInUnit,
    Map<String, int> lessonCompletions,
  ) {
    if (!isSectionUnlocked(course, sectionIndex, lessonCompletions)) return false;
    return isLessonUnlockedInList(
      course.sections[sectionIndex].units,
      unitIndexInSection,
      lessonIndexInUnit,
      lessonCompletions,
    );
  }

  static bool isTimedBossUnlocked(
    LanguageCourse course,
    int sectionIndex,
    int unitIndexInSection,
    Map<String, int> lessonCompletions,
  ) {
    if (!isSectionUnlocked(course, sectionIndex, lessonCompletions)) return false;
    return isTimedBossUnlockedInList(
      course.sections[sectionIndex].units,
      unitIndexInSection,
      lessonCompletions,
    );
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
  /// (checking both core lesson IDs and dynamic vocab IDs `dv_<course>_<lvl>_...`).
  static int highestUnlockedSectionIndex(
    LanguageCourse course,
    Map<String, int> lessonCompletions,
  ) {
    var highest = 0;
    for (var i = 0; i < course.sections.length; i++) {
      final sec = course.sections[i];
      final lvlCode = sec.level.badge.toLowerCase();
      final dynamicPrefix = 'dv_${course.id}_${lvlCode}_';
      final hasCoreProgress = sec.units.any(
        (u) => u.lessons.any((l) => (lessonCompletions[l.id] ?? 0) >= 1),
      );
      final hasDynamicProgress = lessonCompletions.entries.any(
        (e) => e.value >= 1 && e.key.startsWith(dynamicPrefix),
      );
      if (hasCoreProgress || hasDynamicProgress) {
        highest = i;
      }
    }
    return highest;
  }
}
