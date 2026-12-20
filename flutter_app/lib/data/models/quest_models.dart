import 'dart:math';
import '../local/poland_entities.dart';

/// Clean flat-3D tiered reward chests for Mestra (مِسترا) Quests & Learning Path.
enum QuestBoxTier {
  bronze(
    tierOrder: 0,
    titleFa: 'صندوق برنز',
    rewardGems: 10,
    questPoints: 0,
    primaryHex: 0xFFC0702D,
    highlightHex: 0xFFF7D4B5,
    shadowHex: 0xFF7D4316,
    accentHex: 0xFFE9B080,
  ),
  sapphire(
    tierOrder: 1,
    titleFa: 'صندوق یاقوت',
    rewardGems: 15,
    questPoints: 1,
    primaryHex: 0xFF1CB0F6,
    highlightHex: 0xFFFFD43B,
    shadowHex: 0xFF0E88C7,
    accentHex: 0xFFE0F2FE,
  ),
  amethyst(
    tierOrder: 2,
    titleFa: 'صندوق آمتیست',
    rewardGems: 30,
    questPoints: 1,
    primaryHex: 0xFF9B51E0,
    highlightHex: 0xFFFFD43B,
    shadowHex: 0xFF722FB5,
    accentHex: 0xFFF3E8FF,
  ),
  radiantGold(
    tierOrder: 3,
    titleFa: 'صندوق طلا',
    rewardGems: 50,
    questPoints: 2,
    primaryHex: 0xFFFF7A1A,
    highlightHex: 0xFFFFE047,
    shadowHex: 0xFFD95300,
    accentHex: 0xFFFFF7CC,
  ),
  monthlyGrand(
    tierOrder: 4,
    titleFa: 'صندوق ماهانه',
    rewardGems: 150,
    questPoints: 0,
    primaryHex: 0xFF6D28D9,
    highlightHex: 0xFFFFD84D,
    shadowHex: 0xFF4C1D95,
    accentHex: 0xFFFFF3B0,
  );

  final int tierOrder;
  final String titleFa;
  final int rewardGems;
  final int questPoints;
  final int primaryHex;
  final int highlightHex;
  final int shadowHex;
  final int accentHex;

  const QuestBoxTier({
    required this.tierOrder,
    required this.titleFa,
    required this.rewardGems,
    required this.questPoints,
    required this.primaryHex,
    required this.highlightHex,
    required this.shadowHex,
    required this.accentHex,
  });

  int get dailySpread => switch (this) {
    QuestBoxTier.sapphire => 5,
    QuestBoxTier.amethyst => 5,
    QuestBoxTier.radiantGold => 10,
    _ => 0,
  };

  int get minimumGems => rewardGems - dailySpread;
  int get maximumGems => rewardGems + dailySpread;
  String get rangeFa => '$minimumGems تا $maximumGems الماس';

  // Divide only the variable portion. Existing path and monthly contracts
  // are independent of daily performance.
  int get qualityBudget => dailySpread * 4 ~/ 5;

  int startingGems(Random random, int difficulty, int streakWeeks) {
    final challenge = (dailySpread * (difficulty * 3 + streakWeeks) / 30).round();
    final surprise = random.nextInt(qualityBudget + 1);
    return minimumGems + challenge + surprise;
  }

  /// Award only the share of the quality budget crossed by this lesson.
  /// Adjacent intervals telescope, so splitting XP cannot multiply rewards.
  int qualityCredit(int before, int after, int target, int accuracy) {
    if (target <= 0 || after <= before || accuracy < 85) return 0;
    // Count full-credit milestones first, then select every other one
    // for the lower band so switching bands cannot exceed the budget.
    int milestones(int progress) => qualityBudget * progress ~/ target;
    final lo = milestones(before);
    final hi = milestones(after);
    return accuracy >= 95 ? hi - lo : hi ~/ 2 - lo ~/ 2;
  }

  /// Gem reward granted when this chest tier is opened directly along the learning path.
  int get pathRewardGems {
    switch (this) {
      case QuestBoxTier.bronze:
        return 10;
      case QuestBoxTier.sapphire:
        return 20;
      case QuestBoxTier.amethyst:
        return 30;
      case QuestBoxTier.radiantGold:
        return 50;
      case QuestBoxTier.monthlyGrand:
        return 150;
    }
  }

