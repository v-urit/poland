import '../../../data/models/models.dart';
import '../animated_poland_panda.dart';

/// Describes a single Ora placement alongside a lesson row on the serpentine learning path.
class OraPathPlacement {
  /// Lesson index inside the unit where Ora appears (`0 .. lessons.length - 1`).
  final int lessonIndex;

  /// Horizontal side relative to RTL layout:
  /// `true` => `PositionedDirectional(start: inset)` (visual RIGHT in RTL),
  /// `false` => `PositionedDirectional(end: inset)` (visual LEFT in RTL).
  final bool onStartSide;

  /// Horizontal edge inset in logical pixels.
  final double edgeInset;

  /// Rendered orb diameter in logical pixels.
  final double size;

  /// Expressive mood tailored to the unit theme, progress, and slot.
  final PandaMood mood;

  const OraPathPlacement({
    required this.lessonIndex,
    required this.onStartSide,
    required this.edgeInset,
    required this.size,
    required this.mood,
  });
}

/// Complete Ora choreography for a single unit on the learning path.
class UnitOraChoreography {
  /// One or two non-overlapping placements along the unit's S-curve lesson nodes.
  final List<OraPathPlacement> lessonPlacements;

  /// Optional playful Ora peeking beside the mid-unit treasure chest (left open side).
  final PandaMood? chestSideMood;

  /// Mood for the unit's end-of-unit Timed Boss / Gate card.
  final PandaMood bossMood;

  /// Primary thematic mood for the unit's guidebook sheet.
  final PandaMood guideMood;

  const UnitOraChoreography({
    required this.lessonPlacements,
    required this.chestSideMood,
    required this.bossMood,
    required this.guideMood,
  });

  OraPathPlacement? placementAtLesson(int lessonIndex) {
    for (final p in lessonPlacements) {
      if (p.lessonIndex == lessonIndex) return p;
    }
    return null;
  }
}

/// Pure, deterministic choreographer that assigns varied positions and unit-themed
/// moods to **Ora (اُرا)** along the learning path, mid-unit chests, gates, and guidebooks.
///
/// Spatial rhythm across units (so consecutive units NEVER repeat the same silhouette):
/// - Pattern 0 (`unitIdx % 4 == 0`): Primary at row 1 (RIGHT) + Secondary at row 4 (LEFT)
/// - Pattern 1 (`unitIdx % 4 == 1`): Single expressive primary at row 3 (LEFT) — row 1 stays open!
/// - Pattern 2 (`unitIdx % 4 == 2`): Mid-unit chest mini-Ora (LEFT) + Primary at row 2 (RIGHT)
/// - Pattern 3 (`unitIdx % 4 == 3`): Primary at row 4 (LEFT) + Secondary at row 2 (RIGHT)
///
/// Thematic mood matching:
/// - Greetings / dialogues -> `speaking`
/// - Jobs / formal / tech -> `coolSunglasses`
/// - Food / café -> `eatingBamboo`
/// - Home / rooms / sleep / dreams -> `sleeping`
/// - Family / music / hobbies -> `chillGaming`
/// - Colors / nature / weather / health -> `surprised`
/// - Rules / sports / routines / challenges -> `kungFu`
/// - Numbers / counting / logic -> `thinking`
/// - Travel / city / directions -> `peekingCurious`
/// - Grammar / pronouns / tenses -> distinct cycle (`chillGaming` / `thinking` / `listening` / `coolSunglasses`)
/// - Golden / completed units -> joyful celebration / approving moods
class OraPathChoreographer {
  OraPathChoreographer._();

  /// Mirrors `_LearnPathScreenState._sCurveOffsets`.
  static const List<double> sCurveOffsets = <double>[0, -60, -28, 42, 58, 0];

  static const List<PandaMood> _activeFallbackCycle = <PandaMood>[
    PandaMood.speaking,
    PandaMood.chillGaming,
    PandaMood.thinking,
    PandaMood.surprised,
    PandaMood.sleeping,
    PandaMood.coolSunglasses,
    PandaMood.kungFu,
    PandaMood.eatingBamboo,
    PandaMood.listening,
    PandaMood.peekingCurious,
  ];

  static const List<PandaMood> _secondaryHighContrastCycle = <PandaMood>[
    PandaMood.happyWiggle,
    PandaMood.chillGaming,
    PandaMood.surprised,
    PandaMood.coolSunglasses,
    PandaMood.listening,
    PandaMood.sleeping,
  ];

