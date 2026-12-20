import 'package:flutter/material.dart';
import '../../data/models/quest_models.dart';
import '../theme/poland_colors.dart';
import 'animated_poland_panda.dart';
import 'quest_reward_box.dart';
import 'tactile_components.dart';

/// Conditional post-lesson Quest Progress Overlay.
/// Shown ONLY when the learner completed at least one Daily Quest during the lesson.
class QuestProgressOverlay extends StatefulWidget {
  final LessonQuestUpdateEvent event;
  final Future<int> Function(String questId) onClaimQuest;
  final VoidCallback onContinue;

  const QuestProgressOverlay({
    super.key,
    required this.event,
    required this.onClaimQuest,
    required this.onContinue,
  });

  @override
  State<QuestProgressOverlay> createState() => _QuestProgressOverlayState();
}

class _QuestProgressOverlayState extends State<QuestProgressOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _animCtrl;
  final Set<String> _opened = {};
  final Set<String> _claimingIds = {};

  @override
  void initState() {
    super.initState();
    _animCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 950),
    )..forward();
  }

  @override
  void dispose() {
    _animCtrl.dispose();
    super.dispose();
  }

  Future<void> _handleOpenBox(QuestProgressDelta delta) async {
    if (!delta.isCompleted || delta.claimed || _claimingIds.contains(delta.questId)) {
      return;
    }
    setState(() => _claimingIds.add(delta.questId));
    try {
      final earned = await widget.onClaimQuest(delta.questId);
      if (!mounted) return;
      if (earned > 0) {
        setState(() => _opened.add(delta.questId));
        await showQuestRewardBoxDialog(
          context,
          tier: delta.boxTier,
          rewardGems: earned,
          questTitleFa: delta.titleFa,
        );
      }
    } finally {
      if (mounted) {
        setState(() => _claimingIds.remove(delta.questId));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDark;
    final ev = widget.event;
    final violetAccent = isDark ? const Color(0xFFC084FC) : const Color(0xFF7C3AED);
    final barFill = isDark ? const Color(0xFFA855F7) : const Color(0xFF8B5CF6);

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Material(
        color: isDark ? PolandColors.bgDark : PolandColors.bgLight,
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 460),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 22),
                child: Column(
                  children: [
                    Expanded(
                      child: SingleChildScrollView(
                        physics: const BouncingScrollPhysics(),
                        child: AnimatedBuilder(
                          animation: _animCtrl,
                          builder: (context, _) {
                            final t = Curves.easeOutCubic.transform(_animCtrl.value);
                            final monthlyDisplay = (ev.monthlyPointsBefore +
                                    ((ev.monthlyPointsAfter - ev.monthlyPointsBefore) * t))
                                .round();
                            final monthlyProgress = ev.monthlyTargetPoints <= 0
                                ? 0.0
                                : (monthlyDisplay / ev.monthlyTargetPoints).clamp(0.0, 1.0);

                            return Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                const SizedBox(height: 18),
                                // Headline: "+N امتیاز مأموریت!"
                                Text(
                                  '${ev.pointsEarnedThisLesson} امتیاز ماهانه گرفتی',
                                  textAlign: TextAlign.center,
                                  style: context.tt.headlineMedium?.copyWith(
                                    color: violetAccent,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  'برای دریافت الماس، صندوق آماده را باز کن',
                                  textAlign: TextAlign.center,
                                  style: context.tt.bodySmall?.copyWith(
                                    color: context.cs.onSurfaceVariant,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                const SizedBox(height: 22),

                                // Stacked Daily Quests Card
                                Container(
                                  decoration: BoxDecoration(
                                    color: isDark
                                        ? PolandColors.surfaceDark
                                        : PolandColors.surfaceLight,
                                    borderRadius: BorderRadius.circular(22),
                                    border: Border.all(
                                      color: context.polandColors.border,
                                      width: 1.5,
                                    ),
                                  ),
                                  child: Column(
                                    children: [
                                      for (var i = 0; i < ev.questDeltas.length; i++) ...[
                                        _QuestDeltaRow(
                                          delta: _opened.contains(ev.questDeltas[i].questId)
                                              ? ev.questDeltas[i].copyWith(claimed: true) : ev.questDeltas[i],
                                          animT: t,
                                          onTapBox: () => _handleOpenBox(ev.questDeltas[i]),
                                        ),
                                        if (i < ev.questDeltas.length - 1)
                                          Divider(
                                            height: 1,
                                            thickness: 1.2,
                                            color: context.polandColors.border,
                                          ),
                                      ],
                                    ],
                                  ),
                                ),

                                const SizedBox(height: 16),

                                // Monthly Ora Challenge Card
                                Container(
                                  padding: const EdgeInsets.all(16),
                                  decoration: BoxDecoration(
                                    color: isDark
                                        ? PolandColors.surfaceDark
                                        : PolandColors.surfaceLight,
                                    borderRadius: BorderRadius.circular(22),
                                    border: Border.all(
                                      color: violetAccent.withValues(alpha: 0.45),
                                      width: 1.6,
                                    ),
                                  ),
                                  child: Row(
                                    children: [
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              ev.monthlyTitleFa,
                                              style: context.tt.titleMedium?.copyWith(
                                                fontWeight: FontWeight.w800,
                                              ),
                                            ),
                                            const SizedBox(height: 4),
                                            Text(
                                              '$monthlyDisplay از ${ev.monthlyTargetPoints} امتیاز ماهانه',
                                              style: context.tt.labelLarge?.copyWith(
                                                color: violetAccent,
                                                fontWeight: FontWeight.w800,
                                              ),
                                            ),
                                            const SizedBox(height: 8),
                                            DuolingoProgressBar(
                                              progress: monthlyProgress,
                                              color: barFill,
                                              height: 11,
                                              animate: false,
                                            ),
                                          ],
                                        ),
                                      ),
                                      const SizedBox(width: 14),
                                      Container(
                                        width: 68,
                                        height: 68,
                                        decoration: BoxDecoration(
                                          shape: BoxShape.circle,
                                          gradient: LinearGradient(
                                            begin: Alignment.topLeft,
                                            end: Alignment.bottomRight,
                                            colors: [
                                              violetAccent.withValues(alpha: 0.25),
                                              barFill.withValues(alpha: 0.45),
                                            ],
                                          ),
                                          border: Border.all(
                                            color: violetAccent,
                                            width: 2.2,
                                          ),
                                        ),
                                        child: const Center(
                                          child: AnimatedPolandPanda(
                                            mood: PandaMood.happySpinCheer,
                                            size: 56,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            );
                          },
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    SizedBox(
                      width: double.infinity,
                      child: TactileButton(
                        text: 'ادامه',
                        onPressed: widget.onContinue,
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
}

class _QuestDeltaRow extends StatelessWidget {
  final QuestProgressDelta delta;
  final double animT;
  final VoidCallback onTapBox;

  const _QuestDeltaRow({
    required this.delta,
    required this.animT,
    required this.onTapBox,
  });

  @override
  Widget build(BuildContext context) {
    final animatedProgress =
        delta.previousProgress + (delta.newProgress - delta.previousProgress) * animT;
    final animatedCount =
        (delta.previousCount + (delta.newCount - delta.previousCount) * animT).round();
    final canOpen = delta.isCompleted && !delta.claimed;
    return DailyGoalRow(tier: delta.boxTier, title: delta.titleFa,
      count: animatedCount, target: delta.targetCount, gems: delta.rewardGems,
      progress: animatedProgress, claimed: delta.claimed, open: canOpen ? onTapBox : null);
  }
}
