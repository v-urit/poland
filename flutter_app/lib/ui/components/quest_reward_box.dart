import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../data/models/quest_models.dart';
import '../../system/audio_feedback_manager.dart';
import '../theme/poland_colors.dart';

/// A domed treasure chest, drawn at the same scale on the path and receipt.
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
          painter: _TreasureChestPainter(tier, isOpened ? 1 : 0, locked: isLocked, ready: isReadyToOpen),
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

class _TreasureChestPainter extends CustomPainter {
  final QuestBoxTier tier;
  final double opened;
  final bool locked, ready;
  const _TreasureChestPainter(this.tier, this.opened, {this.locked = false, this.ready = false});

  static const finishes = [
    Color(0xffbb6833), Color(0xff246cb0), Color(0xff8355b6),
    Color(0xffb4452f), Color(0xff198174),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 120, size.height / 120);
    const night = Color(0xff171629);
    const gold = Color(0xffe6aa49);
    const pale = Color(0xffffebac);
    const bronze = Color(0xff844821);
    final wood = locked ? Color.lerp(finishes[tier.index], night, .42)! : finishes[tier.index];
    final dark = Color.lerp(wood, night, .62)!;
    final highlight = Color.lerp(wood, Colors.white, .34)!;
    final trim = locked ? const [Color(0xffc7c9cd),Color(0xff858896),Color(0xff515463)]
        : const [pale, gold, bronze];
    Paint gradient(Rect box, List<Color> colors, {bool across = false}) => Paint()
      ..shader = LinearGradient(
        begin: across ? Alignment.centerLeft : Alignment.topCenter,
        end: across ? Alignment.centerRight : Alignment.bottomCenter,
        colors: colors,
      ).createShader(box);
    void panel(double x,double y,double w,double h,double r,List<Color> colors,{bool across=false}) {
      final rect = Rect.fromLTWH(x,y,w,h);
      canvas.drawRRect(RRect.fromRectAndRadius(rect,Radius.circular(r)),
          gradient(rect,colors,across:across));
    }
    void jewel(double x, double y, double radius, Color color) {
      final facet = Path()..moveTo(x-radius,y)..lineTo(x-radius*.54,y-radius*.65)
        ..lineTo(x+radius*.54,y-radius*.65)..lineTo(x+radius,y)
        ..lineTo(x,y+radius)..close();
      canvas.drawPath(facet,gradient(facet.getBounds(),[Colors.white,color,Color.lerp(color,night,.52)!]));
      canvas.drawPath(Path()..moveTo(x-radius,y)..lineTo(x,y+radius)
        ..lineTo(x-radius*.34,y)..close(),Paint()..color = Colors.white38);
    }
    final t = opened;
    // The barrel lid recedes toward the rear hinge. No handle or exterior strap.
    canvas.save();
    canvas.translate(0, -19*t);
    final dome = Path()..moveTo(9,60)..lineTo(9,47)
      ..quadraticBezierTo(10,21,34,21)..lineTo(86,21)
      ..quadraticBezierTo(110,21,111,47)..lineTo(111,60)..close();
    canvas.drawPath(dome,gradient(dome.getBounds(),[highlight,wood,dark]));
    canvas.clipPath(dome);
    for (final y in [35.0,46.0]) {
      panel(8,y,104,2,0,[dark,wood]);
    }
    for (final x in [9.0,94.0]) {
      panel(x,20,17,40,1,trim);
    }
    panel(22,21,76,3,1,[trim.first,trim[1]]);
    if (t > 0) panel(18,55-27*t,84,29*t,7,[night,dark]);
    canvas.restore();
    panel(11,56,98,50,8,[wood,dark,night]);
    panel(15,60,90,40,4,[wood,dark]);
    for (final y in [73.0,86.0]) {
      panel(17,y,86,2,0,[night,wood]);
    }
    for (final x in [12.0,96.0]) {
      panel(x,61,12,41,2,trim,across:true);
    }
    panel(9,96,102,9,4,trim);
    if (t > 0) {
      canvas.save();
      canvas.clipRect(const Rect.fromLTRB(5,0,115,60));
      canvas.translate(0,30*(1-t));
      for (final x in [29.0,45.0,76.0,89.0]) {
        panel(x-10,46+(x%7),20,20,10,trim);
      }
      jewel(60,40,17,const Color(0xff52c8ea));
      jewel(37,49,10,const Color(0xff91ddc7));
      jewel(83,49,10,const Color(0xffad98fc));
      canvas.restore();
    }
    panel(6,54,108,10,3,trim);
    panel(6,50-19*t,108,6,2,trim);
    for (final x in [18.0,102.0]) {
      for (final y in [59.0,100.0]) {
        canvas.drawCircle(Offset(x,y),2.1,Paint()..color=trim.last);
      }
    }
    panel(44,51,32,31,8,[bronze,night]);
    panel(45,50,30,29,7,trim);
    if (locked) {
      canvas.drawCircle(const Offset(60,61),5,Paint()..color=night);
      panel(57,61,6,11,2,[night,night]);
    } else {
      panel(49,54,22,20,5,[dark,night]);
      jewel(60,63,9,ready || t > 0 ? const Color(0xff64e2f4) : highlight);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_TreasureChestPainter old) => old.tier != tier || old.opened != opened ||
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
                  painter: _TreasureChestPainter(widget.tier, value),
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
    final tint = Color.lerp(_TreasureChestPainter.finishes[tier.index], colors.onSurface, .46)!;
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
