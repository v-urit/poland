import 'dart:async';
import 'package:flutter/material.dart';
import 'membership.dart';
import 'package:provider/provider.dart';
import '../../data/curriculum/curriculum_repository.dart';
import '../../data/local/poland_entities.dart';
import '../../data/models/models.dart';
import '../../viewmodel/poland_controller.dart';
import '../components/animated_poland_panda.dart';
import '../components/halftone_dot_ripple.dart';
import '../components/quest_reward_box.dart';
import '../components/tactile_components.dart';
import '../theme/poland_colors.dart';

class QuestsShopScreen extends StatefulWidget {
  const QuestsShopScreen({super.key});

  @override
  State<QuestsShopScreen> createState() => _QuestsShopScreenState();
}

class _QuestsShopScreenState extends State<QuestsShopScreen> {
  final Map<String, int> _offerPurchasePulse = {};
  final Set<String> _recentlyActivatedOffers = {};
  final Map<String, Timer> _offerResetTimers = {};
  final Set<String> _openingQuestIds = {};
  bool _openingMonthlyBox = false;

  @override
  void dispose() {
    for (final timer in _offerResetTimers.values) {
      timer.cancel();
    }
    _offerResetTimers.clear();
    super.dispose();
  }

  HalftoneWavePalette _paletteForOffer(String offerId) {
    if (offerId == 'streak_freeze') return HalftoneWavePalette.emeraldConfirm;
    if (offerId == 'double_xp') return HalftoneWavePalette.violetDeploy;
    return HalftoneWavePalette.amberVictory;
  }

  Future<void> _handleOpenQuestBox(PolandController ctrl, DailyQuestEntity q) async {
    final done = q.currentCount >= q.targetCount;
    if (!done || q.claimed || _openingQuestIds.contains(q.id)) return;
    setState(() => _openingQuestIds.add(q.id));
    try {
      final tier = QuestBoxTier.fromQuest(q);
      final earned = await ctrl.claimQuest(q.id, showSnackbar: false);
      if (!mounted) return;
      if (earned > 0) {
        await showQuestRewardBoxDialog(
          context,
          tier: tier,
          rewardGems: earned,
          questTitleFa: q.titleFa,
        );
      }
    } finally {
      if (mounted) {
        setState(() => _openingQuestIds.remove(q.id));
      }
    }
  }

  Future<void> _handleOpenMonthlyBox(PolandController ctrl, MonthlyChallengeSnapshot monthly) async {
    if (!monthly.canClaimGrandBox || _openingMonthlyBox) return;
    setState(() => _openingMonthlyBox = true);
    try {
      final earned = await ctrl.claimMonthlyGrandBox(showSnackbar: false);
      if (!mounted) return;
      if (earned > 0) {
        await showQuestRewardBoxDialog(
          context,
          tier: QuestBoxTier.monthlyGrand,
          rewardGems: earned,
          questTitleFa: monthly.titleFa,
        );
      }
    } finally {
      if (mounted) {
        setState(() => _openingMonthlyBox = false);
      }
    }
  }

