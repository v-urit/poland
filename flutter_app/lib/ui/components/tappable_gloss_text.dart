import '../../data/curriculum/answer_grader.dart';
import 'package:flutter/material.dart';
import '../../data/curriculum/word_hint_resolver.dart';
import '../../system/audio_feedback_manager.dart';
import '../theme/poland_colors.dart';

/// Displays target-language text with subtle dotted/dashed underlines on every word
/// that has a resolvable Persian gloss in [WordHintResolver].
///
/// Tapping any underlined word opens a Duolingo-style floating gloss popover card
/// right above/below the tapped word showing 1–3 concise Persian meanings.
class TappableGlossText extends StatefulWidget {
  final String text;
  final String courseId;
  final TextStyle? textStyle;
  final TextAlign textAlign;
  final Map<String, List<String>>? localOverrides;
  final Color? underlineColor;
  final bool enabled;
  final String? transcript;

  const TappableGlossText({
    super.key,
    required this.text,
    required this.courseId,
    this.textStyle,
    this.textAlign = TextAlign.start,
    this.localOverrides,
    this.underlineColor,
    this.enabled = true,
    this.transcript,
  });

  @override
  State<TappableGlossText> createState() => _TappableGlossTextState();
}

class _TappableGlossTextState extends State<TappableGlossText> {
  OverlayEntry? _activeOverlay;
  int? _activeTokenIndex;

