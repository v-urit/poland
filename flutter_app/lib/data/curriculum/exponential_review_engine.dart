import '../local/poland_entities.dart';
import '../models/models.dart';

/// Poland's Transparent Exponential Spaced-Repetition Engine.
///
/// Exact interval ladder (in calendar days):
///   Day 1 (lesson finished) -> 2 -> 4 -> 8 -> 16 -> 32 -> 64 -> 128 -> 256 -> GOLDEN (retired forever!)
///
/// Rules:
///   1. When a lesson (or vocab batch) is completed on Day D, its words enter at
///      `intervalDays = 2`, `dueDateEpochDay = D + 2`, `isGolden = false`.
///   2. On a due review day (`today >= dueDateEpochDay`):
///      - Correct on first try in today's session:
///          * If `intervalDays >= 256` -> `isGolden = true` (mastered permanently, never shown for practice again).
///          * Otherwise -> `intervalDays = nextInterval(intervalDays)` (`1->2, 2->4, 4->8, ..., 128->256`),
///            `dueDateEpochDay = today + nextInterval`.
///      - Wrong during today's session:
///          * Stays in the active session queue (re-queued to the end so user practices it again before finishing today).
///          * Next interval is HALVED: `newInterval = halveInterval(intervalDays)` (e.g. `4 -> 2`, `8 -> 4`, `2 -> 1`),
///            `dueDateEpochDay = today + newInterval`, so it joins the cohort due in `newInterval` days!
class ExponentialReviewEngine {
  static const List<int> intervalLadder = <int>[1, 2, 4, 8, 16, 32, 64, 128, 256];
  static const int maxIntervalDays = 256;

  /// Returns the next doubled step on the ladder (`1->2, 2->4, ..., 128->256`).
  /// Callers should check `intervalDays >= maxIntervalDays` first to promote to Golden.
  static int nextInterval(int currentIntervalDays) {
    if (currentIntervalDays <= 1) return 2;
    for (var i = 0; i < intervalLadder.length - 1; i++) {
      if (currentIntervalDays <= intervalLadder[i]) {
        return intervalLadder[i + 1];
      }
    }
    return maxIntervalDays;
  }

  /// Halves the interval on a mistake (`256->128, 128->64, ..., 4->2, 2->1, 1->1`).
  static int halveInterval(int currentIntervalDays) {
    if (currentIntervalDays <= 2) return 1;
    final halved = currentIntervalDays ~/ 2;
    // Snap cleanly to the nearest valid ladder rung <= halved
    var snapped = 1;
    for (final rung in intervalLadder) {
      if (rung <= halved) snapped = rung;
    }
    return snapped;
  }

  /// Creates the initial schedule entry when a word is first learned on [todayEpochDay].
  /// First scheduled review is 2 days after completion (`today + 2`).
  static ReviewWordScheduleEntity createInitialSchedule({
    required String wordKey,
    required String courseId,
    required String targetText,
    required String meaningFa,
    required String pronunciationFa,
    required String sourceLessonId,
    required String sourceLessonTitleFa,
    required int todayEpochDay,
    String cefrLevel = 'a1',
    String grammarTipFa = '',
  }) {
    return ReviewWordScheduleEntity(
      wordKey: wordKey,
      courseId: courseId,
      cefrLevel: cefrLevel,
      targetText: targetText.trim(),
      meaningFa: meaningFa.trim(),
      pronunciationFa: pronunciationFa.trim(),
      grammarTipFa: grammarTipFa.trim(),
      sourceLessonId: sourceLessonId,
      sourceLessonTitleFa: sourceLessonTitleFa,
      intervalDays: 2,
      learnedEpochDay: todayEpochDay,
      lastReviewedEpochDay: todayEpochDay,
      dueDateEpochDay: todayEpochDay + 2,
      isGolden: false,
      reviewCount: 0,
      mistakeCount: 0,
    );
  }

