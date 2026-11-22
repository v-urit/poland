import 'package:flutter/material.dart';
import 'panda/panda_mood_renderers.dart';

enum PandaMood {
  eatingBamboo('پاندا در حال خوردن بامبو', 'bamboo'),
  noHappy('پاندای ناراحت با کلاه', 'grumpy'),
  coolSunglasses('پاندای باحال با عینک آفتابی و هودی', 'cool'),
  chillGaming('پاندای ریلکس لم‌داده روی بالش با گوشی', 'gaming'),
  kungFu('پاندای کونگ‌فوکار آماده چالش', 'kungfu'),
  peekingCurious('پاندای کنجکاو با کلاه', 'peeking'),
  happyJump('پاندای خوشحال در حال جشن گرفتن', 'happy');

  final String descriptionFa;
  final String poseId;

  const PandaMood(this.descriptionFa, this.poseId);

  static PandaMood fromPoseId(String poseId) {
    for (final m in PandaMood.values) {
      if (m.poseId == poseId) return m;
    }
    return PandaMood.eatingBamboo;
  }

  int get actionDurationMs => switch (this) {
        PandaMood.eatingBamboo => 960,
        PandaMood.noHappy => 1850,
        PandaMood.coolSunglasses => 2600,
        PandaMood.chillGaming => 580,
        PandaMood.kungFu => 1900,
        PandaMood.peekingCurious => 3600,
        PandaMood.happyJump => 880,
      };
}

/// Articulated Duolingo-grade 60fps skeletal vector mascot for Poland Panda.
/// Exact 1-to-1 Flutter port of AnimatedPolandPanda.kt with 5 independent C∞ phase clocks.
class AnimatedPolandPanda extends StatefulWidget {
  final PandaMood mood;
  final double size;
  final bool useIllustratedAsset;

  const AnimatedPolandPanda({
    super.key,
    required this.mood,
    this.size = 140,
    this.useIllustratedAsset = false,
  });

  @override
  State<AnimatedPolandPanda> createState() => _AnimatedPolandPandaState();
}

class _AnimatedPolandPandaState extends State<AnimatedPolandPanda>
    with TickerProviderStateMixin {
  late final AnimationController _breatheCtrl;
  late AnimationController _actionCtrl;
  late final AnimationController _secondaryCtrl;
  late final AnimationController _blinkCtrl;
  late final AnimationController _particleCtrl;
  late final Animation<double> _blinkAnim;

  @override
  void initState() {
    super.initState();
    _breatheCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3600),
    )..repeat();

    _actionCtrl = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: widget.mood.actionDurationMs),
    )..repeat();

    _secondaryCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 5300),
    )..repeat();

    _blinkCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3600),
    )..repeat();

    _blinkAnim = TweenSequence<double>([
      TweenSequenceItem(tween: ConstantTween(0.0), weight: 3050),
      TweenSequenceItem(tween: Tween(begin: 0.0, end: 1.0), weight: 100),
      TweenSequenceItem(tween: Tween(begin: 1.0, end: 0.0), weight: 120),
      TweenSequenceItem(tween: ConstantTween(0.0), weight: 330),
    ]).animate(_blinkCtrl);

    _particleCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2800),
    )..repeat();
  }

  @override
  void didUpdateWidget(covariant AnimatedPolandPanda oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.mood != widget.mood) {
      _actionCtrl.duration = Duration(milliseconds: widget.mood.actionDurationMs);
      _actionCtrl
        ..reset()
        ..repeat();
    }
  }

  @override
  void dispose() {
    _breatheCtrl.dispose();
    _actionCtrl.dispose();
    _secondaryCtrl.dispose();
    _blinkCtrl.dispose();
    _particleCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: widget.mood.descriptionFa,
      child: SizedBox(
        width: widget.size,
        height: widget.size,
        child: AnimatedBuilder(
          animation: Listenable.merge([
            _breatheCtrl,
            _actionCtrl,
            _secondaryCtrl,
            _blinkCtrl,
            _particleCtrl,
          ]),
          builder: (_, __) {
            final rig = PandaRigState(
              breathe: _breatheCtrl.value,
              action: _actionCtrl.value,
              secondary: _secondaryCtrl.value,
              blink: _blinkAnim.value,
              particle: _particleCtrl.value,
            );
            return CustomPaint(
              painter: _PolandPandaPainter(mood: widget.mood, rig: rig),
            );
          },
        ),
      ),
    );
  }
}

class _PolandPandaPainter extends CustomPainter {
  final PandaMood mood;
  final PandaRigState rig;

  const _PolandPandaPainter({required this.mood, required this.rig});

  @override
  void paint(Canvas canvas, Size size) {
    switch (mood) {
      case PandaMood.eatingBamboo:
        drawEatingBambooPanda(canvas, size, rig);
        break;
      case PandaMood.noHappy:
        drawNoHappyPanda(canvas, size, rig);
        break;
      case PandaMood.coolSunglasses:
        drawCoolSunglassesPanda(canvas, size, rig);
        break;
      case PandaMood.chillGaming:
        drawChillGamingPanda(canvas, size, rig);
        break;
      case PandaMood.kungFu:
        drawKungFuPanda(canvas, size, rig);
        break;
      case PandaMood.peekingCurious:
        drawPeekingCuriousPanda(canvas, size, rig);
        break;
      case PandaMood.happyJump:
        drawHappyJumpPanda(canvas, size, rig);
        break;
    }
  }

  @override
  bool shouldRepaint(covariant _PolandPandaPainter oldDelegate) => true;
}
