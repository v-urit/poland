import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../data/models/models.dart';

/// Custom-drawn 3D sculpted Trophy Cup for all 10 Duolingo-equivalent Poland Leagues:
/// Bronze -> Silver -> Gold -> Sapphire -> Ruby -> Emerald -> Amethyst -> Pearl -> Obsidian -> Diamond.
/// Exact 1-to-1 Flutter Canvas port of LeagueTrophyBadge.kt.
class LeagueTrophyBadge extends StatefulWidget {
  final LeagueTier tier;
  final double size;
  final bool locked;
  final bool isCurrent;

  const LeagueTrophyBadge({
    super.key,
    required this.tier,
    this.size = 64,
    this.locked = false,
    this.isCurrent = false,
  });

  @override
  State<LeagueTrophyBadge> createState() => _LeagueTrophyBadgeState();
}

class _LeagueTrophyBadgeState extends State<LeagueTrophyBadge>
    with TickerProviderStateMixin {
  AnimationController? _shimmerCtrl;
  AnimationController? _glowCtrl;

  bool get _animateActive => widget.isCurrent && !widget.locked;

  @override
  void initState() {
    super.initState();
    _syncControllers();
  }

  @override
  void didUpdateWidget(covariant LeagueTrophyBadge oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.isCurrent != widget.isCurrent || oldWidget.locked != widget.locked) {
      _syncControllers();
    }
  }

  void _syncControllers() {
    if (_animateActive) {
      _shimmerCtrl ??= AnimationController(
        vsync: this,
        duration: const Duration(milliseconds: 2400),
      )..repeat();
      _glowCtrl ??= AnimationController(
        vsync: this,
        duration: const Duration(milliseconds: 1200),
      )..repeat(reverse: true);
    } else {
      _shimmerCtrl?.dispose();
      _shimmerCtrl = null;
      _glowCtrl?.dispose();
      _glowCtrl = null;
    }
  }

  @override
  void dispose() {
    _shimmerCtrl?.dispose();
    _glowCtrl?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    Widget paintWidget(double shimmer, double glowPulse) {
      return Semantics(
        label: widget.tier.titleFa,
        child: SizedBox(
          width: widget.size,
          height: widget.size,
          child: CustomPaint(
            painter: _LeagueTrophyPainter(
              tier: widget.tier,
              isLocked: widget.locked,
              isCurrent: widget.isCurrent,
              shimmer: shimmer,
              glowPulse: glowPulse,
            ),
          ),
        ),
      );
    }

    if (!_animateActive || _shimmerCtrl == null || _glowCtrl == null) {
      return paintWidget(0.0, 1.0);
    }

    return AnimatedBuilder(
      animation: Listenable.merge([_shimmerCtrl!, _glowCtrl!]),
      builder: (_, __) {
        final glowT = Curves.easeInOut.transform(_glowCtrl!.value);
        final glowPulse = 0.88 + 0.24 * glowT;
        return paintWidget(_shimmerCtrl!.value, glowPulse);
      },
    );
  }
}

class _LeagueTrophyPainter extends CustomPainter {
  final LeagueTier tier;
  final bool isLocked;
  final bool isCurrent;
  final double shimmer;
  final double glowPulse;