  /// Applies the outcome of reviewing [item] on [todayEpochDay].
  ///
  /// - If [correctOnFirstTry] is `true`:
  ///   * At 256 days -> promotes to permanent `isGolden = true`.
  ///   * Below 256 days -> doubles interval and schedules `todayEpochDay + nextInterval`.
  /// - If [correctOnFirstTry] is `false`:
  ///   * Halves interval (`interval ~/ 2`, min `1`) and schedules `todayEpochDay + halved`
  ///     so the word merges into the cohort due in `halved` days.
  static ReviewWordScheduleEntity applyReviewOutcome(
    ReviewWordScheduleEntity item, {
    required bool correctOnFirstTry,
    required int todayEpochDay,
  }) {
    if (item.isGolden) return item;

    if (correctOnFirstTry) {
      if (item.intervalDays >= maxIntervalDays) {
        return item.copyWith(
          intervalDays: maxIntervalDays,
          lastReviewedEpochDay: todayEpochDay,
          dueDateEpochDay: todayEpochDay,
          isGolden: true,
          reviewCount: item.reviewCount + 1,
        );
      }
      final next = nextInterval(item.intervalDays);
      return item.copyWith(
        intervalDays: next,
        lastReviewedEpochDay: todayEpochDay,
        dueDateEpochDay: todayEpochDay + next,
        isGolden: false,
        reviewCount: item.reviewCount + 1,
      );
    } else {
      final halved = halveInterval(item.intervalDays);
      return item.copyWith(
        intervalDays: halved,
        lastReviewedEpochDay: todayEpochDay,
        dueDateEpochDay: todayEpochDay + halved,
        isGolden: false,
        reviewCount: item.reviewCount + 1,
        mistakeCount: item.mistakeCount + 1,
      );
    }
  }

  /// Returns only non-golden words that are due on or before [todayEpochDay].
  static List<ReviewWordScheduleEntity> getDueWords(
    Iterable<ReviewWordScheduleEntity> items, {
    required String courseId,
    required int todayEpochDay,
  }) {
    final due = items
        .where((w) =>
            w.courseId == courseId &&
            !w.isGolden &&
            w.dueDateEpochDay <= todayEpochDay)
        .toList();
    due.sort((a, b) {
      final cmpDate = a.dueDateEpochDay.compareTo(b.dueDateEpochDay);
      if (cmpDate != 0) return cmpDate;
      final cmpInt = a.intervalDays.compareTo(b.intervalDays);
      if (cmpInt != 0) return cmpInt;
      return a.wordKey.compareTo(b.wordKey);
    });
    return due;
  }

  /// Groups today's due words by their originating lesson/batch for clean display
  /// on Tab 1 ("صفحه کلی — مرور امروز").
  static List<DueLessonBatch> groupDueWordsByLesson(
    List<ReviewWordScheduleEntity> dueWords,
  ) {
    final map = <String, List<ReviewWordScheduleEntity>>{};
    for (final w in dueWords) {
      final key = w.sourceLessonId.isNotEmpty ? w.sourceLessonId : 'vocab_${w.cefrLevel}';
      map.putIfAbsent(key, () => <ReviewWordScheduleEntity>[]).add(w);
    }
    final batches = <DueLessonBatch>[];
    for (final entry in map.entries) {
      final list = entry.value;
      final minInterval = list.map((e) => e.intervalDays).reduce((a, b) => a < b ? a : b);
      final maxInterval = list.map((e) => e.intervalDays).reduce((a, b) => a > b ? a : b);
      batches.add(DueLessonBatch(
        batchId: entry.key,
        titleFa: list.first.sourceLessonTitleFa.isNotEmpty
            ? list.first.sourceLessonTitleFa
            : 'واژگان سطح ${list.first.cefrLevel.toUpperCase()}',
        minIntervalDays: minInterval,
        maxIntervalDays: maxInterval,
        words: list,
      ));
    }
    batches.sort((a, b) => a.minIntervalDays.compareTo(b.minIntervalDays));
    return batches;
  }

