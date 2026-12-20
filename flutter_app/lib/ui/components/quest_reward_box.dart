import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../data/models/quest_models.dart';
import '../../system/audio_feedback_manager.dart';
import '../theme/poland_colors.dart';

/// A stitched travel case, drawn at the same scale on the path and receipt.
class QuestBoxBadge extends StatelessWidget {
  final QuestBoxTier tier;
  final bool isReadyToOpen;
  final bool isOpened;
  final bool isLocked;
  final double size;
  final VoidCallback? onTap;

  const QuestBoxBadge({
    super.key,
    required this.tier,
    this.isReadyToOpen = false,
    this.isOpened = false,
    this.isLocked = false,
    this.size = 56,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final status = isOpened ? 'دریافت شده' : isLocked ? 'قفل' : isReadyToOpen ? 'آماده' : 'در حال تکمیل';
    return Semantics(
      label: '${tier.titleFa}، $status',
      button: onTap != null,
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: CustomPaint(
          size: Size.square(size),
          painter: _CasePainter(tier, isOpened ? 1 : 0, locked: isLocked, ready: isReadyToOpen),
        ),
      ),
    );
  }
}

class PathRewardChestNode extends StatelessWidget {
  final PathRewardChestSpec chest;
  final bool isUnlocked;
  final bool isOpened;
  final VoidCallback onTap;

  const PathRewardChestNode({
    super.key,
    required this.chest,
    required this.isUnlocked,
    required this.isOpened,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isReady = isUnlocked && !isOpened;
    return GestureDetector(
      key: ValueKey('path_chest_${chest.id}'),
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (isReady) ...[
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
              margin: const EdgeInsets.only(bottom: 4),
              decoration: BoxDecoration(
                color: const Color(0xFFE9DFCF),
                borderRadius: BorderRadius.circular(10),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.22),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Text(
                'باز کردن',
                style: context.tt.labelSmall?.copyWith(
                  color: const Color(0xFF1F1300),
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
          ],
          QuestBoxBadge(
            tier: chest.tier,
            isReadyToOpen: isReady,
            isOpened: isOpened,
            isLocked: !isUnlocked && !isOpened,
            size: 74,
            onTap: onTap,
          ),
        ],
      ),
    );
  }
}

class _CasePainter extends CustomPainter {
  final QuestBoxTier tier;
  final double opened;
  final bool locked, ready;
  const _CasePainter(this.tier, this.opened, {this.locked = false, this.ready = false});

