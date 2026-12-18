import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import '../../system/mestra_widget_service.dart';
import '../theme/poland_colors.dart';
import 'animated_poland_panda.dart';
import 'tactile_components.dart';

/// Duolingo-inspired Home Screen Streak Widget Promo Overlay (matching Video 1):
/// - Clean phone home-screen bezel mockup with rounded dark icon slots
/// - Live 2x2 animated Mestra Streak Widget cycling smoothly through expressive
///   Ora moods (happy sky, curious magenta, focused sunset, urgent crimson, and
///   emerald +1 celebration!) while displaying consecutive streak days.
/// - "الان اضافه کن" triggers real Android `AppWidgetManager.requestPinAppWidget`
///   via [MestraWidgetService.requestPinWidget] (with a clear web note in browser).
class StreakWidgetPromoDialog extends StatefulWidget {
  final int streakDays;
  final bool completedToday;
  final int streakFreezes;
  final VoidCallback onDismiss;
  final ValueChanged<String>? onResultMessage;

  const StreakWidgetPromoDialog({
    super.key,
    required this.streakDays,
    required this.completedToday,
    required this.streakFreezes,
    required this.onDismiss,
    this.onResultMessage,
  });

  @override
  State<StreakWidgetPromoDialog> createState() => _StreakWidgetPromoDialogState();
}

class _WidgetPreviewSlide {
  final List<Color> gradient;
  final PandaMood mood;
  final String captionFa;
  final bool incrementPreview;
  final Color flameColor;

  const _WidgetPreviewSlide({
    required this.gradient,
    required this.mood,
    required this.captionFa,
    this.incrementPreview = false,
    this.flameColor = Colors.white,
  });
}

class _StreakWidgetPromoDialogState extends State<StreakWidgetPromoDialog> {
  static const List<_WidgetPreviewSlide> _slides = <_WidgetPreviewSlide>[
    _WidgetPreviewSlide(
      gradient: [Color(0xFF38BDF8), Color(0xFF0EA5E9)],
      mood: PandaMood.happyFloat,
      captionFa: 'آماده یادگیری امروز!',
    ),
    _WidgetPreviewSlide(
      gradient: [Color(0xFFEC4899), Color(0xFFDB2777)],
      mood: PandaMood.peekingCurious,
      captionFa: 'فقط ۵ دقیقه تمرین...',
    ),
    _WidgetPreviewSlide(
      gradient: [Color(0xFFEA580C), Color(0xFFC2410C)],
      mood: PandaMood.kungFu,
      captionFa: 'شعله‌ات رو حفظ کن!',
    ),
    _WidgetPreviewSlide(
      gradient: [Color(0xFF7F1D1D), Color(0xFF271115)],
      mood: PandaMood.noHappy,
      captionFa: 'نذار زنجیره‌ات بشکنه!',
      flameColor: Color(0xFFFCA5A5),
    ),
    _WidgetPreviewSlide(
      gradient: [Color(0xFF16A34A), Color(0xFF15803D)],
      mood: PandaMood.happyJump,
      captionFa: 'آفرین! یک روز اضافه شد 🔥',
      incrementPreview: true,
      flameColor: Color(0xFFFFC800),
    ),
  ];