  /// Warm, maximally distinct gatekeeper moods (readable even at 56-64px inside TimedBossNode).
  static const List<PandaMood> _bossLockedCycle = <PandaMood>[
    PandaMood.coolSunglasses,
    PandaMood.sleeping,
    PandaMood.thinking,
    PandaMood.chillGaming,
    PandaMood.kungFu,
  ];

  static const List<PandaMood> _bossActiveCycle = <PandaMood>[
    PandaMood.happyPeekCheer,
    PandaMood.coolSunglasses,
    PandaMood.kungFu,
    PandaMood.surprised,
    PandaMood.speaking,
  ];

  static const List<PandaMood> _bossCompletedCycle = <PandaMood>[
    PandaMood.happyNod,
    PandaMood.happyWiggle,
    PandaMood.happySpinCheer,
    PandaMood.happyFloat,
    PandaMood.happyBounceDouble,
  ];

  /// Computes a full thematic + spatial choreography for [unit] at index [unitIdx].
  static UnitOraChoreography forUnit({
    required UnitItem unit,
    required int unitIdx,
    required bool unitUnlocked,
    required bool bossUnlocked,
    required bool bossCompleted,
    required Map<String, int> completionCounts,
  }) {
    final lessonCount = unit.lessons.length;
    final allCompleted = lessonCount > 0 &&
        unit.lessons.every((l) => (completionCounts[l.id] ?? 0) >= 1);
    final allGolden = lessonCount > 0 &&
        unit.lessons.every((l) => (completionCounts[l.id] ?? 0) >= 4);

    final thematicMood = _thematicMoodForUnit(unit: unit, unitIdx: unitIdx);

    // Primary Ora ALWAYS reflects the unit's theme as you scroll the path,
    // and elevates to proud/celebratory moods once you master or golden that unit.
    final PandaMood primaryMood;
    if (allGolden) {
      primaryMood = PandaMood.pickCelebrationMood(unitIdx + unit.number);
    } else if (allCompleted) {
      primaryMood = unitIdx.isEven
          ? PandaMood.approvingNod
          : PandaMood.pickCelebrationMood(unitIdx + 1);
    } else {
      primaryMood = thematicMood;
    }

    final placements = <OraPathPlacement>[];
    PandaMood? chestSideMood;

    if (lessonCount > 0) {
      final pattern = unitIdx % 4;
      final primaryCandidate = switch (pattern) {
        0 => 1, // RIGHT
        1 => 3, // LEFT (single-Ora clean unit!)
        2 => 2, // RIGHT (+ chest-side mini Ora on LEFT!)
        _ => 4, // LEFT (+ secondary at row 2 RIGHT)
      };
      final primaryIdx = primaryCandidate < lessonCount
          ? primaryCandidate
          : (lessonCount > 1 ? (unitIdx.isEven ? 1 : lessonCount - 1) : 0);

      final primaryOnStart =
          _openSideForLessonIndex(primaryIdx, fallbackStart: unitIdx.isEven);
      placements.add(
        OraPathPlacement(
          lessonIndex: primaryIdx,
          onStartSide: primaryOnStart,
          edgeInset: _edgeInsetFor(
            unitIdx: unitIdx,
            lessonIdx: primaryIdx,
            isPrimary: true,
          ),
          size: _sizeFor(
            unitIdx: unitIdx,
            lessonIdx: primaryIdx,
            isPrimary: true,
          ),
          mood: primaryMood,
        ),
      );

      // Distinct per-pattern companion accent so consecutive units never share the same silhouette:
      // - Pattern 0: secondary Ora at row 4 (LEFT)
      // - Pattern 1: clean solo Ora at row 3 (LEFT) — no 2nd Ora!
      // - Pattern 2: mini Ora beside the mid-unit treasure chest (LEFT)
      // - Pattern 3: secondary Ora at row 2 (RIGHT)
      if (pattern == 0 && lessonCount >= 5 && primaryIdx != 4) {
        placements.add(
          _buildSecondaryPlacement(
            lessonIdx: 4,
            unitIdx: unitIdx,
            unitNumber: unit.number,
            primaryMood: primaryMood,
            primaryOnStart: primaryOnStart,
            allGolden: allGolden,
          ),
        );
      } else if (pattern == 2 && lessonCount >= 3) {
        chestSideMood = allGolden
            ? PandaMood.happyWiggle
            : _distinctMoodFrom(
                primaryMood,
                unitUnlocked ? PandaMood.surprised : PandaMood.sleeping,
                fallback: PandaMood.chillGaming,
              );
      } else if (pattern == 3 && lessonCount >= 5 && primaryIdx != 2) {
        placements.add(
          _buildSecondaryPlacement(
            lessonIdx: 2,
            unitIdx: unitIdx,
            unitNumber: unit.number,
            primaryMood: primaryMood,
            primaryOnStart: primaryOnStart,
            allGolden: allGolden,
          ),
        );
      }
    }

    // Varied high-contrast End-of-Unit Timed Boss Gate mood (never hardcoded to kungFu!)
    final PandaMood bossMood;
    if (bossCompleted) {
      bossMood =
          _bossCompletedCycle[(unitIdx + unit.number) % _bossCompletedCycle.length];
    } else if (bossUnlocked) {
      bossMood =
          _bossActiveCycle[(unitIdx + unit.number) % _bossActiveCycle.length];
    } else {
      bossMood =
          _bossLockedCycle[(unitIdx + unit.number) % _bossLockedCycle.length];
    }

    return UnitOraChoreography(
      lessonPlacements: placements,
      chestSideMood: chestSideMood,
      bossMood: bossMood,
      guideMood: thematicMood,
    );
  }