  Future<void> _handleBuyOffer(PolandController ctrl, ShopOffer offer) async {
    final prevGems = ctrl.profile.gems;
    await ctrl.buyOffer(offer);
    if (!mounted) return;
    if (ctrl.profile.gems < prevGems) {
      setState(() {
        _offerPurchasePulse[offer.id] = (_offerPurchasePulse[offer.id] ?? 0) + 1;
        _recentlyActivatedOffers.add(offer.id);
      });
      _offerResetTimers[offer.id]?.cancel();
      _offerResetTimers[offer.id] = Timer(const Duration(milliseconds: 2400), () {
        if (!mounted) return;
        setState(() {
          _recentlyActivatedOffers.remove(offer.id);
        });
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final ctrl = context.watch<PolandController>();
    final offers = CurriculumRepository.shopOffers.where((offer) =>
        !ctrl.unlimitedHearts || !(offer.id.contains('heart') || offer.id.contains('refill')));
    final monthly = ctrl.monthlyChallenge;
    final difficulty = ctrl.currentQuestDifficulty;
    final hoursLeft = PersianMonthInfo.hoursRemainingToday();

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 98),
      children: [
        const MembershipLink(),
        const SizedBox(height: 14),
        // ── 1. Monthly Ora Challenge Hero Banner ─────────────────────────────
        _MonthlyOraChallengeBanner(
          monthly: monthly,
          gems: ctrl.profile.gems,
          hearts: ctrl.unlimitedHearts ? -1 : ctrl.profile.hearts,
          maxHearts: ctrl.profile.maxHearts,
          onOpenGrandBox: () => _handleOpenMonthlyBox(ctrl, monthly),
        ),

        const SizedBox(height: 22),

        // ── 2. Daily Quests Header + Progressive Difficulty + Countdown ──────
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(
              child: Wrap(
                spacing: 8,
                runSpacing: 4,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    'مأموریت‌های روزانه',
                    style: context.tt.titleLarge?.copyWith(fontWeight: FontWeight.w900),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                    decoration: BoxDecoration(
                      color: context.cs.surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: context.polandColors.border),
                    ),
                    child: Text(
                      difficulty.badgeFa,
                      style: context.tt.labelSmall?.copyWith(
                        color: context.cs.onSurfaceVariant,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Icon(
              Icons.schedule_rounded,
              size: 15,
              color: context.cs.onSurfaceVariant,
            ),
            const SizedBox(width: 4),
            Text(
              '$hoursLeft ساعت',
              style: context.tt.labelMedium?.copyWith(
                color: context.cs.onSurfaceVariant,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),

        // ── 3. Unified Stacked Daily Quests Card with 3 Tiered Gem Boxes ─────
        Container(
          decoration: BoxDecoration(
            color: context.cs.surface,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: context.polandColors.border, width: 1.5),
          ),
          child: Column(
            children: [
              for (var i = 0; i < ctrl.dailyQuests.length; i++) ...[
                _DailyQuestTierRow(
                  quest: ctrl.dailyQuests[i],
                  onOpenBox: () => _handleOpenQuestBox(ctrl, ctrl.dailyQuests[i]),
                ),
                if (i < ctrl.dailyQuests.length - 1)
                  Divider(
                    height: 1,
                    thickness: 1.2,
                    color: context.polandColors.border,
                  ),
              ],
            ],
          ),
        ),

        // ── 4. Free Heart Recovery Card (Once per calendar day) ──────────────
        const SizedBox(height: 18),
        Builder(builder: (context) {
          final canRecover = ctrl.canUseFreeHeartRecoveryToday;
          return HalftoneDotRippleOverlay(
            triggerKey: canRecover,
            origin: Alignment.centerLeft,
            borderRadius: BorderRadius.circular(20),
            palette: HalftoneWavePalette.emeraldConfirm,
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: canRecover
                    ? context.polandColors.errorContainer.withValues(alpha: 0.55)
                    : context.cs.surfaceContainerHighest.withValues(alpha: 0.7),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: canRecover ? PolandColors.heartRuby : context.polandColors.border,
                  width: 1.5,
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.favorite_rounded,
                    color: canRecover ? PolandColors.heartRuby : context.polandColors.onMuted,
                    size: 36,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('بازیابی رایگان جان ❤️', style: context.tt.titleMedium),
                        Text(
                          canRecover
                              ? 'روزی ۱ بار رایگان برای هر حساب: با تمرین کوتاه ۱ جان تازه بگیر!'
                              : 'امروز بازیابی رایگان جان برای این حساب انجام شده است. فردا دوباره فعال می‌شود.',
                          style: context.tt.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  TactileButton(
                    text: canRecover ? 'تمرین' : 'انجام شد ✓',
                    height: 42,
                    backgroundColor:
                        canRecover ? PolandColors.heartRuby : context.polandColors.border,
                    shadowColor: canRecover
                        ? PolandColors.heartRubyShadow
                        : context.polandColors.borderShadow,
                    textColor: canRecover ? Colors.white : context.polandColors.onMuted,
                    onPressed: canRecover ? ctrl.startHeartRecoveryPractice : null,
                  ),
                ],
              ),
            ),
          );
        }),

        // ── 5. Pure Diamond Shop Section ─────────────────────────────────────
        const SizedBox(height: 22),
        Row(
          children: [
            Text(
              'فروشگاه الماس 💎',
              style: context.tt.titleLarge?.copyWith(fontWeight: FontWeight.w900),
            ),
            const Spacer(),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: context.cs.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: context.polandColors.border),
              ),
              child: Text(
                '${ctrl.profile.gems} 💎',
                style: context.tt.labelMedium?.copyWith(fontWeight: FontWeight.w900),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),

        for (final offer in offers) ...[
          Builder(builder: (context) {
            final activated = _recentlyActivatedOffers.contains(offer.id);
            return Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: HalftoneDotRippleOverlay(
                triggerKey: _offerPurchasePulse[offer.id] ?? 0,
                origin: Alignment.centerLeft,
                borderRadius: BorderRadius.circular(20),
                palette: _paletteForOffer(offer.id),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 220),
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: activated
                        ? context.polandColors.onlineTint
                        : context.cs.surface,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: activated
                          ? context.polandColors.onlineInk.withValues(alpha: 0.6)
                          : context.polandColors.border,
                      width: activated ? 1.9 : 1.5,
                    ),
                  ),
                  child: Row(
                    children: [
                      Text(offer.emoji, style: const TextStyle(fontSize: 34)),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(offer.titleFa, style: context.tt.titleMedium),
                            Text(offer.descriptionFa, style: context.tt.bodySmall),
                          ],
                        ),
                      ),
                      const SizedBox(width: 10),
                      TactileButton(
                        text: activated ? 'فعال شد ✓' : '${offer.costGems} 💎',
                        height: 42,
                        backgroundColor: activated
                            ? context.polandColors.onlineInk
                            : context.cs.primary,
                        shadowColor: activated
                            ? const Color(0xFF047857)
                            : (context.isDark
                                ? const Color(0xFFD4D4D8)
                                : const Color(0xFF09090B)),
                        textColor: activated ? Colors.white : context.cs.onPrimary,
                        onPressed: () => _handleBuyOffer(ctrl, offer),
                      ),
                    ],
                  ),
                ),
              ),
            );
          }),
        ],
      ],
    );
  }
}

