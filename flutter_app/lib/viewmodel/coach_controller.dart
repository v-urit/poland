import 'dart:async';
import 'package:flutter/foundation.dart';
import '../data/curriculum/curriculum_repository.dart';
import '../data/curriculum/dynamic_vocab_path_builder.dart';
import '../data/local/app_preferences.dart';
import '../data/local/poland_database.dart';
import '../data/local/poland_entities.dart';
import '../data/models/coach_models.dart';
import '../data/models/models.dart';
import '../data/remote/ai_repository.dart';
import '../data/remote/poland_api_service.dart';
import '../system/audio_feedback_manager.dart';

class CoachController extends ChangeNotifier {
  static const int maxHistoryMessages = 10;
  static const int maxInputChars = 1000;
  static const int defaultDailyLimit = 10;
  static const int defaultCooldownSeconds = 5;

  CoachController({
    PolandDatabase? db,
    PolandApiClient? api,
    AiRepository? aiRepository,
    String? overrideCoachBaseUrl,
  })  : _db = db ?? PolandDatabase.instance,
        _api = api ?? PolandApiClient(),
        _ai = aiRepository ?? AiRepository(),
        _overrideCoachBaseUrl = overrideCoachBaseUrl;

  final PolandDatabase _db;
  final PolandApiClient _api;
  final AiRepository _ai;
  final String? _overrideCoachBaseUrl;

  String _accountKey = '';
  AppSettingsSnapshot _appSettings = const AppSettingsSnapshot();
  bool _isLoadedForAccount = false;

  CoachQuotaStatus quotaStatus = const CoachQuotaStatus();
  int cooldownSecondsLeft = 0;
  Timer? _cooldownTimer;
  int _requestSeq = 0;

  // A response can arrive after logout, an account switch or a forced refresh.
  // Never publish that result into the new learner's conversation or quota.
  int _accountRevision = 0;

  List<CoachConversation> conversations = const [];
  CoachConversation? activeConversation;
  List<CoachChatMessage> activeMessages = const [];

  bool isLoadingList = false;
  bool isLoadingMessages = false;
  bool isSending = false;
  Timer? _quotaTimer;
  bool isGeneratingPractice = false;

  /// Per-message thinking toggle inside active chat (server caps thinking to low budget).
  bool thinkingForNextMessage = false;

  String? statusMessage;
  String? errorMessage;

  String get accountKey => _accountKey.isEmpty ? 'guest' : _accountKey;

  bool get canSendNow =>
      !isSending && cooldownSecondsLeft <= 0 && !quotaStatus.isDailyLimitReached;

  bool get _canUseRemoteAccountCoach =>
      _appSettings.isSignedIn &&
      _appSettings.isServerConfigured &&
      _appSettings.authToken.trim().isNotEmpty;

  String? get _managedCoachToken {
    if (!_appSettings.isSignedIn) return null;
    final trustedOrigin = _appSettings.isServerConfigured
        ? _appSettings.apiBaseUrl.trim()
        : (kIsWeb ? Uri.base.origin : '');
    if (trustedOrigin.isEmpty || _resolvedCoachBaseUrl != trustedOrigin) return null;
    return _appSettings.authToken;
  }

  String get _resolvedCoachBaseUrl {
    final override = (_overrideCoachBaseUrl ?? '').trim();
    if (override.isNotEmpty) return override;
    if (_appSettings.isServerConfigured) {
      return _appSettings.apiBaseUrl.trim();
    }
    if (kIsWeb) {
      final base = Uri.base;
      if (base.scheme == 'http' || base.scheme == 'https') {
        return base.origin;
      }
    }
    return '';
  }

  @override
  void dispose() {
    _quotaTimer?.cancel();
    _accountRevision++;
    _cooldownTimer?.cancel();
    super.dispose();
  }

