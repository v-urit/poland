import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../data/curriculum/cefr_vocab_bank_repository.dart';
import '../../data/curriculum/curriculum_progression.dart';
import '../../data/curriculum/curriculum_repository.dart';
import '../../data/curriculum/dynamic_vocab_path_builder.dart';
import '../../data/curriculum/lesson_round_engine.dart';
import '../../data/curriculum/persian_pronunciation_engine.dart';
import '../../data/models/models.dart';
import '../../system/audio_cache_models.dart';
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

/// Main Winding Learning Path Screen with:
/// - Unified path: Curated Grammar/Conversation Core Units + Auto-Generated CEFR Vocab Units
/// - Virtualized `CustomScrollView` + `SliverList.builder` for 60fps scrolling across 100+ units
/// - Searchable Topic Quick-Jump Bottom Sheet (`پرش موضوعی`)
/// - Lazy per-language Course Switcher powered by lightweight `manifest.json`
class LearnPathScreen extends StatefulWidget {
  const LearnPathScreen({super.key});

  @override
  State<LearnPathScreen> createState() => _LearnPathScreenState();
}

class _LearnPathScreenState extends State<LearnPathScreen> {
  final ScrollController _scrollController = ScrollController();
  final Map<int, GlobalKey> _unitKeys = {};

  int _selectedSectionIndex = 0;
  String _lastCourseId = '';
  String _lastRequestedUnifiedKey = '';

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
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  GlobalKey _keyForUnit(int unitIdx) =>
      _unitKeys.putIfAbsent(unitIdx, () => GlobalKey(debugLabel: 'unit_$unitIdx'));

