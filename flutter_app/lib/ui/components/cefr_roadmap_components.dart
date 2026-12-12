import 'package:flutter/material.dart';
import '../../data/curriculum/curriculum_progression.dart';
import '../../data/models/models.dart';
import '../theme/poland_colors.dart';
import 'tactile_components.dart';

/// Compact CEFR section overview banner shown above the learning path.
class SectionProgressSummaryCard extends StatelessWidget {
  final CourseSection section;
  final int completedLessons;
  final int totalLessons;
  final VoidCallback onOpenRoadmap;

  const SectionProgressSummaryCard({
    super.key,
    required this.section,
    required this.completedLessons,
    required this.totalLessons,
    required this.onOpenRoadmap,
  });

  @override
  Widget build(BuildContext context) {
    final pct = totalLessons == 0 ? 0.0 : completedLessons / totalLessons;
    return InkWell(
      onTap: onOpenRoadmap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        margin: const EdgeInsets.fromLTRB(16, 12, 16, 6),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: context.cs.surface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: context.polandColors.border, width: 2),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: context.cs.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: context.polandColors.border),
                  ),
                  child: Text(
                    'استاندارد CEFR • ${section.level.badge}',
                    style: context.tt.labelMedium?.copyWith(
                      color: context.cs.onSurface,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                const Spacer(),
                Text(
                  'نقشه کامل A1 تا C2',
                  style: context.tt.labelMedium?.copyWith(
                    color: context.cs.onSurfaceVariant,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Icon(Icons.chevron_left_rounded, color: context.cs.onSurfaceVariant, size: 18),
              ],
            ),
            const SizedBox(height: 8),
            Text(section.titleFa, style: context.tt.titleMedium),
            if (section.endGoalFa.isNotEmpty) ...[
              const SizedBox(height: 2),
              Text(section.endGoalFa, style: context.tt.bodySmall),
            ],
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(child: DuolingoProgressBar(progress: pct, height: 12)),
                const SizedBox(width: 10),
                Text(
                  '$completedLessons / $totalLessons درس',
                  style: context.tt.labelSmall,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Interactive CEFR A1-C2 Roadmap bottom sheet with Can-Do skills, exam equivalents & Jump-Here.
class CefrRoadmapSheet extends StatelessWidget {
  final LanguageCourse course;
  final Map<String, int> completionCounts;
  final int activeSectionIndex;
  final ValueChanged<int> onSelectSection;
  final ValueChanged<UnitItem> onJumpToUnit;

  const CefrRoadmapSheet({
    super.key,
    required this.course,
    required this.completionCounts,
    required this.activeSectionIndex,
    required this.onSelectSection,
    required this.onJumpToUnit,
  });

  @override
  Widget build(BuildContext context) {
    return DraggableScrollableSheet(
      initialChildSize: 0.86,
      minChildSize: 0.5,
      maxChildSize: 0.95,
      expand: false,
      builder: (context, scrollCtrl) {
        return Column(
          children: [
            const SizedBox(height: 10),
            Container(
              width: 44,
              height: 5,
              decoration: BoxDecoration(
                color: context.polandColors.border,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 8),
              child: Row(
                children: [
                  Text('${course.flagEmoji} نقشه استاندارد CEFR (${course.nameFa})',
                      style: context.tt.titleLarge),
                  const Spacer(),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView.builder(
                controller: scrollCtrl,
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
                itemCount: course.sections.length,
                itemBuilder: (context, idx) {
                  final sec = course.sections[idx];
                  final unlocked =
                      CurriculumProgression.isSectionUnlocked(course, idx, completionCounts);
                  final lessons = sec.units.expand((u) => u.lessons).toList();
                  final done = lessons.where((l) => (completionCounts[l.id] ?? 0) >= 1).length;
                  final isSelected = idx == activeSectionIndex;

                  return Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: context.cs.surface,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: isSelected
                            ? context.cs.primary
                            : context.polandColors.border,
                        width: isSelected ? 2.2 : 1.5,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                              decoration: BoxDecoration(
                                color: unlocked
                                    ? context.cs.primary
                                    : context.cs.surfaceContainerHighest,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Text(
                                sec.level.badge,
                                style: context.tt.labelMedium?.copyWith(
                                  color: unlocked
                                      ? context.cs.onPrimary
                                      : context.polandColors.onMuted,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(sec.titleFa, style: context.tt.titleMedium),
                            ),
                            if (!unlocked)
                              Icon(Icons.lock_rounded, color: context.polandColors.onMuted, size: 20)
                            else
                              Text('$done/${lessons.length}', style: context.tt.labelSmall),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(sec.subtitleFa, style: context.tt.bodySmall),
                        if (sec.examEquivalentFa.isNotEmpty || sec.targetVocabFa.isNotEmpty) ...[
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 8,
                            runSpacing: 6,
                            children: [
                              if (sec.targetVocabFa.isNotEmpty)
                                _MetaChip(text: 'دایره لغت: ${sec.targetVocabFa}'),
                              if (sec.examEquivalentFa.isNotEmpty)
                                _MetaChip(text: 'معادل آزمون: ${sec.examEquivalentFa}'),
                            ],
                          ),
                        ],
                        if (sec.canDoSkillsFa.isNotEmpty) ...[
                          const SizedBox(height: 8),
                          ...sec.canDoSkillsFa.take(3).map(
                                (skill) => Padding(
                                  padding: const EdgeInsets.only(bottom: 3),
                                  child: Row(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Icon(
                                        Icons.check_circle_rounded,
                                        size: 16,
                                        color: context.polandColors.onlineInk,
                                      ),
                                      const SizedBox(width: 6),
                                      Expanded(child: Text(skill, style: context.tt.bodySmall)),
                                    ],
                                  ),
                                ),
                              ),
                        ],
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: TactileButton(
                                text: unlocked
                                    ? (isSelected ? 'در حال مشاهده' : 'برو به این سطح')
                                    : 'آزمون تعیین سطح ${sec.level.badge} 🚀',
                                height: 44,
                                onPressed: () {
                                  Navigator.of(context).pop();
                                  if (unlocked) {
                                    onSelectSection(idx);
                                  } else if (sec.units.isNotEmpty) {
                                    onJumpToUnit(sec.units.first);
                                  }
                                },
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
      },
    );
  }
}

class _MetaChip extends StatelessWidget {
  final String text;
  const _MetaChip({required this.text});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: context.cs.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(text, style: context.tt.labelSmall),
    );
  }
}
