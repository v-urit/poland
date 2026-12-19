import 'tappable_gloss_text.dart';
import 'package:flutter/material.dart';
import '../../data/curriculum/persian_pronunciation_engine.dart';
import '../theme/poland_colors.dart';
import '../theme/poland_theme.dart';

/// Displays foreign-language text with appropriate script direction (RTL for Arabic, LTR for others)
/// and an automatically generated Vocalized Persian (با اِعراب کامل) pronunciation pill below it.
class PronunciationText extends StatelessWidget {
  final String text;
  final String? transcript;
  final bool showHints;
  final String courseId;
  final TextStyle? textStyle;
  final bool showPronunciation;
  final TextAlign textAlign;

  const PronunciationText({
    super.key,
    required this.text,
    this.transcript,
    this.showHints = false,
    required this.courseId,
    this.textStyle,
    this.showPronunciation = true,
    this.textAlign = TextAlign.center,
  });

  bool get _isRtlTarget => courseId.toLowerCase() == 'ar';

  @override
  Widget build(BuildContext context) {
    final pron = showPronunciation ? PersianPronunciationEngine.transcribe(text, courseId) : '';
    final targetFamily = _isRtlTarget
        ? PolandTheme.persianFontFamily
        : (courseId.toLowerCase() == 'hy'
            ? PolandTheme.armenianFontFamily
            : PolandTheme.latinFontFamily);
    final effectiveStyle = (textStyle ?? context.tt.headlineSmall)?.copyWith(
      fontFamily: targetFamily,
      fontFamilyFallback: PolandTheme.fontFallback,
    );

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: textAlign == TextAlign.center
          ? CrossAxisAlignment.center
          : CrossAxisAlignment.start,
      children: [
        Directionality(
          textDirection: _isRtlTarget ? TextDirection.rtl : TextDirection.ltr,
          child: showHints
              ? TappableGlossText(text: text, courseId: courseId, transcript: transcript,
                  textStyle: effectiveStyle, textAlign: textAlign)
              : Text(
            text,
            style: effectiveStyle,
            textAlign: textAlign,
          ),
        ),
        if (pron.isNotEmpty) ...[
          const SizedBox(height: 6),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
            decoration: BoxDecoration(
              color: context.polandColors.infoContainer.withValues(alpha: 0.72),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Directionality(
              textDirection: TextDirection.rtl,
              child: Text(
                'تلفظ: $pron',
                style: context.tt.bodySmall?.copyWith(
                  color: context.cs.secondary,
                  fontWeight: FontWeight.w700,
                ),
                textAlign: textAlign,
              ),
            ),
          ),
        ],
      ],
    );
  }
}
