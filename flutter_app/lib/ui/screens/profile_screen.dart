import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../data/models/models.dart';
import '../../system/audio_cache_models.dart';
import '../../system/audio_feedback_manager.dart';
import '../../system/avatar_picker.dart';
import '../../viewmodel/poland_controller.dart';
import '../components/language_review_hub.dart';
import '../components/league_trophy_badge.dart';
import '../components/poland_loading_views.dart';
import '../components/profile_avatar.dart';
import '../components/tactile_components.dart';
import '../theme/poland_colors.dart';
import 'auth_screen.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final ctrl = context.watch<PolandController>();
    final profile = ctrl.profile;
    final settings = ctrl.settings;
    final goldenCount = ctrl.lessonProgress.values.where((l) => l.isGolden).length;
    final completedCount = ctrl.lessonProgress.values.where((l) => l.completions >= 1).length;
    final (methodLabel, identifierText) = settings.connectedAccountDisplay;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
      children: [
        // Profile Header Card (Custom / 40 Preset Profile Photo — replaces Panda Pose Picker)
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: context.cs.surface,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: context.polandColors.border, width: 2),
          ),
          child: Column(
            children: [
              PolandProfileAvatar(
                avatarUrl: settings.accountAvatarUrl,
                displayName: profile.displayName,
                apiBaseUrl: settings.apiBaseUrl,
                size: 112,
                borderColor: context.polandColors.border,
                showEditBadge: true,
                onTap: () => showProfileAvatarManagerSheet(context),
              ),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(profile.displayName, style: context.tt.headlineSmall),
                  IconButton(
                    onPressed: () => _showEditNameDialog(context, ctrl),
                    icon: const Icon(Icons.edit_rounded, size: 20),
                    tooltip: 'ویرایش نام',
                  ),
                ],
              ),
              Text(
                'کد دوستی: ${profile.friendCode}  •  دوره فعال: ${ctrl.activeCourse.flagEmoji} ${ctrl.activeCourse.nameFa}',
                style: context.tt.bodySmall,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 14),
              OutlinedButton.icon(
                onPressed: () => showProfileAvatarManagerSheet(context),
                icon: Icon(
                  settings.accountAvatarUrl.trim().isEmpty
                      ? Icons.add_a_photo_rounded
                      : Icons.photo_camera_rounded,
                  size: 18,
                ),
                label: Text(
                  settings.accountAvatarUrl.trim().isEmpty
                      ? 'انتخاب یا آپلود عکس پروفایل'
                      : 'مدیریت عکس پروفایل',
                ),
                style: OutlinedButton.styleFrom(
                  foregroundColor: context.cs.onSurface,
                  side: BorderSide(color: context.polandColors.border, width: 1.5),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 16),
        // 2x2 Stats Grid
        Row(
          children: [
            Expanded(
              child: _StatCard(
                icon: Icons.local_fire_department_rounded,
                color: PolandColors.streakFlame,
                value: '${profile.streakDays} روز',
                label: 'استریک فعلی',
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _StatCard(
                icon: Icons.bolt_rounded,
                color: PolandColors.duoGold,
                value: '${profile.totalXp}',
                label: 'کل امتیاز XP',
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: _StatCard(
                icon: Icons.workspace_premium_rounded,
                color: context.isDark
                    ? const Color(0xFFFCD34D)
                    : const Color(0xFFD97706),
                value: '$goldenCount طلایی',
                label: '$completedCount درس تکمیل‌شده',
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: context.cs.surface,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: context.polandColors.border, width: 1.5),
                ),
                child: Row(
                  children: [
                    LeagueTrophyBadge(tier: ctrl.currentLeagueTier, size: 38, isCurrent: true),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            ctrl.currentLeagueTier.titleFa,
                            style: context.tt.titleSmall,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          Text('لیگ فعلی', style: context.tt.labelSmall),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),

        // Per-Language Review Center Entry Card
        const SizedBox(height: 20),
        Text('مرور', style: context.tt.titleLarge),
        const SizedBox(height: 10),
        Builder(
          builder: (context) {
            final reviewSummaries = ctrl.languageReviewSummaries;
            final totalDue = reviewSummaries.fold<int>(0, (s, r) => s + r.dueWordsToday);
            final totalReviewWords =
                reviewSummaries.fold<int>(0, (s, r) => s + r.totalLearnedWords);
            final languagesCount = reviewSummaries.length;
            final subtitle = totalDue > 0
                ? '${toPersianDigits(totalDue)} واژه آماده مرور امروز در ${toPersianDigits(languagesCount)} زبان'
                : (totalReviewWords > 0
                    ? '${toPersianDigits(totalReviewWords)} واژه در مرور · ${toPersianDigits(languagesCount)} زبان'
                    : 'مشاهده مرور و واژگان هر زبان به‌صورت جداگانه');

            return Material(
              key: const ValueKey('profile_review_entry_card'),
              color: context.cs.surface,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
                side: BorderSide(
                  color: totalDue > 0
                      ? context.cs.primary
                      : context.polandColors.border,
                  width: totalDue > 0 ? 1.8 : 1.2,
                ),
              ),
              child: InkWell(
                borderRadius: BorderRadius.circular(20),
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const ReviewLanguagesScreen(),
                    ),
                  );
                },
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      Container(
                        width: 46,
                        height: 46,
                        decoration: BoxDecoration(
                          color: context.cs.surfaceContainerHighest,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: context.polandColors.border),
                        ),
                        child: Icon(
                          Icons.schedule_rounded,
                          color: context.cs.onSurface,
                          size: 24,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'مرور زبان‌ها',
                              style: context.tt.titleMedium?.copyWith(
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              subtitle,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: context.tt.bodySmall?.copyWith(
                                color: totalDue > 0
                                    ? context.cs.onSurface
                                    : context.cs.onSurfaceVariant,
                                fontWeight: totalDue > 0 ? FontWeight.w700 : FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      if (totalDue > 0)
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                          decoration: BoxDecoration(
                            color: context.cs.primary,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            '${toPersianDigits(totalDue)} امروز',
                            style: context.tt.labelSmall?.copyWith(
                              color: context.cs.onPrimary,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      const SizedBox(width: 4),
                      Icon(
                        Icons.chevron_left_rounded,
                        color: context.cs.onSurfaceVariant,
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),

        // Appearance & Sound Settings
        const SizedBox(height: 20),
        Text('تنظیمات ظاهر و صدا ⚙️', style: context.tt.titleLarge),
        const SizedBox(height: 10),
        Material(
          color: context.cs.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: BorderSide(color: context.polandColors.border, width: 1.5),
          ),
          clipBehavior: Clip.antiAlias,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SegmentedButton<ThemeModeSetting>(
                  showSelectedIcon: false,
                  segments: const [
                    ButtonSegment(value: ThemeModeSetting.system, label: Text('سیستم', maxLines: 1)),
                    ButtonSegment(value: ThemeModeSetting.light, label: Text('روشن', maxLines: 1)),
                    ButtonSegment(value: ThemeModeSetting.dark, label: Text('تاریک', maxLines: 1)),
                  ],
                  selected: {settings.themeMode},
                  onSelectionChanged: (s) => ctrl.setThemeMode(s.first),
                ),
                const SizedBox(height: 8),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('صدای دکمه‌ها و افکت‌ها'),
                  value: settings.soundEffectsEnabled,
                  onChanged: ctrl.setSoundEffects,
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('پخش خودکار تلفظ در شروع هر سوال'),
                  value: settings.autoSpeechEnabled,
                  onChanged: ctrl.setAutoSpeech,
                ),
              ],
            ),
          ),
        ),

        // Smart Rolling Audio Cache (50 MB LRU Auto-Eviction)
        const SizedBox(height: 20),
        Text('حافظه صوتی هوشمند', style: context.tt.titleLarge),
        const SizedBox(height: 10),
        ValueListenableBuilder<TotalAudioCacheStat>(
          valueListenable: AudioFeedbackManager.instance.globalCacheStatNotifier,
          builder: (_, cacheStat, __) {
            return Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: context.cs.surface,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: context.polandColors.border, width: 1.5),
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
                          color: context.cs.surfaceContainerHighest,
                          borderRadius: BorderRadius.circular(13),
                          border: Border.all(color: context.polandColors.border),
                        ),
                        child: Icon(
                          Icons.graphic_eq_rounded,
                          color: context.cs.onSurface,
                          size: 23,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'فضای مصرف‌شده: ${toPersianDigits(cacheStat.formattedSizeFa)} از ${toPersianDigits(cacheStat.formattedCapFa)}',
                              style: context.tt.titleSmall?.copyWith(
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${toPersianDigits(cacheStat.totalClips)} فایل صوتی در حافظه · پیش‌بارگذاری خودکار درس فعلی و ۲ درس بعدی',
                              style: context.tt.bodySmall?.copyWith(
                                color: context.cs.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  LtrLinearProgressBar(
                    value: cacheStat.usedRatio,
                    height: 9,
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    onPressed: cacheStat.totalClips > 0 ? ctrl.clearAudioCache : null,
                    icon: const Icon(Icons.cleaning_services_rounded, size: 18),
                    label: const Text('خالی کردن حافظه صداها'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: PolandColors.heartRuby,
                      side: BorderSide(
                        color: cacheStat.totalClips > 0
                            ? PolandColors.heartRuby
                            : context.polandColors.border,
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
          },
        ),

        // Connected Account & Logout ONLY (clean, minimal, exact method + email/phone)
        const SizedBox(height: 20),
        Text('حساب متصل', style: context.tt.titleLarge),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: context.cs.surface,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: context.polandColors.border, width: 1.5),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Container(
                    width: 46,
                    height: 46,
                    decoration: BoxDecoration(
                      color: settings.isSignedIn
                          ? context.polandColors.successContainer
                          : context.cs.surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Center(
                      child: _buildProviderIcon(
                        context,
                        settings.authProvider,
                        settings.isSignedIn,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          methodLabel,
                          style: context.tt.titleSmall?.copyWith(
                            color: settings.isSignedIn
                                ? context.polandColors.onlineInk
                                : context.cs.onSurfaceVariant,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        if (identifierText.isNotEmpty) ...[
                          const SizedBox(height: 3),
                          Directionality(
                            textDirection: TextDirection.ltr,
                            child: Text(
                              identifierText,
                              style: context.tt.bodyMedium?.copyWith(
                                fontWeight: FontWeight.w700,
                                color: context.cs.onSurface,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              if (settings.isSignedIn)
                OutlinedButton.icon(
                  onPressed: ctrl.signOut,
                  icon: const Icon(Icons.logout_rounded, size: 18),
                  label: const Text('خروج از حساب'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: context.polandColors.busyInk,
                    side: BorderSide(
                      color: context.polandColors.busyInk.withValues(alpha: 0.6),
                      width: 1.4,
                    ),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                )
              else
                TactileButton(
                  text: 'ورود / اتصال حساب با شماره موبایل',
                  backgroundColor: context.cs.primary,
                  shadowColor: context.isDark
                      ? const Color(0xFFD4D4D8)
                      : const Color(0xFF09090B),
                  textColor: context.cs.onPrimary,
                  onPressed: () {
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const AuthScreen(asModal: true),
                      ),
                    );
                  },
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildProviderIcon(BuildContext context, String provider, bool isSignedIn) {
    if (!isSignedIn) {
      return Icon(Icons.person_outline_rounded, color: context.cs.onSurfaceVariant, size: 24);
    }
    switch (provider.trim().toLowerCase()) {
      case 'google':
        return Icon(Icons.verified_user_rounded, color: context.polandColors.onlineInk, size: 24);
      case 'phone':
        return Icon(Icons.phone_android_rounded, color: context.polandColors.onlineInk, size: 24);
      case 'password':
      default:
        return Icon(Icons.email_outlined, color: context.polandColors.onlineInk, size: 24);
    }
  }

  void _showEditNameDialog(BuildContext context, PolandController ctrl) {
    final nameCtrl = TextEditingController(text: ctrl.profile.displayName);
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('تغییر نام'),
        content: TextField(
          controller: nameCtrl,
          decoration: const InputDecoration(border: OutlineInputBorder(), labelText: 'نام شما'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(), child: const Text('انصراف')),
          FilledButton(
            onPressed: () {
              final v = nameCtrl.text.trim();
              Navigator.of(ctx).pop();
              if (v.isNotEmpty) ctrl.updateDisplayName(v);
            },
            child: const Text('ذخیره'),
          ),
        ],
      ),
    );
  }
}

/// Opens the Profile Photo Manager Sheet supporting custom photo uploads, 40 built-in presets,
/// and strict remove-before-replace semantics.
Future<void> showProfileAvatarManagerSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Theme.of(context).colorScheme.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
    ),
    builder: (_) => const ProfileAvatarManagerSheet(),
  );
}

class ProfileAvatarManagerSheet extends StatefulWidget {
  const ProfileAvatarManagerSheet({super.key});

  @override
  State<ProfileAvatarManagerSheet> createState() => _ProfileAvatarManagerSheetState();
}

class _ProfileAvatarManagerSheetState extends State<ProfileAvatarManagerSheet> {
  String? _localError;

  Future<void> _handleCustomUpload(PolandController ctrl) async {
    setState(() => _localError = null);
    try {
      final picked = await AvatarPicker.pickProfilePhoto();
      if (picked == null) return;
      final ok = await ctrl.uploadCustomAvatar(picked.bytes, picked.mimeType);
      if (ok && mounted) {
        Navigator.of(context).pop();
      }
    } on AvatarImageValidationException catch (e) {
      if (mounted) setState(() => _localError = e.messageFa);
    } catch (e) {
      if (mounted) setState(() => _localError = 'خطا در خواندن فایل تصویر: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final ctrl = context.watch<PolandController>();
    final avatarUrl = ctrl.settings.accountAvatarUrl.trim();
    final hasAvatar = avatarUrl.isNotEmpty;
    final isPreset = ProfileAvatarCatalog.isPresetAvatar(avatarUrl);
    final busy = ctrl.avatarBusy;

    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.82,
      minChildSize: 0.55,
      maxChildSize: 0.94,
      builder: (context, scrollCtrl) {
        return Column(
          children: [
            const SizedBox(height: 10),
            Container(
              width: 44,
              height: 5,
              decoration: BoxDecoration(
                color: context.polandColors.border,
                borderRadius: BorderRadius.circular(3),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 12, 8),
              child: Row(
                children: [
                  Expanded(
                    child: Text('عکس پروفایل', style: context.tt.titleLarge),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                controller: scrollCtrl,
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
                children: [
                  // Current Avatar Preview Card
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: context.cs.surfaceContainerHighest.withValues(alpha: 0.55),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: context.polandColors.border, width: 1.5),
                    ),
                    child: Column(
                      children: [
                        PolandProfileAvatar(
                          avatarUrl: avatarUrl,
                          displayName: ctrl.profile.displayName,
                          apiBaseUrl: ctrl.settings.apiBaseUrl,
                          size: 92,
                          borderColor: hasAvatar ? context.cs.primary : context.polandColors.border,
                        ),
                        const SizedBox(height: 10),
                        Text(
                          hasAvatar
                              ? (isPreset ? 'تصویر پیش‌فرض فعال است' : 'عکس اختصاصی شما فعال است')
                              : 'هنوز عکس پروفایلی انتخاب نکرده‌اید',
                          style: context.tt.titleSmall?.copyWith(fontWeight: FontWeight.w800),
                        ),
                        if (hasAvatar) ...[
                          const SizedBox(height: 6),
                          Text(
                            isPreset
                                ? 'برای تغییر عکس، ابتدا این تصویر را حذف کنید (تصاویر پیش‌فرض از سرور پاک نمی‌شوند).'
                                : 'برای تغییر عکس، ابتدا عکس فعلی را حذف کنید (عکس اختصاصی شما هم از پروفایل و هم از سرور پاک می‌شود).',
                            style: context.tt.bodySmall,
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 12),
                          SizedBox(
                            width: double.infinity,
                            child: FilledButton.icon(
                              onPressed: busy ? null : () => ctrl.removeProfileAvatar(),
                              icon: busy
                                  ? const SizedBox(
                                      width: 16,
                                      height: 16,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: Colors.white,
                                      ),
                                    )
                                  : const Icon(Icons.delete_outline_rounded),
                              label: const Text('حذف عکس پروفایل'),
                              style: FilledButton.styleFrom(
                                backgroundColor: PolandColors.heartRuby,
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(vertical: 12),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),

                  if (_localError != null) ...[
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: context.polandColors.errorContainer,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: context.polandColors.busyInk.withValues(alpha: 0.55),
                        ),
                      ),
                      child: Text(
                        _localError!,
                        style: context.tt.bodySmall?.copyWith(color: context.polandColors.busyInk),
                      ),
                    ),
                  ],

                  const SizedBox(height: 16),

                  // Locked notice if user hasn't removed existing photo yet
                  if (hasAvatar)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                      margin: const EdgeInsets.only(bottom: 14),
                      decoration: BoxDecoration(
                        color: context.polandColors.idleTint,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: context.polandColors.idleInk.withValues(alpha: 0.45),
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.lock_outline_rounded,
                            color: context.polandColors.idleInk,
                            size: 20,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'برای انتخاب عکس جدید، ابتدا روی «حذف عکس پروفایل» بزنید.',
                              style: context.tt.bodySmall?.copyWith(fontWeight: FontWeight.w700),
                            ),
                          ),
                        ],
                      ),
                    ),

                  // Custom Photo Upload Button (active ONLY when no photo is set)
                  TactileButton(
                    text: 'آپلود عکس از دستگاه (JPG / PNG / WebP)',
                    loading: busy,
                    backgroundColor: context.cs.primary,
                    shadowColor: context.isDark
                        ? const Color(0xFFD4D4D8)
                        : const Color(0xFF09090B),
                    textColor: context.cs.onPrimary,
                    onPressed: (hasAvatar || busy) ? null : () => _handleCustomUpload(ctrl),
                  ),

                  const SizedBox(height: 20),
                  Row(
                    children: [
                      Text(
                        '۴۰ تصویر پیش‌فرض پروفایل',
                        style: context.tt.titleMedium?.copyWith(fontWeight: FontWeight.w800),
                      ),
                      const Spacer(),
                      Text(
                        '۴۰ طرح',
                        style: context.tt.labelSmall,
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),

                  // 40 Default Preset Avatars Grid
                  Opacity(
                    opacity: hasAvatar ? 0.45 : 1.0,
                    child: IgnorePointer(
                      ignoring: hasAvatar || busy,
                      child: GridView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: ProfileAvatarCatalog.presets.length,
                        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 4,
                          mainAxisSpacing: 12,
                          crossAxisSpacing: 12,
                          childAspectRatio: 0.92,
                        ),
                        itemBuilder: (context, idx) {
                          final preset = ProfileAvatarCatalog.presets[idx];
                          final selected = avatarUrl == preset.id;
                          return GestureDetector(
                            onTap: () async {
                              final ok = await ctrl.setPresetAvatar(preset.id);
                              if (ok && context.mounted) {
                                Navigator.of(context).pop();
                              }
                            },
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Expanded(
                                  child: Center(
                                    child: PolandProfileAvatar(
                                      avatarUrl: preset.id,
                                      size: 64,
                                      borderColor: selected
                                          ? context.cs.primary
                                          : context.polandColors.border,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  preset.labelFa,
                                  style: context.tt.labelSmall?.copyWith(
                                    fontSize: 10.5,
                                    fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

class _StatCard extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String value;
  final String label;

  const _StatCard({
    required this.icon,
    required this.color,
    required this.value,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: context.cs.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: context.polandColors.border, width: 1.5),
      ),
      child: Row(
        children: [
          Icon(icon, color: color, size: 30),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(value, style: context.tt.titleMedium),
                Text(label, style: context.tt.labelSmall),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
