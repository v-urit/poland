import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../data/models/models.dart';
import '../../system/audio_feedback_manager.dart';
import '../../system/audio_pack_downloader.dart';
import '../theme/poland_colors.dart';
import 'animated_poland_panda.dart';
import 'tactile_components.dart';

/// Converts ASCII digits to Persian digits for clean Farsi numeric display.
String toPersianDigits(Object input) {
  const en = ['0', '1', '2', '3', '4', '5', '6', '7', '8', '9'];
  const fa = ['۰', '۱', '۲', '۳', '۴', '۵', '۶', '۷', '۸', '۹'];
  var out = input.toString();
  for (var i = 0; i < en.length; i++) {
    out = out.replaceAll(en[i], fa[i]);
  }
  return out;
}

/// Tactile linear progress bar that ALWAYS fills strictly from LEFT to RIGHT
/// (`Directionality.ltr`), even inside an RTL Persian application.
///
/// - Pass [value] in `[0.0, 1.0]` for real determinate progress.
/// - Pass `null` for a smooth left-to-right indeterminate loading sweep.
class LtrLinearProgressBar extends StatefulWidget {
  final double? value;
  final double height;
  final Color? fillColor;
  final Color? secondaryFillColor;

  const LtrLinearProgressBar({
    super.key,
    required this.value,
    this.height = 18,
    this.fillColor,
    this.secondaryFillColor,
  });

  @override
  State<LtrLinearProgressBar> createState() => _LtrLinearProgressBarState();
}

