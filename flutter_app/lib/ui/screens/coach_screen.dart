import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../data/curriculum/curriculum_progression.dart';
import '../../data/curriculum/curriculum_repository.dart';
import '../../data/curriculum/dynamic_vocab_path_builder.dart';
import '../../data/models/coach_models.dart';
import '../../data/models/models.dart';
import '../../system/audio_feedback_manager.dart';
import '../../viewmodel/coach_controller.dart';
import '../../viewmodel/poland_controller.dart';
import '../components/animated_poland_panda.dart';
import '../components/coach_formatted_text.dart';
import '../components/halftone_dot_ripple.dart';
import '../components/poland_loading_views.dart';
import '../components/tactile_components.dart';
import '../theme/poland_colors.dart';

class CoachScreen extends StatefulWidget {
  const CoachScreen({super.key});

  @override
  State<CoachScreen> createState() => _CoachScreenState();
}

class _CoachScreenState extends State<CoachScreen> {
  final _chatScaffoldKey = GlobalKey<ScaffoldState>();
  bool _preparing = false;
  final _inputCtrl = TextEditingController();
  final _scrollCtrl = ScrollController();

  @override
  void dispose() {
    _inputCtrl.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollCtrl.hasClients) {
        _scrollCtrl.animateTo(
          _scrollCtrl.position.maxScrollExtent,
          duration: const Duration(milliseconds: 240),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final mainCtrl = context.watch<PolandController>();
    final coachCtrl = context.watch<CoachController>();
    final course = mainCtrl.activeCourse;

    // Guarantee per-account isolation & hydration whenever user enters Coach tab or switches account
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      coachCtrl.syncAccount(
        accountKey: mainCtrl.activeAccountKey,
        appSettings: mainCtrl.settings,
      );
    });

