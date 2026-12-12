import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../data/curriculum/cefr_vocab_bank_repository.dart';
import '../../data/curriculum/exponential_review_engine.dart';
import '../../data/local/poland_entities.dart';
import '../../data/models/models.dart';
import '../../data/poland_repository.dart';
import '../../system/audio_feedback_manager.dart';
import '../../viewmodel/poland_controller.dart';
import '../theme/poland_colors.dart';
import '../theme/poland_theme.dart';
import 'tactile_components.dart';

enum _VocabBankStatusFilter { all, unlearned, learning, golden }

/// Dedicated CEFR Level Vocabulary Bank Screen (e.g., English A1 — 1,000 Standard Words).
///
/// Lazily loads per-level JSON shards via [CefrVocabBankRepository] and lets learners
/// browse, search, listen (normal + slow), and add any individual word straight
/// into the Exponential Spaced-Repetition Review Hub (`Day 1 -> Day +2`).
class CefrVocabBankScreen extends StatefulWidget {
  final LanguageCourse course;
  final CourseLevel level;

  const CefrVocabBankScreen({
    super.key,
    required this.course,
    required this.level,
  });

  @override
  State<CefrVocabBankScreen> createState() => _CefrVocabBankScreenState();
}

class _CefrVocabBankScreenState extends State<CefrVocabBankScreen> {
  final TextEditingController _searchCtrl = TextEditingController();
  List<CefrVocabEntry> _entries = const [];
  bool _loading = true;
  String _query = '';
  String _selectedTopic = 'همه';
  _VocabBankStatusFilter _statusFilter = _VocabBankStatusFilter.all;

  @override
  void initState() {
    super.initState();
    _loadShard();
  }

