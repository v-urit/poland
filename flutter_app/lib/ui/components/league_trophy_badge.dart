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
    with SingleTickerProviderStateMixin {
  late final AnimationController _shine = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 4200),
  );

  bool get _active => widget.isCurrent && !widget.locked && !_reduceMotion;
  bool _reduceMotion = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = MediaQuery.disableAnimationsOf(context);
    _syncShine();
  }

  @override
  void didUpdateWidget(covariant LeagueTrophyBadge oldWidget) {
    super.didUpdateWidget(oldWidget);
    _syncShine();
  }

  void _syncShine() {
    if (_active) {
      if (!_shine.isAnimating) _shine.repeat();
    } else {
      _shine.stop();
    }
  }

  @override
  void dispose() {
    _shine.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cup = _cupImage(widget.tier.name, widget.size);
    return Semantics(
      label: widget.locked ? '${widget.tier.titleFa}، قفل' : widget.tier.titleFa,
      image: true,
      child: !_active ? cup : RepaintBoundary(
        child: AnimatedBuilder(
          animation: _shine,
          child: cup,
          builder: (context, child) {
            // A short diagonal glint followed by a quiet interval.
            final x = _shine.value * 4 - .3;
            if (x > 1.3) return child!;
            return ShaderMask(
              blendMode: BlendMode.srcATop,
              shaderCallback: (bounds) => LinearGradient(
                begin: Alignment(2 * x - 1.4, -.1),
                end: Alignment(2 * x - .6, .1),
                colors: const [Colors.transparent, Color(0x55ffffff), Colors.transparent],
              ).createShader(bounds),
              child: child,
            );
          },
        ),
      ),
    );
  }
}

Widget _cupImage(String name, double size) => Image.asset(
  'assets/art/cup_$name.webp',
  width: size,
  height: size,
  fit: BoxFit.contain,
  filterQuality: FilterQuality.medium,
  excludeFromSemantics: true,
);

/// The podium cups have their rank engraved directly on the bowl.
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
    if (rank >= 1 && rank <= 3) {
      return Semantics(
        label: 'رتبه $rank',
        image: true,
        child: _cupImage('rank$rank', size),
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
