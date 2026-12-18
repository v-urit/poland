/// Pure streak celebration models & deterministic transition rules for Mestra.
///
/// Covers:
/// - Day 1 ignition (first streak ever)
/// - Comeback after a break (returning after 2+ missed days when streak reset)
/// - Freeze-saved return (returning after 1 missed day protected by a streak freeze)
/// - Regular consecutive-day streak extension
/// - Milestone streak celebrations (7, 14, 30, 50, 100, 365 days)
enum StreakCelebrationKind {
  dayOneStart,
  comebackAfterBreak,
  freezeSaved,
  dailyContinue,
  milestone,
}

class StreakCelebrationEvent {
  final StreakCelebrationKind kind;
  final int previousStreak;
  final int newStreak;
  final int daysAway;
  final bool usedStreakFreeze;
  final Set<int> activeEpochDays;
  final int todayEpochDay;

  const StreakCelebrationEvent({
    required this.kind,
    required this.previousStreak,
    required this.newStreak,
    required this.daysAway,
    required this.usedStreakFreeze,
    required this.activeEpochDays,
    required this.todayEpochDay,
  });

  /// Interactive swipe-up / tap flame ignition runs for Day 1 start,
  /// freeze-saved return (یخ‌زدگی), and comeback after a break.
  bool get requiresInteractiveIgnition =>
      kind == StreakCelebrationKind.dayOneStart ||
      kind == StreakCelebrationKind.freezeSaved ||
      kind == StreakCelebrationKind.comebackAfterBreak;
}

class StreakTransitionResult {
  final int newStreak;
  final int newStreakFreezes;
  final StreakCelebrationEvent? celebration;

  const StreakTransitionResult({
    required this.newStreak,
    required this.newStreakFreezes,
    required this.celebration,
  });
}

class StreakTransitionCalculator {
  StreakTransitionCalculator._();

  static const Set<int> milestoneDays = {7, 14, 30, 50, 100, 200, 365};

  static StreakTransitionResult compute({
    required int previousStreak,
    required int previousLastActiveEpochDay,
    required int todayEpochDay,
    required int previousStreakFreezes,
    required bool alreadyCelebratedToday,
    required Set<int> existingActiveEpochDays,
  }) {
    final dayDiff = previousLastActiveEpochDay <= 0
        ? 0
        : (todayEpochDay - previousLastActiveEpochDay);
    final updatedActiveDays = <int>{...existingActiveEpochDays, todayEpochDay};

    int newStreak = previousStreak;
    int newFreezes = previousStreakFreezes;
    StreakCelebrationKind? kind;
    int displayPrevStreak = previousStreak;
    int daysAway = 0;
    bool usedFreeze = false;

    final isUnstartedDayOne =
        previousStreak <= 0 ||
        (previousStreak == 1 &&
            existingActiveEpochDays.isEmpty &&
            !alreadyCelebratedToday &&
            dayDiff <= 0);

    if (isUnstartedDayOne) {
      // Day 1: very first streak ignition!
      newStreak = 1;
      displayPrevStreak = 0;
      kind = StreakCelebrationKind.dayOneStart;
    } else if (dayDiff == 1) {
      // Consecutive Day 2, Day 3, Day 4... with NO freeze/break:
      // quietly increment streak without showing the full-screen ignition animation.
      newStreak = previousStreak + 1;
      displayPrevStreak = previousStreak;
      kind = null;
    } else if (dayDiff > 1) {
      if (previousStreakFreezes > 0 && dayDiff == 2) {
        // Missed 1 day — Streak Freeze (یخ‌زدگی) saved the streak!
        newFreezes = previousStreakFreezes - 1;
        newStreak = previousStreak + 1;
        displayPrevStreak = previousStreak;
        daysAway = 1;
        usedFreeze = true;
        kind = StreakCelebrationKind.freezeSaved;
      } else {
        // Returned after a break with no freeze — streak restarted at Day 1!
        newStreak = 1;
        displayPrevStreak = 0;
        daysAway = (dayDiff - 1).clamp(1, 999);
        kind = StreakCelebrationKind.comebackAfterBreak;
      }
    } else {
      // Same calendar day (dayDiff <= 0) after already active today: no repeat animation.
      kind = null;
    }

    final event = (kind != null && !alreadyCelebratedToday)
        ? StreakCelebrationEvent(
            kind: kind,
            previousStreak: displayPrevStreak,
            newStreak: newStreak,
            daysAway: daysAway,
            usedStreakFreeze: usedFreeze,
            activeEpochDays: updatedActiveDays,
            todayEpochDay: todayEpochDay,
          )
        : null;

    return StreakTransitionResult(
      newStreak: newStreak,
      newStreakFreezes: newFreezes,
      celebration: event,
    );
  }

  /// Builds the 7-day Persian week (Saturday..Friday) containing [todayEpochDay],
  /// returning each slot's short Persian weekday label, epochDay, active status, and isToday.
  static List<StreakWeekDaySlot> buildPersianWeekSlots({
    required int todayEpochDay,
    required Set<int> activeEpochDays,
    required int currentStreak,
  }) {
    const labels = ['ش', 'ی', 'د', 'س', 'چ', 'پ', 'ج'];
    final todayDate = DateTime.fromMillisecondsSinceEpoch(
      todayEpochDay * Duration.millisecondsPerDay,
      isUtc: true,
    );
    // Dart DateTime.weekday: Mon=1 .. Sat=6, Sun=7.
    // Persian week starts on Saturday (offset 0): Sat=0, Sun=1, Mon=2, Tue=3, Wed=4, Thu=5, Fri=6.
    final persianDayIndex = (todayDate.weekday + 1) % 7;
    final saturdayEpochDay = todayEpochDay - persianDayIndex;

    // Fallback backfill when migrating older profiles that didn't store epoch days yet
    final effectiveActive = <int>{...activeEpochDays};
    if (effectiveActive.isEmpty && currentStreak > 0) {
      final count = currentStreak.clamp(0, 7);
      for (var i = 0; i < count; i++) {
        effectiveActive.add(todayEpochDay - i);
      }
    }

    return List<StreakWeekDaySlot>.generate(7, (i) {
      final dayEpoch = saturdayEpochDay + i;
      return StreakWeekDaySlot(
        labelFa: labels[i],
        epochDay: dayEpoch,
        isCompleted: effectiveActive.contains(dayEpoch),
        isToday: dayEpoch == todayEpochDay,
        isFuture: dayEpoch > todayEpochDay,
      );
    });
  }
}

class StreakWeekDaySlot {
  final String labelFa;
  final int epochDay;
  final bool isCompleted;
  final bool isToday;
  final bool isFuture;

  const StreakWeekDaySlot({
    required this.labelFa,
    required this.epochDay,
    required this.isCompleted,
    required this.isToday,
    required this.isFuture,
  });
}
