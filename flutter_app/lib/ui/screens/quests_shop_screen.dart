import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../data/curriculum/curriculum_repository.dart';
import '../../viewmodel/poland_controller.dart';
import '../components/animated_poland_panda.dart';
import '../components/tactile_components.dart';
import '../theme/poland_colors.dart';

class QuestsShopScreen extends StatelessWidget {
  const QuestsShopScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final ctrl = context.watch<PolandController>();
    final offers = CurriculumRepository.shopOffers;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
      children: [
        // Monthly Hero Banner
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFF18181B), Color(0xFF27272A)],
              begin: Alignment.topRight,
              end: Alignment.bottomLeft,
            ),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.10),
              width: 1.0,
            ),
            boxShadow: const [
              BoxShadow(color: Color(0xFF09090B), offset: Offset(0, 4)),
            ],
          ),
          child: Row(
            children: [
              const AnimatedPolandPanda(
                mood: PandaMood.eatingBamboo,
                size: 84,
                forceDarkSurface: true,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'ماموریت‌ها و فروشگاه الماس 💎',
                      style: context.tt.titleLarge?.copyWith(color: Colors.white),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'موجودی الماس: ${ctrl.profile.gems} عدد  •  جان: ${ctrl.profile.hearts}/${ctrl.profile.maxHearts}',
                      style: context.tt.bodySmall?.copyWith(
                        color: Colors.white.withValues(alpha: 0.92),
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 22),
        Text('ماموریت‌های امروز 🎯', style: context.tt.titleLarge),
        const SizedBox(height: 10),

        for (final q in ctrl.dailyQuests) ...[
          Builder(builder: (context) {
            final pct = q.targetCount == 0 ? 0.0 : (q.currentCount / q.targetCount).clamp(0.0, 1.0);
            final done = q.currentCount >= q.targetCount;
            return Container(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: context.cs.surface,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: done && !q.claimed ? PolandColors.duoGold : context.polandColors.border,
                  width: done && !q.claimed ? 2.2 : 1.5,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(q.titleFa, style: context.tt.titleMedium),
                            Text(q.subtitleFa, style: context.tt.bodySmall),
                          ],
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                        decoration: BoxDecoration(
                          color: context.polandColors.idleTint,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          '+${q.rewardGems} 💎',
                          style: context.tt.labelMedium?.copyWith(
                            color: context.polandColors.idleInk,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: DuolingoProgressBar(
                          progress: pct,
                          color: done ? PolandColors.duoGold : context.cs.primary,
                          height: 12,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Text('${q.currentCount}/${q.targetCount}', style: context.tt.labelSmall),
                    ],
                  ),
                  if (done) ...[
                    const SizedBox(height: 12),
                    TactileButton(
                      text: q.claimed ? 'پاداش دریافت شد ✅' : 'دریافت صندوقچه (+${q.rewardGems} الماس) 🎁',
                      height: 44,
                      backgroundColor: q.claimed ? context.polandColors.border : PolandColors.duoGold,
                      shadowColor:
                          q.claimed ? context.polandColors.borderShadow : PolandColors.duoGoldShadow,
                      textColor: q.claimed ? context.polandColors.onMuted : const Color(0xFF3C2D00),
                      onPressed: q.claimed ? null : () => ctrl.claimQuest(q.id),
                    ),
                  ],
                ],
              ),
            );
          }),
        ],

        // Free Heart Recovery Card (Strictly once per calendar day per account)
        const SizedBox(height: 10),
        Builder(builder: (context) {
          final canRecover = ctrl.canUseFreeHeartRecoveryToday;
          return Container(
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
                  size: 38,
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
          );
        }),

        const SizedBox(height: 22),
        Text('فروشگاه الماس 🛒', style: context.tt.titleLarge),
        const SizedBox(height: 10),

        for (final offer in offers) ...[
          Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: context.cs.surface,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: context.polandColors.border, width: 1.5),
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
                  text: '${offer.costGems} 🎋',
                  height: 42,
                  backgroundColor: context.cs.primary,
                  shadowColor: context.isDark
                      ? const Color(0xFFD4D4D8)
                      : const Color(0xFF09090B),
                  textColor: context.cs.onPrimary,
                  onPressed: () => ctrl.buyOffer(offer),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}