  Future<void> _loadShard() async {
    final list = await CefrVocabBankRepository.loadLevelVocab(
      widget.course.id,
      widget.level,
    );
    if (!mounted) return;
    setState(() {
      _entries = list;
      _loading = false;
    });
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ctrl = context.watch<PolandController>();
    final levelCode = CefrVocabBankRepository.levelCodeOf(widget.level);
    final target = CefrVocabBankRepository.targetFor(widget.course.id, widget.level);
    final schedulesByKey = <String, ReviewWordScheduleEntity>{
      for (final s in ctrl.reviewSchedulesForCourse(widget.course.id)) s.wordKey: s,
    };

    var enrolledCount = 0;
    var goldenCount = 0;
    final topics = <String>{'همه'};
    for (final entry in _entries) {
      topics.add(entry.topicFa);
      final key = PolandRepository.computeReviewWordKey(widget.course.id, entry.word);
      final sched = schedulesByKey[key];
      if (sched != null) {
        enrolledCount++;
        if (sched.isGolden) goldenCount++;
      }
    }

    final q = _query.trim().toLowerCase();
    final filtered = _entries.where((e) {
      if (_selectedTopic != 'همه' && e.topicFa != _selectedTopic) return false;
      final key = PolandRepository.computeReviewWordKey(widget.course.id, e.word);
      final sched = schedulesByKey[key];
      switch (_statusFilter) {
        case _VocabBankStatusFilter.all:
          break;
        case _VocabBankStatusFilter.unlearned:
          if (sched != null) return false;
        case _VocabBankStatusFilter.learning:
          if (sched == null || sched.isGolden) return false;
        case _VocabBankStatusFilter.golden:
          if (sched == null || !sched.isGolden) return false;
      }
      if (q.isEmpty) return true;
      return e.word.toLowerCase().contains(q) ||
          e.meaningFa.toLowerCase().contains(q) ||
          e.pronunciationFa.toLowerCase().contains(q) ||
          e.topicFa.toLowerCase().contains(q);
    }).toList();

    final isRtlTarget = widget.course.id == 'ar';
    final denominator = _entries.isNotEmpty ? _entries.length : (target?.newWords ?? 1);

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        appBar: AppBar(
          title: Text(
            'بانک واژگان ${widget.course.nameFa} · ${widget.level.badge}',
            style: context.tt.titleLarge?.copyWith(fontWeight: FontWeight.w800),
          ),
        ),
        body: _loading
            ? const Center(child: CircularProgressIndicator())
            : _entries.isEmpty
                ? _buildUpcomingShardState(context, target)
                : Column(
                    children: [
                      // Standard Coverage Header
                      Container(
                        margin: const EdgeInsets.fromLTRB(16, 10, 16, 8),
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: context.cs.surface,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(
                            color: context.polandColors.border,
                            width: 1.5,
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Icon(
                                  Icons.auto_stories_rounded,
                                  size: 18,
                                  color: context.cs.onSurface,
                                ),
                                const SizedBox(width: 6),
                                Expanded(
                                  child: Text(
                                    '${_entries.length} واژه استاندارد سطح ${widget.level.badge}',
                                    overflow: TextOverflow.ellipsis,
                                    style: context.tt.titleSmall?.copyWith(
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                if (target != null)
                                  Text(
                                    target.standardNameFa.split('·').first.trim(),
                                    style: context.tt.labelSmall?.copyWith(
                                      color: context.cs.onSurfaceVariant,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            DuolingoProgressBar(
                              progress: (enrolledCount / denominator).clamp(0.0, 1.0),
                              color: context.cs.primary,
                              height: 10,
                            ),
                            const SizedBox(height: 6),
                            Text(
                              'وارد مرور شده: $enrolledCount از ${_entries.length} · طلایی‌شده: $goldenCount',
                              style: context.tt.labelSmall?.copyWith(
                                color: context.cs.onSurfaceVariant,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),

                      // Search + Topic + Status Filters
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                        child: TextField(
                          controller: _searchCtrl,
                          onChanged: (v) => setState(() => _query = v),
                          decoration: InputDecoration(
                            hintText: 'جستجوی واژه، معنی یا موضوع...',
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
                      ),

                      // Topic horizontal strip
                      SizedBox(
                        height: 38,
                        child: ListView.separated(
                          scrollDirection: Axis.horizontal,
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          itemCount: topics.length,
                          separatorBuilder: (_, __) => const SizedBox(width: 8),
                          itemBuilder: (_, idx) {
                            final topic = topics.elementAt(idx);
                            final selected = topic == _selectedTopic;
                            return ChoiceChip(
                              label: Text(topic),
                              selected: selected,
                              onSelected: (_) => setState(() => _selectedTopic = topic),
                              backgroundColor: context.cs.surface,
                              selectedColor: context.cs.primary,
                              checkmarkColor: context.cs.onPrimary,
                              side: BorderSide(
                                color: selected
                                    ? context.cs.primary
                                    : context.polandColors.border,
                              ),
                              labelStyle: context.tt.labelMedium?.copyWith(
                                fontWeight: FontWeight.w700,
                                color: selected
                                    ? context.cs.onPrimary
                                    : context.cs.onSurface,
                              ),
                            );
                          },
                        ),
                      ),

                      const SizedBox(height: 6),

                      // Status filter bar
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: Row(
                          children: [
                            _StatusTab(
                              label: 'همه',
                              selected: _statusFilter == _VocabBankStatusFilter.all,
                              onTap: () => setState(
                                () => _statusFilter = _VocabBankStatusFilter.all,
                              ),
                            ),
                            const SizedBox(width: 6),
                            _StatusTab(
                              label: 'جدید',
                              selected: _statusFilter == _VocabBankStatusFilter.unlearned,
                              onTap: () => setState(
                                () => _statusFilter = _VocabBankStatusFilter.unlearned,
                              ),
                            ),
                            const SizedBox(width: 6),
                            _StatusTab(
                              label: 'در مرور',
                              selected: _statusFilter == _VocabBankStatusFilter.learning,
                              onTap: () => setState(
                                () => _statusFilter = _VocabBankStatusFilter.learning,
                              ),
                            ),
                            const SizedBox(width: 6),
                            _StatusTab(
                              label: 'طلایی',
                              selected: _statusFilter == _VocabBankStatusFilter.golden,
                              onTap: () => setState(
                                () => _statusFilter = _VocabBankStatusFilter.golden,
                              ),
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 8),

                      // Virtualized Word List
                      Expanded(
                        child: filtered.isEmpty
                            ? Center(
                                child: Text(
                                  'واژه‌ای با این جستجو پیدا نشد.',
                                  style: context.tt.bodyMedium?.copyWith(
                                    color: context.cs.onSurfaceVariant,
                                  ),
                                ),
                              )
                            : ListView.builder(
                                padding: const EdgeInsets.fromLTRB(16, 2, 16, 16),
                                itemCount: filtered.length,
                                itemBuilder: (context, index) {
                                  final entry = filtered[index];
                                  final key = PolandRepository.computeReviewWordKey(
                                    widget.course.id,
                                    entry.word,
                                  );
                                  final sched = schedulesByKey[key];
                                  return _VocabEntryTile(
                                    entry: entry,
                                    schedule: sched,
                                    today: ctrl.todayEpochDay,
                                    isRtlTarget: isRtlTarget,
                                    ttsLanguageTag: widget.course.ttsLanguageTag,
                                    onAddToReview: () {
                                      ctrl.enrollVocabEntries(
                                        courseId: widget.course.id,
                                        levelCode: levelCode,
                                        entries: [entry],
                                        batchTitleFa:
                                            'واژه‌نامه ${widget.level.badge} (${entry.topicFa})',
                                      );
                                    },
                                  );
                                },
                              ),
                      ),
                    ],
                  ),
      ),
    );
  }

  Widget _buildUpcomingShardState(BuildContext context, CefrVocabTarget? target) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: context.cs.surface,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: context.polandColors.border, width: 2),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(widget.course.flagEmoji, style: const TextStyle(fontSize: 40)),
              const SizedBox(height: 10),
              Text(
                'بانک واژگان ${widget.course.nameFa} · سطح ${widget.level.badge}',
                style: context.tt.titleMedium?.copyWith(fontWeight: FontWeight.w800),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                target != null
                    ? 'استاندارد هدف این سطح: ${target.newWords} واژه جدید (تجمعی ${target.cumulativeWords} واژه · ${target.standardNameFa}). این بسته در فاز بعدی استانداردسازی سطح‌به‌سطح اضافه می‌شود.'
                    : 'بسته واژگان این سطح در فاز بعدی اضافه می‌شود.',
                textAlign: TextAlign.center,
                style: context.tt.bodySmall?.copyWith(
                  color: context.cs.onSurfaceVariant,
                  height: 1.5,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _VocabEntryTile extends StatelessWidget {
  final CefrVocabEntry entry;
  final ReviewWordScheduleEntity? schedule;
  final int today;
  final bool isRtlTarget;
  final String ttsLanguageTag;
  final VoidCallback onAddToReview;

  const _VocabEntryTile({
    required this.entry,
    required this.schedule,
    required this.today,
    required this.isRtlTarget,
    required this.ttsLanguageTag,
    required this.onAddToReview,
  });

  @override
  Widget build(BuildContext context) {
    final isGolden = schedule?.isGolden ?? false;
    final statusText = schedule == null
        ? 'جدید'
        : '${ExponentialReviewEngine.stageLabelFa(schedule!)} · ${ExponentialReviewEngine.dueCountdownFa(schedule!, today)}';

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: context.cs.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isGolden
              ? context.polandColors.idleInk.withValues(alpha: 0.65)
              : (schedule != null
                  ? context.cs.primary.withValues(alpha: 0.45)
                  : context.polandColors.border),
          width: 1.5,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 2,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Directionality(
                      textDirection:
                          isRtlTarget ? TextDirection.rtl : TextDirection.ltr,
                      child: Text(
                        entry.word,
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
                    Text(
                      '${entry.posFa} · ${entry.topicFa}',
                      style: context.tt.labelSmall?.copyWith(
                        color: context.cs.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 3),
                Text(
                  entry.meaningFa,
                  style: context.tt.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: context.cs.onSurface,
                  ),
                ),
                if (entry.pronunciationFa.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    'تلفظ: ${entry.pronunciationFa}',
                    style: context.tt.labelSmall?.copyWith(
                      color: context.cs.onSurfaceVariant,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
                if (entry.exampleTarget.isNotEmpty) ...[
                  const SizedBox(height: 5),
                  Directionality(
                    textDirection: isRtlTarget ? TextDirection.rtl : TextDirection.ltr,
                    child: Text(
                      entry.exampleTarget,
                      style: TextStyle(
                        fontFamily: isRtlTarget
                            ? PolandTheme.persianFontFamily
                            : PolandTheme.latinFontFamily,
                        fontSize: 12.5,
                        color: context.cs.onSurfaceVariant,
                      ),
                    ),
                  ),
                  if (entry.exampleFa.isNotEmpty)
                    Text(
                      entry.exampleFa,
                      style: context.tt.labelSmall?.copyWith(
                        color: context.cs.onSurfaceVariant,
                      ),
                    ),
                ],
                const SizedBox(height: 8),
                if (schedule == null)
                  Tooltip(
                    message: 'افزودن ${entry.word} به مرور',
                    child: Material(
                      color: context.cs.surfaceContainerHighest,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(11),
                        side: BorderSide(
                          color: context.polandColors.border,
                          width: 1.2,
                        ),
                      ),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(11),
                        onTap: onAddToReview,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 11,
                            vertical: 7,
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.add_circle_outline_rounded,
                                size: 17,
                                color: context.cs.onSurface,
                              ),
                              const SizedBox(width: 6),
                              Flexible(
                                child: Text(
                                  'افزودن به مرور',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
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
                    ),
                  )
                else
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        isGolden
                            ? Icons.workspace_premium_rounded
                            : Icons.check_circle_rounded,
                        size: 16,
                        color: isGolden
                            ? context.polandColors.idleInk
                            : context.polandColors.onlineInk,
                      ),
                      const SizedBox(width: 5),
                      Flexible(
                        child: Text(
                          statusText,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: context.tt.labelSmall?.copyWith(
                            fontWeight: FontWeight.w800,
                            color: isGolden
                                ? context.polandColors.idleInk
                                : context.polandColors.onlineInk,
                          ),
                        ),
                      ),
                    ],
                  ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _VocabAudioBtn(
                tooltip: 'پخش عادی ${entry.word}',
                icon: Icons.volume_up_rounded,
                onTap: () => AudioFeedbackManager.instance.speak(
                  entry.word,
                  languageTag: ttsLanguageTag,
                  slow: false,
                ),
              ),
              const SizedBox(height: 6),
              _VocabAudioBtn(
                tooltip: 'پخش آهسته ${entry.word}',
                icon: Icons.slow_motion_video_rounded,
                onTap: () => AudioFeedbackManager.instance.speak(
                  entry.word,
                  languageTag: ttsLanguageTag,
                  slow: true,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _VocabAudioBtn extends StatelessWidget {
  final String tooltip;
  final IconData icon;
  final VoidCallback onTap;

  const _VocabAudioBtn({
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

class _StatusTab extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _StatusTab({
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
          borderRadius: BorderRadius.circular(10),
          side: BorderSide(
            color: selected ? context.cs.primary : context.polandColors.border,
            width: 1.2,
          ),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(10),
          onTap: onTap,
          child: Container(
            constraints: const BoxConstraints(minHeight: 36),
            alignment: Alignment.center,
            child: Text(
              label,
              style: context.tt.labelSmall?.copyWith(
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