  /// Resolves the box tier deterministically from a [DailyQuestEntity] ID or gem reward
  /// without requiring SQLite schema migrations.
  static QuestBoxTier fromQuest(DailyQuestEntity quest) {
    final id = quest.id.toLowerCase();
    if (id.contains('_t1_') || id.startsWith('quest_xp_')) {
      return QuestBoxTier.sapphire;
    }
    if (id.contains('_t2_') || id.startsWith('quest_lessons_')) {
      return QuestBoxTier.amethyst;
    }
    if (id.contains('_t3_') ||
        id.startsWith('quest_perfect_') ||
        id.startsWith('quest_correct_') ||
        id.startsWith('quest_accuracy_')) {
      return QuestBoxTier.radiantGold;
    }
    if (quest.rewardGems >= 45) return QuestBoxTier.radiantGold;
    if (quest.rewardGems >= 25) return QuestBoxTier.amethyst;
    return QuestBoxTier.sapphire;
  }
}

/// Progressive difficulty tiers: starts gentle on early days so new learners
/// enjoy fast wins, then gradually ramps up as their habit & XP grow.
enum QuestDifficultyTier {
  starter(
    level: 1,
    badgeFa: 'شروع آسان',
    descriptionFa: 'مأموریت‌های سبک برای ساختن عادت روزانه',
  ),
  growing(
    level: 2,
    badgeFa: 'سطح متوسط',
    descriptionFa: 'هدف‌های متعادل‌تر متناسب با پیشرفت تو',
  ),
  master(
    level: 3,
    badgeFa: 'سطح حرفه‌ای',
    descriptionFa: 'چالش‌های جدی‌تر برای زبان‌آموزان پرتلاش',
  );

  final int level;
  final String badgeFa;
  final String descriptionFa;

  const QuestDifficultyTier({
    required this.level,
    required this.badgeFa,
    required this.descriptionFa,
  });
}

/// Pure Persian solar (Jalali) calendar metadata for the Monthly Ora Challenge.
class PersianMonthInfo {
  final int jalaliYear;
  final int jalaliMonth;
  final int jalaliDay;
  final int daysInMonth;
  final String monthNameFa;

  const PersianMonthInfo({
    required this.jalaliYear,
    required this.jalaliMonth,
    required this.jalaliDay,
    required this.daysInMonth,
    required this.monthNameFa,
  });

  String get monthKey => 'j$jalaliYear-${jalaliMonth.toString().padLeft(2, '0')}';

  String get challengeTitleFa => 'چالش $monthNameFa اُرا';

  int get daysRemaining => max(1, daysInMonth - jalaliDay + 1);

  static const List<String> _monthNames = [
    'فروردین',
    'اردیبهشت',
    'خرداد',
    'تیر',
    'مرداد',
    'شهریور',
    'مهر',
    'آبان',
    'آذر',
    'دی',
    'بهمن',
    'اسفند',
  ];

  /// Converts a Gregorian [DateTime] to Persian Jalali month info using standard
  /// astronomical epoch math (exact across 1900..2100).
  factory PersianMonthInfo.fromDateTime(DateTime dt) {
    final local = dt.toLocal();
    final gy = local.year;
    final gm = local.month;
    final gd = local.day;

    const gdm = [0, 31, 59, 90, 120, 151, 181, 212, 243, 273, 304, 334];
    final gy2 = (gm > 2) ? (gy + 1) : gy;
    var days = 355666 +
        (365 * gy) +
        ((gy2 + 3) ~/ 4) -
        ((gy2 + 99) ~/ 100) +
        ((gy2 + 399) ~/ 400) +
        gd +
        gdm[gm - 1];
    var jy = -1595 + (33 * (days ~/ 12053));
    days %= 12053;
    jy += 4 * (days ~/ 1461);
    days %= 1461;
    if (days > 365) {
      jy += (days - 1) ~/ 365;
      days = (days - 1) % 365;
    }
    final int jm;
    final int jd;
    if (days < 186) {
      jm = 1 + (days ~/ 31);
      jd = 1 + (days % 31);
    } else {
      jm = 7 + ((days - 186) ~/ 30);
      jd = 1 + ((days - 186) % 30);
    }

    final int monthLength;
    if (jm <= 6) {
      monthLength = 31;
    } else if (jm <= 11) {
      monthLength = 30;
    } else {
      monthLength = _isJalaliLeapYear(jy) ? 30 : 29;
    }

    return PersianMonthInfo(
      jalaliYear: jy,
      jalaliMonth: jm,
      jalaliDay: jd,
      daysInMonth: monthLength,
      monthNameFa: _monthNames[(jm - 1).clamp(0, 11)],
    );
  }

