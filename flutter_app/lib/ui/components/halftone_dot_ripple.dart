import 'dart:math';
import 'package:flutter/material.dart';

/// Curated 3-stop chromatic palette for the halftone dot-matrix wave transition.
///
/// Mirrors the chromatic dispersion of studio halftone ripple cards:
/// - [leadingColor]: tint on the advancing front edge of the wave
/// - [peakColor]: saturated core color at the densest dot crest
/// - [trailingColor]: cool/luminous tail color as dots dissolve away
/// - [veilColor]: subtle translucent wash that bridges old -> new state inside the crest
class HalftoneWavePalette {
  final Color leadingColor;
  final Color peakColor;
  final Color trailingColor;
  final Color lightVeilColor;
  final Color darkVeilColor;

  const HalftoneWavePalette({
    required this.leadingColor,
    required this.peakColor,
    required this.trailingColor,
    this.lightVeilColor = const Color(0xFFFFFFFF),
    this.darkVeilColor = const Color(0xFF0E1117),
  });

  /// Indigo -> Orchid Magenta -> Electric Cyan (inspired by Deploy -> Live card).
  static const HalftoneWavePalette violetDeploy = HalftoneWavePalette(
    leadingColor: Color(0xFF6366F1),
    peakColor: Color(0xFFC026D3),
    trailingColor: Color(0xFF38BDF8),
  );

  /// Fresh Emerald -> Mint -> Aqua (inspired by Join -> You're in & confirmations).
  static const HalftoneWavePalette emeraldConfirm = HalftoneWavePalette(
    leadingColor: Color(0xFF059669),
    peakColor: Color(0xFF10B981),
    trailingColor: Color(0xFF2DD4BF),
  );

  /// Warm Coral -> Sunlit Amber Gold -> Mint (inspired by Boarding Pass & Victory).
  static const HalftoneWavePalette amberVictory = HalftoneWavePalette(
    leadingColor: Color(0xFFF97316),
    peakColor: Color(0xFFEAB308),
    trailingColor: Color(0xFF34D399),
  );

  /// Sleek Liquid-Mercury Titanium -> Silver -> Crisp Sky (matches Ora monochrome aesthetic).
  static const HalftoneWavePalette silverMercury = HalftoneWavePalette(
    leadingColor: Color(0xFF64748B),
    peakColor: Color(0xFF38BDF8),
    trailingColor: Color(0xFFA1A1AA),
  );

  /// Tasteful per-language chromatic wave palette for course switching.
  static HalftoneWavePalette forCourse(String courseId) {
    switch (courseId.trim().toLowerCase()) {
      case 'es':
        return amberVictory;
      case 'fr':
        return violetDeploy;
      case 'de':
        return const HalftoneWavePalette(
          leadingColor: Color(0xFFF59E0B),
          peakColor: Color(0xFFEF4444),
          trailingColor: Color(0xFFFB923C),
        );
      case 'tr':
        return const HalftoneWavePalette(
          leadingColor: Color(0xFFE11D48),
          peakColor: Color(0xFFF43F5E),
          trailingColor: Color(0xFFFB7185),
        );
      case 'ar':
        return emeraldConfirm;
      case 'zh':
        return const HalftoneWavePalette(
          leadingColor: Color(0xFFDC2626),
          peakColor: Color(0xFFF59E0B),
          trailingColor: Color(0xFFFBBF24),
        );
      case 'ru':
        return const HalftoneWavePalette(
          leadingColor: Color(0xFF2563EB),
          peakColor: Color(0xFF6366F1),
          trailingColor: Color(0xFF38BDF8),
        );
      case 'hy':
        return const HalftoneWavePalette(
          leadingColor: Color(0xFFEA580C),
          peakColor: Color(0xFF3B82F6),
          trailingColor: Color(0xFFF59E0B),
        );
      case 'en':
      default:
        return const HalftoneWavePalette(
          leadingColor: Color(0xFF3B82F6),
          peakColor: Color(0xFF0EA5E9),
          trailingColor: Color(0xFF34D399),
        );
    }
  }
}

/// Pure, deterministic sample output for a single grid cell in [HalftoneWaveMath].
class HalftoneDotSample {
  /// Normalized radius factor (`0.0..1.0`) multiplied by `spacing * 0.48`.
  final double radiusFactor;

  /// Opacity (`0.0..1.0`) of this dot at the current progress `t`.
  final double alpha;

