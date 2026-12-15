import 'dart:math';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../data/curriculum/answer_grader.dart';
import '../../data/curriculum/curriculum_repository.dart';
import '../../data/curriculum/distractor_quality_filter.dart';
import '../../data/curriculum/exponential_review_engine.dart';
import '../../data/local/poland_entities.dart';
import '../../data/models/models.dart';
import '../../system/audio_feedback_manager.dart';
import '../../viewmodel/poland_controller.dart';
import '../theme/poland_colors.dart';
import '../theme/poland_theme.dart';
import 'animated_poland_panda.dart';
import 'halftone_dot_ripple.dart';
import 'poland_loading_views.dart';
import 'review_cards_sheet.dart';
import 'tactile_components.dart';

/// Compact per-language spaced-repetition review cards shown at the top of the Learn Path.
///
/// Whenever the user finishes at least one lesson (or enrolls words) in a language,
/// a card appears for that language (e.g., "انگلیسی"). Tapping it opens the 2-tab
/// Language Review Hub (`صفحه کلی — مرور امروز` & `واژگان خوانده‌شده`).
class LanguageReviewCardsStrip extends StatelessWidget {
  final List<LanguageReviewSummary> summaries;
  final int todayEpochDay;
  final ValueChanged<String> onOpenLanguageHub;

  const LanguageReviewCardsStrip({
    super.key,
    required this.summaries,
    required this.todayEpochDay,
    required this.onOpenLanguageHub,
  });

  @override
  Widget build(BuildContext context) {
    if (summaries.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.schedule_rounded,
                size: 18,
                color: context.cs.onSurface,
              ),
              const SizedBox(width: 6),
              Text(
                'کارت‌های مرور هوشمند (۱ تا ۲۵۶ روزه)',
                style: context.tt.titleSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: context.cs.onSurface,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          for (var i = 0; i < summaries.length; i++) ...[
            if (i > 0) const SizedBox(height: 8),
            _LanguageReviewCard(
              summary: summaries[i],
              todayEpochDay: todayEpochDay,
              onTap: () => onOpenLanguageHub(summaries[i].courseId),
            ),
          ],
        ],
      ),
    );
  }
}

class _LanguageReviewCard extends StatelessWidget {
  final LanguageReviewSummary summary;
  final int todayEpochDay;
  final int mistakesCount;
  final VoidCallback onTap;