    final activeConv = coachCtrl.activeConversation;
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 200),
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeInCubic,
      child: activeConv == null
          ? KeyedSubtree(
              key: const ValueKey('coach_list_view'),
              child: _buildConversationListView(context, mainCtrl, coachCtrl, course),
            )
          : KeyedSubtree(
              key: ValueKey('coach_active_chat_${activeConv.id}'),
              child: _buildActiveChatView(context, mainCtrl, coachCtrl, course),
            ),
    );
  }

  // =========================================================================
  // VIEW 1: SAVED CONVERSATIONS LIST & EMPTY STATE
  // =========================================================================
  Widget _buildConversationListView(
    BuildContext context,
    PolandController mainCtrl,
    CoachController coachCtrl,
    LanguageCourse course,
  ) {
    final quota = coachCtrl.quotaStatus;

    return Column(
      children: [
        // Top Header Bar
        Container(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
          decoration: BoxDecoration(
            color: context.cs.surface,
            border: Border(bottom: BorderSide(color: context.polandColors.border, width: 1.5)),
          ),
          child: Column(
            children: [
              Row(
                children: [
                  AnimatedPolandPanda(
                    mood: coachCtrl.isSending ? PandaMood.thinking : PandaMood.coolSunglasses,
                    size: 52,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('مربی هوشمند اُرا', style: context.tt.titleLarge),
                        Text(
                          '${quota.tierLabelFa} • ${quota.usageLabel}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: context.tt.bodySmall?.copyWith(
                            color: quota.isDailyLimitReached
                                ? context.polandColors.busyInk
                                : context.polandColors.onMuted,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 6),
                  FilledButton.icon(
                    onPressed: () => coachCtrl.createConversation(course: course),
                    style: FilledButton.styleFrom(
                      backgroundColor: context.cs.primary,
                      foregroundColor: context.cs.onPrimary,
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    ),
                    icon: const Icon(Icons.add_comment_rounded, size: 18),
                    label: const Text('جدید'),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: HalftoneDotRippleOverlay(
                      triggerKey: '${course.id}_${coachCtrl.conversations.length}',
                      origin: Alignment.centerRight,
                      borderRadius: BorderRadius.circular(12),
                      dotSpacing: 6.5,
                      palette: HalftoneWavePalette.violetDeploy,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                        decoration: BoxDecoration(
                          color: context.cs.surfaceContainerHighest,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: context.polandColors.border),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              Icons.auto_awesome_rounded,
                              size: 16,
                              color: context.cs.primary,
                            ),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                'معلم هوشمند زبان ${course.nameFa} • آماده گفتگو',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: context.tt.labelMedium?.copyWith(
                                  fontWeight: FontWeight.w700,
                                  color: context.cs.onSurface,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  OutlinedButton.icon(
                    onPressed: coachCtrl.isGeneratingPractice
                        ? null
                        : () => _showCustomPracticeDialog(context, mainCtrl, coachCtrl),
                    icon: coachCtrl.isGeneratingPractice
                        ? const SizedBox(
                            width: 15,
                            height: 15,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.quiz_rounded, size: 17),
                    label: const Text('ساخت تمرین'),
                  ),
                ],
              ),
            ],
          ),
        ),

        // Conversation List or Empty State
        Expanded(
          child: coachCtrl.isLoadingList && coachCtrl.conversations.isEmpty
              ? const PolandSectionLoadingView(
                  compact: true,
                  titleFa: 'در حال بارگذاری گفتگوها...',
                  subtitleFa: 'در حال دریافت تاریخچه گفتگوهای مربی هوشمند',
                )
              : coachCtrl.conversations.isEmpty
                  ? _buildEmptyConversationsState(context, coachCtrl, course)
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(16, 14, 16, 96),
                      itemCount: coachCtrl.conversations.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 10),
                      itemBuilder: (context, idx) {
                        final conv = coachCtrl.conversations[idx];
                        final convCourse = CurriculumRepository.getCourse(conv.courseId);
                        final convUnified = conv.cefrLevel.trim().isNotEmpty
                            ? mainCtrl.unifiedPathFor(
                                convCourse.id,
                                CourseLevel.fromName(conv.cefrLevel),
                              )
                            : null;
                        final contextBadge = CoachCurriculumContextBuilder.summarizeBadge(
                          course: convCourse,
                          conversation: conv,
                          unifiedPath: convUnified,
                        );

                        return Material(
                          color: context.cs.surface,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(18),
                            side: BorderSide(color: context.polandColors.border, width: 1.5),
                          ),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(18),
                            onTap: () => coachCtrl.openConversation(conv.id),
                            child: Padding(
                              padding: const EdgeInsets.all(14),
                              child: Row(
                                children: [
                                  Container(
                                    width: 44,
                                    height: 44,
                                    decoration: BoxDecoration(
                                      color: context.cs.surfaceContainerHighest,
                                      borderRadius: BorderRadius.circular(14),
                                      border: Border.all(
                                        color: context.polandColors.border,
                                        width: 1.0,
                                      ),
                                    ),
                                    alignment: Alignment.center,
                                    child: Text(
                                      convCourse.flagEmoji,
                                      style: const TextStyle(fontSize: 22),
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          conv.title,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: context.tt.titleMedium?.copyWith(
                                            fontWeight: FontWeight.w800,
                                          ),
                                        ),
                                        if (contextBadge.isNotEmpty) ...[
                                          const SizedBox(height: 3),
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 8,
                                              vertical: 2,
                                            ),
                                            decoration: BoxDecoration(
                                              color: context.polandColors.onlineTint,
                                              borderRadius: BorderRadius.circular(8),
                                            ),
                                            child: Text(
                                              contextBadge,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: context.tt.labelSmall?.copyWith(
                                                color: context.polandColors.onlineInk,
                                                fontWeight: FontWeight.w700,
                                              ),
                                            ),
                                          ),
                                        ],
                                        if (conv.lastMessage.trim().isNotEmpty) ...[
                                          const SizedBox(height: 4),
                                          Text(
                                            CoachRichTextParser.stripMarkdown(conv.lastMessage)
                                                .replaceAll('\n', ' '),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: context.tt.bodySmall?.copyWith(
                                              color: context.cs.onSurfaceVariant,
                                            ),
                                          ),
                                        ],
                                      ],
                                    ),
                                  ),
                                  IconButton(
                                    tooltip: 'حذف گفتگو',
                                    onPressed: () => coachCtrl.deleteConversation(conv.id),
                                    icon: Icon(
                                      Icons.delete_outline_rounded,
                                      color: context.cs.onSurfaceVariant,
                                      size: 20,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                      },
                    ),
        ),
      ],
    );
  }

  Widget _buildEmptyConversationsState(
    BuildContext context,
    CoachController coachCtrl,
    LanguageCourse course,
  ) {
    final quota = coachCtrl.quotaStatus;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 24, 24, 96),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const AnimatedPolandPanda(
              mood: PandaMood.peekingCurious,
              size: 132,
            ),
            const SizedBox(height: 16),
            Text(
              'هیچ گفتگویی ایجاد نشده',
              textAlign: TextAlign.center,
              style: context.tt.headlineSmall?.copyWith(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 8),
            Text(
              'اُرا آماده تمرین زبان ${course.nameFa}، توضیح گرامر و رفع اشکال با توئه. یک گفتگوی جدید بساز و از «مسیر درسی» سطح (A1 تا C2)، موضوع و یونیت مورد نظرت رو انتخاب کن.',
              textAlign: TextAlign.center,
              style: context.tt.bodyMedium?.copyWith(color: context.cs.onSurfaceVariant),
            ),
            const SizedBox(height: 22),
            SizedBox(
              width: double.infinity,
              child: TactileButton(
                text: 'شروع گفتگوی جدید (${course.nameFa})',
                backgroundColor: context.cs.primary,
                shadowColor: context.isDark
                    ? const Color(0xFFA1A1AA)
                    : const Color(0xFF09090B),
                textColor: context.cs.onPrimary,
                onPressed: () => coachCtrl.createConversation(course: course),
              ),
            ),
            const SizedBox(height: 14),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: context.cs.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: context.polandColors.border),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.bolt_rounded,
                    size: 18,
                    color: context.cs.primary,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      '${quota.tierLabelFa} • ${quota.usageLabel}',
                      style: context.tt.bodySmall?.copyWith(
                        color: context.cs.onSurfaceVariant,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // =========================================================================
  // VIEW 2: ACTIVE CONVERSATION + OPT-IN CURRICULUM CONTEXT SIDEBAR
  // =========================================================================
  Widget _buildActiveChatView(
    BuildContext context,
    PolandController mainCtrl,
    CoachController coachCtrl,
    LanguageCourse activeCourse,
  ) {
    final conv = coachCtrl.activeConversation!;
    final convCourse = CurriculumRepository.getCourse(conv.courseId);
    final isConvCourseLoaded = CurriculumRepository.isCourseLoaded(conv.courseId);
    if (!isConvCourseLoaded) {
      WidgetsBinding.instance.addPostFrameCallback((_) async {
        if (!mounted) return;
        try {
          await CurriculumRepository.ensureCourseLoaded(conv.courseId);
          if (mounted) setState(() {});
        } catch (_) {}
      });
    }
    final activeLevel = conv.cefrLevel.trim().isNotEmpty
        ? CourseLevel.fromName(conv.cefrLevel)
        : CourseLevel.basic;
    final activeUnified = mainCtrl.unifiedPathFor(convCourse.id, activeLevel);

    if (isConvCourseLoaded &&
        activeUnified == null &&
        !mainCtrl.isUnifiedPathLoading(convCourse.id, activeLevel)) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        unawaited(mainCtrl.ensureUnifiedLevelPath(activeLevel, courseId: convCourse.id));
      });
    }

    final quota = coachCtrl.quotaStatus;
    final contextBadge = CoachCurriculumContextBuilder.summarizeBadge(
      course: convCourse,
      conversation: conv,
      unifiedPath: activeUnified,
    );

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) {
          coachCtrl.closeConversation();
        }
      },
      child: Scaffold(
        key: _chatScaffoldKey,
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        endDrawer: _CurriculumContextSidebar(
          course: convCourse,
          conversation: conv,
          completionCounts: mainCtrl.completionCounts,
          onUpdate: ({
            required bool enabled,
            String? cefrLevel,
            String? unitId,
          }) {
            coachCtrl.updateCurriculumContext(
              contextEnabled: enabled,
              cefrLevel: cefrLevel,
              unitId: unitId,
              lessonId: '',
            );
          },
        ),
        body: Column(
        children: [
          // Active Chat Top Bar
          HalftoneDotRippleOverlay(
            triggerKey: '${conv.id}_${conv.contextEnabled}_${conv.cefrLevel}_${conv.unitId}',
            origin: Alignment.topLeft,
            borderRadius: BorderRadius.zero,
            palette: HalftoneWavePalette.emeraldConfirm,
            child: Container(
              padding: const EdgeInsets.fromLTRB(10, 10, 10, 10),
              decoration: BoxDecoration(
                color: context.cs.surface,
                border: Border(bottom: BorderSide(color: context.polandColors.border, width: 1.5)),
              ),
              child: Column(
              children: [
                Row(
                  children: [
                    IconButton(
                      tooltip: 'بازگشت به لیست گفتگوها',
                      onPressed: coachCtrl.closeConversation,
                      icon: const Icon(Icons.arrow_back_rounded),
                    ),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            conv.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: context.tt.titleMedium?.copyWith(fontWeight: FontWeight.w800),
                          ),
                          Text(
                            '${quota.tierLabelFa} • ${quota.usageLabel}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: context.tt.labelSmall?.copyWith(
                              color: quota.isDailyLimitReached
                                  ? context.polandColors.busyInk
                                  : context.cs.onSurfaceVariant,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                    // Sidebar Toggle Button for Opt-In CEFR Level -> Unit -> Lesson Context
                    FilledButton.tonalIcon(
                      onPressed: () => _chatScaffoldKey.currentState?.openEndDrawer(),
                      style: FilledButton.styleFrom(
                        backgroundColor: conv.contextEnabled
                            ? context.cs.primary
                            : context.cs.surfaceContainerHighest,
                        foregroundColor: conv.contextEnabled
                            ? context.cs.onPrimary
                            : context.cs.onSurface,
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                      ),
                      icon: Icon(
                        conv.contextEnabled ? Icons.menu_book_rounded : Icons.view_sidebar_rounded,
                        size: 18,
                      ),
                      label: Text(conv.contextEnabled ? 'درس فعال' : 'مسیر درسی'),
                    ),
                  ],
                ),
                if (contextBadge.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  InkWell(
                    onTap: () => _chatScaffoldKey.currentState?.openEndDrawer(),
                    borderRadius: BorderRadius.circular(10),
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(
                        color: context.polandColors.onlineTint,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: context.polandColors.onlineInk.withValues(alpha: 0.35),
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.gps_fixed_rounded,
                            size: 15,
                            color: context.polandColors.onlineInk,
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              'تمرکز هوش مصنوعی: $contextBadge',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: context.tt.labelSmall?.copyWith(
                                color: context.polandColors.onlineInk,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          Icon(
                            Icons.edit_rounded,
                            size: 14,
                            color: context.polandColors.onlineInk,
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ],
            ),
            ),
          ),

          // Error / Quota Notice Banner
          if (coachCtrl.errorMessage != null)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              color: context.polandColors.errorContainer,
              child: Row(
                children: [
                  Icon(Icons.info_outline_rounded, color: context.polandColors.busyInk, size: 20),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      coachCtrl.errorMessage!,
                      style: context.tt.bodySmall?.copyWith(
                        color: context.polandColors.busyInk,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    onPressed: coachCtrl.clearNotices,
                    icon: const Icon(Icons.close_rounded, size: 18),
                  ),
                ],
              ),
            ),

          // Chat Feed
          Expanded(
            child: coachCtrl.isLoadingMessages && coachCtrl.activeMessages.isEmpty
                ? const PolandSectionLoadingView(
                    compact: true,
                    titleFa: 'در حال بارگذاری پیام‌های گفتگو...',
                    subtitleFa: 'چند لحظه صبر کن تا پیام‌ها آماده شوند',
                  )
                : coachCtrl.activeMessages.isEmpty
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const AnimatedPolandPanda(
                                mood: PandaMood.speaking,
                                size: 100,
                              ),
                              const SizedBox(height: 12),
                              Text(
                                'سلام! آماده‌ای مکالمه ${convCourse.nameFa} رو شروع کنیم؟',
                                textAlign: TextAlign.center,
                                style: context.tt.titleMedium?.copyWith(
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(height: 6),
                                Text(
                                  conv.contextEnabled && contextBadge.isNotEmpty
                                      ? 'مربی دقیقاً بر اساس استاندارد زبان، «$contextBadge» و درصد پیشرفت یونیت‌های تو پاسخ می‌دهد.'
                                      : 'اگر می‌خوای مربی بر اساس استاندارد زبان، موضوع و درصد پیشرفت یونیت‌هات پاسخ بده، دکمه «مسیر درسی» بالا رو باز کن.',
                                  textAlign: TextAlign.center,
                                  style: context.tt.bodySmall?.copyWith(
                                    color: context.cs.onSurfaceVariant,
                                  ),
                                ),
                            ],
                          ),
                        ),
                      )
                    : ListView.builder(
                        controller: _scrollCtrl,
                        padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
                        itemCount:
                            coachCtrl.activeMessages.length + (coachCtrl.isSending ? 1 : 0),
                        itemBuilder: (context, idx) {
                          if (idx >= coachCtrl.activeMessages.length) {
                            return Align(
                              alignment: AlignmentDirectional.centerStart,
                              child: Container(
                                margin: const EdgeInsets.only(bottom: 10),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 10,
                                ),
                                decoration: BoxDecoration(
                                  color: context.cs.surfaceContainerHighest,
                                  borderRadius: BorderRadius.circular(18),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const AnimatedPolandPanda(
                                      mood: PandaMood.thinking,
                                      size: 28,
                                    ),
                                    const SizedBox(width: 8),
                                    Text(
                                      coachCtrl.thinkingForNextMessage
                                          ? 'اُرا در حال تحلیل و نوشتن پاسخ است...'
                                          : 'اُرا در حال نوشتن است...',
                                    ),
                                  ],
                                ),
                              ),
                            );
                          }

                          final msg = coachCtrl.activeMessages[idx];
                          return _ChatMessageBubble(
                            message: msg,
                            ttsLanguageTag: convCourse.ttsLanguageTag,
                          );
                        },
                      ),
          ),

          // Bottom Composer — full-screen chat (no bottom navigation bar underneath)
          Container(
            decoration: BoxDecoration(
              color: context.cs.surface,
              border: Border(top: BorderSide(color: context.polandColors.border, width: 1.2)),
            ),
            child: SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                if (quota.isDailyLimitReached) ...[
                  Container(
                    width: double.infinity,
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                      color: context.cs.surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: context.polandColors.border),
                    ),
                    child: Text(
                      'سهمیه ${quota.dailyLimit} پیام امروز تو تکمیل شد. فردا دوباره سهمیه‌ات شارژ می‌شود!',
                      style: context.tt.labelSmall?.copyWith(
                        color: context.cs.onSurfaceVariant,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
                // Per-Message Thinking Toggle (with separate daily quota) + Daily Quota Counter Row
                Row(
                  children: [
                    if (quota.tier != 'plus')
                    HalftoneDotRippleOverlay(
                      triggerKey: coachCtrl.thinkingForNextMessage,
                      origin: Alignment.center,
                      borderRadius: BorderRadius.circular(12),
                      dotSpacing: 6.0,
                      duration: const Duration(milliseconds: 620),
                      palette: HalftoneWavePalette.violetDeploy,
                      child: InkWell(
                        borderRadius: BorderRadius.circular(12),
                        onTap: () => coachCtrl.toggleThinkingForNextMessage(),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 160),
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                          decoration: BoxDecoration(
                            color: coachCtrl.thinkingForNextMessage
                                ? context.cs.primary
                                : context.cs.surfaceContainerHighest,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: coachCtrl.thinkingForNextMessage
                                  ? context.cs.primary
                                  : context.polandColors.border,
                              width: 1.3,
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.psychology_alt_rounded,
                                size: 16,
                                color: coachCtrl.thinkingForNextMessage
                                    ? context.cs.onPrimary
                                    : quota.isThinkingLimitReached
                                        ? context.cs.onSurfaceVariant.withValues(alpha: 0.5)
                                        : context.cs.onSurfaceVariant,
                              ),
                              const SizedBox(width: 5),
                              Text(
                                quota.unlimited
                                    ? (coachCtrl.thinkingForNextMessage ? 'تحلیل عمیق روشن' : 'تحلیل عمیق')
                                    : quota.isThinkingLimitReached
                                    ? 'تحلیل عمیق‌تر (۰/${quota.thinkingDailyLimit})'
                                    : coachCtrl.thinkingForNextMessage
                                        ? 'تحلیل عمیق‌تر: روشن (${quota.thinkingRemainingToday}/${quota.thinkingDailyLimit})'
                                        : 'تحلیل عمیق‌تر (${quota.thinkingRemainingToday}/${quota.thinkingDailyLimit})',
                                style: context.tt.labelSmall?.copyWith(
                                  fontWeight: FontWeight.w800,
                                  color: coachCtrl.thinkingForNextMessage
                                      ? context.cs.onPrimary
                                      : quota.isThinkingLimitReached
                                          ? context.cs.onSurfaceVariant.withValues(alpha: 0.55)
                                          : context.cs.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        coachCtrl.cooldownSecondsLeft > 0
                            ? 'صبر (${coachCtrl.cooldownSecondsLeft} ثانیه)...'
                            : quota.unlimited ? 'نامحدود' : '${quota.remainingToday} از ${quota.dailyLimit} پیام امروز',
                        textAlign: TextAlign.end,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: context.tt.labelSmall?.copyWith(
                          color: quota.isDailyLimitReached
                              ? context.polandColors.busyInk
                              : context.cs.onSurfaceVariant,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _inputCtrl,
                        enabled: !_preparing && !coachCtrl.isSending && !quota.isDailyLimitReached,
                        minLines: 1,
                        maxLines: 3,
                        maxLength: CoachController.maxInputChars,
                        buildCounter: (
                          _, {
                          required int currentLength,
                          required bool isFocused,
                          int? maxLength,
                        }) {
                          if (currentLength < 800 || maxLength == null) return null;
                          return Text(
                            '$currentLength/$maxLength',
                            style: context.tt.labelSmall?.copyWith(
                              color: context.cs.onSurfaceVariant,
                            ),
                          );
                        },
                        decoration: InputDecoration(
                          hintText: quota.isDailyLimitReached
                              ? 'سهمیه پیام امروز به پایان رسیده است'
                              : 'پیامت را به ${convCourse.nameFa} یا فارسی بنویس...',
                          filled: true,
                          fillColor: context.cs.surfaceContainerHighest,
                          contentPadding:
                              const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(18),
                            borderSide: BorderSide.none,
                          ),
                        ),
                        onSubmitted: (_) => _send(coachCtrl, mainCtrl, convCourse),
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton.filled(
                      tooltip: coachCtrl.cooldownSecondsLeft > 0
                          ? 'لطفاً ${coachCtrl.cooldownSecondsLeft} ثانیه صبر کن'
                          : 'ارسال پیام',
                      onPressed: !_preparing && coachCtrl.canSendNow
                          ? () => _send(coachCtrl, mainCtrl, convCourse)
                          : null,
                      style: IconButton.styleFrom(
                        backgroundColor: context.cs.primary,
                        foregroundColor: context.cs.onPrimary,
                      ),
                      icon: coachCtrl.cooldownSecondsLeft > 0
                          ? Text(
                              '${coachCtrl.cooldownSecondsLeft}',
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w800,
                              ),
                            )
                          : const Icon(Icons.send_rounded),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
        ],
      ),
      ),
    );
  }

  Future<void> _send(
    CoachController coachCtrl,
    PolandController mainCtrl,
    LanguageCourse course,
  ) async {
    final text = _inputCtrl.text.trim();
    if (text.isEmpty || _preparing || !coachCtrl.canSendNow) return;
    if (text.runes.length > CoachController.maxInputChars) {
      mainCtrl.showBanner('حداکثر طول پیام ۱۰۰۰ نویسه است.');
      return;
    }
    setState(() => _preparing = true);
    try {
      final conv = coachCtrl.activeConversation;
      final account = coachCtrl.accountKey;
      UnifiedLevelPath? unifiedPath;
      if (conv != null && conv.contextEnabled && conv.cefrLevel.trim().isNotEmpty) {
        final level = CourseLevel.fromName(conv.cefrLevel);
        unifiedPath = mainCtrl.unifiedPathFor(course.id, level) ??
            await mainCtrl.ensureUnifiedLevelPath(level, courseId: course.id);
      }
      if (!mounted || account != coachCtrl.accountKey ||
          conv?.id != coachCtrl.activeConversation?.id || !coachCtrl.canSendNow) return;
      _inputCtrl.clear();
      _scrollToBottom();
      await coachCtrl.sendMessage(
        rawText: text,
        course: course,
        completionCounts: mainCtrl.completionCounts,
        mistakes: mainCtrl.mistakes,
        unifiedPath: unifiedPath,
        onMistakesDetected: (detected) async {
          await mainCtrl.recordCoachChatMistakes(
            courseId: course.id,
            detectedMistakes: detected,
          );
        },
      );
    } finally {
      if (mounted) setState(() => _preparing = false);
    }
    if (!mounted) return;
    _scrollToBottom();
  }

  void _showCustomPracticeDialog(
    BuildContext context,
    PolandController mainCtrl,
    CoachController coachCtrl,
  ) {
    final topicCtrl = TextEditingController(text: 'سفارش غذا در رستوران');
    var selectedLevel = 'A2';

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          title: const Text('ساخت تمرین اختصاصی با اُرا ✨'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextField(
                controller: topicCtrl,
                decoration: const InputDecoration(
                  labelText: 'موضوع دلخواه (مثلاً فرودگاه، خرید، مصاحبه)',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 6,
                children: ['A1', 'A2', 'B1', 'B2', 'C1', 'C2'].map((lvl) {
                  final selected = selectedLevel == lvl;
                  return ChoiceChip(
                    label: Text(lvl),
                    selected: selected,
                    selectedColor: ctx.cs.primary,
                    checkmarkColor: ctx.cs.onPrimary,
                    labelStyle: TextStyle(
                      color: selected ? ctx.cs.onPrimary : ctx.cs.onSurface,
                      fontWeight: FontWeight.w700,
                    ),
                    onSelected: (_) => setLocal(() => selectedLevel = lvl),
                  );
                }).toList(),
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.of(ctx).pop(), child: const Text('انصراف')),
            SizedBox(
              width: 140,
              child: TactileButton(
                text: 'بساز و شروع کن',
                height: 42,
                backgroundColor: ctx.cs.primary,
                shadowColor:
                    ctx.isDark ? const Color(0xFFD4D4D8) : const Color(0xFF09090B),
                textColor: ctx.cs.onPrimary,
                onPressed: () async {
                  final topic = topicCtrl.text.trim();
                  Navigator.of(ctx).pop();
                  final exercises = await coachCtrl.generatePractice(
                    course: mainCtrl.activeCourse,
                    topic: topic,
                    level: selectedLevel,
                  );
                  if (exercises.isNotEmpty) {
                    mainCtrl.startCustomPractice('تمرین اختصاصی: $topic', exercises);
                  }
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// =========================================================================
// CHAT MESSAGE BUBBLE (WITH COLLAPSIBLE THINKING PANEL & TTS)
// =========================================================================
class _ChatMessageBubble extends StatelessWidget {
  final CoachChatMessage message;
  final String ttsLanguageTag;

  const _ChatMessageBubble({
    required this.message,
    required this.ttsLanguageTag,
  });

  @override
  Widget build(BuildContext context) {
    final align = message.fromUser
        ? AlignmentDirectional.centerEnd
        : AlignmentDirectional.centerStart;
    final bg = message.fromUser
        ? context.cs.primary
        : context.cs.surfaceContainerHighest;
    final fg = message.fromUser ? context.cs.onPrimary : context.cs.onSurface;

    return Align(
      alignment: align,
      child: Container(
        constraints: const BoxConstraints(maxWidth: 440),
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(18),
          border: message.fromUser
              ? null
              : Border.all(color: context.polandColors.border, width: 1.2),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (!message.fromUser &&
                message.thinkingEnabled &&
                message.thinkingContent.trim().isNotEmpty) ...[
              Theme(
                data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
                child: Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  decoration: BoxDecoration(
                    color: context.cs.surface,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: context.polandColors.border,
                    ),
                  ),
                  child: ExpansionTile(
                    tilePadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 0),
                    childrenPadding: const EdgeInsets.fromLTRB(10, 0, 10, 10),
                    dense: true,
                    leading: Icon(
                      Icons.psychology_alt_rounded,
                      size: 18,
                      color: context.cs.onSurface,
                    ),
                    title: Text(
                      'مراحل تحلیل مربی',
                      style: context.tt.labelMedium?.copyWith(
                        color: context.cs.onSurface,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    children: [
                      Align(
                        alignment: AlignmentDirectional.centerStart,
                        child: CoachFormattedText(
                          text: message.thinkingContent,
                          baseStyle: context.tt.bodySmall,
                          textColor: context.cs.onSurfaceVariant,
                          mutedColor: context.cs.onSurfaceVariant,
                          quoteBackgroundColor: context.cs.surfaceContainerHighest,
                          quoteBorderColor: context.polandColors.border,
                          codeBackgroundColor: context.cs.surfaceContainerHighest,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
            if (message.fromUser)
              Text(
                CoachRichTextParser.isolateLtrInRtl(
                  message.content.trim(),
                  paragraphIsRtl: !CoachRichTextParser.isPureLtrLine(message.content),
                ),
                textDirection: CoachRichTextParser.isPureLtrLine(message.content)
                    ? TextDirection.ltr
                    : TextDirection.rtl,
                style: context.tt.bodyMedium?.copyWith(color: fg, height: 1.55),
              )
            else
              SelectionArea(
                child: CoachFormattedText(
                  text: message.content,
                  baseStyle: context.tt.bodyMedium,
                  textColor: fg,
                  mutedColor: context.cs.onSurfaceVariant,
                  quoteBackgroundColor: context.cs.surface,
                  quoteBorderColor: context.polandColors.border,
                  codeBackgroundColor: context.cs.surface,
                  onSpeakSnippet: (snippet) {
                    AudioFeedbackManager.instance.speak(
                      snippet,
                      languageTag: ttsLanguageTag,
                    );
                  },
                ),
              ),
            if (message.fromUser && message.thinkingEnabled) ...[
              const SizedBox(height: 4),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.psychology_alt_rounded,
                    size: 13,
                    color: fg.withValues(alpha: 0.85),
                  ),
                  const SizedBox(width: 4),
                  Text(
                    'با تحلیل عمیق‌تر',
                    style: context.tt.labelSmall?.copyWith(
                      color: fg.withValues(alpha: 0.88),
                    ),
                  ),
                ],
              ),
            ],
            if (!message.fromUser) ...[
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 4,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  InkWell(
                    onTap: () {
                      final speakLine = CoachRichTextParser.extractBestSpeechText(
                        message.content,
                      );
                      AudioFeedbackManager.instance.speak(
                        speakLine,
                        languageTag: ttsLanguageTag,
                      );
                    },
                    borderRadius: BorderRadius.circular(10),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.volume_up_rounded,
                            size: 16,
                            color: context.cs.onSurface,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            'پخش صدا',
                            style: context.tt.labelSmall?.copyWith(
                              color: context.cs.onSurface,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  CoachCopyActionButton(
                    textToCopy: CoachRichTextParser.stripMarkdown(message.content),
                    label: 'کپی پاسخ',
                    copiedLabel: 'کپی شد',
                    foregroundColor: context.cs.onSurface,
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

// =========================================================================
// OPT-IN CURRICULUM CONTEXT SIDEBAR (UNIFIED TOPICS -> UNITS + STANDARD %)
// =========================================================================
class _CurriculumContextSidebar extends StatefulWidget {
  final LanguageCourse course;
  final CoachConversation conversation;
  final Map<String, int> completionCounts;
  final void Function({
    required bool enabled,
    String? cefrLevel,
    String? unitId,
  }) onUpdate;

  const _CurriculumContextSidebar({
    required this.course,
    required this.conversation,
    required this.completionCounts,
    required this.onUpdate,
  });

  @override
  State<_CurriculumContextSidebar> createState() => _CurriculumContextSidebarState();
}

class _CurriculumContextSidebarState extends State<_CurriculumContextSidebar> {
  late bool _enabled;
  late String _cefrLevel;
  late String _unitIdRaw;
  final Set<String> _expandedTopicIds = <String>{};
  String _lastRequestedUnifiedKey = '';

  CourseSection? get _activeSection =>
      CoachCurriculumContextBuilder.findSection(widget.course, _cefrLevel);

  @override
  void initState() {
    super.initState();
    _enabled = widget.conversation.contextEnabled;
    final initialSection = CoachCurriculumContextBuilder.findSection(
      widget.course,
      widget.conversation.cefrLevel,
    );
    _cefrLevel = initialSection?.level.badge ?? 'A1';
    _unitIdRaw = widget.conversation.unitId.trim();
  }

  void _ensureUnifiedForSection(PolandController mainCtrl, CourseSection section) {
    final key = '${widget.course.id}_${section.level.badge.toLowerCase()}';
    if (_lastRequestedUnifiedKey == key &&
        mainCtrl.unifiedPathFor(widget.course.id, section.level) != null) {
      return;
    }
    _lastRequestedUnifiedKey = key;
    if (mainCtrl.unifiedPathFor(widget.course.id, section.level) == null &&
        !mainCtrl.isUnifiedPathLoading(widget.course.id, section.level)) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        unawaited(mainCtrl.ensureUnifiedLevelPath(section.level, courseId: widget.course.id));
      });
    }
  }

  void _emit(ResolvedCurriculumSelection? resolved) {
    final section = resolved?.section ?? _activeSection;
    if (section == null) return;
    widget.onUpdate(
      enabled: _enabled,
      cefrLevel: section.level.badge,
      unitId: _unitIdRaw,
    );
  }

  void _commitUnitSet(ResolvedCurriculumSelection resolved, Set<String> nextSelectedIds) {
    final encoded = CoachCurriculumContextBuilder.encodeSelection(
      allUnits: resolved.allUnits,
      selectedUnitIds: nextSelectedIds,
    );
    setState(() {
      _enabled = true;
      _unitIdRaw = encoded.unitId;
    });
    _emit(resolved);
  }

  void _selectSectionWithAllDefaults(PolandController mainCtrl, CourseSection sec) {
    setState(() {
      _enabled = true;
      _cefrLevel = sec.level.badge;
      _unitIdRaw = ''; // Select all topics & units by default
      _expandedTopicIds.clear();
    });
    _ensureUnifiedForSection(mainCtrl, sec);
    widget.onUpdate(
      enabled: _enabled,
      cefrLevel: sec.level.badge,
      unitId: '',
    );
  }

  void _toggleAllUnits(ResolvedCurriculumSelection resolved, bool selectAll) {
    final next = selectAll
        ? resolved.allUnits.map((u) => u.id).toSet()
        : <String>{};
    if (!selectAll) {
      _expandedTopicIds.clear();
    }
    _commitUnitSet(resolved, next);
  }

  void _toggleTopic(
    ResolvedCurriculumSelection resolved,
    CurriculumTopicNode topic,
    bool selectAllInTopic,
  ) {
    final next = Set<String>.from(resolved.selectedUnitIds);
    final topicUnitIds = topic.units.map((u) => u.id);
    if (selectAllInTopic) {
      next.addAll(topicUnitIds);
    } else {
      next.removeAll(topicUnitIds);
    }
    _commitUnitSet(resolved, next);
  }

  void _toggleSingleUnit(
    ResolvedCurriculumSelection resolved,
    UnitItem unit,
    bool selected,
  ) {
    final next = Set<String>.from(resolved.selectedUnitIds);
    if (selected) {
      next.add(unit.id);
    } else {
      next.remove(unit.id);
    }
    _commitUnitSet(resolved, next);
  }

  Future<void> _selectLatestUserProgress(PolandController mainCtrl) async {
    if (widget.course.sections.isEmpty) return;

    final focusedLevel = mainCtrl.focusedLevelFor(widget.course.id);
    CourseSection section;
    if (focusedLevel != null) {
      section = widget.course.sections
              .where((s) => s.level == focusedLevel)
              .firstOrNull ??
          widget.course.sections.first;
    } else {
      final secIdx = CurriculumProgression.highestUnlockedSectionIndex(
        widget.course,
        widget.completionCounts,
      );
      section = widget.course.sections[secIdx.clamp(0, widget.course.sections.length - 1)];
    }

    final unified = mainCtrl.unifiedPathFor(widget.course.id, section.level) ??
        await mainCtrl.ensureUnifiedLevelPath(section.level, courseId: widget.course.id);
    if (!mounted) return;

    final topics = CoachCurriculumContextBuilder.buildTopicNodes(
      section,
      unifiedPath: unified,
    );
    final allUnits = topics.expand((t) => t.units).toList(growable: false);

    // Prefer saved path unit anchor if present, otherwise first incomplete unit
    final anchoredId = mainCtrl.focusedUnitIdFor(widget.course.id, section.level);
    UnitItem? targetUnit;
    if (anchoredId != null) {
      targetUnit = allUnits.where((u) => u.id == anchoredId).firstOrNull;
    }
    targetUnit ??= allUnits
        .where((u) => !CoachCurriculumContextBuilder.isUnitCompleted(u, widget.completionCounts))
        .firstOrNull;
    targetUnit ??= allUnits.isNotEmpty ? allUnits.first : null;

    final targetTopic = targetUnit == null
        ? null
        : topics.where((t) => t.units.any((u) => u.id == targetUnit!.id)).firstOrNull;

    final encoded = CoachCurriculumContextBuilder.encodeSelection(
      allUnits: allUnits,
      selectedUnitIds: targetUnit != null ? {targetUnit.id} : <String>{},
    );

    setState(() {
      _enabled = true;
      _cefrLevel = section.level.badge;
      _unitIdRaw = encoded.unitId;
      _expandedTopicIds
        ..clear()
        ..addAll(targetTopic != null ? [targetTopic.id] : const []);
    });
    widget.onUpdate(
      enabled: true,
      cefrLevel: section.level.badge,
      unitId: encoded.unitId,
    );
  }

  @override
  Widget build(BuildContext context) {
    final mainCtrl = context.watch<PolandController>();
    final sections = widget.course.sections;
    final activeSection = _activeSection;
    if (activeSection != null) {
      _ensureUnifiedForSection(mainCtrl, activeSection);
    }

    final unifiedPath = activeSection == null
        ? null
        : mainCtrl.unifiedPathFor(widget.course.id, activeSection.level);
    final isLoadingPath = activeSection != null &&
        unifiedPath == null &&
        mainCtrl.isUnifiedPathLoading(widget.course.id, activeSection.level);

    final resolved = CoachCurriculumContextBuilder.resolveSelection(
      course: widget.course,
      cefrLevel: _cefrLevel,
      unitIdRaw: _unitIdRaw,
      unifiedPath: unifiedPath,
    );

    final topics = resolved?.topics ?? const <CurriculumTopicNode>[];
    final allUnits = resolved?.allUnits ?? const <UnitItem>[];
    final selectedUnitIds = resolved?.selectedUnitIds ?? const <String>{};
    final allUnitsSelected = resolved?.allUnitsSelected ?? false;
    final selectedTopicsCount = resolved?.selectedTopics.length ?? 0;

    final completedUnitsInLevel = allUnits
        .where((u) => CoachCurriculumContextBuilder.isUnitCompleted(u, widget.completionCounts))
        .length;
    final levelCompletedPct = allUnits.isEmpty
        ? 0
        : ((completedUnitsInLevel / allUnits.length) * 100).round();

    return Drawer(
      width: 348,
      child: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(14, 14, 14, 28),
          children: [
            Row(
              children: [
                Icon(Icons.menu_book_rounded, color: context.cs.onSurface, size: 24),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'مسیر درسی گفتگو',
                    style: context.tt.titleLarge?.copyWith(fontWeight: FontWeight.w800),
                  ),
                ),
                IconButton(
                  tooltip: 'بستن مسیر درسی',
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close_rounded),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              'وقتی این گزینه روشن باشد، مربی بر اساس استاندارد رسمی زبان، موضوع‌های انتخابی و درصد پیشرفت یونیت‌های تو (مثلاً موضوع ۲ یونیتی = هر یونیت ۵۰٪) گفتگو می‌کند؛ بدون ارسال واژگان اضافه.',
              style: context.tt.bodySmall?.copyWith(color: context.cs.onSurfaceVariant),
            ),
            const SizedBox(height: 12),

            // Master Opt-In Toggle
            Material(
              color: _enabled
                  ? context.cs.surfaceContainerHighest
                  : context.cs.surface,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
                side: BorderSide(
                  color: _enabled ? context.cs.primary : context.polandColors.border,
                  width: 1.5,
                ),
              ),
              clipBehavior: Clip.antiAlias,
              child: SwitchListTile(
                title: Text(
                  'تمرکز مربی روی موضوع و یونیت‌ها',
                  style: context.tt.titleSmall?.copyWith(fontWeight: FontWeight.w800),
                ),
                subtitle: Text(
                  _enabled
                      ? (selectedUnitIds.isEmpty
                          ? 'حداقل یک موضوع یا یونیت انتخاب کن'
                          : 'فعال — $selectedTopicsCount موضوع • ${selectedUnitIds.length} یونیت (${resolved?.overallSelectedPercent ?? 0}٪ سطح)')
                      : 'خاموش — گفتگوی آزاد',
                  style: context.tt.labelSmall,
                ),
                value: _enabled,
                activeColor: context.cs.onPrimary,
                activeTrackColor: context.cs.primary,
                onChanged: (v) {
                  setState(() => _enabled = v);
                  _emit(resolved);
                },
              ),
            ),

            const SizedBox(height: 10),
            OutlinedButton.icon(
              onPressed: () => _selectLatestUserProgress(mainCtrl),
              icon: const Icon(Icons.my_location_rounded, size: 17),
              label: const Text('انتخاب خودکار آخرین یونیت من'),
            ),

            const SizedBox(height: 16),
            Text(
              '۱. انتخاب سطح (CEFR A1 تا C2)',
              style: context.tt.titleSmall?.copyWith(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: sections.map((sec) {
                final selected = sec.level.badge.toUpperCase() == _cefrLevel.toUpperCase();
                final secUnified = mainCtrl.unifiedPathFor(widget.course.id, sec.level);
                final secUnits = secUnified?.allUnits ?? sec.units;
                final doneUnits = secUnits
                    .where((u) =>
                        CoachCurriculumContextBuilder.isUnitCompleted(u, widget.completionCounts))
                    .length;
                final pct = secUnits.isEmpty ? 0 : ((doneUnits / secUnits.length) * 100).round();
                return ChoiceChip(
                  selected: selected,
                  selectedColor: context.cs.primary,
                  checkmarkColor: context.cs.onPrimary,
                  labelStyle: TextStyle(
                    color: selected ? context.cs.onPrimary : context.cs.onSurface,
                    fontWeight: FontWeight.w700,
                  ),
                  label: Text('${sec.level.badge} ($pct٪)'),
                  onSelected: (_) => _selectSectionWithAllDefaults(mainCtrl, sec),
                );
              }).toList(),
            ),

            if (resolved != null) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: BoxDecoration(
                  color: context.cs.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: context.polandColors.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.verified_rounded, size: 16, color: context.cs.primary),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            'استاندارد مرجع: ${resolved.standardName}',
                            style: context.tt.labelMedium?.copyWith(
                              fontWeight: FontWeight.w800,
                              color: context.cs.onSurface,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'پیشرفت کل سطح ${resolved.section.level.badge}: $levelCompletedPct٪ ($completedUnitsInLevel از ${allUnits.length} یونیت تکمیل شده)',
                      style: context.tt.labelSmall?.copyWith(
                        color: context.cs.onSurfaceVariant,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ],

            if (activeSection != null) ...[
              const SizedBox(height: 18),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      '۲. موضوع‌ها و یونیت‌های سطح ${activeSection.level.badge}',
                      style: context.tt.titleSmall?.copyWith(fontWeight: FontWeight.w800),
                    ),
                  ),
                  if (topics.isNotEmpty)
                    Text(
                      '${topics.length} موضوع',
                      style: context.tt.labelSmall?.copyWith(
                        color: context.cs.onSurfaceVariant,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 8),

              if (isLoadingPath) ...[
                const LinearProgressIndicator(minHeight: 3),
                const SizedBox(height: 8),
              ],

              if (resolved != null && allUnits.isNotEmpty) ...[
                // Master "Select All Topics & Units" Checkbox Card
                Material(
                  color: allUnitsSelected
                      ? context.cs.surfaceContainerHighest
                      : context.cs.surface,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                    side: BorderSide(
                      color: allUnitsSelected ? context.cs.primary : context.polandColors.border,
                      width: 1.5,
                    ),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    onTap: () => _toggleAllUnits(resolved, !allUnitsSelected),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                      child: Row(
                        children: [
                          Checkbox(
                            value: allUnitsSelected,
                            activeColor: context.cs.primary,
                            checkColor: context.cs.onPrimary,
                            visualDensity: VisualDensity.compact,
                            onChanged: (v) => _toggleAllUnits(resolved, v ?? false),
                          ),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'انتخاب همه موضوع‌ها و یونیت‌ها (${allUnits.length} یونیت)',
                                  style: context.tt.labelLarge?.copyWith(
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                Text(
                                  allUnitsSelected
                                      ? 'کل سطح ${activeSection.level.badge} فعال است؛ برای تمرکز روی موضوع خاص تیک را بردار'
                                      : '$selectedTopicsCount موضوع • ${selectedUnitIds.length} از ${allUnits.length} یونیت (${resolved.overallSelectedPercent}٪)',
                                  style: context.tt.labelSmall?.copyWith(
                                    color: context.cs.onSurfaceVariant,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 10),

                // Topic Cards -> Expandable Units ONLY (Zero Lesson Lists)
                for (final topic in topics) ...[
                  Builder(builder: (context) {
                    final fullTopic = resolved.isTopicFullySelected(topic);
                    final partialTopic = resolved.isTopicPartiallySelected(topic);
                    final topicSelectedCount = topic.selectedUnitCount(selectedUnitIds);
                    final topicSelectedPct = topic.selectedPercent(selectedUnitIds);
                    final topicDoneCount = topic.completedUnitCount(widget.completionCounts);
                    final topicDonePct = topic.completedPercent(widget.completionCounts);
                    final isExpanded = _expandedTopicIds.contains(topic.id);
                    final bool? checkboxValue = fullTopic
                        ? true
                        : (partialTopic ? null : false);
                    final isHighlighted = fullTopic || partialTopic;

                    return Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Material(
                        color: isHighlighted
                            ? context.cs.surface
                            : context.cs.surfaceContainerHighest.withValues(alpha: 0.55),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                          side: BorderSide(
                            color: isHighlighted ? context.cs.primary : context.polandColors.border,
                            width: isHighlighted ? 1.6 : 1.1,
                          ),
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: Column(
                          children: [
                            // Topic Row Header
                            InkWell(
                              onTap: () {
                                setState(() {
                                  if (isExpanded) {
                                    _expandedTopicIds.remove(topic.id);
                                  } else {
                                    _expandedTopicIds.add(topic.id);
                                  }
                                });
                              },
                              child: Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                                child: Row(
                                  children: [
                                    Checkbox(
                                      tristate: true,
                                      value: checkboxValue,
                                      activeColor: context.cs.primary,
                                      checkColor: context.cs.onPrimary,
                                      visualDensity: VisualDensity.compact,
                                      onChanged: (_) => _toggleTopic(
                                        resolved,
                                        topic,
                                        !fullTopic,
                                      ),
                                    ),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            topic.titleFa,
                                            style: context.tt.labelLarge?.copyWith(
                                              fontWeight: FontWeight.w800,
                                            ),
                                          ),
                                          const SizedBox(height: 2),
                                          Text(
                                            '${topic.units.length} یونیت (هر یونیت ${topic.perUnitPercent}٪) • انتخابی: $topicSelectedPct٪ • تکمیل: $topicDonePct٪',
                                            style: context.tt.labelSmall?.copyWith(
                                              color: isHighlighted
                                                  ? context.cs.onSurface
                                                  : context.cs.onSurfaceVariant,
                                              fontWeight: isHighlighted
                                                  ? FontWeight.w700
                                                  : FontWeight.w500,
                                            ),
                                          ),
                                          if (topicDoneCount > 0 || topicSelectedCount > 0) ...[
                                            const SizedBox(height: 5),
                                            ClipRRect(
                                              borderRadius: BorderRadius.circular(99),
                                              child: LinearProgressIndicator(
                                                value: (topicSelectedPct / 100).clamp(0.0, 1.0),
                                                minHeight: 4,
                                                backgroundColor: context.polandColors.border,
                                                valueColor: AlwaysStoppedAnimation<Color>(
                                                  context.cs.primary,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ],
                                      ),
                                    ),
                                    const SizedBox(width: 4),
                                    Icon(
                                      isExpanded
                                          ? Icons.keyboard_arrow_up_rounded
                                          : Icons.keyboard_arrow_down_rounded,
                                      color: context.cs.onSurfaceVariant,
                                    ),
                                  ],
                                ),
                              ),
                            ),

                            // Units Inside This Topic (NO lessons nested underneath)
                            if (isExpanded && topic.units.isNotEmpty)
                              Container(
                                width: double.infinity,
                                decoration: BoxDecoration(
                                  color: context.cs.surfaceContainerHighest.withValues(alpha: 0.55),
                                  border: Border(
                                    top: BorderSide(
                                      color: context.polandColors.border,
                                      width: 1,
                                    ),
                                  ),
                                ),
                                padding: const EdgeInsets.fromLTRB(10, 6, 14, 10),
                                child: Container(
                                  decoration: BoxDecoration(
                                    border: BorderDirectional(
                                      start: BorderSide(
                                        color: context.cs.primary.withValues(alpha: 0.45),
                                        width: 2.5,
                                      ),
                                    ),
                                  ),
                                  padding: const EdgeInsetsDirectional.only(start: 8),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.stretch,
                                    children: [
                                      for (final unit in topic.units) ...[
                                        Builder(builder: (context) {
                                          final unitChecked = selectedUnitIds.contains(unit.id);
                                          final unitDone =
                                              CoachCurriculumContextBuilder.isUnitCompleted(
                                            unit,
                                            widget.completionCounts,
                                          );
                                          return InkWell(
                                            borderRadius: BorderRadius.circular(10),
                                            onTap: () => _toggleSingleUnit(
                                              resolved,
                                              unit,
                                              !unitChecked,
                                            ),
                                            child: Padding(
                                              padding: const EdgeInsets.symmetric(
                                                horizontal: 4,
                                                vertical: 4,
                                              ),
                                              child: Row(
                                                children: [
                                                  Checkbox(
                                                    value: unitChecked,
                                                    activeColor: context.cs.primary,
                                                    checkColor: context.cs.onPrimary,
                                                    visualDensity: VisualDensity.compact,
                                                    onChanged: (v) => _toggleSingleUnit(
                                                      resolved,
                                                      unit,
                                                      v ?? false,
                                                    ),
                                                  ),
                                                  Expanded(
                                                    child: Column(
                                                      crossAxisAlignment: CrossAxisAlignment.start,
                                                      children: [
                                                        Text(
                                                          'یونیت ${unit.number}: ${unit.titleFa}',
                                                          style: context.tt.labelMedium?.copyWith(
                                                            fontWeight: unitChecked
                                                                ? FontWeight.w700
                                                                : FontWeight.w500,
                                                          ),
                                                        ),
                                                        Text(
                                                          'سهم ${topic.perUnitPercent}٪ از موضوع • ${unitDone ? 'تکمیل‌شده ✓' : 'در حال یادگیری'}',
                                                          style: context.tt.labelSmall?.copyWith(
                                                            color: unitDone
                                                                ? context.polandColors.onlineInk
                                                                : context.cs.onSurfaceVariant,
                                                            fontWeight: unitDone
                                                                ? FontWeight.w700
                                                                : FontWeight.w500,
                                                          ),
                                                        ),
                                                      ],
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                          );
                                        }),
                                      ],
                                    ],
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    );
                  }),
                ],
              ],
            ],

            const SizedBox(height: 16),
            TactileButton(
              text: 'اعمال و بازگشت به گفتگو',
              backgroundColor: context.cs.primary,
              shadowColor:
                  context.isDark ? const Color(0xFFD4D4D8) : const Color(0xFF09090B),
              textColor: context.cs.onPrimary,
              onPressed: () {
                _emit(resolved);
                Navigator.of(context).pop();
              },
            ),
          ],
        ),
      ),
    );
  }
}

extension _CoachFirstOrNull<T> on Iterable<T> {
  T? get firstOrNull => isEmpty ? null : first;
}