  static bool _isJalaliLeapYear(int jy) {
    const breaks = [
      -61, 9, 38, 199, 426, 686, 756, 818, 1111, 1181, 1210,
      1635, 2060, 2097, 2192, 2262, 2324, 2394, 2456, 3178,
    ];
    var jp = breaks[0];
    var jump = 0;
    for (var i = 1; i < breaks.length; i++) {
      final jm = breaks[i];
      jump = jm - jp;
      if (jy < jm) break;
      jp = jm;
    }
    var n = jy - jp;
    if (jump - n < 6) {
      n = n - jump + ((jump + 4) ~/ 33) * 33;
    }
    var leap = (((n + 1) % 33) - 1) % 4;
    if (leap == -1) leap = 4;
    return leap == 0;
  }

  static int hoursRemainingToday([DateTime? now]) {
    final dt = (now ?? DateTime.now()).toLocal();
    final remaining = 24 - dt.hour;
    return remaining.clamp(1, 24);
  }
}

/// Pure snapshot of the user's Monthly Ora Challenge progress (0..30 Quest Points).
class MonthlyChallengeSnapshot {
  static const int defaultTargetPoints = 30;

  final String monthKey;
  final String monthNameFa;
  final String titleFa;
  final int daysRemaining;
  final int pointsEarned;
  final int targetPoints;
  final bool grandBoxClaimed;

  const MonthlyChallengeSnapshot({
    required this.monthKey,
    required this.monthNameFa,
    required this.titleFa,
    required this.daysRemaining,
    required this.pointsEarned,
    this.targetPoints = defaultTargetPoints,
    this.grandBoxClaimed = false,
  });

  double get progress =>
      targetPoints <= 0 ? 0.0 : (pointsEarned / targetPoints).clamp(0.0, 1.0);

  bool get isCompleted => pointsEarned >= targetPoints;

  bool get canClaimGrandBox => isCompleted && !grandBoxClaimed;
}

/// Deterministic progressive daily quest generator:
/// Day 1–3 learners get quick, welcoming objectives; Day 4–9 get medium targets;
/// Day 10+ learners unlock deeper goals including high-accuracy & multi-lesson quests.
class ProgressiveQuestGenerator {
  ProgressiveQuestGenerator._();

  static QuestDifficultyTier resolveDifficulty({
    required int activeDaysCount,
    required int streakDays,
    required int totalXp,
  }) {
    final experienceDays = max(activeDaysCount, streakDays);
    if (experienceDays <= 3 && totalXp < 140) {
      return QuestDifficultyTier.starter;
    }
    if (experienceDays <= 9 && totalXp < 520) {
      return QuestDifficultyTier.growing;
    }
    return QuestDifficultyTier.master;
  }

  static List<DailyQuestEntity> generateDailyQuests({
    required int todayEpochDay,
    required int activeDaysCount,
    required int streakDays,
    required int totalXp,
  }) {
    final difficulty = resolveDifficulty(
      activeDaysCount: activeDaysCount,
      streakDays: streakDays,
      totalXp: totalXp,
    );

    // Freeze goals and the reward roll when the repository creates the day.
    final level = difficulty.index;
    final wave = todayEpochDay % 3;
    final weeks = (streakDays ~/ 7).clamp(0, 6);
    final xp = [15, 35, 55][level] + wave * 5 + weeks * 5;
    final lessons = 2 + level + weeks ~/ 3 + todayEpochDay % 2;
    final qualityLessons = lessons + 1 + weeks ~/ 4;
    final accuracy = [80, 85, 90][wave];
    final random = Random();
    DailyQuestEntity goal(QuestBoxTier tier, String key, String title, int target) =>
        DailyQuestEntity(
          id: 'quest_${key}_t${tier.tierOrder}_$todayEpochDay',
          titleFa: title,
          subtitleFa: tier.rangeFa,
          targetCount: target,
          rewardGems: tier.startingGems(random, level, weeks),
          dateEpochDay: todayEpochDay,
        );
    return [
      goal(QuestBoxTier.sapphire, 'xp', 'کسب $xp امتیاز تجربه', xp),
      goal(QuestBoxTier.amethyst, 'lessons', 'تکمیل $lessons درس', lessons),
      goal(QuestBoxTier.radiantGold, 'accuracy_$accuracy',
          '$qualityLessons درس با دقت حداقل $accuracy٪', qualityLessons),
    ];
  }

