import 'dart:async';
import 'package:flutter/foundation.dart';
import '../data/local/app_preferences.dart';
import '../data/local/poland_database.dart';
import '../data/models/coach_models.dart';
import '../data/models/models.dart';
import '../data/remote/ai_repository.dart';
import '../data/remote/byok_ai_client.dart';
import '../data/remote/poland_api_service.dart';
import '../system/audio_feedback_manager.dart';

class CoachController extends ChangeNotifier {
  CoachController({
    PolandDatabase? db,
    PolandApiClient? api,
    ByokAiClient? byokClient,
    AiRepository? aiRepository,
  })  : _db = db ?? PolandDatabase.instance,
        _api = api ?? PolandApiClient(),
        _byok = byokClient ?? ByokAiClient(),
        _ai = aiRepository ?? AiRepository();

  final PolandDatabase _db;
  final PolandApiClient _api;
  final ByokAiClient _byok;
  final AiRepository _ai;

  String _accountKey = '';
  AppSettingsSnapshot _appSettings = const AppSettingsSnapshot();
  bool _isLoadedForAccount = false;

  CoachUserSettings userSettings = CoachUserSettings.defaults();
  List<CoachConversation> conversations = const [];
  CoachConversation? activeConversation;
  List<CoachChatMessage> activeMessages = const [];

  bool isLoadingList = false;
  bool isLoadingMessages = false;
  bool isSending = false;
  bool isAnalyzingModels = false;
  bool isSavingSettings = false;
  bool isGeneratingPractice = false;

  /// Per-message thinking toggle inside active chat.
  bool thinkingForNextMessage = false;

  String? statusMessage;
  String? errorMessage;
  bool lastErrorWasModelUnavailable = false;

  String get accountKey => _accountKey.isEmpty ? 'guest' : _accountKey;

  bool get _canUseRemoteCoach =>
      _appSettings.isSignedIn &&
      _appSettings.isServerConfigured &&
      _appSettings.authToken.trim().isNotEmpty;

  /// Ensures CoachController is strictly scoped to the currently active account.
  /// Switching accounts clears all in-memory conversations/messages/settings and reloads.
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

    _accountKey = normalizedKey;
    AudioFeedbackManager.instance.activeAccountKey = normalizedKey;
    _isLoadedForAccount = true;
    activeConversation = null;
    activeMessages = const [];
    conversations = const [];
    userSettings = CoachUserSettings.defaults();
    thinkingForNextMessage = false;
    errorMessage = null;
    statusMessage = null;
    lastErrorWasModelUnavailable = false;
    isLoadingList = true;
    notifyListeners();

