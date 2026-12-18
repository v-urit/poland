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

  ({
    Color panelTop,
    Color panelBottom,
    Color interior,
    Color trimMain,
    Color trimHighlight,
    Color trimShadow,
    Color claspOuter,
    Color claspInner,
  }) _palette() {
    if (isLocked) {
      return isDark
          ? (
              panelTop: const Color(0xFF333D47),
              panelBottom: const Color(0xFF252D35),
              interior: const Color(0xFF181E24),
              trimMain: const Color(0xFF505D6B),
              trimHighlight: const Color(0xFF667585),
              trimShadow: const Color(0xFF3B4652),
              claspOuter: const Color(0xFF64748B),
              claspInner: const Color(0xFF94A3B8),
            )
          : (
              panelTop: const Color(0xFFCBD5E1),
              panelBottom: const Color(0xFFB3C0D0),
              interior: const Color(0xFF94A3B8),
              trimMain: const Color(0xFFE2E8F0),
              trimHighlight: const Color(0xFFF1F5F9),
              trimShadow: const Color(0xFF94A3B8),
              claspOuter: const Color(0xFFCBD5E1),
              claspInner: const Color(0xFFF8FAFC),
            );
    }

    switch (tier) {
      case QuestBoxTier.bronze:
        return (
          panelTop: const Color(0xFFC8742D),
          panelBottom: const Color(0xFFA0531A),
          interior: const Color(0xFF6E380F),
          trimMain: const Color(0xFFF5CCA8),
          trimHighlight: const Color(0xFFFFE5CC),
          trimShadow: const Color(0xFFD59B6C),
          claspOuter: const Color(0xFFF5CCA8),
          claspInner: const Color(0xFFFFFFFF),
        );
      case QuestBoxTier.sapphire:
        return (
          panelTop: const Color(0xFF22B8FF),
          panelBottom: const Color(0xFF0E90D9),
          interior: const Color(0xFF0A4F7A),
          trimMain: const Color(0xFFFFD43B),
          trimHighlight: const Color(0xFFFFEA8A),
          trimShadow: const Color(0xFFE59E00),
          claspOuter: const Color(0xFFFFD43B),
          claspInner: const Color(0xFFFFFBEA),
        );
      case QuestBoxTier.amethyst:
        return (
          panelTop: const Color(0xFFA855F7),
          panelBottom: const Color(0xFF7E22CE),
          interior: const Color(0xFF431173),
          trimMain: const Color(0xFFFFD43B),
          trimHighlight: const Color(0xFFFFEA8A),
          trimShadow: const Color(0xFFE59E00),
          claspOuter: const Color(0xFFFFD43B),
          claspInner: const Color(0xFFFFFBEA),
        );
      case QuestBoxTier.radiantGold:
        return (
          panelTop: const Color(0xFFFF7A1A),
          panelBottom: const Color(0xFFE55300),
          interior: const Color(0xFF7A2800),
          trimMain: const Color(0xFFFFE047),
          trimHighlight: const Color(0xFFFFF5A8),
          trimShadow: const Color(0xFFF09D00),
          claspOuter: const Color(0xFFFFE047),
          claspInner: const Color(0xFFFFFFFF),
        );
      case QuestBoxTier.monthlyGrand:
        return (
          panelTop: const Color(0xFF6D28D9),
          panelBottom: const Color(0xFF3B0764),
          interior: const Color(0xFF210540),
          trimMain: const Color(0xFFFFD84D),
          trimHighlight: const Color(0xFFFFF3A3),
          trimShadow: const Color(0xFFD98A00),
          claspOuter: const Color(0xFFFFD84D),
          claspInner: const Color(0xFFFFFFFF),
        );
    }
  }

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final p = _palette();
    final openT = openProgress.clamp(0.0, 1.0);

    // 0. Soft radial aura behind ready-to-open chests (pure feathered gradient, zero hard edge)
    if (!isLocked && openT < 0.1 && shimmerPhase > 0.02) {
      final auraCenter = Offset(w * 0.50, h * 0.52);
      final auraR = w * 0.64;
      canvas.drawCircle(
        auraCenter,
        auraR,
        Paint()
          ..shader = RadialGradient(
            colors: [
              p.trimHighlight.withValues(alpha: (0.28 * shimmerPhase).clamp(0.0, 0.32)),
              p.panelTop.withValues(alpha: (0.12 * shimmerPhase).clamp(0.0, 0.16)),
              Colors.transparent,
            ],
            stops: const [0.0, 0.52, 1.0],
          ).createShader(Rect.fromCircle(center: auraCenter, radius: auraR)),
      );
    }

    // 1. Soft grounded shadow under the chest
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.13, h * 0.81, w * 0.74, h * 0.12),
        Radius.circular(h * 0.06),
      ),
      Paint()..color = Colors.black.withValues(alpha: isDark ? 0.36 : 0.14),
    );

    // 2. When lid opens, paint the hinged back-lid behind the base cavity first!
    if (openT > 0.04) {
      _paintOpenedLidBack(canvas, w, h, p, openT);
    }

    // 3. Tapered chest base (crisp flat-3D wooden/colored panel + dark interior cavity when open)
    final baseTopY = h * (0.46 + 0.02 * openT);
    final baseBotY = h * 0.86;
    final basePath = Path()
      ..moveTo(w * 0.14, baseTopY)
      ..lineTo(w * 0.86, baseTopY)
      ..lineTo(w * 0.81, baseBotY - h * 0.06)
      ..quadraticBezierTo(w * 0.80, baseBotY, w * 0.73, baseBotY)
      ..lineTo(w * 0.27, baseBotY)
      ..quadraticBezierTo(w * 0.20, baseBotY, w * 0.19, baseBotY - h * 0.06)
      ..close();

    // Base fill
    canvas.drawPath(
      basePath,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [p.panelTop, p.panelBottom],
        ).createShader(Rect.fromLTWH(0, baseTopY, w, baseBotY - baseTopY)),
    );

    // Clean recessed interior panel visible when opened (like Screenshot 1 row 1 & Screenshot 2!)
    if (openT > 0.12) {
      final cavityTop = baseTopY + h * 0.02;
      final cavityBot = baseTopY + h * (0.24 * openT);
      final cavityRect = RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.23, cavityTop, w * 0.54, cavityBot - cavityTop),
        Radius.circular(w * 0.03),
      );
      canvas.drawRRect(cavityRect, Paint()..color = p.interior);

      // Warm golden inner gleam rising from inside the open chest
      if (!isLocked) {
        canvas.drawRRect(
          cavityRect,
          Paint()
            ..shader = LinearGradient(
              begin: Alignment.bottomCenter,
              end: Alignment.topCenter,
              colors: [
                p.trimHighlight.withValues(alpha: 0.32 * openT),
                Colors.transparent,
              ],
            ).createShader(cavityRect.outerRect),
        );
      }
    }

    // Diagonal crisp glossy facet on front panel (when closed)
    if (openT < 0.45 && !isLocked) {
      final sheenAlpha = (1.0 - openT / 0.45) * 0.22;
      canvas.save();
      canvas.clipPath(basePath);
      final sheen = Path()
        ..moveTo(w * 0.26, baseTopY)
        ..lineTo(w * 0.48, baseTopY)
        ..lineTo(w * 0.34, baseBotY)
        ..lineTo(w * 0.18, baseBotY)
        ..close();
      canvas.drawPath(sheen, Paint()..color = Colors.white.withValues(alpha: sheenAlpha));
      canvas.restore();
    }

    // Thick vertical metallic corner straps on base left & right
    final strapW = w * 0.105;
    final leftStrap = Path()
      ..moveTo(w * 0.14, baseTopY)
      ..lineTo(w * 0.14 + strapW, baseTopY)
      ..lineTo(w * 0.19 + strapW, baseBotY)
      ..lineTo(w * 0.21, baseBotY)
      ..quadraticBezierTo(w * 0.18, baseBotY, w * 0.175, baseBotY - h * 0.05)
      ..close();
    final rightStrap = Path()
      ..moveTo(w * 0.86 - strapW, baseTopY)
      ..lineTo(w * 0.86, baseTopY)
      ..lineTo(w * 0.825, baseBotY - h * 0.05)
      ..quadraticBezierTo(w * 0.82, baseBotY, w * 0.79, baseBotY)
      ..lineTo(w * 0.81 - strapW, baseBotY)
      ..close();

    final strapPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [p.trimHighlight, p.trimMain, p.trimShadow],
      ).createShader(Rect.fromLTWH(0, baseTopY, w, baseBotY - baseTopY));

    canvas.drawPath(leftStrap, strapPaint);
    canvas.drawPath(rightStrap, strapPaint);

    // Clean bottom metallic trim rim (gives the chest crisp grounded polish)
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.18, baseBotY - h * 0.075, w * 0.64, h * 0.075),
        Radius.circular(h * 0.035),
      ),
      Paint()..color = p.trimShadow,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.19, baseBotY - h * 0.082, w * 0.62, h * 0.048),
        Radius.circular(h * 0.024),
      ),
      Paint()..color = p.trimMain,
    );

    // 4. Closed / Hinge-Opening Front Lid
    if (openT < 0.78) {
      final lidAlpha = openT < 0.35 ? 1.0 : (1.0 - (openT - 0.35) / 0.43).clamp(0.0, 1.0);
      canvas.save();
      // Squash lid upward smoothly as it swings back open
      final squashY = (1.0 - openT * 0.85).clamp(0.15, 1.0);
      final liftY = -h * 0.16 * openT;
      canvas.translate(w * 0.50, baseTopY + liftY);
      canvas.scale(1.0 + 0.03 * openT, squashY);
      canvas.translate(-w * 0.50, -baseTopY);
      _paintClosedLid(canvas, w, h, baseTopY, p, lidAlpha);
      canvas.restore();
    } else {
      // Crisp top lip rim on the opened chest base + open clasp latch
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(w * 0.12, baseTopY - h * 0.04, w * 0.76, h * 0.085),
          Radius.circular(h * 0.042),
        ),
        Paint()..color = p.trimMain,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(w * 0.13, baseTopY - h * 0.04, w * 0.74, h * 0.035),
          Radius.circular(h * 0.02),
        ),
        Paint()..color = p.trimHighlight,
      );
      _paintCenterClasp(canvas, Offset(w * 0.50, baseTopY + h * 0.005), w * 0.115, p);
    }

    if (!isLocked) {
      // A cut gemstone set in the clasp catches the light as the lid lifts.
      final center = Offset(w * .5, baseTopY + h * .005);
      final radius = w * .083;
      final jewel = Path()
        ..moveTo(center.dx, center.dy - radius)
        ..lineTo(center.dx + radius * .82, center.dy)
        ..lineTo(center.dx, center.dy + radius)
        ..lineTo(center.dx - radius * .82, center.dy)
        ..close();
      canvas.drawPath(jewel, Paint()..shader = const LinearGradient(
        begin: Alignment.topLeft, end: Alignment.bottomRight,
        colors: [Color(0xffefffff), Color(0xff41e6fa), Color(0xff3151bc)],
      ).createShader(jewel.getBounds()));
      canvas.drawPath(jewel, Paint()..style = PaintingStyle.stroke
        ..strokeWidth = w * .014
        ..color = p.trimHighlight);
      if (openT > 0 && openT < 1) {
        final lift = math.sin(openT * math.pi);
        for (final side in [-1, 1]) {
          _drawFourPointStar(canvas, Offset(w * (.5 + side * (.14 + .22 * openT)),
            h * (.39 - .30 * openT)), w * .073 * lift, Paint()..color = p.trimHighlight);
        }
      }
    }

    // 5. Crisp 4-point shimmer sparkle when ready to open or Radiant Gold / Monthly Grand
    if (!isLocked && (shimmerPhase > 0.02 || tier.tierOrder >= 3)) {
      final sAlpha = shimmerPhase > 0.02
          ? (0.55 + 0.45 * math.sin(shimmerPhase * math.pi))
          : 0.78;
      _drawFourPointStar(
        canvas,
        Offset(w * 0.84, h * 0.17),
        w * (0.07 + 0.02 * shimmerPhase),
        Paint()..color = Colors.white.withValues(alpha: sAlpha.clamp(0.0, 1.0)),
      );
      if (tier.tierOrder >= 3) {
        _drawFourPointStar(
          canvas,
          Offset(w * 0.17, h * 0.24),
          w * 0.052,
          Paint()..color = p.trimHighlight.withValues(alpha: sAlpha.clamp(0.0, 1.0)),
        );
      }
    }
  }

  /// Domed closed chest lid with left/right curved gold/bronze straps, horizontal seam bar,
  /// diagonal shine stripe, and iconic central rounded emblem clasp.
  void _paintClosedLid(
    Canvas canvas,
    double w,
    double h,
    double seamY,
    ({
      Color panelTop,
      Color panelBottom,
      Color interior,
      Color trimMain,
      Color trimHighlight,
      Color trimShadow,
      Color claspOuter,
      Color claspInner,
    }) p,
    double alpha,
  ) {
    final lidTop = h * 0.17;
    final lidPath = Path()
      ..moveTo(w * 0.11, seamY)
      ..lineTo(w * .11, lidTop + h * .18)
      ..cubicTo(w * .11, lidTop + h * .04, w * .27, lidTop - h * .025, w * .5, lidTop - h * .025)
      ..cubicTo(w * .73, lidTop - h * .025, w * .89, lidTop + h * .04, w * .89, lidTop + h * .18)
      ..lineTo(w * 0.89, seamY)
      ..close();

    // Lid panel fill
    canvas.drawPath(
      lidPath,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            p.panelTop.withValues(alpha: alpha),
            p.panelBottom.withValues(alpha: alpha),
          ],
        ).createShader(Rect.fromLTWH(0, lidTop, w, seamY - lidTop)),
    );

    canvas.drawPath(lidPath, Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * .018
      ..color = p.trimHighlight.withValues(alpha: alpha * .75));

    // Clean diagonal glossy reflection on lid
    if (!isLocked) {
      canvas.save();
      canvas.clipPath(lidPath);
      final sweep = .09 * math.sin(shimmerPhase * math.pi * 2);
      canvas.translate(w * sweep, 0);
      final shine = Path()
        ..moveTo(w * 0.34, lidTop)
        ..lineTo(w * 0.56, lidTop)
        ..lineTo(w * 0.42, seamY)
        ..lineTo(w * 0.24, seamY)
        ..close();
      canvas.drawPath(shine, Paint()..color = Colors.white.withValues(alpha: 0.24 * alpha));
      canvas.restore();
    }

    // Thick left & right arched metallic trim straps wrapping smoothly over the lid
    final strapW = w * 0.12;
    canvas.save();
    canvas.clipPath(lidPath);
    final trimGrad = LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [
        p.trimHighlight.withValues(alpha: alpha),
        p.trimMain.withValues(alpha: alpha),
      ],
    );
    final leftBand = Rect.fromLTWH(w * 0.10, lidTop, strapW + w * 0.02, seamY - lidTop);
    final rightBand = Rect.fromLTWH(w * 0.88 - strapW, lidTop, strapW + w * 0.02, seamY - lidTop);
    canvas.drawRect(leftBand, Paint()..shader = trimGrad.createShader(leftBand));
    canvas.drawRect(rightBand, Paint()..shader = trimGrad.createShader(rightBand));
    canvas.restore();

    // Subtle top domed rim highlight
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.25, lidTop + h * 0.025, w * 0.50, h * 0.036),
        Radius.circular(h * 0.018),
      ),
      Paint()..color = Colors.white.withValues(alpha: (isLocked ? 0.12 : 0.32) * alpha),
    );

    // Horizontal metallic seam bar across the lid lip (overhanging slightly like Screenshot 1 & 2)
    final barShadow = RRect.fromRectAndRadius(
      Rect.fromLTWH(w * 0.095, seamY - h * 0.03, w * 0.81, h * 0.105),
      Radius.circular(h * 0.05),
    );
    canvas.drawRRect(barShadow, Paint()..color = p.trimShadow.withValues(alpha: alpha));

    final barTop = RRect.fromRectAndRadius(
      Rect.fromLTWH(w * 0.095, seamY - h * 0.055, w * 0.81, h * 0.095),
      Radius.circular(h * 0.048),
    );
    canvas.drawRRect(
      barTop,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            p.trimHighlight.withValues(alpha: alpha),
            p.trimMain.withValues(alpha: alpha),
          ],
        ).createShader(barTop.outerRect),
    );

    // Centered crisp emblem clasp
    _paintCenterClasp(canvas, Offset(w * 0.50, seamY + h * 0.01), w * 0.125, p, alpha: alpha);
  }

  /// Hinged opened lid visible rising cleanly behind the open chest cavity
  /// (matching Screenshot 1 Row 1 & Screenshot 2's opened wooden chest!).
  void _paintOpenedLidBack(
    Canvas canvas,
    double w,
    double h,
    ({
      Color panelTop,
      Color panelBottom,
      Color interior,
      Color trimMain,
      Color trimHighlight,
      Color trimShadow,
      Color claspOuter,
      Color claspInner,
    }) p,
    double openT,
  ) {
    final lidHeight = h * (0.31 * openT);
    final lidTop = h * 0.45 - lidHeight;
    final lidBottom = h * 0.48;

    final openLidRect = RRect.fromRectAndCorners(
      Rect.fromLTWH(w * 0.14, lidTop, w * 0.72, lidBottom - lidTop),
      topLeft: Radius.circular(w * 0.14),
      topRight: Radius.circular(w * 0.14),
    );

    // Back lid panel
    canvas.drawRRect(
      openLidRect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [p.panelTop, p.panelBottom],
        ).createShader(openLidRect.outerRect),
    );

    // Left & right metallic trim rails on open lid
    final railW = w * 0.105;
    canvas.drawRRect(
      RRect.fromRectAndCorners(
        Rect.fromLTWH(w * 0.14, lidTop, railW, lidBottom - lidTop),
        topLeft: Radius.circular(w * 0.09),
        topRight: Radius.circular(w * 0.04),
      ),
      Paint()..color = p.trimMain,
    );
    canvas.drawRRect(
      RRect.fromRectAndCorners(
        Rect.fromLTWH(w * 0.86 - railW, lidTop, railW, lidBottom - lidTop),
        topLeft: Radius.circular(w * 0.04),
        topRight: Radius.circular(w * 0.09),
      ),
      Paint()..color = p.trimMain,
    );

    // Bright top lip edge of the hinged lid
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.15, lidTop, w * 0.70, h * 0.048 * openT),
        Radius.circular(h * 0.024),
      ),
      Paint()..color = p.trimHighlight,
    );
  }

  /// Iconic centered rounded shield-gem clasp right on the chest seam.
  void _paintCenterClasp(
    Canvas canvas,
    Offset c,
    double r,
    ({
      Color panelTop,
      Color panelBottom,
      Color interior,
      Color trimMain,
      Color trimHighlight,
      Color trimShadow,
      Color claspOuter,
      Color claspInner,
    }) p, {
    double alpha = 1.0,
  }) {
    // Subtle drop shadow under clasp
    canvas.drawCircle(
      c.translate(0, r * 0.18),
      r * 1.04,
      Paint()..color = p.trimShadow.withValues(alpha: 0.85 * alpha),
    );
    // Outer metallic ring
    canvas.drawCircle(
      c,
      r * 1.02,
      Paint()..color = p.claspOuter.withValues(alpha: alpha),
    );
    // Crisp bright inner core
    canvas.drawCircle(
      c,
      r * 0.68,
      Paint()..color = p.claspInner.withValues(alpha: alpha),
    );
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
                                              const Text('💎', style: TextStyle(fontSize: 24)),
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
                              text: 'برداشت +${_toPersianDigits(widget.rewardGems)} الماس 💎',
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