  static const finishes = [
    Color(0xff9a6045), Color(0xff376179), Color(0xff73576e),
    Color(0xff916636), Color(0xff305f55),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 120, size.height / 120);
    final leather = locked
        ? Color.lerp(finishes[tier.index], const Color(0xff61666a), .55)!
        : finishes[tier.index];
    const ink = Color(0xff18191c);
    const linen = Color(0xfffff2da);
    final deep = Color.lerp(leather, ink, .63)!;
    final grain = Color.lerp(leather, linen, .26)!;
    final brass = locked || tier == QuestBoxTier.sapphire
        ? const Color(0xffbfc9cc) : const Color(0xffd5b17b);
    final metal = [linen, brass, Color.lerp(brass, ink, .36)!, brass];
    const top = Alignment.topCenter;
    const bottom = Alignment.bottomCenter;
    void block(double x, double y, double w, double h, double r, List<Color> colors) {
      final rect = Rect.fromLTWH(x, y, w, h);
      canvas.drawRRect(RRect.fromRectAndRadius(rect, Radius.circular(r)), Paint()
        ..shader = LinearGradient(begin: top, end: bottom, colors: colors).createShader(rect));
    }
    void line(double x, double y, double dx, double dy, Color color, double width) {
      canvas.drawLine(Offset(x,y), Offset(dx,dy), Paint()
        ..strokeCap = StrokeCap.round..strokeWidth = width..color = color);
    }
    final t = opened;
    // The lining and folded note stay behind the moving lid and front lip.
    block(8, 48, 104, 55, 14, [deep, ink]);
    block(9, 48, 102, 50, 12, [grain, leather, deep]);
    block(12, 47, 96, 20, 8, [ink, deep]);
    canvas.save();
    canvas.translate(0, -22 * t);
    block(39, 27, 42, 18, 8, [brass, deep]);
    block(44, 32, 32, 13, 5, [deep, ink]);
    block(45, 26, 30, 7, 3, [grain, leather, deep]);
    block(7, 36, 106, 31, 12, [grain, leather, deep]);
    block(9, 39, 102, 24, 10, [grain, leather]);
    if (t > 0) block(13, 62 - 19*t, 94, 20*t, 6, [deep, ink]);
    canvas.restore();
    if (t > 0) {
      canvas.save();
      canvas.translate(60, 67 - 26*t);
      canvas.rotate(-.08*t);
      block(-24, -6, 48, 35, 4, [linen, const Color(0xffd9c7aa)]);
      line(-6, 5, -2, 9, deep, 2.6);
      line(-2, 9, 7, 0, deep, 2.6);
      canvas.restore();
    }
    block(9, 62, 102, 38, 12, [leather, deep]);
    block(9, 62, 102, 5, 2, [deep, grain, leather]);
    for (final x in [18.0, 93.0]) {
      block(x, 65, 9, 34, 3, [deep, leather, deep]);
      block(x, 38 - 22*t, 9, 24, 3, [grain, leather, deep]);
      canvas.drawCircle(Offset(x+4.5, 89), 1.65, Paint()..color = brass);
    }
    if (size.width >= 90) {
      for (double x = 30; x < 90; x += 4) {
        line(x, 93, x+1.6, 93, grain.withValues(alpha: .64), .85);
        line(x, 43-22*t, x+1.6, 43-22*t, linen.withValues(alpha: .40), .85);
      }
    }
    block(48, 54-22*t, 24, 20, 5, [deep, ink]);
    block(49, 53-22*t, 22, 19, 5, metal);
    block(53, 58-22*t, 14, 8, 3, [deep, ink]);
    block(55, 59-22*t, 10, 4, 2, metal);
    if (t > 0) block(52, 65, 16, 5, 2, metal);
    if (ready && !locked && t == 0) {
      canvas.drawCircle(const Offset(103,37), 9, Paint()..color = deep);
      canvas.drawCircle(const Offset(103,37), 6, Paint()..color = linen);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_CasePainter old) => old.tier != tier || old.opened != opened ||
      old.locked != locked || old.ready != ready;
}

Future<void> showQuestRewardBoxDialog(
  BuildContext context, {
  required QuestBoxTier tier,
  required int rewardGems,
  required String questTitleFa,
}) async {
  HapticFeedback.selectionClick();
  AudioFeedbackManager.instance.playChestOpenFanfare();
  await showGeneralDialog<void>(
    context: context,
    barrierDismissible: false,
    barrierLabel: 'بستن پنجره جایزه',
    barrierColor: Colors.black.withValues(alpha: 0.78),
    transitionDuration: MediaQuery.disableAnimationsOf(context) ? Duration.zero : const Duration(milliseconds: 150),
    pageBuilder: (dialogContext, _, __) {
      return QuestRewardBoxOpeningDialog(
        tier: tier,
        rewardGems: rewardGems,
        questTitleFa: questTitleFa,
      );
    },
    transitionBuilder: (_, anim, __, child) {
      return FadeTransition(opacity: anim, child: child);
    },
  );
}

class QuestRewardBoxOpeningDialog extends StatefulWidget {
  final QuestBoxTier tier;
  final int rewardGems;
  final String questTitleFa;

  const QuestRewardBoxOpeningDialog({
    super.key,
    required this.tier,
    required this.rewardGems,
    required this.questTitleFa,
  });