  const _LeagueTrophyPainter({
    required this.tier,
    required this.isLocked,
    required this.isCurrent,
    required this.shimmer,
    required this.glowPulse,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final cx = w * 0.5;
    final outlineW = (w * 0.032).clamp(1.6, 4.5);

    final mainColor = isLocked ? const Color(0xFFB5BEC4) : Color(tier.accentHex);
    final lightColor = isLocked ? const Color(0xFFD5DCE0) : Color(tier.highlightHex);
    final darkColor = isLocked ? const Color(0xFF7D8991) : Color(tier.shadowHex);
    final gemColor = isLocked ? const Color(0xFF939FA6) : Color(tier.gemHex);
    final strokeColor = isLocked ? const Color(0xFF68747C) : darkColor;

    // Subtle glowing aura behind active league trophy
    if (isCurrent && !isLocked) {
      final auraRadius = w * 0.50 * glowPulse;
      final auraCenter = Offset(cx, h * 0.45);
      canvas.drawCircle(
        auraCenter,
        auraRadius,
        Paint()
          ..shader = RadialGradient(
            colors: [mainColor.withValues(alpha: 0.34), Colors.transparent],
          ).createShader(Rect.fromCircle(center: auraCenter, radius: auraRadius)),
      );
    }

    // 1. Curved Left & Right Trophy Handles
    final leftHandle = Path()
      ..moveTo(cx - w * 0.24, h * 0.24)
      ..cubicTo(cx - w * 0.45, h * 0.24, cx - w * 0.44, h * 0.54, cx - w * 0.18, h * 0.52);
    final rightHandle = Path()
      ..moveTo(cx + w * 0.24, h * 0.24)
      ..cubicTo(cx + w * 0.45, h * 0.24, cx + w * 0.44, h * 0.54, cx + w * 0.18, h * 0.52);

    final outerHandlePaint = Paint()
      ..color = darkColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.075
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    canvas.drawPath(leftHandle, outerHandlePaint);
    canvas.drawPath(rightHandle, outerHandlePaint);

    final innerHandlePaint = Paint()
      ..color = lightColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.042
      ..strokeCap = StrokeCap.round;
    canvas.drawPath(leftHandle, innerHandlePaint);
    canvas.drawPath(rightHandle, innerHandlePaint);

    // 2. Sculpted Pedestal Stem & Base
    final stemRect = Rect.fromLTRB(cx - w * 0.13, h * 0.62, cx + w * 0.13, h * 0.77);
    final stemPath = Path()
      ..moveTo(cx - w * 0.08, h * 0.62)
      ..lineTo(cx + w * 0.08, h * 0.62)
      ..lineTo(cx + w * 0.13, h * 0.77)
      ..lineTo(cx - w * 0.13, h * 0.77)
      ..close();
    canvas.drawPath(
      stemPath,
      Paint()
        ..shader = LinearGradient(
          colors: [darkColor, lightColor, mainColor, darkColor],
        ).createShader(stemRect),
    );
    canvas.drawPath(
      stemPath,
      Paint()
        ..color = strokeColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = outlineW * 0.8,
    );

    // Upper pedestal tier
    final upperPedRect = Rect.fromLTWH(cx - w * 0.22, h * 0.75, w * 0.44, h * 0.08);
    canvas.drawRRect(
      RRect.fromRectAndRadius(upperPedRect, Radius.circular(w * 0.04)),
      Paint()
        ..shader = LinearGradient(
          colors: [darkColor, mainColor, lightColor, darkColor],
        ).createShader(upperPedRect),
    );

    // Lower heavy plinth base
    final baseDark = isLocked ? const Color(0xFF6B7780) : const Color(0xFF2F2824);
    final baseMid = isLocked ? const Color(0xFF839099) : const Color(0xFF4A3F39);
    final plinthRect = Rect.fromLTWH(cx - w * 0.29, h * 0.82, w * 0.58, h * 0.12);
    canvas.drawRRect(
      RRect.fromRectAndRadius(plinthRect, Radius.circular(w * 0.045)),
      Paint()
        ..shader = LinearGradient(
          colors: [baseDark, baseMid, baseDark],
        ).createShader(plinthRect),
    );

    // Gold/metal nameplate strip on plinth
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(cx - w * 0.14, h * 0.855, w * 0.28, h * 0.045),
        Radius.circular(w * 0.02),
      ),
      Paint()..color = lightColor.withValues(alpha: 0.9),
    );

