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
  final Color? backgroundColor;
  final Color? shadowColor;
  final Color? textColor;
  final double height;
  final IconData? icon;
  final bool loading;

  const TactileButton({
    super.key,
    required this.text,
    required this.onPressed,
    this.backgroundColor,
    this.shadowColor,
    this.textColor,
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
    final defaultBg = cs.primary;
    final defaultShadow =
        context.isDark ? const Color(0xFFD4D4D8) : const Color(0xFF09090B);
    final defaultFg = cs.onPrimary;
    final effectiveBg = _enabled ? (widget.backgroundColor ?? defaultBg) : cs.surfaceContainerHighest;
    final effectiveShadow = _enabled ? (widget.shadowColor ?? defaultShadow) : cs.outline;
    final effectiveFg = _enabled ? (widget.textColor ?? defaultFg) : cs.onSurfaceVariant;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final pressOffset = (_pressed && _enabled) ? lipHeight : 0.0;

    return Semantics(
      button: true,
      enabled: _enabled,
      liveRegion: widget.loading,
      label: widget.loading ? 'در حال انجام، ${widget.text}' : null,
      child: LayoutBuilder(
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
                    duration: reduceMotion
                        ? Duration.zero
                        : Duration(milliseconds: _pressed ? 65 : 145),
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
      ),
    );
  }
}

/// Authentic Duolingo glossy pill progress bar with inner white highlight streak.
/// Exact 1-to-1 Flutter port of TactileComponents.kt -> DuolingoProgressBar.
class DuolingoProgressBar extends StatelessWidget {
  final double progress;
  final Color? color;
  final Color? trackColor;
  final double height;
  final bool animate;

  const DuolingoProgressBar({
    super.key,
    required this.progress,
    this.color,
    this.trackColor,
    this.height = 16,
    this.animate = true,
  });

  @override
  Widget build(BuildContext context) {
    final effectiveColor = color ?? context.cs.primary;
    final effectiveTrack = trackColor ?? context.cs.surfaceContainerHighest;
    final target = progress.clamp(0.0, 1.0);

    Widget buildBar(double val) => ClipRRect(
          borderRadius: BorderRadius.circular(height / 2),
          child: SizedBox(
            height: height,
            width: double.infinity,
            child: CustomPaint(
              painter: _GlossyProgressBarPainter(
                progress: val,
                color: effectiveColor,
                trackColor: effectiveTrack,
              ),
            ),
          ),
        );

    if (!animate || MediaQuery.disableAnimationsOf(context)) return buildBar(target);

    return TweenAnimationBuilder<double>(
      tween: Tween<double>(end: target),
      duration: const Duration(milliseconds: 320),
      curve: Curves.easeOutCubic,
      builder: (_, animValue, __) => buildBar(animValue),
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

    if (progress <= 0.001) return;

    // Active bar
    final fillW = math.max(size.width * progress, size.height).clamp(0.0, size.width);
    canvas.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTWH(0, 0, fillW, size.height), r),
      Paint()..color = color,
    );

    // Signature glossy inner highlight stripe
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
  final bool unlimitedHearts;