  @override
  void didUpdateWidget(covariant TappableGlossText oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.text != widget.text || oldWidget.courseId != widget.courseId) {
      _dismissPopover();
    }
  }

  @override
  void dispose() {
    _activeOverlay?.remove();
    _activeOverlay = null;
    super.dispose();
  }

  void _dismissPopover() {
    _activeOverlay?.remove();
    _activeOverlay = null;
    if (mounted && _activeTokenIndex != null) {
      setState(() => _activeTokenIndex = null);
    }
  }

  void _showPopoverForWord(
    BuildContext tokenContext,
    int index,
    String word,
    List<String> hints,
  ) {
    if (!widget.enabled || hints.isEmpty) return;
    AudioFeedbackManager.instance.playSoftTap();

    // Tapping the already-open word dismisses it smoothly
    if (_activeTokenIndex == index && _activeOverlay != null) {
      _dismissPopover();
      return;
    }

    _activeOverlay?.remove();
    _activeOverlay = null;

    final box = tokenContext.findRenderObject() as RenderBox?;
    final overlayBox = Overlay.of(tokenContext).context.findRenderObject() as RenderBox?;
    if (box == null || overlayBox == null) return;

    final topLeft = box.localToGlobal(Offset.zero, ancestor: overlayBox);
    final wordRect = topLeft & box.size;
    final screenSize = overlayBox.size;

    setState(() => _activeTokenIndex = index);

    late OverlayEntry entry;
    entry = OverlayEntry(
      builder: (ctx) => _WordGlossOverlay(
        anchorRect: wordRect,
        screenSize: screenSize,
        word: word,
        hints: hints,
        onDismiss: () {
          if (_activeOverlay == entry) {
            _dismissPopover();
          }
        },
      ),
    );
    _activeOverlay = entry;
    Overlay.of(tokenContext).insert(entry);
  }

  @override
  Widget build(BuildContext context) {
    final pieces = WordHintResolver.tokenize(
      widget.text,
      courseId: widget.courseId,
      localOverrides: widget.localOverrides,
    );
    final spoken = widget.transcript == null ? const <int>{} :
        AnswerGrader.spokenPieces(pieces.map((e) => e.display).toList(), widget.transcript!, courseId: widget.courseId);
    final duration = MediaQuery.disableAnimationsOf(context) ? Duration.zero : const Duration(milliseconds: 170);
    final baseStyle = widget.textStyle ?? context.tt.titleLarge ?? const TextStyle(fontSize: 18);
    final isRtl = widget.courseId == 'ar';
    final dotColor = widget.underlineColor ??
        (context.isDark ? const Color(0xFF71717A) : const Color(0xFF94A3B8));
    final activeColor = context.cs.primary;

    final wrapAlign = widget.textAlign == TextAlign.center
        ? WrapAlignment.center
        : WrapAlignment.start;

    return Directionality(
      textDirection: isRtl ? TextDirection.rtl : TextDirection.ltr,
      child: Wrap(
        alignment: wrapAlign,
        crossAxisAlignment: WrapCrossAlignment.center,
        runSpacing: 4,
        children: [
          for (var i = 0; i < pieces.length; i++)
            if (widget.transcript == null)
              _buildPiece(context, i, pieces[i], baseStyle, dotColor, activeColor)
            else
              AnimatedScale(
                scale: spoken.contains(i) ? 1.05 : 1,
                curve: Curves.easeOutCubic,
                duration: duration,
                child: AnimatedContainer(
                  duration: duration,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(7),
                    color: spoken.contains(i) ? context.cs.primaryContainer : Colors.transparent,
                  ),
                  child: _buildPiece(context, i, pieces[i],
                      spoken.contains(i) ? baseStyle.copyWith(color: context.cs.onPrimaryContainer) : baseStyle,
                      dotColor, activeColor),
                ),
              ),
        ],
      ),
    );
  }

  Widget _buildPiece(
    BuildContext context,
    int index,
    WordTokenPiece piece,
    TextStyle baseStyle,
    Color dotColor,
    Color activeColor,
  ) {
    if (!piece.hasHint) {
      return Text(piece.display, style: baseStyle);
    }

    final isSelected = _activeTokenIndex == index;
    return Builder(
      builder: (tokCtx) => GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => _showPopoverForWord(tokCtx, index, piece.display, piece.hints),
        child: Padding(
          padding: const EdgeInsets.only(bottom: 1),
          child: CustomPaint(
            painter: _DottedUnderlinePainter(
              color: isSelected ? activeColor : dotColor,
              thickness: isSelected ? 2.2 : 1.7,
            ),
            child: Padding(
              padding: const EdgeInsets.only(bottom: 3),
              child: Text(
                piece.display,
                style: baseStyle.copyWith(
                  color: isSelected ? activeColor : baseStyle.color,
                  fontWeight: isSelected ? FontWeight.w800 : baseStyle.fontWeight,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _DottedUnderlinePainter extends CustomPainter {
  final Color color;
  final double thickness;

  const _DottedUnderlinePainter({
    required this.color,
    required this.thickness,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = thickness
      ..strokeCap = StrokeCap.round;

    const dashWidth = 3.2;
    const gap = 3.0;
    final y = size.height - 1.0;
    double x = 0.0;
    while (x < size.width) {
      final next = (x + dashWidth).clamp(0.0, size.width);
      canvas.drawLine(Offset(x, y), Offset(next, y), paint);
      x += dashWidth + gap;
    }
  }

  @override
  bool shouldRepaint(covariant _DottedUnderlinePainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.thickness != thickness;
}

class _WordGlossOverlay extends StatelessWidget {
  final Rect anchorRect;
  final Size screenSize;
  final String word;
  final List<String> hints;
  final VoidCallback onDismiss;

  const _WordGlossOverlay({
    required this.anchorRect,
    required this.screenSize,
    required this.word,
    required this.hints,
    required this.onDismiss,
  });

  @override
  Widget build(BuildContext context) {
    const cardMaxWidth = 210.0;
    final showBelow = anchorRect.top < 150 || (anchorRect.bottom + 140 < screenSize.height);
    final rawLeft = anchorRect.center.dx - (cardMaxWidth / 2);
    final left = rawLeft.clamp(12.0, (screenSize.width - cardMaxWidth - 12.0).clamp(12.0, 9999.0));
    final top = showBelow
        ? anchorRect.bottom + 8
        : (anchorRect.top - (46 + hints.length * 26)).clamp(16.0, screenSize.height - 80);

    return Stack(
      children: [
        Positioned.fill(
          child: GestureDetector(
            behavior: HitTestBehavior.translucent,
            onTap: onDismiss,
            child: const SizedBox.expand(),
          ),
        ),
        Positioned(
          left: left,
          top: top,
          width: cardMaxWidth,
          child: Material(
            color: Colors.transparent,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: context.isDark ? const Color(0xFF1F2937) : Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: context.polandColors.border, width: 1.6),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: context.isDark ? 0.45 : 0.14),
                    blurRadius: 14,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: Directionality(
                textDirection: TextDirection.rtl,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (var i = 0; i < hints.length; i++) ...[
                      if (i > 0)
                        Divider(
                          height: 10,
                          thickness: 1,
                          color: context.polandColors.border.withValues(alpha: 0.7),
                        ),
                      Text(
                        hints[i],
                        textAlign: TextAlign.center,
                        style: context.tt.titleSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                          color: context.cs.onSurface,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