  /// Applies lesson results to today's quests and returns the updated entities
  /// plus the conditional [LessonQuestUpdateEvent] (only flagged to show if ≥1 quest
  /// transitioned from incomplete -> complete during THIS lesson).
  static ({
    List<DailyQuestEntity> updatedQuests,
    LessonQuestUpdateEvent? overlayEvent,
    int pointsEarnedThisLesson,
  }) evaluateLessonProgress({
    required List<DailyQuestEntity> currentQuests,
    required int xpDelta,
    required int lessonsDelta,
    required int correctDelta,
    required int accuracyPercent,
    required int monthlyPointsBefore,
    required PersianMonthInfo monthInfo,
  }) {
    if (currentQuests.isEmpty) {
      return (
        updatedQuests: const [],
        overlayEvent: null,
        pointsEarnedThisLesson: 0,
      );
    }

    final updated = <DailyQuestEntity>[];
    final deltas = <QuestProgressDelta>[];
    final newlyCompletedIds = <String>[];
    var pointsEarned = 0;

    for (final q in currentQuests) {
      var add = 0;
      final id = q.id.toLowerCase();
      if (id.startsWith('quest_xp_')) {
        add = xpDelta;
      } else if (id.startsWith('quest_lessons_')) {
        add = lessonsDelta;
      } else if (id.startsWith('quest_accuracy_')) {
        final threshold = int.tryParse(id.split('_')[2]) ?? 90;
        add = accuracyPercent >= threshold && lessonsDelta > 0 ? 1 : 0;
      } else if (id.startsWith('quest_correct_') || id.startsWith('quest_perfect_')) {
        add = correctDelta;
      }

      final prev = q.currentCount;
      final next = min(q.targetCount, prev + add);
      final wasComplete = prev >= q.targetCount;
      final isNowComplete = next >= q.targetCount;
      final justCompleted = !wasComplete && isNowComplete;
      final tier = QuestBoxTier.fromQuest(q);

      if (justCompleted) {
        newlyCompletedIds.add(q.id);
        pointsEarned += tier.questPoints;
      }

      // Preserve already-completed boxes, including older fixed-value ones.
      final bonus = !wasComplete && !q.claimed && lessonsDelta > 0 && correctDelta > 0
          ? tier.qualityCredit(prev, next, q.targetCount, accuracyPercent)
          : 0;
      final nextEntity = q.copyWith(
        currentCount: next,
        rewardGems: bonus == 0 ? q.rewardGems : min(tier.maximumGems, q.rewardGems + bonus),
      );
      updated.add(nextEntity);
      deltas.add(
        QuestProgressDelta(
          questId: q.id,
          titleFa: q.titleFa,
          previousCount: prev,
          newCount: next,
          targetCount: q.targetCount,
          rewardGems: nextEntity.rewardGems,
          claimed: q.claimed,
          justCompleted: justCompleted,
          boxTier: tier,
        ),
      );
    }

    if (newlyCompletedIds.isEmpty) {
      return (
        updatedQuests: updated,
        overlayEvent: null,
        pointsEarnedThisLesson: 0,
      );
    }

    final monthlyAfter = min(
      MonthlyChallengeSnapshot.defaultTargetPoints,
      monthlyPointsBefore + pointsEarned,
    );

    return (
      updatedQuests: updated,
      pointsEarnedThisLesson: pointsEarned,
      overlayEvent: LessonQuestUpdateEvent(
        pointsEarnedThisLesson: pointsEarned,
        newlyCompletedQuestIds: newlyCompletedIds,
        questDeltas: deltas,
        monthlyTitleFa: monthInfo.challengeTitleFa,
        monthlyMonthNameFa: monthInfo.monthNameFa,
        monthlyPointsBefore: monthlyPointsBefore,
        monthlyPointsAfter: monthlyAfter,
        monthlyTargetPoints: MonthlyChallengeSnapshot.defaultTargetPoints,
        monthlyDaysRemaining: monthInfo.daysRemaining,
      ),
    );
  }
}

