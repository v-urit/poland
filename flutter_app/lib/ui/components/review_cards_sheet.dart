import 'package:flutter/material.dart';
import '../../data/models/models.dart';
import '../../system/audio_feedback_manager.dart';
import '../theme/poland_colors.dart';
import 'pronunciation_text.dart';
import 'tactile_components.dart';

class ReviewCardEntry {
  final String target;
  final String meaningFa;
  final String tipFa;

  const ReviewCardEntry({
    required this.target,
    required this.meaningFa,
    this.tipFa = '',
  });
}

/// Interactive flashcard review modal for any unlocked unit or lesson vocabulary.
class ReviewCardsSheet extends StatefulWidget {
  final String titleFa;
  final LanguageCourse course;
  final List<ReviewCardEntry> cards;

  const ReviewCardsSheet({
    super.key,
    required this.titleFa,
    required this.course,
    required this.cards,
  });

  @override
  State<ReviewCardsSheet> createState() => _ReviewCardsSheetState();
}

class _ReviewCardsSheetState extends State<ReviewCardsSheet> {
  int _index = 0;
  bool _revealed = false;

  void _speak(String text, {bool slow = false}) {
    AudioFeedbackManager.instance.speak(
      text,
      languageTag: widget.course.ttsLanguageTag,
      slow: slow,
    );
  }

  @override
  Widget build(BuildContext context) {
    if (widget.cards.isEmpty) {
      return Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('هنوز کارتی برای مرور آماده نیست.', style: context.tt.titleMedium),
            const SizedBox(height: 16),
            TactileButton(text: 'بستن', onPressed: () => Navigator.of(context).pop()),
          ],
        ),
      );
    }

    final card = widget.cards[_index];
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 44,
              height: 5,
              decoration: BoxDecoration(
                color: context.polandColors.border,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(child: Text(widget.titleFa, style: context.tt.titleLarge)),
                Text('${_index + 1} از ${widget.cards.length}', style: context.tt.labelMedium),
                IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close_rounded),
                ),
              ],
            ),
            const SizedBox(height: 8),
            DuolingoProgressBar(
              progress: (_index + 1) / widget.cards.length,
              color: context.cs.primary,
              height: 10,
            ),
            const SizedBox(height: 18),
            GestureDetector(
              onTap: () => setState(() => _revealed = !_revealed),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 220),
                width: double.infinity,
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: _revealed
                      ? context.cs.surface
                      : context.cs.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(
                    color: _revealed ? context.cs.primary : context.polandColors.border,
                    width: 1.8,
                  ),
                ),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        IconButton.filled(
                          onPressed: () => _speak(card.target),
                          style: IconButton.styleFrom(
                            backgroundColor: context.cs.primary,
                            foregroundColor: context.cs.onPrimary,
                          ),
                          icon: const Icon(Icons.volume_up_rounded),
                        ),
                        const SizedBox(width: 10),
                        IconButton.outlined(
                          onPressed: () => _speak(card.target, slow: true),
                          style: IconButton.styleFrom(
                            foregroundColor: context.cs.onSurface,
                            side: BorderSide(color: context.polandColors.border),
                          ),
                          icon: const Icon(Icons.slow_motion_video_rounded),
                          tooltip: 'تلفظ آهسته',
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    PronunciationText(
                      text: card.target,
                      courseId: widget.course.id,
                      textStyle: context.tt.headlineMedium,
                    ),
                    const SizedBox(height: 18),
                    if (_revealed) ...[
                      const Divider(),
                      const SizedBox(height: 10),
                      Text(
                        card.meaningFa,
                        style: context.tt.titleLarge?.copyWith(
                          color: context.cs.onSurface,
                          fontWeight: FontWeight.w800,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      if (card.tipFa.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Text(
                          card.tipFa,
                          style: context.tt.bodySmall,
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ] else
                      Text(
                        'برای دیدن معنی فارسی روی کارت بزن 👆',
                        style: context.tt.bodySmall,
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 18),
            Row(
              children: [
                Expanded(
                  child: TactileButton(
                    text: 'قبلی',
                    backgroundColor: context.cs.surfaceContainerHighest,
                    shadowColor: context.polandColors.borderShadow,
                    textColor: context.cs.onSurface,
                    onPressed: _index > 0
                        ? () => setState(() {
                              _index--;
                              _revealed = false;
                            })
                        : null,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TactileButton(
                    text: _index < widget.cards.length - 1 ? 'کارت بعدی' : 'اتمام مرور ✨',
                    backgroundColor: context.cs.primary,
                    shadowColor: context.isDark
                        ? const Color(0xFFD4D4D8)
                        : const Color(0xFF09090B),
                    textColor: context.cs.onPrimary,
                    onPressed: () {
                      if (_index < widget.cards.length - 1) {
                        setState(() {
                          _index++;
                          _revealed = false;
                        });
                        _speak(widget.cards[_index].target);
                      } else {
                        Navigator.of(context).pop();
                      }
                    },
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
