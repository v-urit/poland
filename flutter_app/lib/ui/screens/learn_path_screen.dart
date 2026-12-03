import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../data/curriculum/cefr_vocab_bank_repository.dart';
import '../../data/curriculum/curriculum_progression.dart';
import '../../data/curriculum/curriculum_repository.dart';
import '../../data/curriculum/lesson_round_engine.dart';
import '../../data/curriculum/persian_pronunciation_engine.dart';
import '../../data/models/models.dart';
import '../../system/audio_feedback_manager.dart';
import '../../viewmodel/poland_controller.dart';
import '../components/animated_poland_panda.dart';
import '../components/cefr_roadmap_components.dart';
import '../components/cefr_vocab_bank_screen.dart';
import '../components/language_review_hub.dart';
import '../components/poland_loading_views.dart';
import '../components/review_cards_sheet.dart';
import '../components/tactile_components.dart';
import '../theme/poland_colors.dart';
import '../theme/poland_theme.dart';

/// Main Winding Learning Path Screen — exact 1-to-1 Flutter port of LearnPathScreen.kt.
class LearnPathScreen extends StatefulWidget {
  const LearnPathScreen({super.key});

  @override
  State<LearnPathScreen> createState() => _LearnPathScreenState();
}

class _LearnPathScreenState extends State<LearnPathScreen> {
  int _selectedSectionIndex = 0;
  String _lastCourseId = '';

  static const _sCurveOffsets = <double>[0, -60, -28, 42, 58, 0];

  static const _unitPalettes = <(Color, Color)>[
    (PolandColors.duoGreen, PolandColors.duoGreenShadow),
    (PolandColors.coachViolet, PolandColors.coachVioletShadow),
    (PolandColors.duoSkyBlue, PolandColors.duoSkyBlueShadow),
    (PolandColors.streakFlame, PolandColors.streakFlameShadow),
  ];

  static const _sidekickMoods = <PandaMood>[
    PandaMood.eatingBamboo,
    PandaMood.peekingCurious,
    PandaMood.coolSunglasses,
    PandaMood.chillGaming,
  ];

