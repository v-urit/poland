import 'package:flutter/material.dart';
import '../../data/curriculum/curriculum_repository.dart';
import '../../data/models/models.dart';
import '../../system/audio_cache_models.dart';
import '../../system/audio_pack_downloader.dart';
import '../theme/poland_colors.dart';
import 'halftone_dot_ripple.dart';
import 'poland_loading_views.dart';

/// Compact, non-blocking full-level offline audio download status bar rendered
/// right beneath the CEFR level selector on `LearnPathScreen`.
///
/// Supports:
/// - Live full-level multi-bundle download progress (MB, %, bundle count)
/// - Instant Pause without discarding saved bytes
/// - Seamless Resume from exact saved byte after disconnect / refresh / pause
/// - Subtle emerald completion state with halftone ripple feedback
class LevelAudioPackBanner extends StatelessWidget {
  final CourseLevel level;
  final LevelPackProgress? progress;
  final VoidCallback onStartOrResume;
  final VoidCallback onPause;

  const LevelAudioPackBanner({
    super.key,
    required this.level,
    required this.progress,
    required this.onStartOrResume,
    required this.onPause,
  });

  @override
  Widget build(BuildContext context) {
    final p = progress;
    final phase = p?.phase ?? PackDownloadPhase.idle;
    final extra = context.polandColors;
    final cs = context.cs;
    final tt = context.tt;
    final badge = level.badge;

    final isComplete = phase == PackDownloadPhase.complete;
    final isActive = p?.isActive ?? false;
    final isError = phase == PackDownloadPhase.error;
    final isPaused = phase == PackDownloadPhase.paused;

    final Color accentColor;
    final Color iconBgColor;
    final IconData iconData;
    if (isComplete) {
      accentColor = extra.onlineInk;
      iconBgColor = extra.successContainer;
      iconData = Icons.offline_pin_rounded;
    } else if (isError) {
      accentColor = PolandColors.heartRuby;
      iconBgColor = PolandColors.heartRuby.withValues(alpha: 0.12);
      iconData = Icons.wifi_off_rounded;
    } else if (isPaused) {
      accentColor = PolandColors.duoGoldShadow;
      iconBgColor = PolandColors.duoGold.withValues(alpha: 0.16);
      iconData = Icons.pause_circle_filled_rounded;
    } else if (isActive) {
      accentColor = cs.primary;
      iconBgColor = cs.surfaceContainerHighest;
      iconData = Icons.downloading_rounded;
    } else {
      accentColor = cs.onSurfaceVariant;
      iconBgColor = cs.surfaceContainerHighest;
      iconData = Icons.download_for_offline_outlined;
    }

    final String titleText;
    final String subtitleText;

    if (isComplete) {
      titleText = 'صدا و تصویر سطح $badge آماده است';
      final sizeLabel = (p != null && p.totalPackBytes > 0)
          ? '${toPersianDigits(LevelPackProgress.formatBytesFa(p.totalPackBytes))} · '
          : '';
      final clipsLabel = (p != null && p.totalClips > 0)
          ? '${toPersianDigits(p.totalClips)} فایل صوتی ذخیره شد'
          : 'همه درس‌ها و واژگان این سطح آماده است';
      subtitleText = p != null && p.imageCount > 0
          ? '${toPersianDigits(p.totalClips)} صدا و ${toPersianDigits(p.imageCount)} تصویر آفلاین'
          : '$sizeLabel$clipsLabel';
    } else if (isActive && p != null && p.imageCount > 0) {
      titleText = 'مرحلهٔ ۲ از ۲ · تصاویر سطح $badge';
      subtitleText = '${toPersianDigits(p.savedImages)} از ${toPersianDigits(p.imageCount)} تصویر آماده است';
    } else if (isActive && p != null) {
      final isUnpacking = phase == PackDownloadPhase.unpacking;
      final isResuming = phase == PackDownloadPhase.resuming && p.wasResumed;
      titleText = isUnpacking
          ? 'در حال آماده‌سازی صداهای سطح $badge...'
          : isResuming
              ? 'ادامه دانلود کامل سطح $badge'
              : 'مرحلهٔ ۱ از ۲ · صداهای سطح $badge';
      final bytesPart = p.totalPackBytes > 0
          ? '${toPersianDigits(LevelPackProgress.formatBytesFa(p.downloadedBytes))} از ${toPersianDigits(LevelPackProgress.formatBytesFa(p.totalPackBytes))}'
          : 'در حال بررسی بسته‌ها...';
      final bundlePart = p.totalBundles > 1
          ? ' · بسته ${toPersianDigits((p.completedBundles + 1).clamp(1, p.totalBundles))} از ${toPersianDigits(p.totalBundles)}'
          : '';
      subtitleText = '${toPersianDigits(p.percent)}٪ · $bytesPart$bundlePart';
    } else if ((isError || isPaused) && p != null) {
      titleText = isError
          ? 'دانلود سطح $badge قطع شد'
          : 'دانلود سطح $badge متوقف شد';
      if (p.downloadedBytes > 0 && p.totalPackBytes > 0) {
        subtitleText =
            '${toPersianDigits(LevelPackProgress.formatBytesFa(p.downloadedBytes))} از ${toPersianDigits(LevelPackProgress.formatBytesFa(p.totalPackBytes))} ذخیره شده · از همین نقطه ادامه می‌یابد';
      } else if (p.errorMessageFa != null && p.errorMessageFa!.isNotEmpty) {
        subtitleText = p.errorMessageFa!;
      } else {
        subtitleText = 'با زدن ادامه دانلود بدون از دست رفتن پیشرفت ادامه می‌یابد';
      }
    } else {
      titleText = 'بستهٔ صدا و تصویر سطح $badge';
      subtitleText = (p != null && p.totalPackBytes > 0)
          ? 'حجم صداها: ${toPersianDigits(LevelPackProgress.formatBytesFa(p.totalPackBytes))} · پخش آفلاین همه درس‌ها'
          : 'صداها و تصاویر باکیفیت را برای تمرین آفلاین بگیر';
    }

    final borderCol = isComplete
        ? extra.onlineInk.withValues(alpha: 0.35)
        : isError
            ? PolandColors.heartRuby.withValues(alpha: 0.45)
            : extra.border;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: HalftoneDotRippleOverlay(
        triggerKey: isComplete ? 'complete_${p?.packId ?? badge}' : 'idle',
        borderRadius: BorderRadius.circular(16),
        palette: HalftoneWavePalette.emeraldConfirm,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 11),
          decoration: BoxDecoration(
            color: cs.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: borderCol, width: 1.4),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: iconBgColor,
                      borderRadius: BorderRadius.circular(11),
                    ),
                    child: Icon(iconData, color: accentColor, size: 20),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          titleText,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: tt.labelLarge?.copyWith(
                            fontWeight: FontWeight.w800,
                            color: cs.onSurface,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          subtitleText,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: tt.bodySmall?.copyWith(
                            color: isError ? PolandColors.heartRuby : cs.onSurfaceVariant,
                            height: 1.35,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  if (isActive)
                    _CompactActionButton(
                      label: 'توقف',
                      icon: Icons.pause_rounded,
                      filled: false,
                      onTap: onPause,
                    )
                  else if (isError || isPaused)
                    _CompactActionButton(
                      label: 'ادامه دانلود',
                      icon: Icons.play_arrow_rounded,
                      filled: true,
                      onTap: onStartOrResume,
                    )
                  else if (!isComplete)
                    _CompactActionButton(
                      label: 'دانلود سطح',
                      icon: Icons.download_rounded,
                      filled: true,
                      onTap: onStartOrResume,
                    ),
                ],
              ),
              if (isActive || ((isError || isPaused) && (p?.downloadedBytes ?? 0) > 0)) ...[
                const SizedBox(height: 9),
                LtrLinearProgressBar(
                  value: p?.progress ?? 0.0,
                  height: 6,
                  fillColor: isError ? PolandColors.heartRuby : null,
                  secondaryFillColor: isError ? PolandColors.heartRuby : null,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _CompactActionButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool filled;
  final VoidCallback onTap;

  const _CompactActionButton({
    required this.label,
    required this.icon,
    required this.filled,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final cs = context.cs;
    final border = context.polandColors.border;

    return Material(
      color: filled ? cs.primary : cs.surfaceContainerHighest,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(11),
        side: filled ? BorderSide.none : BorderSide(color: border, width: 1.2),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(11),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                size: 16,
                color: filled ? cs.onPrimary : cs.onSurface,
              ),
              const SizedBox(width: 4),
              Text(
                label,
                style: context.tt.labelMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: filled ? cs.onPrimary : cs.onSurface,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Unlimited offline audio storage management card displayed in `ProfileScreen`.
/// Removes the old 50 MB cap and gives the learner transparent per-language control.
class OfflineAudioStorageCard extends StatelessWidget {
  final TotalAudioCacheStat cacheStat;
  final ValueChanged<String> onClearLanguage;
  final VoidCallback onClearAll;

  const OfflineAudioStorageCard({
    super.key,
    required this.cacheStat,
    required this.onClearLanguage,
    required this.onClearAll,
  });

  static String _formatLangBytesFa(int bytes) {
    if (bytes <= 0) return '۰ مگابایت';
    if (bytes < 1024 * 1024) {
      return '${(bytes / 1024).round()} کیلوبایت';
    }
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} مگابایت';
  }

  @override
  Widget build(BuildContext context) {
    final cs = context.cs;
    final tt = context.tt;
    final border = context.polandColors.border;

    final downloadedLangs = cacheStat.byLang.values
        .where((s) => s.clips > 0 || s.bytes > 0)
        .toList()
      ..sort((a, b) => b.bytes.compareTo(a.bytes));

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: cs.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: border, width: 1.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: cs.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(13),
                  border: Border.all(color: border),
                ),
                child: Icon(
                  Icons.graphic_eq_rounded,
                  color: cs.onSurface,
                  size: 23,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'حجم ذخیره‌شده: ${toPersianDigits(cacheStat.formattedSizeFa)}',
                      style: tt.titleSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      cacheStat.totalClips > 0
                          ? '${toPersianDigits(cacheStat.totalClips)} فایل آفلاین · صدا و تصویر'
                          : 'با انتخاب هر سطح (A1 تا C2)، صدا و تصویر آن ذخیره می‌شود',
                      style: tt.bodySmall?.copyWith(
                        color: cs.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (downloadedLangs.isNotEmpty) ...[
            const SizedBox(height: 12),
            Divider(height: 1, color: border),
            const SizedBox(height: 8),
            for (final stat in downloadedLangs) ...[
              _LanguageStorageRow(
                stat: stat,
                sizeLabel: toPersianDigits(_formatLangBytesFa(stat.bytes)),
                onDelete: () => onClearLanguage(stat.languageCode),
              ),
            ],
          ],
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: cacheStat.totalClips > 0 ? onClearAll : null,
            icon: const Icon(Icons.cleaning_services_rounded, size: 18),
            label: const Text('پاک کردن همهٔ صداها و تصاویر'),
            style: OutlinedButton.styleFrom(
              foregroundColor: PolandColors.heartRuby,
              side: BorderSide(
                color: cacheStat.totalClips > 0 ? PolandColors.heartRuby : border,
                width: 1.5,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
              padding: const EdgeInsets.symmetric(vertical: 12),
            ),
          ),
        ],
      ),
    );
  }
}

class _LanguageStorageRow extends StatelessWidget {
  final LanguageCacheStat stat;
  final String sizeLabel;
  final VoidCallback onDelete;

  const _LanguageStorageRow({
    required this.stat,
    required this.sizeLabel,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final summary = CurriculumRepository.courseSummaries.cast<CourseSummary?>().firstWhere(
          (s) => s?.id.toLowerCase() == stat.languageCode.toLowerCase(),
          orElse: () => null,
        );
    final flag = summary?.flagEmoji ?? '🌐';
    final nameFa = stat.languageCode == 'art' ? 'تصاویر مشترک' : (summary?.nameFa ?? stat.languageCode.toUpperCase());

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Text(flag, style: const TextStyle(fontSize: 20)),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  nameFa,
                  style: context.tt.labelLarge?.copyWith(fontWeight: FontWeight.w700),
                ),
                Text(
                  '$sizeLabel · ${toPersianDigits(stat.clips)} ${stat.languageCode == 'art' ? 'تصویر' : 'فایل صوتی'}',
                  style: context.tt.bodySmall?.copyWith(
                    color: context.cs.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'حذف صداهای این زبان',
            onPressed: onDelete,
            icon: Icon(
              Icons.delete_outline_rounded,
              size: 20,
              color: context.cs.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}