  @override
  State<QuestRewardBoxOpeningDialog> createState() =>
      _QuestRewardBoxOpeningDialogState();
}

class _QuestRewardBoxOpeningDialogState extends State<QuestRewardBoxOpeningDialog> {
  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final type = Theme.of(context).textTheme;
    final reduced = MediaQuery.disableAnimationsOf(context);
    final amount = widget.rewardGems.toString().split('').map((d) => '۰۱۲۳۴۵۶۷۸۹'[int.parse(d)]).join();
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Dialog(
        backgroundColor: colors.surface,
        insetPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(26)),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 380),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Text(widget.tier.titleFa, style: type.titleMedium),
              const SizedBox(height: 6),
              Text(widget.questTitleFa, textAlign: TextAlign.center,
                style: type.bodyMedium?.copyWith(color: colors.onSurfaceVariant)),
              TweenAnimationBuilder<double>(
                tween: Tween(begin: 0.0, end: 1.0),
                duration: reduced ? Duration.zero : const Duration(milliseconds: 520),
                curve: Curves.easeOutCubic,
                builder: (_, value, __) => CustomPaint(
                  key: const Key('chest_opening_hero_canvas'),
                  painter: _CasePainter(widget.tier, value),
                  size: Size.square((MediaQuery.sizeOf(context).height * .22).clamp(100.0, 178.0)),
                ),
              ),
              Semantics(
                liveRegion: true,
                child: Text('$amount الماس', key: const Key('chest_reward_amount_pill'),
                  textAlign: TextAlign.center,
                  style: type.headlineMedium?.copyWith(fontWeight: FontWeight.w800)),
              ),
              const SizedBox(height: 4),
              Text('به موجودی‌ات اضافه شد', style: type.bodyMedium?.copyWith(color: colors.onSurfaceVariant)),
              const SizedBox(height: 24),
              SizedBox(width: double.infinity, child: FilledButton(
                key: const Key('chest_opening_collect_cta'),
                style: FilledButton.styleFrom(minimumSize: const Size(0, 48)),
                onPressed: () => Navigator.of(context).maybePop(),
                child: const Text('ادامه'),
              )),
            ]),
          ),
        ),
      ),
    );
  }
}

/// Keep the shop and post-lesson view consistent, including hidden rewards.
class DailyGoalRow extends StatelessWidget {
  final QuestBoxTier tier;
  final String title;
  final int count, target, gems;
  final double progress;
  final bool claimed;
  final VoidCallback? open;

  const DailyGoalRow({super.key, required this.tier, required this.title,
    required this.count, required this.target, required this.gems,
    required this.progress, required this.claimed, required this.open});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final tint = Color.lerp(_CasePainter.finishes[tier.index], colors.onSurface, .46)!;
    final action = open != null;
    final label = claimed ? '$gems الماس دریافت شد' : tier.rangeFa;
    return Material(
      color: action ? tint.withValues(alpha: .07) : Colors.transparent,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: open,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
          child: Row(children: [
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title, style: Theme.of(context).textTheme.titleSmall),
              const SizedBox(height: 9),
              Row(children: [
                Expanded(child: LinearProgressIndicator(value: progress, color: tint,
                  minHeight: 5, borderRadius: BorderRadius.circular(4),
                  backgroundColor: colors.onSurface.withValues(alpha: .09))),
                const SizedBox(width: 10),
                Text('$count / $target', textDirection: TextDirection.ltr,
                  style: Theme.of(context).textTheme.labelSmall),
              ]),
              const SizedBox(height: 8),
              Text(action ? 'باز کردن صندوق  ·  $label' : label,
                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  color: action ? tint : colors.onSurfaceVariant)),
              if (!claimed && !action && count > 0)
                Text('تا اینجا $gems الماس در صندوق', style: Theme.of(context).textTheme.labelSmall),
              if (!claimed) Text('${tier.questPoints} امتیاز ماهانه',
                style: Theme.of(context).textTheme.labelSmall),
            ])),
            const SizedBox(width: 10),
            QuestBoxBadge(tier: tier, size: 56, isOpened: claimed, isReadyToOpen: action, isLocked: !action && !claimed),
          ]),
        ),
      ),
    );
  }
}
