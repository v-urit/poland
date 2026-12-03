import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../data/curriculum/curriculum_progression.dart';
import '../../data/curriculum/curriculum_repository.dart';
import '../../data/models/coach_models.dart';
import '../../data/models/models.dart';
import '../../system/audio_feedback_manager.dart';
import '../../viewmodel/coach_controller.dart';
import '../../viewmodel/poland_controller.dart';
import '../components/animated_poland_panda.dart';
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

    if (coachCtrl.activeConversation == null) {
      return _buildConversationListView(context, mainCtrl, coachCtrl, course);
    }
    return _buildActiveChatView(context, mainCtrl, coachCtrl, course);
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
    final activeProvider = coachCtrl.userSettings.activeProvider;
    final activeCfg = coachCtrl.userSettings.activeConfig;
    final activeModelLabel = activeCfg.selectedModel.isNotEmpty
        ? activeCfg.selectedModel
        : (activeProvider == AiProviderType.polandDefault ? 'مدل پیش‌فرض' : 'مدل انتخاب نشده');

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
                  const AnimatedPolandPanda(mood: PandaMood.coolSunglasses, size: 52),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('مربی هوشمند پاندا', style: context.tt.titleLarge),
                        Text(
                          '${activeProvider.shortLabel} • $activeModelLabel',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: context.tt.bodySmall?.copyWith(
                            color: PolandColors.coachViolet,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton.filledTonal(
                    tooltip: 'تنظیمات API و مدل‌ها',
                    onPressed: () => _showCoachSettingsSheet(context, coachCtrl),
                    icon: const Icon(Icons.tune_rounded),
                  ),
                  const SizedBox(width: 6),
                  FilledButton.icon(
                    onPressed: () => coachCtrl.createConversation(course: course),
                    style: FilledButton.styleFrom(
                      backgroundColor: PolandColors.coachViolet,
                      foregroundColor: Colors.white,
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
                    child: OutlinedButton.icon(
                      onPressed: () => _showCoachSettingsSheet(context, coachCtrl),
                      icon: const Icon(Icons.vpn_key_rounded, size: 17),
                      label: const Text(
                        'تنظیمات API و مدل',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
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
                        : const Icon(Icons.auto_awesome_rounded, size: 17),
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
                        final contextBadge = CoachCurriculumContextBuilder.summarizeBadge(
                          course: convCourse,
                          conversation: conv,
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
                                      color: PolandColors.coachViolet.withValues(alpha: 0.14),
                                      borderRadius: BorderRadius.circular(14),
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
                                              color: PolandColors.duoGreen.withValues(alpha: 0.14),
                                              borderRadius: BorderRadius.circular(8),
                                            ),
                                            child: Text(
                                              contextBadge,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: context.tt.labelSmall?.copyWith(
                                                color: PolandColors.duoGreen,
                                                fontWeight: FontWeight.w700,
                                              ),
                                            ),
                                          ),
                                        ],
                                        if (conv.lastMessage.trim().isNotEmpty) ...[
                                          const SizedBox(height: 4),
                                          Text(
                                            conv.lastMessage.replaceAll('\n', ' '),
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
              'همه گفتگوها و تنظیمات API اختصاصی برای حساب خودت ذخیره می‌شن. یک گفتگوی جدید بساز و از سایدبار مسیر درسی هر سطح (A1 تا C2) و درسی که می‌خوای رو انتخاب کن.',
              textAlign: TextAlign.center,
              style: context.tt.bodyMedium?.copyWith(color: context.cs.onSurfaceVariant),
            ),
            const SizedBox(height: 22),
            SizedBox(
              width: double.infinity,
              child: TactileButton(
                text: 'شروع گفتگوی جدید (${course.nameFa})',
                backgroundColor: PolandColors.coachViolet,
                shadowColor: PolandColors.coachVioletShadow,
                onPressed: () => coachCtrl.createConversation(course: course),
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: () => _showCoachSettingsSheet(context, coachCtrl),
                icon: const Icon(Icons.vpn_key_rounded, size: 18),
                label: const Text('اتصال کلید API اختصاصی و انتخاب مدل'),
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
    final activeProvider = coachCtrl.userSettings.activeProvider;
    final activeCfg = coachCtrl.userSettings.activeConfig;
    final modelName = activeCfg.selectedModel.isNotEmpty
        ? activeCfg.selectedModel
        : (activeProvider == AiProviderType.polandDefault ? 'مدل پیش‌فرض' : 'مدل انتخاب نشده');
    final contextBadge = CoachCurriculumContextBuilder.summarizeBadge(
      course: convCourse,
      conversation: conv,
    );

    return Scaffold(
      key: _chatScaffoldKey,
      backgroundColor: Colors.transparent,
      endDrawer: _CurriculumContextSidebar(
        course: convCourse,
        conversation: conv,
        completionCounts: mainCtrl.completionCounts,
        onUpdate: ({
          required bool enabled,
          String? cefrLevel,
          String? unitId,
          String? lessonId,
        }) {
          coachCtrl.updateCurriculumContext(
            contextEnabled: enabled,
            cefrLevel: cefrLevel,
            unitId: unitId,
            lessonId: lessonId,
          );
        },
      ),
      body: Column(
        children: [
          // Active Chat Top Bar
          Container(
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
                            '${activeProvider.shortLabel} • $modelName',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: context.tt.labelSmall?.copyWith(
                              color: PolandColors.coachViolet,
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
                            ? PolandColors.duoGreen.withValues(alpha: 0.18)
                            : null,
                        foregroundColor: conv.contextEnabled ? PolandColors.duoGreen : null,
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                      ),
                      icon: Icon(
                        conv.contextEnabled ? Icons.menu_book_rounded : Icons.view_sidebar_rounded,
                        size: 18,
                      ),
                      label: Text(conv.contextEnabled ? 'درس فعال' : 'مسیر درسی'),
                    ),
                    const SizedBox(width: 4),
                    IconButton(
                      tooltip: 'تنظیمات API و مدل',
                      onPressed: () => _showCoachSettingsSheet(context, coachCtrl),
                      icon: const Icon(Icons.tune_rounded),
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
                        color: PolandColors.duoGreen.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: PolandColors.duoGreen.withValues(alpha: 0.45),
                        ),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.gps_fixed_rounded,
                            size: 15,
                            color: PolandColors.duoGreen,
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              'تمرکز هوش مصنوعی: $contextBadge',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: context.tt.labelSmall?.copyWith(
                                color: PolandColors.duoGreen,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          const Icon(
                            Icons.edit_rounded,
                            size: 14,
                            color: PolandColors.duoGreen,
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),

          // Error Banner (including Error-Only Model Unavailable alert!)
          if (coachCtrl.errorMessage != null)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              color: context.polandColors.errorContainer,
              child: Row(
                children: [
                  const Icon(Icons.error_outline_rounded, color: PolandColors.heartRuby, size: 20),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      coachCtrl.errorMessage!,
                      style: context.tt.bodySmall?.copyWith(
                        color: PolandColors.heartRubyShadow,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  if (coachCtrl.lastErrorWasModelUnavailable)
                    TextButton(
                      onPressed: () => _showCoachSettingsSheet(context, coachCtrl),
                      child: const Text('تغییر مدل'),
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
                                mood: PandaMood.eatingBamboo,
                                size: 96,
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
                                    ? 'مربی دقیقاً بر اساس «$contextBadge» و پیشرفت تو پاسخ می‌دهد.'
                                    : 'اگر می‌خوای مربی دقیقاً روی یک سطح، یونیت یا درس خاص و پیشرفتت کار کنه، دکمه «مسیر درسی» بالا رو باز کن.',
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
                                    const SizedBox(
                                      width: 16,
                                      height: 16,
                                      child: CircularProgressIndicator(strokeWidth: 2),
                                    ),
                                    const SizedBox(width: 8),
                                    Text(
                                      coachCtrl.thinkingForNextMessage
                                          ? 'پاندا در حال فکر کردن و نوشتن پاسخ است...'
                                          : 'پاندا در حال نوشتن است...',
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

          // Bottom Composer with Per-Message Thinking Toggle
          Container(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
            decoration: BoxDecoration(
              color: context.cs.surface,
              border: Border(top: BorderSide(color: context.polandColors.border, width: 1.5)),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Per-Message Thinking Toggle Row
                Row(
                  children: [
                    InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: () => coachCtrl.toggleThinkingForNextMessage(),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 160),
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                        decoration: BoxDecoration(
                          color: coachCtrl.thinkingForNextMessage
                              ? PolandColors.coachViolet.withValues(alpha: 0.16)
                              : context.cs.surfaceContainerHighest,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: coachCtrl.thinkingForNextMessage
                                ? PolandColors.coachViolet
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
                                  ? PolandColors.coachViolet
                                  : context.cs.onSurfaceVariant,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              coachCtrl.thinkingForNextMessage
                                  ? 'فکر کردن (Thinking): روشن'
                                  : 'فکر کردن (Thinking): خاموش',
                              style: context.tt.labelSmall?.copyWith(
                                fontWeight: FontWeight.w800,
                                color: coachCtrl.thinkingForNextMessage
                                    ? PolandColors.coachViolet
                                    : context.cs.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const Spacer(),
                    Text(
                      'قابل تغییر برای هر پیام',
                      style: context.tt.labelSmall?.copyWith(
                        color: context.cs.onSurfaceVariant,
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
                        minLines: 1,
                        maxLines: 3,
                        decoration: InputDecoration(
                          hintText: 'پیامت را به ${convCourse.nameFa} یا فارسی بنویس...',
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
                      onPressed: coachCtrl.isSending
                          ? null
                          : () => _send(coachCtrl, mainCtrl, convCourse),
                      style: IconButton.styleFrom(
                        backgroundColor: PolandColors.coachViolet,
                        foregroundColor: Colors.white,
                      ),
                      icon: const Icon(Icons.send_rounded),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _send(
    CoachController coachCtrl,
    PolandController mainCtrl,
    LanguageCourse course,
  ) async {
    final text = _inputCtrl.text.trim();
    if (text.isEmpty) return;
    _inputCtrl.clear();
    _scrollToBottom();
    await coachCtrl.sendMessage(
      rawText: text,
      course: course,
      completionCounts: mainCtrl.completionCounts,
    );
    _scrollToBottom();
  }

  // =========================================================================
  // PER-USER MULTI-PROVIDER BYOK API & MODEL SETTINGS SHEET
  // =========================================================================
  void _showCoachSettingsSheet(BuildContext context, CoachController coachCtrl) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => ChangeNotifierProvider.value(
        value: coachCtrl,
        child: const _CoachApiSettingsSheet(),
      ),
    );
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
          title: const Text('ساخت تمرین اختصاصی با پاندا ✨'),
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
                  return ChoiceChip(
                    label: Text(lvl),
                    selected: selectedLevel == lvl,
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
        ? PolandColors.duoSkyBlue
        : context.cs.surfaceContainerHighest;
    final fg = message.fromUser ? Colors.white : context.cs.onSurface;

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
            if (!message.fromUser && message.thinkingContent.trim().isNotEmpty) ...[
              Theme(
                data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
                child: Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  decoration: BoxDecoration(
                    color: PolandColors.coachViolet.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: PolandColors.coachViolet.withValues(alpha: 0.35),
                    ),
                  ),
                  child: ExpansionTile(
                    tilePadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 0),
                    childrenPadding: const EdgeInsets.fromLTRB(10, 0, 10, 10),
                    dense: true,
                    leading: const Icon(
                      Icons.psychology_alt_rounded,
                      size: 18,
                      color: PolandColors.coachViolet,
                    ),
                    title: Text(
                      'فرآیند فکر کردن مدل (Thinking)',
                      style: context.tt.labelMedium?.copyWith(
                        color: PolandColors.coachViolet,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    children: [
                      Align(
                        alignment: AlignmentDirectional.centerStart,
                        child: Text(
                          message.thinkingContent,
                          style: context.tt.bodySmall?.copyWith(
                            color: context.cs.onSurfaceVariant,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
            Text(message.content, style: context.tt.bodyMedium?.copyWith(color: fg)),
            if (message.fromUser && message.thinkingEnabled) ...[
              const SizedBox(height: 4),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.psychology_alt_rounded,
                    size: 13,
                    color: Colors.white.withValues(alpha: 0.85),
                  ),
                  const SizedBox(width: 4),
                  Text(
                    'با حالت فکر کردن',
                    style: context.tt.labelSmall?.copyWith(
                      color: Colors.white.withValues(alpha: 0.88),
                    ),
                  ),
                ],
              ),
            ],
            if (!message.fromUser) ...[
              const SizedBox(height: 6),
              Wrap(
                spacing: 10,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  InkWell(
                    onTap: () {
                      final speakLine = message.content.split('\n').first.trim();
                      AudioFeedbackManager.instance.speak(
                        speakLine,
                        languageTag: ttsLanguageTag,
                      );
                    },
                    borderRadius: BorderRadius.circular(10),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.volume_up_rounded,
                            size: 17,
                            color: PolandColors.duoSkyBlue,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            'پخش صدا',
                            style: context.tt.labelSmall?.copyWith(
                              color: PolandColors.duoSkyBlue,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (message.modelUsed.isNotEmpty)
                    Text(
                      message.modelUsed,
                      style: context.tt.labelSmall?.copyWith(
                        color: context.cs.onSurfaceVariant,
                      ),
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
// OPT-IN CURRICULUM CONTEXT SIDEBAR (MULTI-SELECT UNITS & INLINE LESSONS TREE)
// =========================================================================
class _CurriculumContextSidebar extends StatefulWidget {
  final LanguageCourse course;
  final CoachConversation conversation;
  final Map<String, int> completionCounts;
  final void Function({
    required bool enabled,
    String? cefrLevel,
    String? unitId,
    String? lessonId,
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
  late Set<String> _selectedUnitIds;
  late Set<String> _selectedLessonIds;
  final Set<String> _expandedUnitIds = <String>{};

  CourseSection? get _activeSection {
    if (widget.course.sections.isEmpty) return null;
    return widget.course.sections
            .where((s) => s.level.badge.toUpperCase() == _cefrLevel.toUpperCase())
            .firstOrNull ??
        widget.course.sections.first;
  }

  @override
  void initState() {
    super.initState();
    _enabled = widget.conversation.contextEnabled;
    final resolved = CoachCurriculumContextBuilder.resolveSelection(
      course: widget.course,
      cefrLevel: widget.conversation.cefrLevel,
      unitIdRaw: widget.conversation.unitId,
      lessonIdRaw: widget.conversation.lessonId,
    );
    if (resolved != null) {
      _cefrLevel = resolved.section.level.badge;
      _selectedUnitIds = Set<String>.from(resolved.selectedUnitIds);
      _selectedLessonIds = Set<String>.from(resolved.selectedLessonIds);
      // If user previously chose a focused subset (1-3 units), expand them right away
      if (!resolved.allUnitsSelected && _selectedUnitIds.length <= 3) {
        _expandedUnitIds.addAll(_selectedUnitIds);
      } else if (resolved.section.units.isNotEmpty &&
          _selectedUnitIds.contains(resolved.section.units.first.id)) {
        // Expand the first unit cleanly so inline lessons are immediately discoverable
        _expandedUnitIds.add(resolved.section.units.first.id);
      }
    } else {
      _cefrLevel = 'A1';
      _selectedUnitIds = <String>{};
      _selectedLessonIds = <String>{};
    }
  }

  void _emit() {
    final section = _activeSection;
    if (section == null) return;
    final encoded = CoachCurriculumContextBuilder.encodeSelection(
      section: section,
      selectedUnitIds: _selectedUnitIds,
      selectedLessonIds: _selectedLessonIds,
    );
    widget.onUpdate(
      enabled: _enabled,
      cefrLevel: section.level.badge,
      unitId: encoded.unitId,
      lessonId: encoded.lessonId,
    );
  }

  void _selectSectionWithAllDefaults(CourseSection sec) {
    setState(() {
      _enabled = true;
      _cefrLevel = sec.level.badge;
      _selectedUnitIds = sec.units.map((u) => u.id).toSet();
      _selectedLessonIds = sec.units.expand((u) => u.lessons.map((l) => l.id)).toSet();
      _expandedUnitIds
        ..clear()
        ..addAll(sec.units.isNotEmpty ? [sec.units.first.id] : const []);
    });
    _emit();
  }

  void _toggleAllUnits(CourseSection sec, bool selectAll) {
    setState(() {
      _enabled = true;
      if (selectAll) {
        _selectedUnitIds = sec.units.map((u) => u.id).toSet();
        _selectedLessonIds = sec.units.expand((u) => u.lessons.map((l) => l.id)).toSet();
      } else {
        _selectedUnitIds = <String>{};
        _selectedLessonIds = <String>{};
        _expandedUnitIds.clear();
      }
    });
    _emit();
  }

  void _toggleUnit(UnitItem unit, bool selected) {
    setState(() {
      _enabled = true;
      final unitLessonIds = unit.lessons.map((l) => l.id);
      if (selected) {
        _selectedUnitIds.add(unit.id);
        // Default: Select ALL lessons of this unit when checked, and expand inline underneath
        _selectedLessonIds.addAll(unitLessonIds);
        _expandedUnitIds.add(unit.id);
      } else {
        _selectedUnitIds.remove(unit.id);
        _selectedLessonIds.removeAll(unitLessonIds);
        _expandedUnitIds.remove(unit.id);
      }
    });
    _emit();
  }

  void _toggleAllLessonsInUnit(UnitItem unit, bool selectAll) {
    setState(() {
      _enabled = true;
      final unitLessonIds = unit.lessons.map((l) => l.id);
      if (selectAll) {
        _selectedUnitIds.add(unit.id);
        _selectedLessonIds.addAll(unitLessonIds);
      } else {
        _selectedLessonIds.removeAll(unitLessonIds);
      }
    });
    _emit();
  }

  void _toggleSingleLesson(UnitItem unit, LessonItem lesson, bool selected) {
    setState(() {
      _enabled = true;
      if (selected) {
        _selectedUnitIds.add(unit.id);
        _selectedLessonIds.add(lesson.id);
      } else {
        _selectedLessonIds.remove(lesson.id);
      }
    });
    _emit();
  }

  void _selectLatestUserProgress() {
    final secIdx = CurriculumProgression.highestUnlockedSectionIndex(
      widget.course,
      widget.completionCounts,
    );
    if (widget.course.sections.isEmpty) return;
    final section = widget.course.sections[secIdx.clamp(0, widget.course.sections.length - 1)];
    UnitItem? targetUnit;
    LessonItem? targetLesson;

    for (final unit in section.units) {
      for (final lesson in unit.lessons) {
        if ((widget.completionCounts[lesson.id] ?? 0) < 4) {
          targetUnit = unit;
          targetLesson = lesson;
          break;
        }
      }
      if (targetUnit != null) break;
    }
    targetUnit ??= section.units.isNotEmpty ? section.units.first : null;
    targetLesson ??= (targetUnit != null && targetUnit.lessons.isNotEmpty)
        ? targetUnit.lessons.first
        : null;

    setState(() {
      _enabled = true;
      _cefrLevel = section.level.badge;
      _selectedUnitIds = targetUnit != null ? {targetUnit.id} : <String>{};
      _selectedLessonIds = targetLesson != null ? {targetLesson.id} : <String>{};
      _expandedUnitIds
        ..clear()
        ..addAll(targetUnit != null ? [targetUnit.id] : const []);
    });
    _emit();
  }

  @override
  Widget build(BuildContext context) {
    final sections = widget.course.sections;
    final activeSection = _activeSection;
    final units = activeSection?.units ?? const <UnitItem>[];

    final allUnitsSelected =
        units.isNotEmpty && units.every((u) => _selectedUnitIds.contains(u.id));
    final totalPickedLessons = units
        .where((u) => _selectedUnitIds.contains(u.id))
        .expand((u) => u.lessons)
        .where((l) => _selectedLessonIds.contains(l.id))
        .length;

    return Drawer(
      width: 344,
      child: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(14, 14, 14, 28),
          children: [
            Row(
              children: [
                const Icon(Icons.menu_book_rounded, color: PolandColors.duoGreen, size: 24),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'مسیر درسی گفتگو',
                    style: context.tt.titleLarge?.copyWith(fontWeight: FontWeight.w800),
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close_rounded),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              'فقط وقتی این گزینه روشن باشد هوش مصنوعی بر اساس یونیت‌ها و درس‌های انتخابی تو و میزان پیشرفتت گفتگو می‌کند. به‌صورت پیش‌فرض همه یونیت‌ها و درس‌ها انتخاب شده‌اند.',
              style: context.tt.bodySmall?.copyWith(color: context.cs.onSurfaceVariant),
            ),
            const SizedBox(height: 12),

            // Master Opt-In Toggle
            Material(
              color: _enabled
                  ? PolandColors.duoGreen.withValues(alpha: 0.12)
                  : context.cs.surfaceContainerHighest,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
                side: BorderSide(
                  color: _enabled ? PolandColors.duoGreen : context.polandColors.border,
                  width: 1.5,
                ),
              ),
              clipBehavior: Clip.antiAlias,
              child: SwitchListTile(
                title: Text(
                  'آگاهی مربی از درس انتخابی',
                  style: context.tt.titleSmall?.copyWith(fontWeight: FontWeight.w800),
                ),
                subtitle: Text(
                  _enabled
                      ? (_selectedUnitIds.isEmpty || totalPickedLessons == 0
                          ? 'حداقل یک یونیت و درس انتخاب کن'
                          : 'فعال — ${_selectedUnitIds.length} یونیت • $totalPickedLessons درس انتخاب شده')
                      : 'خاموش — گفتگوی آزاد',
                  style: context.tt.labelSmall,
                ),
                value: _enabled,
                activeThumbColor: PolandColors.duoGreen,
                onChanged: (v) {
                  setState(() => _enabled = v);
                  _emit();
                },
              ),
            ),

            const SizedBox(height: 10),
            OutlinedButton.icon(
              onPressed: _selectLatestUserProgress,
              icon: const Icon(Icons.my_location_rounded, size: 17),
              label: const Text('انتخاب خودکار آخرین درس من'),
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
                final allLessons = sec.units.expand((u) => u.lessons).toList();
                final done = allLessons
                    .where((l) => (widget.completionCounts[l.id] ?? 0) >= 1)
                    .length;
                return ChoiceChip(
                  selected: selected,
                  selectedColor: PolandColors.duoSkyBlue.withValues(alpha: 0.22),
                  label: Text('${sec.level.badge} ($done/${allLessons.length})'),
                  onSelected: (_) => _selectSectionWithAllDefaults(sec),
                );
              }).toList(),
            ),

            if (activeSection != null && units.isNotEmpty) ...[
              const SizedBox(height: 18),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      '۲. یونیت‌ها و درس‌های سطح ${activeSection.level.badge}',
                      style: context.tt.titleSmall?.copyWith(fontWeight: FontWeight.w800),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),

              // Master "Select All Units" Checkbox Card (Default ON)
              Material(
                color: allUnitsSelected
                    ? PolandColors.duoSkyBlue.withValues(alpha: 0.13)
                    : context.cs.surfaceContainerHighest,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                  side: BorderSide(
                    color: allUnitsSelected ? PolandColors.duoSkyBlue : context.polandColors.border,
                    width: 1.5,
                  ),
                ),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: () => _toggleAllUnits(activeSection, !allUnitsSelected),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    child: Row(
                      children: [
                        Checkbox(
                          value: allUnitsSelected,
                          activeColor: PolandColors.duoSkyBlue,
                          visualDensity: VisualDensity.compact,
                          onChanged: (v) => _toggleAllUnits(activeSection, v ?? false),
                        ),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'انتخاب همه یونیت‌ها (${units.length} یونیت)',
                                style: context.tt.labelLarge?.copyWith(
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              Text(
                                allUnitsSelected
                                    ? 'همه یونیت‌ها فعال‌اند؛ برای انتخاب تکی تیک را بردار یا هر یونیت را باز کن'
                                    : '${_selectedUnitIds.length} یونیت و $totalPickedLessons درس انتخاب شده',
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

              // Expandable Unit Cards with Inline Nested Lessons Sub-Sidebar Underneath
              for (final unit in units) ...[
                Builder(builder: (context) {
                  final unitChecked = _selectedUnitIds.contains(unit.id);
                  final expanded = unitChecked && _expandedUnitIds.contains(unit.id);
                  final unitLessons = unit.lessons;
                  final pickedInUnit = unitLessons
                      .where((l) => _selectedLessonIds.contains(l.id))
                      .length;
                  final allLessonsInUnit =
                      unitLessons.isNotEmpty && pickedInUnit == unitLessons.length;
                  final doneInUnit = unitLessons
                      .where((l) => (widget.completionCounts[l.id] ?? 0) >= 1)
                      .length;

                  return Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Material(
                      color: unitChecked
                          ? context.cs.surface
                          : context.cs.surfaceContainerHighest.withValues(alpha: 0.55),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                        side: BorderSide(
                          color: unitChecked ? PolandColors.duoSkyBlue : context.polandColors.border,
                          width: unitChecked ? 1.8 : 1.2,
                        ),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: Column(
                        children: [
                          // Unit Row Header
                          InkWell(
                            onTap: () {
                              if (!unitChecked) {
                                _toggleUnit(unit, true);
                              } else {
                                setState(() {
                                  if (_expandedUnitIds.contains(unit.id)) {
                                    _expandedUnitIds.remove(unit.id);
                                  } else {
                                    _expandedUnitIds.add(unit.id);
                                  }
                                });
                              }
                            },
                            child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                              child: Row(
                                children: [
                                  Checkbox(
                                    value: unitChecked,
                                    activeColor: PolandColors.duoSkyBlue,
                                    visualDensity: VisualDensity.compact,
                                    onChanged: (v) => _toggleUnit(unit, v ?? false),
                                  ),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          'یونیت ${unit.number}: ${unit.titleFa}',
                                          style: context.tt.labelLarge?.copyWith(
                                            fontWeight: FontWeight.w800,
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          unitChecked
                                              ? (allLessonsInUnit
                                                  ? 'همه ${unitLessons.length} درس انتخاب شده • پیشرفت: $doneInUnit/${unitLessons.length}'
                                                  : '$pickedInUnit از ${unitLessons.length} درس انتخاب شده • پیشرفت: $doneInUnit/${unitLessons.length}')
                                              : 'پیشرفت: $doneInUnit از ${unitLessons.length} درس',
                                          style: context.tt.labelSmall?.copyWith(
                                            color: unitChecked
                                                ? PolandColors.duoSkyBlue
                                                : context.cs.onSurfaceVariant,
                                            fontWeight:
                                                unitChecked ? FontWeight.w700 : FontWeight.w500,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  if (unitChecked)
                                    Icon(
                                      expanded
                                          ? Icons.keyboard_arrow_up_rounded
                                          : Icons.keyboard_arrow_down_rounded,
                                      color: PolandColors.duoSkyBlue,
                                    ),
                                ],
                              ),
                            ),
                          ),

                          // Inline Nested Lessons Sub-Sidebar Directly Underneath Selected Unit
                          if (expanded && unitLessons.isNotEmpty)
                            Container(
                              width: double.infinity,
                              decoration: BoxDecoration(
                                color: PolandColors.duoGreen.withValues(alpha: 0.05),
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
                                      color: PolandColors.duoGreen.withValues(alpha: 0.55),
                                      width: 2.5,
                                    ),
                                  ),
                                ),
                                padding: const EdgeInsetsDirectional.only(start: 8),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.stretch,
                                  children: [
                                    // Per-Unit "Select All Lessons" Row (Default ON)
                                    InkWell(
                                      borderRadius: BorderRadius.circular(10),
                                      onTap: () =>
                                          _toggleAllLessonsInUnit(unit, !allLessonsInUnit),
                                      child: Padding(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 4,
                                          vertical: 4,
                                        ),
                                        child: Row(
                                          children: [
                                            Checkbox(
                                              value: allLessonsInUnit,
                                              activeColor: PolandColors.duoGreen,
                                              visualDensity: VisualDensity.compact,
                                              onChanged: (v) =>
                                                  _toggleAllLessonsInUnit(unit, v ?? false),
                                            ),
                                            Expanded(
                                              child: Text(
                                                'انتخاب همه درس‌های یونیت ${unit.number}',
                                                style: context.tt.labelMedium?.copyWith(
                                                  fontWeight: FontWeight.w800,
                                                  color: PolandColors.duoGreen,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                    // Individual Lesson Checkboxes
                                    for (var i = 0; i < unitLessons.length; i++) ...[
                                      Builder(builder: (context) {
                                        final lesson = unitLessons[i];
                                        final lessonChecked =
                                            _selectedLessonIds.contains(lesson.id);
                                        final completions =
                                            (widget.completionCounts[lesson.id] ?? 0).clamp(0, 4);
                                        return InkWell(
                                          borderRadius: BorderRadius.circular(10),
                                          onTap: () => _toggleSingleLesson(
                                            unit,
                                            lesson,
                                            !lessonChecked,
                                          ),
                                          child: Padding(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 4,
                                              vertical: 3,
                                            ),
                                            child: Row(
                                              children: [
                                                Checkbox(
                                                  value: lessonChecked,
                                                  activeColor: PolandColors.duoGreen,
                                                  visualDensity: VisualDensity.compact,
                                                  onChanged: (v) => _toggleSingleLesson(
                                                    unit,
                                                    lesson,
                                                    v ?? false,
                                                  ),
                                                ),
                                                Expanded(
                                                  child: Column(
                                                    crossAxisAlignment: CrossAxisAlignment.start,
                                                    children: [
                                                      Text(
                                                        'درس ${i + 1}: ${lesson.titleFa}',
                                                        style: context.tt.labelMedium?.copyWith(
                                                          fontWeight: lessonChecked
                                                              ? FontWeight.w700
                                                              : FontWeight.w500,
                                                        ),
                                                      ),
                                                      Text(
                                                        'تکمیل: $completions از ۴ دور',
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

            const SizedBox(height: 16),
            TactileButton(
              text: 'اعمال و بازگشت به گفتگو',
              backgroundColor: PolandColors.duoGreen,
              shadowColor: PolandColors.duoGreenShadow,
              onPressed: () {
                _emit();
                Navigator.of(context).pop();
              },
            ),
          ],
        ),
      ),
    );
  }
}

// =========================================================================
// PER-USER MULTI-PROVIDER BYOK API & MODEL SETTINGS SHEET
// =========================================================================
class _CoachApiSettingsSheet extends StatefulWidget {
  const _CoachApiSettingsSheet();

  @override
  State<_CoachApiSettingsSheet> createState() => _CoachApiSettingsSheetState();
}

class _CoachApiSettingsSheetState extends State<_CoachApiSettingsSheet> {
  late AiProviderType _editingProvider;
  final _keyCtrl = TextEditingController();
  final _searchCtrl = TextEditingController();
  bool _obscureKey = true;

  @override
  void initState() {
    super.initState();
    final ctrl = context.read<CoachController>();
    _editingProvider = ctrl.userSettings.activeProvider;
  }

  @override
  void dispose() {
    _keyCtrl.dispose();
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final coachCtrl = context.watch<CoachController>();
    final cfg = coachCtrl.userSettings.configFor(_editingProvider);
    final query = _searchCtrl.text.trim().toLowerCase();
    final filteredModels = query.isEmpty
        ? cfg.availableModels
        : cfg.availableModels
            .where((m) =>
                m.id.toLowerCase().contains(query) || m.displayName.toLowerCase().contains(query))
            .toList();

    return DraggableScrollableSheet(
      initialChildSize: 0.86,
      minChildSize: 0.55,
      maxChildSize: 0.95,
      expand: false,
      builder: (_, scrollCtrl) => ListView(
        controller: scrollCtrl,
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
        children: [
          Text(
            'تنظیمات مربی هوشمند و API اختصاصی',
            style: context.tt.headlineSmall?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 4),
          Text(
            'هر حساب کاربری می‌تواند API مستقل خود را متصل کند. پس از ثبت کلید، یک‌بار مدل‌های در دسترس آنالیز و ذخیره می‌شوند (در پیام‌های بعدی دوباره بررسی نمی‌شود مگر اینکه API خطای عدم دسترسی مدل برگرداند).',
            style: context.tt.bodySmall?.copyWith(color: context.cs.onSurfaceVariant),
          ),
          const SizedBox(height: 14),

          if (coachCtrl.statusMessage != null) ...[
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: PolandColors.duoGreen.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: PolandColors.duoGreen),
              ),
              child: Text(
                coachCtrl.statusMessage!,
                style: context.tt.bodySmall?.copyWith(
                  color: PolandColors.duoGreenShadow,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            const SizedBox(height: 12),
          ],

          if (coachCtrl.errorMessage != null) ...[
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: context.polandColors.errorContainer,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: PolandColors.heartRuby),
              ),
              child: Text(
                coachCtrl.errorMessage!,
                style: context.tt.bodySmall?.copyWith(
                  color: PolandColors.heartRubyShadow,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            const SizedBox(height: 12),
          ],

          // Provider Selector Chips (All 5 BYOK providers + Poland default)
          Text(
            'انتخاب سرویس‌دهنده هوش مصنوعی:',
            style: context.tt.titleSmall?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: AiProviderType.values.map((p) {
              final isEditing = p == _editingProvider;
              final isActive = p == coachCtrl.userSettings.activeProvider;
              final pCfg = coachCtrl.userSettings.configFor(p);
              return ChoiceChip(
                selected: isEditing,
                selectedColor: PolandColors.coachViolet.withValues(alpha: 0.22),
                avatar: isActive
                    ? const Icon(Icons.check_circle_rounded, size: 16, color: PolandColors.duoGreen)
                    : (p.requiresKey && pCfg.isConfigured
                        ? const Icon(Icons.vpn_key_rounded, size: 15, color: PolandColors.duoSkyBlue)
                        : null),
                label: Text(p.labelFa),
                onSelected: (_) {
                  setState(() {
                    _editingProvider = p;
                    _keyCtrl.clear();
                    _searchCtrl.clear();
                  });
                  if (!p.requiresKey) {
                    coachCtrl.selectActiveProvider(p);
                  }
                },
              );
            }).toList(),
          ),

          const SizedBox(height: 18),

          if (!_editingProvider.requiresKey) ...[
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: context.cs.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: context.polandColors.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'سرور پیش‌فرض پولند فعال است',
                    style: context.tt.titleMedium?.copyWith(fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'نیازی به وارد کردن کلید API نیست. اگر می‌خواهی از حساب اختصاصی Google AI Studio، OpenRouter، OpenCode، Claude یا OpenAI خودت استفاده کنی، یکی از گزینه‌های بالا را انتخاب کن.',
                    style: context.tt.bodySmall,
                  ),
                ],
              ),
            ),
          ] else ...[
            // BYOK API Key Input & One-Time Model Analysis
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: context.cs.surface,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: context.polandColors.border, width: 1.5),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'کلید API برای ${_editingProvider.labelFa}',
                          style: context.tt.titleMedium?.copyWith(fontWeight: FontWeight.w800),
                        ),
                      ),
                      if (cfg.hasApiKey)
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: PolandColors.duoGreen.withValues(alpha: 0.16),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            cfg.keyHint.isNotEmpty ? 'ذخیره شده (${cfg.keyHint})' : 'ذخیره شده ✓',
                            style: context.tt.labelSmall?.copyWith(
                              color: PolandColors.duoGreen,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Directionality(
                    textDirection: TextDirection.ltr,
                    child: TextField(
                      controller: _keyCtrl,
                      obscureText: _obscureKey,
                      decoration: InputDecoration(
                        hintText: cfg.hasApiKey
                            ? 'کلید جدید (یا خالی بگذار برای آنالیز مجدد کلید فعلی)'
                            : _editingProvider.keyPlaceholder,
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                        suffixIcon: IconButton(
                          onPressed: () => setState(() => _obscureKey = !_obscureKey),
                          icon: Icon(
                            _obscureKey ? Icons.visibility_rounded : Icons.visibility_off_rounded,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: TactileButton(
                          text: coachCtrl.isAnalyzingModels
                              ? 'در حال آنالیز مدل‌ها...'
                              : 'ذخیره و آنالیز مدل‌های در دسترس',
                          height: 46,
                          backgroundColor: PolandColors.coachViolet,
                          shadowColor: PolandColors.coachVioletShadow,
                          onPressed: coachCtrl.isAnalyzingModels
                              ? null
                              : () async {
                                  final ok = await coachCtrl.analyzeAndSaveProviderKey(
                                    provider: _editingProvider,
                                    apiKey: _keyCtrl.text,
                                  );
                                  if (ok) {
                                    _keyCtrl.clear();
                                  }
                                },
                        ),
                      ),
                      if (cfg.hasApiKey) ...[
                        const SizedBox(width: 8),
                        IconButton.outlined(
                          tooltip: 'حذف کلید این سرویس',
                          onPressed: () => coachCtrl.clearProviderKey(_editingProvider),
                          icon: const Icon(Icons.delete_outline_rounded, color: PolandColors.heartRuby),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),

            const SizedBox(height: 16),

            // Discovered Models Picker
            Row(
              children: [
                Expanded(
                  child: Text(
                    'مدل‌های شناسایی‌شده (${cfg.availableModels.length})',
                    style: context.tt.titleSmall?.copyWith(fontWeight: FontWeight.w800),
                  ),
                ),
                if (cfg.hasApiKey && coachCtrl.userSettings.activeProvider != _editingProvider)
                  TextButton(
                    onPressed: () => coachCtrl.selectActiveProvider(_editingProvider),
                    child: const Text('فعال‌سازی این سرویس'),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            if (cfg.availableModels.isEmpty)
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: context.cs.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Text(
                  'هنوز آنالیزی برای ${_editingProvider.labelFa} انجام نشده است. کلید API را وارد کن و دکمه «ذخیره و آنالیز مدل‌های در دسترس» را بزن تا فقط مدل‌های مجاز برای کلید خودت لیست شوند.',
                  style: context.tt.bodySmall,
                ),
              )
            else ...[
              if (cfg.availableModels.length > 8) ...[
                TextField(
                  controller: _searchCtrl,
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(
                    hintText: 'جستجوی نام مدل...',
                    prefixIcon: const Icon(Icons.search_rounded),
                    isDense: true,
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                ),
                const SizedBox(height: 10),
              ],
              for (final model in filteredModels) ...[
                Builder(builder: (context) {
                  final selected = cfg.selectedModel == model.id &&
                      coachCtrl.userSettings.activeProvider == _editingProvider;
                  final isUnavailable =
                      model.unavailable || cfg.isModelMarkedUnavailable(model.id);

                  return Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Material(
                      color: isUnavailable
                          ? context.polandColors.errorContainer.withValues(alpha: 0.45)
                          : (selected
                              ? PolandColors.coachViolet.withValues(alpha: 0.14)
                              : context.cs.surface),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                        side: BorderSide(
                          color: isUnavailable
                              ? PolandColors.heartRuby
                              : (selected ? PolandColors.coachViolet : context.polandColors.border),
                          width: selected ? 2 : 1.2,
                        ),
                      ),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(14),
                        onTap: isUnavailable
                            ? null
                            : () => coachCtrl.selectModelForProvider(_editingProvider, model.id),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      model.displayName,
                                      style: context.tt.labelLarge?.copyWith(
                                        fontWeight: FontWeight.w800,
                                        decoration: isUnavailable
                                            ? TextDecoration.lineThrough
                                            : TextDecoration.none,
                                      ),
                                    ),
                                    Directionality(
                                      textDirection: TextDirection.ltr,
                                      child: Text(
                                        model.id,
                                        style: context.tt.labelSmall?.copyWith(
                                          color: context.cs.onSurfaceVariant,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              if (isUnavailable)
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                  decoration: BoxDecoration(
                                    color: PolandColors.heartRuby,
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(
                                    'ناموجود روی این API',
                                    style: context.tt.labelSmall?.copyWith(
                                      color: Colors.white,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                )
                              else if (selected)
                                const Icon(
                                  Icons.check_circle_rounded,
                                  color: PolandColors.coachViolet,
                                ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                }),
              ],
            ],
          ],
        ],
      ),
    );
  }
}

extension _CoachFirstOrNull<T> on Iterable<T> {
  T? get firstOrNull => isEmpty ? null : first;
}