  /// Position along the 3-stop chromatic wave (`0.0` = leading, `0.5` = peak, `1.0` = trailing).
  final double colorPosition;

  const HalftoneDotSample({
    required this.radiusFactor,
    required this.alpha,
    required this.colorPosition,
  });

  static const HalftoneDotSample hidden = HalftoneDotSample(
    radiusFactor: 0.0,
    alpha: 0.0,
    colorPosition: 0.5,
  );
}

/// Pure mathematical model for the expanding halftone dot-matrix wavefront.
///
/// Decoupled from Flutter widgets so wave timing, envelope fade, chromatic dispersion,
/// and zero-artifact idle guarantees can be verified with deterministic unit tests.
class HalftoneWaveMath {
  HalftoneWaveMath._();

  /// Balanced studio sweep curve: energetic start, full mid-card presence at t=0.45,
  /// and graceful corner shimmer through t=0.72..0.92 before dissolving at t=1.0.
  static double sweepCurve(double t) {
    final x = t.clamp(0.0, 1.0);
    // Blend gentle ease-out with smoothstep so the crest spends rich time across the card
    final smoothstep = x * x * (3.0 - 2.0 * x);
    final softEaseOut = 1.0 - (1.0 - x) * (1.0 - x);
    return smoothstep * 0.55 + softEaseOut * 0.45;
  }

  /// Backward-compatible alias for smooth ease-out curve.
  static double easeOutCubic(double t) => sweepCurve(t);

  /// Fast deterministic hash in `[-1.0, +1.0]` for subtle organic dither micro-variation.
  static double cellNoise(int col, int row) {
    int n = (col * 374761393 + row * 668265263) & 0x7fffffff;
    n = (n ^ (n >> 13)) * 1274126177;
    n = (n ^ (n >> 16)) & 0x7fffffff;
    return ((n % 1000) / 500.0) - 1.0;
  }

  /// Global amplitude envelope that cleanly starts at `0.0` (`t = 0`), stays rich through
  /// the sweep (`t ∈ [0.12, 0.80]`), and dissolves to exactly `0.0` (`t = 1.0`).
  static double globalEnvelope(double t) {
    if (t <= 0.0 || t >= 1.0) return 0.0;
    final attack = (t / 0.12).clamp(0.0, 1.0);
    final release = ((1.0 - t) / 0.22).clamp(0.0, 1.0);
    final smoothAttack = attack * attack * (3.0 - 2.0 * attack);
    final smoothRelease = release * release * (3.0 - 2.0 * release);
    return smoothAttack * smoothRelease;
  }

  /// Computes the normalized wavefront crest radius (`-0.12 .. 1.0 + bandHalfWidth`) for progress [t].
  static double wavefrontRadius(double t, {double bandHalfWidth = 0.28}) {
    final eased = sweepCurve(t);
    return -bandHalfWidth * 0.45 + eased * (1.0 + bandHalfWidth * 1.55);
  }

  /// Evaluates the halftone dot size, alpha, and chromatic position for a single cell
  /// at normalized distance [normDist] (`0.0` at origin, `1.0` at farthest corner).
  static HalftoneDotSample sampleCell({
    required double t,
    required double normDist,
    required int col,
    required int row,
    double bandHalfWidth = 0.28,
  }) {
    final env = globalEnvelope(t);
    if (env <= 0.001) return HalftoneDotSample.hidden;

    final crest = wavefrontRadius(t, bandHalfWidth: bandHalfWidth);
    final jitter = cellNoise(col, row) * 0.036;
    // delta > 0 means ahead of crest (leading edge); delta < 0 means behind crest (trailing tail)
    final delta = (normDist + jitter) - crest;
    final normalizedOffset = delta / bandHalfWidth;

    if (normalizedOffset.abs() >= 1.38) {
      return HalftoneDotSample.hidden;
    }

    // Crisp Gaussian bell creates dense halftone dots at crest & pinpoint micro-dots at edges
    final bell = exp(-normalizedOffset * normalizedOffset * 2.35);
    // Subtle checkerboard halftone modulation so adjacent dots shimmer organically
    final checker = ((col + row) & 1) == 0 ? 1.0 : 0.87;
    final radiusFactor = (bell * env * checker).clamp(0.0, 1.0);

    if (radiusFactor < 0.045) return HalftoneDotSample.hidden;

    // Color position: 0.0 = leading edge (+1), 0.5 = crest (0), 1.0 = trailing edge (-1)
    final colorPos = (0.5 - normalizedOffset * 0.56).clamp(0.0, 1.0);
    final alpha = (pow(bell, 0.68).toDouble() * env).clamp(0.0, 1.0);

    return HalftoneDotSample(
      radiusFactor: radiusFactor,
      alpha: alpha,
      colorPosition: colorPos,
    );
  }