  void _startCooldownTimer(int seconds) {
    _cooldownTimer?.cancel();
    if (seconds <= 0) {
      if (cooldownSecondsLeft != 0) {
        cooldownSecondsLeft = 0;
        notifyListeners();
      }
      return;
    }
    cooldownSecondsLeft = seconds;
    notifyListeners();
    _cooldownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (cooldownSecondsLeft <= 1) {
        cooldownSecondsLeft = 0;
        timer.cancel();
      } else {
        cooldownSecondsLeft--;
      }
      notifyListeners();
    });
  }

  void _applyQuotaMap(Map<String, dynamic>? raw) {
    if (raw == null || raw.isEmpty) return;
    quotaStatus = CoachQuotaStatus.fromJson(raw);
    if (quotaStatus.isThinkingLimitReached && thinkingForNextMessage) {
      thinkingForNextMessage = false;
    }
    if (quotaStatus.cooldownRemainingMs > 0) {
      final secs = (quotaStatus.cooldownRemainingMs / 1000).ceil();
      if (secs > cooldownSecondsLeft) {
        _startCooldownTimer(secs);
      }
    }
  }

  /// Ensures CoachController is strictly scoped to the currently active account.
  Future<void> syncAccount({
    required String accountKey,
    required AppSettingsSnapshot appSettings,
    bool forceReload = false,
  }) async {
    final normalizedKey = accountKey.trim().isEmpty ? 'guest' : accountKey.trim();
    final accountChanged = normalizedKey != _accountKey;
    final authChanged = _appSettings.authToken != appSettings.authToken ||
        _appSettings.apiBaseUrl != appSettings.apiBaseUrl;
    _appSettings = appSettings;

    if (!accountChanged && !authChanged && _isLoadedForAccount && !forceReload) {
      return;
    }

    final revision = ++_accountRevision;
    isSending = false;
    isLoadingMessages = false;
    isGeneratingPractice = false;
    _accountKey = normalizedKey;
    _quotaTimer?.cancel();
    if (_canUseRemoteAccountCoach) {
      _quotaTimer = Timer.periodic(const Duration(minutes: 5), (_) {
        if (!isSending) unawaited(refreshQuota());
      });
    }
    AudioFeedbackManager.instance.activeAccountKey = normalizedKey;
    _isLoadedForAccount = true;
    activeConversation = null;
    activeMessages = const [];
    conversations = const [];
    quotaStatus = const CoachQuotaStatus();
    _cooldownTimer?.cancel();
    cooldownSecondsLeft = 0;
    thinkingForNextMessage = false;
    errorMessage = null;
    statusMessage = null;
    isLoadingList = true;
    notifyListeners();

    try {
      final local = await _db.listCoachConversations(normalizedKey);
      if (revision != _accountRevision) return;
      conversations = local;
      notifyListeners();

      if (_canUseRemoteAccountCoach) {
        await _syncConversationsFromRemote();
      }
      if (revision == _accountRevision) await refreshQuota();
    } catch (_) {
      // Continue gracefully with local conversation cache
    } finally {
      if (revision == _accountRevision) {
        isLoadingList = false;
        notifyListeners();
      }
    }
  }

  Future<void> refreshQuota() async {
    final revision = _accountRevision;
    final baseUrl = _resolvedCoachBaseUrl;
    if (baseUrl.isEmpty) return;
    try {
      final raw = await _api.getCoachQuota(
        baseUrl,
        token: _managedCoachToken,
        accountKey: accountKey,
      );
      if (revision != _accountRevision) return;
      _applyQuotaMap(raw);
      notifyListeners();
    } catch (_) {
      // Keep last known quota snapshot if offline
    }
  }

  Future<void> _syncConversationsFromRemote() async {
    if (!_canUseRemoteAccountCoach) return;
    final revision = _accountRevision;
    try {
      final remoteList = await _api.listCoachConversations(
        _appSettings.apiBaseUrl,
        _appSettings.authToken,
      );
      if (revision != _accountRevision) return;
      final parsedConvs = remoteList
          .map((m) => CoachConversation.fromMap(m, fallbackAccountKey: _accountKey))
          .toList()
        ..sort((a, b) => b.updatedAtMs.compareTo(a.updatedAtMs));
      conversations = parsedConvs;
      await _db.replaceCoachConversations(_accountKey, parsedConvs);
    } catch (_) {}
  }

  void clearNotices() {
    statusMessage = null;
    errorMessage = null;
    notifyListeners();
  }

  void toggleThinkingForNextMessage([bool? value]) {
    final desired = value ?? !thinkingForNextMessage;
    if (desired && quotaStatus.isThinkingLimitReached) {
      thinkingForNextMessage = false;
      errorMessage =
          'سهمیه «تحلیل عمیق‌تر» امروز تو (${quotaStatus.thinkingDailyLimit} بار در روز) تمام شده؛ اما همچنان می‌توانی در حالت سریع و عادی گفتگو کنی.';
      notifyListeners();
      return;
    }
    thinkingForNextMessage = desired;
    if (!desired && errorMessage != null && errorMessage!.contains('تحلیل عمیق‌تر')) {
      errorMessage = null;
    }
    notifyListeners();
  }

  // =========================================================================
  // CONVERSATION LIST & NAVIGATION
  // =========================================================================
  Future<CoachConversation> createConversation({
    required LanguageCourse course,
    String? title,
    bool contextEnabled = false,
    String cefrLevel = '',
    String unitId = '',
    String lessonId = '',
  }) async {
    final revision = _accountRevision;
    final owner = accountKey;
    clearNotices();
    final now = DateTime.now().millisecondsSinceEpoch;
    final convTitle = (title != null && title.trim().isNotEmpty)
        ? title.trim()
        : 'گفتگو (${course.nameFa})';

    CoachConversation conv;
    if (_canUseRemoteAccountCoach) {
      try {
        final raw = await _api.createCoachConversation(
          _appSettings.apiBaseUrl,
          _appSettings.authToken,
          {
            'courseId': course.id,
            'title': convTitle,
            'contextEnabled': contextEnabled,
            'cefrLevel': cefrLevel,
            'unitId': unitId,
            'lessonId': lessonId,
            'thinkingDefault': thinkingForNextMessage,
          },
        );
        conv = CoachConversation.fromMap(raw, fallbackAccountKey: owner);
      } catch (_) {
        conv = _buildLocalConversation(
          owner: owner,
          now: now,
          courseId: course.id,
          title: convTitle,
          contextEnabled: contextEnabled,
          cefrLevel: cefrLevel,
          unitId: unitId,
          lessonId: lessonId,
        );
      }
    } else {
      conv = _buildLocalConversation(
        owner: owner,
        now: now,
        courseId: course.id,
        title: convTitle,
        contextEnabled: contextEnabled,
        cefrLevel: cefrLevel,
        unitId: unitId,
        lessonId: lessonId,
      );
    }

    if (revision != _accountRevision) return conv;
    await _db.upsertCoachConversation(conv);
    if (revision != _accountRevision) return conv;
    isLoadingMessages = false;
    conversations = [conv, ...conversations.where((c) => c.id != conv.id)];
    activeConversation = conv;
    activeMessages = const [];
    thinkingForNextMessage = conv.thinkingDefault;
    notifyListeners();
    return conv;
  }

  CoachConversation _buildLocalConversation({
    required String owner,
    required int now,
    required String courseId,
    required String title,
    required bool contextEnabled,
    required String cefrLevel,
    required String unitId,
    required String lessonId,
  }) {
    return CoachConversation(
      id: 'local_conv_${now}_${owner.hashCode.abs()}',
      accountKey: owner,
      courseId: courseId,
      title: title,
      contextEnabled: contextEnabled,
      cefrLevel: cefrLevel,
      unitId: unitId,
      lessonId: lessonId,
      thinkingDefault: thinkingForNextMessage,
      createdAtMs: now,
      updatedAtMs: now,
    );
  }

  Future<void> openConversation(String conversationId) async {
    clearNotices();
    final found = conversations.where((c) => c.id == conversationId).toList();
    if (found.isEmpty) return;

    final revision = _accountRevision;
    bool current() => revision == _accountRevision && activeConversation?.id == conversationId;
    activeConversation = found.first;
    activeMessages = const [];
    thinkingForNextMessage = found.first.thinkingDefault;
    isLoadingMessages = true;
    notifyListeners();

    try {
      if (!CurriculumRepository.isCourseLoaded(found.first.courseId)) {
        try {
          await CurriculumRepository.ensureCourseLoaded(found.first.courseId);
        } catch (_) {}
      }
      if (!current()) return;
      final cached = await _db.listCoachMessages(accountKey, conversationId);
      if (!current()) return;
      activeMessages = cached;
      notifyListeners();

      if (_canUseRemoteAccountCoach && !conversationId.startsWith('local_conv_')) {
        final detail = await _api.getCoachConversation(
          _appSettings.apiBaseUrl,
          _appSettings.authToken,
          conversationId,
        );
        if (!current()) return;
        final convRaw = detail['conversation'];
        if (convRaw is Map<String, dynamic>) {
          final syncedConv = CoachConversation.fromMap(convRaw, fallbackAccountKey: accountKey);
          activeConversation = syncedConv;
          await _db.upsertCoachConversation(syncedConv);
          if (!current()) return;
          conversations = [
            syncedConv,
            ...conversations.where((c) => c.id != syncedConv.id),
          ]..sort((a, b) => b.updatedAtMs.compareTo(a.updatedAtMs));
        }
        final msgsRaw = (detail['messages'] as List<dynamic>?) ?? const [];
        final syncedMsgs = msgsRaw
            .whereType<Map<String, dynamic>>()
            .map((m) => CoachChatMessage.fromMap(m, fallbackAccountKey: accountKey))
            .toList();
        activeMessages = syncedMsgs;
        await _db.replaceCoachMessages(accountKey, conversationId, syncedMsgs);
      }
    } catch (_) {
      // Keep local messages if server unreachable
    } finally {
      if (current()) {
        isLoadingMessages = false;
        notifyListeners();
      }
    }
  }

  void closeConversation() {
    isLoadingMessages = false;
    activeConversation = null;
    activeMessages = const [];
    clearNotices();
  }

  Future<void> deleteConversation(String conversationId) async {
    clearNotices();
    final revision = _accountRevision;
    await _db.deleteCoachConversation(accountKey, conversationId);
    if (revision != _accountRevision) return;
    conversations = conversations.where((c) => c.id != conversationId).toList();
    if (activeConversation?.id == conversationId) {
      activeConversation = null;
      isLoadingMessages = false;
      activeMessages = const [];
    }
    notifyListeners();

    if (_canUseRemoteAccountCoach && !conversationId.startsWith('local_conv_')) {
      try {
        await _api.deleteCoachConversation(
          _appSettings.apiBaseUrl,
          _appSettings.authToken,
          conversationId,
        );
      } catch (_) {}
    }
  }

  // =========================================================================
  // OPT-IN CURRICULUM CONTEXT SIDEBAR
  // =========================================================================
  Future<void> updateCurriculumContext({
    required bool contextEnabled,
    String? cefrLevel,
    String? unitId,
    String? lessonId,
  }) async {
    final conv = activeConversation;
    if (conv == null) return;

    final updated = conv.copyWith(
      contextEnabled: contextEnabled,
      cefrLevel: cefrLevel ?? conv.cefrLevel,
      unitId: unitId ?? conv.unitId,
      lessonId: lessonId ?? conv.lessonId,
      updatedAtMs: DateTime.now().millisecondsSinceEpoch,
    );
    activeConversation = updated;
    conversations = [
      updated,
      ...conversations.where((c) => c.id != updated.id),
    ];
    final revision = _accountRevision;
    await _db.upsertCoachConversation(updated);
    if (revision != _accountRevision) return;
    notifyListeners();

    if (_canUseRemoteAccountCoach && !conv.id.startsWith('local_conv_')) {
      try {
        await _api.updateCoachConversation(
          _appSettings.apiBaseUrl,
          _appSettings.authToken,
          conv.id,
          {
            'contextEnabled': updated.contextEnabled,
            'cefrLevel': updated.cefrLevel,
            'unitId': updated.unitId,
            'lessonId': updated.lessonId,
          },
        );
      } catch (_) {}
    }
  }

  // =========================================================================
  // MANAGED KAYA AI (GLM 5.3 FLASH) CHAT WITH MVP LIMITS
  // - Daily quota: 10 messages/day/user (server-authoritative)
  // - Anti-spam: 1 message every 5 seconds + single in-flight lock
  // - Context window: last 10 messages + 3-line learner memory summary
  // - Output tokens: capped on server (450 standard / 500 low-thinking)
  // =========================================================================
  static List<Map<String, String>> buildTrimmedHistoryPayload(
    List<CoachChatMessage> messages, {
    int maxMessages = maxHistoryMessages,
  }) {
    final valid = messages
        .where((m) => (m.role == 'user' || m.role == 'assistant') && m.content.trim().isNotEmpty)
        .toList();
    final sliced = valid.length > maxMessages ? valid.sublist(valid.length - maxMessages) : valid;
    return sliced.map((m) {
      final clean = m.content.trim();
      return {
        'role': m.role,
        'content': clean.length > 650 ? clean.substring(0, 650).trim() : clean,
      };
    }).toList();
  }

  Future<void> sendMessage({
    required String rawText,
    required LanguageCourse course,
    required Map<String, int> completionCounts,
    List<MistakeEntity> mistakes = const [],
    UnifiedLevelPath? unifiedPath,
    Future<void> Function(List<CoachDetectedMistake> detected)? onMistakesDetected,
  }) async {
    final text = rawText.trim();
    if (text.isEmpty || isSending) return;
    if (text.runes.length > maxInputChars) {
      errorMessage = 'حداکثر طول پیام ۱۰۰۰ نویسه است.';
      notifyListeners();
      return;
    }

    if (cooldownSecondsLeft > 0) {
      errorMessage = 'برای جلوگیری از ارسال پیاپی، لطفاً $cooldownSecondsLeft ثانیه صبر کن و دوباره پیام بفرست.';
      notifyListeners();
      return;
    }

    if (quotaStatus.isDailyLimitReached) {
      errorMessage = 'سهمیه امروز تو (${quotaStatus.dailyLimit} پیام در روز) کامل شده است. فردا دوباره سهمیه‌ات شارژ می‌شود!';
      notifyListeners();
      return;
    }

    final revision = _accountRevision;
    isSending = true;
    clearNotices();
    try {
      await _sendTurn(
        revision: revision,
        text: text,
        course: course,
        completionCounts: completionCounts,
        mistakes: mistakes,
        unifiedPath: unifiedPath,
        onMistakesDetected: onMistakesDetected,
      );
    } catch (_) {
      if (revision == _accountRevision) {
        errorMessage = 'ارسال پیام ممکن نشد. دوباره تلاش کن.';
      }
    } finally {
      if (revision == _accountRevision) {
        isSending = false;
        notifyListeners();
      }
    }
  }

  Future<void> _sendTurn({
    required int revision,
    required String text,
    required LanguageCourse course,
    required Map<String, int> completionCounts,
    required List<MistakeEntity> mistakes,
    UnifiedLevelPath? unifiedPath,
    Future<void> Function(List<CoachDetectedMistake> detected)? onMistakesDetected,
  }) async {
    final conv = activeConversation ?? await createConversation(course: course);
    if (revision != _accountRevision || activeConversation?.id != conv.id) return;
    bool current() => revision == _accountRevision && conversations.any((c) => c.id == conv.id);

    final priorMessages = List<CoachChatMessage>.from(activeMessages);
    var useThinking = thinkingForNextMessage;
    if (useThinking && quotaStatus.isThinkingLimitReached) {
      useThinking = false;
      thinkingForNextMessage = false;
    }
    final now = DateTime.now().millisecondsSinceEpoch;
    final requestId = 'req_${now}_${++_requestSeq}_${accountKey.hashCode.abs()}';
    final optimisticUserMsg = CoachChatMessage(
      id: 'u_$now',
      conversationId: conv.id,
      accountKey: accountKey,
      role: 'user',
      content: text,
      thinkingEnabled: useThinking,
      createdAtMs: now,
    );

    activeMessages = [...activeMessages, optimisticUserMsg];
    notifyListeners();

    // Always lock AI prompt, learner summary, and TTS to the conversation's own language
    var effectiveCourse = course;
    if (conv.courseId.trim().isNotEmpty &&
        conv.courseId.trim().toLowerCase() != course.id.trim().toLowerCase()) {
      try {
        effectiveCourse = CurriculumRepository.getCourseIfLoaded(conv.courseId) ??
            await CurriculumRepository.ensureCourseLoaded(conv.courseId);
      } catch (_) {
        effectiveCourse = CurriculumRepository.getCourse(conv.courseId);
      }
    }

    if (!current()) return;
    // 3-line learner memory summary + optional opt-in curriculum sidebar focus
    final learnerSummary = CoachLearnerSummaryBuilder.build3LineSummary(
      course: effectiveCourse,
      completionCounts: completionCounts,
      mistakes: mistakes,
    );
    final contextPrompt = CoachCurriculumContextBuilder.buildContextPrompt(
      course: effectiveCourse,
      conversation: conv,
      completionCounts: completionCounts,
      unifiedPath: unifiedPath,
    );
    final targetLanguage = '${effectiveCourse.nameFa} (${effectiveCourse.nativeName})';

    try {
      // Path A: Signed-in Go backend persisted conversation (Kaya GLM 5.3 Flash)
      if (_canUseRemoteAccountCoach && !conv.id.startsWith('local_conv_')) {
        final res = await _api.sendCoachMessage(
          _appSettings.apiBaseUrl,
          _appSettings.authToken,
          conv.id,
          {
            'requestId': requestId,
            'content': text,
            'thinkingEnabled': useThinking,
            'targetLanguage': targetLanguage,
            'learnerSummary': learnerSummary,
            'contextPrompt': contextPrompt,
          },
          idempotencyKey: requestId,
        );

        if (!current()) return;
        _applyQuotaMap(res['quota'] as Map<String, dynamic>?);
        _startCooldownTimer(quotaStatus.cooldownSeconds);

        final uRaw = res['userMessage'] as Map<String, dynamic>?;
        final aRaw = res['assistantMessage'] as Map<String, dynamic>?;
        final savedUser = uRaw != null
            ? CoachChatMessage.fromMap(uRaw, fallbackAccountKey: accountKey)
            : optimisticUserMsg;
        final rawAssistant = aRaw != null
            ? CoachChatMessage.fromMap(aRaw, fallbackAccountKey: accountKey)
            : CoachChatMessage(
                id: 'a_${DateTime.now().millisecondsSinceEpoch}',
                conversationId: conv.id,
                accountKey: accountKey,
                role: 'assistant',
                content: 'پاسخی دریافت نشد.',
                modelUsed: quotaStatus.model,
                providerUsed: 'kaya_managed',
                createdAtMs: DateTime.now().millisecondsSinceEpoch,
              );
        final serverMistakes = CoachMistakeExtractor.parseServerList(res['detectedMistakes']);
        final fallbackExtracted = CoachMistakeExtractor.extractFromText(rawAssistant.content);
        final cleanAssistantContent = fallbackExtracted.cleanReply.isNotEmpty
            ? fallbackExtracted.cleanReply
            : rawAssistant.content;
        final savedAssistant = cleanAssistantContent == rawAssistant.content
            ? rawAssistant
            : CoachChatMessage(
                id: rawAssistant.id,
                conversationId: rawAssistant.conversationId,
                accountKey: rawAssistant.accountKey,
                role: rawAssistant.role,
                content: cleanAssistantContent,
                thinkingContent: rawAssistant.thinkingContent,
                thinkingEnabled: rawAssistant.thinkingEnabled,
                modelUsed: rawAssistant.modelUsed,
                providerUsed: rawAssistant.providerUsed,
                createdAtMs: rawAssistant.createdAtMs,
              );
        final detectedMistakes = CoachMistakeExtractor.mergeUnique(
          serverMistakes,
          fallbackExtracted.mistakes,
        );

        await _db.upsertCoachMessage(savedUser);
        await _db.upsertCoachMessage(savedAssistant);

        final updatedConv = conv.copyWith(
          title: _maybeAutoTitle(conv, text),
          lastMessage: savedAssistant.content,
          updatedAtMs: savedAssistant.createdAtMs,
        );
        await _db.upsertCoachConversation(updatedConv);
        if (!current()) return;
        conversations = [
          updatedConv,
          ...conversations.where((c) => c.id != updatedConv.id),
        ];

        // Strictly bind UI update to the conversation that originated this request
        if (activeConversation?.id == conv.id) {
          activeConversation = updatedConv;
          activeMessages = [
            ...activeMessages.where((m) => m.id != optimisticUserMsg.id),
            savedUser,
            savedAssistant,
          ];
          _speakFirstLine(savedAssistant.content, effectiveCourse);
        }
        if (detectedMistakes.isNotEmpty && onMistakesDetected != null) {
          try {
            await onMistakesDetected(detectedMistakes);
          } catch (_) {}
        }
        return;
      }

      // Path B: Managed server endpoint (Flutter Web same-origin server or configured server)
      final baseUrl = _resolvedCoachBaseUrl;
      if (baseUrl.isNotEmpty) {
        final trimmedHistory = buildTrimmedHistoryPayload(
          priorMessages,
          maxMessages: quotaStatus.contextWindowMessages,
        );
        final res = await _api.sendManagedCoachChat(
          baseUrl,
          token: _managedCoachToken,
          accountKey: accountKey,
          idempotencyKey: requestId,
          payload: {
            'requestId': requestId,
            'message': text,
            'targetLanguage': targetLanguage,
            'learnerSummary': learnerSummary,
            'contextPrompt': contextPrompt,
            'thinkingEnabled': useThinking,
            'history': trimmedHistory,
          },
        );

        if (!current()) return;
        _applyQuotaMap(res['quota'] as Map<String, dynamic>?);
        final rawReply = ((res['reply'] as String?) ?? '').trim();
        final serverMistakes = CoachMistakeExtractor.parseServerList(res['detectedMistakes']);
        final fallbackExtracted = CoachMistakeExtractor.extractFromText(rawReply);
        final replyText = fallbackExtracted.cleanReply.trim();
        if (replyText.isEmpty) {
          if (activeConversation?.id == conv.id) {
            activeMessages = activeMessages.where((m) => m.id != optimisticUserMsg.id).toList();
          }
          errorMessage = 'پاسخی از مربی هوشمند دریافت نشد؛ لطفاً دوباره تلاش کن.';
          return;
        }
        _startCooldownTimer(quotaStatus.cooldownSeconds);

        await _commitLocalTurn(
          conv: conv,
          userMsg: optimisticUserMsg,
          replyText: replyText,
          thinkingText: (res['thinkingContent'] as String?) ?? '',
          thinkingEnabled: useThinking,
          providerId: (res['providerUsed'] as String?) ?? 'kaya_managed',
          modelId: (res['modelUsed'] as String?) ?? quotaStatus.model,
          course: effectiveCourse,
        );
        if (!current()) return;

        final detectedMistakes = CoachMistakeExtractor.mergeUnique(
          serverMistakes,
          fallbackExtracted.mistakes,
        );
        if (detectedMistakes.isNotEmpty && onMistakesDetected != null) {
          try {
            await onMistakesDetected(detectedMistakes);
          } catch (_) {}
        }
        return;
      }

      // Path C: Offline device with no backend server configured
      if (activeConversation?.id == conv.id) {
        activeMessages = activeMessages.where((m) => m.id != optimisticUserMsg.id).toList();
      }
      errorMessage = 'برای گفتگو با مربی هوشمند اُرا، اتصال به سرور مِسترا لازم است. لطفاً اینترنت خود را بررسی کن.';
    } on PolandApiException catch (e) {
      if (!current()) return;
      if (activeConversation?.id == conv.id) {
        activeMessages = activeMessages.where((m) => m.id != optimisticUserMsg.id).toList();
      }
      _applyQuotaMap(e.quota);
      if (e.code == 'THINKING_QUOTA_EXCEEDED') {
        thinkingForNextMessage = false;
      }
      if (e.statusCode == 429 && (e.retryAfterSeconds ?? 0) > 0) {
        _startCooldownTimer(e.retryAfterSeconds!);
      }
      errorMessage = e.message;
    } catch (_) {
      if (!current()) return;
      if (activeConversation?.id == conv.id) {
        activeMessages = activeMessages.where((m) => m.id != optimisticUserMsg.id).toList();
      }
      errorMessage = 'ارتباط با سرور مربی هوشمند برقرار نشد. لطفاً لحظه‌ای بعد دوباره تلاش کن.';
    }
  }

  Future<void> _commitLocalTurn({
    required CoachConversation conv,
    required CoachChatMessage userMsg,
    required String replyText,
    required String thinkingText,
    required bool thinkingEnabled,
    required String providerId,
    required String modelId,
    required LanguageCourse course,
  }) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    final revision = _accountRevision;
    final assistantMsg = CoachChatMessage(
      id: 'a_$now',
      conversationId: conv.id,
      accountKey: accountKey,
      role: 'assistant',
      content: replyText.isEmpty ? 'پاسخی دریافت نشد.' : replyText,
      thinkingContent: thinkingText,
      thinkingEnabled: thinkingEnabled,
      providerUsed: providerId,
      modelUsed: modelId,
      createdAtMs: now,
    );

    await _db.upsertCoachMessage(userMsg);
    await _db.upsertCoachMessage(assistantMsg);

    final updatedConv = conv.copyWith(
      title: _maybeAutoTitle(conv, userMsg.content),
      lastMessage: assistantMsg.content,
      updatedAtMs: now,
    );
    await _db.upsertCoachConversation(updatedConv);
    if (revision != _accountRevision) return;
    conversations = [
      updatedConv,
      ...conversations.where((c) => c.id != updatedConv.id),
    ];

    if (activeConversation?.id == conv.id) {
      activeConversation = updatedConv;
      activeMessages = [...activeMessages, assistantMsg];
      _speakFirstLine(assistantMsg.content, course);
    }
  }

  String _maybeAutoTitle(CoachConversation conv, String firstUserMessage) {
    final isDefaultTitle =
        conv.title.startsWith('گفتگو (') || conv.title == 'گفتگوی جدید';
    if (!isDefaultTitle) return conv.title;
    final clean = firstUserMessage.replaceAll('\n', ' ').trim();
    if (clean.length <= 36) return clean;
    return '${clean.substring(0, 36)}…';
  }

  void _speakFirstLine(String text, LanguageCourse course) {
    final cleaned = text
        .replaceAll('***', '')
        .replaceAll('**', '')
        .replaceAll('__', '')
        .replaceAll('`', '')
        .replaceAll(RegExp(r'^\s{0,3}#{1,6}\s+', multiLine: true), '')
        .replaceAll(RegExp(r'^\s*>\s?', multiLine: true), '')
        .replaceAll(RegExp(r'^\s*[-*•]\s+', multiLine: true), '')
        .replaceAllMapped(RegExp(r'\*([^\*\n]+?)\*'), (m) => m.group(1) ?? '');
    final firstLine = cleaned
        .split('\n')
        .map((l) => l.trim())
        .firstWhere((l) => l.isNotEmpty, orElse: () => '');
    if (firstLine.isNotEmpty) {
      AudioFeedbackManager.instance.speak(
        firstLine,
        languageTag: course.ttsLanguageTag,
        isAuto: true,
      );
    }
  }

  Future<List<Exercise>> generatePractice({
    required LanguageCourse course,
    required String topic,
    required String level,
  }) async {
    final revision = _accountRevision;
    isGeneratingPractice = true;
    notifyListeners();
    try {
      final result = await _ai.generateCustomPractice(
        courseId: course.id,
        targetLanguageNameFa: course.nameFa,
        topic: topic.trim().isEmpty ? 'مکالمه روزمره' : topic.trim(),
        level: level,
      );
      return revision == _accountRevision ? result : const [];
    } finally {
      if (revision == _accountRevision) {
        isGeneratingPractice = false;
        notifyListeners();
      }
    }
  }
}
