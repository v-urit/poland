import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart' show Ticker;
import 'ora/ora_liquid_field.dart';
import 'ora/ora_orb_renderer.dart';
import 'panda/panda_mood_renderers.dart';

export 'ora/ora_liquid_field.dart' show OraVoiceDrive;

/// Semantic alias for Ora (اُرا) companion moods while preserving compatibility.
typedef OraMood = PandaMood;

/// Semantic alias for the animated Ora (اُرا) companion widget.
typedef AnimatedOraCompanion = AnimatedPolandPanda;

enum PandaMood {
  eatingBamboo('اُرا آرام و آماده', 'bamboo'),
  thinking('اُرا در حال فکر کردن', 'thinking'),
  speaking('اُرا در حال صحبت کردن', 'speaking'),
  listening('اُرا در حال گوش دادن', 'listening'),
  approvingNod('اُرا در حال تأیید', 'approving'),
  disapprovingShake('اُرا در حال نه گفتن', 'disapproving'),
  happyJump('اُرا خوشحال (پرشی)', 'happy'),
  happyNod('اُرا خوشحال (تأیید پرانرژی)', 'happy_nod'),
  happyWiggle('اُرا خوشحال (ریتمیک)', 'happy_wiggle'),
  happyBounceDouble('اُرا خوشحال (دوضرب)', 'happy_double'),
  happySpinCheer('اُرا خوشحال (چرخشی)', 'happy_spin'),
  happyFloat('اُرا خوشحال (سبک و درخشان)', 'happy_float'),
  happyPeekCheer('اُرا خوشحال (پرانرژی)', 'happy_pop'),
  sadSigh('اُرا دلجویانه (آه آرام)', 'sad_sigh'),
  sadDroop('اُرا دلجویانه (سر به زیر)', 'sad_droop'),
  sadWobble('اُرا دلجویانه (تردید)', 'sad_wobble'),
  sadShrink('اُرا دلجویانه (خجالتی)', 'sad_shrink'),
  noHappy('اُرا ناراحت و همدل', 'grumpy'),
  peekingCurious('اُرا کنجکاو', 'peeking'),
  kungFu('اُرا متمرکز و مصمم', 'kungfu'),
  coolSunglasses('اُرا باوقار و مطمئن', 'cool'),
  chillGaming('اُرا در ریتم و آرامش', 'gaming'),
  surprised('اُرا شگفت‌زده', 'surprised'),
  sleeping('اُرا در حال استراحت', 'sleeping');

  final String descriptionFa;
  final String poseId;

  const PandaMood(this.descriptionFa, this.poseId);

  /// All distinct joyful celebration moods randomly cycled at lesson completion.
  static const List<PandaMood> celebrationMoods = <PandaMood>[
    PandaMood.happyJump,
    PandaMood.happyNod,
    PandaMood.happyWiggle,
    PandaMood.happyBounceDouble,
    PandaMood.happySpinCheer,
    PandaMood.happyFloat,
    PandaMood.happyPeekCheer,
  ];

  /// All distinct empathetic / reverse moods randomly cycled on setbacks (out of hearts / timeout).
  static const List<PandaMood> defeatMoods = <PandaMood>[
    PandaMood.disapprovingShake,
    PandaMood.sadSigh,
    PandaMood.sadDroop,
    PandaMood.sadWobble,
    PandaMood.sadShrink,
  ];

  bool get isCelebration => celebrationMoods.contains(this);

  bool get isDefeat => defeatMoods.contains(this) || this == PandaMood.noHappy;

  /// Reactions play ONCE naturally and then settle into calm, living breathing
  /// instead of bobbing/jumping/shaking in an unnatural infinite loop.
  bool get isOneShotReaction =>
      this == PandaMood.approvingNod ||
      this == PandaMood.surprised ||
      isCelebration ||
      isDefeat;

  static PandaMood pickCelebrationMood(int seed) {
    return celebrationMoods[seed.abs() % celebrationMoods.length];
  }

  static PandaMood pickDefeatMood(int seed) {
    return defeatMoods[seed.abs() % defeatMoods.length];
  }

  static PandaMood fromPoseId(String poseId) {
    for (final m in PandaMood.values) {
      if (m.poseId == poseId) return m;
    }
    return PandaMood.eatingBamboo;
  }

  int get actionDurationMs => switch (this) {
        PandaMood.eatingBamboo => 4600,
        PandaMood.thinking => 5200,
        PandaMood.speaking => 2600,
        PandaMood.listening => 3600,
        PandaMood.approvingNod => 1900,
        PandaMood.disapprovingShake => 1950,
        PandaMood.happyJump => 1950,
        PandaMood.happyNod => 2000,
        PandaMood.happyWiggle => 2250,
        PandaMood.happyBounceDouble => 2150,
        PandaMood.happySpinCheer => 2350,
        PandaMood.happyFloat => 2450,
        PandaMood.happyPeekCheer => 2100,
        PandaMood.sadSigh => 2350,
        PandaMood.sadDroop => 2200,
        PandaMood.sadWobble => 2250,
        PandaMood.sadShrink => 2250,
        PandaMood.noHappy => 2100,
        PandaMood.peekingCurious => 5400,
        PandaMood.kungFu => 3800,
        PandaMood.coolSunglasses => 4800,
        PandaMood.chillGaming => 3400,
        PandaMood.surprised => 1750,
        PandaMood.sleeping => 6200,
      };
}