  static OraPathPlacement _buildSecondaryPlacement({
    required int lessonIdx,
    required int unitIdx,
    required int unitNumber,
    required PandaMood primaryMood,
    required bool primaryOnStart,
    required bool allGolden,
  }) {
    final onStart = _openSideForLessonIndex(lessonIdx, fallbackStart: !primaryOnStart);
    final rawMood = allGolden
        ? PandaMood.pickCelebrationMood(unitIdx + 3)
        : _secondaryHighContrastCycle[
            (unitIdx + unitNumber) % _secondaryHighContrastCycle.length];
    final mood = _distinctMoodFrom(
      primaryMood,
      rawMood,
      fallback: PandaMood.listening,
    );
    return OraPathPlacement(
      lessonIndex: lessonIdx,
      onStartSide: onStart,
      edgeInset: _edgeInsetFor(
        unitIdx: unitIdx + 2,
        lessonIdx: lessonIdx,
        isPrimary: false,
      ),
      size: _sizeFor(
        unitIdx: unitIdx,
        lessonIdx: lessonIdx,
        isPrimary: false,
      ),
      mood: mood,
    );
  }

  static PandaMood _distinctMoodFrom(
    PandaMood avoid,
    PandaMood preferred, {
    required PandaMood fallback,
  }) {
    if (preferred != avoid) return preferred;
    return fallback == avoid ? PandaMood.peekingCurious : fallback;
  }

  /// Determines which side of the row has open room opposite the S-curve offset.
  /// In RTL, `start` = visual RIGHT, `end` = visual LEFT.
  static bool _openSideForLessonIndex(int lessonIdx, {required bool fallbackStart}) {
    final shift = sCurveOffsets[lessonIdx % sCurveOffsets.length];
    if (shift < -10) return true; // node leans left -> place Ora on visual RIGHT (start)
    if (shift > 10) return false; // node leans right -> place Ora on visual LEFT (end)
    return fallbackStart;
  }

  static double _edgeInsetFor({
    required int unitIdx,
    required int lessonIdx,
    required bool isPrimary,
  }) {
    final shiftAbs = sCurveOffsets[lessonIdx % sCurveOffsets.length].abs();
    if (shiftAbs <= 30) {
      return isPrimary ? 12.0 + (unitIdx % 2) * 4.0 : 12.0;
    }
    final base = isPrimary ? 16.0 : 18.0;
    return base + (unitIdx % 3) * 5.0; // organic 16..28px horizontal variation
  }

  static double _sizeFor({
    required int unitIdx,
    required int lessonIdx,
    required bool isPrimary,
  }) {
    final shiftAbs = sCurveOffsets[lessonIdx % sCurveOffsets.length].abs();
    if (!isPrimary) return shiftAbs <= 30 ? 76.0 : 80.0;
    if (shiftAbs <= 30) return 86.0; // guaranteed clean gap on 360px screens
    return (unitIdx % 3 == 0) ? 100.0 : ((unitIdx % 3 == 1) ? 94.0 : 96.0);
  }