  @override
  Widget build(BuildContext context) {
    final ctrl = context.watch<PolandController>();
    final course = ctrl.activeCourse;
    final completionCounts = ctrl.completionCounts;
    final claimedPathChests = ctrl.settings.claimedPathChests;

    if (_lastCourseId != course.id) {
      _lastCourseId = course.id;
      _selectedSectionIndex =
          CurriculumProgression.highestUnlockedSectionIndex(course, completionCounts);
    }
    if (_selectedSectionIndex >= course.sections.length) {
      _selectedSectionIndex = 0;
    }

    final activeSection = course.sections[_selectedSectionIndex];
    final activeCourseMistakes = ctrl.activeCourseMistakes;
    final sectionUnlocked = CurriculumProgression.isSectionUnlocked(
      course,
      _selectedSectionIndex,
      completionCounts,
    );

    final borderColor = context.polandColors.border;

    return ColoredBox(
      color: Theme.of(context).scaffoldBackgroundColor,
      child: Column(
        children: [
          // 1. Duolingo-style Flat Sticky Top HUD
          TopHudBar(
            course: course,
            profile: ctrl.profile,
            onCourseClick: () => _showCourseSwitcherSheet(context, ctrl),
            onStreakClick: () => _showStreakSheet(context, ctrl),
            onGemsClick: () => ctrl.selectTab(3),
            onHeartsClick: () => _showHeartsSheet(context, ctrl),
          ),

          // 2. Main Winding Learning Path
          Expanded(
            child: ListView(
              padding: const EdgeInsets.only(top: 12, bottom: 112),
              children: [
                // Horizontal CEFR Section Selector Strip (A1..C2 + Standard Roadmap Pill)
                SizedBox(
                  height: 46,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    itemCount: course.sections.length +
                        (course.sections.any((s) => s.cefrStandardNameFa.isNotEmpty) ? 1 : 0),
                    separatorBuilder: (_, __) => const SizedBox(width: 8),
                    itemBuilder: (context, idx) {
                      if (idx == course.sections.length) {
                        // Compact CEFR roadmap pill
                        return Material(
                          color: context.cs.surface,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                            side: BorderSide(color: borderColor, width: 2),
                          ),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(14),
                            onTap: () => _showRoadmapSheet(context, ctrl),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(
                                    Icons.map_rounded,
                                    color: PolandColors.duoGreen,
                                    size: 16,
                                  ),
                                  const SizedBox(width: 5),
                                  Text(
                                    'مسیر استاندارد',
                                    style: context.tt.labelLarge?.copyWith(
                                      fontWeight: FontWeight.w700,
                                      color: context.cs.onSurface,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                      }

                      final sec = course.sections[idx];
                      final selected = idx == _selectedSectionIndex;
                      final secUnlocked = CurriculumProgression.isSectionUnlocked(
                        course,
                        idx,
                        completionCounts,
                      );

                      return Material(
                        color: selected
                            ? context.cs.secondaryContainer
                            : context.cs.surface,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                          side: BorderSide(
                            color: selected ? PolandColors.duoSkyBlue : borderColor,
                            width: 2,
                          ),
                        ),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(14),
                          onTap: () {
                            setState(() => _selectedSectionIndex = idx);
                            unawaited(ctrl.ensureLevelAudioPackReady(sec.level));
                          },
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Container(
                                  padding:
                                      const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: selected
                                        ? PolandColors.duoSkyBlue
                                        : (secUnlocked
                                            ? PolandColors.duoGreen.withValues(alpha: 0.16)
                                            : context.cs.surfaceContainerHighest),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(
                                    sec.level.badge,
                                    style: context.tt.labelSmall?.copyWith(
                                      fontWeight: FontWeight.w800,
                                      color: selected
                                          ? Colors.white
                                          : (secUnlocked
                                              ? PolandColors.duoGreen
                                              : context.cs.onSurfaceVariant),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 7),
                                Text(
                                  sec.level.titleFa,
                                  style: context.tt.labelLarge?.copyWith(
                                    fontWeight: FontWeight.w700,
                                    color: selected
                                        ? PolandColors.duoSkyBlue
                                        : (secUnlocked
                                            ? context.cs.onSurface
                                            : context.cs.onSurfaceVariant),
                                  ),
                                ),
                                if (!secUnlocked) ...[
                                  const SizedBox(width: 5),
                                  Icon(
                                    Icons.lock_rounded,
                                    size: 14,
                                    color: context.cs.onSurfaceVariant,
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),

                const SizedBox(height: 12),

                // Per-Language Exponential Spaced-Repetition Review Cards (1->2->4->...->256->Golden)
                LanguageReviewCardsStrip(
                  summaries: ctrl.languageReviewSummaries,
                  todayEpochDay: ctrl.todayEpochDay,
                  onOpenLanguageHub: (courseId) {
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => LanguageReviewHubScreen(courseId: courseId),
                      ),
                    );
                  },
                ),

                // Compact CEFR Level Vocabulary Bank Entry Card for active course & level
                Builder(builder: (_) {
                  final target =
                      CefrVocabBankRepository.targetFor(course.id, activeSection.level);
                  final levelCode = CefrVocabBankRepository.levelCodeOf(activeSection.level);
                  final learnedInLevel = ctrl
                      .reviewSchedulesForCourse(course.id)
                      .where((w) => w.cefrLevel == levelCode)
                      .length;
                  final targetWords = target?.newWords ?? 1000;
                  return Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                    child: Material(
                      color: context.cs.surface,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                        side: BorderSide(color: borderColor, width: 2),
                      ),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(16),
                        onTap: () {
                          Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => CefrVocabBankScreen(
                                course: course,
                                level: activeSection.level,
                              ),
                            ),
                          );
                        },
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.menu_book_rounded,
                                color: PolandColors.duoSkyBlue,
                                size: 22,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'بانک واژگان ${course.nameFa} · سطح ${activeSection.level.badge}',
                                      style: context.tt.titleSmall?.copyWith(
                                        fontWeight: FontWeight.w800,
                                        color: context.cs.onSurface,
                                      ),
                                    ),
                                    Text(
                                      '$learnedInLevel از $targetWords واژه استاندارد در مرور · ${target?.standardNameFa.split('·').first.trim() ?? 'CEFR'}',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: context.tt.labelSmall?.copyWith(
                                        color: context.cs.onSurfaceVariant,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const Icon(
                                Icons.chevron_left_rounded,
                                color: PolandColors.duoSkyBlue,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                }),

                // Compact Review Cards & Mistakes Hub Pill (strictly filtered to active language)
                if (activeCourseMistakes.isNotEmpty) ...[
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Material(
                      color: context.cs.surface,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                        side: const BorderSide(color: PolandColors.coachViolet, width: 2),
                      ),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(16),
                        onTap: () => _showMistakesHubSheet(context, ctrl),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.auto_fix_high_rounded,
                                color: PolandColors.coachViolet,
                                size: 22,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  'کارت‌های مرور: ${activeCourseMistakes.length} اشتباه اخیر (${course.nameFa})',
                                  style: context.tt.titleSmall?.copyWith(
                                    fontWeight: FontWeight.w700,
                                    color: context.cs.onSurface,
                                  ),
                                ),
                              ),
                              Container(
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                decoration: BoxDecoration(
                                  color: PolandColors.coachViolet,
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Text(
                                  'مرور',
                                  style: context.tt.labelMedium?.copyWith(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                ],

                // Locked section notice banner
                if (!sectionUnlocked) ...[
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                      decoration: BoxDecoration(
                        color: context.cs.surfaceContainerHighest.withValues(alpha: 0.7),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: borderColor, width: 1.5),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.lock_rounded,
                            size: 20,
                            color: context.cs.onSurfaceVariant,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'سطح ${activeSection.level.badge} به ترتیب استاندارد قفل است. بخش قبلی را کامل کن یا اگر از قبل مسلط هستی آزمون تعیین سطح بده.',
                              style: context.tt.bodySmall?.copyWith(
                                color: context.cs.onSurfaceVariant,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                ],

                // Units & Authentic Duolingo Serpentine S-Curve Path
                for (var unitIdx = 0; unitIdx < activeSection.units.length; unitIdx++)
                  ..._buildUnitWidgets(
                    context: context,
                    ctrl: ctrl,
                    course: course,
                    activeSection: activeSection,
                    sectionUnlocked: sectionUnlocked,
                    unitIdx: unitIdx,
                    unit: activeSection.units[unitIdx],
                    completionCounts: completionCounts,
                    claimedPathChests: claimedPathChests,
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> _buildUnitWidgets({
    required BuildContext context,
    required PolandController ctrl,
    required LanguageCourse course,
    required CourseSection activeSection,
    required bool sectionUnlocked,
    required int unitIdx,
    required UnitItem unit,
    required Map<String, int> completionCounts,
    required Set<String> claimedPathChests,
  }) {
    final (unitColor, unitShadow) = _unitPalettes[unitIdx % _unitPalettes.length];
    final sideMood = _sidekickMoods[unitIdx % _sidekickMoods.length];
    final unitUnlocked = CurriculumProgression.isUnitUnlocked(
      course,
      _selectedSectionIndex,
      unitIdx,
      completionCounts,
    );
    final nextActiveIndex = unit.lessons.indexWhere(
      (l) => (completionCounts[l.id] ?? 0) < 4,
    );

    final widgets = <Widget>[
      // Bold Colored Unit Header Banner + Guidebook Button
      UnitSectionBanner(
        unitLabelFa:
            'بخش ${_selectedSectionIndex + 1} (${activeSection.level.badge}) • یونیت ${unit.number}',
        titleFa: unit.titleFa,
        subtitleFa: unit.subtitleFa,
        bannerColor: unitColor,
        bannerShadow: unitShadow,
        onGuideClick: () => _showGuidebookSheet(context, course, unit),
      ),
      const SizedBox(height: 16),
    ];

    // Jump-Here Checkpoint Pill on locked sections/units
    if (!unitUnlocked) {
      final jumpLabel = (!sectionUnlocked && unitIdx == 0)
          ? 'پرش به سطح ${activeSection.level.badge}؟ (آزمون تعیین سطح)'
          : 'پرش به این یونیت؟ (آزمون سریع)';
      widgets.add(
        Center(
          child: Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Material(
              color: context.cs.surface,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
                side: BorderSide(color: unitColor, width: 2),
              ),
              child: InkWell(
                borderRadius: BorderRadius.circular(16),
                onTap: () => ctrl.startJumpHereCheckpoint(unit),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.fast_forward_rounded, color: unitColor, size: 18),
                      const SizedBox(width: 6),
                      Text(
                        jumpLabel,
                        style: context.tt.labelLarge?.copyWith(
                          fontWeight: FontWeight.w800,
                          color: unitColor,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    }

    // Serpentine S-Curve Lesson Nodes + Sidekick Panda + Mid-Unit Treasure Chest
    for (var idx = 0; idx < unit.lessons.length; idx++) {
      final lesson = unit.lessons[idx];
      final completions = completionCounts[lesson.id] ?? 0;
      final unlocked = CurriculumProgression.isLessonUnlocked(
        course,
        _selectedSectionIndex,
        unitIdx,
        idx,
        completionCounts,
      );
      final isCurrentNext = unlocked && idx == nextActiveIndex;
      final xShift = _sCurveOffsets[idx % _sCurveOffsets.length];

      widgets.add(
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: SizedBox(
            width: double.infinity,
            child: Stack(
              alignment: Alignment.center,
              children: [
                // Animated Panda cheering beside lesson index 1 (opposite its -60 left curve shift!)
                if (idx == 1)
                  PositionedDirectional(
                    start: 18,
                    child: AnimatedPolandPanda(
                      mood: sideMood,
                      size: 104,
                    ),
                  ),
                Transform.translate(
                  offset: Offset(xShift, 0),
                  child: LessonPathNode(
                    titleFa: lesson.titleFa,
                    iconType: lesson.iconType,
                    completions: completions,
                    unlocked: unlocked,
                    isCurrentNext: isCurrentNext,
                    unitAccentColor: unitColor,
                    unitAccentShadow: unitShadow,
                    onTap: () => ctrl.startLesson(lesson),
                  ),
                ),
              ],
            ),
          ),
        ),
      );

      // Interactive Treasure Chest placed right along the winding path after Lesson 2!
      if (idx == 1 && unit.lessons.length >= 3) {
        final chestUnlocked =
            unitUnlocked && (completionCounts[unit.lessons[0].id] ?? 0) >= 1;
        final chestClaimed = claimedPathChests.contains(unit.id);
        widgets.add(
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Center(
              child: Transform.translate(
                offset: const Offset(42, 0),
                child: PathTreasureChestNode(
                  unlocked: chestUnlocked,
                  claimed: chestClaimed,
                  onTap: () => ctrl.claimPathChest(unit.id),
                ),
              ),
            ),
          ),
        );
      }
    }

    // End-of-Unit Timed Boss Challenge
    final bossUnlocked = CurriculumProgression.isTimedBossUnlocked(
      course,
      _selectedSectionIndex,
      unitIdx,
      completionCounts,
    );
    final bossState = ctrl.timedChallenges[unit.id];
    widgets.addAll([
      const SizedBox(height: 10),
      Center(
        child: TimedBossNode(
          titleFa: unit.timedChallengeTitleFa.isNotEmpty
              ? unit.timedChallengeTitleFa
              : 'چالش تایمی یونیت ${unit.number}',
          unlocked: bossUnlocked,
          completed: (bossState?.completions ?? 0) > 0,
          bestSecondsLeft: bossState?.bestSecondsLeft ?? 0,
          onTap: () => ctrl.startTimedBoss(unit),
        ),
      ),
      const SizedBox(height: 28),
    ]);

    return widgets;
  }

  // --- Course Switcher Bottom Sheet (Duolingo Flag Dropdown with Narrator Profiles) ---
  void _showCourseSwitcherSheet(BuildContext context, PolandController ctrl) {
    final courses = CurriculumRepository.allCourses;
    for (final c in courses) {
      unawaited(
        AudioFeedbackManager.instance.refreshLanguageStat(
          c.id,
          totalClips: AudioFeedbackManager.extractCoursePhrases(c).length * 2,
        ),
      );
    }
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) {
        final completionCounts = ctrl.completionCounts;
        return DraggableScrollableSheet(
          initialChildSize: 0.78,
          minChildSize: 0.5,
          maxChildSize: 0.92,
          expand: false,
          builder: (_, scrollCtrl) => ListView(
            controller: scrollCtrl,
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
            children: [
              Text(
                'دوره‌های زبان من (${courses.length} زبان)',
                style: context.tt.headlineSmall?.copyWith(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 4),
              Text(
                'پیشرفت هر زبان جداگانه ذخیره می‌شه؛ هر وقت خواستی زبانت رو عوض کن.',
                style: context.tt.bodySmall,
              ),
              const SizedBox(height: 14),
              for (final c in courses) ...[
                Builder(builder: (_) {
                  final selected = c.id == ctrl.activeCourse.id;
                  final allLessons =
                      c.sections.expand((s) => s.units.expand((u) => u.lessons)).toList();
                  final doneLessons =
                      allLessons.where((l) => (completionCounts[l.id] ?? 0) >= 1).length;
                  final unlockedSecIdx = CurriculumProgression.highestUnlockedSectionIndex(
                    c,
                    completionCounts,
                  );
                  final currentCefrBadge =
                      unlockedSecIdx < c.sections.length ? c.sections[unlockedSecIdx].level.badge : 'A1';
                  final narrator =
                      AudioFeedbackManager.narratorForLanguage(c.ttsLanguageTag);
                  final firstBadge =
                      c.sections.isNotEmpty ? c.sections.first.level.badge : 'A1';
                  final lastBadge =
                      c.sections.isNotEmpty ? c.sections.last.level.badge : 'C2';
                  final unitTotal =
                      c.sections.fold<int>(0, (sum, s) => sum + s.units.length);
                  final expectedAudioClips =
                      AudioFeedbackManager.extractCoursePhrases(c).length * 2;

                  return ValueListenableBuilder<Map<String, LanguageAudioPackStatus>>(
                    valueListenable: AudioFeedbackManager.instance.languagePacksNotifier,
                    builder: (_, packMap, __) {
                      final pack = packMap[c.id];
                      final totalAudioClips =
                          (pack != null && pack.totalClips > 0) ? pack.totalClips : expectedAudioClips;
                      final cachedClips = (pack?.cachedClips ?? 0).clamp(0, totalAudioClips);
                      final isDownloading = pack?.isDownloading ?? false;
                      final dlProgress = totalAudioClips > 0
                          ? (cachedClips / totalAudioClips).clamp(0.0, 1.0)
                          : 0.0;
                      return Padding(
                        padding: const EdgeInsets.symmetric(vertical: 5),
                        child: Material(
                          color: selected
                              ? context.cs.secondaryContainer
                              : context.cs.surface,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                            side: BorderSide(
                              color: selected
                                  ? PolandColors.duoSkyBlue
                                  : context.polandColors.border,
                              width: 2,
                            ),
                          ),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(16),
                            onTap: () {
                              Navigator.of(ctx).pop();
                              ctrl.switchCourse(c.id);
                            },
                            child: Padding(
                              padding: const EdgeInsets.all(14),
                              child: Row(
                                children: [
                                  Text(c.flagEmoji, style: const TextStyle(fontSize: 30)),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            Text(
                                              c.nameFa,
                                              style: context.tt.titleMedium?.copyWith(
                                                fontWeight: FontWeight.w800,
                                              ),
                                            ),
                                            const SizedBox(width: 8),
                                            Container(
                                              padding: const EdgeInsets.symmetric(
                                                horizontal: 7,
                                                vertical: 2,
                                              ),
                                              decoration: BoxDecoration(
                                                color: selected
                                                    ? PolandColors.duoSkyBlue
                                                        .withValues(alpha: 0.16)
                                                    : context.cs.surfaceContainerHighest,
                                                borderRadius: BorderRadius.circular(8),
                                              ),
                                              child: Text(
                                                'سطح فعلی: $currentCefrBadge',
                                                style: context.tt.labelSmall?.copyWith(
                                                  fontWeight: FontWeight.w700,
                                                  color: selected
                                                      ? PolandColors.duoSkyBlue
                                                      : context.cs.onSurfaceVariant,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          '${c.nativeName} • CEFR $firstBadge تا $lastBadge • $unitTotal یونیت ($doneLessons از ${allLessons.length} درس)',
                                          style: context.tt.bodySmall,
                                        ),
                                        Text(
                                          '🎙️ گوینده اختصاصی: ${narrator.displayNameFa} • ${narrator.accentDescriptionFa}',
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: context.tt.labelSmall?.copyWith(
                                            color: PolandColors.duoGreen,
                                          ),
                                        ),
                                        if (isDownloading) ...[
                                          Padding(
                                            padding: const EdgeInsets.only(top: 6),
                                            child: Column(
                                              crossAxisAlignment: CrossAxisAlignment.start,
                                              children: [
                                                Text(
                                                  'در حال دانلود صدا: ${toPersianDigits((dlProgress * 100).round())}٪ (${toPersianDigits(cachedClips)} از ${toPersianDigits(totalAudioClips)})',
                                                  style: context.tt.labelSmall?.copyWith(
                                                    color: PolandColors.duoSkyBlue,
                                                    fontWeight: FontWeight.w700,
                                                  ),
                                                ),
                                                const SizedBox(height: 4),
                                                LtrLinearProgressBar(
                                                  value: dlProgress,
                                                  height: 8,
                                                ),
                                              ],
                                            ),
                                          ),
                                        ] else if (cachedClips > 0)
                                          Padding(
                                            padding: const EdgeInsets.only(top: 4),
                                            child: Row(
                                              children: [
                                                Flexible(
                                                  child: Text(
                                                    'کش صوتی ${c.nameFa}: ${toPersianDigits(cachedClips)} از ${toPersianDigits(totalAudioClips)} (${pack?.sizeLabelFa ?? ''})',
                                                    overflow: TextOverflow.ellipsis,
                                                    style: context.tt.labelSmall?.copyWith(
                                                      color: context.cs.onSurfaceVariant,
                                                    ),
                                                  ),
                                                ),
                                                const SizedBox(width: 8),
                                                GestureDetector(
                                                  onTap: () => AudioFeedbackManager.instance
                                                      .clearLanguageCache(
                                                    c.id,
                                                    totalClips: totalAudioClips,
                                                  ),
                                                  child: Text(
                                                    'پاک کردن',
                                                    style: context.tt.labelSmall?.copyWith(
                                                      color: PolandColors.heartRuby,
                                                      fontWeight: FontWeight.w800,
                                                    ),
                                                  ),
                                                ),
                                              ],
                                            ),
                                          )
                                        else
                                          Padding(
                                            padding: const EdgeInsets.only(top: 4),
                                            child: Text(
                                              'بسته صوتی دانلود نشده (${toPersianDigits(totalAudioClips)} فایل عادی و آهسته)',
                                              style: context.tt.labelSmall?.copyWith(
                                                color: context.cs.onSurfaceVariant,
                                              ),
                                            ),
                                          ),
                                      ],
                                    ),
                                  ),
                                  if (selected)
                                    Text(
                                      'فعال ✓',
                                      style: context.tt.labelLarge?.copyWith(
                                        fontWeight: FontWeight.w800,
                                        color: PolandColors.duoSkyBlue,
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  );
                }),
              ],
            ],
          ),
        );
      },
    );
  }

  // --- Rich Duolingo Unit Guidebook Bottom Sheet (Grammar + Key Phrases with Audio TTS!) ---
  void _showGuidebookSheet(BuildContext context, LanguageCourse course, UnitItem unit) {
    final seen = <String>{};
    final keyPhrases = <(String, String)>[];
    for (final l in unit.lessons) {
      for (final pair in LessonRoundEngine.extractVerifiedPairs(l)) {
        if (pair.$1.trim().isNotEmpty &&
            pair.$2.trim().isNotEmpty &&
            pair.$1.length <= 54 &&
            seen.add(pair.$1.toLowerCase())) {
          keyPhrases.add(pair);
          if (keyPhrases.length >= 5) break;
        }
      }
      if (keyPhrases.length >= 5) break;
    }

    final isArabic = course.id == 'ar';

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  const AnimatedPolandPanda(
                    mood: PandaMood.peekingCurious,
                    size: 68,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'دفترچه راهنمای یونیت ${unit.number}',
                          style: context.tt.labelMedium?.copyWith(
                            color: PolandColors.duoGreen,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Text(
                          unit.titleFa,
                          style: context.tt.titleLarge?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              if (unit.grammarGuideFa.isNotEmpty) ...[
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: context.cs.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: context.polandColors.border, width: 1.5),
                  ),
                  child: Text(
                    '💡 ${unit.grammarGuideFa}',
                    style: context.tt.bodyMedium,
                  ),
                ),
                const SizedBox(height: 14),
              ],
              if (keyPhrases.isNotEmpty) ...[
                Text(
                  'عبارات کلیدی این یونیت (برای شنیدن بزن):',
                  style: context.tt.titleSmall?.copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 8),
                for (final (phrase, meaning) in keyPhrases) ...[
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Material(
                      color: context.cs.surface,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                        side: BorderSide(color: context.polandColors.border, width: 1.5),
                      ),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(14),
                        onTap: () => AudioFeedbackManager.instance.speak(
                          phrase,
                          languageTag: course.ttsLanguageTag,
                        ),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                          child: Row(
                            children: [
                              IconButton(
                                onPressed: () => AudioFeedbackManager.instance.speak(
                                  phrase,
                                  languageTag: course.ttsLanguageTag,
                                ),
                                icon: const Icon(
                                  Icons.volume_up_rounded,
                                  color: PolandColors.duoSkyBlue,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Directionality(
                                      textDirection:
                                          isArabic ? TextDirection.rtl : TextDirection.ltr,
                                      child: Text(
                                        phrase,
                                        style: TextStyle(
                                          fontFamily: isArabic
                                              ? PolandTheme.persianFontFamily
                                              : PolandTheme.latinFontFamily,
                                          fontWeight: FontWeight.w700,
                                          fontSize: 16,
                                          color: context.cs.onSurface,
                                        ),
                                      ),
                                    ),
                                    Builder(builder: (_) {
                                      final pron = PersianPronunciationEngine.transcribe(
                                        phrase,
                                        course.id,
                                      );
                                      if (pron.isEmpty) return const SizedBox.shrink();
                                      return Text(
                                        'تلفظ: $pron',
                                        style: context.tt.labelSmall?.copyWith(
                                          color: PolandColors.duoSkyBlue,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      );
                                    }),
                                    Text(
                                      meaning,
                                      style: context.tt.bodySmall,
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 14),
              ],
              TactileButton(
                text: 'عالیه، بزن بریم!',
                onPressed: () => Navigator.of(ctx).pop(),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // --- Streak Popover Bottom Sheet (7-day Persian weekday circles) ---
  void _showStreakSheet(BuildContext context, PolandController ctrl) {
    const days = ['ش', 'ی', 'د', 'س', 'چ', 'پ', 'ج'];
    final activeCount = ctrl.profile.streakDays.clamp(0, 7);

    showModalBottomSheet(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.local_fire_department_rounded,
                color: PolandColors.streakFlame,
                size: 54,
              ),
              Text(
                '${ctrl.profile.streakDays} روز زنجیره متوالی!',
                style: context.tt.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: PolandColors.streakFlame,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'یخ‌شکن استریک موجود: ${ctrl.profile.streakFreezes} عدد ❄️',
                style: context.tt.bodyMedium?.copyWith(
                  color: context.cs.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  for (var idx = 0; idx < days.length; idx++)
                    Column(
                      children: [
                        Container(
                          width: 36,
                          height: 36,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: idx < activeCount
                                ? PolandColors.streakFlame
                                : context.cs.surfaceContainerHighest,
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            idx < activeCount ? '🔥' : '•',
                            style: TextStyle(
                              fontSize: 15,
                              color: idx < activeCount
                                  ? Colors.white
                                  : context.cs.onSurfaceVariant,
                            ),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          days[idx],
                          style: context.tt.labelSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                ],
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: TactileButton(
                  text: 'ادامه تمرین',
                  backgroundColor: PolandColors.streakFlame,
                  shadowColor: PolandColors.streakFlameShadow,
                  onPressed: () => Navigator.of(ctx).pop(),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // --- Hearts Popover Bottom Sheet ---
  void _showHeartsSheet(BuildContext context, PolandController ctrl) {
    final canRecover = ctrl.canUseFreeHeartRecoveryToday;
    showModalBottomSheet(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(
                  ctrl.profile.maxHearts,
                  (idx) => Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 3),
                    child: Icon(
                      Icons.favorite_rounded,
                      size: 34,
                      color: idx < ctrl.profile.hearts
                          ? PolandColors.heartRuby
                          : context.polandColors.border,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Text(
                '${ctrl.profile.hearts} از ${ctrl.profile.maxHearts} قلب داری',
                style: context.tt.titleLarge?.copyWith(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 6),
              Text(
                canRecover
                    ? 'با هر پاسخ اشتباه ۱ قلب کم می‌شه. هر حساب روزی ۱ بار می‌تونه با تمرین جبرانی کوتاه ۱ قلب رایگان بگیره!'
                    : 'امروز بازیابی رایگان جان برای این حساب انجام شده است. فردا دوباره می‌تونی رایگان جان بگیری یا از فروشگاه بامبو استفاده کنی.',
                textAlign: TextAlign.center,
                style: context.tt.bodyMedium?.copyWith(
                  color: context.cs.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 18),
              Divider(color: context.polandColors.border),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: TactileButton(
                  text: canRecover
                      ? 'تمرین جبرانی رایگان (+قلب ❤️)'
                      : 'سهمیه رایگان امروز استفاده شد (فردا فعال می‌شود)',
                  backgroundColor:
                      canRecover ? PolandColors.heartRuby : context.polandColors.border,
                  shadowColor: canRecover
                      ? PolandColors.heartRubyShadow
                      : context.polandColors.borderShadow,
                  textColor: canRecover ? Colors.white : context.polandColors.onMuted,
                  onPressed: canRecover
                      ? () {
                          Navigator.of(ctx).pop();
                          ctrl.startHeartRecoveryPractice();
                        }
                      : null,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // --- Full CEFR Roadmap Sheet ---
  void _showRoadmapSheet(BuildContext context, PolandController ctrl) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (_) => CefrRoadmapSheet(
        course: ctrl.activeCourse,
        completionCounts: ctrl.completionCounts,
        activeSectionIndex: _selectedSectionIndex,
        onSelectSection: (idx) => setState(() => _selectedSectionIndex = idx),
        onJumpToUnit: ctrl.startJumpHereCheckpoint,
      ),
    );
  }

  // --- Mistakes Review Cards Sheet ---
  void _showMistakesHubSheet(BuildContext context, PolandController ctrl) {
    final cards = ctrl.activeCourseMistakes
        .map(
          (m) => ReviewCardEntry(
            target: m.targetText,
            meaningFa: m.correctAnswer,
            tipFa: m.grammarTipFa,
          ),
        )
        .toList();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ReviewCardsSheet(
            titleFa: 'کارت‌های مرور اشتباهات (${ctrl.activeCourse.nameFa})',
            course: ctrl.activeCourse,
            cards: cards,
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
            child: SizedBox(
              width: double.infinity,
              child: TactileButton(
                text: 'شروع آزمون مرور اشتباهات 🧠',
                backgroundColor: PolandColors.coachViolet,
                shadowColor: PolandColors.coachVioletShadow,
                onPressed: () {
                  Navigator.of(ctx).pop();
                  ctrl.startMistakesReview();
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}