class _LtrLinearProgressBarState extends State<LtrLinearProgressBar>
    with SingleTickerProviderStateMixin {
  late final AnimationController _shimmerCtrl;

  @override
  void initState() {
    super.initState();
    _shimmerCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _shimmerCtrl.value = 0.5;
    } else if (!_shimmerCtrl.isAnimating) {
      _shimmerCtrl.repeat();
    }
  }

  @override
  void dispose() {
    _shimmerCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final trackColor = context.cs.surfaceContainerHighest;
    final borderColor = context.polandColors.border;
    final primary = widget.fillColor ?? PolandColors.duoSkyBlue;
    final secondary = widget.secondaryFillColor ?? PolandColors.duoGreen;

    return Directionality(
      textDirection: TextDirection.ltr,
      child: Container(
        height: widget.height,
        width: double.infinity,
        decoration: BoxDecoration(
          color: trackColor,
          borderRadius: BorderRadius.circular(widget.height / 2),
          border: Border.all(color: borderColor, width: 1.5),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular((widget.height / 2) - 1),
          child: widget.value == null
              ? AnimatedBuilder(
                  animation: _shimmerCtrl,
                  builder: (_, __) {
                    return LayoutBuilder(
                      builder: (_, constraints) {
                        final w = constraints.maxWidth;
                        final barW = w * 0.36;
                        final x = -barW + (w + barW) * _shimmerCtrl.value;
                        return Stack(
                          children: [
                            Positioned(
                              left: x,
                              top: 0,
                              bottom: 0,
                              width: barW,
                              child: Container(
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(widget.height / 2),
                                  gradient: LinearGradient(
                                    begin: Alignment.centerLeft,
                                    end: Alignment.centerRight,
                                    colors: [
                                      primary.withValues(alpha: 0.75),
                                      secondary,
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ],
                        );
                      },
                    );
                  },
                )
              : TweenAnimationBuilder<double>(
                  tween: Tween<double>(end: widget.value!.clamp(0.0, 1.0)),
                  duration: const Duration(milliseconds: 240),
                  curve: Curves.easeOutCubic,
                  builder: (_, animatedProgress, __) {
                    return LayoutBuilder(
                      builder: (_, constraints) {
                        final fillWidth = constraints.maxWidth * animatedProgress;
                        return Stack(
                          children: [
                            Positioned(
                              left: 0,
                              top: 0,
                              bottom: 0,
                              width: fillWidth,
                              child: Container(
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(widget.height / 2),
                                  gradient: LinearGradient(
                                    begin: Alignment.centerLeft,
                                    end: Alignment.centerRight,
                                    colors: [primary, secondary],
                                  ),
                                ),
                                child: Stack(
                                  children: [
                                    // Tactile glossy highlight strip along top
                                    Positioned(
                                      left: 6,
                                      right: 6,
                                      top: 3,
                                      height: (widget.height * 0.24).clamp(3.0, 5.0),
                                      child: DecoratedBox(
                                        decoration: BoxDecoration(
                                          color: Colors.white.withValues(alpha: 0.32),
                                          borderRadius: BorderRadius.circular(99),
                                        ),
                                      ),
                                    ),
                                    // Subtle left-to-right traveling sheen while downloading
                                    if (animatedProgress > 0.04 && animatedProgress < 1.0)
                                      AnimatedBuilder(
                                        animation: _shimmerCtrl,
                                        builder: (_, __) {
                                          final sheenW = math.max(28.0, fillWidth * 0.28);
                                          final sx = -sheenW +
                                              (fillWidth + sheenW) * _shimmerCtrl.value;
                                          return Positioned(
                                            left: sx,
                                            top: 0,
                                            bottom: 0,
                                            width: sheenW,
                                            child: DecoratedBox(
                                              decoration: BoxDecoration(
                                                gradient: LinearGradient(
                                                  colors: [
                                                    Colors.white.withValues(alpha: 0.0),
                                                    Colors.white.withValues(alpha: 0.30),
                                                    Colors.white.withValues(alpha: 0.0),
                                                  ],
                                                ),
                                              ),
                                            ),
                                          );
                                        },
                                      ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        );
                      },
                    );
                  },
                ),
        ),
      ),
    );
  }
}

/// Cohesive animated loading placeholder for any screen/section waiting on async data
/// (app bootstrap, Smart Coach conversations/messages, etc.).
class PolandSectionLoadingView extends StatefulWidget {
  final String titleFa;
  final String subtitleFa;
  final double? progress;
  final bool compact;

  const PolandSectionLoadingView({
    super.key,
    required this.titleFa,
    this.subtitleFa = 'لطفاً چند لحظه صبر کن...',
    this.progress,
    this.compact = false,
  });

  @override
  State<PolandSectionLoadingView> createState() => _PolandSectionLoadingViewState();
}

class _PolandSectionLoadingViewState extends State<PolandSectionLoadingView>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulseCtrl = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2000),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _pulseCtrl.value = 0.5;
    } else if (!_pulseCtrl.isAnimating) {
      _pulseCtrl.repeat();
    }
  }

  @override
  void dispose() {
    _pulseCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final pandaSize = widget.compact ? 116.0 : 156.0;
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 360),
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: 24,
            vertical: widget.compact ? 20 : 32,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                width: pandaSize + 44,
                height: pandaSize + 44,
                child: AnimatedBuilder(
                  animation: _pulseCtrl,
                  builder: (_, child) => CustomPaint(
                    painter: _AcousticRingsPainter(
                      t: _pulseCtrl.value,
                      color: PolandColors.duoSkyBlue,
                      completed: false,
                    ),
                    child: Center(child: child),
                  ),
                  child: AnimatedPolandPanda(
                    mood: PandaMood.peekingCurious,
                    size: pandaSize,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                widget.titleFa,
                textAlign: TextAlign.center,
                style: (widget.compact ? context.tt.titleMedium : context.tt.titleLarge)?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                widget.subtitleFa,
                textAlign: TextAlign.center,
                style: context.tt.bodySmall?.copyWith(
                  color: context.cs.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 18),
              LtrLinearProgressBar(
                value: widget.progress,
                height: widget.compact ? 12 : 16,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Full-screen animated loading view shown when entering a language/CEFR level
/// whose single-file `.polpack` audio bundle is being scanned, downloaded (or resumed
/// after interruption), and unpacked on-device.
class LanguagePackDownloadScreen extends StatefulWidget {
  final LanguageCourse course;
  final CourseLevel level;
  final VoidCallback onDismiss;
  final VoidCallback onRetry;

  const LanguagePackDownloadScreen({
    super.key,
    required this.course,
    this.level = CourseLevel.basic,
    required this.onDismiss,
    required this.onRetry,
  });

  @override
  State<LanguagePackDownloadScreen> createState() => _LanguagePackDownloadScreenState();
}

class _LanguagePackDownloadScreenState extends State<LanguagePackDownloadScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _waveCtrl = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2200),
  );

  Timer? _autoDismissTimer;
  bool _scheduledDismiss = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _waveCtrl.value = 0.5;
    } else if (!_waveCtrl.isAnimating) {
      _waveCtrl.repeat();
    }
  }

  @override
  void dispose() {
    _autoDismissTimer?.cancel();
    _waveCtrl.dispose();
    super.dispose();
  }

  void _scheduleAutoDismiss() {
    if (_scheduledDismiss) return;
    _scheduledDismiss = true;
    _autoDismissTimer = Timer(const Duration(milliseconds: 620), () {
      if (mounted) widget.onDismiss();
    });
  }

  @override
  Widget build(BuildContext context) {
    final course = widget.course;
    final level = widget.level;
    final levelCode = AudioFeedbackManager.levelToPackCode(level);
    final packId = '${course.id.toLowerCase()}:$levelCode';
    final narrator = AudioFeedbackManager.narratorForLanguage(course.ttsLanguageTag);
    final section = course.sections.firstWhere(
      (s) => s.level == level,
      orElse: () => course.sections.first,
    );
    final defaultClipCount = AudioFeedbackManager.extractSectionPhrases(section).length * 2;

    return Material(
      color: Theme.of(context).scaffoldBackgroundColor,
      child: SafeArea(
        child: ValueListenableBuilder<Map<String, LevelPackProgress>>(
          valueListenable: AudioFeedbackManager.instance.levelPacksNotifier,
          builder: (context, levelMap, _) {
            final pack = levelMap[packId];
            final phase = pack?.phase ?? PackDownloadPhase.scanning;
            final totalClips = (pack != null && pack.totalClips > 0)
                ? pack.totalClips
                : defaultClipCount;
            final progress = pack?.progress ?? 0.03;
            final percent = (progress * 100).round().clamp(0, 100);
            final isComplete = phase == PackDownloadPhase.complete;
            final hasError = phase == PackDownloadPhase.error;
            final wasResumed = pack?.wasResumed ?? false;

            if (isComplete) {
              _scheduleAutoDismiss();
            }

            final String phaseLabelFa;
            final IconData phaseIcon;
            final Color phaseAccent;
            switch (phase) {
              case PackDownloadPhase.scanning:
                phaseLabelFa = 'در حال بررسی فایل‌های ذخیره‌شده...';
                phaseIcon = Icons.manage_search_rounded;
                phaseAccent = PolandColors.duoSkyBlue;
              case PackDownloadPhase.resuming:
                phaseLabelFa =
                    'ادامه دانلود از ٪${toPersianDigits(pack?.resumedPercent ?? 0)} ذخیره شده (بدون دانلود مجدد)';
                phaseIcon = Icons.play_circle_filled_rounded;
                phaseAccent = PolandColors.duoGreen;
              case PackDownloadPhase.downloading:
                phaseLabelFa = (pack?.imageCount ?? 0) > 0 ? 'مرحلهٔ ۲ از ۲ · تصاویر' : 'مرحلهٔ ۱ از ۲ · صداها';
                phaseIcon = Icons.downloading_rounded;
                phaseAccent = PolandColors.duoSkyBlue;
              case PackDownloadPhase.unpacking:
                phaseLabelFa = 'در حال استخراج و ذخیره‌سازی صداها در برنامه...';
                phaseIcon = Icons.inventory_2_rounded;
                phaseAccent = PolandColors.duoGreen;
              case PackDownloadPhase.complete:
                phaseLabelFa = 'بستهٔ صدا و تصویر سطح ${level.badge} آماده شد!';
                phaseIcon = Icons.check_circle_rounded;
                phaseAccent = PolandColors.duoGreen;
              case PackDownloadPhase.paused:
                phaseLabelFa = 'دانلود متوقف شد؛ پیشرفت ذخیره شده و آماده ادامه است.';
                phaseIcon = Icons.pause_circle_filled_rounded;
                phaseAccent = PolandColors.duoGoldShadow;
              case PackDownloadPhase.error:
                phaseLabelFa = pack?.errorMessageFa ??
                    'اینترنت قطع شد؛ پیشرفت ذخیره شده و با تلاش مجدد از ادامه دانلود می‌شود.';
                phaseIcon = Icons.wifi_off_rounded;
                phaseAccent = PolandColors.heartRuby;
              case PackDownloadPhase.idle:
                phaseLabelFa = 'آماده‌سازی بستهٔ صدا و تصویر...';
                phaseIcon = Icons.cloud_download_rounded;
                phaseAccent = PolandColors.duoSkyBlue;
            }

            final String sizeSummaryFa;
            if (pack != null && pack.imageCount > 0) {
              sizeSummaryFa = '${toPersianDigits(pack.savedImages)} از ${toPersianDigits(pack.imageCount)} تصویر';
            } else if (pack != null && pack.totalPackBytes > 0) {
              final dl = toPersianDigits(LevelPackProgress.formatBytesFa(pack.downloadedBytes))
                  .replaceAll('.', '٫');
              final tot = toPersianDigits(LevelPackProgress.formatBytesFa(pack.totalPackBytes))
                  .replaceAll('.', '٫');
              sizeSummaryFa = '$dl از $tot';
            } else {
              sizeSummaryFa = 'در حال محاسبه حجم...';
            }

            final String detailSummaryFa;
            if (phase == PackDownloadPhase.unpacking || isComplete) {
              final unpacked = (pack?.unpackedClips ?? 0).clamp(0, totalClips);
              detailSummaryFa =
                  '${toPersianDigits(unpacked)} از ${toPersianDigits(totalClips)} صدا استخراج شد';
            } else {
              detailSummaryFa =
                  '${toPersianDigits(totalClips)} صدا (عادی و آهسته)';
            }

            return Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 460),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      // Animated Panda + calm download progress ring + vector language flag badge
                      SizedBox(
                        width: 216,
                        height: 216,
                        child: AnimatedBuilder(
                          animation: _waveCtrl,
                          builder: (_, child) => CustomPaint(
                            painter: _DownloadOrbitPainter(
                              t: _waveCtrl.value,
                              progress: progress,
                              color: isComplete
                                  ? PolandColors.duoGreen
                                  : (hasError
                                      ? PolandColors.heartRuby
                                      : PolandColors.duoSkyBlue),
                              completed: isComplete,
                              hasError: hasError,
                            ),
                            child: child,
                          ),
                          child: Stack(
                            alignment: Alignment.center,
                            children: [
                              SizedBox(
                                width: 164,
                                height: 164,
                                child: AnimatedPolandPanda(
                                  mood: isComplete
                                      ? PandaMood.happyJump
                                      : (hasError
                                          ? PandaMood.noHappy
                                          : PandaMood.peekingCurious),
                                  size: 164,
                                ),
                              ),
                              Positioned(
                                bottom: 14,
                                right: 18,
                                child: Container(
                                  width: 52,
                                  height: 52,
                                  decoration: BoxDecoration(
                                    color: context.cs.surface,
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: isComplete
                                          ? PolandColors.duoGreen
                                          : PolandColors.duoSkyBlue,
                                      width: 2.5,
                                    ),
                                    boxShadow: [
                                      BoxShadow(
                                        color: Colors.black.withValues(alpha: 0.12),
                                        blurRadius: 10,
                                        offset: const Offset(0, 4),
                                      ),
                                    ],
                                  ),
                                  alignment: Alignment.center,
                                  child: isComplete
                                      ? const Icon(
                                          Icons.check_rounded,
                                          color: PolandColors.duoGreen,
                                          size: 30,
                                        )
                                      : _CircularLanguageFlag(
                                          courseId: course.id,
                                          size: 42,
                                        ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),

                      // Strictly fixed-height Cloud -> Device download transfer animation
                      // (zero layout bounce on every frame & across all phases)
                      SizedBox(
                        width: 224,
                        height: 42,
                        child: _DownloadTransferAnimation(
                          animation: _waveCtrl,
                          phase: phase,
                          isComplete: isComplete,
                          hasError: hasError,
                        ),
                      ),
                      const SizedBox(height: 12),

                      // Heading with Language + Active CEFR Level
                      Text(
                        isComplete
                            ? 'صدا و تصویر ${course.nameFa} • سطح ${level.badge} آماده شد!'
                            : (hasError
                                ? 'توقف دانلود بسته ${course.nameFa} • سطح ${level.badge}'
                                : 'بستهٔ صدا و تصویر ${course.nameFa} • سطح ${level.badge}'),
                        textAlign: TextAlign.center,
                        style: context.tt.headlineSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                          color: isComplete ? PolandColors.duoGreen : context.cs.onSurface,
                        ),
                      ),
                      const SizedBox(height: 8),

                      // Narrator + Level subtitle chip
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                        decoration: BoxDecoration(
                          color: context.cs.surfaceContainerHighest,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: context.polandColors.border),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(
                              Icons.record_voice_over_rounded,
                              size: 16,
                              color: PolandColors.duoSkyBlue,
                            ),
                            const SizedBox(width: 8),
                            Flexible(
                              child: Text(
                                '${level.titleFa} • گوینده اختصاصی: ${narrator.displayNameFa}',
                                textAlign: TextAlign.center,
                                style: context.tt.labelMedium?.copyWith(
                                  color: context.cs.onSurfaceVariant,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 20),

                      // Progress Card with strict Left-to-Right linear progress bar + phase badge
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(18),
                        decoration: BoxDecoration(
                          color: context.cs.surface,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: hasError
                                ? PolandColors.heartRuby.withValues(alpha: 0.55)
                                : (wasResumed
                                    ? PolandColors.duoGreen.withValues(alpha: 0.55)
                                    : context.polandColors.border),
                            width: 2,
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            ConstrainedBox(
                              constraints: const BoxConstraints(minHeight: 44),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                crossAxisAlignment: CrossAxisAlignment.center,
                                children: [
                                  Expanded(
                                    child: Row(
                                      children: [
                                        Icon(phaseIcon, size: 18, color: phaseAccent),
                                        const SizedBox(width: 7),
                                        Expanded(
                                          child: Text(
                                            phaseLabelFa,
                                            maxLines: 2,
                                            overflow: TextOverflow.ellipsis,
                                            style: context.tt.labelLarge?.copyWith(
                                              fontWeight: FontWeight.w800,
                                              color: hasError
                                                  ? PolandColors.heartRuby
                                                  : context.cs.onSurface,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Text(
                                    '٪${toPersianDigits(percent)}',
                                    style: context.tt.headlineSmall?.copyWith(
                                      fontWeight: FontWeight.w900,
                                      color: isComplete
                                          ? PolandColors.duoGreen
                                          : (hasError
                                              ? PolandColors.heartRuby
                                              : PolandColors.duoSkyBlue),
                                      fontFeatures: const [FontFeature.tabularFigures()],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 12),

                            // Strictly LEFT-TO-RIGHT linear progress bar
                            LtrLinearProgressBar(
                              value: progress,
                              height: 20,
                              fillColor: isComplete
                                  ? PolandColors.duoGreen
                                  : (hasError
                                      ? PolandColors.heartRuby
                                      : PolandColors.duoSkyBlue),
                              secondaryFillColor:
                                  hasError ? PolandColors.streakFlame : PolandColors.duoGreen,
                            ),
                            const SizedBox(height: 12),

                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Flexible(
                                  child: Text(
                                    detailSummaryFa,
                                    style: context.tt.bodySmall?.copyWith(
                                      fontWeight: FontWeight.w700,
                                      color: context.cs.onSurfaceVariant,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  sizeSummaryFa,
                                  style: context.tt.bodySmall?.copyWith(
                                    fontWeight: FontWeight.w800,
                                    color: PolandColors.duoSkyBlue,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),
                      Text(
                        'بعد از صداها، تصاویر همین سطح ذخیره می‌شوند. تصاویر مشترک فقط یک بار دانلود می‌شوند.',
                        textAlign: TextAlign.center,
                        style: context.tt.bodySmall?.copyWith(
                          color: context.cs.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 18),

                      // Action buttons
                      if (hasError) ...[
                        SizedBox(
                          width: double.infinity,
                          child: TactileButton(
                            text: (pack?.downloadedBytes ?? 0) > 0
                                ? 'ادامه دانلود از ٪${toPersianDigits(percent)}'
                                : 'تلاش مجدد برای دانلود',
                            backgroundColor: PolandColors.duoSkyBlue,
                            shadowColor: PolandColors.duoSkyBlueShadow,
                            onPressed: widget.onRetry,
                          ),
                        ),
                        const SizedBox(height: 10),
                        TextButton(
                          onPressed: widget.onDismiss,
                          child: const Text('ورود به مسیر درس‌ها'),
                        ),
                      ] else if (!isComplete) ...[
                        TextButton(
                          onPressed: widget.onDismiss,
                          child: Text(
                            'ادامه در پس‌زمینه',
                            style: context.tt.labelLarge?.copyWith(
                              color: context.cs.onSurfaceVariant,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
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

/// Fixed-height, zero-jitter Cloud -> Device download transfer animation.
/// Draws entirely on a fixed Canvas (224x42) so the layout height never shifts
/// by even a fraction of a pixel on any animation frame.
class _DownloadTransferAnimation extends StatelessWidget {
  final Animation<double> animation;
  final PackDownloadPhase phase;
  final bool isComplete;
  final bool hasError;

  const _DownloadTransferAnimation({
    required this.animation,
    required this.phase,
    required this.isComplete,
    required this.hasError,
  });

  @override
  Widget build(BuildContext context) {
    final trackColor = context.polandColors.border;
    final surfaceColor = context.cs.surface;
    return Directionality(
      textDirection: TextDirection.ltr,
      child: AnimatedBuilder(
        animation: animation,
        builder: (_, __) => CustomPaint(
          size: const Size(224, 42),
          painter: _DownloadTransferPainter(
            t: animation.value,
            phase: phase,
            isComplete: isComplete,
            hasError: hasError,
            trackColor: trackColor,
            surfaceColor: surfaceColor,
          ),
        ),
      ),
    );
  }
}

class _DownloadTransferPainter extends CustomPainter {
  final double t;
  final PackDownloadPhase phase;
  final bool isComplete;
  final bool hasError;
  final Color trackColor;
  final Color surfaceColor;

  _DownloadTransferPainter({
    required this.t,
    required this.phase,
    required this.isComplete,
    required this.hasError,
    required this.trackColor,
    required this.surfaceColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final cy = size.height / 2;
    const leftNodeX = 22.0;
    final rightNodeX = size.width - 22.0;
    const nodeR = 17.0;

    const startX = leftNodeX + nodeR + 8;
    final endX = rightNodeX - nodeR - 8;
    final laneW = endX - startX;

    final accentStart = hasError
        ? PolandColors.heartRuby
        : (isComplete ? PolandColors.duoGreen : PolandColors.duoSkyBlue);
    final accentEnd = hasError ? PolandColors.heartRuby : PolandColors.duoGreen;

    // 1. Subtle horizontal transfer guide rail (left -> right)
    final railPaint = Paint()
      ..color = trackColor.withValues(alpha: 0.75)
      ..strokeWidth = 3.0
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(Offset(startX, cy), Offset(endX, cy), railPaint);

    // 2. Animated stream along the rail according to download phase
    if (isComplete) {
      final doneRail = Paint()
        ..shader = LinearGradient(
          colors: [PolandColors.duoSkyBlue, PolandColors.duoGreen],
        ).createShader(Rect.fromLTRB(startX, cy - 2, endX, cy + 2))
        ..strokeWidth = 3.5
        ..strokeCap = StrokeCap.round;
      canvas.drawLine(Offset(startX, cy), Offset(endX, cy), doneRail);
    } else if (hasError) {
      // Small centered pause badge on the rail
      final midX = (startX + endX) / 2;
      canvas.drawCircle(
        Offset(midX, cy),
        7,
        Paint()..color = PolandColors.heartRuby.withValues(alpha: 0.16),
      );
      canvas.drawCircle(
        Offset(midX, cy),
        3.5,
        Paint()..color = PolandColors.heartRuby,
      );
    } else if (phase == PackDownloadPhase.scanning) {
      // Smooth back-and-forth scan beam (strictly horizontal, fixed Y)
      final scanPos = 0.5 - 0.5 * math.cos(t * math.pi * 2);
      final beamW = laneW * 0.34;
      final bx = startX + (laneW - beamW) * scanPos;
      final beamRect = RRect.fromRectAndRadius(
        Rect.fromLTWH(bx, cy - 3.5, beamW, 7),
        const Radius.circular(99),
      );
      canvas.drawRRect(
        beamRect,
        Paint()
          ..shader = LinearGradient(
            colors: [
              PolandColors.duoSkyBlue.withValues(alpha: 0.25),
              PolandColors.duoSkyBlue,
              PolandColors.duoSkyBlue.withValues(alpha: 0.25),
            ],
          ).createShader(beamRect.outerRect),
      );
    } else {
      // Active downloading / resuming / unpacking: 3 sleek data capsules flowing left -> right
      const packetCount = 3;
      for (var i = 0; i < packetCount; i++) {
        final p = (t + i / packetCount) % 1.0;
        final px = startX + laneW * p;
        final fade = (math.sin(p * math.pi)).clamp(0.0, 1.0);
        final color = Color.lerp(PolandColors.duoSkyBlue, PolandColors.duoGreen, p)!;

        // Soft glow behind packet
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(center: Offset(px, cy), width: 22, height: 10),
            const Radius.circular(99),
          ),
          Paint()..color = color.withValues(alpha: 0.22 * fade),
        );

        // Crisp pill packet
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(center: Offset(px, cy), width: 15, height: 6.5),
            const Radius.circular(99),
          ),
          Paint()..color = color.withValues(alpha: 0.95 * fade),
        );
      }

      // 3 subtle directional chevrons (`> > >`) showing left-to-right flow
      for (var i = 0; i < 3; i++) {
        final cx = startX + laneW * (0.25 + i * 0.25);
        final pulse = ((math.sin(t * math.pi * 2 - i * 0.9) + 1) / 2);
        final chevPaint = Paint()
          ..color = Color.lerp(PolandColors.duoSkyBlue, PolandColors.duoGreen, i / 2)!
              .withValues(alpha: 0.22 + 0.45 * pulse)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.0
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round;
        final chev = Path()
          ..moveTo(cx - 2.8, cy - 15.0)
          ..lineTo(cx + 1.8, cy - 11.8)
          ..lineTo(cx - 2.8, cy - 8.6);
        canvas.drawPath(chev, chevPaint);
      }
    }

    // 3. Left node: Cloud / Server circle
    _drawNodeCircle(canvas, Offset(leftNodeX, cy), nodeR, accentStart);
    _drawCloudIcon(canvas, Offset(leftNodeX, cy), accentStart);

    // 4. Right node: Local Bundle / Device circle with crisp download arrow (or checkmark)
    _drawNodeCircle(canvas, Offset(rightNodeX, cy), nodeR, accentEnd);
    if (isComplete) {
      _drawCheckIcon(canvas, Offset(rightNodeX, cy), PolandColors.duoGreen);
    } else if (hasError) {
      _drawPauseIcon(canvas, Offset(rightNodeX, cy), PolandColors.heartRuby);
    } else {
      // Subtle downward arrow pulse strictly inside the 17px circle (zero layout change)
      final arrowShift = math.sin(t * math.pi * 2) * 1.4;
      _drawDownloadArrowIcon(canvas, Offset(rightNodeX, cy), accentEnd, arrowShift);
    }
  }

  void _drawNodeCircle(Canvas canvas, Offset center, double r, Color border) {
    canvas.drawCircle(center, r, Paint()..color = surfaceColor);
    canvas.drawCircle(
      center,
      r,
      Paint()
        ..color = border.withValues(alpha: 0.14)
        ..style = PaintingStyle.fill,
    );
    canvas.drawCircle(
      center,
      r,
      Paint()
        ..color = border.withValues(alpha: 0.65)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.8,
    );
  }

  void _drawCloudIcon(Canvas canvas, Offset c, Color color) {
    final p = Paint()
      ..color = color
      ..style = PaintingStyle.fill;
    canvas.drawCircle(Offset(c.dx - 4.2, c.dy + 1.5), 4.0, p);
    canvas.drawCircle(Offset(c.dx + 4.2, c.dy + 1.8), 3.6, p);
    canvas.drawCircle(Offset(c.dx - 0.3, c.dy - 1.5), 4.8, p);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTRB(c.dx - 7.8, c.dy + 0.5, c.dx + 7.6, c.dy + 5.5),
        const Radius.circular(3),
      ),
      p,
    );
  }

  void _drawDownloadArrowIcon(Canvas canvas, Offset c, Color color, double dy) {
    final p = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.3
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    // Vertical shaft + chevron arrowhead
    canvas.drawLine(
      Offset(c.dx, c.dy - 6.5 + dy),
      Offset(c.dx, c.dy + 2.2 + dy),
      p,
    );
    final arrow = Path()
      ..moveTo(c.dx - 4.2, c.dy - 1.5 + dy)
      ..lineTo(c.dx, c.dy + 2.6 + dy)
      ..lineTo(c.dx + 4.2, c.dy - 1.5 + dy);
    canvas.drawPath(arrow, p);

    // Fixed tray line at bottom
    canvas.drawLine(
      Offset(c.dx - 6.0, c.dy + 6.5),
      Offset(c.dx + 6.0, c.dy + 6.5),
      p,
    );
  }

  void _drawCheckIcon(Canvas canvas, Offset c, Color color) {
    final p = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.6
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final path = Path()
      ..moveTo(c.dx - 5.5, c.dy + 0.5)
      ..lineTo(c.dx - 1.5, c.dy + 4.5)
      ..lineTo(c.dx + 6.0, c.dy - 4.5);
    canvas.drawPath(path, p);
  }

  void _drawPauseIcon(Canvas canvas, Offset c, Color color) {
    final p = Paint()
      ..color = color
      ..strokeWidth = 2.6
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(Offset(c.dx - 3.2, c.dy - 4.8), Offset(c.dx - 3.2, c.dy + 4.8), p);
    canvas.drawLine(Offset(c.dx + 3.2, c.dy - 4.8), Offset(c.dx + 3.2, c.dy + 4.8), p);
  }

  @override
  bool shouldRepaint(covariant _DownloadTransferPainter oldDelegate) =>
      oldDelegate.t != t ||
      oldDelegate.phase != phase ||
      oldDelegate.isComplete != isComplete ||
      oldDelegate.hasError != hasError;
}

/// Calm circular download progress ring around the Panda hero (replaces sound-wave rings).
class _DownloadOrbitPainter extends CustomPainter {
  final double t;
  final double progress;
  final Color color;
  final bool completed;
  final bool hasError;

  _DownloadOrbitPainter({
    required this.t,
    required this.progress,
    required this.color,
    required this.completed,
    required this.hasError,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final ringR = size.shortestSide * 0.44;

    // Soft calm halo behind panda
    canvas.drawCircle(
      center,
      size.shortestSide * 0.37,
      Paint()..color = color.withValues(alpha: completed ? 0.14 : 0.08),
    );

    // Subtle track circle
    canvas.drawCircle(
      center,
      ringR,
      Paint()
        ..color = color.withValues(alpha: 0.14)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4.0,
    );

    // Real determinate arc matching actual download progress (clockwise from top)
    final sweep = (progress.clamp(0.04, 1.0)) * math.pi * 2;
    final arcRect = Rect.fromCircle(center: center, radius: ringR);
    final arcPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4.5
      ..strokeCap = StrokeCap.round
      ..shader = SweepGradient(
        startAngle: -math.pi / 2,
        endAngle: math.pi * 1.5,
        colors: hasError
            ? [PolandColors.heartRuby, PolandColors.streakFlame]
            : [PolandColors.duoSkyBlue, PolandColors.duoGreen, PolandColors.duoSkyBlue],
      ).createShader(arcRect);
    canvas.drawArc(arcRect, -math.pi / 2, sweep, false, arcPaint);

    // Gentle orbiting download dot at the tip of the active arc
    if (!completed && !hasError) {
      final tipAngle = -math.pi / 2 + sweep;
      final tip = Offset(
        center.dx + ringR * math.cos(tipAngle),
        center.dy + ringR * math.sin(tipAngle),
      );
      final glowAlpha = 0.20 + 0.18 * ((math.sin(t * math.pi * 2) + 1) / 2);
      canvas.drawCircle(tip, 8.5, Paint()..color = PolandColors.duoGreen.withValues(alpha: glowAlpha));
      canvas.drawCircle(tip, 4.2, Paint()..color = PolandColors.duoGreen);
    }
  }

  @override
  bool shouldRepaint(covariant _DownloadOrbitPainter oldDelegate) =>
      oldDelegate.t != t ||
      oldDelegate.progress != progress ||
      oldDelegate.color != color ||
      oldDelegate.completed != completed ||
      oldDelegate.hasError != hasError;
}

class _AcousticRingsPainter extends CustomPainter {
  final double t;
  final Color color;
  final bool completed;

  _AcousticRingsPainter({
    required this.t,
    required this.color,
    required this.completed,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final maxRadius = size.shortestSide * 0.49;
    final minRadius = size.shortestSide * 0.28;

    // Soft halo behind panda
    final haloPaint = Paint()
      ..color = color.withValues(alpha: completed ? 0.16 : 0.10)
      ..style = PaintingStyle.fill;
    canvas.drawCircle(center, size.shortestSide * 0.36, haloPaint);

    // 3 expanding acoustic wave rings
    for (var i = 0; i < 3; i++) {
      final p = (t + i / 3) % 1.0;
      final radius = minRadius + (maxRadius - minRadius) * p;
      final opacity = ((1.0 - p) * (completed ? 0.45 : 0.32)).clamp(0.0, 1.0);
      final ringPaint = Paint()
        ..color = color.withValues(alpha: opacity)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5 - p * 1.2;
      canvas.drawCircle(center, radius, ringPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _AcousticRingsPainter oldDelegate) =>
      oldDelegate.t != t ||
      oldDelegate.color != color ||
      oldDelegate.completed != completed;
}

/// Crisp vector circular flag badge for all 9 supported languages, ensuring vibrant
/// rendering on Web/CanvasKit/Linux/mobile even when OS color flag emojis are missing.
class _CircularLanguageFlag extends StatelessWidget {
  final String courseId;
  final double size;

  const _CircularLanguageFlag({
    required this.courseId,
    this.size = 42,
  });

  @override
  Widget build(BuildContext context) {
    return ClipOval(
      child: SizedBox(
        width: size,
        height: size,
        child: CustomPaint(
          painter: _CircularFlagPainter(courseId: courseId),
        ),
      ),
    );
  }
}

class _CircularFlagPainter extends CustomPainter {
  final String courseId;

  const _CircularFlagPainter({required this.courseId});

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final p = Paint()..style = PaintingStyle.fill;

    switch (courseId) {
      case 'de': // Germany: black, red, gold horizontal bands
        p.color = const Color(0xFF1F2328);
        canvas.drawRect(Rect.fromLTWH(0, 0, w, h / 3), p);
        p.color = const Color(0xFFDD0000);
        canvas.drawRect(Rect.fromLTWH(0, h / 3, w, h / 3), p);
        p.color = const Color(0xFFFFCE00);
        canvas.drawRect(Rect.fromLTWH(0, 2 * h / 3, w, h / 3 + 1), p);
        break;
      case 'es': // Spain: red, gold (double), red
        p.color = const Color(0xFFAA151B);
        canvas.drawRect(Rect.fromLTWH(0, 0, w, h * 0.26), p);
        p.color = const Color(0xFFF1BF00);
        canvas.drawRect(Rect.fromLTWH(0, h * 0.26, w, h * 0.48), p);
        p.color = const Color(0xFFAA151B);
        canvas.drawRect(Rect.fromLTWH(0, h * 0.74, w, h * 0.27), p);
        break;
      case 'fr': // France: blue, white, red vertical bands
        p.color = const Color(0xFF0055A4);
        canvas.drawRect(Rect.fromLTWH(0, 0, w / 3, h), p);
        p.color = const Color(0xFFFFFFFF);
        canvas.drawRect(Rect.fromLTWH(w / 3, 0, w / 3, h), p);
        p.color = const Color(0xFFEF4135);
        canvas.drawRect(Rect.fromLTWH(2 * w / 3, 0, w / 3 + 1, h), p);
        break;
      case 'ru': // Russia: white, blue, red horizontal bands
        p.color = const Color(0xFFF8FAFC);
        canvas.drawRect(Rect.fromLTWH(0, 0, w, h / 3), p);
        p.color = const Color(0xFF0039A6);
        canvas.drawRect(Rect.fromLTWH(0, h / 3, w, h / 3), p);
        p.color = const Color(0xFFD52B1E);
        canvas.drawRect(Rect.fromLTWH(0, 2 * h / 3, w, h / 3 + 1), p);
        break;
      case 'hy': // Armenia: red, blue, orange horizontal bands
        p.color = const Color(0xFFD90012);
        canvas.drawRect(Rect.fromLTWH(0, 0, w, h / 3), p);
        p.color = const Color(0xFF0033A0);
        canvas.drawRect(Rect.fromLTWH(0, h / 3, w, h / 3), p);
        p.color = const Color(0xFFF2A800);
        canvas.drawRect(Rect.fromLTWH(0, 2 * h / 3, w, h / 3 + 1), p);
        break;
      case 'zh': // China: red field with golden star
        p.color = const Color(0xFFDE2910);
        canvas.drawRect(Rect.fromLTWH(0, 0, w, h), p);
        p.color = const Color(0xFFFFDE00);
        _drawStar(canvas, Offset(w * 0.34, h * 0.38), w * 0.17, p);
        _drawStar(canvas, Offset(w * 0.62, h * 0.24), w * 0.06, p);
        _drawStar(canvas, Offset(w * 0.70, h * 0.38), w * 0.06, p);
        _drawStar(canvas, Offset(w * 0.68, h * 0.54), w * 0.06, p);
        _drawStar(canvas, Offset(w * 0.58, h * 0.65), w * 0.06, p);
        break;
      case 'tr': // Turkey: red field with white crescent & star
        p.color = const Color(0xFFE30A17);
        canvas.drawRect(Rect.fromLTWH(0, 0, w, h), p);
        p.color = Colors.white;
        canvas.drawCircle(Offset(w * 0.42, h * 0.50), w * 0.22, p);
        p.color = const Color(0xFFE30A17);
        canvas.drawCircle(Offset(w * 0.48, h * 0.50), w * 0.175, p);
        p.color = Colors.white;
        _drawStar(canvas, Offset(w * 0.67, h * 0.50), w * 0.10, p);
        break;
      case 'ar': // Arabic (Saudi green with clean white script & sword motif)
        p.color = const Color(0xFF006C35);
        canvas.drawRect(Rect.fromLTWH(0, 0, w, h), p);
        p.color = Colors.white;
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(w * 0.22, h * 0.36, w * 0.56, h * 0.11),
            const Radius.circular(4),
          ),
          p,
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(w * 0.26, h * 0.58, w * 0.48, h * 0.07),
            const Radius.circular(3),
          ),
          p,
        );
        break;
      case 'en': // English: US stars & stripes
      default:
        const stripeCount = 7;
        final stripeH = h / stripeCount;
        for (var i = 0; i < stripeCount; i++) {
          p.color = i.isEven ? const Color(0xFFB22234) : Colors.white;
          canvas.drawRect(Rect.fromLTWH(0, i * stripeH, w, stripeH + 0.5), p);
        }
        p.color = const Color(0xFF3C3B6E);
        canvas.drawRect(Rect.fromLTWH(0, 0, w * 0.52, h * 0.54), p);
        p.color = Colors.white;
        for (var row = 0; row < 3; row++) {
          for (var col = 0; col < 3; col++) {
            canvas.drawCircle(
              Offset(w * (0.13 + col * 0.13), h * (0.14 + row * 0.14)),
              w * 0.032,
              p,
            );
          }
        }
        break;
    }

    // Subtle glass sheen across top half
    final sheen = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          Colors.white.withValues(alpha: 0.26),
          Colors.white.withValues(alpha: 0.0),
        ],
      ).createShader(Rect.fromLTWH(0, 0, w, h * 0.5));
    canvas.drawRect(Rect.fromLTWH(0, 0, w, h * 0.5), sheen);
  }

  void _drawStar(Canvas canvas, Offset center, double outerR, Paint paint) {
    final innerR = outerR * 0.42;
    final path = Path();
    for (var i = 0; i < 10; i++) {
      final r = i.isEven ? outerR : innerR;
      final angle = -math.pi / 2 + i * math.pi / 5;
      final pt = Offset(
        center.dx + r * math.cos(angle),
        center.dy + r * math.sin(angle),
      );
      if (i == 0) {
        path.moveTo(pt.dx, pt.dy);
      } else {
        path.lineTo(pt.dx, pt.dy);
      }
    }
    path.close();
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _CircularFlagPainter oldDelegate) =>
      oldDelegate.courseId != courseId;
}