    // 3. Main Trophy Goblet Chalice Body
    final cupPath = Path()
      ..moveTo(cx - w * 0.27, h * 0.18)
      ..lineTo(cx + w * 0.27, h * 0.18)
      ..cubicTo(cx + w * 0.27, h * 0.48, cx + w * 0.18, h * 0.64, cx, h * 0.65)
      ..cubicTo(cx - w * 0.18, h * 0.64, cx - w * 0.27, h * 0.48, cx - w * 0.27, h * 0.18)
      ..close();
    canvas.drawPath(
      cupPath,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [lightColor, mainColor, darkColor],
        ).createShader(Rect.fromLTRB(cx - w * 0.28, h * 0.18, cx + w * 0.28, h * 0.66)),
    );
    canvas.drawPath(
      cupPath,
      Paint()
        ..color = strokeColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = outlineW
        ..strokeJoin = StrokeJoin.round,
    );

    // Glossy metallic specular highlight band along left curve of goblet
    final glossPath = Path()
      ..moveTo(cx - w * 0.18, h * 0.23)
      ..cubicTo(cx - w * 0.18, h * 0.40, cx - w * 0.13, h * 0.52, cx - w * 0.07, h * 0.56);
    canvas.drawPath(
      glossPath,
      Paint()
        ..color = Colors.white.withValues(alpha: isLocked ? 0.25 : 0.48)
        ..style = PaintingStyle.stroke
        ..strokeWidth = w * 0.048
        ..strokeCap = StrokeCap.round,
    );

    // Top sculpted rim lip
    final rimRect = Rect.fromLTWH(cx - w * 0.30, h * 0.14, w * 0.60, h * 0.075);
    final rimRRect = RRect.fromRectAndRadius(rimRect, Radius.circular(w * 0.04));
    canvas.drawRRect(
      rimRRect,
      Paint()
        ..shader = LinearGradient(
          colors: [darkColor, lightColor, mainColor, darkColor],
        ).createShader(rimRect),
    );
    canvas.drawRRect(
      rimRRect,
      Paint()
        ..color = strokeColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = outlineW * 0.8,
    );

    // 4. Center Emblem Jewel (faceted diamond / star / pearl / padlock per tier!)
    final emblemCenter = Offset(cx, h * 0.39);
    final emblemR = w * 0.115;

    if (isLocked) {
      canvas.drawCircle(
        emblemCenter,
        emblemR * 0.8,
        Paint()..color = Colors.white.withValues(alpha: 0.8),
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(
            emblemCenter.dx - emblemR * 0.45,
            emblemCenter.dy - emblemR * 0.1,
            emblemR * 0.9,
            emblemR * 0.65,
          ),
          const Radius.circular(3),
        ),
        Paint()..color = const Color(0xFF6B7780),
      );
      canvas.drawArc(
        Rect.fromLTWH(
          emblemCenter.dx - emblemR * 0.30,
          emblemCenter.dy - emblemR * 0.58,
          emblemR * 0.60,
          emblemR * 0.65,
        ),
        math.pi,
        math.pi,
        false,
        Paint()
          ..color = const Color(0xFF6B7780)
          ..style = PaintingStyle.stroke
          ..strokeWidth = outlineW * 0.9
          ..strokeCap = StrokeCap.round,
      );
    } else if (tier == LeagueTier.pearl) {
      final pearlRect = Rect.fromCircle(center: emblemCenter, radius: emblemR);
      canvas.drawCircle(
        emblemCenter,
        emblemR,
        Paint()
          ..shader = RadialGradient(
            center: const Alignment(-0.25, -0.25),
            radius: 1.1,
            colors: [Colors.white, const Color(0xFFFFD6EC), gemColor],
          ).createShader(pearlRect),
      );
      canvas.drawCircle(
        emblemCenter,
        emblemR,
        Paint()
          ..color = strokeColor
          ..style = PaintingStyle.stroke
          ..strokeWidth = outlineW * 0.65,
      );
    } else if (tier == LeagueTier.diamond ||
        tier == LeagueTier.sapphire ||
        tier == LeagueTier.ruby ||
        tier == LeagueTier.emerald ||
        tier == LeagueTier.amethyst) {
      final gemPath = Path()
        ..moveTo(emblemCenter.dx, emblemCenter.dy - emblemR * 1.15)
        ..lineTo(emblemCenter.dx + emblemR * 0.95, emblemCenter.dy)
        ..lineTo(emblemCenter.dx, emblemCenter.dy + emblemR * 1.15)
        ..lineTo(emblemCenter.dx - emblemR * 0.95, emblemCenter.dy)
        ..close();
      canvas.drawPath(
        gemPath,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Colors.white, gemColor, darkColor],
          ).createShader(Rect.fromCircle(center: emblemCenter, radius: emblemR)),
      );
      canvas.drawPath(
        gemPath,
        Paint()
          ..color = Colors.white.withValues(alpha: 0.85)
          ..style = PaintingStyle.stroke
          ..strokeWidth = outlineW * 0.65
          ..strokeJoin = StrokeJoin.round,
      );
    } else {
      _drawFivePointStar(canvas, emblemCenter, emblemR * 1.15, gemColor, strokeColor, outlineW * 0.55);
    }

    // 5. Royal Crown floating above Diamond League Trophy
    if (tier == LeagueTier.diamond && !isLocked) {
      final crownPath = Path()
        ..moveTo(cx - w * 0.16, h * 0.11)
        ..lineTo(cx - w * 0.19, h * 0.03)
        ..lineTo(cx - w * 0.07, h * 0.075)
        ..lineTo(cx, h * 0.01)
        ..lineTo(cx + w * 0.07, h * 0.075)
        ..lineTo(cx + w * 0.19, h * 0.03)
        ..lineTo(cx + w * 0.16, h * 0.11)
        ..close();
      canvas.drawPath(crownPath, Paint()..color = const Color(0xFFFFD54F));
      canvas.drawPath(
        crownPath,
        Paint()
          ..color = const Color(0xFFB46900)
          ..style = PaintingStyle.stroke
          ..strokeWidth = outlineW * 0.65
          ..strokeJoin = StrokeJoin.round,
      );
    }

    // Live twinkling sparkles on active trophy
    if (isCurrent && !isLocked) {
      final sparkPulse = 0.65 + 0.4 * math.sin(shimmer * 2.0 * math.pi);
      _drawTrophySparkle(
        canvas,
        Offset(w * 0.16, h * 0.16),
        w * 0.07 * sparkPulse,
        const Color(0xFFFFE57F),
      );
      _drawTrophySparkle(
        canvas,
        Offset(w * 0.85, h * 0.20),
        w * 0.055 * (1.4 - sparkPulse * 0.4),
        Colors.white,
      );
    }
  }

  void _drawFivePointStar(
    Canvas canvas,
    Offset center,
    double outerR,
    Color fill,
    Color stroke,
    double strokeW,
  ) {
    final innerR = outerR * 0.46;
    final path = Path();
    for (var i = 0; i < 10; i++) {
      final r = i.isEven ? outerR : innerR;
      final angle = (-90.0 + i * 36.0) * math.pi / 180.0;
      final x = center.dx + r * math.cos(angle);
      final y = center.dy + r * math.sin(angle);
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }
    path.close();
    canvas.drawPath(path, Paint()..color = fill);
    canvas.drawPath(
      path,
      Paint()
        ..color = stroke
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeW
        ..strokeJoin = StrokeJoin.round,
    );
  }

  void _drawTrophySparkle(Canvas canvas, Offset center, double r, Color color) {
    final p = Path()
      ..moveTo(center.dx, center.dy - r)
      ..quadraticBezierTo(center.dx, center.dy, center.dx + r, center.dy)
      ..quadraticBezierTo(center.dx, center.dy, center.dx, center.dy + r)
      ..quadraticBezierTo(center.dx, center.dy, center.dx - r, center.dy)
      ..quadraticBezierTo(center.dx, center.dy, center.dx, center.dy - r)
      ..close();
    canvas.drawPath(p, Paint()..color = color);
  }

  @override
  bool shouldRepaint(covariant _LeagueTrophyPainter oldDelegate) =>
      oldDelegate.tier != tier ||
      oldDelegate.isLocked != isLocked ||
      oldDelegate.isCurrent != isCurrent ||
      oldDelegate.shimmer != shimmer ||
      oldDelegate.glowPulse != glowPulse;
}

/// Sculpted Rank Cup for leaderboard Top 3 (Gold #1, Silver #2, Bronze #3) and numeric rank for 4+.
class RankCupBadge extends StatelessWidget {
  final int rank;
  final double size;

  const RankCupBadge({
    super.key,
    required this.rank,
    this.size = 36,
  });

  @override
  Widget build(BuildContext context) {
    if (rank <= 3) {
      final tier = rank == 1
          ? LeagueTier.gold
          : (rank == 2 ? LeagueTier.silver : LeagueTier.bronze);
      return LeagueTrophyBadge(
        tier: tier,
        size: size,
        locked: false,
        isCurrent: rank == 1,
      );
    }
    return SizedBox(
      width: size,
      height: size,
      child: Center(
        child: Text(
          '$rank',
          style: Theme.of(context).textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w800,
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
        ),
      ),
    );
  }
}