  const TopHudBar({
    super.key,
    required this.course,
    required this.profile,
    required this.onCourseClick,
    required this.onStreakClick,
    required this.onGemsClick,
    required this.onHeartsClick,
    this.unlimitedHearts = false,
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
                    borderRadius: BorderRadius.circular(14),
                    side: BorderSide(color: borderColor, width: 1.2),
                  ),
                  child: InkWell(
                    onTap: onCourseClick,
                    borderRadius: BorderRadius.circular(14),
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
                          unlimitedHearts ? '∞' : '${profile.hearts}',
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
          Divider(height: 1, thickness: 1, color: borderColor),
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
              border: Border.all(
                color: Colors.white.withValues(alpha: context.isDark ? 0.14 : 0.08),
                width: 1.0,
              ),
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
/// - 4-segment outer progress ring ONLY while in progress (0/4..3/4) — disappears cleanly at 4/4 golden!
/// - Floating bouncing "معرفی / تمرین / تثبیت / دور طلایی" speech bubble tooltip with downward arrow
/// - Duolingo-matched 70x64 3D oval disc (7.5dp bottom lip) with bold centered icon (38dp star / 32dp activity)
/// - Transforms to clean Duolingo Legendary Gold at 4/4 (diagonal sunlit sheen, zero outer ring)
class LessonPathNode extends StatefulWidget {
  /// Exact Duolingo mobile path node proportions (dp).
  static const double discWidth = 72.0;
  static const double discHeight = 64.0;
  static const double lipHeight = 8.0;
  static const double ringContainerWidth = 94.0;
  static const double ringContainerHeight = 84.0;
  static const double starIconSize = 38.0;
  static const double standardIconSize = 32.0;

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

  bool get _isGolden => widget.completions >= 4;
  bool _reduced = false;
  bool get _shouldBob => !_reduced && widget.isCurrentNext && widget.unlocked;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduced = MediaQuery.disableAnimationsOf(context);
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
  }

  @override
  void dispose() {
    _bobCtrl?.dispose();
    super.dispose();
  }

  IconData _resolveIcon() {
    if (!widget.unlocked) return Icons.lock_rounded;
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

  double _resolveIconSize() {
    if (!widget.unlocked) return 28.0;
    return widget.iconType == LessonIconType.star
        ? LessonPathNode.starIconSize
        : LessonPathNode.standardIconSize;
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
        return 'دور طلایی';
      default:
        return 'مرور';
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDark;
    final borderColor = context.polandColors.border;

    final faceColor = !widget.unlocked
        ? (isDark ? const Color(0xFF1F1F23) : const Color(0xFFE4E4E7))
        : (_isGolden ? PolandColors.duoGold : widget.unitAccentColor);
    final lipColor = !widget.unlocked
        ? (isDark ? const Color(0xFF141417) : const Color(0xFFD4D4D8))
        : (_isGolden ? const Color(0xFFD19000) : widget.unitAccentShadow);
    final faceIsLight = ThemeData.estimateBrightnessForColor(faceColor) == Brightness.light;
    final isGoldenStar = _isGolden && widget.iconType == LessonIconType.star;
    final iconColor = !widget.unlocked
        ? (isDark ? const Color(0xFF52525B) : const Color(0xFF71717A))
        : (_isGolden
            ? (isGoldenStar ? const Color(0xFFC27800) : const Color(0xFFFFF6D1))
            : (faceIsLight ? const Color(0xFF09090B) : Colors.white));
    final ringActiveColor = widget.unitAccentColor;

    const lipDp = LessonPathNode.lipHeight;
    final pressOffset = (_pressed && widget.unlocked) ? 5.0 : 0.0;

    final discWidget = SizedBox(
      key: const Key('lesson_node_disc'),
      width: LessonPathNode.discWidth,
      height: LessonPathNode.discHeight,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          // Bottom 3D oval cylinder lip
          Positioned(
            left: 0,
            right: 0,
            top: lipDp,
            bottom: 0,
            child: ClipOval(
              child: ColoredBox(color: lipColor),
            ),
          ),
          // Top smooth oval button face
          AnimatedPositioned(
            duration: const Duration(milliseconds: 70),
            curve: Curves.easeOutCubic,
            left: 0,
            right: 0,
            top: pressOffset,
            bottom: lipDp - pressOffset,
            child: ClipOval(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: _isGolden
                      ? const LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Color(0xFFFFDA1F),
                            PolandColors.duoGold,
                            Color(0xFFFFBF00),
                          ],
                          stops: [0.0, 0.58, 1.0],
                        )
                      : null,
                  color: _isGolden ? null : faceColor,
                ),
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    if (widget.unlocked)
                      Positioned.fill(
                        child: CustomPaint(
                          painter: _isGolden
                              ? const _GoldenDuolingoShinePainter()
                              : const _NodeGlossCrescentPainter(),
                        ),
                      ),
                    Icon(
                      _resolveIcon(),
                      color: iconColor,
                      size: _resolveIconSize(),
                      shadows: _isGolden && !isGoldenStar
                          ? const [
                              Shadow(
                                color: Color(0xCCBD7700),
                                offset: Offset(0, 2),
                                blurRadius: 0,
                              ),
                            ]
                          : null,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );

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
                    border: Border.all(color: borderColor, width: 1.5),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: isDark ? 0.28 : 0.07),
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
                          ? (isDark ? PolandColors.duoGold : const Color(0xFFB47800))
                          : context.cs.onSurface,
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

        // Clean Duolingo stepping-stone disc:
        // - While in progress (0/4..3/4): sleek 4-segment elliptical ring evenly frames the 72x64 oval disc.
        // - Once golden (4/4): outer 4-segment ring is completely removed for a clean golden coin!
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
          child: _isGolden
              ? Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: discWidget,
                )
              : SizedBox(
                  width: LessonPathNode.ringContainerWidth,
                  height: LessonPathNode.ringContainerHeight,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      Positioned.fill(
                        child: CustomPaint(
                          key: const Key('lesson_node_progress_ring'),
                          painter: _NodeRingPainter(
                            completions: widget.completions,
                            activeColor: ringActiveColor,
                            trackColor: borderColor,
                          ),
                        ),
                      ),
                      discWidget,
                    ],
                  ),
                ),
        ),

        const SizedBox(height: 4),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 152),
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
        if (!_isGolden)
          Text(
            '${widget.completions} از ۴',
            style: context.tt.labelSmall?.copyWith(
              fontWeight: FontWeight.w700,
              color: context.cs.onSurfaceVariant,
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
        size.height * 0.26,
      ),
      Paint()..color = Colors.white.withValues(alpha: 0.22),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Duolingo's crisp sunlit diagonal sheen bands across Legendary Gold nodes.
class _GoldenDuolingoShinePainter extends CustomPainter {
  const _GoldenDuolingoShinePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final ribbonPaint = Paint()
      ..color = const Color(0xFFFFF499).withValues(alpha: 0.44)
      ..style = PaintingStyle.fill;

    // Primary crisp diagonal sheen band (bottom-left to top-right, matching Duolingo)
    final wideRibbon = Path()
      ..moveTo(size.width * 0.22, -4)
      ..lineTo(size.width * 0.52, -4)
      ..lineTo(size.width * 0.22, size.height + 4)
      ..lineTo(-size.width * 0.08, size.height + 4)
      ..close();
    canvas.drawPath(wideRibbon, ribbonPaint);

    // Secondary slender parallel accent sheen
    final thinRibbon = Path()
      ..moveTo(size.width * 0.62, -4)
      ..lineTo(size.width * 0.72, -4)
      ..lineTo(size.width * 0.42, size.height + 4)
      ..lineTo(size.width * 0.32, size.height + 4)
      ..close();
    canvas.drawPath(thinRibbon, ribbonPaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _NodeRingPainter extends CustomPainter {
  final int completions;
  final Color activeColor;
  final Color trackColor;

  const _NodeRingPainter({
    required this.completions,
    required this.activeColor,
    required this.trackColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    const strokeWidth = 6.5;
    const pad = strokeWidth / 2 + 1.5;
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
  }

  @override
  bool shouldRepaint(covariant _NodeRingPainter oldDelegate) =>
      oldDelegate.completions != completions ||
      oldDelegate.activeColor != activeColor ||
      oldDelegate.trackColor != trackColor;
}

/// Dramatic End-of-Unit Timed Boss Challenge node styled like Duolingo's Unit Trophy Gate.
/// Exact 1-to-1 Flutter port of TactileComponents.kt -> TimedBossNode.
class TimedBossNode extends StatefulWidget {
  final String titleFa;
  final bool unlocked;
  final bool completed;
  final int bestSecondsLeft;
  final PandaMood mood;
  final VoidCallback onTap;

  const TimedBossNode({
    super.key,
    required this.titleFa,
    required this.unlocked,
    required this.completed,
    required this.bestSecondsLeft,
    this.mood = PandaMood.kungFu,
    required this.onTap,
  });

  @override
  State<TimedBossNode> createState() => _TimedBossNodeState();
}

class _TimedBossNodeState extends State<TimedBossNode>
    with TickerProviderStateMixin {
  AnimationController? _pulseCtrl;

  bool _reduced = false;
  bool get _shouldPulse => !_reduced && widget.unlocked && !widget.completed;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduced = MediaQuery.disableAnimationsOf(context);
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
                    AnimatedPolandPanda(mood: widget.mood, size: 64)
                  else
                    SizedBox(
                      width: 60,
                      height: 60,
                      child: Stack(
                        alignment: Alignment.center,
                        clipBehavior: Clip.none,
                        children: [
                          Opacity(
                            opacity: 0.72,
                            child: AnimatedPolandPanda(
                              mood: widget.mood,
                              size: 56,
                            ),
                          ),
                          PositionedDirectional(
                            end: -2,
                            bottom: -2,
                            child: Container(
                              width: 24,
                              height: 24,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: context.cs.surfaceContainerHighest,
                                border: Border.all(
                                  color: context.cs.outline.withValues(alpha: 0.7),
                                  width: 1.5,
                                ),
                              ),
                              child: Icon(
                                Icons.lock_rounded,
                                color: context.cs.onSurfaceVariant,
                                size: 13,
                              ),
                            ),
                          ),
                        ],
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
                              ? 'درس‌های این یونیت رو کامل کن تا چالش زمان‌دار باز شه'
                              : (widget.completed
                                  ? 'عالی بود! بهترین رکوردت: ${widget.bestSecondsLeft} ثانیه وقت اضافه 🏆'
                                  : 'چالش زمان‌دار پایان یونیت! قبل از تموم شدن وقت پاسخ بده ⏱️'),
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

/// Full-screen Golden Mastery Celebration when a lesson reaches 4/4!
/// Fully responsive across compact mobile, landscape, tablet, and desktop viewports.
class GoldenCelebrationOverlay extends StatefulWidget {
  final String lessonTitleFa;
  final VoidCallback onDismiss;

  final PandaMood? celebrationMood;

  const GoldenCelebrationOverlay({
    super.key,
    required this.lessonTitleFa,
    required this.onDismiss,
    this.celebrationMood,
  });

  @override
  State<GoldenCelebrationOverlay> createState() => _GoldenCelebrationOverlayState();
}

class _GoldenCelebrationOverlayState extends State<GoldenCelebrationOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulseCtrl;
  late final PandaMood _mood;

  @override
  void initState() {
    super.initState();
    _mood = widget.celebrationMood ??
        PandaMood.pickCelebrationMood(math.Random().nextInt(10000));
    _pulseCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3600),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _pulseCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDark;
    final goldBorder = isDark
        ? PolandColors.duoGold.withValues(alpha: 0.72)
        : PolandColors.duoGoldDeep.withValues(alpha: 0.80);

    return Directionality(
      textDirection: TextDirection.rtl,
      child: SizedBox.expand(
        child: Material(
          color: Colors.black.withValues(alpha: isDark ? 0.78 : 0.62),
          child: GestureDetector(
            onTap: widget.onDismiss,
            behavior: HitTestBehavior.opaque,
            child: SafeArea(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final isCompactHeight = constraints.maxHeight < 540;
                  final isNarrowWidth = constraints.maxWidth < 360;
                  final orbSize = (constraints.maxHeight * (isCompactHeight ? 0.20 : 0.22))
                      .clamp(76.0, 140.0);
                  final horizontalPad = isNarrowWidth ? 14.0 : 20.0;
                  final verticalPad = isCompactHeight ? 12.0 : 20.0;
                  final cardPad = isCompactHeight ? 16.0 : 24.0;

                  return Stack(
                    fit: StackFit.expand,
                    children: [
                      Positioned.fill(
                        child: IgnorePointer(
                          child: AnimatedBuilder(
                            animation: _pulseCtrl,
                            builder: (_, __) => CustomPaint(
                              painter: _GoldenAuraPainter(
                                pulse: Curves.easeInOut.transform(_pulseCtrl.value),
                                isDark: isDark,
                              ),
                            ),
                          ),
                        ),
                      ),
                      SingleChildScrollView(
                        physics: const BouncingScrollPhysics(),
                        padding: EdgeInsets.symmetric(
                          horizontal: horizontalPad,
                          vertical: verticalPad,
                        ),
                        child: ConstrainedBox(
                          constraints: BoxConstraints(
                            minHeight: math.max(0.0, constraints.maxHeight - verticalPad * 2),
                          ),
                          child: Center(
                            child: GestureDetector(
                              onTap: () {}, // block tap-through on card
                              child: ConstrainedBox(
                                constraints: const BoxConstraints(maxWidth: 420),
                                child: Container(
                                  width: double.infinity,
                                  padding: EdgeInsets.all(cardPad),
                                  decoration: BoxDecoration(
                                    color: context.cs.surface,
                                    borderRadius: BorderRadius.circular(28),
                                    border: Border.all(color: goldBorder, width: 2),
                                    boxShadow: [
                                      BoxShadow(
                                        color: PolandColors.duoGold.withValues(
                                          alpha: isDark ? 0.22 : 0.18,
                                        ),
                                        blurRadius: 36,
                                        spreadRadius: 2,
                                        offset: const Offset(0, 12),
                                      ),
                                    ],
                                  ),
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 12,
                                          vertical: 5,
                                        ),
                                        decoration: BoxDecoration(
                                          color: context.polandColors.goldGlow,
                                          borderRadius: BorderRadius.circular(10),
                                          border: Border.all(
                                            color: PolandColors.duoGold.withValues(alpha: 0.45),
                                          ),
                                        ),
                                        child: Text(
                                          'تسلط کامل (۴ از ۴)',
                                          style: context.tt.labelMedium?.copyWith(
                                            color: context.polandColors.idleInk,
                                            fontWeight: FontWeight.w800,
                                          ),
                                        ),
                                      ),
                                  SizedBox(height: isCompactHeight ? 10 : 14),
                                  AnimatedPolandPanda(
                                    mood: _mood,
                                    size: orbSize,
                                  ),
                                  SizedBox(height: isCompactHeight ? 8 : 12),
                                  Text(
                                    'این درس طلایی شد!',
                                    textAlign: TextAlign.center,
                                    style: (isNarrowWidth
                                            ? context.tt.titleLarge
                                            : context.tt.headlineSmall)
                                        ?.copyWith(
                                      color: context.polandColors.idleInk,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    'هر ۴ دورِ «${widget.lessonTitleFa}» رو عالی رد کردی. دیگه این بخش کامل تو ذهنت مونده.',
                                    textAlign: TextAlign.center,
                                    style: context.tt.bodyMedium?.copyWith(
                                      color: context.cs.onSurfaceVariant,
                                      height: 1.55,
                                    ),
                                  ),
                                  SizedBox(height: isCompactHeight ? 16 : 22),
                                  SizedBox(
                                    width: double.infinity,
                                    child: TactileButton(
                                      text: 'ادامه مسیر',
                                      backgroundColor: PolandColors.duoGold,
                                      shadowColor: PolandColors.duoGoldShadow,
                                      textColor: const Color(0xFF2B1D00),
                                      onPressed: widget.onDismiss,
                                    ),
                                  ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Soft, responsive radial champagne-gold ambient halo (zero cartoon rays or dots).
class _GoldenAuraPainter extends CustomPainter {
  final double pulse;
  final bool isDark;

  const _GoldenAuraPainter({required this.pulse, required this.isDark});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height * 0.46);
    final baseRadius = math.min(size.width, size.height) * (0.46 + pulse * 0.06);
    final rect = Rect.fromCircle(center: center, radius: baseRadius);

    canvas.drawCircle(
      center,
      baseRadius,
      Paint()
        ..shader = RadialGradient(
          colors: [
            PolandColors.duoGoldHighlight.withValues(alpha: isDark ? 0.18 : 0.24),
            PolandColors.duoGold.withValues(alpha: isDark ? 0.09 : 0.11),
            PolandColors.duoGold.withValues(alpha: 0.0),
          ],
          stops: const [0.0, 0.48, 1.0],
        ).createShader(rect),
    );
  }

  @override
  bool shouldRepaint(covariant _GoldenAuraPainter oldDelegate) =>
      oldDelegate.pulse != pulse || oldDelegate.isDark != isDark;
}