  const _LanguageReviewCard({
    required this.summary,
    required this.todayEpochDay,
    this.mistakesCount = 0,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final course = CurriculumRepository.getCourse(summary.courseId);
    final hasDueToday = summary.dueWordsToday > 0;

    String statusLine;
    if (hasDueToday) {
      statusLine = '${summary.dueWordsToday} واژه آماده مرور امروز';
    } else if (summary.nextDueEpochDay != null) {
      final diff = summary.nextDueEpochDay! - todayEpochDay;
      statusLine = diff <= 1
          ? 'مرور امروز کامل شد · مرور بعدی فردا'
          : 'مرور امروز کامل شد · مرور بعدی $diff روز دیگر';
    } else {
      statusLine = 'همه واژه‌ها طلایی شده‌اند';
    }

    return Semantics(
      button: true,
      label: 'مرور زبان ${course.nameFa}، $statusLine',
      child: HalftoneDotRippleOverlay(
        triggerKey: hasDueToday,
        origin: Alignment.centerLeft,
        borderRadius: BorderRadius.circular(18),
        palette: HalftoneWavePalette.emeraldConfirm,
        child: Material(
          color: context.cs.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
            side: BorderSide(
              color: hasDueToday ? context.cs.primary : context.polandColors.border,
              width: hasDueToday ? 1.8 : 1.2,
            ),
          ),
          child: InkWell(
            borderRadius: BorderRadius.circular(18),
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              child: Row(
                children: [
                  Text(course.flagEmoji, style: const TextStyle(fontSize: 30)),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          course.nameFa,
                          style: context.tt.titleMedium?.copyWith(
                            fontWeight: FontWeight.w800,
                            color: context.cs.onSurface,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          statusLine,
                          style: context.tt.bodySmall?.copyWith(
                            fontWeight: FontWeight.w700,
                            color: hasDueToday
                                ? context.cs.onSurface
                                : context.cs.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          '${summary.totalLearnedWords} واژه خوانده‌شده · ${summary.goldenWords} طلایی${mistakesCount > 0 ? ' · $mistakesCount اشتباه اخیر' : ''}',
                          style: context.tt.labelSmall?.copyWith(
                            color: context.cs.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    constraints: const BoxConstraints(minHeight: 36, minWidth: 68),
                    alignment: Alignment.center,
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: hasDueToday
                          ? context.cs.primary
                          : context.cs.surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(12),
                      border: hasDueToday
                          ? null
                          : Border.all(color: context.polandColors.border),
                    ),
                    child: Text(
                      hasDueToday ? 'مرور امروز' : 'مشاهده',
                      style: context.tt.labelMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: hasDueToday
                            ? context.cs.onPrimary
                            : context.cs.onSurface,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Dedicated screen opened from the Profile tab (`مرور زبان‌ها`) listing each
/// language's review status. Tapping any language opens its full [LanguageReviewHubScreen].
class ReviewLanguagesScreen extends StatelessWidget {
  const ReviewLanguagesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final ctrl = context.watch<PolandController>();
    final today = ctrl.todayEpochDay;
    final summaries = ctrl.languageReviewSummaries;
    final summaryByCourseId = <String, LanguageReviewSummary>{
      for (final s in summaries) s.courseId: s,
    };

    // Collect every language that has review words, recent mistakes, or is the active course.
    final orderedCourseIds = <String>[
      for (final s in summaries) s.courseId,
    ];
    for (final m in ctrl.mistakes) {
      if (!orderedCourseIds.contains(m.courseId)) {
        orderedCourseIds.add(m.courseId);
      }
    }
    final activeId = ctrl.profile.activeCourseId;
    if (!orderedCourseIds.contains(activeId)) {
      orderedCourseIds.add(activeId);
    }

    final totalDueToday = summaries.fold<int>(0, (sum, s) => sum + s.dueWordsToday);
    final totalWords = summaries.fold<int>(0, (sum, s) => sum + s.totalLearnedWords);
    final totalGolden = summaries.fold<int>(0, (sum, s) => sum + s.goldenWords);

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        appBar: AppBar(
          title: Text(
            'مرور زبان‌ها',
            style: context.tt.titleLarge?.copyWith(fontWeight: FontWeight.w800),
          ),
        ),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 36),
          children: [
            // Summary header
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: context.cs.surface,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: totalDueToday > 0
                      ? context.cs.primary
                      : context.polandColors.border,
                  width: totalDueToday > 0 ? 1.8 : 1.2,
                ),
              ),
              child: Row(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: context.cs.surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: context.polandColors.border),
                    ),
                    child: Icon(
                      Icons.schedule_rounded,
                      color: context.cs.onSurface,
                      size: 24,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          totalDueToday > 0
                              ? '${toPersianDigits(totalDueToday)} واژه آماده مرور امروز'
                              : (totalWords > 0
                                  ? 'همه مرورهای امروز کامل شده‌اند'
                                  : 'مرور هوشمند هر زبان'),
                          style: context.tt.titleMedium?.copyWith(
                            fontWeight: FontWeight.w800,
                            color: context.cs.onSurface,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          totalWords > 0
                              ? '${toPersianDigits(totalWords)} واژه در مرور · ${toPersianDigits(totalGolden)} طلایی · برای دیدن جزئیات، زبان مورد نظر را انتخاب کن'
                              : 'هر زبانی را که انتخاب کنی، واژگان مرور، برنامه روزانه و اشتباهاتش را می‌بینی.',
                          style: context.tt.bodySmall?.copyWith(
                            color: context.cs.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 18),
            Text(
              'انتخاب زبان برای مرور',
              style: context.tt.titleMedium?.copyWith(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 10),

            for (var i = 0; i < orderedCourseIds.length; i++) ...[
              if (i > 0) const SizedBox(height: 10),
              Builder(
                builder: (context) {
                  final courseId = orderedCourseIds[i];
                  final summary = summaryByCourseId[courseId];
                  final mistakesCount = ctrl.mistakesForCourse(courseId).length;
                  if (summary != null) {
                    return _LanguageReviewCard(
                      summary: summary,
                      todayEpochDay: today,
                      mistakesCount: mistakesCount,
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => LanguageReviewHubScreen(courseId: courseId),
                          ),
                        );
                      },
                    );
                  }
                  final course = CurriculumRepository.getCourse(courseId);
                  return Material(
                    color: context.cs.surface,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(18),
                      side: BorderSide(color: context.polandColors.border, width: 2),
                    ),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(18),
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => LanguageReviewHubScreen(courseId: courseId),
                          ),
                        );
                      },
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                        child: Row(
                          children: [
                            Text(course.flagEmoji, style: const TextStyle(fontSize: 30)),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    course.nameFa,
                                    style: context.tt.titleMedium?.copyWith(
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    mistakesCount > 0
                                        ? '${toPersianDigits(mistakesCount)} اشتباه اخیر آماده مرور'
                                        : 'هنوز واژه‌ای به مرور این زبان اضافه نشده',
                                    style: context.tt.bodySmall?.copyWith(
                                      color: mistakesCount > 0
                                          ? context.polandColors.busyInk
                                          : context.cs.onSurfaceVariant,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            Container(
                              constraints: const BoxConstraints(minHeight: 36, minWidth: 68),
                              alignment: Alignment.center,
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                              decoration: BoxDecoration(
                                color: context.cs.surfaceContainerHighest,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: context.polandColors.border),
                              ),
                              child: Text(
                                'مشاهده',
                                style: context.tt.labelMedium?.copyWith(
                                  fontWeight: FontWeight.w800,
                                  color: context.cs.onSurface,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Dedicated 2-Tab Language Review Hub:
/// - Tab 1 ("صفحه کلی"): Today's due lessons & single CTA ("شروع تمرین امروز")
/// - Tab 2 ("واژگان"): Full searchable dictionary of every word studied so far
class LanguageReviewHubScreen extends StatefulWidget {
  final String courseId;
  final int initialTab;

  const LanguageReviewHubScreen({
    super.key,
    required this.courseId,
    this.initialTab = 0,
  });

  @override
  State<LanguageReviewHubScreen> createState() => _LanguageReviewHubScreenState();
}

enum _LearnedWordFilter { all, active, golden }

class _LanguageReviewHubScreenState extends State<LanguageReviewHubScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  final TextEditingController _searchCtrl = TextEditingController();
  String _query = '';
  _LearnedWordFilter _filter = _LearnedWordFilter.all;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(
      length: 2,
      vsync: this,
      initialIndex: widget.initialTab.clamp(0, 1),
    );
  }

  @override
  void dispose() {
    _tabController.dispose();
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ctrl = context.watch<PolandController>();
    final course = CurriculumRepository.getCourse(widget.courseId);
    final today = ctrl.todayEpochDay;
    final allWords = ctrl.reviewSchedulesForCourse(widget.courseId);
    final dueWords = ExponentialReviewEngine.getDueWords(
      allWords,
      courseId: widget.courseId,
      todayEpochDay: today,
    );
    final dueBatches = ExponentialReviewEngine.groupDueWordsByLesson(dueWords);
    final goldenCount = allWords.where((w) => w.isGolden).length;
    final activeCount = allWords.length - goldenCount;

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        appBar: AppBar(
          title: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(course.flagEmoji, style: const TextStyle(fontSize: 22)),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  'مرور هوشمند ${course.nameFa}',
                  overflow: TextOverflow.ellipsis,
                  style: context.tt.titleLarge?.copyWith(fontWeight: FontWeight.w800),
                ),
              ),
            ],
          ),
          bottom: TabBar(
            controller: _tabController,
            indicatorColor: context.cs.primary,
            indicatorWeight: 2.6,
            dividerColor: context.polandColors.border,
            labelColor: context.cs.onSurface,
            unselectedLabelColor: context.cs.onSurfaceVariant,
            labelStyle: context.tt.titleSmall?.copyWith(fontWeight: FontWeight.w800),
            tabs: [
              Tab(text: 'صفحه کلی (${dueWords.length} امروز)'),
              Tab(text: 'واژگان (${allWords.length})'),
            ],
          ),
        ),
        body: TabBarView(
          controller: _tabController,
          children: [
            _buildOverviewTab(
              context: context,
              ctrl: ctrl,
              course: course,
              today: today,
              allWords: allWords,
              dueWords: dueWords,
              dueBatches: dueBatches,
              activeCount: activeCount,
              goldenCount: goldenCount,
            ),
            _buildLearnedVocabTab(
              context: context,
              course: course,
              today: today,
              allWords: allWords,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildOverviewTab({
    required BuildContext context,
    required PolandController ctrl,
    required LanguageCourse course,
    required int today,
    required List<ReviewWordScheduleEntity> allWords,
    required List<ReviewWordScheduleEntity> dueWords,
    required List<DueLessonBatch> dueBatches,
    required int activeCount,
    required int goldenCount,
  }) {
    final upcomingDays = allWords
        .where((w) => !w.isGolden && w.dueDateEpochDay > today)
        .map((w) => w.dueDateEpochDay)
        .toList()
      ..sort();
    final nextDueDay = upcomingDays.isEmpty ? null : upcomingDays.first;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 36),
      children: [
        // 1. Primary Today Action Card (Single clear CTA — never click words one by one!)
        HalftoneDotRippleOverlay(
          triggerKey: dueWords.isEmpty,
          origin: Alignment.bottomCenter,
          borderRadius: BorderRadius.circular(20),
          palette: HalftoneWavePalette.emeraldConfirm,
          child: Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: context.cs.surface,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: dueWords.isNotEmpty
                    ? context.cs.primary
                    : context.polandColors.border,
                width: dueWords.isNotEmpty ? 1.8 : 1.2,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    AnimatedPolandPanda(
                      mood: dueWords.isNotEmpty
                          ? PandaMood.happyJump
                          : PandaMood.eatingBamboo,
                      size: 64,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            dueWords.isNotEmpty
                                ? 'تمرین امروز آماده است!'
                                : 'مرور امروز کامل شد!',
                            style: context.tt.titleLarge?.copyWith(
                              fontWeight: FontWeight.w800,
                              color: context.cs.onSurface,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            dueWords.isNotEmpty
                                ? '${dueWords.length} واژه از ${dueBatches.length} درس برای تثبیت حافظه امروز صف شده‌اند.'
                                : (nextDueDay != null
                                    ? 'تمرین بعدی ${(nextDueDay - today) == 1 ? 'فردا' : '${nextDueDay - today} روز دیگر'} به‌صورت خودکار اینجا ظاهر می‌شود.'
                                    : (allWords.isEmpty
                                        ? 'با تکمیل اولین درس، واژه‌ها به‌طور خودکار وارد برنامه ۲ روز بعد می‌شوند.'
                                        : 'همه واژه‌های خوانده‌شده طلایی شده‌اند و دیگر تکرار نمی‌شوند')),
                            style: context.tt.bodySmall?.copyWith(
                              color: context.cs.onSurfaceVariant,
                              height: 1.45,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Text(
                  'کل واژگان: ${allWords.length} · در حال تثبیت: $activeCount · طلایی‌شده: $goldenCount',
                  style: context.tt.labelMedium?.copyWith(
                    color: context.cs.onSurfaceVariant,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                if (dueWords.isNotEmpty) ...[
                  const SizedBox(height: 14),
                  TactileButton(
                    text: 'شروع تمرین امروز (${dueWords.length} واژه)',
                    height: 52,
                    backgroundColor: context.cs.primary,
                    shadowColor: context.isDark
                        ? const Color(0xFFD4D4D8)
                        : const Color(0xFF09090B),
                    textColor: context.cs.onPrimary,
                    onPressed: () {
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => TodayReviewSessionScreen(
                            course: course,
                            dueWords: dueWords,
                            distractorPool: allWords,
                            todayEpochDay: today,
                          ),
                        ),
                      );
                    },
                  ),
                ],
              ],
            ),
          ),
        ),

        const SizedBox(height: 18),

        // 2. Today's Due Lessons List (Read-only overview of what's inside today's unified session)
        if (dueBatches.isNotEmpty) ...[
          Text(
            'درس‌های آماده تمرین امروز',
            style: context.tt.titleMedium?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 4),
          Text(
            'با زدن دکمه «شروع تمرین امروز» همه این درس‌ها پشت سر هم و خودکار تمرین می‌شوند.',
            style: context.tt.bodySmall?.copyWith(color: context.cs.onSurfaceVariant),
          ),
          const SizedBox(height: 10),
          for (final batch in dueBatches) ...[
            Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: context.cs.surface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: context.polandColors.border, width: 1.5),
              ),
              child: Row(
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: context.cs.surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: context.polandColors.border),
                    ),
                    child: Text(
                      '${batch.minIntervalDays}ر',
                      style: context.tt.titleSmall?.copyWith(
                        fontWeight: FontWeight.w900,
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
                          batch.titleFa,
                          style: context.tt.titleSmall?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${batch.words.length} واژه · دوره ${batch.minIntervalDays} روزه · بعدی: ${batch.minIntervalDays >= 256 ? 'طلایی' : '${ExponentialReviewEngine.nextInterval(batch.minIntervalDays)} روزه'}',
                          style: context.tt.bodySmall?.copyWith(
                            color: context.cs.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 12),
        ],

        // 3. Visual Exponential Ladder (1 -> 2 -> 4 -> 8 -> 16 -> 32 -> 64 -> 128 -> 256 -> ★ طلایی)
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: context.cs.surface,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: context.polandColors.border, width: 1.5),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'نردبان حافظه بلندمدت (۱ تا ۲۵۶ روز تا طلایی)',
                style: context.tt.titleSmall?.copyWith(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 4),
              Text(
                'هر پاسخ درست، فاصله مرور کلمه رو دو برابر می‌کنه تا بعد از ۲۵۶ روز طلایی و دائمی بشه. اگه اشتباه جواب بدی، آخر همین تمرین دوباره پرسیده می‌شه و فاصله مرورش نصف می‌شه.',
                style: context.tt.bodySmall?.copyWith(
                  color: context.cs.onSurfaceVariant,
                  height: 1.45,
                ),
              ),
              const SizedBox(height: 12),
              _buildLadderGrid(context, allWords),
            ],
          ),
        ),
        if (ctrl.mistakesForCourse(course.id).isNotEmpty) ...[
          const SizedBox(height: 16),
          Material(
            color: context.cs.surface,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
              side: BorderSide(
                color: context.polandColors.busyInk.withValues(alpha: 0.45),
                width: 1.5,
              ),
            ),
            child: InkWell(
              borderRadius: BorderRadius.circular(18),
              onTap: () => _showCourseMistakesSheet(context, ctrl, course),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                child: Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: context.polandColors.busyTint,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        Icons.auto_fix_high_rounded,
                        color: context.polandColors.busyInk,
                        size: 21,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'مرور اشتباهات اخیر (${course.nameFa})',
                            style: context.tt.titleSmall?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${toPersianDigits(ctrl.mistakesForCourse(course.id).length)} اشتباه ثبت‌شده برای تمرین مجدد',
                            style: context.tt.bodySmall?.copyWith(
                              color: context.cs.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: context.cs.primary,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        'مرور',
                        style: context.tt.labelMedium?.copyWith(
                          color: context.cs.onPrimary,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }

  void _showCourseMistakesSheet(
    BuildContext context,
    PolandController ctrl,
    LanguageCourse course,
  ) {
    final cards = ctrl
        .mistakesForCourse(course.id)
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
            titleFa: 'مرور اشتباهات (${course.nameFa})',
            course: course,
            cards: cards,
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
            child: SizedBox(
              width: double.infinity,
              child: TactileButton(
                text: 'شروع تمرین اشتباهات 🧠',
                backgroundColor: context.cs.primary,
                shadowColor: context.isDark
                    ? const Color(0xFFD4D4D8)
                    : const Color(0xFF09090B),
                textColor: context.cs.onPrimary,
                onPressed: () {
                  Navigator.of(ctx).pop();
                  ctrl.startMistakesReview(courseId: course.id);
                },
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLadderGrid(BuildContext context, List<ReviewWordScheduleEntity> allWords) {
    final countsByInterval = <int, int>{};
    var goldenCount = 0;
    for (final w in allWords) {
      if (w.isGolden) {
        goldenCount++;
      } else {
        countsByInterval[w.intervalDays] = (countsByInterval[w.intervalDays] ?? 0) + 1;
      }
    }

    final rungs = <(String label, int count, bool isGolden)>[
      for (final d in ExponentialReviewEngine.intervalLadder)
        ('$d روز', countsByInterval[d] ?? 0, false),
      ('طلایی', goldenCount, true),
    ];

    final extra = context.polandColors;
    return GridView.count(
      crossAxisCount: 5,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 8,
      crossAxisSpacing: 8,
      childAspectRatio: 0.82,
      children: [
        for (final rung in rungs)
          Container(
            padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
            decoration: BoxDecoration(
              color: rung.$3
                  ? extra.idleTint
                  : (rung.$2 > 0
                      ? context.cs.surfaceContainerHighest
                      : context.cs.surfaceContainerHighest.withValues(alpha: 0.45)),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: rung.$3
                    ? extra.idleInk.withValues(alpha: 0.55)
                    : (rung.$2 > 0
                        ? context.cs.primary.withValues(alpha: 0.55)
                        : extra.border),
              ),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (rung.$3)
                  Icon(
                    Icons.star_rounded,
                    size: 13,
                    color: extra.idleInk,
                  ),
                Text(
                  rung.$1,
                  maxLines: 1,
                  style: context.tt.labelSmall?.copyWith(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w800,
                    color: rung.$3 ? extra.idleInk : context.cs.onSurface,
                  ),
                ),
                const SizedBox(height: 1),
                Text(
                  '${rung.$2}',
                  style: context.tt.titleSmall?.copyWith(
                    fontWeight: FontWeight.w900,
                    color: rung.$2 > 0
                        ? (rung.$3 ? extra.idleInk : context.cs.onSurface)
                        : context.cs.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _buildLearnedVocabTab({
    required BuildContext context,
    required LanguageCourse course,
    required int today,
    required List<ReviewWordScheduleEntity> allWords,
  }) {
    final q = _query.trim().toLowerCase();
    final filtered = allWords.where((w) {
      if (_filter == _LearnedWordFilter.active && w.isGolden) return false;
      if (_filter == _LearnedWordFilter.golden && !w.isGolden) return false;
      if (q.isEmpty) return true;
      return w.targetText.toLowerCase().contains(q) ||
          w.meaningFa.toLowerCase().contains(q) ||
          w.pronunciationFa.toLowerCase().contains(q);
    }).toList();

    final isRtlTarget = course.id == 'ar';

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: Column(
            children: [
              TextField(
                controller: _searchCtrl,
                onChanged: (val) => setState(() => _query = val),
                decoration: InputDecoration(
                  hintText: 'جستجو در واژگان خوانده‌شده (${course.nameFa} یا فارسی)...',
                  prefixIcon: const Icon(Icons.search_rounded),
                  suffixIcon: _query.isNotEmpty
                      ? IconButton(
                          tooltip: 'پاک کردن جستجو',
                          onPressed: () {
                            _searchCtrl.clear();
                            setState(() => _query = '');
                          },
                          icon: const Icon(Icons.close_rounded),
                        )
                      : null,
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  _FilterSegment(
                    label: 'همه (${allWords.length})',
                    selected: _filter == _LearnedWordFilter.all,
                    onTap: () => setState(() => _filter = _LearnedWordFilter.all),
                  ),
                  const SizedBox(width: 8),
                  _FilterSegment(
                    label: 'در حال تثبیت',
                    selected: _filter == _LearnedWordFilter.active,
                    onTap: () => setState(() => _filter = _LearnedWordFilter.active),
                  ),
                  const SizedBox(width: 8),
                  _FilterSegment(
                    label: 'طلایی',
                    selected: _filter == _LearnedWordFilter.golden,
                    onTap: () => setState(() => _filter = _LearnedWordFilter.golden),
                  ),
                ],
              ),
            ],
          ),
        ),
        Expanded(
          child: filtered.isEmpty
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(
                      allWords.isEmpty
                          ? 'هنوز کلمه‌ای تو این زبان یاد نگرفتی.'
                          : 'کلمه‌ای با این فیلتر پیدا نشد.',
                      style: context.tt.bodyMedium?.copyWith(
                        color: context.cs.onSurfaceVariant,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
                  itemCount: filtered.length,
                  itemBuilder: (context, index) {
                    final item = filtered[index];
                    return Container(
                      margin: const EdgeInsets.only(bottom: 10),
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: context.cs.surface,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: item.isGolden
                              ? PolandColors.duoGold.withValues(alpha: 0.75)
                              : context.polandColors.border,
                          width: 1.5,
                        ),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Directionality(
                                  textDirection:
                                      isRtlTarget ? TextDirection.rtl : TextDirection.ltr,
                                  child: Text(
                                    item.targetText,
                                    style: TextStyle(
                                      fontFamily: isRtlTarget
                                          ? PolandTheme.persianFontFamily
                                          : PolandTheme.latinFontFamily,
                                      fontSize: 17,
                                      fontWeight: FontWeight.w800,
                                      color: context.cs.onSurface,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  item.meaningFa,
                                  style: context.tt.bodyMedium?.copyWith(
                                    fontWeight: FontWeight.w700,
                                    color: context.cs.onSurface,
                                  ),
                                ),
                                if (item.pronunciationFa.isNotEmpty) ...[
                                  const SizedBox(height: 2),
                                  Text(
                                    'تلفظ: ${item.pronunciationFa}',
                                    style: context.tt.labelSmall?.copyWith(
                                      color: context.cs.onSurfaceVariant,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                                const SizedBox(height: 4),
                                Text(
                                  '${ExponentialReviewEngine.stageLabelFa(item)} · ${ExponentialReviewEngine.dueCountdownFa(item, today)}',
                                  style: context.tt.labelSmall?.copyWith(
                                    color: item.isGolden
                                        ? context.polandColors.idleInk
                                        : context.cs.onSurfaceVariant,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              _AudioIconButton(
                                tooltip: 'پخش عادی ${item.targetText}',
                                icon: Icons.volume_up_rounded,
                                onTap: () => AudioFeedbackManager.instance.speak(
                                  item.targetText,
                                  languageTag: course.ttsLanguageTag,
                                  slow: false,
                                ),
                              ),
                              const SizedBox(height: 6),
                              _AudioIconButton(
                                tooltip: 'پخش آهسته ${item.targetText}',
                                icon: Icons.slow_motion_video_rounded,
                                onTap: () => AudioFeedbackManager.instance.speak(
                                  item.targetText,
                                  languageTag: course.ttsLanguageTag,
                                  slow: true,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }
}

class _FilterSegment extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _FilterSegment({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Material(
        color: selected ? context.cs.primary : context.cs.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(
            color: selected ? context.cs.primary : context.polandColors.border,
            width: 1.2,
          ),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onTap,
          child: Container(
            constraints: const BoxConstraints(minHeight: 40),
            alignment: Alignment.center,
            padding: const EdgeInsets.symmetric(horizontal: 6),
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: context.tt.labelMedium?.copyWith(
                fontWeight: FontWeight.w800,
                color: selected ? context.cs.onPrimary : context.cs.onSurfaceVariant,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _AudioIconButton extends StatelessWidget {
  final String tooltip;
  final IconData icon;
  final VoidCallback onTap;

  const _AudioIconButton({
    required this.tooltip,
    required this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: context.cs.surfaceContainerHighest,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(color: context.polandColors.border),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onTap,
          child: SizedBox(
            width: 44,
            height: 44,
            child: Icon(icon, color: context.cs.onSurface, size: 21),
          ),
        ),
      ),
    );
  }
}

/// Interactive Today's Unified Review Session powered by [TodayReviewSessionMachine].
///
/// - Quizzes all due words automatically in one flow.
/// - On a mistake: keeps the word in today's queue (re-queued at the end so the user
///   practices it again before finishing) AND halves its interval (`interval ~/ 2`, min 1).
/// - On correct first try: doubles interval (`2->4->8->...->256`) or promotes to permanent Golden!
class TodayReviewSessionScreen extends StatefulWidget {
  final LanguageCourse course;
  final List<ReviewWordScheduleEntity> dueWords;
  final List<ReviewWordScheduleEntity> distractorPool;
  final int todayEpochDay;

  const TodayReviewSessionScreen({
    super.key,
    required this.course,
    required this.dueWords,
    required this.distractorPool,
    required this.todayEpochDay,
  });

  @override
  State<TodayReviewSessionScreen> createState() => _TodayReviewSessionScreenState();
}

class _TodayReviewSessionScreenState extends State<TodayReviewSessionScreen> {
  late final TodayReviewSessionMachine _machine;
  ReviewStepResult? _lastFeedback;
  String? _lastPositiveNoteFa;
  String? _selectedOption;
  late List<String> _currentOptions;
  bool _savingResult = false;
  LessonFinishOutcome? _finishOutcome;

  static const _fallbackDistractorsFa = <String>[
    'سلام و احوال‌پرسی',
    'آب و غذا',
    'زمان و تقویم',
    'سفر و مسیر',
    'خانه و خانواده',
    'کار و تحصیل',
    'کمک و همکاری',
    'کتاب و مطالعه',
  ];

  @override
  void initState() {
    super.initState();
    _machine = TodayReviewSessionMachine(widget.dueWords);
    _prepareOptionsForCurrent();
    _speakCurrent();
  }

  void _prepareOptionsForCurrent() {
    final word = _machine.currentWord;
    if (word == null) {
      _currentOptions = const [];
      return;
    }
    final seed = word.wordKey.hashCode ^ (_machine.completedUniqueCount * 31 + 13);
    final rng = Random(seed);
    final pool = widget.distractorPool
        .map((w) => w.meaningFa.trim())
        .where(DistractorQualityFilter.isCleanOptionText)
        .toSet()
        .toList()
      ..shuffle(rng);
    _currentOptions = DistractorQualityFilter.pickCleanOptions(
      correct: word.meaningFa,
      candidates: pool,
      fallbackPool: _fallbackDistractorsFa,
      seed: seed,
      isPersianOptions: true,
      courseId: widget.course.id,
    );
  }

  void _speakCurrent({bool slow = false}) {
    final word = _machine.currentWord;
    if (word == null) return;
    AudioFeedbackManager.instance.speak(
      word.targetText,
      languageTag: widget.course.ttsLanguageTag,
      slow: slow,
      isAuto: !slow,
    );
  }

  void _handleOptionTap(String chosen) {
    if (_lastFeedback != null) return;
    final current = _machine.currentWord;
    if (current == null) return;

    final verdict = AnswerGrader.gradeReviewOption(
      chosen: chosen,
      canonicalMeaningFa: current.meaningFa,
      courseId: widget.course.id,
    );
    final isCorrect = verdict.isCorrect;
    if (isCorrect) {
      AudioFeedbackManager.instance.playCorrect();
    } else {
      AudioFeedbackManager.instance.playWrong();
    }

    final result = _machine.submitAnswer(
      isCorrect: isCorrect,
      todayEpochDay: widget.todayEpochDay,
    );
    setState(() {
      _selectedOption = chosen;
      _lastFeedback = result;
      _lastPositiveNoteFa = verdict.positiveNoteFa;
    });
  }

  Future<void> _handleContinue() async {
    if (_machine.isFinished) {
      if (_savingResult) return;
      setState(() => _savingResult = true);
      final updated = _machine.finalUpdatedSchedules;
      final newlyGolden = updated.where((w) => w.isGolden).length;
      final ctrl = context.read<PolandController>();
      final outcome = await ctrl.completeTodayReviewSession(
        courseId: widget.course.id,
        updatedSchedules: updated,
        uniqueCompletedCount: _machine.completedUniqueCount,
        newlyGoldenCount: newlyGolden,
      );
      if (!mounted) return;
      setState(() {
        _savingResult = false;
        _finishOutcome = outcome;
      });
      return;
    }

    setState(() {
      _lastFeedback = null;
      _lastPositiveNoteFa = null;
      _selectedOption = null;
      _prepareOptionsForCurrent();
    });
    _speakCurrent();
  }

  @override
  Widget build(BuildContext context) {
    if (_finishOutcome != null) {
      return _buildFinishScreen(context, _finishOutcome!);
    }

    final activeWord = _lastFeedback?.word ?? _machine.currentWord;
    if (activeWord == null) {
      return const SizedBox.shrink();
    }

    final isRtlTarget = widget.course.id == 'ar';
    final isRequeuedTurn = _machine.missedWordKeys.contains(activeWord.wordKey) &&
        _lastFeedback == null;

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        appBar: AppBar(
          leading: IconButton(
            tooltip: 'خروج از تمرین امروز',
            icon: const Icon(Icons.close_rounded),
            onPressed: () => Navigator.of(context).pop(),
          ),
          title: DuolingoProgressBar(
            progress: _machine.progress,
            color: context.cs.primary,
            height: 12,
          ),
          actions: [
            Padding(
              padding: const EdgeInsetsDirectional.only(end: 14),
              child: Center(
                child: Text(
                  '${_machine.completedUniqueCount} از ${_machine.initialTotal}',
                  style: context.tt.labelLarge?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: context.cs.onSurface,
                  ),
                ),
              ),
            ),
          ],
        ),
        body: SafeArea(
          child: Column(
            children: [
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(18, 12, 18, 20),
                  children: [
                    Text(
                      isRequeuedTurn
                          ? 'مرور دوباره اشتباه همین جلسه · دوره جدید: ${ExponentialReviewEngine.halveInterval(activeWord.intervalDays)} روزه'
                          : 'معنی درست این کلمه چیه؟ · ${ExponentialReviewEngine.stageLabelFa(activeWord)}',
                      style: context.tt.labelLarge?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: isRequeuedTurn
                            ? PolandColors.streakFlame
                            : context.cs.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 12),

                    // Word prompt card with normal + slow audio
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: context.cs.surface,
                        borderRadius: BorderRadius.circular(22),
                        border: Border.all(
                          color: isRequeuedTurn
                              ? PolandColors.streakFlame.withValues(alpha: 0.7)
                              : context.polandColors.border,
                          width: 2,
                        ),
                      ),
                      child: Column(
                        children: [
                          Directionality(
                            textDirection:
                                isRtlTarget ? TextDirection.rtl : TextDirection.ltr,
                            child: Text(
                              activeWord.targetText,
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontFamily: isRtlTarget
                                    ? PolandTheme.persianFontFamily
                                    : PolandTheme.latinFontFamily,
                                fontSize: 28,
                                fontWeight: FontWeight.w800,
                                color: context.cs.onSurface,
                              ),
                            ),
                          ),
                          if (activeWord.pronunciationFa.isNotEmpty) ...[
                            const SizedBox(height: 6),
                            Text(
                              'تلفظ: ${activeWord.pronunciationFa}',
                              style: context.tt.bodyMedium?.copyWith(
                                color: context.cs.onSurfaceVariant,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                          const SizedBox(height: 14),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              _AudioIconButton(
                                tooltip: 'پخش عادی',
                                icon: Icons.volume_up_rounded,
                                onTap: () => AudioFeedbackManager.instance.speak(
                                  activeWord.targetText,
                                  languageTag: widget.course.ttsLanguageTag,
                                  slow: false,
                                ),
                              ),
                              const SizedBox(width: 12),
                              _AudioIconButton(
                                tooltip: 'پخش آهسته',
                                icon: Icons.slow_motion_video_rounded,
                                onTap: () => AudioFeedbackManager.instance.speak(
                                  activeWord.targetText,
                                  languageTag: widget.course.ttsLanguageTag,
                                  slow: true,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 18),

                    // 4 Persian meaning options
                    for (final opt in _currentOptions) ...[
                      _buildOptionTile(context, activeWord, opt),
                      const SizedBox(height: 10),
                    ],
                  ],
                ),
              ),

              if (_lastFeedback != null) _buildFeedbackSheet(context, _lastFeedback!),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildOptionTile(
    BuildContext context,
    ReviewWordScheduleEntity activeWord,
    String option,
  ) {
    final fb = _lastFeedback;
    final isSelected = _selectedOption == option;
    final isAnswer = AnswerGrader.gradeReviewOption(
      chosen: option,
      canonicalMeaningFa: activeWord.meaningFa,
      courseId: widget.course.id,
    ).isCorrect;

    Color borderColor = context.polandColors.border;
    Color bg = context.cs.surface;
    if (fb != null) {
      if (isAnswer) {
        borderColor = PolandColors.duoGreen;
        bg = PolandColors.duoGreen.withValues(alpha: 0.12);
      } else if (isSelected && !fb.wasCorrect) {
        borderColor = PolandColors.heartRuby;
        bg = PolandColors.heartRuby.withValues(alpha: 0.12);
      }
    }

    return Material(
      color: bg,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: borderColor, width: 2),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: fb == null ? () => _handleOptionTap(option) : null,
        child: Container(
          constraints: const BoxConstraints(minHeight: 54),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          alignment: Alignment.centerRight,
          child: Text(
            option,
            style: context.tt.titleSmall?.copyWith(
              fontWeight: FontWeight.w700,
              color: context.cs.onSurface,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildFeedbackSheet(BuildContext context, ReviewStepResult fb) {
    final color = fb.wasCorrect ? PolandColors.duoGreen : PolandColors.heartRuby;
    final shadow = fb.wasCorrect ? PolandColors.duoGreenShadow : PolandColors.heartRubyShadow;

    String title;
    String detail;
    if (fb.wasCorrect && fb.updatedSchedule.isGolden) {
      title = 'طلایی شد!';
      detail = 'این کلمه برای همیشه تو حافظه‌ات تثبیت شد و دیگه تکرار نمی‌شه.';
    } else if (fb.wasCorrect && !fb.wasPreviouslyMissed) {
      title = 'عالیه!';
      detail = '';
    } else if (fb.wasCorrect && fb.wasPreviouslyMissed) {
      title = 'تثبیت شد!';
      detail = '';
    } else {
      title = 'پاسخ درست: ${fb.word.meaningFa}';
      detail = 'آخر همین تمرین دوباره پرسیده می‌شه.';
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 20),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        border: Border(top: BorderSide(color: color.withValues(alpha: 0.4), width: 2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            title,
            style: context.tt.titleMedium?.copyWith(
              fontWeight: FontWeight.w900,
              color: color,
            ),
          ),
          if (detail.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              detail,
              style: context.tt.bodySmall?.copyWith(
                color: context.cs.onSurface,
                fontWeight: FontWeight.w600,
                height: 1.4,
              ),
            ),
          ],
          if (fb.wasCorrect &&
              _lastPositiveNoteFa != null &&
              _lastPositiveNoteFa!.trim().isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              '✨ ${_lastPositiveNoteFa!}',
              style: context.tt.bodySmall?.copyWith(
                color: context.polandColors.onlineInk,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
          if (fb.word.grammarTipFa.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              fb.word.grammarTipFa,
              style: context.tt.labelSmall?.copyWith(
                color: context.cs.onSurfaceVariant,
              ),
            ),
          ],
          const SizedBox(height: 14),
          TactileButton(
            text: _savingResult
                ? 'در حال ذخیره...'
                : (_machine.isFinished ? 'پایان و ثبت مرور امروز' : 'ادامه'),
            backgroundColor: color,
            shadowColor: shadow,
            onPressed: _savingResult ? null : _handleContinue,
          ),
        ],
      ),
    );
  }

  Widget _buildFinishScreen(BuildContext context, LessonFinishOutcome outcome) {
    final updated = _machine.finalUpdatedSchedules;
    final goldenNow = updated.where((w) => w.isGolden).length;
    final halvedCount = _machine.missedWordKeys.length;
    final promotedCount = (updated.length - halvedCount - goldenNow).clamp(0, updated.length);

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: AnimatedPolandPanda(
                    mood: PandaMood.pickCelebrationMood(
                      DateTime.now().microsecondsSinceEpoch,
                    ),
                    size: 136,
                  ),
                ),
                const SizedBox(height: 18),
                Text(
                  'مرور امروز ${widget.course.nameFa} کامل شد!',
                  textAlign: TextAlign.center,
                  style: context.tt.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w900,
                    color: context.cs.onSurface,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'همه ${_machine.completedUniqueCount} واژه امروز با موفقیت مرور و زمان‌بندی شدند.',
                  textAlign: TextAlign.center,
                  style: context.tt.bodyMedium?.copyWith(
                    color: context.cs.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 20),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: context.cs.surface,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: context.polandColors.border, width: 1.5),
                  ),
                  child: Column(
                    children: [
                      _SummaryRow(label: 'امتیاز کسب‌شده', value: '+${outcome.xpEarned} XP'),
                      const Divider(height: 18),
                      _SummaryRow(label: 'کلمات تقویت‌شده', value: '$promotedCount کلمه'),
                      if (halvedCount > 0) ...[
                        const Divider(height: 18),
                        _SummaryRow(
                          label: 'کلمات نیازمند مرور بیشتر',
                          value: '$halvedCount کلمه',
                        ),
                      ],
                      if (goldenNow > 0) ...[
                        const Divider(height: 18),
                        _SummaryRow(
                          label: 'طلایی و دائمی‌شده',
                          value: '$goldenNow واژه',
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                TactileButton(
                  text: 'بازگشت به صفحه مرور',
                  backgroundColor: context.cs.primary,
                  shadowColor: context.isDark
                      ? const Color(0xFFD4D4D8)
                      : const Color(0xFF09090B),
                  textColor: context.cs.onPrimary,
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SummaryRow extends StatelessWidget {
  final String label;
  final String value;

  const _SummaryRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: context.tt.bodyMedium?.copyWith(color: context.cs.onSurfaceVariant),
          ),
        ),
        Text(
          value,
          style: context.tt.titleSmall?.copyWith(fontWeight: FontWeight.w800),
        ),
      ],
    );
  }
}