/// Sculptural 60fps 3D living companion orb — **Ora (اُرا)** — with organic 2.5D
/// soft-body physics and natural one-shot expressive reactions that settle into calm life.
class AnimatedPolandPanda extends StatefulWidget {
  final PandaMood mood;
  final double size;
  final bool useIllustratedAsset;
  final bool? forceDarkSurface;

  /// Optional real-time Voice-AI audio telemetry (mic / TTS / Gemini Live bands).
  /// When provided, Ora's 3D liquid surface harmonics and outer fluid membrane respond
  /// directly to live vocal amplitude & frequency bands while preserving all emotions.
  final OraVoiceDrive? voiceDrive;

  const AnimatedPolandPanda({
    super.key,
    required this.mood,
    this.size = 140,
    this.useIllustratedAsset = false,
    this.forceDarkSurface,
    this.voiceDrive,
  });

  @override
  State<AnimatedPolandPanda> createState() => _AnimatedPolandPandaState();
}

class _AnimatedPolandPandaState extends State<AnimatedPolandPanda>
    with SingleTickerProviderStateMixin {
  final _time = ValueNotifier<Duration>(Duration.zero);
  late final Ticker _ticker;
  Duration _resumeAt = Duration.zero;
  Duration _actionStart = Duration.zero;
  bool _reduceMotion = false;

  @override
  void initState() {
    super.initState();
    _ticker = createTicker((elapsed) => _time.value = _resumeAt + elapsed);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = MediaQuery.disableAnimationsOf(context);
    final visible = TickerMode.of(context);
    if (_reduceMotion || !visible) {
      _ticker.stop();
    } else if (!_ticker.isActive) {
      _resumeAt = _time.value;
      _ticker.start();
    }
  }

  @override
  void didUpdateWidget(covariant AnimatedPolandPanda oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.mood != widget.mood) _actionStart = _time.value;
  }

  @override
  void dispose() {
    _ticker.dispose();
    _time.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = widget.forceDarkSurface ?? Theme.of(context).brightness == Brightness.dark;
    final orb = Semantics(
      label: widget.mood.descriptionFa,
      image: true,
      child: RepaintBoundary(
        child: SizedBox.square(
          dimension: widget.size,
          child: CustomPaint(
            painter: _LiveOraPainter(
              clock: _time,
              mood: widget.mood,
              actionStart: _actionStart,
              reduced: _reduceMotion,
              isDark: isDark,
              voiceDrive: widget.voiceDrive,
            ),
          ),
        ),
      ),
    );
    if (!widget.mood.isOneShotReaction || _reduceMotion) return orb;
    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onTap: () => setState(() => _actionStart = _time.value),
      child: orb,
    );
  }
}

/// One frame clock feeds all motion channels directly into paint. Breathing,
/// blinking and glints keep their phase when a new reaction begins.
class _LiveOraPainter extends CustomPainter {
  final ValueNotifier<Duration> clock;
  final Duration actionStart;
  final PandaMood mood;
  final bool reduced;
  final bool isDark;
  final OraVoiceDrive? voiceDrive;

  _LiveOraPainter({
    required this.clock,
    required this.actionStart,
    required this.mood,
    required this.reduced,
    required this.isDark,
    required this.voiceDrive,
  }) : super(repaint: clock);

  @override
  void paint(Canvas canvas, Size size) {
    final ms = clock.value.inMicroseconds / 1000.0;
    final actionMs = (clock.value - actionStart).inMicroseconds / 1000.0;
    double phase(int period) => (ms % period) / period;
    final blinkMs = ms % 4800;
    final blink = blinkMs < 4120 || blinkMs >= 4380
        ? 0.0
        : blinkMs < 4235
            ? (blinkMs - 4120) / 115
            : (4380 - blinkMs) / 145;
    final gesture = actionMs / mood.actionDurationMs;
    final rig = reduced
        ? const PandaRigState(breathe: 0, action: 1, secondary: 0, blink: 0, particle: 0)
        : PandaRigState(
            breathe: phase(5400),
            action: mood.isOneShotReaction ? gesture.clamp(0.0, 1.0) : gesture % 1.0,
            secondary: phase(8400),
            blink: blink,
            particle: phase(4200),
          );
    OraOrbPainter(mood: mood, rig: rig, isDark: isDark, voiceDrive: voiceDrive)
        .paint(canvas, size);
  }

  @override
  bool shouldRepaint(_LiveOraPainter oldDelegate) =>
      oldDelegate.clock != clock ||
      oldDelegate.mood != mood ||
      oldDelegate.isDark != isDark ||
      oldDelegate.actionStart != actionStart ||
      oldDelegate.reduced != reduced ||
      oldDelegate.voiceDrive != voiceDrive;
}