class QuestProgressDelta {
  final String questId;
  final String titleFa;
  final int previousCount;
  final int newCount;
  final int targetCount;
  final int rewardGems;
  final bool claimed;
  final bool justCompleted;
  final QuestBoxTier boxTier;

  const QuestProgressDelta({
    required this.questId,
    required this.titleFa,
    required this.previousCount,
    required this.newCount,
    required this.targetCount,
    required this.rewardGems,
    required this.claimed,
    required this.justCompleted,
    required this.boxTier,
  });

  bool get isCompleted => newCount >= targetCount;

  double get previousProgress =>
      targetCount <= 0 ? 0.0 : (previousCount / targetCount).clamp(0.0, 1.0);

  double get newProgress =>
      targetCount <= 0 ? 0.0 : (newCount / targetCount).clamp(0.0, 1.0);

  QuestProgressDelta copyWith({bool? claimed}) => QuestProgressDelta(
        questId: questId,
        titleFa: titleFa,
        previousCount: previousCount,
        newCount: newCount,
        targetCount: targetCount,
        rewardGems: rewardGems,
        claimed: claimed ?? this.claimed,
        justCompleted: justCompleted,
        boxTier: boxTier,
      );
}

class LessonQuestUpdateEvent {
  final int pointsEarnedThisLesson;
  final List<String> newlyCompletedQuestIds;
  final List<QuestProgressDelta> questDeltas;
  final String monthlyTitleFa;
  final String monthlyMonthNameFa;
  final int monthlyPointsBefore;
  final int monthlyPointsAfter;
  final int monthlyTargetPoints;
  final int monthlyDaysRemaining;

  const LessonQuestUpdateEvent({
    required this.pointsEarnedThisLesson,
    required this.newlyCompletedQuestIds,
    required this.questDeltas,
    required this.monthlyTitleFa,
    required this.monthlyMonthNameFa,
    required this.monthlyPointsBefore,
    required this.monthlyPointsAfter,
    required this.monthlyTargetPoints,
    required this.monthlyDaysRemaining,
  });

  bool get hasNewlyCompletedQuest => newlyCompletedQuestIds.isNotEmpty;

  LessonQuestUpdateEvent markQuestClaimed(String questId) {
    return LessonQuestUpdateEvent(
      pointsEarnedThisLesson: pointsEarnedThisLesson,
      newlyCompletedQuestIds: newlyCompletedQuestIds,
      questDeltas: questDeltas
          .map((d) => d.questId == questId ? d.copyWith(claimed: true) : d)
          .toList(growable: false),
      monthlyTitleFa: monthlyTitleFa,
      monthlyMonthNameFa: monthlyMonthNameFa,
      monthlyPointsBefore: monthlyPointsBefore,
      monthlyPointsAfter: monthlyPointsAfter,
      monthlyTargetPoints: monthlyTargetPoints,
      monthlyDaysRemaining: monthlyDaysRemaining,
    );
  }
}

/// Pure helper for post-lesson summary stat cards (Total XP, Accuracy %, Elapsed Time).
class LessonPerformanceFormatter {
  LessonPerformanceFormatter._();

  static int computeAccuracyPercent({
    required int correctCount,
    required int wrongCount,
  }) {
    final total = correctCount + wrongCount;
    if (total <= 0) return 100;
    return ((correctCount * 100) / total).round().clamp(0, 100);
  }

  static String accuracyLabelFa(int accuracyPercent) {
    if (accuracyPercent >= 95) return 'فوق‌العاده';
    if (accuracyPercent >= 80) return 'عالی';
    if (accuracyPercent >= 60) return 'خوب';
    return 'پرتلاش';
  }

  static String speedLabelFa(int elapsedSeconds) {
    if (elapsedSeconds <= 90) return 'سریع';
    if (elapsedSeconds <= 200) return 'خوش‌ریتم';
    return 'با دقت';
  }

  static String formatDurationMmSs(int totalSeconds) {
    final safe = totalSeconds.clamp(1, 5999);
    final mins = safe ~/ 60;
    final secs = safe % 60;
    return '$mins:${secs.toString().padLeft(2, '0')}';
  }
}

/// Specification for a single tiered reward chest placed between lessons on the learning path.
class PathRewardChestSpec {
  final String id;
  final String afterLessonId;
  final int globalLessonIndex;
  final QuestBoxTier tier;
  final int rewardGems;

