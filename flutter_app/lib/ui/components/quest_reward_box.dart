import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../data/models/quest_models.dart';
import '../../system/audio_feedback_manager.dart';
import '../theme/poland_colors.dart';
import 'animated_poland_panda.dart';
import 'tactile_components.dart';

/// Clean, tactile flat-3D Vector Reward Chest used across Quests and the Learning Path.
///
/// Supports 5 distinct tiers (`bronze`, `sapphire`, `amethyst`, `radiantGold`, `monthlyGrand`)
/// plus `isLocked`, `isReadyToOpen` (animated breathing bob + shimmer halo), and `isOpened`
/// (hinged open lid revealing the recessed interior).
class QuestBoxBadge extends StatefulWidget {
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
  State<QuestBoxBadge> createState() => _QuestBoxBadgeState();
}

class _QuestBoxBadgeState extends State<QuestBoxBadge>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulseCtrl;

  @override
  void initState() {
    super.initState();
    _pulseCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1450),
    );
    if (_shouldAnimate) {
      _pulseCtrl.repeat(reverse: true);
    }
  }

  bool get _shouldAnimate => widget.isReadyToOpen && !widget.isOpened && !widget.isLocked;

  @override
  void didUpdateWidget(covariant QuestBoxBadge oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_shouldAnimate && !_pulseCtrl.isAnimating) {
      _pulseCtrl.repeat(reverse: true);
    } else if (!_shouldAnimate && _pulseCtrl.isAnimating) {
      _pulseCtrl.stop();
      _pulseCtrl.value = 0;
    }
  }

  @override
  void dispose() {
    _pulseCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDark;

    return GestureDetector(
      onTap: widget.onTap,
      behavior: HitTestBehavior.opaque,
      child: AnimatedBuilder(
        animation: _pulseCtrl,
        builder: (context, _) {
          final t = MediaQuery.disableAnimationsOf(context) ? 0.0 : Curves.easeInOutSine.transform(_pulseCtrl.value);
          final bob = _shouldAnimate ? math.sin(t * math.pi) * -2.6 : 0.0;
          final tilt = _shouldAnimate ? math.sin(t * math.pi * 2) * 0.022 : 0.0;
          final scale = _shouldAnimate ? 1.0 + math.sin(t * math.pi) * 0.055 : 1.0;

          return Transform.translate(
            offset: Offset(0, bob),
            child: Transform.rotate(
              angle: tilt,
              child: Transform.scale(
                scale: scale,
                child: SizedBox(
                  width: widget.size,
                  height: widget.size,
                  child: CustomPaint(
                    size: Size.square(widget.size),
                    painter: _CleanVectorChestPainter(
                      tier: widget.tier,
                      openProgress: widget.isOpened ? 1.0 : 0.0,
                      isLocked: widget.isLocked,
                      isDark: isDark,
                      shimmerPhase: _shouldAnimate ? (0.35 + 0.65 * t) : 0.0,
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

/// Dedicated Learning Path node for tiered reward chests sitting along the winding S-curve.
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
                color: Color(chest.tier.highlightHex),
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
                'باز کن!',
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

/// Crisp, high-craft flat-3D vector treasure chest painter inspired by clean modern
/// playful iconography: tapered trapezoidal body, thick rounded metallic side straps,
/// domed lid with diagonal specular highlight, centered shield-heart clasp, and smooth
/// hinged lid opening revealing the dark interior and inner glow.
class _CleanVectorChestPainter extends CustomPainter {
  final QuestBoxTier tier;
  final double openProgress; // 0.0 closed -> 1.0 fully open
  final bool isLocked;
  final bool isDark;
  final double shimmerPhase;

  const _CleanVectorChestPainter({
    required this.tier,
    required this.openProgress,
    this.isLocked = false,
    this.isDark = true,
    this.shimmerPhase = 0.0,
  });

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 100, size.height / 100);
    final accent = isLocked ? const Color(0xff8795a7) : [
      const Color(0xffe6a275), const Color(0xff61caff),
      const Color(0xffbb95ff), const Color(0xffffc369), const Color(0xff91efdf),
    ][tier.index];
    const ink = Color(0xff111727);
    final edge = Color.lerp(accent, Colors.white, .57)!;
    final metal = Color.lerp(ink, accent, .44)!;
    final p = Paint();
    void panel(Rect rect, double radius, List<Color> colors) {
      p.shader = LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight,
        colors: colors).createShader(rect);
      canvas.drawRRect(RRect.fromRectAndRadius(rect, Radius.circular(radius)), p);
      p.shader = null;
    }
    void facet(Color color, List<Offset> points) {
      canvas.drawPath(Path()..addPolygon(points, true), p..color = color);
    }
    canvas.drawOval(const Rect.fromLTWH(10, 81, 80, 9),
        p..color = Colors.black.withValues(alpha: isDark ? .4 : .15));
    panel(const Rect.fromLTRB(9, 39, 91, 85), 10, [metal, ink, metal]);
    panel(const Rect.fromLTRB(12, 43, 88, 82), 8, [metal, ink, ink]);
    for (final x in [18.0, 76.0]) {
      panel(Rect.fromLTWH(x, 48, 6, 34), 2, [metal, accent, metal]);
    }
    panel(const Rect.fromLTRB(12, 37, 88, 50), 6, [ink, metal, ink]);
    final lift = openProgress.clamp(0.0, 1.0);
    final glow = .12 + .2 * shimmerPhase + .52 * lift;
    const halo = Rect.fromLTRB(10, 28, 90, 60);
    canvas.drawOval(halo, Paint()..shader = RadialGradient(
      radius: 1.2,
      colors: [
        accent.withValues(alpha: glow.clamp(0.0, 1.0)),
        accent.withValues(alpha: 0),
      ],
    ).createShader(halo));
    canvas.save();
    canvas.translate(0, -18 * lift);
    panel(const Rect.fromLTRB(7, 21, 93, 49), 9, [edge, metal, ink]);
    panel(const Rect.fromLTRB(9, 23, 91, 46), 8, [metal, ink]);
    facet(metal, const [Offset(10,34),Offset(18,23),Offset(82,23),Offset(90,34)]);
    for (final x in [18.0, 76.0]) {
      panel(Rect.fromLTWH(x, 22, 6, 24), 2, [edge, accent, metal]);
    }
    panel(const Rect.fromLTRB(7, 45, 93, 49), 2, [metal, edge, accent, metal]);
    canvas.restore();
    final gem = lift > .45 ? edge : accent;
    facet(ink, const [Offset(50,35),Offset(65,49),Offset(50,66),Offset(35,49)]);
    facet(gem, const [Offset(50,39),Offset(61,49),Offset(50,61),Offset(39,49)]);
    facet(edge, const [Offset(50,39),Offset(50,49),Offset(39,49)]);
    facet(metal, const [Offset(61,49),Offset(50,49),Offset(50,61)]);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _CleanVectorChestPainter oldDelegate) =>
      oldDelegate.tier != tier ||
      oldDelegate.openProgress != openProgress ||
      oldDelegate.isLocked != isLocked ||
      oldDelegate.isDark != isDark ||
      oldDelegate.shimmerPhase != shimmerPhase;
}

/// Launches the full-screen dramatic Chest Opening Celebration matching the vibrant
/// full-bleed animation style (anticipation wiggle -> hinged lid pop -> volumetric light
/// rays & diamond fountain -> glowing gem reward pill + tactile CTA).
Future<void> showQuestRewardBoxDialog(
  BuildContext context, {
  required QuestBoxTier tier,
  required int rewardGems,
  required String questTitleFa,
}) async {
  HapticFeedback.mediumImpact();
  AudioFeedbackManager.instance.playChestOpenFanfare();
  await showGeneralDialog<void>(
    context: context,
    barrierDismissible: false,
    barrierLabel: 'بستن پنجره جایزه',
    barrierColor: Colors.black.withValues(alpha: 0.78),
    transitionDuration: const Duration(milliseconds: 240),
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

class _QuestRewardBoxOpeningDialogState extends State<QuestRewardBoxOpeningDialog>
    with TickerProviderStateMixin {
  late final AnimationController _openCtrl;
  late final AnimationController _ambientCtrl;
  bool _hapticFired = false;

  @override
  void initState() {
    super.initState();
    _ambientCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    )..repeat(reverse: true);

    _openCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1450),
    )
      ..addListener(() {
        if (!_hapticFired && _openCtrl.value >= 0.32) {
          _hapticFired = true;
          HapticFeedback.mediumImpact();
        }
      })
      ..forward();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _hapticFired = true;
      _ambientCtrl.stop();
      _openCtrl.value = 1;
    } else if (!_ambientCtrl.isAnimating) {
      _ambientCtrl.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _openCtrl.dispose();
    _ambientCtrl.dispose();
    super.dispose();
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

  (Color topBg, Color bottomBg, Color buttonBg, Color buttonShadow, Color buttonText)
      _stageColors() {
    switch (widget.tier) {
      case QuestBoxTier.bronze:
        return (
          const Color(0xFF2B1A0E),
          const Color(0xFF160E09),
          const Color(0xFFF5B87A),
          const Color(0xFFB56E32),
          const Color(0xFF1F1105),
        );
      case QuestBoxTier.sapphire:
        return (
          const Color(0xFF1CB0F6),
          const Color(0xFF0A7EC2),
          Colors.white,
          const Color(0xFFBAE6FD),
          const Color(0xFF075985),
        );
      case QuestBoxTier.amethyst:
        return (
          const Color(0xFF7C3AED),
          const Color(0xFF4C1D95),
          Colors.white,
          const Color(0xFFDDD6FE),
          const Color(0xFF4C1D95),
        );
      case QuestBoxTier.radiantGold:
        return (
          const Color(0xFFF59E0B),
          const Color(0xFFB45309),
          Colors.white,
          const Color(0xFFFDE68A),
          const Color(0xFF78350F),
        );
      case QuestBoxTier.monthlyGrand:
        return (
          const Color(0xFF5B21B6),
          const Color(0xFF1E1B4B),
          const Color(0xFFFFD84D),
          const Color(0xFFD98A00),
          const Color(0xFF2B1800),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final (topBg, bottomBg, btnBg, btnShadow, btnText) = _stageColors();
    final highlight = Color(widget.tier.highlightHex);
    final isGrandOrGold = widget.tier.tierOrder >= 3;

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Material(
        color: Colors.transparent,
        child: AnimatedBuilder(
          animation: Listenable.merge([_openCtrl, _ambientCtrl]),
          builder: (context, _) {
            final v = _openCtrl.value;
            final ambient = Curves.easeInOut.transform(_ambientCtrl.value);

            // Beat 1 (0.00..0.30): Squash & excited anticipation shake
            final chargeT = _interval(v, 0.00, 0.30);
            // Beat 2 (0.30..0.56): Lid springs wide open + burst rays & diamond fountain
            final openT = Curves.easeOutCubic.transform(_interval(v, 0.30, 0.56));
            final burstT = _interval(v, 0.30, 0.92);
            // Beat 3 (0.50..0.82): Glowing reward pill + title pop up cleanly
            final revealT = Curves.easeOutBack.transform(_interval(v, 0.48, 0.76));
            final ctaT = Curves.easeOutCubic.transform(_interval(v, 0.56, 0.80));

            var scaleX = 1.0;
            var scaleY = 1.0;
            var rotZ = 0.0;
            var offsetY = 0.0;

            if (v < 0.30) {
              // Anticipation squash + playful rattle
              final wobble = math.sin(chargeT * math.pi * 6);
              rotZ = wobble * 0.055 * math.sin(math.pi * chargeT);
              scaleX = 1.0 + 0.10 * math.sin(chargeT * math.pi);
              scaleY = 1.0 - 0.08 * math.sin(chargeT * math.pi);
              offsetY = 6.0 * math.sin(chargeT * math.pi);
            } else {
              // Pop-open spring recoil
              final popBounce = math.sin(_interval(v, 0.30, 0.50) * math.pi);
              scaleX = 1.0 + 0.08 * popBounce;
              scaleY = 1.0 + 0.12 * popBounce;
              offsetY = -14.0 * popBounce;
            }

            return Container(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: const Alignment(0, -0.06),
                  radius: 1.05,
                  colors: [topBg, bottomBg],
                ),
              ),
              child: SafeArea(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 22),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      // Top tier label pill
                      Opacity(
                        opacity: _interval(v, 0.05, 0.25),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.22),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.25),
                            ),
                          ),
                          child: Text(
                            widget.tier.titleFa,
                            style: context.tt.labelLarge?.copyWith(
                              color: Colors.white,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ),

                      // Center Opening Stage: Volumetric rays + Flying gems + Big crisp Chest + Reward Badge
                      Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          SizedBox(
                            width: 310,
                            height: 290,
                            child: Stack(
                              alignment: Alignment.center,
                              clipBehavior: Clip.none,
                              children: [
                                // Full volumetric sunburst & flying blue diamonds fountain
                                Positioned.fill(
                                  child: CustomPaint(
                                    key: const Key('chest_opening_burst_canvas'),
                                    painter: _FullScreenChestBurstPainter(
                                      tier: widget.tier,
                                      burstT: burstT,
                                      ambient: ambient,
                                    ),
                                  ),
                                ),

                                // Ora cheering playfully on top-right for Gold / Monthly Grand
                                if (isGrandOrGold && revealT > 0.05)
                                  Positioned(
                                    top: 4,
                                    right: 20,
                                    child: Opacity(
                                      opacity: revealT.clamp(0.0, 1.0),
                                      child: Transform.scale(
                                        scale: (0.65 + 0.35 * revealT).clamp(0.0, 1.15),
                                        child: const AnimatedPolandPanda(
                                          mood: PandaMood.happySpinCheer,
                                          size: 68,
                                        ),
                                      ),
                                    ),
                                  ),

                                // Glowing floating Diamond Reward pill emerging from inside the chest!
                                if (revealT > 0.04)
                                  Positioned(
                                    top: 24 + 34 * (1 - revealT.clamp(0.0, 1.0)),
                                    child: Opacity(
                                      opacity: revealT.clamp(0.0, 1.0),
                                      child: Transform.scale(
                                        scale: (0.65 + 0.35 * revealT).clamp(0.0, 1.2),
                                        child: Container(
                                          key: const Key('chest_reward_amount_pill'),
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 20,
                                            vertical: 10,
                                          ),
                                          decoration: BoxDecoration(
                                            color: const Color(0xFF0E1318),
                                            borderRadius: BorderRadius.circular(20),
                                            border: Border.all(
                                              color: highlight,
                                              width: 2.2,
                                            ),
                                            boxShadow: [
                                              BoxShadow(
                                                color: highlight.withValues(alpha: 0.45),
                                                blurRadius: 24,
                                                spreadRadius: 1,
                                              ),
                                            ],
                                          ),
                                          child: Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              Text(
                                                '\u200E+${_toPersianDigits(widget.rewardGems)}',
                                                style: const TextStyle(
                                                  fontSize: 28,
                                                  fontWeight: FontWeight.w900,
                                                  color: Colors.white,
                                                ),
                                              ),
                                              const SizedBox(width: 8),
                                              const Icon(Icons.diamond_outlined, color: Color(0xff8adfff)),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),

                                // Hero Crisp Vector Chest (`168×168`)
                                Positioned(
                                  bottom: 14,
                                  child: Transform.translate(
                                    offset: Offset(0, offsetY),
                                    child: Transform.rotate(
                                      angle: rotZ,
                                      child: Transform(
                                        alignment: Alignment.bottomCenter,
                                        transform: Matrix4.diagonal3Values(scaleX, scaleY, 1.0),
                                        child: CustomPaint(
                                          key: const Key('chest_opening_hero_canvas'),
                                          size: const Size(168, 168),
                                          painter: _CleanVectorChestPainter(
                                            tier: widget.tier,
                                            openProgress: openT.clamp(0.0, 1.0),
                                            isDark: true,
                                            shimmerPhase: ambient,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),

                          const SizedBox(height: 10),

                          Opacity(
                            opacity: revealT.clamp(0.0, 1.0),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  'آفرین! ${_toPersianDigits(widget.rewardGems)} الماس گرفتی',
                                  textAlign: TextAlign.center,
                                  style: context.tt.headlineSmall?.copyWith(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  widget.questTitleFa,
                                  textAlign: TextAlign.center,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: context.tt.bodyMedium?.copyWith(
                                    color: Colors.white.withValues(alpha: 0.86),
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),

                      // Bottom Tactile Continue Button
                      SizedBox(
                        width: double.infinity,
                        child: Opacity(
                          opacity: ctaT.clamp(0.0, 1.0),
                          child: Transform.translate(
                            offset: Offset(0, 18 * (1 - ctaT)),
                            child: TactileButton(
                              key: const Key('chest_opening_collect_cta'),
                              text: 'ادامه',
                              backgroundColor: btnBg,
                              shadowColor: btnShadow,
                              textColor: btnText,
                              onPressed: () => Navigator.of(context).pop(),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

/// Paints volumetric rising light beams, expanding golden shockwave ring, 4-point diamond
/// stars, and a fountain of faceted sky-blue diamonds bursting upward out of the opened chest!
class _FullScreenChestBurstPainter extends CustomPainter {
  final QuestBoxTier tier;
  final double burstT;
  final double ambient;

  const _FullScreenChestBurstPainter({
    required this.tier,
    required this.burstT,
    required this.ambient,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final origin = Offset(size.width * 0.50, size.height * 0.62);
    final highlight = Color(tier.highlightHex);

    // Ambient floating corner sparkles even before lid opens
    final ambPaint = Paint()..color = Colors.white.withValues(alpha: 0.45 + 0.35 * ambient);
    _drawFourPointStar(canvas, Offset(size.width * 0.12, size.height * 0.72), 6.5, ambPaint);
    _drawFourPointStar(canvas, Offset(size.width * 0.88, size.height * 0.64), 8.0, ambPaint);
    _drawFourPointStar(canvas, Offset(size.width * 0.20, size.height * 0.24), 5.5, ambPaint);

    if (burstT <= 0.01) return;

    final ease = Curves.easeOutCubic.transform(burstT);

    // 1. Volumetric rotating light cone fanning upward out of the chest cavity
    final beamAlpha = (0.36 * math.sin(math.min(burstT * 1.4, 1.0) * math.pi * 0.5)).clamp(0.0, 0.36);
    for (var i = -2; i <= 2; i++) {
      final spread = i * 0.23 + (ambient - 0.5) * 0.04;
      final rayPath = Path()
        ..moveTo(origin.dx, origin.dy)
        ..lineTo(
          origin.dx + math.sin(spread - 0.09) * 190 * ease,
          origin.dy - math.cos(spread - 0.09) * 190 * ease,
        )
        ..lineTo(
          origin.dx + math.sin(spread + 0.09) * 190 * ease,
          origin.dy - math.cos(spread + 0.09) * 190 * ease,
        )
        ..close();

      canvas.drawPath(
        rayPath,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.bottomCenter,
            end: Alignment.topCenter,
            colors: [
              Colors.white.withValues(alpha: beamAlpha),
              highlight.withValues(alpha: beamAlpha * 0.4),
              Colors.transparent,
            ],
          ).createShader(Rect.fromCircle(center: origin, radius: 190)),
      );
    }

    // 2. Crisp expanding shockwave ring
    if (burstT < 0.72) {
      final ringT = (burstT / 0.72).clamp(0.0, 1.0);
      canvas.drawCircle(
        origin,
        34 + 108 * Curves.easeOutCubic.transform(ringT),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 5.0 * (1.0 - ringT)
          ..color = Colors.white.withValues(alpha: 0.75 * (1.0 - ringT)),
      );
    }

    // 3. Celebratory fountain of faceted blue diamonds & 4-point golden stars arcing outward
    const particleCount = 12;
    for (var i = 0; i < particleCount; i++) {
      final norm = (i / (particleCount - 1)) * 2 - 1; // -1..+1
      final angle = norm * 1.25; // upward fan
      final velocity = 115.0 + (i % 3) * 34.0;
      final px = origin.dx + math.sin(angle) * velocity * ease;
      // Parabolic arc with gentle gravity
      final py = origin.dy - math.cos(angle) * velocity * ease + 48.0 * burstT * burstT;
      final alpha = burstT < 0.70 ? 1.0 : (1.0 - (burstT - 0.70) / 0.30).clamp(0.0, 1.0);

      if (i % 2 == 0) {
        // Crisp faceted sky-blue diamond
        _drawFacetedDiamond(canvas, Offset(px, py), 8.5 + (i % 3) * 2.0, alpha);
      } else {
        // Bright 4-point sparkle star
        _drawFourPointStar(
          canvas,
          Offset(px, py),
          8.0 + (i % 2) * 3.5,
          Paint()..color = (i % 3 == 0 ? Colors.white : highlight).withValues(alpha: alpha),
        );
      }
    }
  }

  void _drawFacetedDiamond(Canvas canvas, Offset c, double r, double alpha) {
    final outer = Path()
      ..moveTo(c.dx, c.dy - r)
      ..lineTo(c.dx + r * 0.82, c.dy - r * 0.15)
      ..lineTo(c.dx, c.dy + r)
      ..lineTo(c.dx - r * 0.82, c.dy - r * 0.15)
      ..close();
    canvas.drawPath(outer, Paint()..color = const Color(0xFF38BDF8).withValues(alpha: alpha));

    final topFacet = Path()
      ..moveTo(c.dx, c.dy - r)
      ..lineTo(c.dx + r * 0.45, c.dy - r * 0.15)
      ..lineTo(c.dx - r * 0.45, c.dy - r * 0.15)
      ..close();
    canvas.drawPath(topFacet, Paint()..color = const Color(0xFFE0F2FE).withValues(alpha: alpha));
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

  @override
  bool shouldRepaint(covariant _FullScreenChestBurstPainter oldDelegate) =>
      oldDelegate.burstT != burstT ||
      oldDelegate.ambient != ambient ||
      oldDelegate.tier != tier;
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
    final tint = Color.lerp(Color(tier.primaryHex), colors.onSurface, .22)!;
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
              if (!claimed) Text('${tier.questPoints} امتیاز ماهانه',
                style: Theme.of(context).textTheme.labelSmall),
            ])),
            const SizedBox(width: 10),
            QuestBoxBadge(tier: tier, size: 56, isOpened: claimed, isReadyToOpen: action),
          ]),
        ),
      ),
    );
  }
}
