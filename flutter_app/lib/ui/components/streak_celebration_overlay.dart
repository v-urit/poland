import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../data/models/models.dart';
import '../../system/audio_feedback_manager.dart';
import '../theme/poland_colors.dart';
import 'animated_poland_panda.dart';
import 'tactile_components.dart';

/// Full-screen Streak Ignition Celebration Overlay for Mestra (مِسترا).
///
/// Triggered strictly on:
/// - Day 1 start (`dayOneStart`)
/// - Returning after a Streak Freeze (`freezeSaved` / یخ‌زدگی)
/// - Returning after a missed-day break (`comebackAfterBreak`)
///
/// Choreographed 5-stage sequence:
/// - Stage 0 (Pre-Ignite): Minimal dark flame silhouette + warm aura + pulsing
///   molten yellow/white inner ember + floating sparks + "برای روشن کردن زنجیره‌ات بکش بالا!".
///   Dragging upward stretches and lifts the ember until it ignites (tap also works).
/// - Stage 1 (0.00..0.28): Swirling teardrop whip + sweeping curved golden-orange
///   flame ribbons + 4-point diamond sparkles + muted gray previous counter (`۰`).
/// - Stage 2 (0.28..0.48): Ribbons coalesce into a plump blazing animated flame on
///   a warm oval base shadow + rising pill embers; counter pops from gray `۰` to vibrant orange `۱`.
/// - Stage 3 (0.48..0.68): Crisp outlined speech bubble appears above the flame,
///   Ora (اُرا) springs in beside the flame, and "روز زنجیره" fades in beneath the number.
/// - Stage 4 (0.68..0.88): Clean borderless 7-day Persian week row (`ش ی د س چ پ ج`)
///   fades in, and today's orange checkmark circle drops & bounces from above into its slot.
/// - Stage 5 (0.86..1.00): Bottom tactile CTA ("تا فردا می‌بینمت!") + widget icon button reveal.
class StreakCelebrationOverlay extends StatefulWidget {
  final StreakCelebrationEvent event;
  final VoidCallback onDismiss;
  final VoidCallback? onOpenWidgetPromo;
  final bool showWidgetShortcut;

  const StreakCelebrationOverlay({
    super.key,
    required this.event,
    required this.onDismiss,
    this.onOpenWidgetPromo,
    this.showWidgetShortcut = true,
  });

  @override
  State<StreakCelebrationOverlay> createState() => _StreakCelebrationOverlayState();
}