  const PathRewardChestSpec({
    required this.id,
    required this.afterLessonId,
    required this.globalLessonIndex,
    required this.tier,
    required this.rewardGems,
  });

  String get titleFa => 'پاداش مسیر · ${tier.titleFa}';
}

/// Pure, deterministic pseudo-random planner for learning-path reward chests.
///
/// Design rules:
/// - Minimum spacing is ALWAYS at least [minLessonsBetweenChests] (3 lessons) before
///   the first chest and between any two consecutive chests, varying pseudo-randomly
///   across 3, 4, or 5 lessons so placements feel natural rather than rigid.
/// - Weighted tier variety: mostly the lowest tier ([QuestBoxTier.bronze], ~58%),
///   blended with [QuestBoxTier.sapphire] (~25%), [QuestBoxTier.amethyst] (~12%),
///   and rare [QuestBoxTier.radiantGold] (~5%). Never spawns more than 3 bronze
///   chests in a row so learners always experience exciting higher-tier surprises.
class PathChestPlanner {
  PathChestPlanner._();

  static const int minLessonsBetweenChests = 3;
  static const int maxLessonsBetweenChests = 5;

  /// Deterministic FNV-1a + avalanche mix for uniform pseudo-random placement per course/level.
  static int _stableHash(String input) {
    var hash = 0x811c9dc5;
    for (var i = 0; i < input.length; i++) {
      hash ^= input.codeUnitAt(i);
      hash = (hash * 0x01000193) & 0x7fffffff;
    }
    hash ^= (hash >> 16);
    hash = (hash * 0x45d9f3b) & 0x7fffffff;
    hash ^= (hash >> 16);
    return hash;
  }

  /// Plans reward chests across an ordered list of lesson IDs and returns a map keyed
  /// by `afterLessonId` (the lesson immediately preceding each chest on the S-curve).
  static Map<String, PathRewardChestSpec> planForLessonIds({
    required String courseId,
    required String levelCode,
    required List<String> orderedLessonIds,
  }) {
    if (orderedLessonIds.length < minLessonsBetweenChests) {
      return const {};
    }

    final cid = courseId.trim().toLowerCase();
    final lvl = levelCode.trim().toLowerCase();
    final result = <String, PathRewardChestSpec>{};

    var cursor = -1;
    var slotIndex = 0;
    var consecutiveBronze = 0;

    while (true) {
      final gapHash = _stableHash('$cid:$lvl:gap:$slotIndex');
      const gapSpan = maxLessonsBetweenChests - minLessonsBetweenChests + 1;
      // First chest starts cleanly after 3 or 4 lessons so learners meet a chest in Unit 1
      final gap = slotIndex == 0
          ? minLessonsBetweenChests + (gapHash % 2)
          : minLessonsBetweenChests + (gapHash % gapSpan);
      final targetIndex = cursor + gap;

      // Never place a chest right on the very last lesson of the whole level if there is no next lesson,
      // unless the entire level is tiny (>= 3 lessons).
      if (targetIndex >= orderedLessonIds.length) break;

      final afterLessonId = orderedLessonIds[targetIndex];
      final tierHash = _stableHash('$cid:$lvl:tier:$slotIndex:$afterLessonId');
      final roll = tierHash % 100;

      QuestBoxTier tier;
      if (roll < 64) {
        tier = QuestBoxTier.bronze;
      } else if (roll < 85) {
        tier = QuestBoxTier.sapphire;
      } else if (roll < 95) {
        tier = QuestBoxTier.amethyst;
      } else {
        tier = QuestBoxTier.radiantGold;
      }

      // Guarantee variety: never more than 3 lowest-tier bronze chests consecutively
      if (tier == QuestBoxTier.bronze) {
        consecutiveBronze++;
        if (consecutiveBronze >= 4) {
          tier = (tierHash ~/ 100).isEven
              ? QuestBoxTier.sapphire
              : QuestBoxTier.amethyst;
          consecutiveBronze = 0;
        }
      } else {
        consecutiveBronze = 0;
      }

      result[afterLessonId] = PathRewardChestSpec(
        id: 'path_chest_${cid}_${lvl}_$afterLessonId',
        afterLessonId: afterLessonId,
        globalLessonIndex: targetIndex,
        tier: tier,
        rewardGems: tier.pathRewardGems,
      );

      cursor = targetIndex;
      slotIndex++;
    }

    return result;
  }
}