  /// Builds per-language review card summaries for all languages where the user
  /// has learned at least 1 word.
  static List<LanguageReviewSummary> buildLanguageSummaries(
    Iterable<ReviewWordScheduleEntity> allItems, {
    required int todayEpochDay,
  }) {
    final byCourse = <String, List<ReviewWordScheduleEntity>>{};
    for (final item in allItems) {
      byCourse.putIfAbsent(item.courseId, () => <ReviewWordScheduleEntity>[]).add(item);
    }

    final summaries = <LanguageReviewSummary>[];
    for (final entry in byCourse.entries) {
      final list = entry.value;
      final due = list.where((w) => !w.isGolden && w.dueDateEpochDay <= todayEpochDay).toList();
      final golden = list.where((w) => w.isGolden).length;
      final upcoming = list
          .where((w) => !w.isGolden && w.dueDateEpochDay > todayEpochDay)
          .map((w) => w.dueDateEpochDay)
          .toList()
        ..sort();
      final dueBatches = groupDueWordsByLesson(due);
      summaries.add(LanguageReviewSummary(
        courseId: entry.key,
        totalLearnedWords: list.length,
        dueWordsToday: due.length,
        dueLessonsToday: dueBatches.length,
        goldenWords: golden,
        nextDueEpochDay: upcoming.isEmpty ? null : upcoming.first,
      ));
    }

    summaries.sort((a, b) {
      final cmpDue = b.dueWordsToday.compareTo(a.dueWordsToday);
      if (cmpDue != 0) return cmpDue;
      return b.totalLearnedWords.compareTo(a.totalLearnedWords);
    });
    return summaries;
  }

  /// Extracts unique taught target words/phrases from a completed [LessonItem].
  static List<ExtractedLessonWord> extractWordsFromLesson(LessonItem lesson) {
    final seen = <String>{};
    final out = <ExtractedLessonWord>[];

    void addWord(String target, String meaningFa, String tip) {
      final cleanTarget = target.trim();
      final cleanMeaning = meaningFa.trim();
      if (cleanTarget.isEmpty || cleanMeaning.isEmpty) return;
      final norm = cleanTarget.toLowerCase();
      if (seen.contains(norm)) return;
      seen.add(norm);
      out.add(ExtractedLessonWord(
        targetText: cleanTarget,
        meaningFa: cleanMeaning,
        grammarTipFa: tip.trim(),
      ));
    }

    for (final ex in lesson.exercises) {
      if (ex is VocabIntroExercise) {
        addWord(ex.targetText, ex.meaningFa, ex.grammarTipFa);
      } else if (ex is MultipleChoiceExercise && !ex.isReverseFaToEn) {
        addWord(ex.targetText, ex.correctAnswer, ex.grammarTipFa);
      } else if (ex is MatchingPairsExercise) {
        for (final pair in ex.pairs) {
          addWord(pair.$1, pair.$2, ex.grammarTipFa);
        }
      } else if (ex is SpeakingExercise) {
        addWord(ex.targetText, ex.meaningFa, ex.grammarTipFa);
      }
    }
    return out;
  }

  /// Human-readable Persian label for an interval stage.
  static String stageLabelFa(ReviewWordScheduleEntity item) {
    if (item.isGolden) return 'طلایی (تسلط همیشگی)';
    if (item.intervalDays == 1) return 'دوره ۱ روزه (مرور تقویتی)';
    return 'دوره ${item.intervalDays} روزه';
  }

  /// Human-readable Persian countdown from [todayEpochDay] to `dueDateEpochDay`.
  static String dueCountdownFa(ReviewWordScheduleEntity item, int todayEpochDay) {
    if (item.isGolden) return 'دیگر در تمرین تکرار نمی‌شود';
    final diff = item.dueDateEpochDay - todayEpochDay;
    if (diff <= 0) return 'آماده مرور امروز';
    if (diff == 1) return 'مرور فردا';
    return 'مرور $diff روز دیگر';
  }
}

class ExtractedLessonWord {
  final String targetText;
  final String meaningFa;
  final String grammarTipFa;

  const ExtractedLessonWord({
    required this.targetText,
    required this.meaningFa,
    required this.grammarTipFa,
  });
}

class DueLessonBatch {
  final String batchId;
  final String titleFa;
  final int minIntervalDays;
  final int maxIntervalDays;
  final List<ReviewWordScheduleEntity> words;

  const DueLessonBatch({
    required this.batchId,
    required this.titleFa,
    required this.minIntervalDays,
    required this.maxIntervalDays,
    required this.words,
  });
}

