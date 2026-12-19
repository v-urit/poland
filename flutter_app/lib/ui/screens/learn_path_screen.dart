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
import '../../system/audio_pack_downloader.dart';
import '../../viewmodel/poland_controller.dart';
import '../components/animated_poland_panda.dart';
import '../components/cefr_roadmap_components.dart';
import '../components/cefr_vocab_bank_screen.dart';
import '../components/halftone_dot_ripple.dart';
import '../components/level_audio_pack_banner.dart';
import '../components/ora/ora_path_choreographer.dart';
import '../components/poland_loading_views.dart';
import '../components/quest_reward_box.dart';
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
  final Map<String, GlobalKey> _lessonNodeKeys = {};

  int _selectedSectionIndex = 0;
  String _lastCourseId = '';
  String _lastRequestedUnifiedKey = '';
  String _lastRequestedLevelPackKey = '';
  String _lastAutoRestoredAnchorKey = '';
  int? _activeDisplayUnitIndex;
  bool _isJumping = false;
  bool _scrollCheckPending = false;
  List<UnitItem>? _plannedUnits;
  Map<String, PathRewardChestSpec> _plannedChests = const {};

  static const _sCurveOffsets = <double>[0, -60, -28, 42, 58, 0];

  static (Color bannerBg, Color bannerShadow, Color nodeFace, Color nodeLip) _unitPaletteFor(
    int unitIdx,
    bool isDark,
  ) {
    switch (unitIdx % 4) {
      case 0: // Flagship shadcn Monochrome Graphite / Ivory
        return isDark
            ? (
                const Color(0xFF18181B),
                const Color(0xFF0E0E11),
                const Color(0xFFF4F4F5),
                const Color(0xFFA1A1AA),
              )
            : (
                const Color(0xFF18181B),
                const Color(0xFF09090B),
                const Color(0xFF18181B),
                const Color(0xFF09090B),
              );
      case 1: // Calm Slate Steel
        return isDark
            ? (
                const Color(0xFF1E293B),
                const Color(0xFF131B29),
                const Color(0xFFCBD5E1),
                const Color(0xFF64748B),
              )
            : (
                const Color(0xFF334155),
                const Color(0xFF1E293B),
                const Color(0xFF334155),
                const Color(0xFF1E293B),
              );
      case 2: // Calm Forest Emerald (reserves gold strictly for 4/4 mastered lessons)
        return isDark
            ? (
                const Color(0xFF13261C),
                const Color(0xFF0B1811),
                const Color(0xFF34D399),
                const Color(0xFF059669),
              )
            : (
                const Color(0xFF15803D),
                const Color(0xFF166534),
                const Color(0xFF16A34A),
                const Color(0xFF15803D),
              );
      default: // Deep Muted Petrol
        return isDark
            ? (
                const Color(0xFF132928),
                const Color(0xFF0C1C1B),
                const Color(0xFF5EEAD4),
                const Color(0xFF0D9488),
              )
            : (
                const Color(0xFF115E59),
                const Color(0xFF0D4A46),
                const Color(0xFF0F766E),
                const Color(0xFF115E59),
              );
    }
  }


  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onPathScrolled);
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onPathScrolled);
    _scrollController.dispose();
    super.dispose();
  }

  void _onPathScrolled() {
    if (_scrollCheckPending || _isJumping) return;
    _scrollCheckPending = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _scrollCheckPending = false;
      _updateVisibleUnit();
    });
  }

  void _updateVisibleUnit() {
    if (_isJumping || !mounted || !_scrollController.hasClients) return;
    // Detect which mounted unit banner is currently closest to the top of the viewport
    int? bestIdx;
    double bestDist = double.infinity;
    for (final entry in _unitKeys.entries) {
      final ctx = entry.value.currentContext;
      if (ctx == null) continue;
      final ro = ctx.findRenderObject();
      if (ro is! RenderBox || !ro.hasSize) continue;
      final topY = ro.localToGlobal(Offset.zero).dy;
      final dist = (topY - 140.0).abs();
      if (dist < bestDist) {
        bestDist = dist;
        bestIdx = entry.key;
      }
    }
    if (bestIdx != null && bestIdx != _activeDisplayUnitIndex) {
      setState(() => _activeDisplayUnitIndex = bestIdx);
    }
  }

  GlobalKey _keyForUnit(int unitIdx) =>
      _unitKeys.putIfAbsent(unitIdx, () => GlobalKey(debugLabel: 'unit_$unitIdx'));

  void _ensureUnifiedLoaded(PolandController ctrl, String courseId, CourseLevel level) {
    final key = '${courseId}_${level.badge.toLowerCase()}';
    final needsUnified = ctrl.unifiedPathFor(courseId, level) == null &&
        !ctrl.isUnifiedPathLoading(courseId, level);
    final needsLevelAudio = _lastRequestedLevelPackKey != key;

    if (!needsUnified && !needsLevelAudio && _lastRequestedUnifiedKey == key) {
      return;
    }
    _lastRequestedUnifiedKey = key;
    if (needsLevelAudio) {
      _lastRequestedLevelPackKey = key;
    }

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (needsUnified) {
        unawaited(ctrl.ensureUnifiedLevelPath(level, courseId: courseId));
      }
      if (needsLevelAudio) {
        unawaited(ctrl.ensureLevelAudioPackReady(level));
      }
    });
  }

  static double _estimateUnitHeight(UnitItem u) {
    final hasChest = u.lessons.length >= 3 ? 88.0 : 0.0;
    return 116.0 + (u.lessons.length * 124.0) + hasChest + 176.0;
  }

  static String _normalizeSearchDigits(String input) {
    const persian = '۰۱۲۳۴۵۶۷۸۹';
    const arabic = '٠١٢٣٤٥٦٧٨٩';
    final buf = StringBuffer();
    for (var i = 0; i < input.length; i++) {
      final ch = input[i];
      final pi = persian.indexOf(ch);
      if (pi >= 0) {
        buf.write(pi);
        continue;
      }
      final ai = arabic.indexOf(ch);
      if (ai >= 0) {
        buf.write(ai);
        continue;
      }
      buf.write(ch);
    }
    return buf.toString();
  }

  Future<void> _jumpToUnitIndex({
    required int targetUnitIndex,
    required List<UnitItem> units,
    required CourseLevel level,
    required PolandController ctrl,
    bool saveAnchor = true,
    bool animate = true,
  }) async {
    if (targetUnitIndex < 0 || targetUnitIndex >= units.length) return;

    if (!mounted) return;
    animate = animate && !MediaQuery.disableAnimationsOf(context);
    final destUnit = units[targetUnitIndex];
    final anchorKey = '${ctrl.activeCourse.id}_${level.badge.toLowerCase()}_${destUnit.id}';
    _lastAutoRestoredAnchorKey = anchorKey;

    if (mounted) {
      setState(() => _activeDisplayUnitIndex = targetUnitIndex);
    }

    if (saveAnchor) {
      unawaited(
        ctrl.setPathAnchor(
          courseId: ctrl.activeCourse.id,
          level: level,
          unitId: destUnit.id,
        ),
      );
    }

    if (!_scrollController.hasClients) return;

    _isJumping = true;
    try {
      // Fast path: target unit is already materialized in viewport cache
      final existingCtx = _unitKeys[targetUnitIndex]?.currentContext;
      if (existingCtx != null) {
        await Scrollable.ensureVisible(
          existingCtx,
          duration: animate ? const Duration(milliseconds: 380) : Duration.zero,
          curve: Curves.easeOutCubic,
          alignment: 0.02,
        );
        return;
      }

      // Initial cumulative height estimate
      double estimatedY = 120.0;
      for (var i = 0; i < targetUnitIndex; i++) {
        estimatedY += _estimateUnitHeight(units[i]);
      }

      // Converging virtualized jump (up to 4 quick refinement passes so even Unit 28..100 lands dead-on)
      double targetOffset = estimatedY;
      for (var pass = 0; pass < 4; pass++) {
        if (!mounted || !_scrollController.hasClients) return;
        final maxScroll = _scrollController.position.maxScrollExtent;
        final clamped = targetOffset.clamp(0.0, maxScroll > 0 ? maxScroll : targetOffset);

        if (pass == 0 && animate) {
          await _scrollController.animateTo(
            clamped,
            duration: const Duration(milliseconds: 360),
            curve: Curves.easeOutCubic,
          );
        } else {
          _scrollController.jumpTo(clamped);
        }

        await WidgetsBinding.instance.endOfFrame;
        if (!mounted || !_scrollController.hasClients) return;

        final ctx = _unitKeys[targetUnitIndex]?.currentContext;
        if (ctx != null) {
          await Scrollable.ensureVisible(
            ctx,
            duration: animate ? const Duration(milliseconds: 200) : Duration.zero,
            curve: Curves.easeOut,
            alignment: 0.02,
          );
          return;
        }

        // Refine using nearest currently mounted unit key
        int? nearestIdx;
        int nearestGap = 1 << 30;
        for (final entry in _unitKeys.entries) {
          if (entry.value.currentContext == null) continue;
          final gap = (entry.key - targetUnitIndex).abs();
          if (gap < nearestGap) {
            nearestGap = gap;
            nearestIdx = entry.key;
          }
        }
        if (nearestIdx == null) break;

        double delta = 0;
        if (nearestIdx < targetUnitIndex) {
          for (var i = nearestIdx; i < targetUnitIndex; i++) {
            delta += _estimateUnitHeight(units[i]);
          }
        } else {
          for (var i = targetUnitIndex; i < nearestIdx; i++) {
            delta -= _estimateUnitHeight(units[i]);
          }
        }
        targetOffset = _scrollController.offset + delta;
      }
    } finally {
      _isJumping = false;
    }
  }

  /// Smoothly scrolls the learning path so a newly unlocked lesson node lands
  /// comfortably near the center of the viewport right after finishing a lesson.
  Future<void> _scrollToLessonNode({
    required int targetUnitIndex,
    required String lessonId,
    required List<UnitItem> units,
    required CourseLevel level,
    required PolandController ctrl,
  }) async {
    if (!mounted || !_scrollController.hasClients) return;
    final animate = !MediaQuery.disableAnimationsOf(context);
    _isJumping = true;
    try {
      // Already called after layout. Start scrolling before the next vsync.
      final existingCtx = _lessonNodeKeys[lessonId]?.currentContext;
      if (existingCtx != null && existingCtx.mounted) {
        if (_activeDisplayUnitIndex != targetUnitIndex) {
          setState(() => _activeDisplayUnitIndex = targetUnitIndex);
        }
        await Scrollable.ensureVisible(
          existingCtx,
          alignment: 0.42,
          duration: animate ? const Duration(milliseconds: 380) : Duration.zero,
          curve: Curves.easeOutCubic,
        );
        return;
      }

      // Target lesson is in a unit not yet built in the sliver cache (e.g. next unit):
      // scroll the unit into view first, then center the newly unlocked lesson node.
      _isJumping = false;
      await _jumpToUnitIndex(
        targetUnitIndex: targetUnitIndex,
        units: units,
        level: level,
        ctrl: ctrl,
        saveAnchor: false,
        animate: animate,
      );
      if (!mounted || !_scrollController.hasClients) return;
      _isJumping = true;
      await WidgetsBinding.instance.endOfFrame;
      final loadedCtx = _lessonNodeKeys[lessonId]?.currentContext;
      if (loadedCtx != null && loadedCtx.mounted) {
        await Scrollable.ensureVisible(
          loadedCtx,
          alignment: 0.42,
          duration: animate ? const Duration(milliseconds: 280) : Duration.zero,
          curve: Curves.easeOutCubic,
        );
      }
    } finally {
      _isJumping = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final ctrl = context.watch<PolandController>();
    final course = ctrl.activeCourse;
    final completionCounts = ctrl.completionCounts;

    if (_lastCourseId != course.id) {
      _lastCourseId = course.id;
      _unitKeys.clear();
      _lessonNodeKeys.clear();
      _lastAutoRestoredAnchorKey = '';
      _activeDisplayUnitIndex = null;
      final savedLevel = ctrl.focusedLevelFor(course.id);
      final savedIdx = savedLevel != null
          ? course.sections.indexWhere((s) => s.level == savedLevel)
          : -1;
      _selectedSectionIndex = savedIdx >= 0
          ? savedIdx
          : CurriculumProgression.highestUnlockedSectionIndex(course, completionCounts);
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
    final sectionUnlocked = CurriculumProgression.isSectionUnlocked(
      course,
      _selectedSectionIndex,
      completionCounts,
    );
    final anchoredUnitId = ctrl.focusedUnitIdFor(course.id, activeSection.level);
    final anchoredUnitIndex = (anchoredUnitId != null)
        ? allUnits.indexWhere((u) => u.id == anchoredUnitId)
        : -1;

    // Smoothly auto-scroll to the newly unlocked next lesson right after exiting
    // a first-time lesson completion (once activeSession == null and path is visible).
    final pendingTarget = ctrl.pendingPathScrollTarget;
    if (ctrl.activeSession == null &&
        pendingTarget != null &&
        pendingTarget.courseId == course.id &&
        pendingTarget.level == activeSection.level) {
      final targetUnitIdx = allUnits.indexWhere((u) => u.id == pendingTarget.unitId);
      if (targetUnitIdx >= 0) {
        ctrl.clearPendingPathScrollTarget();
        _lastAutoRestoredAnchorKey =
            '${course.id}_${activeSection.level.badge.toLowerCase()}_${pendingTarget.unitId}';
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted) return;
          unawaited(
            _scrollToLessonNode(
              targetUnitIndex: targetUnitIdx,
              lessonId: pendingTarget.lessonId,
              units: allUnits,
              level: activeSection.level,
              ctrl: ctrl,
            ),
          );
        });
      }
    }

    // Auto-restore scroll position to saved anchored unit (e.g. Unit 28) on cold start or course switch
    if (anchoredUnitIndex > 0) {
      final anchorKey = '${course.id}_${activeSection.level.badge.toLowerCase()}_$anchoredUnitId';
      if (_lastAutoRestoredAnchorKey != anchorKey) {
        _lastAutoRestoredAnchorKey = anchorKey;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted) return;
          unawaited(
            _jumpToUnitIndex(
              targetUnitIndex: anchoredUnitIndex,
              units: allUnits,
              level: activeSection.level,
              ctrl: ctrl,
              saveAnchor: false,
              animate: false,
            ),
          );
        });
      }
    }

    final borderColor = context.polandColors.border;
    // A scroll or download tick changes the header, not the order of lessons.
    if (!identical(_plannedUnits, allUnits)) {
      _plannedUnits = allUnits;
      _plannedChests = PathChestPlanner.planForLessonIds(
        courseId: course.id,
        levelCode: activeSection.level.badge,
        orderedLessonIds: [
          for (final unit in allUnits)
            for (final lesson in unit.lessons) lesson.id,
        ],
      );
    }
    final pathChests = _plannedChests;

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
            unlimitedHearts: ctrl.unlimitedHearts,
            onHeartsClick: () {
              if (ctrl.unlimitedHearts) {
                ctrl.showBanner('قلب نامحدود با اشتراک فعال');
              } else {
                _showHeartsSheet(context, ctrl);
              }
            },
          ),

          if (ctrl.isCourseSwitching)
            LinearProgressIndicator(
              minHeight: 3,
              color: context.cs.primary,
            ),

          // 1b. Persistent Sticky Action Bar: stays pinned while scrolling so Topic & Unit Jump never scrolls away!
          HalftoneDotRippleOverlay(
            triggerKey: course.id,
            origin: Alignment.topRight,
            borderRadius: BorderRadius.zero,
            palette: HalftoneWavePalette.forCourse(course.id),
            child: _buildPinnedQuickJumpBar(
              context: context,
              ctrl: ctrl,
              course: course,
              activeSection: activeSection,
              unifiedPath: unifiedPath,
              allUnits: allUnits,
              completionCounts: completionCounts,
              anchoredUnitIndex: anchoredUnitIndex,
              borderColor: borderColor,
            ),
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
                                          Icon(
                                            Icons.map_rounded,
                                            color: context.cs.onSurface,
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
                                    ? context.cs.primary
                                    : context.cs.surface,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                  side: BorderSide(
                                    color: selected ? context.cs.primary : borderColor,
                                    width: 1.5,
                                  ),
                                ),
                                child: InkWell(
                                  borderRadius: BorderRadius.circular(14),
                                  onTap: () {
                                    setState(() {
                                      _selectedSectionIndex = idx;
                                      _unitKeys.clear();
                                      _lastAutoRestoredAnchorKey = '';
                                      _activeDisplayUnitIndex = null;
                                    });
                                    unawaited(
                                      ctrl.setPathAnchor(
                                        courseId: course.id,
                                        level: sec.level,
                                      ),
                                    );
                                    if (_scrollController.hasClients) {
                                      _scrollController.jumpTo(0);
                                    }
                                    _lastRequestedLevelPackKey =
                                        '${course.id}_${sec.level.badge.toLowerCase()}';
                                    unawaited(ctrl.ensureUnifiedLevelPath(sec.level));
                                    unawaited(ctrl.ensureLevelAudioPackReady(sec.level));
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
                                                ? context.cs.onPrimary.withValues(alpha: 0.16)
                                                : context.cs.surfaceContainerHighest,
                                            borderRadius: BorderRadius.circular(8),
                                          ),
                                          child: Text(
                                            sec.level.badge,
                                            style: context.tt.labelSmall?.copyWith(
                                              fontWeight: FontWeight.w800,
                                              color: selected
                                                  ? context.cs.onPrimary
                                                  : (secUnlocked
                                                      ? context.cs.onSurface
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
                                                ? context.cs.onPrimary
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
                                            color: selected
                                                ? context.cs.onPrimary.withValues(alpha: 0.8)
                                                : context.cs.onSurfaceVariant,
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

                        const SizedBox(height: 10),

                        // Full-Level Resumable Offline Audio Pack Bar
                        ValueListenableBuilder<Map<String, LevelPackProgress>>(
                          valueListenable: AudioFeedbackManager.instance.levelPacksNotifier,
                          builder: (_, levelPacks, __) {
                            final packKey =
                                '${course.id.toLowerCase()}:${AudioFeedbackManager.levelToPackCode(activeSection.level)}';
                            final progress = levelPacks[packKey];
                            return LevelAudioPackBanner(
                              level: activeSection.level,
                              progress: progress,
                              onStartOrResume: () => unawaited(
                                ctrl.resumeLevelAudioDownload(activeSection.level),
                              ),
                              onPause: () => ctrl.pauseLevelAudioDownload(activeSection.level),
                            );
                          },
                        ),

                        const SizedBox(height: 10),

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
                            anchoredUnitId: anchoredUnitId,
                            pathChests: pathChests,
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

  Widget _buildPinnedQuickJumpBar({
    required BuildContext context,
    required PolandController ctrl,
    required LanguageCourse course,
    required CourseSection activeSection,
    required UnifiedLevelPath? unifiedPath,
    required List<UnitItem> allUnits,
    required Map<String, int> completionCounts,
    required int anchoredUnitIndex,
    required Color borderColor,
  }) {
    final displayIdx = _activeDisplayUnitIndex ?? (anchoredUnitIndex >= 0 ? anchoredUnitIndex : null);
    final activeUnit = (displayIdx != null && displayIdx >= 0 && displayIdx < allUnits.length)
        ? allUnits[displayIdx]
        : null;

    final jumpSubtitle = activeUnit != null
        ? 'یونیت ${toPersianDigits(activeUnit.number)} · ${activeUnit.titleFa}'
        : (unifiedPath != null
            ? '${toPersianDigits(unifiedPath.topicGroups.length)} موضوع · ${toPersianDigits(allUnits.length)} یونیت'
            : 'در حال آماده‌سازی موضوعات...');

    final target = CefrVocabBankRepository.targetFor(
      course.id,
      activeSection.level,
    );
    final targetWords = unifiedPath?.levelEntries.length ?? target?.newWords ?? 1000;

    return Container(
      key: const ValueKey('sticky_topic_jump_bar'),
      decoration: BoxDecoration(
        color: Theme.of(context).scaffoldBackgroundColor,
        border: Border(
          bottom: BorderSide(color: borderColor, width: 1.5),
        ),
      ),
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 9),
      child: Row(
        children: [
          Expanded(
            flex: 6,
            child: Material(
              color: context.cs.surface,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
                side: BorderSide(
                  color: borderColor,
                  width: 1.5,
                ),
              ),
              child: InkWell(
                borderRadius: BorderRadius.circular(14),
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
                  constraints: const BoxConstraints(minHeight: 48),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 11,
                      vertical: 7,
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 30,
                          height: 30,
                          decoration: BoxDecoration(
                            color: context.cs.surfaceContainerHighest,
                            borderRadius: BorderRadius.circular(9),
                          ),
                          alignment: Alignment.center,
                          child: Icon(
                            Icons.explore_rounded,
                            color: context.cs.onSurface,
                            size: 17,
                          ),
                        ),
                        const SizedBox(width: 8),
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
                                  height: 1.15,
                                ),
                              ),
                              Text(
                                jumpSubtitle,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: context.tt.labelSmall?.copyWith(
                                  color: context.cs.onSurfaceVariant,
                                  fontWeight: activeUnit != null ? FontWeight.w700 : FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Icon(
                          Icons.keyboard_arrow_down_rounded,
                          color: context.cs.onSurfaceVariant,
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
            flex: 4,
            child: Material(
              color: context.cs.surface,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
                side: BorderSide(color: borderColor, width: 1.5),
              ),
              child: InkWell(
                borderRadius: BorderRadius.circular(14),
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
                  constraints: const BoxConstraints(minHeight: 48),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 7,
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.menu_book_rounded,
                          color: context.cs.onSurface,
                          size: 19,
                        ),
                        const SizedBox(width: 7),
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
                                  height: 1.15,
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
            color: context.polandColors.border,
            width: 1.5,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: context.cs.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                Icons.auto_stories_rounded,
                color: context.cs.onSurface,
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
                    '${toPersianDigits(unifiedPath.levelEntries.length)} واژه · ${toPersianDigits(unifiedPath.vocabUnits.length)} یونیت موضوعی · تا ۴ واژهٔ تازه در هر درس',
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
                foregroundColor: context.cs.onSurface,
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
    required String? anchoredUnitId,
    required Map<String, PathRewardChestSpec> pathChests,
  }) {
    final (unitColor, unitShadow, nodeFace, nodeLip) =
        _unitPaletteFor(unitIdx, context.isDark);
    final effectiveSectionUnlocked =
        sectionUnlocked || (anchoredUnitId != null && anchoredUnitId.isNotEmpty);
    final unitUnlocked = effectiveSectionUnlocked &&
        CurriculumProgression.isUnitUnlockedInList(
          allUnits,
          unitIdx,
          completionCounts,
          anchoredUnitId: anchoredUnitId,
        );
    final bossUnlocked = effectiveSectionUnlocked &&
        CurriculumProgression.isTimedBossUnlockedInList(
          allUnits,
          unitIdx,
          completionCounts,
          anchoredUnitId: anchoredUnitId,
        );
    final bossState = ctrl.timedChallenges[unit.id];
    final bossCompleted = (bossState?.completions ?? 0) > 0;
    final oraChoreo = OraPathChoreographer.forUnit(
      unit: unit,
      unitIdx: unitIdx,
      unitUnlocked: unitUnlocked,
      bossUnlocked: bossUnlocked,
      bossCompleted: bossCompleted,
      completionCounts: completionCounts,
    );
    final nextActiveIndex = CurriculumProgression.nextActiveLessonIndexInUnit(
      unit,
      completionCounts,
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
          guideMood: oraChoreo.guideMood,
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
                side: BorderSide(color: context.polandColors.border, width: 1.5),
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
                      Icon(Icons.fast_forward_rounded, color: context.cs.onSurface, size: 18),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          jumpLabel,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: context.tt.labelLarge?.copyWith(
                            fontWeight: FontWeight.w800,
                            color: context.cs.onSurface,
                          ),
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

    // Serpentine S-Curve Lesson Nodes + Unit-Themed Ora Placements + Mid-Unit Treasure Chest
    for (var idx = 0; idx < unit.lessons.length; idx++) {
      final lesson = unit.lessons[idx];
      final completions = completionCounts[lesson.id] ?? 0;
      final unlocked = effectiveSectionUnlocked &&
          CurriculumProgression.isLessonUnlockedInList(
            allUnits,
            unitIdx,
            idx,
            completionCounts,
            anchoredUnitId: anchoredUnitId,
          );
      final isCurrentNext = unlocked && idx == nextActiveIndex;
      final xShift = _sCurveOffsets[idx % _sCurveOffsets.length];
      final oraPlacement = oraChoreo.placementAtLesson(idx);

      final lessonNodeKey = _lessonNodeKeys.putIfAbsent(lesson.id, () => GlobalKey());

      widgets.add(
        Padding(
          key: lessonNodeKey,
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: SizedBox(
            width: double.infinity,
            child: Stack(
              alignment: Alignment.center,
              children: [
                if (oraPlacement != null)
                  PositionedDirectional(
                    start: oraPlacement.onStartSide ? oraPlacement.edgeInset : null,
                    end: oraPlacement.onStartSide ? null : oraPlacement.edgeInset,
                    child: AnimatedPolandPanda(
                      mood: oraPlacement.mood,
                      size: oraPlacement.size,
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
                    unitAccentColor: nodeFace,
                    unitAccentShadow: nodeLip,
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

      final pathChest = pathChests[lesson.id];
      if (pathChest != null) {
        final chestUnlocked = unlocked && completions >= 1;
        final chestOpened = ctrl.settings.claimedPathRewardBoxIds.contains(pathChest.id);
        final chestShift = _sCurveOffsets[(idx + 1) % _sCurveOffsets.length] * 0.78;
        widgets.add(
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 10),
            child: Center(
              child: Transform.translate(
                offset: Offset(chestShift, 0),
                child: PathRewardChestNode(
                  chest: pathChest,
                  isUnlocked: chestUnlocked,
                  isOpened: chestOpened,
                  onTap: () async {
                    if (!chestUnlocked && !chestOpened) {
                      ctrl.showBanner('اول درس قبلی رو تموم کن تا این جعبه باز شه!');
                      return;
                    }
                    if (chestOpened) {
                      ctrl.showBanner('این جعبه قبلاً باز شده است!');
                      return;
                    }
                    final earned = await ctrl.claimPathRewardBox(pathChest);
                    if (earned > 0 && context.mounted) {
                      await showQuestRewardBoxDialog(
                        context,
                        tier: pathChest.tier,
                        rewardGems: earned,
                        questTitleFa: pathChest.titleFa,
                      );
                    }
                  },
                ),
              ),
            ),
          ),
        );
      }
    }

    // End-of-Unit Timed Boss Challenge / Unit Gate with Unit-Specific Ora Mood
    widgets.addAll([
      const SizedBox(height: 10),
      Center(
        child: TimedBossNode(
          titleFa: unit.timedChallengeTitleFa.isNotEmpty
              ? unit.timedChallengeTitleFa
              : 'چالش زمان‌دار یونیت ${toPersianDigits(unit.number)}',
          unlocked: bossUnlocked,
          completed: bossCompleted,
          bestSecondsLeft: bossState?.bestSecondsLeft ?? 0,
          mood: oraChoreo.bossMood,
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

  // --- Searchable Topic & Unit Quick-Jump Bottom Sheet (`پرش موضوعی`) ---
  void _showTopicQuickJumpSheet({
    required BuildContext context,
    required PolandController ctrl,
    required LanguageCourse course,
    required CourseSection activeSection,
    required UnifiedLevelPath unifiedPath,
    required Map<String, int> completionCounts,
  }) {
    final currentAnchoredUnitId = ctrl.focusedUnitIdFor(course.id, activeSection.level);
    final allUnits = unifiedPath.allUnits;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) {
        return _TopicQuickJumpSheet(
          course: course,
          activeSection: activeSection,
          unifiedPath: unifiedPath,
          completionCounts: completionCounts,
          currentAnchoredUnitId: currentAnchoredUnitId,
          normalizeSearchDigits: _normalizeSearchDigits,
          onSelectUnitIndex: (targetIndex) {
            Navigator.of(ctx).pop();
            unawaited(
              _jumpToUnitIndex(
                targetUnitIndex: targetIndex,
                units: allUnits,
                level: activeSection.level,
                ctrl: ctrl,
                saveAnchor: true,
              ),
            );
          },
        );
      },
    );
  }

  // --- Course Switcher Bottom Sheet (Manifest-Driven Lazy Loading across all 9 languages) ---
  void _showCourseSwitcherSheet(BuildContext context, PolandController ctrl) {
    final summaries = CurriculumRepository.courseSummaries;
    unawaited(AudioFeedbackManager.instance.refreshGlobalCacheStat());

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => _CourseSwitcherSheetBody(
        summaries: summaries,
        activeCourseId: ctrl.activeCourse.id,
        completionCounts: ctrl.completionCounts,
        onSelectCourse: (courseId) {
          Navigator.of(ctx).pop();
          unawaited(ctrl.switchCourse(courseId));
        },
      ),
    );
  }

  // --- Unit Guidebook Bottom Sheet (supports both Core Grammar & Dynamic CEFR Vocab Units) ---
  void _showGuidebookSheet(
    BuildContext context,
    LanguageCourse course,
    UnitItem unit, {
    UnifiedLevelPath? unifiedPath,
    PandaMood guideMood = PandaMood.peekingCurious,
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
                  AnimatedPolandPanda(
                    mood: guideMood,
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
                            color: context.cs.onSurfaceVariant,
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
                                icon: Icon(
                                  Icons.volume_up_rounded,
                                  color: context.cs.onSurface,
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
                                          color: context.cs.onSurfaceVariant,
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

  // --- Streak Popover Bottom Sheet (7-day Persian weekday circles + Widget & Flame actions) ---
  void _showStreakSheet(BuildContext context, PolandController ctrl) {
    final weekSlots = StreakTransitionCalculator.buildPersianWeekSlots(
      todayEpochDay: ctrl.todayEpochDay,
      activeEpochDays: ctrl.settings.streakActiveEpochDays,
      currentStreak: ctrl.profile.streakDays,
    );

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
                  for (final slot in weekSlots)
                    Column(
                      children: [
                        Text(
                          slot.labelFa,
                          style: context.tt.labelSmall?.copyWith(
                            fontWeight: FontWeight.w800,
                            color: slot.isToday
                                ? PolandColors.streakFlame
                                : context.cs.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Container(
                          width: 36,
                          height: 36,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: slot.isCompleted
                                ? PolandColors.streakFlame
                                : context.cs.surfaceContainerHighest,
                            border: slot.isToday && !slot.isCompleted
                                ? Border.all(
                                    color: PolandColors.streakFlame,
                                    width: 2,
                                  )
                                : null,
                          ),
                          alignment: Alignment.center,
                          child: slot.isCompleted
                              ? const Icon(
                                  Icons.check_rounded,
                                  color: Colors.white,
                                  size: 20,
                                )
                              : Text(
                                  '•',
                                  style: TextStyle(
                                    fontSize: 15,
                                    color: context.cs.onSurfaceVariant,
                                  ),
                                ),
                        ),
                      ],
                    ),
                ],
              ),
              const SizedBox(height: 18),
              SizedBox(
                width: double.infinity,
                child: TactileButton(
                  text: 'افزودن ویجت روزشمار به صفحه اصلی',
                  icon: Icons.widgets_rounded,
                  backgroundColor: PolandColors.duoSkyBlue,
                  shadowColor: PolandColors.duoSkyBlueShadow,
                  textColor: Colors.white,
                  onPressed: () {
                    Navigator.of(ctx).pop();
                    ctrl.openStreakWidgetPromo();
                  },
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () {
                        Navigator.of(ctx).pop();
                        ctrl.openStreakCelebrationPreview();
                      },
                      icon: const Icon(Icons.local_fire_department_rounded, size: 18),
                      label: const Text('انیمیشن شعله'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.of(ctx).pop(),
                      child: const Text('بستن'),
                    ),
                  ),
                ],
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
                    : 'سهمیه جان رایگان امروزت استفاده شده. فردا دوباره می‌تونی رایگان جان بگیری یا از فروشگاه الماس بگیری.',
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
}

class _TopicQuickJumpSheet extends StatefulWidget {
  const _TopicQuickJumpSheet({
    required this.course,
    required this.activeSection,
    required this.unifiedPath,
    required this.completionCounts,
    required this.currentAnchoredUnitId,
    required this.normalizeSearchDigits,
    required this.onSelectUnitIndex,
  });

  final LanguageCourse course;
  final CourseSection activeSection;
  final UnifiedLevelPath unifiedPath;
  final Map<String, int> completionCounts;
  final String? currentAnchoredUnitId;
  final String Function(String) normalizeSearchDigits;
  final ValueChanged<int> onSelectUnitIndex;

  @override
  State<_TopicQuickJumpSheet> createState() => _TopicQuickJumpSheetState();
}

class _TopicQuickJumpSheetState extends State<_TopicQuickJumpSheet> {
  final TextEditingController _searchCtrl = TextEditingController();
  bool _showAllUnitsMode = false;

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final rawQuery = _searchCtrl.text.trim();
    final normQuery = widget.normalizeSearchDigits(rawQuery).toLowerCase();
    final isNumericQuery = normQuery.isNotEmpty && RegExp(r'^\d+$').hasMatch(normQuery);

    final allUnits = widget.unifiedPath.allUnits;
    final vocabGroups =
        widget.unifiedPath.topicGroups.where((g) => !g.isCoreGrammar).toList();
    final groups = normQuery.isEmpty
        ? vocabGroups
        : vocabGroups.where((g) {
            if (g.titleFa.toLowerCase().contains(normQuery)) return true;
            final gUnits = allUnits.sublist(
              g.firstUnitIndex,
              (g.firstUnitIndex + g.unitCount).clamp(0, allUnits.length),
            );
            return gUnits.any((u) => u.number.toString().contains(normQuery));
          }).toList();

    final filteredUnitIndices = <int>[];
    for (var i = 0; i < allUnits.length; i++) {
      final u = allUnits[i];
      if (normQuery.isEmpty ||
          u.number.toString().contains(normQuery) ||
          u.titleFa.toLowerCase().contains(normQuery) ||
          u.topicFa.toLowerCase().contains(normQuery)) {
        filteredUnitIndices.add(i);
      }
    }

    final effectiveShowUnits = _showAllUnitsMode || isNumericQuery;

    final coreTotalLessons = widget.unifiedPath.coreUnits
        .fold<int>(0, (s, u) => s + u.lessons.length);
    final coreDoneLessons = widget.unifiedPath.coreUnits
        .expand((u) => u.lessons)
        .where((l) => (widget.completionCounts[l.id] ?? 0) >= 1)
        .length;

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: DraggableScrollableSheet(
        initialChildSize: 0.80,
        minChildSize: 0.52,
        maxChildSize: 0.94,
        expand: false,
        builder: (_, scrollCtrl) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 2, 20, 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'پرش موضوعی · سطح ${widget.activeSection.level.badge} (${widget.course.nameFa})',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: context.tt.titleLarge?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'به هر یونیت که بپری از همون‌جا شروع می‌شه؛ با تکمیل اولین درسش، یونیت‌های قبلی خودکار انجام‌شده (غیرطلایی) می‌شن.',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: context.tt.bodySmall?.copyWith(
                      color: context.cs.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _searchCtrl,
                    onChanged: (_) => setState(() {}),
                    decoration: InputDecoration(
                      hintText: 'شماره یونیت (مثلاً ۲۸) یا موضوع (سفر، غذا...)',
                      prefixIcon: const Icon(Icons.search_rounded),
                      suffixIcon: rawQuery.isEmpty
                          ? null
                          : IconButton(
                              onPressed: () {
                                _searchCtrl.clear();
                                setState(() {});
                              },
                              icon: const Icon(Icons.close_rounded, size: 18),
                            ),
                      filled: true,
                      fillColor: context.cs.surfaceContainerHighest
                          .withValues(alpha: 0.55),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 11,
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
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: Material(
                          color: !effectiveShowUnits
                              ? context.cs.primary
                              : context.cs.surface,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                            side: BorderSide(
                              color: !effectiveShowUnits
                                  ? context.cs.primary
                                  : context.polandColors.border,
                              width: 1.6,
                            ),
                          ),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(12),
                            onTap: () => setState(() {
                              if (isNumericQuery) _searchCtrl.clear();
                              _showAllUnitsMode = false;
                            }),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 9),
                              child: Center(
                                child: Text(
                                  'موضوعات (${toPersianDigits(vocabGroups.length)})',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: context.tt.labelLarge?.copyWith(
                                    fontWeight: FontWeight.w800,
                                    color: !effectiveShowUnits
                                        ? context.cs.onPrimary
                                        : context.cs.onSurface,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Material(
                          color: effectiveShowUnits
                              ? context.cs.primary
                              : context.cs.surface,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                            side: BorderSide(
                              color: effectiveShowUnits
                                  ? context.cs.primary
                                  : context.polandColors.border,
                              width: 1.6,
                            ),
                          ),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(12),
                            onTap: () => setState(() => _showAllUnitsMode = true),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 9),
                              child: Center(
                                child: Text(
                                  'همه یونیت‌ها (۱ تا ${toPersianDigits(allUnits.length)})',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: context.tt.labelLarge?.copyWith(
                                    fontWeight: FontWeight.w800,
                                    color: effectiveShowUnits
                                        ? context.cs.onPrimary
                                        : context.cs.onSurface,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            Expanded(
              child: effectiveShowUnits
                  ? ListView.builder(
                      controller: scrollCtrl,
                      padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
                      itemCount: filteredUnitIndices.length,
                      itemBuilder: (_, idx) {
                        final unitIdx = filteredUnitIndices[idx];
                        final unit = allUnits[unitIdx];
                        final isAnchored = unit.id == widget.currentAnchoredUnitId;
                        final totalLessons = unit.lessons.length;
                        final doneLessons = unit.lessons
                            .where((l) => (widget.completionCounts[l.id] ?? 0) >= 1)
                            .length;
                        final isGoldenUnit = totalLessons > 0 &&
                            unit.lessons.every(
                              (l) => (widget.completionCounts[l.id] ?? 0) >= 4,
                            );
                        final isDoneUnit = totalLessons > 0 && doneLessons >= totalLessons;

                        return Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: Material(
                            color: isAnchored
                                ? context.cs.surfaceContainerHighest
                                : context.cs.surface,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(15),
                              side: BorderSide(
                                color: isAnchored
                                    ? context.cs.primary
                                    : (isGoldenUnit
                                        ? PolandColors.duoGold
                                        : (isDoneUnit
                                            ? context.polandColors.onlineInk
                                            : context.polandColors.border)),
                                width: isAnchored ? 2.0 : 1.5,
                              ),
                            ),
                            child: InkWell(
                              borderRadius: BorderRadius.circular(15),
                              onTap: () => widget.onSelectUnitIndex(unitIdx),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 11,
                                ),
                                child: Row(
                                  children: [
                                    Container(
                                      width: 40,
                                      height: 40,
                                      decoration: BoxDecoration(
                                        color: isAnchored
                                            ? context.cs.primary
                                            : context.cs.surfaceContainerHighest,
                                        borderRadius: BorderRadius.circular(11),
                                        border: isAnchored
                                            ? null
                                            : Border.all(color: context.polandColors.border),
                                      ),
                                      alignment: Alignment.center,
                                      child: Text(
                                        toPersianDigits(unit.number),
                                        style: context.tt.titleSmall?.copyWith(
                                          fontWeight: FontWeight.w900,
                                          color: isAnchored
                                              ? context.cs.onPrimary
                                              : context.cs.onSurface,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            'یونیت ${toPersianDigits(unit.number)} · ${unit.titleFa}',
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: context.tt.titleSmall?.copyWith(
                                              fontWeight: FontWeight.w800,
                                            ),
                                          ),
                                          const SizedBox(height: 2),
                                          Text(
                                            '${unit.isDynamicVocab ? 'واژگان' : 'گرامر و مکالمه'} · ${toPersianDigits(doneLessons)} از ${toPersianDigits(totalLessons)} درس${isAnchored ? ' · نقطه شروع فعلی' : ''}',
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: context.tt.labelSmall?.copyWith(
                                              color: isAnchored
                                                  ? context.cs.onSurface
                                                  : context.cs.onSurfaceVariant,
                                              fontWeight: isAnchored
                                                  ? FontWeight.w700
                                                  : FontWeight.w500,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    Icon(
                                      isGoldenUnit
                                          ? Icons.workspace_premium_rounded
                                          : (isDoneUnit
                                              ? Icons.check_circle_rounded
                                              : Icons.chevron_left_rounded),
                                      color: isGoldenUnit
                                          ? PolandColors.duoGold
                                          : (isDoneUnit
                                              ? context.polandColors.onlineInk
                                              : (isAnchored
                                                  ? context.cs.onSurface
                                                  : context.cs.onSurfaceVariant)),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        );
                      },
                    )
                  : ListView.builder(
                      controller: scrollCtrl,
                      padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
                      itemCount: (normQuery.isEmpty ? 1 : 0) + groups.length,
                      itemBuilder: (_, idx) {
                        if (normQuery.isEmpty && idx == 0) {
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: Material(
                              color: context.cs.surfaceContainerHighest,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                                side: BorderSide(
                                  color: context.cs.primary,
                                  width: 1.8,
                                ),
                              ),
                              child: InkWell(
                                borderRadius: BorderRadius.circular(16),
                                onTap: () => widget.onSelectUnitIndex(0),
                                child: Padding(
                                  padding: const EdgeInsets.all(14),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Icon(
                                            Icons.school_rounded,
                                            color: context.cs.onSurface,
                                            size: 24,
                                          ),
                                          const SizedBox(width: 12),
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment: CrossAxisAlignment.start,
                                              children: [
                                                Text(
                                                  'یونیت‌های گرامر و مکالمه پایه',
                                                  maxLines: 1,
                                                  overflow: TextOverflow.ellipsis,
                                                  style: context.tt.titleSmall?.copyWith(
                                                    fontWeight: FontWeight.w800,
                                                  ),
                                                ),
                                                const SizedBox(height: 2),
                                                Text(
                                                  '${toPersianDigits(widget.unifiedPath.coreUnits.length)} یونیت · ${toPersianDigits(coreDoneLessons)} از ${toPersianDigits(coreTotalLessons)} درس تکمیل‌شده',
                                                  maxLines: 1,
                                                  overflow: TextOverflow.ellipsis,
                                                  style: context.tt.bodySmall,
                                                ),
                                              ],
                                            ),
                                          ),
                                          Icon(
                                            Icons.chevron_left_rounded,
                                            color: context.cs.onSurface,
                                          ),
                                        ],
                                      ),
                                      if (widget.unifiedPath.coreUnits.length > 1) ...[
                                        const SizedBox(height: 10),
                                        Wrap(
                                          spacing: 6,
                                          runSpacing: 6,
                                          children: [
                                            for (var ui = 0;
                                                ui < widget.unifiedPath.coreUnits.length;
                                                ui++)
                                              InkWell(
                                                borderRadius: BorderRadius.circular(9),
                                                onTap: () => widget.onSelectUnitIndex(ui),
                                                child: Container(
                                                  padding: const EdgeInsets.symmetric(
                                                    horizontal: 9,
                                                    vertical: 5,
                                                  ),
                                                  decoration: BoxDecoration(
                                                    color: widget.unifiedPath.coreUnits[ui].id ==
                                                            widget.currentAnchoredUnitId
                                                        ? context.cs.primary
                                                        : context.cs.surface,
                                                    borderRadius: BorderRadius.circular(9),
                                                    border: Border.all(
                                                      color: context.polandColors.border,
                                                    ),
                                                  ),
                                                  child: Text(
                                                    'یونیت ${toPersianDigits(widget.unifiedPath.coreUnits[ui].number)}',
                                                    style: context.tt.labelSmall?.copyWith(
                                                      fontWeight: FontWeight.w800,
                                                      color: widget.unifiedPath.coreUnits[ui].id ==
                                                              widget.currentAnchoredUnitId
                                                          ? context.cs.onPrimary
                                                          : context.cs.onSurface,
                                                    ),
                                                  ),
                                                ),
                                              ),
                                          ],
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          );
                        }

                        final group = groups[normQuery.isEmpty ? idx - 1 : idx];
                        final groupUnits = allUnits.sublist(
                          group.firstUnitIndex,
                          (group.firstUnitIndex + group.unitCount)
                              .clamp(0, allUnits.length),
                        );
                        final totalLessons =
                            groupUnits.fold<int>(0, (s, u) => s + u.lessons.length);
                        final doneLessons = groupUnits
                            .expand((u) => u.lessons)
                            .where((l) => (widget.completionCounts[l.id] ?? 0) >= 1)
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
                                    ? context.polandColors.onlineInk
                                    : context.polandColors.border,
                                width: 1.6,
                              ),
                            ),
                            child: InkWell(
                              borderRadius: BorderRadius.circular(16),
                              onTap: () => widget.onSelectUnitIndex(group.firstUnitIndex),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 12,
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Container(
                                          width: 38,
                                          height: 38,
                                          decoration: BoxDecoration(
                                            color: context.cs.surfaceContainerHighest,
                                            borderRadius: BorderRadius.circular(11),
                                            border: Border.all(
                                              color: context.polandColors.border,
                                            ),
                                          ),
                                          alignment: Alignment.center,
                                          child: Text(
                                            toPersianDigits(firstUnitNum),
                                            style: context.tt.labelLarge?.copyWith(
                                              fontWeight: FontWeight.w800,
                                              color: context.cs.onSurface,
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
                                          color: doneLessons >= totalLessons &&
                                                  totalLessons > 0
                                              ? context.polandColors.onlineInk
                                              : context.cs.onSurfaceVariant,
                                        ),
                                      ],
                                    ),
                                    if (groupUnits.length > 1) ...[
                                      const SizedBox(height: 8),
                                      Wrap(
                                        spacing: 6,
                                        runSpacing: 6,
                                        children: [
                                          for (var j = 0; j < groupUnits.length; j++)
                                            InkWell(
                                              borderRadius: BorderRadius.circular(9),
                                              onTap: () => widget.onSelectUnitIndex(
                                                group.firstUnitIndex + j,
                                              ),
                                              child: Container(
                                                padding: const EdgeInsets.symmetric(
                                                  horizontal: 9,
                                                  vertical: 4,
                                                ),
                                                decoration: BoxDecoration(
                                                  color: groupUnits[j].id ==
                                                          widget.currentAnchoredUnitId
                                                      ? context.cs.primary
                                                      : context.cs.surfaceContainerHighest,
                                                  borderRadius: BorderRadius.circular(9),
                                                  border: Border.all(
                                                    color: groupUnits[j].id ==
                                                            widget.currentAnchoredUnitId
                                                        ? context.cs.primary
                                                        : context.polandColors.border,
                                                  ),
                                                ),
                                                child: Text(
                                                  'یونیت ${toPersianDigits(groupUnits[j].number)}',
                                                  style: context.tt.labelSmall?.copyWith(
                                                    fontWeight: FontWeight.w800,
                                                    color: groupUnits[j].id ==
                                                            widget.currentAnchoredUnitId
                                                        ? context.cs.onPrimary
                                                        : context.cs.onSurface,
                                                  ),
                                                ),
                                              ),
                                            ),
                                        ],
                                      ),
                                    ],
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
      ),
    );
  }
}

class _CourseSwitcherSheetBody extends StatefulWidget {
  final List<CourseSummary> summaries;
  final String activeCourseId;
  final Map<String, int> completionCounts;
  final ValueChanged<String> onSelectCourse;

  const _CourseSwitcherSheetBody({
    required this.summaries,
    required this.activeCourseId,
    required this.completionCounts,
    required this.onSelectCourse,
  });

  @override
  State<_CourseSwitcherSheetBody> createState() => _CourseSwitcherSheetBodyState();
}

class _CourseSwitcherSheetBodyState extends State<_CourseSwitcherSheetBody> {
  String? _pendingCourseId;
  Timer? _commitTimer;

  @override
  void dispose() {
    _commitTimer?.cancel();
    super.dispose();
  }

  void _handleTap(String courseId) {
    if (_pendingCourseId != null) return;
    if (courseId == widget.activeCourseId) {
      widget.onSelectCourse(courseId);
      return;
    }
    setState(() => _pendingCourseId = courseId);
    _commitTimer = Timer(const Duration(milliseconds: 380), () {
      if (!mounted) return;
      widget.onSelectCourse(courseId);
    });
  }

  @override
  Widget build(BuildContext context) {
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
              'دوره‌های زبان من (${toPersianDigits(widget.summaries.length)} زبان)',
              style: context.tt.headlineSmall?.copyWith(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 4),
            Text(
              'هر زبان فقط وقتی انتخابش کنی بارگذاری می‌شه و صدای درس‌های بعدی خودکار ذخیره می‌شه.',
              style: context.tt.bodySmall,
            ),
            const SizedBox(height: 14),
            for (final s in widget.summaries) ...[
              Builder(builder: (_) {
                final isPending = _pendingCourseId == s.id;
                final selected = isPending ||
                    (_pendingCourseId == null && s.id == widget.activeCourseId);
                final narrator =
                    AudioFeedbackManager.narratorForLanguage(s.ttsLanguageTag);
                final doneCount = widget.completionCounts.entries
                    .where((e) =>
                        e.value >= 1 &&
                        (e.key.startsWith('${s.id}_') ||
                            e.key.startsWith('dv_${s.id}_')))
                    .length;
                final langStat = globalStat.byLang[s.id];

                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 5),
                  child: HalftoneDotRippleOverlay(
                    triggerKey: selected,
                    origin: Alignment.centerRight,
                    borderRadius: BorderRadius.circular(16),
                    palette: HalftoneWavePalette.forCourse(s.id),
                    duration: const Duration(milliseconds: 760),
                    child: Material(
                      color: selected
                          ? context.cs.surfaceContainerHighest
                          : context.cs.surface,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                        side: BorderSide(
                          color: selected
                              ? context.cs.primary
                              : context.polandColors.border,
                          width: 2,
                        ),
                      ),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(16),
                        onTap: () => _handleTap(s.id),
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
                                      'گوینده: ${narrator.displayNameFa}${langStat != null && langStat.clips > 0 ? ' · ${toPersianDigits(langStat.clips)} فایل صوتی آماده' : ' · دانلود کامل هر سطح'}',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: context.tt.labelSmall?.copyWith(
                                        color: context.polandColors.onlineInk,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              if (selected)
                                Text(
                                  isPending ? 'فعال شد ✓' : 'فعال ✓',
                                  style: context.tt.labelLarge?.copyWith(
                                    fontWeight: FontWeight.w800,
                                    color: isPending
                                        ? context.polandColors.onlineInk
                                        : context.cs.onSurface,
                                  ),
                                ),
                            ],
                          ),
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
  }
}

