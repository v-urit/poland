import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../data/local/poland_entities.dart';
import '../../data/models/models.dart';
import '../theme/poland_colors.dart';
import 'animated_poland_panda.dart';

/// Chunky Duolingo-style 3D tactile CTA button with solid 5dp bottom lip that physically depresses.
/// Exact 1-to-1 Flutter port of TactileComponents.kt -> TactileButton.
class TactileButton extends StatefulWidget {
  final String text;
  final VoidCallback? onPressed;
  final Color backgroundColor;
  final Color shadowColor;
  final Color textColor;
  final double height;
  final IconData? icon;
  final bool loading;

  const TactileButton({
    super.key,
    required this.text,
    required this.onPressed,
    this.backgroundColor = PolandColors.duoGreen,
    this.shadowColor = PolandColors.duoGreenShadow,
    this.textColor = Colors.white,
    this.height = 54,
    this.icon,
    this.loading = false,
  });

  @override
  State<TactileButton> createState() => _TactileButtonState();
}

class _TactileButtonState extends State<TactileButton> {
  bool _pressed = false;

  bool get _enabled => widget.onPressed != null && !widget.loading;

  @override
  Widget build(BuildContext context) {
    const lipHeight = 5.0;
    final cs = Theme.of(context).colorScheme;
    final effectiveBg = _enabled ? widget.backgroundColor : cs.surfaceContainerHighest;
    final effectiveShadow = _enabled ? widget.shadowColor : cs.outline;
    final effectiveFg = _enabled ? widget.textColor : cs.onSurfaceVariant;
    final pressOffset = (_pressed && _enabled) ? lipHeight : 0.0;

    return LayoutBuilder(
      builder: (context, constraints) {
        final hasBoundedWidth = constraints.hasBoundedWidth;
        final labelContent = Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Center(
            widthFactor: hasBoundedWidth ? null : 1.0,
            child: widget.loading
                ? SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.6,
                      valueColor: AlwaysStoppedAnimation(effectiveFg),
                    ),
                  )
                : Row(
                    mainAxisSize: MainAxisSize.min,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      if (widget.icon != null) ...[
                        Icon(widget.icon, color: effectiveFg, size: 20),
                        const SizedBox(width: 8),
                      ],
                      Flexible(
                        child: Text(
                          widget.text,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: context.tt.labelLarge?.copyWith(
                            color: effectiveFg,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ],
                  ),
          ),
        );

        return GestureDetector(
          onTapDown: _enabled ? (_) => setState(() => _pressed = true) : null,
          onTapUp: _enabled ? (_) => setState(() => _pressed = false) : null,
          onTapCancel: _enabled ? () => setState(() => _pressed = false) : null,
          onTap: _enabled
              ? () {
                  HapticFeedback.selectionClick();
                  widget.onPressed?.call();
                }
              : null,
          child: SizedBox(
            height: widget.height,
            width: hasBoundedWidth ? double.infinity : null,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                // Bottom 3D lip
                Positioned.fill(
                  top: lipHeight,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: effectiveShadow,
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                ),
                // Depressing top button face (non-positioned so intrinsic width works in Rows!)
                AnimatedPadding(
                  duration: const Duration(milliseconds: 70),
                  curve: Curves.easeOutCubic,
                  padding: EdgeInsets.only(
                    top: pressOffset,
                    bottom: lipHeight - pressOffset,
                  ),
                  child: SizedBox(
                    height: widget.height - lipHeight,
                    width: hasBoundedWidth ? double.infinity : null,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: effectiveBg,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: labelContent,
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// Authentic Duolingo glossy pill progress bar with inner white highlight streak.
/// Exact 1-to-1 Flutter port of TactileComponents.kt -> DuolingoProgressBar.
class DuolingoProgressBar extends StatelessWidget {
  final double progress;
  final Color color;
  final Color? trackColor;
  final double height;

  const DuolingoProgressBar({
    super.key,
    required this.progress,
    this.color = PolandColors.duoGreen,
    this.trackColor,
    this.height = 16,
  });

  @override
  Widget build(BuildContext context) {
    final effectiveTrack = trackColor ?? context.cs.surfaceContainerHighest;
    final target = progress.clamp(0.06, 1.0);

    return TweenAnimationBuilder<double>(
      tween: Tween<double>(end: target),
      duration: const Duration(milliseconds: 320),
      curve: Curves.easeOutCubic,
      builder: (_, animValue, __) {
        return ClipRRect(
          borderRadius: BorderRadius.circular(height / 2),
          child: SizedBox(
            height: height,
            width: double.infinity,
            child: CustomPaint(
              painter: _GlossyProgressBarPainter(
                progress: animValue,
                color: color,
                trackColor: effectiveTrack,
              ),
            ),
          ),
        );
      },
    );
  }
}

class _GlossyProgressBarPainter extends CustomPainter {
  final double progress;
  final Color color;
  final Color trackColor;

  const _GlossyProgressBarPainter({
    required this.progress,
    required this.color,
    required this.trackColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final r = Radius.circular(size.height / 2);

    // Track
    canvas.drawRRect(
      RRect.fromRectAndRadius(Offset.zero & size, r),
      Paint()..color = trackColor,
    );

    // Active bar
    final fillW = math.max(size.width * progress, size.height).clamp(0.0, size.width);
    canvas.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTWH(0, 0, fillW, size.height), r),
      Paint()..color = color,
    );

    // Signature Duolingo glossy inner highlight stripe
    final glossInsetX = size.height * 0.45;
    final glossW = math.max(fillW - glossInsetX * 2, 0.0);
    if (glossW > 4) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(glossInsetX, size.height * 0.20, glossW, size.height * 0.26),
          r,
        ),
        Paint()..color = Colors.white.withValues(alpha: 0.28),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _GlossyProgressBarPainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.color != color ||
      oldDelegate.trackColor != trackColor;
}

/// Clean flat Duolingo-style Top HUD Bar with interactive Flag, Streak, Gems, and Hearts.
/// Exact 1-to-1 Flutter port of TactileComponents.kt -> TopHudBar.
class TopHudBar extends StatelessWidget {
  final LanguageCourse course;
  final UserProfileEntity profile;
  final VoidCallback onCourseClick;
  final VoidCallback onStreakClick;
  final VoidCallback onGemsClick;
  final VoidCallback onHeartsClick;

  const TopHudBar({
    super.key,
    required this.course,
    required this.profile,
    required this.onCourseClick,
    required this.onStreakClick,
    required this.onGemsClick,
    required this.onHeartsClick,
  });

  @override
  Widget build(BuildContext context) {
    final boostActive =
        profile.doubleXpUntilMillis > DateTime.now().millisecondsSinceEpoch;
    final borderColor = context.polandColors.border;

    return ColoredBox(
      color: Theme.of(context).scaffoldBackgroundColor,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                // Flag / Course switcher pill
                Material(
                  color: context.cs.surface,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                    side: BorderSide(color: borderColor, width: 2),
                  ),
                  child: InkWell(
                    onTap: onCourseClick,
                    borderRadius: BorderRadius.circular(12),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(course.flagEmoji, style: const TextStyle(fontSize: 22)),
                          const SizedBox(width: 5),
                          Text(
                            course.nameFa,
                            style: context.tt.labelLarge?.copyWith(
                              fontWeight: FontWeight.w800,
                              color: context.cs.onSurface,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),

                // Streak Flame
                InkWell(
                  onTap: onStreakClick,
                  borderRadius: BorderRadius.circular(10),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.local_fire_department_rounded,
                          color: PolandColors.streakFlame,
                          size: 24,
                        ),
                        const SizedBox(width: 3),
                        Text(
                          '${profile.streakDays}',
                          style: context.tt.titleSmall?.copyWith(
                            fontWeight: FontWeight.w800,
                            color: PolandColors.streakFlame,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                // Gems (or 2x XP lightning badge)
                InkWell(
                  onTap: onGemsClick,
                  borderRadius: BorderRadius.circular(10),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          boostActive ? Icons.bolt_rounded : Icons.diamond_rounded,
                          color: boostActive
                              ? PolandColors.duoGold
                              : PolandColors.duoSkyBlue,
                          size: 22,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          '${profile.gems}',
                          style: context.tt.titleSmall?.copyWith(
                            fontWeight: FontWeight.w800,
                            color: boostActive
                                ? PolandColors.duoGold
                                : PolandColors.duoSkyBlue,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                // Hearts
                InkWell(
                  onTap: onHeartsClick,
                  borderRadius: BorderRadius.circular(10),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.favorite_rounded,
                          color: PolandColors.heartRuby,
                          size: 23,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          '${profile.hearts}',
                          style: context.tt.titleSmall?.copyWith(
                            fontWeight: FontWeight.w800,
                            color: PolandColors.heartRuby,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          Divider(height: 2, thickness: 2, color: borderColor),
        ],
      ),
    );
  }
}

/// Authentic Duolingo bold color-coded Unit Banner with 3D bottom lip and dedicated Guidebook icon button.
/// Exact 1-to-1 Flutter port of TactileComponents.kt -> UnitSectionBanner.
class UnitSectionBanner extends StatelessWidget {
  final String unitLabelFa;
  final String titleFa;
  final String subtitleFa;
  final Color bannerColor;
  final Color bannerShadow;
  final VoidCallback onGuideClick;

  const UnitSectionBanner({
    super.key,
    required this.unitLabelFa,
    required this.titleFa,
    required this.subtitleFa,
    required this.bannerColor,
    required this.bannerShadow,
    required this.onGuideClick,
  });

  @override
  Widget build(BuildContext context) {
    const lip = 4.0;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: bannerShadow,
          borderRadius: BorderRadius.circular(18),
        ),
        child: Padding(
          padding: const EdgeInsets.only(bottom: lip),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: bannerColor,
              borderRadius: BorderRadius.circular(18),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          unitLabelFa,
                          style: context.tt.labelMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                            color: Colors.white.withValues(alpha: 0.85),
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          titleFa,
                          style: context.tt.titleLarge?.copyWith(
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                          ),
                        ),
                        Text(
                          subtitleFa,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: context.tt.bodySmall?.copyWith(
                            color: Colors.white.withValues(alpha: 0.90),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  // Vertical separator + Duolingo Guidebook square button
                  Container(
                    width: 2,
                    height: 44,
                    color: Colors.black.withValues(alpha: 0.14),
                  ),
                  const SizedBox(width: 10),
                  Material(
                    color: bannerShadow.withValues(alpha: 0.45),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                      side: BorderSide(
                        color: Colors.white.withValues(alpha: 0.35),
                        width: 2,
                      ),
                    ),
                    child: InkWell(
                      onTap: onGuideClick,
                      borderRadius: BorderRadius.circular(14),
                      child: const SizedBox(
                        width: 48,
                        height: 48,
                        child: Center(
                          child: Icon(
                            Icons.menu_book_rounded,
                            color: Colors.white,
                            size: 24,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Authentic Duolingo 3D circular/oval stepping-stone lesson node:
/// - 4-segment outer progress ring (0/4..4/4)
/// - Floating bouncing "معرفی / تمرین / تثبیت / چالش استادی!" speech bubble tooltip with downward arrow
/// - Squishy 7dp bottom 3D cylinder lip + physical press offset + glossy top specular crescent
/// - Transforms to Shimmering Legendary Gold with orbiting star glint at 4/4!
/// Exact 1-to-1 Flutter port of TactileComponents.kt -> LessonPathNode.
class LessonPathNode extends StatefulWidget {
  final String titleFa;
  final LessonIconType iconType;
  final int completions;
  final bool unlocked;
  final bool isCurrentNext;
  final Color unitAccentColor;
  final Color unitAccentShadow;
  final VoidCallback onTap;

  const LessonPathNode({
    super.key,
    required this.titleFa,
    required this.iconType,
    required this.completions,
    required this.unlocked,
    required this.isCurrentNext,
    this.unitAccentColor = PolandColors.duoGreen,
    this.unitAccentShadow = PolandColors.duoGreenShadow,
    required this.onTap,
  });

  @override
  State<LessonPathNode> createState() => _LessonPathNodeState();
}

class _LessonPathNodeState extends State<LessonPathNode>
    with TickerProviderStateMixin {
  bool _pressed = false;
  AnimationController? _bobCtrl;
  AnimationController? _shimmerCtrl;

  bool get _isGolden => widget.completions >= 4;
  bool get _shouldBob => widget.isCurrentNext && widget.unlocked;

  @override
  void initState() {
    super.initState();
    _syncAnimations();
  }

  @override
  void didUpdateWidget(covariant LessonPathNode oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.isCurrentNext != widget.isCurrentNext ||
        oldWidget.unlocked != widget.unlocked ||
        oldWidget.completions != widget.completions) {
      _syncAnimations();
    }
  }

  void _syncAnimations() {
    if (_shouldBob) {
      _bobCtrl ??= AnimationController(
        vsync: this,
        duration: const Duration(milliseconds: 750),
      )..repeat(reverse: true);
    } else {
      _bobCtrl?.dispose();
      _bobCtrl = null;
    }

    if (_isGolden) {
      _shimmerCtrl ??= AnimationController(
        vsync: this,
        duration: const Duration(milliseconds: 3400),
      )..repeat();
    } else {
      _shimmerCtrl?.dispose();
      _shimmerCtrl = null;
    }
  }

  @override
  void dispose() {
    _bobCtrl?.dispose();
    _shimmerCtrl?.dispose();
    super.dispose();
  }

  IconData _resolveIcon() {
    if (!widget.unlocked) return Icons.lock_rounded;
    if (_isGolden) return Icons.auto_awesome_rounded;
    switch (widget.iconType) {
      case LessonIconType.book:
        return Icons.menu_book_rounded;
      case LessonIconType.chat:
        return Icons.chat_bubble_rounded;
      case LessonIconType.headphones:
        return Icons.headphones_rounded;
      case LessonIconType.grammar:
        return Icons.school_rounded;
      case LessonIconType.trophy:
        return Icons.emoji_events_rounded;
      case LessonIconType.star:
        return Icons.star_rounded;
    }
  }

  String _tooltipLabel() {
    switch (widget.completions) {
      case 0:
        return 'معرفی';
      case 1:
        return 'تمرین';
      case 2:
        return 'تثبیت';
      case 3:
        return 'چالش استادی! 🔥';
      default:
        return 'مرور';
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDark;
    final borderColor = context.polandColors.border;

    final faceColor = !widget.unlocked
        ? (isDark ? const Color(0xFF2B3E47) : const Color(0xFFE5E5E5))
        : (_isGolden ? PolandColors.duoGold : widget.unitAccentColor);
    final lipColor = !widget.unlocked
        ? (isDark ? const Color(0xFF1F2E35) : const Color(0xFFB7B7B7))
        : (_isGolden ? PolandColors.duoGoldShadow : widget.unitAccentShadow);
    final iconColor = !widget.unlocked
        ? (isDark ? const Color(0xFF566B75) : const Color(0xFFAFAFAF))
        : (_isGolden ? const Color(0xFF5A3700) : Colors.white);
    final ringActiveColor = _isGolden ? PolandColors.duoGold : widget.unitAccentColor;

    const lipDp = 7.0;
    final pressOffset = (_pressed && widget.unlocked) ? 5.0 : 0.0;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Duolingo's iconic bouncing floating speech bubble tooltip!
        if (_shouldBob) ...[
          AnimatedBuilder(
            animation: _bobCtrl!,
            builder: (_, child) {
              final bob = -6.0 * Curves.easeInOut.transform(_bobCtrl!.value);
              return Transform.translate(offset: Offset(0, bob), child: child);
            },
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                  decoration: BoxDecoration(
                    color: context.cs.surface,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: borderColor, width: 2),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.08),
                        blurRadius: 8,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  child: Text(
                    _tooltipLabel(),
                    style: context.tt.labelLarge?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: _isGolden
                          ? PolandColors.duoGoldShadow
                          : widget.unitAccentColor,
                    ),
                  ),
                ),
                CustomPaint(
                  size: const Size(14, 8),
                  painter: _DownTrianglePainter(color: borderColor),
                ),
              ],
            ),
          ),
          const SizedBox(height: 4),
        ],

        // 100dp ring + 3D squishy stepping-stone disc
        GestureDetector(
          onTapDown: widget.unlocked ? (_) => setState(() => _pressed = true) : null,
          onTapUp: widget.unlocked ? (_) => setState(() => _pressed = false) : null,
          onTapCancel: widget.unlocked ? () => setState(() => _pressed = false) : null,
          onTap: widget.unlocked
              ? () {
                  HapticFeedback.selectionClick();
                  widget.onTap();
                }
              : null,
          child: SizedBox(
            width: 100,
            height: 100,
            child: Stack(
              alignment: Alignment.center,
              children: [
                // 4-segment repetition ring + orbiting gold glint
                Positioned.fill(
                  child: _shimmerCtrl != null
                      ? AnimatedBuilder(
                          animation: _shimmerCtrl!,
                          builder: (_, __) => CustomPaint(
                            painter: _NodeRingPainter(
                              completions: widget.completions,
                              activeColor: ringActiveColor,
                              trackColor: borderColor,
                              isGolden: _isGolden,
                              shimmerDeg: _shimmerCtrl!.value * 360.0,
                            ),
                          ),
                        )
                      : CustomPaint(
                          painter: _NodeRingPainter(
                            completions: widget.completions,
                            activeColor: ringActiveColor,
                            trackColor: borderColor,
                            isGolden: _isGolden,
                            shimmerDeg: 0,
                          ),
                        ),
                ),

                // 74x68 3D squishy stepping-stone oval disc
                SizedBox(
                  width: 74,
                  height: 68,
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      // Bottom 3D lip
                      Positioned(
                        left: 0,
                        right: 0,
                        top: lipDp,
                        bottom: 0,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            color: lipColor,
                            borderRadius: BorderRadius.circular(999),
                          ),
                        ),
                      ),
                      // Top button face
                      AnimatedPositioned(
                        duration: const Duration(milliseconds: 70),
                        curve: Curves.easeOutCubic,
                        left: 0,
                        right: 0,
                        top: pressOffset,
                        bottom: lipDp - pressOffset,
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(999),
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              gradient: _isGolden
                                  ? const LinearGradient(
                                      begin: Alignment.topLeft,
                                      end: Alignment.bottomRight,
                                      colors: [
                                        Color(0xFFFFE57F),
                                        PolandColors.duoGold,
                                        Color(0xFFFFB300),
                                      ],
                                    )
                                  : null,
                              color: _isGolden ? null : faceColor,
                            ),
                            child: Stack(
                              alignment: Alignment.center,
                              children: [
                                if (widget.unlocked)
                                  const Positioned.fill(
                                    child: CustomPaint(
                                      painter: _NodeGlossCrescentPainter(),
                                    ),
                                  ),
                                Icon(
                                  _resolveIcon(),
                                  color: iconColor,
                                  size: 31,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),

        const SizedBox(height: 3),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 160),
          child: Text(
            widget.titleFa,
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: context.tt.titleSmall?.copyWith(
              fontWeight: FontWeight.w700,
              color: widget.unlocked ? context.cs.onSurface : context.cs.onSurfaceVariant,
            ),
          ),
        ),
        Text(
          _isGolden ? 'تسلط کامل ✨ ۴/۴' : '${widget.completions} از ۴',
          style: context.tt.labelSmall?.copyWith(
            fontWeight: FontWeight.w700,
            color: _isGolden ? PolandColors.duoGoldShadow : context.cs.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}

class _DownTrianglePainter extends CustomPainter {
  final Color color;
  const _DownTrianglePainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final p = Path()
      ..moveTo(0, 0)
      ..lineTo(size.width, 0)
      ..lineTo(size.width / 2, size.height)
      ..close();
    canvas.drawPath(p, Paint()..color = color);
  }

  @override
  bool shouldRepaint(covariant _DownTrianglePainter oldDelegate) =>
      oldDelegate.color != color;
}

class _NodeGlossCrescentPainter extends CustomPainter {
  const _NodeGlossCrescentPainter();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawOval(
      Rect.fromLTWH(
        size.width * 0.20,
        size.height * 0.08,
        size.width * 0.60,
        size.height * 0.28,
      ),
      Paint()..color = Colors.white.withValues(alpha: 0.22),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _NodeRingPainter extends CustomPainter {
  final int completions;
  final Color activeColor;
  final Color trackColor;
  final bool isGolden;
  final double shimmerDeg;

  const _NodeRingPainter({
    required this.completions,
    required this.activeColor,
    required this.trackColor,
    required this.isGolden,
    required this.shimmerDeg,
  });

  @override
  void paint(Canvas canvas, Size size) {
    const strokeWidth = 8.0;
    const pad = strokeWidth / 2 + 2.0;
    final rect = Rect.fromLTWH(pad, pad, size.width - pad * 2, size.height - pad * 2);
    const gapDeg = 14.0;
    const sweepDeg = (360.0 - gapDeg * 4) / 4.0;

    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    for (var seg = 0; seg < 4; seg++) {
      final startDeg = -90.0 + seg * (sweepDeg + gapDeg) + gapDeg / 2.0;
      paint.color = seg < completions ? activeColor : trackColor;
      canvas.drawArc(
        rect,
        startDeg * math.pi / 180.0,
        sweepDeg * math.pi / 180.0,
        false,
        paint,
      );
    }

    if (isGolden) {
      final rad = shimmerDeg * math.pi / 180.0;
      final r = size.width / 2 - 4.0;
      final cx = size.width / 2 + r * math.cos(rad);
      final cy = size.height / 2 + r * math.sin(rad);
      canvas.drawCircle(Offset(cx, cy), 4.5, Paint()..color = Colors.white);
    }
  }

  @override
  bool shouldRepaint(covariant _NodeRingPainter oldDelegate) =>
      oldDelegate.completions != completions ||
      oldDelegate.activeColor != activeColor ||
      oldDelegate.trackColor != trackColor ||
      oldDelegate.isGolden != isGolden ||
      oldDelegate.shimmerDeg != shimmerDeg;
}

/// Interactive Duolingo Path Treasure Chest node placed mid-unit along the winding trail.
/// Exact 1-to-1 Flutter port of TactileComponents.kt -> PathTreasureChestNode.
class PathTreasureChestNode extends StatefulWidget {
  final bool unlocked;
  final bool claimed;
  final VoidCallback onTap;

  const PathTreasureChestNode({
    super.key,
    required this.unlocked,
    required this.claimed,
    required this.onTap,
  });

  @override
  State<PathTreasureChestNode> createState() => _PathTreasureChestNodeState();
}

class _PathTreasureChestNodeState extends State<PathTreasureChestNode>
    with SingleTickerProviderStateMixin {
  AnimationController? _wiggleCtrl;

  bool get _shouldWiggle => widget.unlocked && !widget.claimed;

  @override
  void initState() {
    super.initState();
    _sync();
  }

  @override
  void didUpdateWidget(covariant PathTreasureChestNode oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.unlocked != widget.unlocked || oldWidget.claimed != widget.claimed) {
      _sync();
    }
  }

  void _sync() {
    if (_shouldWiggle) {
      _wiggleCtrl ??= AnimationController(
        vsync: this,
        duration: const Duration(milliseconds: 680),
      )..repeat(reverse: true);
    } else {
      _wiggleCtrl?.dispose();
      _wiggleCtrl = null;
    }
  }

  @override
  void dispose() {
    _wiggleCtrl?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDark;
    final bg = widget.claimed
        ? context.cs.surfaceContainerHighest
        : (widget.unlocked
            ? PolandColors.duoGold
            : (isDark ? const Color(0xFF2B3E47) : const Color(0xFFE5E5E5)));
    final lip = widget.claimed
        ? context.polandColors.border
        : (widget.unlocked
            ? PolandColors.duoGoldShadow
            : (isDark ? const Color(0xFF1F2E35) : const Color(0xFFB7B7B7)));

    final box = GestureDetector(
      onTap: _shouldWiggle ? widget.onTap : null,
      child: SizedBox(
        width: 66,
        height: 66,
        child: Stack(
          children: [
            Positioned.fill(
              top: 6,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: lip,
                  borderRadius: BorderRadius.circular(18),
                ),
              ),
            ),
            Positioned.fill(
              bottom: 6,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: bg,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Center(
                  child: Icon(
                    widget.claimed ? Icons.check_rounded : Icons.card_giftcard_rounded,
                    size: 30,
                    color: widget.claimed
                        ? PolandColors.duoGreen
                        : (widget.unlocked
                            ? const Color(0xFF5A3700)
                            : context.cs.onSurfaceVariant),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (_wiggleCtrl != null)
          AnimatedBuilder(
            animation: _wiggleCtrl!,
            builder: (_, child) {
              final s = 1.0 + 0.08 * Curves.easeInOut.transform(_wiggleCtrl!.value);
              return Transform.scale(scale: s, child: child);
            },
            child: box,
          )
        else
          box,
        const SizedBox(height: 3),
        Text(
          widget.claimed
              ? 'باز شد ✓'
              : (widget.unlocked ? 'جایزه +۲۵ 💎' : 'صندوقچه مسیر'),
          style: context.tt.labelSmall?.copyWith(
            fontWeight: FontWeight.w700,
            color: _shouldWiggle
                ? PolandColors.duoGoldShadow
                : context.cs.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}

/// Dramatic End-of-Unit Timed Boss Challenge node styled like Duolingo's Unit Trophy Gate.
/// Exact 1-to-1 Flutter port of TactileComponents.kt -> TimedBossNode.
class TimedBossNode extends StatefulWidget {
  final String titleFa;
  final bool unlocked;
  final bool completed;
  final int bestSecondsLeft;
  final VoidCallback onTap;

  const TimedBossNode({
    super.key,
    required this.titleFa,
    required this.unlocked,
    required this.completed,
    required this.bestSecondsLeft,
    required this.onTap,
  });

  @override
  State<TimedBossNode> createState() => _TimedBossNodeState();
}

class _TimedBossNodeState extends State<TimedBossNode>
    with SingleTickerProviderStateMixin {
  AnimationController? _pulseCtrl;

  bool get _shouldPulse => widget.unlocked && !widget.completed;

  @override
  void initState() {
    super.initState();
    _sync();
  }

  @override
  void didUpdateWidget(covariant TimedBossNode oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.unlocked != widget.unlocked || oldWidget.completed != widget.completed) {
      _sync();
    }
  }

  void _sync() {
    if (_shouldPulse) {
      _pulseCtrl ??= AnimationController(
        vsync: this,
        duration: const Duration(milliseconds: 820),
      )..repeat(reverse: true);
    } else {
      _pulseCtrl?.dispose();
      _pulseCtrl = null;
    }
  }

  @override
  void dispose() {
    _pulseCtrl?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final accent = !widget.unlocked
        ? context.cs.outline
        : (widget.completed ? PolandColors.duoGold : PolandColors.timedBossCrimson);
    final shadow = !widget.unlocked
        ? context.polandColors.borderShadow
        : (widget.completed
            ? PolandColors.duoGoldShadow
            : PolandColors.timedBossCrimsonShadow);

    final card = FractionallySizedBox(
      widthFactor: 0.90,
      child: GestureDetector(
        onTap: widget.unlocked ? widget.onTap : null,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: shadow,
            borderRadius: BorderRadius.circular(22),
          ),
          child: Padding(
            padding: const EdgeInsets.only(bottom: 5),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: context.cs.surface,
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: accent, width: 2),
              ),
              child: Row(
                children: [
                  if (widget.unlocked)
                    const AnimatedPolandPanda(mood: PandaMood.kungFu, size: 64)
                  else
                    Container(
                      width: 56,
                      height: 56,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: context.cs.surfaceContainerHighest,
                      ),
                      child: Icon(
                        Icons.lock_rounded,
                        color: context.cs.onSurfaceVariant,
                        size: 26,
                      ),
                    ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(
                              widget.completed
                                  ? Icons.emoji_events_rounded
                                  : Icons.timer_rounded,
                              color: accent,
                              size: 18,
                            ),
                            const SizedBox(width: 5),
                            Expanded(
                              child: Text(
                                widget.titleFa,
                                style: context.tt.titleSmall?.copyWith(
                                  fontWeight: FontWeight.w800,
                                  color: context.cs.onSurface,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 3),
                        Text(
                          !widget.unlocked
                              ? 'درس‌های این یونیت را کامل کن تا چالش تایمی باز شود'
                              : (widget.completed
                                  ? 'برنده شدی! بهترین رکورد: ${widget.bestSecondsLeft} ثانیه باقی‌مانده 🏆'
                                  : 'درس تایمی پایان یونیت! قبل از اتمام وقت تمامش کن ⏱️'),
                          style: context.tt.bodySmall?.copyWith(
                            color: context.cs.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );

    if (_pulseCtrl != null) {
      return AnimatedBuilder(
        animation: _pulseCtrl!,
        builder: (_, child) {
          final s = 1.0 + 0.035 * Curves.easeInOut.transform(_pulseCtrl!.value);
          return Transform.scale(scale: s, child: child);
        },
        child: card,
      );
    }
    return card;
  }
}

/// Full-screen Golden Transformation Celebration when a lesson reaches 4/4!
/// Exact 1-to-1 Flutter port of TactileComponents.kt -> GoldenCelebrationOverlay.
class GoldenCelebrationOverlay extends StatefulWidget {
  final String lessonTitleFa;
  final VoidCallback onDismiss;

  const GoldenCelebrationOverlay({
    super.key,
    required this.lessonTitleFa,
    required this.onDismiss,
  });

  @override
  State<GoldenCelebrationOverlay> createState() => _GoldenCelebrationOverlayState();
}

class _GoldenCelebrationOverlayState extends State<GoldenCelebrationOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _spinCtrl;

  @override
  void initState() {
    super.initState();
    _spinCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 6000),
    )..repeat();
  }

  @override
  void dispose() {
    _spinCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.black.withValues(alpha: 0.78),
      child: GestureDetector(
        onTap: widget.onDismiss,
        behavior: HitTestBehavior.opaque,
        child: Stack(
          alignment: Alignment.center,
          children: [
            Positioned.fill(
              child: AnimatedBuilder(
                animation: _spinCtrl,
                builder: (_, __) => CustomPaint(
                  painter: _GoldenRaysPainter(spinDeg: _spinCtrl.value * 360.0),
                ),
              ),
            ),
            GestureDetector(
              onTap: () {}, // block tap-through on card
              child: FractionallySizedBox(
                widthFactor: 0.88,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 420),
                  child: Container(
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color: context.cs.surface,
                      borderRadius: BorderRadius.circular(28),
                      border: Border.all(color: PolandColors.duoGold, width: 3),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const AnimatedPolandPanda(
                          mood: PandaMood.happyJump,
                          size: 148,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'تبریک! به این درس کاملاً مسلط شدی 🌟',
                          textAlign: TextAlign.center,
                          style: context.tt.headlineSmall?.copyWith(
                            color: PolandColors.duoGoldShadow,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'فوق‌العاده بود! هر ۴ مرحله معرفی، تمرین، تثبیت و چالش «${widget.lessonTitleFa}» را با استادی پشت سر گذاشتی و ۴۵ الماس جایزه گرفتی! یک قدم واقعی به استادی زبان نزدیک‌تر شدی 🚀',
                          textAlign: TextAlign.center,
                          style: context.tt.bodyMedium?.copyWith(
                            color: context.cs.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: 20),
                        SizedBox(
                          width: double.infinity,
                          child: TactileButton(
                            text: 'بزن بریم درس بعدی! 🚀',
                            backgroundColor: PolandColors.duoGold,
                            shadowColor: PolandColors.duoGoldShadow,
                            textColor: const Color(0xFF422800),
                            onPressed: widget.onDismiss,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _GoldenRaysPainter extends CustomPainter {
  final double spinDeg;
  const _GoldenRaysPainter({required this.spinDeg});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height * 0.42);
    const rayCount = 14;
    final rayPaint = Paint()
      ..color = const Color(0xFFFFD54F).withValues(alpha: 0.25)
      ..strokeWidth = 10
      ..strokeCap = StrokeCap.round;

    for (var i = 0; i < rayCount; i++) {
      final angle = (spinDeg + i * (360.0 / rayCount)) * math.pi / 180.0;
      final endX = center.dx + size.width * 0.65 * math.cos(angle);
      final endY = center.dy + size.width * 0.65 * math.sin(angle);
      canvas.drawLine(center, Offset(endX, endY), rayPaint);
    }

    for (var p = 0; p < 24; p++) {
      final a = (spinDeg * 1.4 + p * 15.0) * math.pi / 180.0;
      final radius = 95.0 + (p % 4) * 38.0;
      final px = center.dx + radius * math.cos(a);
      final py = center.dy + radius * math.sin(a);
      canvas.drawCircle(
        Offset(px, py),
        3.0 + (p % 3) * 2.0,
        Paint()
          ..color = p.isEven ? const Color(0xFFFFE57F) : const Color(0xFFFFC800),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _GoldenRaysPainter oldDelegate) =>
      oldDelegate.spinDeg != spinDeg;
}
