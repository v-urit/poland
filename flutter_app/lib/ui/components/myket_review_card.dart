import 'package:flutter/material.dart';
import '../../system/myket_review_service.dart';
import '../theme/poland_colors.dart';
import 'animated_poland_panda.dart';
import 'tactile_components.dart';

/// Displays the one-time Mestra Myket rating & comment card after the user completes
/// their first lesson (in any language).
Future<void> showMyketReviewDialog(BuildContext context) {
  return showDialog<void>(
    context: context,
    barrierDismissible: true,
    builder: (ctx) => const Directionality(
      textDirection: TextDirection.rtl,
      child: MyketReviewCardDialog(),
    ),
  );
}

class MyketReviewCardDialog extends StatefulWidget {
  const MyketReviewCardDialog({super.key});

  @override
  State<MyketReviewCardDialog> createState() => _MyketReviewCardDialogState();
}

class _MyketReviewCardDialogState extends State<MyketReviewCardDialog> {
  bool _launching = false;

  Future<void> _onRateTap() async {
    if (_launching) return;
    setState(() => _launching = true);
    await MyketReviewService.openMyketComment();
    if (mounted) {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDark;
    final colors = context.polandColors;

    return Dialog(
      key: const Key('myket_review_dialog'),
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 22, vertical: 24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 400),
        child: Container(
          padding: const EdgeInsets.fromLTRB(22, 22, 22, 18),
          decoration: BoxDecoration(
            color: context.cs.surface,
            borderRadius: BorderRadius.circular(26),
            border: Border.all(color: colors.border, width: 1.8),
            boxShadow: [
              BoxShadow(
                color: colors.glassShadow,
                blurRadius: 28,
                offset: const Offset(0, 14),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const AnimatedPolandPanda(
                mood: PandaMood.happyJump,
                size: 96,
              ),
              const SizedBox(height: 10),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(
                  5,
                  (i) => Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 3),
                    child: Icon(
                      Icons.star_rounded,
                      color: PolandColors.duoGold,
                      size: i == 2 ? 32 : 26,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                'از یادگیری با مِسترا راضی هستی؟',
                textAlign: TextAlign.center,
                style: context.tt.titleLarge?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'ثبت نظر و امتیاز تو در مایکت خیلی بهمون انگیزه میده تا مِسترا رو هر روز بهتر و کامل‌تر کنیم.',
                textAlign: TextAlign.center,
                style: context.tt.bodyMedium?.copyWith(
                  color: context.cs.onSurfaceVariant,
                  height: 1.6,
                ),
              ),
              const SizedBox(height: 20),
              TactileButton(
                key: const Key('myket_review_submit_btn'),
                text: 'ثبت نظر و امتیاز در مایکت',
                loading: _launching,
                backgroundColor: context.cs.primary,
                shadowColor: isDark
                    ? const Color(0xFFD4D4D8)
                    : const Color(0xFF09090B),
                textColor: context.cs.onPrimary,
                onPressed: _launching ? null : _onRateTap,
              ),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: TextButton(
                  key: const Key('myket_review_dismiss_btn'),
                  onPressed: _launching ? null : () => Navigator.of(context).pop(),
                  child: Text(
                    'فعلاً نه',
                    style: context.tt.labelLarge?.copyWith(
                      color: context.cs.onSurfaceVariant,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
