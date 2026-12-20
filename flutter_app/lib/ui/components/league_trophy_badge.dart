import 'package:flutter/material.dart';
import '../../data/models/models.dart';

/// League cups and numbered podium trophies.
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
  final int? rank;

  const _LeagueTrophyPainter({
    required this.tier,
    required this.isLocked,
    required this.isCurrent,
    required this.shimmer,
    required this.glowPulse,
    this.rank,
  });

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 100, size.height / 100);
    final pigment = Color(tier.accentHex);
    final main = isLocked ? Color.lerp(pigment, const Color(0xff8892a6), .38)! : pigment;
    final light = Color.lerp(main, Colors.white, .65)!;
    final shadow = Color.lerp(Color(tier.shadowHex), const Color(0xff171528), .32)!;
    final gold = tier == LeagueTier.silver || tier == LeagueTier.diamond
        ? const Color(0xffd9ecf7) : const Color(0xfff6cf84);
    final highlight = isCurrent ? .25 + .08 * shimmer : .28;
    final metal = LinearGradient(
      colors: [shadow, main, light, main, shadow, main],
      stops: [0, .13, highlight, .48, .85, 1],
    );
    Paint surface(Rect rect) => Paint()..shader = metal.createShader(rect);
    void plate(double x, double y, double w, double h, double r, Paint paint) {
      canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(x,y,w,h), Radius.circular(r)),paint);
    }
    final high = tier.index >= 6;
    final rim = high ? 15.0 : 11.0;
    for (final flip in [false, true]) {
      canvas.save();
      if (flip) { canvas.translate(100, 0); canvas.scale(-1, 1); }
      final handle = Path()..moveTo(27, rim+9)
        ..cubicTo(1, rim+1, 5, 37, 17, 44)
        ..quadraticBezierTo(23, 49, 34, 50);
      canvas.drawPath(handle, Paint()..style = PaintingStyle.stroke..strokeWidth = 6.5..color = shadow);
      canvas.drawPath(handle.shift(const Offset(0,-1)), Paint()
        ..style = PaintingStyle.stroke..strokeWidth = 4.8
        ..shader = LinearGradient(begin: Alignment.topCenter,end: Alignment.bottomCenter,
            colors: [light,main,shadow,main]).createShader(const Rect.fromLTWH(6,14,28,39)));
      canvas.restore();
    }
    final stem = Path()..moveTo(40,56)..lineTo(60,56)
      ..quadraticBezierTo(51,72,68,77)..lineTo(32,77)
      ..quadraticBezierTo(49,72,40,56);
    canvas.drawPath(stem, surface(const Rect.fromLTWH(34,56,32,21)));
    plate(38,59,24,5,2,Paint()..color = gold);
    final bowl = Path()..moveTo(20,rim)..lineTo(80,rim)
      ..cubicTo(high ? 76 : 80,44, 71,60, 50,61)
      ..cubicTo(29,60, high ? 24 : 20,44, 20,rim)..close();
    canvas.drawPath(bowl, surface(const Rect.fromLTWH(20,10,60,52)));
    canvas.drawPath(Path()..moveTo(24,rim+5)..lineTo(32,rim+5)
      ..quadraticBezierTo(31,40,41,53)..quadraticBezierTo(26,45,24,rim+5),
      Paint()..color = Colors.white.withValues(alpha: isCurrent ? .26 * glowPulse : .22));
    plate(17,rim-4,66,8,4,surface(Rect.fromLTWH(17,rim-4,66,8)));
    plate(20,rim-4,60,1.8,1,Paint()..color = light);
    if (high) {
      for (final x in [30.0,50.0,70.0]) {
        canvas.drawPath(Path()..moveTo(x-7,12)..lineTo(x, x == 50 ? 2 : 5)
          ..lineTo(x+7,12)..close(), Paint()..color = gold);
      }
    }
    // Raised central seal, with a large numeral for leaderboard ranks.
    canvas.drawCircle(const Offset(50,35),14,Paint()..color = gold);
    canvas.drawCircle(const Offset(50,35),12,Paint()..color = shadow);
    if (rank != null) {
      final label = TextPainter(text: TextSpan(text: '$rank',
        style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 21, height: 1, color: Colors.white)),
        textDirection: TextDirection.ltr)..layout();
      label.paint(canvas, Offset(50-label.width/2,35-label.height/2));
      label.dispose();
    } else {
      final seal = Path()..moveTo(50,25)..lineTo(59,34)..lineTo(50,45)..lineTo(41,34)..close();
      canvas.drawPath(seal, Paint()..color = Color(tier.gemHex));
      canvas.drawPath(Path()..moveTo(41,34)..lineTo(50,25)..lineTo(50,35)..close(),
          Paint()..color = Colors.white70);
    }
    plate(28,75,44,6,3,surface(const Rect.fromLTWH(28,75,44,6)));
    plate(24,80,52,13,3,Paint()..color = const Color(0xff333441));
    plate(20,91,60,5,2,surface(const Rect.fromLTWH(20,91,60,5)));
    plate(36,83,28,6,1,Paint()..color = gold);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _LeagueTrophyPainter oldDelegate) =>
      oldDelegate.tier != tier || oldDelegate.rank != rank ||
      oldDelegate.isLocked != isLocked ||
      oldDelegate.isCurrent != isCurrent ||
      oldDelegate.shimmer != shimmer ||
      oldDelegate.glowPulse != glowPulse;
}

/// The podium cups use a numbered seal.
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
      return Semantics(
        label: 'رتبه $rank',
        child: CustomPaint(
          size: Size.square(size),
          painter: _LeagueTrophyPainter(tier: tier, rank: rank, isLocked: false,
              isCurrent: false, shimmer: 0, glowPulse: 1),
        ),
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
