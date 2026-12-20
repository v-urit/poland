import 'package:flutter/material.dart';

import '../../data/curriculum/visual_concept_catalog.dart';
import '../../data/models/models.dart';
import '../theme/poland_colors.dart';
import 'animated_poland_panda.dart';
import 'pronunciation_text.dart';
import 'tactile_components.dart';
import 'tappable_gloss_text.dart';
import 'vector_object_art.dart';

class ImageSelectionPrompt extends StatelessWidget {
  final ImageSelectExercise exercise;
  final String courseId;
  final String? selected;
  final ValueChanged<String>? onSelect;
  final VoidCallback onListen;

  const ImageSelectionPrompt({
    super.key,
    required this.exercise,
    required this.courseId,
    required this.selected,
    required this.onSelect,
    required this.onListen,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(exercise.promptFa, style: context.tt.titleLarge, textAlign: TextAlign.center),
        const SizedBox(height: 14),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            IconButton.filled(
              onPressed: onListen,
              tooltip: 'شنیدن واژه',
              icon: const Icon(Icons.volume_up_rounded),
            ),
            const SizedBox(width: 12),
            Flexible(child: PronunciationText(text: exercise.targetText, courseId: courseId)),
          ],
        ),
        const SizedBox(height: 18),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 424),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final width = (constraints.maxWidth - 12) / 2;
              return Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [
                  for (final option in exercise.options)
                    _imageTile(context, option, width),
                ],
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _imageTile(BuildContext context, ImageChoiceOption option, double width) {
    final concept = VisualConceptCatalog.fromKey(option.conceptKey);
    final label = option.labelFa.isNotEmpty
        ? option.labelFa
        : concept?.defaultLabelFa ?? option.labelTarget;
    final picked = selected == option.conceptKey;
    final reveal = onSelect == null;
    final correct = reveal && option.conceptKey == exercise.correctConceptKey;
    final wrong = reveal && picked && !correct;
    final colors = context.polandColors;
    final accent = correct
        ? colors.onlineInk
        : wrong
            ? colors.busyInk
            : picked ? context.cs.primary : colors.border;
    final duration = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 170);

    return Semantics(
      key: ValueKey('image-${option.conceptKey}'),
      button: true,
      selected: picked,
      enabled: !reveal,
      label: label,
      value: correct ? 'درست' : wrong ? 'نادرست' : null,
      child: AnimatedContainer(
        duration: duration,
        curve: Curves.easeOutCubic,
        width: width,
        height: (width * 0.88).clamp(112.0, 164.0),
        decoration: BoxDecoration(
          color: correct
              ? colors.successContainer
              : wrong
                  ? colors.errorContainer
                  : picked ? context.cs.surfaceContainerHighest : context.cs.surface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: accent, width: picked || correct ? 2.5 : 1.5),
          boxShadow: [BoxShadow(color: accent, offset: Offset(0, picked ? 1 : 3))],
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            borderRadius: BorderRadius.circular(18),
            onTap: reveal ? null : () => onSelect!(option.conceptKey),
            child: Stack(
              alignment: Alignment.center,
              children: [
                AnimatedScale(
                  duration: duration,
                  curve: Curves.easeOutCubic,
                  scale: picked ? 1.08 : 1.0,
                  child: concept == null
                      ? Text(label, textAlign: TextAlign.center)
                      : VectorObjectArt(concept: concept, size: (width * 0.57).clamp(56.0, 108.0)),
                ),
                if (picked || correct)
                  PositionedDirectional(
                    top: 6,
                    end: 6,
                    child: Icon(
                      wrong ? Icons.cancel_rounded : Icons.check_circle_rounded,
                      color: accent,
                      size: 21,
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class DialoguePrompt extends StatelessWidget {
  final ChatCompleteExercise exercise;
  final String courseId;
  final String? reply;
  final VoidCallback onListen;

  const DialoguePrompt({
    super.key,
    required this.exercise,
    required this.courseId,
    required this.reply,
    required this.onListen,
  });

  @override
  Widget build(BuildContext context) {
    final duration = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 180);
    final awaitingReply = reply == null && exercise.replyPrefixTarget.isEmpty;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(children: [
          const AnimatedPolandPanda(mood: PandaMood.speaking, size: 68),
          const SizedBox(width: 12),
          Expanded(child: Text(exercise.promptFa, style: context.tt.titleLarge)),
        ]),
        const SizedBox(height: 12),
        Padding(
          padding: const EdgeInsetsDirectional.only(end: 26),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: context.cs.surfaceContainerHighest,
              borderRadius: const BorderRadiusDirectional.only(
                topStart: Radius.circular(5), topEnd: Radius.circular(22),
                bottomStart: Radius.circular(22), bottomEnd: Radius.circular(22),
              ),
            ),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Row(
                children: [
                  IconButton.filled(
                    onPressed: onListen,
                    tooltip: 'شنیدن گفت‌وگو',
                    icon: const Icon(Icons.volume_up_rounded),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        TappableGlossText(text: exercise.speakerLineTarget, courseId: courseId),
                        if (exercise.speakerLineFa.isNotEmpty) ...[
                          const SizedBox(height: 6),
                          Text(exercise.speakerLineFa, style: context.tt.bodySmall),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        Align(
          alignment: AlignmentDirectional.centerEnd,
          child: AnimatedContainer(
            duration: duration,
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
            decoration: BoxDecoration(
              color: reply == null ? context.cs.surface : context.cs.primary,
              border: Border.all(color: context.polandColors.border),
              borderRadius: const BorderRadiusDirectional.only(
                topStart: Radius.circular(22), topEnd: Radius.circular(5),
                bottomStart: Radius.circular(22), bottomEnd: Radius.circular(22),
              ),
            ),
            child: Text(
              awaitingReply
                  ? 'پاسخت را از پایین انتخاب کن'
                  : [exercise.replyPrefixTarget, reply ?? '…'].where((s) => s.isNotEmpty).join(' '),
              textDirection: awaitingReply || courseId == 'ar' ? TextDirection.rtl : TextDirection.ltr,
              style: awaitingReply
                  ? context.tt.bodySmall?.copyWith(color: context.cs.onSurfaceVariant)
                  : context.tt.titleMedium?.copyWith(
                      color: reply == null ? context.cs.onSurfaceVariant : context.cs.onPrimary,
                    ),
            ),
          ),
        ),
        const SizedBox(height: 24),
      ],
    );
  }
}

class NearMissCard extends StatelessWidget {
  final String? hint;
  final VoidCallback onRetry;

  const NearMissCard({super.key, required this.hint, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    final ink = context.isDark ? const Color(0xFFFDBA74) : const Color(0xFF9A3412);
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
      decoration: BoxDecoration(
        color: context.isDark ? const Color(0xFF341E10) : const Color(0xFFFFF7ED),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Semantics(
            liveRegion: true,
            child: Text('نزدیک بود! دوباره امتحان کن',
                style: context.tt.titleLarge?.copyWith(color: ink)),
          ),
          const SizedBox(height: 6),
          Text(hint?.replaceFirst('نزدیک بود! ', '') ?? 'یک بار دیگر پاسخ را بررسی کن.',
              style: context.tt.bodyMedium),
          const SizedBox(height: 6),
          Text('جانی از دست ندادی', style: context.tt.labelMedium?.copyWith(color: ink)),
          const SizedBox(height: 12),
          TactileButton(text: 'تلاش دوباره', onPressed: onRetry),
        ],
      ),
    );
  }
}