class _StreakCelebrationOverlayState extends State<StreakCelebrationOverlay>
    with TickerProviderStateMixin {
  late bool _ignited;
  double _dragUpProgress = 0.0;

  late final AnimationController _ambientCtrl;
  late final AnimationController _timelineCtrl;

  @override
  void initState() {
    super.initState();
    _ignited = !widget.event.requiresInteractiveIgnition;

    _ambientCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1900),
    )..repeat(reverse: true);

    _timelineCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3200),
    );

    if (_ignited) {
      _timelineCtrl.forward();
    }
  }

  @override
  void dispose() {
    _ambientCtrl.dispose();
    _timelineCtrl.dispose();
    super.dispose();
  }

  void _triggerIgnition() {
    if (_ignited) return;
    HapticFeedback.heavyImpact();
    AudioFeedbackManager.instance.playStreakIgnite();
    setState(() {
      _ignited = true;
      _dragUpProgress = 1.0;
    });
    _timelineCtrl.forward(from: 0.0);
  }

  double _interval(double value, double begin, double end) {
    if (value <= begin) return 0.0;
    if (value >= end) return 1.0;
    return ((value - begin) / (end - begin)).clamp(0.0, 1.0);
  }

  String _toPersianDigits(int value) {
    const en = '0123456789';
    const fa = '۰۱۲۳۴۵۶۷۸۹';
    final raw = value.toString();
    final sb = StringBuffer();
    for (var i = 0; i < raw.length; i++) {
      final idx = en.indexOf(raw[i]);
      sb.write(idx >= 0 ? fa[idx] : raw[i]);
    }
    return sb.toString();
  }

  String _preIgnitePromptFa() {
    switch (widget.event.kind) {
      case StreakCelebrationKind.dayOneStart:
        return 'برای روشن کردن\nزنجیره‌ات بکش بالا!';
      case StreakCelebrationKind.freezeSaved:
        return 'یخ محافظت نجاتت داد!\nبرای روشن کردن شعله بکش بالا';
      case StreakCelebrationKind.comebackAfterBreak:
        final away = widget.event.daysAway;
        if (away >= 2) {
          return 'بعد از ${_toPersianDigits(away)} روز برگشتی!\nبرای روشن کردن دوباره بکش بالا';
        }
        return 'خوش برگشتی!\nبرای روشن کردن زنجیره‌ات بکش بالا';
      case StreakCelebrationKind.dailyContinue:
      case StreakCelebrationKind.milestone:
        return 'برای روشن کردن\nزنجیره‌ات بکش بالا!';
    }
  }

  String _speechBubbleFa() {
    switch (widget.event.kind) {
      case StreakCelebrationKind.dayOneStart:
        return 'می‌تونی هر روز تمرین کنی؟';
      case StreakCelebrationKind.freezeSaved:
        return 'یخ محافظ نذاشت زنجیره‌ات بشکنه! ❄️';
      case StreakCelebrationKind.comebackAfterBreak:
        return 'خوش برگشتی! از امروز دوباره می‌سازیم 🔥';
      case StreakCelebrationKind.milestone:
        return 'عالی بود! رکورد ${_toPersianDigits(widget.event.newStreak)} روز پیاپی 🏆';
      case StreakCelebrationKind.dailyContinue:
        return 'می‌تونی هر روز تمرین کنی؟';
    }
  }

  PandaMood _oraMood() {
    switch (widget.event.kind) {
      case StreakCelebrationKind.dayOneStart:
        return PandaMood.happyJump;
      case StreakCelebrationKind.freezeSaved:
        return PandaMood.coolSunglasses;
      case StreakCelebrationKind.comebackAfterBreak:
        return PandaMood.happySpinCheer;
      case StreakCelebrationKind.milestone:
        return PandaMood.happyBounceDouble;
      case StreakCelebrationKind.dailyContinue:
        return PandaMood.happyNod;
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDark;
    final bgColor = isDark ? const Color(0xFF0E1318) : const Color(0xFFFAFAFA);
    final isFreeze = widget.event.kind == StreakCelebrationKind.freezeSaved;
    final weekSlots = StreakTransitionCalculator.buildPersianWeekSlots(
      todayEpochDay: widget.event.todayEpochDay,
      activeEpochDays: widget.event.activeEpochDays,
      currentStreak: widget.event.newStreak,
    );

    return Directionality(
      textDirection: TextDirection.rtl,
      child: SizedBox.expand(
        key: const Key('streak_viewport'),
        child: Material(
          color: bgColor,
          child: SafeArea(
            child: GestureDetector(
              key: const Key('streak_ignite_gesture_area'),
              behavior: HitTestBehavior.opaque,
              onTap: _ignited ? null : _triggerIgnition,
              onVerticalDragUpdate: _ignited
                  ? null
                  : (details) {
                      if (details.delta.dy < 0) {
                        setState(() {
                          _dragUpProgress =
                              (_dragUpProgress + (-details.delta.dy / 130.0)).clamp(0.0, 1.0);
                        });
                        if (_dragUpProgress >= 0.42) {
                          _triggerIgnition();
                        }
                      } else if (details.delta.dy > 0) {
                        setState(() {
                          _dragUpProgress =
                              (_dragUpProgress - (details.delta.dy / 180.0)).clamp(0.0, 1.0);
                        });
                      }
                    },
              onVerticalDragEnd: _ignited
                  ? null
                  : (details) {
                      if ((details.primaryVelocity ?? 0) < -140 || _dragUpProgress > 0.28) {
                        _triggerIgnition();
                      } else {
                        setState(() => _dragUpProgress = 0.0);
                      }
                    },
              child: AnimatedBuilder(
                animation: Listenable.merge([_ambientCtrl, _timelineCtrl]),
                builder: (context, _) {
                  final t = _timelineCtrl.value;
                  final flicker = Curves.easeInOut.transform(_ambientCtrl.value);

                  // Staged progress values matching the 5-beat video choreography
                  final burstT = _interval(t, 0.00, 0.28);
                  final flameFormT = _interval(t, 0.26, 0.44);
                  final counterFlip = t >= 0.30;
                  final counterFadeT = _interval(t, 0.05, 0.16);
                  final counterPopT = _interval(t, 0.30, 0.46);
                  final bubbleT = _interval(t, 0.48, 0.60);
                  final oraT = _interval(t, 0.50, 0.64);
                  final subtitleT = _interval(t, 0.58, 0.68);
                  final stripFadeT = _interval(t, 0.68, 0.76);
                  final checkDropT = _interval(t, 0.72, 0.87);
                  final ctaT = _interval(t, 0.86, 0.99);

                  return LayoutBuilder(
                    builder: (context, constraints) {
                      final width = math.min(480.0, constraints.maxWidth);
                      final compact = width < 360 || constraints.maxHeight < 600;
                      return Align(
                        alignment: Alignment.topCenter,
                        child: SizedBox(
                          width: width,
                          height: constraints.maxHeight,
                          child: SingleChildScrollView(
                            physics: _ignited
                                ? const ClampingScrollPhysics()
                                : const NeverScrollableScrollPhysics(),
                            child: ConstrainedBox(
                              constraints: BoxConstraints(minHeight: constraints.maxHeight),
                              child: Padding(
                                padding: EdgeInsets.symmetric(
                                  horizontal: compact ? 12 : 24, vertical: compact ? 8 : 20),
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    const SizedBox(height: 12),

                                    // ── Center Stage ──
                                    if (!_ignited)
                                      _buildPreIgniteStage(
                                        context: context,
                                        isDark: isDark,
                                        isFreeze: isFreeze,
                                        flicker: flicker,
                                      )
                                    else
                                      _buildIgnitedStage(
                                        context: context,
                                        isDark: isDark,
                                        isFreeze: isFreeze,
                                        flicker: flicker,
                                        burstT: burstT,
                                        flameFormT: flameFormT,
                                        counterFlip: counterFlip,
                                        counterFadeT: counterFadeT,
                                        counterPopT: counterPopT,
                                        bubbleT: bubbleT,
                                        oraT: oraT,
                                        subtitleT: subtitleT,
                                        stripFadeT: stripFadeT,
                                        checkDropT: checkDropT,
                                        weekSlots: weekSlots,
                                      ),

                                    // ── Bottom CTA Row (hidden until Beat 5) ──
                                    SizedBox(
                                      height: 64,
                                      child: _ignited && ctaT > 0.01
                                          ? Opacity(
                                              opacity: Curves.easeOut.transform(ctaT),
                                              child: Transform.translate(
                                                offset: Offset(
                                                  0,
                                                  16 * (1 - Curves.easeOutCubic.transform(ctaT)),
                                                ),
                                                child: Row(
                                                  children: [
                                                    Expanded(
                                                      child: TactileButton(
                                                        key: const Key('streak_continue_cta'),
                                                        text: 'تا فردا می‌بینمت!',
                                                        backgroundColor: const Color(0xFF38BDF8),
                                                        shadowColor: const Color(0xFF0284C7),
                                                        textColor: const Color(0xFF09090B),
                                                        onPressed: widget.onDismiss,
                                                      ),
                                                    ),
                                                    if (widget.showWidgetShortcut &&
                                                        widget.onOpenWidgetPromo != null) ...[
                                                      const SizedBox(width: 12),
                                                      _WidgetShortcutIconButton(
                                                        isDark: isDark,
                                                        onTap: widget.onOpenWidgetPromo!,
                                                      ),
                                                    ],
                                                  ],
                                                ),
                                              ),
                                            )
                                          : const SizedBox.shrink(),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// Stage 0 (`00:00`): Minimal uncluttered dark flame silhouette, glowing molten core,
  /// floating square embers, and crisp centered swipe-up headline.
  Widget _buildPreIgniteStage({
    required BuildContext context,
    required bool isDark,
    required bool isFreeze,
    required double flicker,
  }) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          width: 280,
          height: (MediaQuery.sizeOf(context).height * .32).clamp(120.0, 260.0),
          child: CustomPaint(
            key: const Key('streak_flame_canvas'),
            painter: _StreakChoreographyPainter(
              ignited: false,
              flicker: flicker,
              burstT: 0.0,
              flameFormT: 0.0,
              dragProgress: _dragUpProgress,
              isDark: isDark,
              isFreezeSaved: isFreeze,
            ),
          ),
        ),
        const SizedBox(height: 18),
        Transform.translate(
          offset: Offset(0, -5.0 * flicker - 8.0 * _dragUpProgress),
          child: Text(
            _preIgnitePromptFa(),
            key: const Key('streak_ignite_prompt'),
            textAlign: TextAlign.center,
            style: context.tt.headlineSmall?.copyWith(
              fontWeight: FontWeight.w900,
              height: 1.4,
              color: isDark ? Colors.white : const Color(0xFF09090B),
            ),
          ),
        ),
      ],
    );
  }

  /// Beats 1..4 (`00:01` → `00:06`): Ribbon whip & gray `۰` → Blazing flame & orange `۱`
  /// → Speech bubble + Ora + `روز زنجیره` → Borderless 7-day strip + dropping checkmark.
  Widget _buildIgnitedStage({
    required BuildContext context,
    required bool isDark,
    required bool isFreeze,
    required double flicker,
    required double burstT,
    required double flameFormT,
    required bool counterFlip,
    required double counterFadeT,
    required double counterPopT,
    required double bubbleT,
    required double oraT,
    required double subtitleT,
    required double stripFadeT,
    required double checkDropT,
    required List<StreakWeekDaySlot> weekSlots,
  }) {
    final displayCount = counterFlip ? widget.event.newStreak : widget.event.previousStreak;
    final popScale = counterFlip
        ? 1.0 + 0.24 * math.sin(Curves.easeOutCubic.transform(counterPopT) * math.pi)
        : 0.96 + 0.04 * counterFadeT;

    final bubbleEase = Curves.easeOutBack.transform(bubbleT.clamp(0.0, 1.0));
    final oraEase = Curves.easeOutBack.transform(oraT.clamp(0.0, 1.0));
    final borderColor = isDark ? const Color(0xFF2E3742) : const Color(0xFFD4D4D8);
    final bubbleBg = isDark ? const Color(0xFF131A22) : Colors.white;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Beat 3: Outlined speech bubble with bottom pointer above the flame
        ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 68),
          child: bubbleT > 0.01
              ? Opacity(
                  opacity: bubbleT.clamp(0.0, 1.0),
                  child: Transform.translate(
                    offset: Offset(0, 12 * (1 - bubbleEase)),
                    child: Transform.scale(
                      scale: 0.88 + 0.12 * bubbleEase,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            key: const Key('streak_speech_bubble'),
                            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
                            decoration: BoxDecoration(
                              color: bubbleBg,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(color: borderColor, width: 1.6),
                            ),
                            child: Text(
                              _speechBubbleFa(),
                              textAlign: TextAlign.center,
                              style: context.tt.titleSmall?.copyWith(
                                fontWeight: FontWeight.w800,
                                color: isDark ? Colors.white : const Color(0xFF09090B),
                              ),
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.only(right: 84),
                            child: CustomPaint(
                              size: const Size(18, 10),
                              painter: _OutlinedBubblePointerPainter(
                                fillColor: bubbleBg,
                                borderColor: borderColor,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                )
              : const SizedBox(height: 68),
        ),

        const SizedBox(height: 4),

        // Beats 1..3: Wide ribbon burst canvas + Blazing flame + Ora spring-in
        SizedBox(
          width: 300,
          height: (MediaQuery.sizeOf(context).height * .28).clamp(160.0, 218.0),
          child: Stack(
            alignment: Alignment.center,
            clipBehavior: Clip.none,
            children: [
              Positioned.fill(
                child: CustomPaint(
                  key: const Key('streak_flame_canvas'),
                  painter: _StreakChoreographyPainter(
                    ignited: true,
                    flicker: flicker,
                    burstT: burstT,
                    flameFormT: flameFormT,
                    dragProgress: 1.0,
                    isDark: isDark,
                    isFreezeSaved: isFreeze,
                  ),
                ),
              ),
              if (oraT > 0.02)
                Positioned(
                  right: 46,
                  bottom: 18,
                  child: Opacity(
                    opacity: oraT.clamp(0.0, 1.0),
                    child: Transform.translate(
                      offset: Offset(16 * (1 - oraEase), 14 * (1 - oraEase)),
                      child: Transform.scale(
                        scale: oraEase.clamp(0.0, 1.16),
                        child: AnimatedPolandPanda(
                          key: const Key('streak_ora_mascot'),
                          mood: _oraMood(),
                          size: 96,
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),

        const SizedBox(height: 8),

        // Beat 1 -> Beat 2 -> Beat 3: Gray `۰` -> Radiant orange `۱` -> `روز زنجیره`
        Opacity(
          opacity: counterFadeT.clamp(0.0, 1.0),
          child: Transform.scale(
            scale: popScale,
            child: Text(
              _toPersianDigits(displayCount),
              key: const Key('streak_big_counter'),
              style: TextStyle(
                fontSize: 68,
                height: 1.0,
                fontWeight: FontWeight.w900,
                color: counterFlip
                    ? const Color(0xFFFF9600)
                    : (isDark ? const Color(0xFF525C68) : const Color(0xFFA1A1AA)),
              ),
            ),
          ),
        ),

        const SizedBox(height: 4),

        ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 34),
          child: subtitleT > 0.01
              ? Opacity(
                  opacity: Curves.easeOut.transform(subtitleT),
                  child: Transform.translate(
                    offset: Offset(0, 10 * (1 - Curves.easeOutCubic.transform(subtitleT))),
                    child: Text(
                      'روز زنجیره',
                      key: const Key('streak_day_label'),
                      style: context.tt.headlineSmall?.copyWith(
                        fontWeight: FontWeight.w900,
                        color: const Color(0xFFFF9600),
                      ),
                    ),
                  ),
                )
              : const SizedBox.shrink(),
        ),

        const SizedBox(height: 28),

        // Beat 4 (`00:05` → `00:06`): Clean BORDERLESS 7-day Persian week row with dropping checkmark
        ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 82),
          child: stripFadeT > 0.01
              ? Opacity(
                  opacity: Curves.easeOut.transform(stripFadeT),
                  child: Padding(
                    key: const Key('streak_week_strip'),
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        for (final slot in weekSlots)
                          Expanded(
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: _BorderlessWeekDayCell(
                                slot: slot,
                                isDark: isDark,
                                checkDropT: checkDropT,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                )
              : const SizedBox.shrink(),
        ),
      ],
    );
  }
}

class _BorderlessWeekDayCell extends StatelessWidget {
  final StreakWeekDaySlot slot;
  final bool isDark;
  final double checkDropT;

  const _BorderlessWeekDayCell({
    required this.slot,
    required this.isDark,
    required this.checkDropT,
  });

  @override
  Widget build(BuildContext context) {
    final inactiveCircle = isDark ? const Color(0xFF28323C) : const Color(0xFFE4E4E7);
    final labelInactive = isDark ? const Color(0xFF6B7785) : const Color(0xFF71717A);
    final labelTodayReady = slot.isToday && checkDropT >= 0.65;

    // For today's slot: orange check circle starts elevated above the label (`-36px`)
    // and drops with a crisp bounce right into its circle seat (matching 00:05 -> 00:06).
    final dropCurve = Curves.bounceOut.transform(checkDropT.clamp(0.0, 1.0));
    final dropOffsetY = slot.isToday ? -36.0 * (1.0 - dropCurve) : 0.0;
    final checkScale = slot.isToday ? (0.85 + 0.15 * dropCurve) : 1.0;

    return SizedBox(
      width: 40,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          AnimatedDefaultTextStyle(
            duration: const Duration(milliseconds: 220),
            style: (context.tt.labelLarge ?? const TextStyle()).copyWith(
              fontWeight: FontWeight.w800,
              color: labelTodayReady ? const Color(0xFFFF9600) : labelInactive,
            ),
            child: FittedBox(fit: BoxFit.scaleDown, child: Text(slot.labelFa)),
          ),
          const SizedBox(height: 10),
          Stack(
            alignment: Alignment.center,
            clipBehavior: Clip.none,
            children: [
              // Base circle seat (visible behind today's dropping circle!)
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: (!slot.isToday && slot.isCompleted)
                      ? const Color(0xFFFF9600)
                      : inactiveCircle,
                ),
                alignment: Alignment.center,
                child: (!slot.isToday && slot.isCompleted)
                    ? const Icon(
                        Icons.check_rounded,
                        color: Color(0xFF0E1318),
                        size: 20,
                      )
                    : null,
              ),
              // Dropping orange checkmark circle for today
              if (slot.isToday && checkDropT > 0.02)
                Transform.translate(
                  offset: Offset(0, dropOffsetY),
                  child: Transform.scale(
                    scale: checkScale,
                    child: Container(
                      key: const Key('streak_today_check_badge'),
                      width: 34,
                      height: 34,
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        color: Color(0xFFFF9600),
                      ),
                      alignment: Alignment.center,
                      child: const Icon(
                        Icons.check_rounded,
                        color: Color(0xFF0E1318),
                        size: 21,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _WidgetShortcutIconButton extends StatelessWidget {
  final bool isDark;
  final VoidCallback onTap;

  const _WidgetShortcutIconButton({
    required this.isDark,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Ink(
          width: 52,
          height: 52,
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF151C24) : Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: isDark ? const Color(0xFF2E3742) : const Color(0xFFD4D4D8),
              width: 1.6,
            ),
          ),
          child: Icon(
            Icons.widgets_rounded,
            size: 22,
            color: isDark ? const Color(0xFF38BDF8) : const Color(0xFF0284C7),
          ),
        ),
      ),
    );
  }
}

class _OutlinedBubblePointerPainter extends CustomPainter {
  final Color fillColor;
  final Color borderColor;

  const _OutlinedBubblePointerPainter({
    required this.fillColor,
    required this.borderColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final fillPath = Path()
      ..moveTo(0, -1.5)
      ..lineTo(size.width, -1.5)
      ..lineTo(size.width * 0.52, size.height)
      ..close();
    canvas.drawPath(fillPath, Paint()..color = fillColor);

    final strokePath = Path()
      ..moveTo(0, 0)
      ..lineTo(size.width * 0.52, size.height)
      ..lineTo(size.width, 0);
    canvas.drawPath(
      strokePath,
      Paint()
        ..color = borderColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(covariant _OutlinedBubblePointerPainter oldDelegate) =>
      oldDelegate.fillColor != fillColor || oldDelegate.borderColor != borderColor;
}

/// Custom painter delivering the exact multi-stage visual choreography:
/// - Pre-ignite: sleek dark flame silhouette + warm amber radial glow + glowing yellow/white
///   molten inner droplet + 2 drifting rounded-square ember particles.
/// - Beat 1 (`burstT: 0..1`): swirling curved flame teardrop whip + 4 sweeping tapered curved
///   golden-orange flame ribbons + 4-point diamond stars + glowing spark diamond.
/// - Beat 2+ (`flameFormT: 0..1`): crisp plump blazing flame with warm oval ground shadow,
///   bright golden inner core, optional icy-cyan freeze rim, and rising pill embers.
class _StreakChoreographyPainter extends CustomPainter {
  final bool ignited;
  final double flicker;
  final double burstT;
  final double flameFormT;
  final double dragProgress;
  final bool isDark;
  final bool isFreezeSaved;

  const _StreakChoreographyPainter({
    required this.ignited,
    required this.flicker,
    required this.burstT,
    required this.flameFormT,
    required this.dragProgress,
    required this.isDark,
    required this.isFreezeSaved,
  });

  /// Iconic plump flame silhouette matching the smooth asymmetric silhouette in the reference.
  Path _buildPlumpFlamePath(Offset center, double w, double h, double sway) {
    final cx = center.dx;
    final cy = center.dy;
    final bottom = cy + h * 0.45;
    final top = cy - h * 0.55;

    return Path()
      ..moveTo(cx, bottom)
      // Bottom-left rounded belly rising up the left edge
      ..cubicTo(
        cx - w * 0.44,
        bottom,
        cx - w * 0.54,
        cy + h * 0.14,
        cx - w * 0.48,
        cy - h * 0.14,
      )
      // Left upper ear shoulder
      ..cubicTo(
        cx - w * 0.46,
        cy - h * 0.34,
        cx - w * 0.36,
        cy - h * 0.40,
        cx - w * 0.24,
        cy - h * 0.25,
      )
      // Sweep up to main peak leaning slightly right
      ..cubicTo(
        cx - w * 0.14,
        cy - h * 0.38,
        cx - w * 0.04 + sway,
        top + h * 0.06,
        cx + w * 0.06 + sway,
        top,
      )
      // Broad smooth right flank curving down to rounded base
      ..cubicTo(
        cx + w * 0.36,
        top + h * 0.20,
        cx + w * 0.56,
        cy - h * 0.02,
        cx + w * 0.48,
        cy + h * 0.24,
      )
      ..cubicTo(
        cx + w * 0.42,
        bottom,
        cx + w * 0.22,
        bottom,
        cx,
        bottom,
      )
      ..close();
  }

  /// Smooth teardrop core for the glowing molten inner ember.
  Path _buildTeardropPath(Offset center, double w, double h) {
    final cx = center.dx;
    final bottom = center.dy + h * 0.48;
    final top = center.dy - h * 0.52;
    return Path()
      ..moveTo(cx, top)
      ..cubicTo(
        cx + w * 0.18,
        top + h * 0.22,
        cx + w * 0.52,
        center.dy + h * 0.06,
        cx + w * 0.46,
        bottom - h * 0.16,
      )
      ..cubicTo(
        cx + w * 0.38,
        bottom + h * 0.04,
        cx - w * 0.38,
        bottom + h * 0.04,
        cx - w * 0.46,
        bottom - h * 0.16,
      )
      ..cubicTo(
        cx - w * 0.52,
        center.dy + h * 0.06,
        cx - w * 0.18,
        top + h * 0.22,
        cx,
        top,
      )
      ..close();
  }

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width * 0.50, size.height * 0.54);

    if (!ignited) {
      final factor = math.min(1.0, math.min(size.height / 260, size.width / 280));
      canvas.save();
      canvas.translate(center.dx, center.dy);
      canvas.scale(factor);
      canvas.translate(-center.dx, -center.dy);
      _paintPreIgnite(canvas, size, center);
      canvas.restore();
      return;
    }

    // Beat 1 (`00:01`): Swirling whip + curved sweeping ribbons + 4-point stars
    if (burstT < 1.0) {
      _paintIgnitionWhipBurst(canvas, size, center, burstT);
    }

    // Beat 2+ (`00:02`..`00:08`): Plump blazing flame coalesces smoothly
    if (flameFormT > 0.01) {
      _paintBlazingFlame(canvas, center, flameFormT);
    }
  }

  void _paintPreIgnite(Canvas canvas, Size size, Offset center) {
    final lift = -14.0 * dragProgress;
    final c = center.translate(0, lift);
    final auraColor = isFreezeSaved ? const Color(0xFF38BDF8) : const Color(0xFFFFA800);

    // Warm soft radial halo behind the dark flame silhouette
    final glowR = 112.0 + 14.0 * flicker + 26.0 * dragProgress;
    canvas.drawCircle(
      c,
      glowR,
      Paint()
        ..shader = RadialGradient(
          colors: [
            auraColor.withValues(alpha: 0.32 + 0.20 * dragProgress),
            auraColor.withValues(alpha: 0.10),
            Colors.transparent,
          ],
          stops: const [0.0, 0.52, 1.0],
        ).createShader(Rect.fromCircle(center: c, radius: glowR)),
    );

    // Sleek dark flame silhouette
    final silhouette = _buildPlumpFlamePath(c, 118, 134, 0);
    canvas.drawPath(
      silhouette,
      Paint()..color = isDark ? const Color(0xFF1A2029) : const Color(0xFFD4D4D8),
    );

    // Subtle ember glow inside the silhouette
    final emberCenter = c.translate(0, 12 - 10 * dragProgress);
    final emberScale = 1.0 + 0.10 * flicker + 0.28 * dragProgress;
    canvas.drawCircle(
      emberCenter,
      34 * emberScale,
      Paint()
        ..shader = RadialGradient(
          colors: [
            const Color(0xFFFFCC33).withValues(alpha: 0.45),
            Colors.transparent,
          ],
        ).createShader(Rect.fromCircle(center: emberCenter, radius: 34 * emberScale)),
    );

    // Molten golden teardrop + crisp white inner core
    final tear = _buildTeardropPath(
      emberCenter,
      48 * emberScale,
      58 * emberScale,
    );
    canvas.drawPath(
      tear,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFFFD84D), Color(0xFFFFB000)],
        ).createShader(Rect.fromCenter(center: emberCenter, width: 64, height: 68)),
    );

    canvas.drawCircle(
      emberCenter.translate(0, 7 * emberScale),
      11.5 * emberScale,
      Paint()..color = Colors.white,
    );

    // Two floating rounded-square ember particles (matching 00:00)
    final topSparkCenter = Offset(
      c.dx - 28,
      c.dy - 118 - 10 * flicker - 14 * dragProgress,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: topSparkCenter, width: 9, height: 9),
        const Radius.circular(2.5),
      ),
      Paint()..color = const Color(0xFFFFA800).withValues(alpha: 0.92),
    );

    final sideSparkCenter = Offset(
      c.dx - 64,
      c.dy + 34 - 7 * (1 - flicker) - 10 * dragProgress,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: sideSparkCenter, width: 8, height: 8),
        const Radius.circular(2.2),
      ),
      Paint()..color = isDark ? const Color(0xFFE4E4E7) : const Color(0xFFFFB800),
    );
  }

  /// Beat 1 (`00:01`): Dramatic curved golden-orange flame ribbons whipping outward,
  /// swirling comma-shaped molten core, and crisp 4-point diamond sparkles!
  void _paintIgnitionWhipBurst(Canvas canvas, Size size, Offset center, double t) {
    final ease = Curves.easeOutCubic.transform(t);
    final fade = t < 0.72 ? 1.0 : (1.0 - (t - 0.72) / 0.28).clamp(0.0, 1.0);
    final primaryRibbon = isFreezeSaved ? const Color(0xFF38BDF8) : const Color(0xFFFF9600);
    final brightRibbon = isFreezeSaved ? const Color(0xFFBAE6FD) : const Color(0xFFFFCE54);

    // 1. Swirling comma-shaped molten flame core at center-top
    if (flameFormT < 0.45) {
      final coreAlpha = ((1.0 - flameFormT / 0.45) * fade).clamp(0.0, 1.0);
      final coreCenter = center.translate(4 * ease, -24 - 10 * math.sin(t * math.pi));
      final coreScale = 0.85 + 0.35 * math.sin(t * math.pi);

      canvas.save();
      canvas.translate(coreCenter.dx, coreCenter.dy);
      canvas.rotate(-0.35 + 0.55 * ease);
      canvas.scale(coreScale);

      final comma = Path()
        ..moveTo(-42, -14)
        ..cubicTo(-22, -40, 26, -38, 36, -6)
        ..cubicTo(44, 18, 22, 42, -2, 36)
        ..cubicTo(-20, 32, -24, 12, -16, 0)
        ..cubicTo(-28, -2, -38, -6, -42, -14)
        ..close();

      canvas.drawPath(
        comma,
        Paint()..color = const Color(0xFFFF9600).withValues(alpha: coreAlpha),
      );

      final innerComma = Path()
        ..moveTo(-18, -6)
        ..cubicTo(-4, -22, 18, -16, 20, 4)
        ..cubicTo(20, 20, 2, 24, -8, 16)
        ..cubicTo(-16, 10, -14, 2, -18, -6)
        ..close();
      canvas.drawPath(
        innerComma,
        Paint()..color = const Color(0xFFFFCE33).withValues(alpha: coreAlpha),
      );
      canvas.restore();
    }

    // 2. Four sweeping curved tapered flame ribbons arcing dynamically outward (exact 00:01 silhouette)
    void drawTaperedRibbon(Offset start, Offset ctrl, Offset end, double maxHalfWidth, Color color) {
      final p0 = Offset.lerp(center, start, ease)!;
      final pc = Offset.lerp(center, ctrl, ease)!;
      final p1 = Offset.lerp(center, end, ease)!;
      final w = maxHalfWidth * fade;
      if (w <= 0.5) return;

      final dir = p1 - p0;
      final len = dir.distance;
      if (len < 1) return;
      final normal = Offset(-dir.dy / len, dir.dx / len);

      final ribbon = Path()
        ..moveTo(p0.dx, p0.dy)
        ..quadraticBezierTo(
          pc.dx + normal.dx * w,
          pc.dy + normal.dy * w,
          p1.dx,
          p1.dy,
        )
        ..quadraticBezierTo(
          pc.dx - normal.dx * (w * 0.45),
          pc.dy - normal.dy * (w * 0.45),
          p0.dx,
          p0.dy,
        )
        ..close();

      canvas.drawPath(ribbon, Paint()..color = color.withValues(alpha: fade));
    }

    // Top-right sweeping golden arc
    drawTaperedRibbon(
      center.translate(22, -98),
      center.translate(78, -126),
      center.translate(148, -148),
      13,
      brightRibbon,
    );
    // Left horizontal whip
    drawTaperedRibbon(
      center.translate(-34, -8),
      center.translate(-86, -6),
      center.translate(-142, -26),
      13,
      brightRibbon,
    );
    // Right curved orange whip
    drawTaperedRibbon(
      center.translate(44, -8),
      center.translate(102, -24),
      center.translate(154, -12),
      14,
      primaryRibbon,
    );
    // Lower-right vertical tapered golden curve
    drawTaperedRibbon(
      center.translate(56, 22),
      center.translate(70, 74),
      center.translate(32, 122),
      14,
      brightRibbon,
    );

    // 3. Crisp 4-point diamond stars + tilted square ember (matching 00:01)
    final starPaint = Paint()..color = brightRibbon.withValues(alpha: fade);
    _drawFourPointStar(
      canvas,
      Offset.lerp(center, center.translate(4, -76), ease)!,
      10.5 * fade + 1.5,
      starPaint,
    );
    _drawFourPointStar(
      canvas,
      Offset.lerp(center, center.translate(88, 108), ease)!,
      14.0 * fade + 2.0,
      Paint()..color = primaryRibbon.withValues(alpha: fade),
    );

    // Tilted warm diamond ember on left & top-right
    _drawTiltedDiamond(
      canvas,
      Offset.lerp(center, center.translate(-122, 26), ease)!,
      11.0 * fade + 2.0,
      Paint()..color = primaryRibbon.withValues(alpha: fade),
    );
    _drawTiltedDiamond(
      canvas,
      Offset.lerp(center, center.translate(94, -56), ease)!,
      8.0 * fade + 1.5,
      Paint()..color = const Color(0xFFFFB000).withValues(alpha: fade),
    );
  }

  /// Beat 2+ (`00:02`..`00:08`): Plump blazing orange flame + bright yellow inner teardrop
  /// + warm dark-amber oval base shadow + 2 floating angled pill embers.
  void _paintBlazingFlame(Canvas canvas, Offset center, double formT) {
    final scale = Curves.elasticOut.transform(formT.clamp(0.0, 1.0));
    final sway = (flicker - 0.5) * 5.0;
    final flameCenter = center.translate(-14, 4);

    // Subtle soft warm halo
    final haloR = (88.0 + 8.0 * flicker) * scale;
    canvas.drawCircle(
      flameCenter,
      haloR,
      Paint()
        ..shader = RadialGradient(
          colors: [
            (isFreezeSaved ? const Color(0xFF38BDF8) : const Color(0xFFFF9600))
                .withValues(alpha: 0.16),
            Colors.transparent,
          ],
        ).createShader(Rect.fromCircle(center: flameCenter, radius: haloR)),
    );

    // Ground oval base shadow (matching 00:02..00:08)
    canvas.drawOval(
      Rect.fromCenter(
        center: flameCenter.translate(0, 58 * scale),
        width: 96 * scale,
        height: 22 * scale,
      ),
      Paint()
        ..color = isDark
            ? const Color(0xFF4B3915).withValues(alpha: 0.72)
            : const Color(0xFFFF9600).withValues(alpha: 0.18),
    );

    // Plump outer orange flame body
    final outerFlame = _buildPlumpFlamePath(
      flameCenter,
      112 * scale,
      (128 + 4 * flicker) * scale,
      sway,
    );
    canvas.drawPath(
      outerFlame,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: isFreezeSaved
              ? const [Color(0xFF7DD3FC), Color(0xFF38BDF8), Color(0xFFFF9600)]
              : const [Color(0xFFFFAD00), Color(0xFFFF9600), Color(0xFFFF8200)],
        ).createShader(Rect.fromCenter(center: flameCenter, width: 120, height: 136)),
    );

    // Bright yellow inner teardrop core
    final innerTear = _buildTeardropPath(
      flameCenter.translate(0, 14 * scale),
      44 * scale,
      54 * scale,
    );
    canvas.drawPath(
      innerTear,
      Paint()..color = const Color(0xFFFFD833),
    );

    // Two playful angled pill embers rising above the left crest (matching 00:02..00:03)
    if (formT > 0.55) {
      final emberAlpha = ((formT - 0.55) / 0.45).clamp(0.0, 1.0);
      canvas.save();
      canvas.translate(flameCenter.dx - 26, flameCenter.dy - 74 - 8 * flicker);
      canvas.rotate(0.58);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset.zero, width: 7, height: 15),
          const Radius.circular(3.5),
        ),
        Paint()..color = const Color(0xFFFF9600).withValues(alpha: 0.90 * emberAlpha),
      );
      canvas.restore();

      canvas.save();
      canvas.translate(flameCenter.dx - 44, flameCenter.dy - 98 - 10 * (1 - flicker));
      canvas.rotate(-0.35);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset.zero, width: 7, height: 10),
          const Radius.circular(3.5),
        ),
        Paint()..color = const Color(0xFF8C6220).withValues(alpha: 0.65 * emberAlpha),
      );
      canvas.restore();
    }
  }

  void _drawFourPointStar(Canvas canvas, Offset c, double r, Paint paint) {
    final path = Path()
      ..moveTo(c.dx, c.dy - r)
      ..quadraticBezierTo(c.dx, c.dy, c.dx + r, c.dy)
      ..quadraticBezierTo(c.dx, c.dy, c.dx, c.dy + r)
      ..quadraticBezierTo(c.dx, c.dy, c.dx - r, c.dy)
      ..quadraticBezierTo(c.dx, c.dy, c.dx, c.dy - r)
      ..close();
    canvas.drawPath(path, paint);
  }

  void _drawTiltedDiamond(Canvas canvas, Offset c, double size, Paint paint) {
    canvas.save();
    canvas.translate(c.dx, c.dy);
    canvas.rotate(math.pi / 4);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset.zero, width: size, height: size),
        Radius.circular(size * 0.28),
      ),
      paint,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _StreakChoreographyPainter oldDelegate) =>
      oldDelegate.ignited != ignited ||
      oldDelegate.flicker != flicker ||
      oldDelegate.burstT != burstT ||
      oldDelegate.flameFormT != flameFormT ||
      oldDelegate.dragProgress != dragProgress ||
      oldDelegate.isDark != isDark ||
      oldDelegate.isFreezeSaved != isFreezeSaved;
}