class _MonthlyOraChallengeBanner extends StatelessWidget {
  final MonthlyChallengeSnapshot monthly;
  final int gems;
  final int hearts;
  final int maxHearts;
  final VoidCallback onOpenGrandBox;

  const _MonthlyOraChallengeBanner({
    required this.monthly,
    required this.gems,
    required this.hearts,
    required this.maxHearts,
    required this.onOpenGrandBox,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF1F1638), Color(0xFF18181B), Color(0xFF27272A)],
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
        ),
        borderRadius: BorderRadius.circular(26),
        border: Border.all(
          color: const Color(0xFFA855F7).withValues(alpha: 0.36),
          width: 1.4,
        ),
        boxShadow: const [
          BoxShadow(color: Color(0xFF09090B), offset: Offset(0, 4)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      monthly.titleFa,
                      style: context.tt.headlineSmall?.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: [
                        _DarkHeroChip(
                          icon: Icons.schedule_rounded,
                          text: '${monthly.daysRemaining} روز مانده',
                          iconColor: const Color(0xFFC084FC),
                        ),
                        _DarkHeroChip(
                          text: '$gems 💎',
                        ),
                        _DarkHeroChip(
                          text: hearts < 0 ? '∞ ❤️' : '$hearts/$maxHearts ❤️',
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Container(
                width: 82,
                height: 82,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: const Color(0xFF2E1E52).withValues(alpha: 0.72),
                  border: Border.all(
                    color: const Color(0xFFC084FC).withValues(alpha: 0.55),
                    width: 2.0,
                  ),
                ),
                child: const Center(
                  child: AnimatedPolandPanda(
                    mood: PandaMood.happyFloat,
                    size: 68,
                    forceDarkSurface: true,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          // Recessed dark monthly progress card (Mestra signature style)
          Container(
            padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
            decoration: BoxDecoration(
              color: const Color(0xFF09090B).withValues(alpha: 0.74),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.08),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'کسب ${monthly.targetPoints} امتیاز مأموریت',
                            style: context.tt.titleSmall?.copyWith(
                              color: Colors.white,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 9),
                          Stack(
                            alignment: Alignment.center,
                            children: [
                              DuolingoProgressBar(
                                progress: monthly.progress,
                                color: monthly.isCompleted
                                    ? PolandColors.duoGold
                                    : const Color(0xFFA855F7),
                                trackColor: const Color(0xFF27272A),
                                height: 18,
                              ),
                              Text(
                                '${monthly.pointsEarned} / ${monthly.targetPoints}',
                                style: context.tt.labelSmall?.copyWith(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    QuestBoxBadge(
                      tier: QuestBoxTier.monthlyGrand,
                      isReadyToOpen: monthly.canClaimGrandBox,
                      isOpened: monthly.grandBoxClaimed,
                      size: 50,
                      onTap: monthly.canClaimGrandBox ? onOpenGrandBox : null,
                    ),
                  ],
                ),
                if (monthly.canClaimGrandBox) ...[
                  const SizedBox(height: 12),
                  TactileButton(
                    text: 'باز کردن جعبه بزرگ ماهانه (+${QuestBoxTier.monthlyGrand.rewardGems} الماس) 💎',
                    height: 44,
                    backgroundColor: PolandColors.duoGold,
                    shadowColor: PolandColors.duoGoldShadow,
                    textColor: const Color(0xFF2B1D00),
                    onPressed: onOpenGrandBox,
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _DarkHeroChip extends StatelessWidget {
  final IconData? icon;
  final String text;
  final Color? iconColor;

  const _DarkHeroChip({
    this.icon,
    required this.text,
    this.iconColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.white.withValues(alpha: 0.10)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 13, color: iconColor ?? Colors.white70),
            const SizedBox(width: 4),
          ],
          Text(
            text,
            style: context.tt.labelSmall?.copyWith(
              color: Colors.white.withValues(alpha: 0.94),
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}

class _DailyQuestTierRow extends StatelessWidget {
  final DailyQuestEntity quest;
  final VoidCallback onOpenBox;

  const _DailyQuestTierRow({
    required this.quest,
    required this.onOpenBox,
  });

  @override
  Widget build(BuildContext context) {
    final tier = QuestBoxTier.fromQuest(quest);
    final pct = quest.targetCount == 0
        ? 0.0
        : (quest.currentCount / quest.targetCount).clamp(0.0, 1.0);
    final done = quest.currentCount >= quest.targetCount;
    final canOpen = done && !quest.claimed;
    final tierPrimary = Color(tier.primaryHex);
    final tierShadow = Color(tier.shadowHex);
    final tierHighlight = Color(tier.highlightHex);
    final isGold = tier == QuestBoxTier.radiantGold;

    return HalftoneDotRippleOverlay(
      triggerKey: quest.claimed,
      origin: Alignment.centerLeft,
      borderRadius: BorderRadius.circular(18),
      palette: HalftoneWavePalette.amberVictory,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 15, 16, 15),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        quest.titleFa,
                        style: context.tt.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Wrap(
                        spacing: 8,
                        runSpacing: 2,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(
                            '${tier.titleFa} • +${quest.rewardGems} 💎',
                            style: context.tt.labelSmall?.copyWith(
                              color: context.isDark ? tierHighlight : tierShadow,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          Text(
                            '• +${tier.questPoints} امتیاز ماهانه',
                            style: context.tt.labelSmall?.copyWith(
                              color: context.cs.onSurfaceVariant,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Stack(
                        alignment: Alignment.center,
                        children: [
                          DuolingoProgressBar(
                            progress: pct,
                            color: done ? tierPrimary : const Color(0xFFA855F7),
                            height: 19,
                          ),
                          Text(
                            '${quest.currentCount} / ${quest.targetCount}',
                            style: context.tt.labelSmall?.copyWith(
                              color: pct > 0.45 ? Colors.white : context.cs.onSurface,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 14),
                QuestBoxBadge(
                  tier: tier,
                  isReadyToOpen: canOpen,
                  isOpened: quest.claimed,
                  size: 56,
                  onTap: canOpen ? onOpenBox : null,
                ),
              ],
            ),
            if (done) ...[
              const SizedBox(height: 12),
              TactileButton(
                text: quest.claimed
                    ? 'جعبه باز شد ✅ (+${quest.rewardGems} 💎)'
                    : 'باز کردن ${tier.titleFa} (+${quest.rewardGems} الماس) 💎',
                height: 43,
                backgroundColor: quest.claimed ? context.polandColors.border : tierPrimary,
                shadowColor:
                    quest.claimed ? context.polandColors.borderShadow : tierShadow,
                textColor: quest.claimed
                    ? context.polandColors.onMuted
                    : (isGold ? const Color(0xFF2B1D00) : Colors.white),
                onPressed: quest.claimed ? null : onOpenBox,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
