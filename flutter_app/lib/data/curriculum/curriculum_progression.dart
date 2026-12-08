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
  /// - The user's currently anchored/jumped-to unit (`anchoredUnitId`) is unlocked immediately
  ///   so learners can jump straight to any unit (e.g. Unit 28) and start right there.
  /// - Any unit with existing progress or whose preceding unit is completed is unlocked.
  static bool isUnitUnlockedInList(
    List<UnitItem> units,
    int unitIndexInSection,
    Map<String, int> lessonCompletions, {
    String? anchoredUnitId,
  }) {
    if (unitIndexInSection < 0 || unitIndexInSection >= units.length) return false;
    if (unitIndexInSection == 0) return true;

    final targetUnit = units[unitIndexInSection];
    if (anchoredUnitId != null &&
        anchoredUnitId.isNotEmpty &&
        targetUnit.id == anchoredUnitId) {
      return true;
    }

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
    Map<String, int> lessonCompletions, {
    String? anchoredUnitId,
  }) {
    if (!isUnitUnlockedInList(
      units,
      unitIndexInSection,
      lessonCompletions,
      anchoredUnitId: anchoredUnitId,
    )) {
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
    Map<String, int> lessonCompletions, {
    String? anchoredUnitId,
  }) {
    if (!isUnitUnlockedInList(
      units,
      unitIndexInSection,
      lessonCompletions,
      anchoredUnitId: anchoredUnitId,
    )) {
      return false;
    }
    final unit = units[unitIndexInSection];
    return unit.lessons.every((l) => (lessonCompletions[l.id] ?? 0) >= 1);
  }

  /// Pure helper: when the learner completes a lesson in unit `U` (e.g. Lesson 1 of Unit 28),
  /// returns all untouched (`completions == 0`) lesson IDs belonging to preceding units `0 .. U-1`
  /// so they are auto-marked at Stage 1 (`completions = 1, isGolden = false`) without ever
  /// overwriting or downgrading lessons that already have `completions >= 1` (including Golden 4/4).
  static List<String> precedingLessonIdsToMarkStageOne({
    required List<UnitItem> allUnits,
    required String completedLessonId,
    required Map<String, int> existingCompletions,
  }) {
    if (allUnits.isEmpty || completedLessonId.trim().isEmpty) return const [];
    final targetUnitIdx = allUnits.indexWhere(
      (u) => u.lessons.any((l) => l.id == completedLessonId),
    );
    if (targetUnitIdx <= 0) return const [];

    final toMark = <String>[];
    for (var i = 0; i < targetUnitIdx; i++) {
      for (final lesson in allUnits[i].lessons) {
        if ((existingCompletions[lesson.id] ?? 0) <= 0) {
          toMark.add(lesson.id);
        }
      }
    }
    return toMark;
  }

  /// Finds the unit ID containing [lessonId] inside [allUnits], or null if not found.
  static String? unitIdContainingLesson(List<UnitItem> allUnits, String lessonId) {
    for (final unit in allUnits) {
      if (unit.lessons.any((l) => l.id == lessonId)) return unit.id;
    }
    return null;
  }

  /// Pure helper: returns the newly unlocked next `(unitId, lessonId)` after a lesson
  /// or timed boss is completed for the FIRST time (`prevCompletions == 0`).
  ///
  /// - Lesson `i` (not last in unit) -> `(unit.id, unit.lessons[i + 1].id)`
  /// - Last lesson of Unit `U` -> `(allUnits[U + 1].id, allUnits[U + 1].lessons.first.id)`
  /// - Timed boss of Unit `U` -> `(allUnits[U + 1].id, allUnits[U + 1].lessons.first.id)`
  static ({String unitId, String lessonId})? nextUnlockedLessonAfterFirstCompletion({
    required List<UnitItem> allUnits,
    String? completedLessonId,
    String? completedBossUnitId,
  }) {
    if (allUnits.isEmpty) return null;

    if (completedLessonId != null && completedLessonId.trim().isNotEmpty) {
      for (var uIdx = 0; uIdx < allUnits.length; uIdx++) {
        final unit = allUnits[uIdx];
        final lIdx = unit.lessons.indexWhere((l) => l.id == completedLessonId);
        if (lIdx == -1) continue;
        if (lIdx + 1 < unit.lessons.length) {
          return (unitId: unit.id, lessonId: unit.lessons[lIdx + 1].id);
        }
        // Last lesson of the unit -> next unit's Lesson 1 just unlocked!
        if (uIdx + 1 < allUnits.length && allUnits[uIdx + 1].lessons.isNotEmpty) {
          final nextUnit = allUnits[uIdx + 1];
          return (unitId: nextUnit.id, lessonId: nextUnit.lessons.first.id);
        }
        return null;
      }
    }

    if (completedBossUnitId != null && completedBossUnitId.trim().isNotEmpty) {
      final uIdx = allUnits.indexWhere((u) => u.id == completedBossUnitId);
      if (uIdx >= 0 && uIdx + 1 < allUnits.length && allUnits[uIdx + 1].lessons.isNotEmpty) {
        final nextUnit = allUnits[uIdx + 1];
        return (unitId: nextUnit.id, lessonId: nextUnit.lessons.first.id);
      }
    }

    return null;
  }

  /// Returns the lesson index that should show the active "شروع" cue in [unit]:
  /// prioritizes the first uncompleted (`completions == 0`) lesson so newly unlocked
  /// lessons immediately take focus, then falls back to the first non-golden (`< 4`).
  static int nextActiveLessonIndexInUnit(
    UnitItem unit,
    Map<String, int> lessonCompletions,
  ) {
    final firstUncompleted = unit.lessons.indexWhere(
      (l) => (lessonCompletions[l.id] ?? 0) == 0,
    );
    if (firstUncompleted != -1) return firstUncompleted;
    return unit.lessons.indexWhere(
      (l) => (lessonCompletions[l.id] ?? 0) < 4,
    );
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