class LanguageReviewSummary {
  final String courseId;
  final int totalLearnedWords;
  final int dueWordsToday;
  final int dueLessonsToday;
  final int goldenWords;
  final int? nextDueEpochDay;

  const LanguageReviewSummary({
    required this.courseId,
    required this.totalLearnedWords,
    required this.dueWordsToday,
    required this.dueLessonsToday,
    required this.goldenWords,
    required this.nextDueEpochDay,
  });
}

/// Pure, testable state machine for Today's Unified Review Session.
///
/// Behavior:
///   - Starts with today's due words in queue order.
///   - On CORRECT answer:
///       * Removes the item from the remaining queue.
///       * If it was NOT previously missed in this session -> records `correctOnFirstTry = true`
///         (doubles interval, or promotes to Golden if at 256 days!).
///       * If it WAS previously missed in this session -> records `correctOnFirstTry = false`
///         (halves interval so it lands with the `interval / 2` cohort!).
///   - On WRONG answer:
///       * Marks the word as `missedInSession`.
///       * Appends the word to the END of the active queue so the user sees it again
///         after finishing the other cards in today's session until they get it right!
class TodayReviewSessionMachine {
  TodayReviewSessionMachine(List<ReviewWordScheduleEntity> initialDueWords)
      : _initialTotal = initialDueWords.length,
        _queue = List<ReviewWordScheduleEntity>.from(initialDueWords);

  final int _initialTotal;
  final List<ReviewWordScheduleEntity> _queue;
  final Set<String> _missedWordKeys = <String>{};
  final Map<String, ReviewWordScheduleEntity> _updatedByKey = <String, ReviewWordScheduleEntity>{};
  int _completedUniqueCount = 0;

  int get initialTotal => _initialTotal;
  int get remainingCount => _queue.length;
  int get completedUniqueCount => _completedUniqueCount;
  bool get isFinished => _queue.isEmpty;
  ReviewWordScheduleEntity? get currentWord => _queue.isEmpty ? null : _queue.first;
  Set<String> get missedWordKeys => Set<String>.unmodifiable(_missedWordKeys);
  List<ReviewWordScheduleEntity> get finalUpdatedSchedules => _updatedByKey.values.toList();

  double get progress =>
      _initialTotal == 0 ? 1.0 : (_completedUniqueCount / _initialTotal).clamp(0.0, 1.0);

  ReviewStepResult submitAnswer({
    required bool isCorrect,
    required int todayEpochDay,
  }) {
    if (_queue.isEmpty) {
      throw StateError('No active review word in queue.');
    }
    final current = _queue.removeAt(0);
    final alreadyMissed = _missedWordKeys.contains(current.wordKey);

    if (isCorrect) {
      final updated = ExponentialReviewEngine.applyReviewOutcome(
        current,
        correctOnFirstTry: !alreadyMissed,
        todayEpochDay: todayEpochDay,
      );
      _updatedByKey[current.wordKey] = updated;
      _completedUniqueCount++;
      return ReviewStepResult(
        word: current,
        wasCorrect: true,
        wasPreviouslyMissed: alreadyMissed,
        requeuedInSession: false,
        updatedSchedule: updated,
      );
    } else {
      _missedWordKeys.add(current.wordKey);
      // Keep the word inside today's practice queue at the end so user practices it again!
      _queue.add(current);
      final previewHalved = ExponentialReviewEngine.applyReviewOutcome(
        current,
        correctOnFirstTry: false,
        todayEpochDay: todayEpochDay,
      );
      _updatedByKey[current.wordKey] = previewHalved;
      return ReviewStepResult(
        word: current,
        wasCorrect: false,
        wasPreviouslyMissed: alreadyMissed,
        requeuedInSession: true,
        updatedSchedule: previewHalved,
      );
    }
  }
}

class ReviewStepResult {
  final ReviewWordScheduleEntity word;
  final bool wasCorrect;
  final bool wasPreviouslyMissed;
  final bool requeuedInSession;
  final ReviewWordScheduleEntity updatedSchedule;

  const ReviewStepResult({
    required this.word,
    required this.wasCorrect,
    required this.wasPreviouslyMissed,
    required this.requeuedInSession,
    required this.updatedSchedule,
  });
}