    try {
      // 1. Load locally cached per-account data first for instant display
      userSettings = await _db.getCoachSettings(_accountKey);
      conversations = await _db.listCoachConversations(_accountKey);
      notifyListeners();

      // 2. If signed in to Go backend, hydrate authoritative remote settings & conversations
      if (_canUseRemoteCoach) {
        await _syncFromRemote();
      }
    } catch (_) {
      // Offline mode continues cleanly with local per-account DB
    } finally {
      isLoadingList = false;
      notifyListeners();
    }
  }

  Future<void> _syncFromRemote() async {
    if (!_canUseRemoteCoach) return;
    try {
      final remoteSettingsJson = await _api.getCoachSettings(
        _appSettings.apiBaseUrl,
        _appSettings.authToken,
      );
      final parsedRemote = CoachUserSettings.fromJson(remoteSettingsJson);
      userSettings = _mergeLocalKeysIntoRemoteSettings(userSettings, parsedRemote);
      await _db.saveCoachSettings(_accountKey, userSettings);
    } catch (_) {}

    try {
      final remoteList = await _api.listCoachConversations(
        _appSettings.apiBaseUrl,
        _appSettings.authToken,
      );
      final parsedConvs = remoteList
          .map((m) => CoachConversation.fromMap(m, fallbackAccountKey: _accountKey))
          .toList()
        ..sort((a, b) => b.updatedAtMs.compareTo(a.updatedAtMs));
      conversations = parsedConvs;
      await _db.replaceCoachConversations(_accountKey, parsedConvs);
    } catch (_) {}
  }

  CoachUserSettings _mergeLocalKeysIntoRemoteSettings(
    CoachUserSettings local,
    CoachUserSettings remote,
  ) {
    final mergedProviders = <AiProviderType, CoachProviderConfig>{};
    for (final p in AiProviderType.values) {
      final l = local.configFor(p);
      final r = remote.configFor(p);
      mergedProviders[p] = r.copyWith(
        localApiKey: r.hasApiKey ? l.localApiKey : '',
      );
    }
    return remote.copyWith(providers: mergedProviders);
  }

  void clearNotices() {
    statusMessage = null;
    errorMessage = null;
    lastErrorWasModelUnavailable = false;
    notifyListeners();
  }

  void toggleThinkingForNextMessage([bool? value]) {
    thinkingForNextMessage = value ?? !thinkingForNextMessage;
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
    clearNotices();
    final now = DateTime.now().millisecondsSinceEpoch;
    final convTitle = (title != null && title.trim().isNotEmpty)
        ? title.trim()
        : 'گفتگو (${course.nameFa})';

    CoachConversation conv;
    if (_canUseRemoteCoach) {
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
        conv = CoachConversation.fromMap(raw, fallbackAccountKey: accountKey);
      } catch (_) {
        conv = CoachConversation(
          id: 'local_conv_${now}_${accountKey.hashCode.abs()}',
          accountKey: accountKey,
          courseId: course.id,
          title: convTitle,
          contextEnabled: contextEnabled,
          cefrLevel: cefrLevel,
          unitId: unitId,
          lessonId: lessonId,
          thinkingDefault: thinkingForNextMessage,
          createdAtMs: now,
          updatedAtMs: now,
        );
      }
    } else {
      conv = CoachConversation(
        id: 'local_conv_${now}_${accountKey.hashCode.abs()}',
        accountKey: accountKey,
        courseId: course.id,
        title: convTitle,
        contextEnabled: contextEnabled,
        cefrLevel: cefrLevel,
        unitId: unitId,
        lessonId: lessonId,
        thinkingDefault: thinkingForNextMessage,
        createdAtMs: now,
        updatedAtMs: now,
      );
    }

    await _db.upsertCoachConversation(conv);
    conversations = [conv, ...conversations.where((c) => c.id != conv.id)];
    activeConversation = conv;
    activeMessages = const [];
    thinkingForNextMessage = conv.thinkingDefault;
    notifyListeners();
    return conv;
  }

  Future<void> openConversation(String conversationId) async {
    clearNotices();
    final found = conversations.where((c) => c.id == conversationId).toList();
    if (found.isEmpty) return;

    activeConversation = found.first;
    thinkingForNextMessage = found.first.thinkingDefault;
    isLoadingMessages = true;
    notifyListeners();

    try {
      activeMessages = await _db.listCoachMessages(accountKey, conversationId);
      notifyListeners();

      if (_canUseRemoteCoach && !conversationId.startsWith('local_conv_')) {
        final detail = await _api.getCoachConversation(
          _appSettings.apiBaseUrl,
          _appSettings.authToken,
          conversationId,
        );
        final convRaw = detail['conversation'];
        if (convRaw is Map<String, dynamic>) {
          final syncedConv = CoachConversation.fromMap(convRaw, fallbackAccountKey: accountKey);
          activeConversation = syncedConv;
          await _db.upsertCoachConversation(syncedConv);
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
      isLoadingMessages = false;
      notifyListeners();
    }
  }

  void closeConversation() {
    activeConversation = null;
    activeMessages = const [];
    clearNotices();
  }

  Future<void> deleteConversation(String conversationId) async {
    clearNotices();
    await _db.deleteCoachConversation(accountKey, conversationId);
    conversations = conversations.where((c) => c.id != conversationId).toList();
    if (activeConversation?.id == conversationId) {
      activeConversation = null;
      activeMessages = const [];
    }
    notifyListeners();

    if (_canUseRemoteCoach && !conversationId.startsWith('local_conv_')) {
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
    await _db.upsertCoachConversation(updated);
    notifyListeners();

    if (_canUseRemoteCoach && !conv.id.startsWith('local_conv_')) {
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
  // PER-USER MULTI-PROVIDER BYOK SETTINGS & ONE-TIME MODEL ANALYSIS
  // =========================================================================
  Future<void> selectActiveProvider(AiProviderType provider) async {
    clearNotices();
    userSettings = userSettings.copyWith(activeProvider: provider);
    await _db.saveCoachSettings(accountKey, userSettings);
    notifyListeners();

    if (_canUseRemoteCoach) {
      isSavingSettings = true;
      notifyListeners();
      try {
        final res = await _api.updateCoachSettings(
          _appSettings.apiBaseUrl,
          _appSettings.authToken,
          {'activeProvider': provider.id},
        );
        userSettings = _mergeLocalKeysIntoRemoteSettings(
          userSettings,
          CoachUserSettings.fromJson(res),
        );
        await _db.saveCoachSettings(accountKey, userSettings);
      } catch (_) {} finally {
        isSavingSettings = false;
        notifyListeners();
      }
    }
  }

  Future<void> selectModelForProvider(AiProviderType provider, String modelId) async {
    clearNotices();
    final cfg = userSettings.configFor(provider);
    if (cfg.isModelMarkedUnavailable(modelId)) {
      errorMessage = 'این مدل قبلاً روی این API ناموجود گزارش شده است. مدل دیگری انتخاب کنید.';
      notifyListeners();
      return;
    }

    userSettings = userSettings
        .copyWith(activeProvider: provider)
        .withProviderConfig(cfg.copyWith(selectedModel: modelId));
    await _db.saveCoachSettings(accountKey, userSettings);
    notifyListeners();

    if (_canUseRemoteCoach) {
      try {
        final res = await _api.updateCoachSettings(
          _appSettings.apiBaseUrl,
          _appSettings.authToken,
          {
            'activeProvider': provider.id,
            'provider': provider.id,
            'selectedModel': modelId,
          },
        );
        userSettings = _mergeLocalKeysIntoRemoteSettings(
          userSettings,
          CoachUserSettings.fromJson(res),
        );
        await _db.saveCoachSettings(accountKey, userSettings);
        notifyListeners();
      } catch (_) {}
    }
  }

  /// One-time analysis of models available for this user's API key on the selected provider.
  /// Saves the key (encrypted on backend when signed in, or locally for direct BYOK) and caches the models.
  Future<bool> analyzeAndSaveProviderKey({
    required AiProviderType provider,
    String? apiKey,
  }) async {
    if (!provider.requiresKey) return true;
    clearNotices();
    final trimmedKey = (apiKey ?? '').trim();
    final existingCfg = userSettings.configFor(provider);
    final keyToUse = trimmedKey.isNotEmpty ? trimmedKey : existingCfg.localApiKey;

    if (keyToUse.isEmpty && !(_canUseRemoteCoach && existingCfg.hasApiKey)) {
      errorMessage = 'لطفاً ابتدا کلید API مربوط به ${provider.labelFa} را وارد کنید.';
      notifyListeners();
      return false;
    }

    isAnalyzingModels = true;
    notifyListeners();

    try {
      if (_canUseRemoteCoach) {
        final res = await _api.analyzeCoachProvider(
          _appSettings.apiBaseUrl,
          _appSettings.authToken,
          provider: provider.id,
          apiKey: trimmedKey.isNotEmpty ? trimmedKey : null,
        );
        final remoteSettings = CoachUserSettings.fromJson(res);
        final remoteCfg = remoteSettings.configFor(provider);
        userSettings = _mergeLocalKeysIntoRemoteSettings(userSettings, remoteSettings)
            .copyWith(activeProvider: provider)
            .withProviderConfig(
              remoteCfg.copyWith(
                localApiKey: trimmedKey.isNotEmpty ? trimmedKey : existingCfg.localApiKey,
              ),
            );
        await _db.saveCoachSettings(accountKey, userSettings);
        // Also persist active provider on server
        try {
          await _api.updateCoachSettings(
            _appSettings.apiBaseUrl,
            _appSettings.authToken,
            {'activeProvider': provider.id},
          );
        } catch (_) {}

        final count = userSettings.configFor(provider).availableModels.length;
        statusMessage = 'آنالیز انجام شد: $count مدل در دسترس برای ${provider.labelFa} شناسایی شد.';
        return true;
      }

      // Direct local BYOK discovery (guest / offline mode)
      final models = await _byok.analyzeAvailableModels(
        provider: provider,
        apiKey: keyToUse,
      );
      final chosenModel = models.any((m) => m.id == existingCfg.selectedModel)
          ? existingCfg.selectedModel
          : models.first.id;
      final updatedCfg = existingCfg.copyWith(
        localApiKey: keyToUse,
        hasApiKey: true,
        keyHint: ByokAiClient.maskKeyHint(keyToUse),
        selectedModel: chosenModel,
        availableModels: models,
        unavailableModels: const [],
        lastAnalyzedAtMs: DateTime.now().millisecondsSinceEpoch,
      );
      userSettings = userSettings
          .copyWith(activeProvider: provider)
          .withProviderConfig(updatedCfg);
      await _db.saveCoachSettings(accountKey, userSettings);
      statusMessage = 'آنالیز انجام شد: ${models.length} مدل در دسترس برای ${provider.labelFa} شناسایی شد.';
      return true;
    } catch (e) {
      errorMessage = e.toString().replaceFirst('Exception: ', '');
      return false;
    } finally {
      isAnalyzingModels = false;
      notifyListeners();
    }
  }

  Future<void> clearProviderKey(AiProviderType provider) async {
    clearNotices();
    final resetCfg = CoachProviderConfig(provider: provider);
    final nextActive =
        userSettings.activeProvider == provider ? AiProviderType.polandDefault : userSettings.activeProvider;
    userSettings = userSettings.copyWith(activeProvider: nextActive).withProviderConfig(resetCfg);
    await _db.saveCoachSettings(accountKey, userSettings);
    notifyListeners();

    if (_canUseRemoteCoach) {
      try {
        final res = await _api.updateCoachSettings(
          _appSettings.apiBaseUrl,
          _appSettings.authToken,
          {
            'activeProvider': nextActive.id,
            'provider': provider.id,
            'clearApiKey': true,
          },
        );
        userSettings = _mergeLocalKeysIntoRemoteSettings(
          userSettings,
          CoachUserSettings.fromJson(res),
        );
        await _db.saveCoachSettings(accountKey, userSettings);
        notifyListeners();
      } catch (_) {}
    }
    statusMessage = 'کلید API برای ${provider.labelFa} حذف شد.';
    notifyListeners();
  }

  // =========================================================================
  // SENDING CHAT MESSAGES (PER-MESSAGE THINKING + ERROR-ONLY MODEL INVALIDATION)
  // =========================================================================
  Future<void> sendMessage({
    required String rawText,
    required LanguageCourse course,
    required Map<String, int> completionCounts,
  }) async {
    final text = rawText.trim();
    if (text.isEmpty || isSending) return;

    clearNotices();
    var conv = activeConversation;
    if (conv == null) {
      conv = await createConversation(course: course);
    }

    final useThinking = thinkingForNextMessage;
    final now = DateTime.now().millisecondsSinceEpoch;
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
    isSending = true;
    notifyListeners();

    // Build opt-in curriculum context ONLY if user opened the sidebar and enabled it
    final contextPrompt = CoachCurriculumContextBuilder.buildContextPrompt(
      course: course,
      conversation: conv,
      completionCounts: completionCounts,
    );

    try {
      // Path A: Signed in & connected to Go backend (handles BYOK encrypted key or default server key)
      if (_canUseRemoteCoach && !conv.id.startsWith('local_conv_')) {
        final res = await _api.sendCoachMessage(
          _appSettings.apiBaseUrl,
          _appSettings.authToken,
          conv.id,
          {
            'content': text,
            'thinkingEnabled': useThinking,
            'targetLanguage': '${course.nameFa} (${course.nativeName})',
            'contextPrompt': contextPrompt,
          },
        );

        final uRaw = res['userMessage'] as Map<String, dynamic>?;
        final aRaw = res['assistantMessage'] as Map<String, dynamic>?;
        final savedUser = uRaw != null
            ? CoachChatMessage.fromMap(uRaw, fallbackAccountKey: accountKey)
            : optimisticUserMsg;
        final savedAssistant = aRaw != null
            ? CoachChatMessage.fromMap(aRaw, fallbackAccountKey: accountKey)
            : CoachChatMessage(
                id: 'a_${DateTime.now().millisecondsSinceEpoch}',
                conversationId: conv.id,
                accountKey: accountKey,
                role: 'assistant',
                content: 'پاسخی دریافت نشد.',
                createdAtMs: DateTime.now().millisecondsSinceEpoch,
              );

        activeMessages = [
          ...activeMessages.where((m) => m.id != optimisticUserMsg.id),
          savedUser,
          savedAssistant,
        ];
        await _db.upsertCoachMessage(savedUser);
        await _db.upsertCoachMessage(savedAssistant);

        final newTitle = _maybeAutoTitle(conv, text);
        final updatedConv = conv.copyWith(
          title: newTitle,
          lastMessage: savedAssistant.content,
          updatedAtMs: savedAssistant.createdAtMs,
        );
        activeConversation = updatedConv;
        await _db.upsertCoachConversation(updatedConv);
        conversations = [
          updatedConv,
          ...conversations.where((c) => c.id != updatedConv.id),
        ];
        _speakFirstLine(savedAssistant.content, course);
        return;
      }

      // Path B: Direct BYOK provider configured locally
      final activeProvider = userSettings.activeProvider;
      final providerCfg = userSettings.configFor(activeProvider);
      if (activeProvider.requiresKey && providerCfg.localApiKey.trim().isNotEmpty) {
        final systemPrompt = _buildDirectSystemPrompt(
          course: course,
          contextPrompt: contextPrompt,
        );
        final turns = activeMessages.length > 20
            ? activeMessages.sublist(activeMessages.length - 20)
            : activeMessages;

        final result = await _byok.sendChat(
          provider: activeProvider,
          apiKey: providerCfg.localApiKey,
          modelId: providerCfg.selectedModel,
          systemPrompt: systemPrompt,
          turns: turns,
          thinkingEnabled: useThinking,
        );

        await _commitLocalTurn(
          conv: conv,
          userMsg: optimisticUserMsg,
          replyText: result.content,
          thinkingText: result.thinkingContent,
          thinkingEnabled: useThinking,
          providerId: activeProvider.id,
          modelId: providerCfg.selectedModel,
          course: course,
        );
        return;
      }

      // Path C: Offline / guest fallback via Poland coach helper
      final offlineReply = _buildOfflineCoachReply(
        userText: text,
        course: course,
        conversation: conv,
        contextPrompt: contextPrompt,
        thinkingEnabled: useThinking,
      );
      await _commitLocalTurn(
        conv: conv,
        userMsg: optimisticUserMsg,
        replyText: offlineReply.content,
        thinkingText: offlineReply.thinkingContent,
        thinkingEnabled: useThinking,
        providerId: AiProviderType.polandDefault.id,
        modelId: 'poland-offline-coach',
        course: course,
      );
    } on PolandApiException catch (e) {
      // Remove optimistic message on failure so user can retry or switch models cleanly
      activeMessages = activeMessages.where((m) => m.id != optimisticUserMsg.id).toList();
      if (e.modelUnavailable) {
        lastErrorWasModelUnavailable = true;
        final pType = AiProviderType.fromId(e.provider ?? userSettings.activeProvider.id);
        final badModel = e.model ?? userSettings.configFor(pType).selectedModel;
        await _markModelUnavailableLocally(pType, badModel);
        errorMessage = e.message.isNotEmpty
            ? e.message
            : 'این مدل ($badModel) دیگر برای این کلید API در دسترس نیست. لطفاً مدل دیگری انتخاب کنید.';
      } else {
        errorMessage = e.message;
      }
    } on ModelUnavailableException catch (e) {
      activeMessages = activeMessages.where((m) => m.id != optimisticUserMsg.id).toList();
      lastErrorWasModelUnavailable = true;
      await _markModelUnavailableLocally(e.provider, e.modelId);
      errorMessage = e.message;
    } catch (e) {
      activeMessages = activeMessages.where((m) => m.id != optimisticUserMsg.id).toList();
      errorMessage = e.toString().replaceFirst('Exception: ', '');
    } finally {
      isSending = false;
      notifyListeners();
    }
  }

  Future<void> _markModelUnavailableLocally(AiProviderType provider, String modelId) async {
    if (modelId.trim().isEmpty) return;
    final cfg = userSettings.configFor(provider);
    final nextUnavail = <String>{...cfg.unavailableModels, modelId}.toList();
    final nextModels = cfg.availableModels
        .map((m) => m.id == modelId ? m.copyWith(unavailable: true) : m)
        .toList();
    final updatedCfg = cfg.copyWith(
      availableModels: nextModels,
      unavailableModels: nextUnavail,
    );
    userSettings = userSettings.withProviderConfig(updatedCfg);
    await _db.saveCoachSettings(accountKey, userSettings);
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

    activeMessages = [...activeMessages, assistantMsg];
    await _db.upsertCoachMessage(userMsg);
    await _db.upsertCoachMessage(assistantMsg);

    final updatedConv = conv.copyWith(
      title: _maybeAutoTitle(conv, userMsg.content),
      lastMessage: assistantMsg.content,
      updatedAtMs: now,
    );
    activeConversation = updatedConv;
    await _db.upsertCoachConversation(updatedConv);
    conversations = [
      updatedConv,
      ...conversations.where((c) => c.id != updatedConv.id),
    ];
    _speakFirstLine(assistantMsg.content, course);
  }

  String _maybeAutoTitle(CoachConversation conv, String firstUserMessage) {
    final isDefaultTitle =
        conv.title.startsWith('گفتگو (') || conv.title == 'گفتگوی جدید';
    if (!isDefaultTitle) return conv.title;
    final clean = firstUserMessage.replaceAll('\n', ' ').trim();
    if (clean.length <= 36) return clean;
    return '${clean.substring(0, 36)}…';
  }

  String _buildDirectSystemPrompt({
    required LanguageCourse course,
    required String contextPrompt,
  }) {
    final buf = StringBuffer()
      ..writeln('You are Panda (پاندا), a warm, expert AI language coach for Persian-speaking learners in the Poland app.')
      ..writeln('Target language: ${course.nameFa} (${course.nativeName}).')
      ..writeln('Reply concisely with a natural target-language response first, followed by a brief Persian translation and any helpful grammar/pronunciation tip.');
    if (contextPrompt.isNotEmpty) {
      buf
        ..writeln()
        ..writeln('ACTIVE CURRICULUM CONTEXT (explicitly selected by the learner in the sidebar):')
        ..writeln(contextPrompt)
        ..writeln('Strictly tailor your vocabulary, grammar, questions, and feedback to this selected CEFR level, unit, lesson, and the learner\'s progress.');
    }
    return buf.toString();
  }

  ByokChatResult _buildOfflineCoachReply({
    required String userText,
    required LanguageCourse course,
    required CoachConversation conversation,
    required String contextPrompt,
    required bool thinkingEnabled,
  }) {
    final badge = CoachCurriculumContextBuilder.summarizeBadge(
      course: course,
      conversation: conversation,
    );
    final thinking = thinkingEnabled
        ? (badge.isNotEmpty
            ? 'بررسی پیام زبان‌آموز در چارچوب $badge برای زبان ${course.nameFa} و آماده‌سازی پاسخ تمرینی.'
            : 'تحلیل پیام کاربر برای زبان ${course.nameFa} و تنظیم پاسخ آموزشی کوتاه به فارسی و زبان مقصد.')
        : '';

    if (badge.isNotEmpty) {
      return ByokChatResult(
        thinkingContent: thinking,
        content:
            'عالیه! 🐼 الان تمرکزمون دقیقاً روی «$badge» در زبان ${course.nameFa} هست.\n'
            'پیامت («$userText») دریافت شد. برای پاسخ زنده و هوشمندتر، می‌تونی از دکمه تنظیمات بالا کلید API اختصاصی خودت (Google AI Studio، OpenRouter، OpenCode، Claude یا OpenAI) رو وصل کنی یا به سرور پولند وارد بشی.',
      );
    }

    return ByokChatResult(
      thinkingContent: thinking,
      content:
          'آفرین! 🐼 پیامت («$userText») برای تمرین زبان ${course.nameFa} ثبت شد.\n'
          'برای مکالمه زنده با هوش مصنوعی، از بخش «تنظیمات API» در بالای صفحه کلید اختصاصی خودت را اضافه و آنالیز کن یا به حساب کاربری سرور متصل شو.',
    );
  }

  void _speakFirstLine(String text, LanguageCourse course) {
    final firstLine = text.split('\n').first.trim();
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
    isGeneratingPractice = true;
    notifyListeners();
    try {
      return await _ai.generateCustomPractice(
        courseId: course.id,
        targetLanguageNameFa: course.nameFa,
        topic: topic.trim().isEmpty ? 'مکالمه روزمره' : topic.trim(),
        level: level,
      );
    } finally {
      isGeneratingPractice = false;
      notifyListeners();
    }
  }
}
