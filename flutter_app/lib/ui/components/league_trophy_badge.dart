import 'package:flutter/material.dart';
import '../../data/models/models.dart';

/// Faceted league crests, with a separate numeric medal for weekly rank.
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
        label: widget.locked ? '${widget.tier.titleFa}، قفل' : widget.tier.titleFa,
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
    canvas.save();
    canvas.scale(size.width / 100, size.height / 100);
    final main = Color(tier.accentHex);
    final light = Color(tier.highlightHex);
    final shade = Color(tier.shadowHex);
    const ink = Color(0xff141b2a);
    final crest = Path()
      ..moveTo(50, 5)..lineTo(89, 19)..lineTo(85, 57)
      ..quadraticBezierTo(83, 75, 50, 95)
      ..quadraticBezierTo(17, 75, 15, 57)..lineTo(11, 19)..close();
    if (isCurrent) {
      canvas.drawPath(crest, Paint()..color = main.withValues(alpha: .36 * glowPulse)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5));
    }
    const bounds = Rect.fromLTWH(0, 0, 100, 100);
    canvas.drawPath(crest, Paint()..shader = LinearGradient(
      begin: Alignment.topLeft, end: Alignment.bottomRight,
      colors: [shade, light, main, shade, light],
      stops: [0, .22 + shimmer * .12, .5, .76, 1],
    ).createShader(bounds));
    canvas.translate(50, 50);
    canvas.scale(.82);
    canvas.translate(-50, -50);
    canvas.drawPath(crest, Paint()..shader = LinearGradient(
      begin: Alignment.topCenter, end: Alignment.bottomCenter,
      colors: [Color.lerp(ink, main, .34)!, ink]).createShader(bounds));
    canvas.drawPath(Path()..moveTo(50,5)..lineTo(89,19)..lineTo(50,91)..close(),
        Paint()..color = main.withValues(alpha: .13));
    for (var i = 0; i <= tier.index ~/ 4; i++) {
      final y = 62.0 + 7 * i;
      canvas.drawPath(Path()..moveTo(35,y)..lineTo(50,y+7)..lineTo(65,y),
          Paint()..style = PaintingStyle.stroke..strokeWidth = 3..color = main);
    }
    final mark = TextPainter(
      text: TextSpan(text: ['I','II','III','IV','V','VI','VII','VIII','IX','X'][tier.index],
          style: TextStyle(color: light, fontSize: 29, fontWeight: FontWeight.w800)),
      textDirection: TextDirection.ltr,
    )..layout();
    mark.paint(canvas, Offset(50 - mark.width/2, 42 - mark.height/2));
    mark.dispose();
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _LeagueTrophyPainter oldDelegate) =>
      oldDelegate.tier != tier ||
      oldDelegate.isLocked != isLocked ||
      oldDelegate.isCurrent != isCurrent ||
      oldDelegate.shimmer != shimmer ||
      oldDelegate.glowPulse != glowPulse;
}

/// Numeric medals keep the top three readable at small sizes.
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
      return Container(
        width: size, height: size, alignment: Alignment.center,
        decoration: BoxDecoration(shape: BoxShape.circle,
          border: Border.all(color: Color(tier.accentHex), width: 1.5),
          gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight,
            colors: [Color(tier.highlightHex), Color(tier.accentHex)])),
        child: Text('$rank', style: TextStyle(fontSize: size * .5,
          color: const Color(0xff161827), fontWeight: FontWeight.w900)),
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