  int _slideIndex = 0;
  bool _pinning = false;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(milliseconds: 1700), (_) {
      if (!mounted) return;
      setState(() {
        _slideIndex = (_slideIndex + 1) % _slides.length;
      });
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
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

  Future<void> _handleAddNow() async {
    if (_pinning) return;
    setState(() => _pinning = true);
    final res = await MestraWidgetService.requestPinWidget(
      streakDays: widget.streakDays,
      completedToday: widget.completedToday,
      streakFreezes: widget.streakFreezes,
    );
    if (!mounted) return;
    setState(() => _pinning = false);

    if (res == WidgetPinResult.requested) {
      widget.onResultMessage?.call('درخواست افزودن ویجت مِسترا به صفحه اصلی ارسال شد 🔥');
    } else if (kIsWeb) {
      widget.onResultMessage?.call(
        'ویجت روزشمار روی نسخه اندروید مِسترا مستقیم به صفحه اصلی گوشی اضافه می‌شود 📱',
      );
    } else {
      widget.onResultMessage?.call(
        'از بخش Widgets صفحه اصلی گوشیت می‌تونی ویجت «روزشمار مِسترا» رو اضافه کنی 🔥',
      );
    }
    widget.onDismiss();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDark;
    final bgColor = isDark ? const Color(0xFF09090B) : const Color(0xFFFAFAFA);
    final phoneBodyColor = isDark ? const Color(0xFF14181F) : const Color(0xFFE4E4E7);
    final phoneBorderColor = isDark ? const Color(0xFF272D38) : const Color(0xFFD4D4D8);
    final slotColor = isDark ? const Color(0xFF202733) : const Color(0xFFD4D4D8);

    final slide = _slides[_slideIndex];
    final baseCount = widget.streakDays > 0 ? widget.streakDays : 1;
    final previewCount = slide.incrementPreview ? baseCount + 1 : baseCount;

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Material(
        color: bgColor,
        child: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              return SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: constraints.maxHeight),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        // Header Title
                        Padding(
                          padding: const EdgeInsets.only(top: 16),
                          child: Column(
                            children: [
                              Text(
                                'ویجت مِسترا رو به صفحه اصلی گوشیت اضافه کن!',
                                key: const Key('widget_promo_title'),
                                textAlign: TextAlign.center,
                                style: context.tt.headlineSmall?.copyWith(
                                  fontWeight: FontWeight.w900,
                                  height: 1.35,
                                  color: context.cs.onSurface,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                'تعداد روزهای پیاپی و حال‌وهوای اُرا همیشه جلوی چشمت باشه تا زنجیره‌ات هیچ‌وقت قطع نشه 🔥',
                                textAlign: TextAlign.center,
                                style: context.tt.bodyMedium?.copyWith(
                                  color: context.cs.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ),

                        const SizedBox(height: 24),

                        // Phone Mockup Frame with 2x2 Animated Live Streak Widget (matching Video 1)
                        Container(
                          key: const Key('widget_promo_phone_mockup'),
                          width: 266,
                          padding: const EdgeInsets.fromLTRB(20, 24, 20, 22),
                          decoration: BoxDecoration(
                            color: phoneBodyColor,
                            borderRadius: BorderRadius.circular(36),
                            border: Border.all(color: phoneBorderColor, width: 3),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: isDark ? 0.45 : 0.10),
                                blurRadius: 28,
                                offset: const Offset(0, 12),
                              ),
                            ],
                          ),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              // Top row: 2x2 Animated Mestra Widget + 2 stacked app icon placeholders
                              Row(
                                textDirection: TextDirection.ltr,
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  // 2x2 Live Animated Streak Widget Tile
                                  AnimatedContainer(
                                    key: const Key('widget_promo_live_tile'),
                                    duration: const Duration(milliseconds: 420),
                                    curve: Curves.easeInOut,
                                    width: 144,
                                    height: 144,
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(26),
                                      gradient: LinearGradient(
                                        begin: Alignment.topCenter,
                                        end: Alignment.bottomCenter,
                                        colors: slide.gradient,
                                      ),
                                      boxShadow: [
                                        BoxShadow(
                                          color: slide.gradient.first.withValues(alpha: 0.35),
                                          blurRadius: 18,
                                          offset: const Offset(0, 6),
                                        ),
                                      ],
                                    ),
                                    child: ClipRRect(
                                      borderRadius: BorderRadius.circular(26),
                                      child: Stack(
                                        children: [
                                          // Top-left flame + live streak counter (just like Video 1)
                                          Positioned(
                                            top: 12,
                                            left: 12,
                                            right: 12,
                                            child: Row(
                                              textDirection: TextDirection.ltr,
                                              children: [
                                                Icon(
                                                  Icons.local_fire_department_rounded,
                                                  color: slide.flameColor,
                                                  size: 22,
                                                ),
                                                const SizedBox(width: 4),
                                                AnimatedSwitcher(
                                                  duration: const Duration(milliseconds: 260),
                                                  transitionBuilder: (child, anim) =>
                                                      ScaleTransition(scale: anim, child: child),
                                                  child: Text(
                                                    _toPersianDigits(previewCount),
                                                    key: ValueKey<int>(previewCount),
                                                    style: const TextStyle(
                                                      color: Colors.white,
                                                      fontSize: 22,
                                                      fontWeight: FontWeight.w900,
                                                    ),
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),

                                          // Expressive Ora mascot peeking from bottom of widget
                                          Positioned(
                                            left: 0,
                                            right: 0,
                                            bottom: 18,
                                            child: Center(
                                              child: AnimatedSwitcher(
                                                duration: const Duration(milliseconds: 350),
                                                child: AnimatedPolandPanda(
                                                  key: ValueKey<PandaMood>(slide.mood),
                                                  mood: slide.mood,
                                                  size: 74,
                                                ),
                                              ),
                                            ),
                                          ),

                                          // Subtle mini Persian caption bar at bottom
                                          Positioned(
                                            left: 8,
                                            right: 8,
                                            bottom: 6,
                                            child: Text(
                                              slide.captionFa,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              textAlign: TextAlign.center,
                                              style: TextStyle(
                                                color: Colors.white.withValues(alpha: 0.94),
                                                fontSize: 10,
                                                fontWeight: FontWeight.w800,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),

                                  const SizedBox(width: 14),

                                  // Right-side placeholder home screen icons (2 rows)
                                  Column(
                                    children: [
                                      _AppIconSlot(color: slotColor),
                                      const SizedBox(height: 16),
                                      _AppIconSlot(color: slotColor),
                                    ],
                                  ),
                                ],
                              ),

                              const SizedBox(height: 16),

                              // Bottom row of 3 placeholder home screen app icons
                              Row(
                                textDirection: TextDirection.ltr,
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  _AppIconSlot(color: slotColor),
                                  _AppIconSlot(color: slotColor),
                                  _AppIconSlot(color: slotColor),
                                ],
                              ),
                            ],
                          ),
                        ),

                        const SizedBox(height: 28),

                        // Bottom CTAs: ADD NOW + MAYBE LATER
                        Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            SizedBox(
                              width: double.infinity,
                              child: TactileButton(
                                text: 'الان اضافه کن',
                                loading: _pinning,
                                backgroundColor: const Color(0xFF2563EB),
                                shadowColor: const Color(0xFF1D4ED8),
                                textColor: Colors.white,
                                onPressed: _handleAddNow,
                              ),
                            ),
                            const SizedBox(height: 10),
                            SizedBox(
                              width: double.infinity,
                              child: TextButton(
                                onPressed: widget.onDismiss,
                                child: Text(
                                  'فعلاً نه، بعداً',
                                  style: context.tt.titleSmall?.copyWith(
                                    fontWeight: FontWeight.w800,
                                    color: context.cs.onSurfaceVariant,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

class _AppIconSlot extends StatelessWidget {
  final Color color;
  const _AppIconSlot({required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 62,
      height: 62,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(18),
      ),
    );
  }
}