  /// Interpolates across the 3-stop chromatic palette for [colorPosition] in `0..1`.
  static Color sampleColor(HalftoneWavePalette palette, double colorPosition) {
    final p = colorPosition.clamp(0.0, 1.0);
    if (p <= 0.5) {
      return Color.lerp(palette.leadingColor, palette.peakColor, p * 2.0) ?? palette.peakColor;
    }
    return Color.lerp(palette.peakColor, palette.trailingColor, (p - 0.5) * 2.0) ??
        palette.trailingColor;
  }
}

/// High-craft `CustomPainter` rendering a crisp halftone dot-matrix wave + feather-soft
/// chromatic glow strictly clipped to the card's bounds.
class HalftoneDotRipplePainter extends CustomPainter {
  final double progress;
  final Alignment origin;
  final HalftoneWavePalette palette;
  final bool isDark;
  final double dotSpacing;
  final double bandHalfWidth;

  const HalftoneDotRipplePainter({
    required this.progress,
    required this.origin,
    required this.palette,
    required this.isDark,
    this.dotSpacing = 7.2,
    this.bandHalfWidth = 0.28,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (progress <= 0.0 || progress >= 1.0 || size.isEmpty) return;

    final env = HalftoneWaveMath.globalEnvelope(progress);
    if (env <= 0.001) return;

    final ox = (origin.x * 0.5 + 0.5) * size.width;
    final oy = (origin.y * 0.5 + 0.5) * size.height;

    // Farthest corner distance from origin so the wave cleanly exits every corner
    final maxDist = max(
      max(
        hypot(ox, oy),
        hypot(size.width - ox, oy),
      ),
      max(
        hypot(ox, size.height - oy),
        hypot(size.width - ox, size.height - oy),
      ),
    );
    if (maxDist <= 1.0) return;

    // 1. Feather-soft chromatic glow localized under the halftone dot crest (no harsh opaque seam)
    final crest = HalftoneWaveMath.wavefrontRadius(progress, bandHalfWidth: bandHalfWidth);
    final ringRadius = (crest * maxDist).clamp(1.0, maxDist * 1.45);
    final gradRadiusPx = (crest + bandHalfWidth * 1.15) * maxDist;

    if (gradRadiusPx > 2.0) {
      final denom = max(0.05, crest + bandHalfWidth * 1.15);
      final innerStop = ((crest - bandHalfWidth * 1.15) / denom).clamp(0.0, 0.88);
      final crestStop = (crest / denom).clamp(innerStop + 0.03, 0.96);
      final trailingAlpha = (isDark ? 0.11 : 0.09) * env;
      final peakAlpha = (isDark ? 0.16 : 0.13) * env;
      final rect = Rect.fromCircle(center: Offset(ox, oy), radius: gradRadiusPx);
      canvas.drawRect(
        Offset.zero & size,
        Paint()
          ..shader = RadialGradient(
            colors: [
              Colors.transparent,
              palette.trailingColor.withValues(alpha: trailingAlpha),
              palette.peakColor.withValues(alpha: peakAlpha),
              Colors.transparent,
            ],
            stops: [
              innerStop,
              (innerStop + crestStop) * 0.5,
              crestStop,
              1.0,
            ],
          ).createShader(rect),
      );
    }

    // 2. Crisp halftone dot-matrix wave (adaptive spacing keeps big surfaces effortlessly 60fps)
    final double area = size.width * size.height;
    final double effectiveSpacing = area > 120000
        ? max(dotSpacing, sqrt(area / 1600.0))
        : dotSpacing.clamp(5.5, 13.0);
    final double maxDotRadius = effectiveSpacing * 0.46;

    final int cols = (size.width / effectiveSpacing).ceil() + 1;
    final int rows = (size.height / effectiveSpacing).ceil() + 1;
    final double offsetX = (size.width - (cols - 1) * effectiveSpacing) * 0.5;
    final double offsetY = (size.height - (rows - 1) * effectiveSpacing) * 0.5;

    final dotPaint = Paint()..style = PaintingStyle.fill;
    final double maxAlpha = isDark ? 0.90 : 0.84;
    final double activeBandPx = bandHalfWidth * 1.42 * maxDist;
    final double minCheckDist = ringRadius - activeBandPx;
    final double maxCheckDist = ringRadius + activeBandPx;

    for (int r = 0; r < rows; r++) {
      final cy = offsetY + r * effectiveSpacing;
      final dy = cy - oy;
      final dy2 = dy * dy;

      for (int c = 0; c < cols; c++) {
        final cx = offsetX + c * effectiveSpacing;
        final dx = cx - ox;
        final dist = sqrt(dx * dx + dy2);

        // Fast bounding-ring rejection skips ~65% of off-wave cells immediately
        if (dist < minCheckDist || dist > maxCheckDist) continue;

        final sample = HalftoneWaveMath.sampleCell(
          t: progress,
          normDist: dist / maxDist,
          col: c,
          row: r,
          bandHalfWidth: bandHalfWidth,
        );
        if (sample.radiusFactor <= 0.05 || sample.alpha <= 0.02) continue;

        final dotR = (sample.radiusFactor * maxDotRadius).clamp(0.75, maxDotRadius);
        final baseColor = HalftoneWaveMath.sampleColor(palette, sample.colorPosition);
        dotPaint.color = baseColor.withValues(alpha: (sample.alpha * maxAlpha).clamp(0.0, 1.0));
        canvas.drawCircle(Offset(cx, cy), dotR, dotPaint);
      }
    }
  }

  static double hypot(double a, double b) => sqrt(a * a + b * b);

  @override
  bool shouldRepaint(covariant HalftoneDotRipplePainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.origin != origin ||
      oldDelegate.palette != palette ||
      oldDelegate.isDark != isDark ||
      oldDelegate.dotSpacing != dotSpacing ||
      oldDelegate.bandHalfWidth != bandHalfWidth;
}

/// Reusable card-level Halftone Dot-Matrix Ripple state transition wrapper.
///
/// Triggers a silky chromatic halftone dot shockwave clipped cleanly to [borderRadius]
/// whenever [triggerKey] changes (or immediately on mount if [playOnMount] is `true`).
/// At rest (`t == 0` or `t == 1`), renders zero overlay overhead and never intercepts taps.
class HalftoneDotRippleOverlay extends StatefulWidget {
  final Widget child;
  final Object? triggerKey;
  final bool playOnMount;
  final Alignment origin;
  final BorderRadius borderRadius;
  final HalftoneWavePalette palette;
  final Duration duration;
  final double dotSpacing;
  final double bandHalfWidth;

  const HalftoneDotRippleOverlay({
    super.key,
    required this.child,
    this.triggerKey,
    this.playOnMount = false,
    this.origin = Alignment.center,
    this.borderRadius = const BorderRadius.all(Radius.circular(20)),
    this.palette = HalftoneWavePalette.violetDeploy,
    this.duration = const Duration(milliseconds: 820),
    this.dotSpacing = 7.2,
    this.bandHalfWidth = 0.28,
  });

  @override
  State<HalftoneDotRippleOverlay> createState() => _HalftoneDotRippleOverlayState();
}

class _HalftoneDotRippleOverlayState extends State<HalftoneDotRippleOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: widget.duration);
    if (widget.playOnMount) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        if (!MediaQuery.disableAnimationsOf(context)) {
          _controller.forward(from: 0.0);
        }
      });
    }
  }

  @override
  void didUpdateWidget(covariant HalftoneDotRippleOverlay oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.duration != widget.duration) {
      _controller.duration = widget.duration;
    }
    if (oldWidget.triggerKey != widget.triggerKey) {
      if (!MediaQuery.disableAnimationsOf(context)) {
        _controller.forward(from: 0.0);
      }
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return ClipRRect(
      borderRadius: widget.borderRadius,
      child: Stack(
        fit: StackFit.passthrough,
        children: [
          widget.child,
          Positioned.fill(
            child: IgnorePointer(
              child: AnimatedBuilder(
                animation: _controller,
                builder: (_, __) {
                  if (!_controller.isAnimating &&
                      (_controller.value <= 0.0 || _controller.value >= 1.0)) {
                    return const SizedBox.shrink();
                  }
                  return CustomPaint(
                    painter: HalftoneDotRipplePainter(
                      progress: _controller.value,
                      origin: widget.origin,
                      palette: widget.palette,
                      isDark: isDark,
                      dotSpacing: widget.dotSpacing,
                      bandHalfWidth: widget.bandHalfWidth,
                    ),
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}
