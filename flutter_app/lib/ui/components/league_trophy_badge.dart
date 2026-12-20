import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import '../../data/models/models.dart';

part 'cup_light.dart';

/// League cups and numbered podium trophies.
class LeagueTrophyBadge extends StatelessWidget {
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
  Widget build(BuildContext context) => _AnimatedCup(
    name: tier.name,
    label: locked ? '${tier.titleFa}، قفل' : tier.titleFa,
    size: size,
    locked: locked,
    current: isCurrent,
  );
}

class _AnimatedCup extends StatefulWidget {
  const _AnimatedCup({
    required this.name,
    required this.label,
    required this.size,
    this.locked = false,
    this.current = false,
    this.rank,
  });

  final String name;
  final String label;
  final double size;
  final bool locked;
  final bool current;
  final int? rank;

  @override
  State<_AnimatedCup> createState() => _AnimatedCupState();
}

class _AnimatedCupState extends State<_AnimatedCup> with SingleTickerProviderStateMixin {
  late final AnimationController _light = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2100),
  )..addStatusListener(_onStatus);

  Timer? _timer;
  bool _enabled = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final enabled = !MediaQuery.disableAnimationsOf(context) && TickerMode.of(context);
    if (_enabled != enabled) {
      _enabled = enabled;
      _schedule();
    }
  }

  @override
  void didUpdateWidget(covariant _AnimatedCup oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.name != widget.name || oldWidget.current != widget.current ||
        oldWidget.locked != widget.locked) {
      _schedule();
    }
  }

  void _schedule() {
    _timer?.cancel();
    _light.reset();
    if (!_enabled || widget.locked) return;
    final rank = widget.rank;
    if (widget.current) {
      _play();
    } else if (rank != null) {
      // Reveal the podium from bronze to gold. No looping in the table.
      _timer = Timer(Duration(milliseconds: 240 + (3 - rank) * 470), _play);
    }
  }

  void _play() {
    _timer?.cancel();
    if (mounted && _enabled && !widget.locked) _light.forward(from: 0);
  }

  void _onStatus(AnimationStatus status) {
    if (status == AnimationStatus.completed && widget.current && _enabled && !widget.locked) {
      _timer?.cancel();
      _timer = Timer(const Duration(seconds: 6), _play);
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _light.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final interactive = _enabled && !widget.locked;
    final image = Image.asset(
      'assets/art/cup_${widget.name}.webp',
      width: widget.size,
      height: widget.size,
      fit: BoxFit.contain,
      filterQuality: FilterQuality.medium,
      excludeFromSemantics: true,
    );
    return Semantics(
      label: widget.label,
      image: true,
      onTap: interactive ? _play : null,
      child: interactive ? GestureDetector(
        excludeFromSemantics: true,
        behavior: HitTestBehavior.opaque,
        onTap: _play,
        child: RepaintBoundary(
          child: CustomPaint(
            foregroundPainter: _CupLight(widget.name, _light),
            child: image,
          ),
        ),
      ) : image,
    );
  }
}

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
      return _AnimatedCup(
        name: 'rank$rank',
        label: 'رتبه $rank',
        size: size,
        rank: rank,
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