  void _ensureUnifiedLoaded(PolandController ctrl, String courseId, CourseLevel level) {
    final key = '${courseId}_${level.badge.toLowerCase()}';
    if (_lastRequestedUnifiedKey == key && ctrl.unifiedPathFor(courseId, level) != null) {
      return;
    }
    _lastRequestedUnifiedKey = key;
    if (ctrl.unifiedPathFor(courseId, level) == null &&
        !ctrl.isUnifiedPathLoading(courseId, level)) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        unawaited(ctrl.ensureUnifiedLevelPath(level, courseId: courseId));
      });
    }
  }

  Future<void> _jumpToUnitIndex({
    required int targetUnitIndex,
    required List<UnitItem> units,
    required CourseLevel level,
    required PolandController ctrl,
  }) async {
    if (targetUnitIndex < 0 || targetUnitIndex >= units.length) return;

    // Trigger silent rolling 3-lesson audio prefetch for the destination unit
    final destUnit = units[targetUnitIndex];
    if (destUnit.lessons.isNotEmpty) {
      ctrl.prefetchWindowAroundLesson(
        level: level,
        lessonId: destUnit.lessons.first.id,
      );
    }

    if (!_scrollController.hasClients) return;

    // If the target unit is already mounted in the viewport cache, ensureVisible directly
    final existingCtx = _unitKeys[targetUnitIndex]?.currentContext;
    if (existingCtx != null) {
      await Scrollable.ensureVisible(
        existingCtx,
        duration: const Duration(milliseconds: 420),
        curve: Curves.easeOutCubic,
        alignment: 0.04,
      );
      return;
    }

    // Estimate cumulative height of preceding units for fast virtualized jump
    double estimatedY = 230; // Top header sliver approximate height
    for (var i = 0; i < targetUnitIndex; i++) {
      final u = units[i];
      // Banner (~112) + lessons (~108 each) + optional chest (~92) + timed boss (~124) + spacing (~48)
      final hasChest = u.lessons.length >= 3 ? 92.0 : 0.0;
      estimatedY += 112.0 + (u.lessons.length * 108.0) + hasChest + 172.0;
    }
    final maxScroll = _scrollController.position.maxScrollExtent;
    final clamped = estimatedY.clamp(0.0, maxScroll > 0 ? maxScroll : estimatedY);

    await _scrollController.animateTo(
      clamped,
      duration: const Duration(milliseconds: 460),
      curve: Curves.easeOutCubic,
    );

    // Fine-tune alignment once the target sliver child is materialized
    if (!mounted) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final ctx = _unitKeys[targetUnitIndex]?.currentContext;
      if (ctx != null && mounted) {
        Scrollable.ensureVisible(
          ctx,
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOut,
          alignment: 0.04,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final ctrl = context.watch<PolandController>();
    final course = ctrl.activeCourse;
    final completionCounts = ctrl.completionCounts;
    final claimedPathChests = ctrl.settings.claimedPathChests;

    if (_lastCourseId != course.id) {
      _lastCourseId = course.id;
      _unitKeys.clear();
      _selectedSectionIndex =
          CurriculumProgression.highestUnlockedSectionIndex(course, completionCounts);
    }
    if (_selectedSectionIndex >= course.sections.length) {
      _selectedSectionIndex = 0;
    }

    final activeSection = course.sections[_selectedSectionIndex];
    _ensureUnifiedLoaded(ctrl, course.id, activeSection.level);

    final unifiedPath = ctrl.unifiedPathFor(course.id, activeSection.level);
    final isPathLoading = ctrl.isUnifiedPathLoading(course.id, activeSection.level);
    final allUnits = unifiedPath?.allUnits ?? activeSection.units;
    final coreUnitCount = unifiedPath?.coreUnits.length ?? activeSection.units.length;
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
          // 1. Flat Sticky Top HUD
          TopHudBar(
            course: course,
            profile: ctrl.profile,
            onCourseClick: () => _showCourseSwitcherSheet(context, ctrl),
            onStreakClick: () => _showStreakSheet(context, ctrl),
            onGemsClick: () => ctrl.selectTab(3),
            onHeartsClick: () => _showHeartsSheet(context, ctrl),
          ),

          if (ctrl.isCourseSwitching)
            const LinearProgressIndicator(
              minHeight: 3,
              color: PolandColors.duoSkyBlue,
            ),

          // 2. Virtualized Unified Winding Learning Path (60fps even with 100+ CEFR units)
          Expanded(
            child: CustomScrollView(
              controller: _scrollController,
              cacheExtent: 900,
              slivers: [
                SliverPadding(
                  padding: const EdgeInsets.only(top: 12),
                  sliver: SliverToBoxAdapter(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // Horizontal CEFR Section Selector Strip (A1..C2 + Standard Roadmap)
                        SizedBox(
                          height: 46,
                          child: ListView.separated(
                            scrollDirection: Axis.horizontal,
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            itemCount: course.sections.length +
                                (course.sections.any((s) => s.cefrStandardNameFa.isNotEmpty)
                                    ? 1
                                    : 0),
                            separatorBuilder: (_, __) => const SizedBox(width: 8),
                            itemBuilder: (context, idx) {
                              if (idx == course.sections.length) {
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
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 12,
                                        vertical: 8,
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          const Icon(
                                            Icons.map_rounded,
                                            color: PolandColors.duoGreen,
                                            size: 17,
                                          ),
                                          const SizedBox(width: 6),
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
                                    setState(() {
                                      _selectedSectionIndex = idx;
                                      _unitKeys.clear();
                                    });
                                    if (_scrollController.hasClients) {
                                      _scrollController.jumpTo(0);
                                    }
                                    unawaited(ctrl.ensureUnifiedLevelPath(sec.level));
                                  },
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 8,
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 6,
                                            vertical: 2,
                                          ),
                                          decoration: BoxDecoration(
                                            color: selected
                                                ? PolandColors.duoSkyBlue
                                                : (secUnlocked
                                                    ? PolandColors.duoGreen
                                                        .withValues(alpha: 0.16)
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

                        // Unified Action Bar: Topic Quick-Jump (`پرش موضوعی`) + CEFR Vocab Bank
                        Padding(
                          padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                          child: Row(
                            children: [
                              Expanded(
                                flex: 6,
                                child: Material(
                                  color: context.cs.surface,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(16),
                                    side: const BorderSide(
                                      color: PolandColors.duoGreen,
                                      width: 2,
                                    ),
                                  ),
                                  child: InkWell(
                                    borderRadius: BorderRadius.circular(16),
                                    onTap: unifiedPath == null
                                        ? null
                                        : () => _showTopicQuickJumpSheet(
                                              context: context,
                                              ctrl: ctrl,
                                              course: course,
                                              activeSection: activeSection,
                                              unifiedPath: unifiedPath,
                                              completionCounts: completionCounts,
                                            ),
                                    child: ConstrainedBox(
                                      constraints: const BoxConstraints(minHeight: 54),
                                      child: Padding(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 12,
                                          vertical: 9,
                                        ),
                                        child: Row(
                                          children: [
                                            const Icon(
                                              Icons.explore_rounded,
                                              color: PolandColors.duoGreen,
                                              size: 22,
                                            ),
                                            const SizedBox(width: 9),
                                            Expanded(
                                              child: Column(
                                                crossAxisAlignment: CrossAxisAlignment.start,
                                                mainAxisAlignment: MainAxisAlignment.center,
                                                children: [
                                                  Text(
                                                    'پرش موضوعی',
                                                    maxLines: 1,
                                                    overflow: TextOverflow.ellipsis,
                                                    style: context.tt.titleSmall?.copyWith(
                                                      fontWeight: FontWeight.w800,
                                                      color: context.cs.onSurface,
                                                    ),
                                                  ),
                                                  Text(
                                                    unifiedPath != null
                                                        ? '${toPersianDigits(unifiedPath.topicGroups.length)} موضوع · ${toPersianDigits(allUnits.length)} یونیت'
                                                        : 'در حال آماده‌سازی موضوعات...',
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
                                              Icons.keyboard_arrow_down_rounded,
                                              color: PolandColors.duoGreen,
                                              size: 20,
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                flex: 5,
                                child: Builder(builder: (_) {
                                  final target = CefrVocabBankRepository.targetFor(
                                    course.id,
                                    activeSection.level,
                                  );
                                  final targetWords =
                                      unifiedPath?.levelEntries.length ?? target?.newWords ?? 1000;
                                  return Material(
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
                                      child: ConstrainedBox(
                                        constraints: const BoxConstraints(minHeight: 54),
                                        child: Padding(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 11,
                                            vertical: 9,
                                          ),
                                          child: Row(
                                            children: [
                                              const Icon(
                                                Icons.menu_book_rounded,
                                                color: PolandColors.duoSkyBlue,
                                                size: 20,
                                              ),
                                              const SizedBox(width: 8),
                                              Expanded(
                                                child: Column(
                                                  crossAxisAlignment: CrossAxisAlignment.start,
                                                  mainAxisAlignment: MainAxisAlignment.center,
                                                  children: [
                                                    Text(
                                                      'واژه‌نامه ${activeSection.level.badge}',
                                                      maxLines: 1,
                                                      overflow: TextOverflow.ellipsis,
                                                      style: context.tt.titleSmall?.copyWith(
                                                        fontWeight: FontWeight.w800,
                                                        color: context.cs.onSurface,
                                                      ),
                                                    ),
                                                    Text(
                                                      '${toPersianDigits(targetWords)} واژه',
                                                      maxLines: 1,
                                                      overflow: TextOverflow.ellipsis,
                                                      style: context.tt.labelSmall?.copyWith(
                                                        color: context.cs.onSurfaceVariant,
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ),
                                  );
                                }),
                              ),
                            ],
                          ),
                        ),

                        // Per-Language Exponential Spaced-Repetition Review Cards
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

                        // Compact Review Cards & Mistakes Hub (strictly filtered to active language)
                        if (activeCourseMistakes.isNotEmpty) ...[
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            child: Material(
                              color: context.cs.surface,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                                side: const BorderSide(
                                  color: PolandColors.coachViolet,
                                  width: 2,
                                ),
                              ),
                              child: InkWell(
                                borderRadius: BorderRadius.circular(16),
                                onTap: () => _showMistakesHubSheet(context, ctrl),
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                    vertical: 10,
                                  ),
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
                                          'کارت‌های مرور: ${toPersianDigits(activeCourseMistakes.length)} اشتباه اخیر (${course.nameFa})',
                                          style: context.tt.titleSmall?.copyWith(
                                            fontWeight: FontWeight.w700,
                                            color: context.cs.onSurface,
                                          ),
                                        ),
                                      ),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 10,
                                          vertical: 4,
                                        ),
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
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 10,
                              ),
                              decoration: BoxDecoration(
                                color: context.cs.surfaceContainerHighest
                                    .withValues(alpha: 0.7),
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
                                      'سطح ${activeSection.level.badge} به ترتیب استاندارد قفل است. بخش قبلی را کامل کن یا آزمون تعیین سطح بده.',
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
                      ],
                    ),
                  ),
                ),

                // Virtualized SliverList of Unified Units (Core Grammar + CEFR Dynamic Vocab)
                SliverList.builder(
                  itemCount: allUnits.length,
                  itemBuilder: (context, unitIdx) {
                    final unit = allUnits[unitIdx];
                    final isFirstVocabUnit = unit.isDynamicVocab &&
                        unitIdx == coreUnitCount &&
                        unifiedPath != null &&
                        unifiedPath.vocabUnits.isNotEmpty;

                    return KeyedSubtree(
                      key: _keyForUnit(unitIdx),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (isFirstVocabUnit)
                            _buildVocabPathDivider(
                              context: context,
                              activeSection: activeSection,
                              unifiedPath: unifiedPath,
                              onOpenTopicJump: () => _showTopicQuickJumpSheet(
                                context: context,
                                ctrl: ctrl,
                                course: course,
                                activeSection: activeSection,
                                unifiedPath: unifiedPath,
                                completionCounts: completionCounts,
                              ),
                            ),
                          ..._buildUnitWidgets(
                            context: context,
                            ctrl: ctrl,
                            course: course,
                            activeSection: activeSection,
                            sectionUnlocked: sectionUnlocked,
                            allUnits: allUnits,
                            unitIdx: unitIdx,
                            unit: unit,
                            unifiedPath: unifiedPath,
                            completionCounts: completionCounts,
                            claimedPathChests: claimedPathChests,
                          ),
                        ],
                      ),
                    );
                  },
                ),

                // Subtle loading footer while CEFR vocab shard hydrates lazily
                if (isPathLoading)
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.2,
                              color: PolandColors.duoGreen,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Text(
                            'در حال افزودن یونیت‌های واژگان سطح ${activeSection.level.badge}...',
                            style: context.tt.bodySmall?.copyWith(
                              color: context.cs.onSurfaceVariant,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                const SliverToBoxAdapter(child: SizedBox(height: 108)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildVocabPathDivider({
    required BuildContext context,
    required CourseSection activeSection,
    required UnifiedLevelPath unifiedPath,
    required VoidCallback onOpenTopicJump,
  }) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 18),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: context.cs.surface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: PolandColors.duoGreen.withValues(alpha: 0.45),
            width: 1.5,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: PolandColors.duoGreen.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(
                Icons.auto_stories_rounded,
                color: PolandColors.duoGreen,
                size: 22,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'مسیر واژگان استاندارد سطح ${activeSection.level.badge}',
                    style: context.tt.titleSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: context.cs.onSurface,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${toPersianDigits(unifiedPath.levelEntries.length)} واژه · ${toPersianDigits(unifiedPath.vocabUnits.length)} یونیت موضوعی · ۸ واژه در هر درس',
                    style: context.tt.labelSmall?.copyWith(
                      color: context.cs.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            TextButton(
              onPressed: onOpenTopicJump,
              style: TextButton.styleFrom(
                foregroundColor: PolandColors.duoGreen,
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              ),
              child: const Text(
                'موضوعات',
                style: TextStyle(fontWeight: FontWeight.w800),
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<Widget> _buildUnitWidgets({
    required BuildContext context,
    required PolandController ctrl,
    required LanguageCourse course,
    required CourseSection activeSection,
    required bool sectionUnlocked,
    required List<UnitItem> allUnits,
    required int unitIdx,
    required UnitItem unit,
    required UnifiedLevelPath? unifiedPath,
    required Map<String, int> completionCounts,
    required Set<String> claimedPathChests,
  }) {
    final (unitColor, unitShadow) = _unitPalettes[unitIdx % _unitPalettes.length];
    final sideMood = _sidekickMoods[unitIdx % _sidekickMoods.length];
    final unitUnlocked = sectionUnlocked &&
        CurriculumProgression.isUnitUnlockedInList(allUnits, unitIdx, completionCounts);
    final nextActiveIndex = unit.lessons.indexWhere(
      (l) => (completionCounts[l.id] ?? 0) < 4,
    );

    final unitLabel = unit.isDynamicVocab
        ? 'سطح ${activeSection.level.badge} · واژگان · یونیت ${toPersianDigits(unit.number)}'
        : 'بخش ${toPersianDigits(_selectedSectionIndex + 1)} (${activeSection.level.badge}) · گرامر و مکالمه · یونیت ${toPersianDigits(unit.number)}';

    final widgets = <Widget>[
      UnitSectionBanner(
        unitLabelFa: unitLabel,
        titleFa: unit.titleFa,
        subtitleFa: unit.subtitleFa,
        bannerColor: unitColor,
        bannerShadow: unitShadow,
        onGuideClick: () => _showGuidebookSheet(
          context,
          course,
          unit,
          unifiedPath: unifiedPath,
        ),
      ),
      const SizedBox(height: 16),
    ];

    if (!unitUnlocked) {
      final jumpLabel = (!sectionUnlocked && unitIdx == 0)
          ? 'آزمون تعیین سطح ${activeSection.level.badge}'
          : 'رفتن مستقیم به این یونیت (آزمون کوتاه)';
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
                onTap: () => ctrl.startJumpHereCheckpoint(
                  unit,
                  level: activeSection.level,
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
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
      final unlocked = sectionUnlocked &&
          CurriculumProgression.isLessonUnlockedInList(
            allUnits,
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
                    onTap: () => ctrl.startLesson(
                      lesson,
                      level: activeSection.level,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );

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
    final bossUnlocked = sectionUnlocked &&
        CurriculumProgression.isTimedBossUnlockedInList(
          allUnits,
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
              : 'چالش زمان‌دار یونیت ${toPersianDigits(unit.number)}',
          unlocked: bossUnlocked,
          completed: (bossState?.completions ?? 0) > 0,
          bestSecondsLeft: bossState?.bestSecondsLeft ?? 0,
          onTap: () => ctrl.startTimedBoss(
            unit,
            level: activeSection.level,
          ),
        ),
      ),
      const SizedBox(height: 28),
    ]);

    return widgets;
  }

  // --- Searchable Topic Quick-Jump Bottom Sheet (`پرش موضوعی`) ---
  void _showTopicQuickJumpSheet({
    required BuildContext context,
    required PolandController ctrl,
    required LanguageCourse course,
    required CourseSection activeSection,
    required UnifiedLevelPath unifiedPath,
    required Map<String, int> completionCounts,
  }) {
    final searchCtrl = TextEditingController();

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setSheetState) {
            final query = searchCtrl.text.trim().toLowerCase();
            final vocabGroups =
                unifiedPath.topicGroups.where((g) => !g.isCoreGrammar).toList();
            final groups = query.isEmpty
                ? vocabGroups
                : vocabGroups
                    .where((g) => g.titleFa.toLowerCase().contains(query))
                    .toList();

            final coreTotalLessons = unifiedPath.coreUnits
                .fold<int>(0, (s, u) => s + u.lessons.length);
            final coreDoneLessons = unifiedPath.coreUnits
                .expand((u) => u.lessons)
                .where((l) => (completionCounts[l.id] ?? 0) >= 1)
                .length;

            return DraggableScrollableSheet(
              initialChildSize: 0.78,
              minChildSize: 0.5,
              maxChildSize: 0.92,
              expand: false,
              builder: (_, scrollCtrl) => Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 2, 20, 10),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'پرش موضوعی · سطح ${activeSection.level.badge} (${course.nameFa})',
                          style: context.tt.titleLarge?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${toPersianDigits(unifiedPath.allUnits.length)} یونیت · ${toPersianDigits(unifiedPath.levelEntries.length)} واژه CEFR در ${toPersianDigits(vocabGroups.length)} موضوع',
                          style: context.tt.bodySmall?.copyWith(
                            color: context.cs.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          controller: searchCtrl,
                          onChanged: (_) => setSheetState(() {}),
                          decoration: InputDecoration(
                            hintText: 'جستجوی موضوع (مثلاً سفر، غذا، کار...)',
                            prefixIcon: const Icon(Icons.search_rounded),
                            suffixIcon: query.isEmpty
                                ? null
                                : IconButton(
                                    onPressed: () {
                                      searchCtrl.clear();
                                      setSheetState(() {});
                                    },
                                    icon: const Icon(Icons.close_rounded, size: 18),
                                  ),
                            filled: true,
                            fillColor: context.cs.surfaceContainerHighest
                                .withValues(alpha: 0.55),
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 12,
                            ),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                              borderSide: BorderSide(
                                color: context.polandColors.border,
                                width: 1.5,
                              ),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                              borderSide: BorderSide(
                                color: context.polandColors.border,
                                width: 1.5,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: ListView.builder(
                      controller: scrollCtrl,
                      padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
                      itemCount: (query.isEmpty ? 1 : 0) + groups.length,
                      itemBuilder: (_, idx) {
                        if (query.isEmpty && idx == 0) {
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: Material(
                              color: context.cs.secondaryContainer,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                                side: const BorderSide(
                                  color: PolandColors.duoSkyBlue,
                                  width: 2,
                                ),
                              ),
                              child: InkWell(
                                borderRadius: BorderRadius.circular(16),
                                onTap: () {
                                  Navigator.of(ctx).pop();
                                  unawaited(
                                    _jumpToUnitIndex(
                                      targetUnitIndex: 0,
                                      units: unifiedPath.allUnits,
                                      level: activeSection.level,
                                      ctrl: ctrl,
                                    ),
                                  );
                                },
                                child: Padding(
                                  padding: const EdgeInsets.all(14),
                                  child: Row(
                                    children: [
                                      const Icon(
                                        Icons.school_rounded,
                                        color: PolandColors.duoSkyBlue,
                                        size: 24,
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              'یونیت‌های گرامر و مکالمه پایه',
                                              style: context.tt.titleSmall?.copyWith(
                                                fontWeight: FontWeight.w800,
                                              ),
                                            ),
                                            const SizedBox(height: 2),
                                            Text(
                                              '${toPersianDigits(unifiedPath.coreUnits.length)} یونیت · ${toPersianDigits(coreDoneLessons)} از ${toPersianDigits(coreTotalLessons)} درس تکمیل‌شده',
                                              style: context.tt.bodySmall,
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
                        }

                        final group = groups[query.isEmpty ? idx - 1 : idx];
                        final groupUnits = unifiedPath.allUnits.sublist(
                          group.firstUnitIndex,
                          (group.firstUnitIndex + group.unitCount)
                              .clamp(0, unifiedPath.allUnits.length),
                        );
                        final totalLessons =
                            groupUnits.fold<int>(0, (s, u) => s + u.lessons.length);
                        final doneLessons = groupUnits
                            .expand((u) => u.lessons)
                            .where((l) => (completionCounts[l.id] ?? 0) >= 1)
                            .length;
                        final firstUnitNum = groupUnits.isNotEmpty
                            ? groupUnits.first.number
                            : group.firstUnitIndex + 1;
                        final lastUnitNum = groupUnits.isNotEmpty
                            ? groupUnits.last.number
                            : firstUnitNum;
                        final unitRangeText = firstUnitNum == lastUnitNum
                            ? 'یونیت ${toPersianDigits(firstUnitNum)}'
                            : 'یونیت ${toPersianDigits(firstUnitNum)} تا ${toPersianDigits(lastUnitNum)}';

                        return Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: Material(
                            color: context.cs.surface,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                              side: BorderSide(
                                color: doneLessons >= totalLessons && totalLessons > 0
                                    ? PolandColors.duoGreen
                                    : context.polandColors.border,
                                width: 1.8,
                              ),
                            ),
                            child: InkWell(
                              borderRadius: BorderRadius.circular(16),
                              onTap: () {
                                Navigator.of(ctx).pop();
                                unawaited(
                                  _jumpToUnitIndex(
                                    targetUnitIndex: group.firstUnitIndex,
                                    units: unifiedPath.allUnits,
                                    level: activeSection.level,
                                    ctrl: ctrl,
                                  ),
                                );
                              },
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 12,
                                ),
                                child: Row(
                                  children: [
                                    Container(
                                      width: 38,
                                      height: 38,
                                      decoration: BoxDecoration(
                                        color: PolandColors.duoGreen
                                            .withValues(alpha: 0.13),
                                        borderRadius: BorderRadius.circular(11),
                                      ),
                                      alignment: Alignment.center,
                                      child: Text(
                                        toPersianDigits(firstUnitNum),
                                        style: context.tt.labelLarge?.copyWith(
                                          fontWeight: FontWeight.w800,
                                          color: PolandColors.duoGreenShadow,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            group.titleFa,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: context.tt.titleSmall?.copyWith(
                                              fontWeight: FontWeight.w800,
                                            ),
                                          ),
                                          const SizedBox(height: 2),
                                          Text(
                                            '$unitRangeText · ${toPersianDigits(group.totalWords)} واژه · ${toPersianDigits(doneLessons)} از ${toPersianDigits(totalLessons)} درس',
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: context.tt.labelSmall?.copyWith(
                                              color: context.cs.onSurfaceVariant,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    Icon(
                                      doneLessons >= totalLessons && totalLessons > 0
                                          ? Icons.check_circle_rounded
                                          : Icons.chevron_left_rounded,
                                      color: doneLessons >= totalLessons && totalLessons > 0
                                          ? PolandColors.duoGreen
                                          : context.cs.onSurfaceVariant,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    ).whenComplete(searchCtrl.dispose);
  }

  // --- Course Switcher Bottom Sheet (Manifest-Driven Lazy Loading across all 9 languages) ---
  void _showCourseSwitcherSheet(BuildContext context, PolandController ctrl) {
    final summaries = CurriculumRepository.courseSummaries;
    unawaited(AudioFeedbackManager.instance.refreshGlobalCacheStat());

    showModalBottomSheet<void>(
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
          builder: (_, scrollCtrl) => ValueListenableBuilder<TotalAudioCacheStat>(
            valueListenable: AudioFeedbackManager.instance.globalCacheStatNotifier,
            builder: (_, globalStat, __) => ListView(
              controller: scrollCtrl,
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
              children: [
                Text(
                  'دوره‌های زبان من (${toPersianDigits(summaries.length)} زبان)',
                  style: context.tt.headlineSmall?.copyWith(fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 4),
                Text(
                  'هر زبان فقط وقتی انتخابش کنی بارگذاری می‌شه و صدای درس‌های بعدی خودکار ذخیره می‌شه.',
                  style: context.tt.bodySmall,
                ),
                const SizedBox(height: 14),
                for (final s in summaries) ...[
                  Builder(builder: (_) {
                    final selected = s.id == ctrl.activeCourse.id;
                    final narrator =
                        AudioFeedbackManager.narratorForLanguage(s.ttsLanguageTag);
                    final doneCount = completionCounts.entries
                        .where((e) =>
                            e.value >= 1 &&
                            (e.key.startsWith('${s.id}_') ||
                                e.key.startsWith('dv_${s.id}_')))
                        .length;
                    final langStat = globalStat.byLang[s.id];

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
                            unawaited(ctrl.switchCourse(s.id));
                          },
                          child: Padding(
                            padding: const EdgeInsets.all(14),
                            child: Row(
                              children: [
                                Text(s.flagEmoji, style: const TextStyle(fontSize: 30)),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Text(
                                            s.nameFa,
                                            style: context.tt.titleMedium?.copyWith(
                                              fontWeight: FontWeight.w800,
                                            ),
                                          ),
                                          const SizedBox(width: 8),
                                          Text(
                                            s.nativeName,
                                            style: context.tt.labelMedium?.copyWith(
                                              color: context.cs.onSurfaceVariant,
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        'CEFR ${s.levels.isNotEmpty ? '${s.levels.first.badge} تا ${s.levels.last.badge}' : 'A1 تا C2'} · ${toPersianDigits(doneCount)} درس تکمیل‌شده',
                                        style: context.tt.bodySmall,
                                      ),
                                      Text(
                                        'گوینده: ${narrator.displayNameFa}${langStat != null && langStat.clips > 0 ? ' · ${toPersianDigits(langStat.clips)} فایل صوتی آماده' : ' · ذخیره خودکار ۳ درس پیش‌رو'}',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: context.tt.labelSmall?.copyWith(
                                          color: PolandColors.duoGreen,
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
                  }),
                ],
              ],
            ),
          ),
        );
      },
    );
  }

  // --- Unit Guidebook Bottom Sheet (supports both Core Grammar & Dynamic CEFR Vocab Units) ---
  void _showGuidebookSheet(
    BuildContext context,
    LanguageCourse course,
    UnitItem unit, {
    UnifiedLevelPath? unifiedPath,
  }) {
    final seen = <String>{};
    final keyPhrases = <(String, String)>[];

    if (unit.isDynamicVocab && unifiedPath != null) {
      final entries = unifiedPath.entriesForUnit(unit.id);
      for (final entry in entries.take(8)) {
        if (entry.word.trim().isNotEmpty && seen.add(entry.word.toLowerCase())) {
          keyPhrases.add((entry.word.trim(), entry.meaningFa.trim()));
        }
      }
    } else {
      for (final l in unit.lessons) {
        for (final pair in LessonRoundEngine.extractVerifiedPairs(l)) {
          if (pair.$1.trim().isNotEmpty &&
              pair.$2.trim().isNotEmpty &&
              pair.$1.length <= 54 &&
              seen.add(pair.$1.toLowerCase())) {
            keyPhrases.add(pair);
            if (keyPhrases.length >= 6) break;
          }
        }
        if (keyPhrases.length >= 6) break;
      }
    }

    final isArabic = course.id == 'ar';

    showModalBottomSheet<void>(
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
                          'دفترچه راهنمای یونیت ${toPersianDigits(unit.number)}',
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
                  'واژگان و عبارات کلیدی این یونیت (برای شنیدن بزن):',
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
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 10,
                          ),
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
                                      textDirection: isArabic
                                          ? TextDirection.rtl
                                          : TextDirection.ltr,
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

    showModalBottomSheet<void>(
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
                '${toPersianDigits(ctrl.profile.streakDays)} روز زنجیره متوالی!',
                style: context.tt.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: PolandColors.streakFlame,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'محافظ استریک موجود: ${toPersianDigits(ctrl.profile.streakFreezes)} عدد ❄️',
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
    showModalBottomSheet<void>(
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
                '${toPersianDigits(ctrl.profile.hearts)} از ${toPersianDigits(ctrl.profile.maxHearts)} قلب داری',
                style: context.tt.titleLarge?.copyWith(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 6),
              Text(
                canRecover
                    ? 'با هر پاسخ اشتباه ۱ قلب کم می‌شه. هر حساب روزی ۱ بار می‌تونه با تمرین جبرانی کوتاه ۱ قلب رایگان بگیره!'
                    : 'سهمیه جان رایگان امروزت استفاده شده. فردا دوباره می‌تونی رایگان جان بگیری یا از فروشگاه بامبو بگیری.',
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
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (_) => CefrRoadmapSheet(
        course: ctrl.activeCourse,
        completionCounts: ctrl.completionCounts,
        activeSectionIndex: _selectedSectionIndex,
        onSelectSection: (idx) {
          setState(() {
            _selectedSectionIndex = idx;
            _unitKeys.clear();
          });
          if (idx < ctrl.activeCourse.sections.length) {
            unawaited(ctrl.ensureUnifiedLevelPath(ctrl.activeCourse.sections[idx].level));
          }
        },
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

    showModalBottomSheet<void>(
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