  /// Resolves a thematic Ora mood from the unit's Persian title and subtitle.
  static PandaMood _thematicMoodForUnit({
    required UnitItem unit,
    required int unitIdx,
  }) {
    final text = '${unit.titleFa} ${unit.subtitleFa}'.toLowerCase();

    // 1. Greetings, first words, dialogues, polite requests -> speaking (mint voice rings)
    if (_containsAny(text, ['سلام', 'مکالمه', 'گفتگو', 'گفت‌وگو', 'احوالپرسی', 'صحبت', 'درخواست'])) {
      return PandaMood.speaking;
    }

    // 2. Jobs, career, business, formal, digital/tech -> coolSunglasses
    // Checked BEFORE city/travel so "شغل‌ها و مکان‌های شهر" resolves to jobs.
    if (_containsAny(text, ['شغل', 'مشاغل', 'تجارت', 'مدیریت', 'رسمی', 'فناوری', 'دیجیتال'])) {
      return PandaMood.coolSunglasses;
    }

    // 3. Food, café, drinks -> eatingBamboo
    if (_containsAny(text, ['غذا', 'کافه', 'نوشیدنی', 'آب', 'نان', 'خوراکی'])) {
      return PandaMood.eatingBamboo;
    }

    // 4. Home, rooms, sleep, night, rest, dreams -> sleeping (peaceful closed curved eyes)
    if (_containsAny(text, ['خواب', 'شب', 'استراحت', 'رویا', 'آرزو', 'خانه', 'اتاق'])) {
      return PandaMood.sleeping;
    }

    // 5. Family, music, hobbies, interests, leisure -> chillGaming (relaxed vibe + neon glow)
    if (_containsAny(text, ['خانواده', 'مادر', 'پدر', 'موسیقی', 'گیتار', 'پیانو', 'ویلن', 'تفریح', 'علایق', 'مهارت'])) {
      return PandaMood.chillGaming;
    }

    // 6. Colors, objects, nature, weather, seasons, health -> surprised (wide bright eyes)
    if (_containsAny(text, ['رنگ', 'طبیعت', 'آب‌وهوا', 'فصل', 'اشیا', 'بدن', 'سلامت', 'پزشک'])) {
      return PandaMood.surprised;
    }

    // 7. Rules, obligation, sports, daily discipline, challenges, exams -> kungFu (focused angled eyes)
    if (_containsAny(text, ['الزام', 'قانون', 'ورزش', 'چالش', 'آزمون', 'ممنوعیت', 'روزمره'])) {
      return PandaMood.kungFu;
    }

    // 8. Travel, airport, city, directions, transport, hotel -> peekingCurious
    if (_containsAny(text, ['سفر', 'فرودگاه', 'پرواز', 'شهر', 'آدرس', 'مسیر', 'حمل‌ونقل', 'هتل', 'جهت'])) {
      return PandaMood.peekingCurious;
    }

    // 9. Numbers, counting, clock, logic, conditionals, probability -> thinking
    if (_containsAny(text, ['اعداد', 'شمارش', 'ساعت', 'شرطی', 'احتمال', 'استنتاج', 'مقایسه'])) {
      return PandaMood.thinking;
    }

    // 10. Pronouns, verbs, tenses, storytelling -> high-contrast cycle so adjacent grammar units stay vivid
    if (_containsAny(text, ['ضمایر', 'گرامر', 'فعل', 'افعال', 'زمان', 'گذشته', 'حال', 'آینده', 'داستان', 'موصولی'])) {
      const grammarMoods = <PandaMood>[
        PandaMood.listening,
        PandaMood.coolSunglasses,
        PandaMood.thinking,
        PandaMood.chillGaming,
      ];
      return grammarMoods[unitIdx % grammarMoods.length];
    }

    // 11. Dynamic vocabulary units & remaining units: rich deterministic cycle
    return _activeFallbackCycle[(unitIdx + unit.number) % _activeFallbackCycle.length];
  }

  static bool _containsAny(String haystack, List<String> needles) {
    for (final n in needles) {
      if (haystack.contains(n)) return true;
    }
    return false;
  }
}
