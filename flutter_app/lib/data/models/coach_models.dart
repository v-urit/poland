import '../curriculum/cefr_vocab_bank_repository.dart';
import '../curriculum/dynamic_vocab_path_builder.dart';
import '../local/poland_entities.dart';
import 'models.dart';

/// Supported AI providers for Smart Coach (each user can connect their own API key).
enum AiProviderType {
  polandDefault(
    id: 'poland_default',
    labelFa: 'سرور مِسترا (پیش‌فرض)',
    shortLabel: 'سرور مِسترا',
    requiresKey: false,
    keyPlaceholder: '',
  ),
  googleAiStudio(
    id: 'google_ai_studio',
    labelFa: 'Google AI Studio',
    shortLabel: 'Google AI',
    requiresKey: true,
    keyPlaceholder: 'AIzaSy...',
  ),
  openRouter(
    id: 'openrouter',
    labelFa: 'OpenRouter',
    shortLabel: 'OpenRouter',
    requiresKey: true,
    keyPlaceholder: 'sk-or-v1-...',
  ),
  openCode(
    id: 'opencode',
    labelFa: 'OpenCode',
    shortLabel: 'OpenCode',
    requiresKey: true,
    keyPlaceholder: 'oc-...',
  ),
  claude(
    id: 'claude',
    labelFa: 'Claude (Anthropic)',
    shortLabel: 'Claude',
    requiresKey: true,
    keyPlaceholder: 'sk-ant-...',
  ),
  openAi(
    id: 'openai',
    labelFa: 'OpenAI',
    shortLabel: 'OpenAI',
    requiresKey: true,
    keyPlaceholder: 'sk-...',
  );

  final String id;
  final String labelFa;
  final String shortLabel;
  final bool requiresKey;
  final String keyPlaceholder;

  const AiProviderType({
    required this.id,
    required this.labelFa,
    required this.shortLabel,
    required this.requiresKey,
    required this.keyPlaceholder,
  });

  static AiProviderType fromId(String? raw) {
    final norm = (raw ?? '').trim().toLowerCase();
    for (final p in AiProviderType.values) {
      if (p.id == norm) return p;
    }
    return AiProviderType.polandDefault;
  }
}

class CoachModelOption {
  final String id;
  final String displayName;
  final bool unavailable;

  const CoachModelOption({
    required this.id,
    required this.displayName,
    this.unavailable = false,
  });

  CoachModelOption copyWith({bool? unavailable}) => CoachModelOption(
        id: id,
        displayName: displayName,
        unavailable: unavailable ?? this.unavailable,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'displayName': displayName,
        'unavailable': unavailable,
      };

  factory CoachModelOption.fromJson(Map<String, dynamic> j) => CoachModelOption(
        id: (j['id'] as String?) ?? '',
        displayName: (j['displayName'] as String?) ?? ((j['id'] as String?) ?? ''),
        unavailable: (j['unavailable'] as bool?) ?? false,
      );
}

class CoachProviderConfig {
  final AiProviderType provider;
  final String localApiKey; // Kept locally only when running in offline/direct BYOK mode
  final bool hasApiKey;
  final String keyHint;
  final String selectedModel;
  final List<CoachModelOption> availableModels;
  final List<String> unavailableModels;
  final int lastAnalyzedAtMs;

  const CoachProviderConfig({
    required this.provider,
    this.localApiKey = '',
    this.hasApiKey = false,
    this.keyHint = '',
    this.selectedModel = '',
    this.availableModels = const [],
    this.unavailableModels = const [],
    this.lastAnalyzedAtMs = 0,
  });

  bool get isConfigured => !provider.requiresKey || hasApiKey || localApiKey.trim().isNotEmpty;

  bool isModelMarkedUnavailable(String modelId) => unavailableModels.contains(modelId);

  CoachProviderConfig copyWith({
    String? localApiKey,
    bool? hasApiKey,
    String? keyHint,
    String? selectedModel,
    List<CoachModelOption>? availableModels,
    List<String>? unavailableModels,
    int? lastAnalyzedAtMs,
  }) {
    return CoachProviderConfig(
      provider: provider,
      localApiKey: localApiKey ?? this.localApiKey,
      hasApiKey: hasApiKey ?? this.hasApiKey,
      keyHint: keyHint ?? this.keyHint,
      selectedModel: selectedModel ?? this.selectedModel,
      availableModels: availableModels ?? this.availableModels,
      unavailableModels: unavailableModels ?? this.unavailableModels,
      lastAnalyzedAtMs: lastAnalyzedAtMs ?? this.lastAnalyzedAtMs,
    );
  }

  Map<String, dynamic> toJson() => {
        'provider': provider.id,
        'localApiKey': localApiKey,
        'hasApiKey': hasApiKey,
        'keyHint': keyHint,
        'selectedModel': selectedModel,
        'availableModels': availableModels.map((m) => m.toJson()).toList(),
        'unavailableModels': unavailableModels,
        'lastAnalyzedAtMs': lastAnalyzedAtMs,
      };

  factory CoachProviderConfig.fromJson(Map<String, dynamic> j, {AiProviderType? fallbackProvider}) {
    final p = fallbackProvider ?? AiProviderType.fromId(j['provider'] as String?);
    final unavail = ((j['unavailableModels'] as List<dynamic>?) ?? const [])
        .map((e) => e.toString())
        .toList();
    final unavailSet = unavail.toSet();
    final models = ((j['availableModels'] as List<dynamic>?) ?? const [])
        .whereType<Map<String, dynamic>>()
        .map((m) {
          final parsed = CoachModelOption.fromJson(m);
          return parsed.copyWith(unavailable: parsed.unavailable || unavailSet.contains(parsed.id));
        })
        .toList();
    final localKey = (j['localApiKey'] as String?) ?? '';
    return CoachProviderConfig(
      provider: p,
      localApiKey: localKey,
      hasApiKey: ((j['hasApiKey'] as bool?) ?? false) || localKey.trim().isNotEmpty,
      keyHint: (j['keyHint'] as String?) ?? '',
      selectedModel: (j['selectedModel'] as String?) ?? '',
      availableModels: models,
      unavailableModels: unavail,
      lastAnalyzedAtMs: (j['lastAnalyzedAtMs'] as num?)?.toInt() ?? 0,
    );
  }
}

class CoachUserSettings {
  final AiProviderType activeProvider;
  final Map<AiProviderType, CoachProviderConfig> providers;

  const CoachUserSettings({
    this.activeProvider = AiProviderType.polandDefault,
    this.providers = const {},
  });

  factory CoachUserSettings.defaults() {
    return CoachUserSettings(
      activeProvider: AiProviderType.polandDefault,
      providers: {
        for (final p in AiProviderType.values) p: CoachProviderConfig(provider: p),
      },
    );
  }

  CoachProviderConfig configFor(AiProviderType type) =>
      providers[type] ?? CoachProviderConfig(provider: type);

  CoachProviderConfig get activeConfig => configFor(activeProvider);

  CoachUserSettings copyWith({
    AiProviderType? activeProvider,
    Map<AiProviderType, CoachProviderConfig>? providers,
  }) {
    return CoachUserSettings(
      activeProvider: activeProvider ?? this.activeProvider,
      providers: providers ?? this.providers,
    );
  }

  CoachUserSettings withProviderConfig(CoachProviderConfig cfg) {
    final next = Map<AiProviderType, CoachProviderConfig>.from(providers);
    next[cfg.provider] = cfg;
    return copyWith(providers: next);
  }

  Map<String, dynamic> toJson() => {
        'activeProvider': activeProvider.id,
        'providers': {
          for (final entry in providers.entries) entry.key.id: entry.value.toJson(),
        },
      };

  factory CoachUserSettings.fromJson(Map<String, dynamic> j) {
    final active = AiProviderType.fromId(j['activeProvider'] as String?);
    final rawProviders = (j['providers'] as Map<String, dynamic>?) ?? const {};
    final map = <AiProviderType, CoachProviderConfig>{};
    for (final p in AiProviderType.values) {
      final raw = rawProviders[p.id];
      if (raw is Map<String, dynamic>) {
        map[p] = CoachProviderConfig.fromJson(raw, fallbackProvider: p);
      } else {
        map[p] = CoachProviderConfig(provider: p);
      }
    }
    return CoachUserSettings(activeProvider: active, providers: map);
  }
}

class CoachConversation {
  final String id;
  final String accountKey;
  final String courseId;
  final String title;
  final bool contextEnabled;
  final String cefrLevel; // e.g. 'A1', 'A2', 'B1', 'B2', 'C1', 'C2'
  final String unitId;
  final String lessonId;
  final bool thinkingDefault;
  final int createdAtMs;
  final int updatedAtMs;
  final String lastMessage;

  const CoachConversation({
    required this.id,
    required this.accountKey,
    required this.courseId,
    required this.title,
    this.contextEnabled = false,
    this.cefrLevel = '',
    this.unitId = '',
    this.lessonId = '',
    this.thinkingDefault = false,
    required this.createdAtMs,
    required this.updatedAtMs,
    this.lastMessage = '',
  });

  CoachConversation copyWith({
    String? title,
    bool? contextEnabled,
    String? cefrLevel,
    String? unitId,
    String? lessonId,
    bool? thinkingDefault,
    int? updatedAtMs,
    String? lastMessage,
  }) {
    return CoachConversation(
      id: id,
      accountKey: accountKey,
      courseId: courseId,
      title: title ?? this.title,
      contextEnabled: contextEnabled ?? this.contextEnabled,
      cefrLevel: cefrLevel ?? this.cefrLevel,
      unitId: unitId ?? this.unitId,
      lessonId: lessonId ?? this.lessonId,
      thinkingDefault: thinkingDefault ?? this.thinkingDefault,
      createdAtMs: createdAtMs,
      updatedAtMs: updatedAtMs ?? this.updatedAtMs,
      lastMessage: lastMessage ?? this.lastMessage,
    );
  }

  Map<String, Object?> toMap() => {
        'id': id,
        'accountKey': accountKey,
        'courseId': courseId,
        'title': title,
        'contextEnabled': contextEnabled ? 1 : 0,
        'cefrLevel': cefrLevel,
        'unitId': unitId,
        'lessonId': lessonId,
        'thinkingDefault': thinkingDefault ? 1 : 0,
        'createdAtMs': createdAtMs,
        'updatedAtMs': updatedAtMs,
        'lastMessage': lastMessage,
      };

  factory CoachConversation.fromMap(Map<String, Object?> m, {String fallbackAccountKey = 'guest'}) {
    final ctxRaw = m['contextEnabled'];
    final thinkRaw = m['thinkingDefault'];
    return CoachConversation(
      id: (m['id'] as String?) ?? '',
      accountKey: (m['accountKey'] as String?) ?? fallbackAccountKey,
      courseId: (m['courseId'] as String?) ?? 'en',
      title: (m['title'] as String?) ?? 'گفتگوی جدید',
      contextEnabled: ctxRaw is bool ? ctxRaw : ((ctxRaw as num?)?.toInt() ?? 0) == 1,
      cefrLevel: (m['cefrLevel'] as String?) ?? '',
      unitId: (m['unitId'] as String?) ?? '',
      lessonId: (m['lessonId'] as String?) ?? '',
      thinkingDefault: thinkRaw is bool ? thinkRaw : ((thinkRaw as num?)?.toInt() ?? 0) == 1,
      createdAtMs: (m['createdAtMs'] as num?)?.toInt() ?? 0,
      updatedAtMs: (m['updatedAtMs'] as num?)?.toInt() ?? 0,
      lastMessage: (m['lastMessage'] as String?) ?? '',
    );
  }
}

class CoachChatMessage {
  final String id;
  final String conversationId;
  final String accountKey;
  final String role; // 'user' | 'assistant'
  final String content;
  final String thinkingContent;
  final bool thinkingEnabled;
  final String modelUsed;
  final String providerUsed;
  final int createdAtMs;

  const CoachChatMessage({
    required this.id,
    required this.conversationId,
    required this.accountKey,
    required this.role,
    required this.content,
    this.thinkingContent = '',
    this.thinkingEnabled = false,
    this.modelUsed = '',
    this.providerUsed = '',
    required this.createdAtMs,
  });

  bool get fromUser => role == 'user';

  Map<String, Object?> toMap() => {
        'id': id,
        'conversationId': conversationId,
        'accountKey': accountKey,
        'role': role,
        'content': content,
        'thinkingContent': thinkingContent,
        'thinkingEnabled': thinkingEnabled ? 1 : 0,
        'modelUsed': modelUsed,
        'providerUsed': providerUsed,
        'createdAtMs': createdAtMs,
      };

  factory CoachChatMessage.fromMap(Map<String, Object?> m, {String fallbackAccountKey = 'guest'}) {
    final thinkRaw = m['thinkingEnabled'];
    return CoachChatMessage(
      id: (m['id'] as String?) ?? '',
      conversationId: (m['conversationId'] as String?) ?? '',
      accountKey: (m['accountKey'] as String?) ?? fallbackAccountKey,
      role: (m['role'] as String?) ?? 'assistant',
      content: (m['content'] as String?) ?? '',
      thinkingContent: (m['thinkingContent'] as String?) ?? '',
      thinkingEnabled: thinkRaw is bool ? thinkRaw : ((thinkRaw as num?)?.toInt() ?? 0) == 1,
      modelUsed: (m['modelUsed'] as String?) ?? '',
      providerUsed: (m['providerUsed'] as String?) ?? '',
      createdAtMs: (m['createdAtMs'] as num?)?.toInt() ?? 0,
    );
  }
}

/// A single curriculum Topic (موضوع) inside a CEFR level containing 1..N Units (یونیت).
/// Progress & scope percentages are computed strictly by units (e.g., 2 units = 50% each).
class CurriculumTopicNode {
  final String id;
  final String titleFa;
  final bool isCoreGrammar;
  final List<UnitItem> units;

  const CurriculumTopicNode({
    required this.id,
    required this.titleFa,
    required this.isCoreGrammar,
    required this.units,
  });

  /// Approximate percentage weight of each unit in this topic (e.g., 2 units -> 50%).
  int get perUnitPercent => units.isEmpty ? 0 : (100 / units.length).round();

  int completedUnitCount(Map<String, int> completionCounts) => units
      .where((u) => CoachCurriculumContextBuilder.isUnitCompleted(u, completionCounts))
      .length;

  int completedPercent(Map<String, int> completionCounts) =>
      units.isEmpty ? 0 : ((completedUnitCount(completionCounts) / units.length) * 100).round();

  int selectedUnitCount(Set<String> selectedUnitIds) =>
      units.where((u) => selectedUnitIds.contains(u.id)).length;

  int selectedPercent(Set<String> selectedUnitIds) =>
      units.isEmpty ? 0 : ((selectedUnitCount(selectedUnitIds) / units.length) * 100).round();
}

/// Resolved Topic & Unit curriculum selection for a single CEFR level.
class ResolvedCurriculumSelection {
  final CourseSection section;
  final String standardName;
  final List<CurriculumTopicNode> topics;
  final List<UnitItem> allUnits;
  final Set<String> selectedUnitIds;

  const ResolvedCurriculumSelection({
    required this.section,
    required this.standardName,
    required this.topics,
    required this.allUnits,
    required this.selectedUnitIds,
  });

  bool get allUnitsSelected =>
      allUnits.isNotEmpty && allUnits.every((u) => selectedUnitIds.contains(u.id));

  List<UnitItem> get selectedUnits =>
      allUnits.where((u) => selectedUnitIds.contains(u.id)).toList(growable: false);

  List<CurriculumTopicNode> get selectedTopics =>
      topics.where((t) => t.selectedUnitCount(selectedUnitIds) > 0).toList(growable: false);

  bool isTopicFullySelected(CurriculumTopicNode topic) =>
      topic.units.isNotEmpty && topic.units.every((u) => selectedUnitIds.contains(u.id));

  bool isTopicPartiallySelected(CurriculumTopicNode topic) {
    final count = topic.selectedUnitCount(selectedUnitIds);
    return count > 0 && count < topic.units.length;
  }

  int get overallSelectedPercent =>
      allUnits.isEmpty ? 0 : ((selectedUnits.length / allUnits.length) * 100).round();
}

/// Builds a compact, token-efficient opt-in curriculum context prompt using:
/// - The language's official CEFR standard (Oxford/Cambridge, Goethe, Cervantes, DELF, TÖMER, ALPT, TORFL, HSK, YSU)
/// - Topic (موضوع) & Unit (یونیت) hierarchy from the Unified Level Path (no lesson lists, no word dumps)
/// - Unit-based progress percentages (e.g., 2 units in a topic = 50% per unit)
///
/// Encoding convention (backward-compatible with PostgreSQL TEXT & SQLite columns):
/// - `unitId == ""` -> ALL units in the selected CEFR level (default Select All)
/// - `unitId == "NONE"` -> zero units currently selected
/// - `unitId == "u1,u2"` -> exact subset of selected unit IDs
/// - `lessonId` is always kept empty `""` (unit-level granularity only)
class CoachCurriculumContextBuilder {
  CoachCurriculumContextBuilder._();

  static const String noneToken = 'NONE';
  static const int maxTopicLinesInPrompt = 6;

  /// Resolves the official international curriculum standard name for `(course, section)`.
  static String resolveStandardName(LanguageCourse course, CourseSection section) {
    final official = CefrVocabBankRepository.targetFor(course.id, section.level)?.standardNameFa;
    if (official != null && official.trim().isNotEmpty) {
      return official.trim();
    }
    if (section.cefrStandardNameFa.trim().isNotEmpty) {
      return section.cefrStandardNameFa.trim();
    }
    return 'CEFR ${section.level.badge}';
  }

  /// A unit is counted as completed when every lesson inside it has been completed at least once.
  static bool isUnitCompleted(UnitItem unit, Map<String, int> completionCounts) {
    if (unit.lessons.isEmpty) return false;
    return unit.lessons.every((l) => (completionCounts[l.id] ?? 0) >= 1);
  }

  /// Builds the Topic -> Units hierarchy from [unifiedPath] (when loaded) or falls back
  /// gracefully to grouping [section.units] by topic / core grammar.
  static List<CurriculumTopicNode> buildTopicNodes(
    CourseSection section, {
    UnifiedLevelPath? unifiedPath,
  }) {
    if (unifiedPath != null &&
        unifiedPath.level == section.level &&
        unifiedPath.topicGroups.isNotEmpty) {
      final nodes = <CurriculumTopicNode>[];
      for (final group in unifiedPath.topicGroups) {
        final start = group.firstUnitIndex.clamp(0, unifiedPath.allUnits.length);
        final end = (group.firstUnitIndex + group.unitCount).clamp(start, unifiedPath.allUnits.length);
        final slice = unifiedPath.allUnits.sublist(start, end);
        if (slice.isEmpty) continue;
        nodes.add(
          CurriculumTopicNode(
            id: group.id,
            titleFa: group.titleFa,
            isCoreGrammar: group.isCoreGrammar,
            units: slice,
          ),
        );
      }
      if (nodes.isNotEmpty) return nodes;
    }

    if (section.units.isEmpty) return const [];

    // Fallback when vocab shard is not yet loaded: preserve topicFa grouping if present,
    // otherwise group core units under Core Grammar & Conversation for this CEFR level.
    final coreUnits = <UnitItem>[];
    final topicOrder = <String>[];
    final byTopic = <String, List<UnitItem>>{};

    for (final u in section.units) {
      final t = u.topicFa.trim();
      if (t.isEmpty || !u.isDynamicVocab) {
        coreUnits.add(u);
      } else {
        if (!byTopic.containsKey(t)) {
          topicOrder.add(t);
          byTopic[t] = <UnitItem>[];
        }
        byTopic[t]!.add(u);
      }
    }

    final result = <CurriculumTopicNode>[];
    if (coreUnits.isNotEmpty) {
      result.add(
        CurriculumTopicNode(
          id: 'core_${section.id}',
          titleFa: 'گرامر و مکالمه پایه (${section.level.badge})',
          isCoreGrammar: true,
          units: coreUnits,
        ),
      );
    }
    for (var i = 0; i < topicOrder.length; i++) {
      final title = topicOrder[i];
      result.add(
        CurriculumTopicNode(
          id: 'topic_${section.id}_${i + 1}',
          titleFa: title,
          isCoreGrammar: false,
          units: byTopic[title]!,
        ),
      );
    }
    return result;
  }

  static CourseSection? findSection(LanguageCourse course, String cefrLevel) {
    if (course.sections.isEmpty) return null;
    final normLevel = cefrLevel.trim().toUpperCase();
    if (normLevel.isEmpty) return course.sections.first;
    return course.sections
            .where((s) => s.level.badge.toUpperCase() == normLevel)
            .firstOrNull ??
        course.sections.first;
  }

  static ResolvedCurriculumSelection? resolveSelection({
    required LanguageCourse course,
    required String cefrLevel,
    required String unitIdRaw,
    String lessonIdRaw = '',
    UnifiedLevelPath? unifiedPath,
  }) {
    final section = findSection(course, cefrLevel);
    if (section == null) return null;

    final topics = buildTopicNodes(section, unifiedPath: unifiedPath);
    final allUnits = topics.expand((t) => t.units).toList(growable: false);
    final validUnitIds = allUnits.map((u) => u.id).toSet();

    final trimmedUnitRaw = unitIdRaw.trim();
    Set<String> selectedUnits;
    if (trimmedUnitRaw == noneToken) {
      selectedUnits = <String>{};
    } else if (trimmedUnitRaw.isEmpty) {
      selectedUnits = Set<String>.from(validUnitIds);
    } else {
      selectedUnits = trimmedUnitRaw
          .split(',')
          .map((e) => e.trim())
          .where((id) => id.isNotEmpty && validUnitIds.contains(id))
          .toSet();
      if (selectedUnits.isEmpty) {
        selectedUnits = Set<String>.from(validUnitIds);
      }
    }

    return ResolvedCurriculumSelection(
      section: section,
      standardName: resolveStandardName(course, section),
      topics: topics,
      allUnits: allUnits,
      selectedUnitIds: selectedUnits,
    );
  }

  /// Serializes selected unit IDs compactly (`""` means Select All, `"NONE"` means none).
  /// Lesson IDs are intentionally cleared (`""`) since focus is strictly Topic + Unit.
  static ({String unitId, String lessonId}) encodeSelection({
    required List<UnitItem> allUnits,
    required Set<String> selectedUnitIds,
  }) {
    final validUnits = allUnits.where((u) => selectedUnitIds.contains(u.id)).toList();
    if (validUnits.isEmpty) {
      return (unitId: noneToken, lessonId: '');
    }
    if (validUnits.length == allUnits.length) {
      return (unitId: '', lessonId: '');
    }
    return (
      unitId: validUnits.map((u) => u.id).join(','),
      lessonId: '',
    );
  }

  static String buildContextPrompt({
    required LanguageCourse course,
    required CoachConversation conversation,
    required Map<String, int> completionCounts,
    UnifiedLevelPath? unifiedPath,
  }) {
    if (!conversation.contextEnabled || conversation.cefrLevel.trim().isEmpty) {
      return '';
    }
    final resolved = resolveSelection(
      course: course,
      cefrLevel: conversation.cefrLevel,
      unitIdRaw: conversation.unitId,
      unifiedPath: unifiedPath,
    );
    if (resolved == null || resolved.selectedUnits.isEmpty) {
      return '';
    }

    final section = resolved.section;
    final totalLevelUnits = resolved.allUnits.length;
    final completedLevelUnits = resolved.allUnits
        .where((u) => isUnitCompleted(u, completionCounts))
        .length;
    final levelCompletedPct = totalLevelUnits == 0
        ? 0
        : ((completedLevelUnits / totalLevelUnits) * 100).round();

    final buf = StringBuffer()
      ..writeln('Language: ${course.nameFa} (${course.nativeName}) | Standard: ${resolved.standardName}')
      ..writeln(
        'CEFR ${section.level.badge} unit progress: $levelCompletedPct% '
        '($completedLevelUnits/$totalLevelUnits units completed).',
      );

    if (resolved.allUnitsSelected) {
      buf.writeln(
        'Scope: Full ${section.level.badge} curriculum (100% of topics, '
        '${resolved.topics.length} topics / $totalLevelUnits units). '
        'Match vocabulary, phrasing, and difficulty strictly to ${resolved.standardName}.',
      );
      return buf.toString().trim();
    }

    final pickedTopics = resolved.selectedTopics;
    buf.writeln(
      'Active Topic & Unit focus (align strictly to ${resolved.standardName}; '
      'percent is unit-based):',
    );

    final shownTopics = pickedTopics.length > maxTopicLinesInPrompt
        ? pickedTopics.take(maxTopicLinesInPrompt - 1).toList()
        : pickedTopics;

    for (final topic in shownTopics) {
      final selUnits = topic.units
          .where((u) => resolved.selectedUnitIds.contains(u.id))
          .toList(growable: false);
      final totalInTopic = topic.units.length;
      final selPct = topic.selectedPercent(resolved.selectedUnitIds);
      final doneCount = topic.completedUnitCount(completionCounts);
      final donePct = topic.completedPercent(completionCounts);

      if (selUnits.length == totalInTopic) {
        buf.writeln(
          '- Topic "${topic.titleFa}": $selPct% covered (${selUnits.length}/$totalInTopic units) '
          '| completed $donePct% ($doneCount/$totalInTopic units)',
        );
      } else {
        final shortUnitNames = selUnits
            .take(3)
            .map((u) => 'Unit ${u.number}: ${u.titleFa}')
            .join(', ');
        final extraSuffix = selUnits.length > 3 ? ' +${selUnits.length - 3} more' : '';
        buf.writeln(
          '- Topic "${topic.titleFa}": $selPct% covered (${selUnits.length}/$totalInTopic units: '
          '$shortUnitNames$extraSuffix) | completed $donePct% ($doneCount/$totalInTopic units)',
        );
      }
    }

    if (pickedTopics.length > maxTopicLinesInPrompt) {
      final remainingTopics = pickedTopics.length - shownTopics.length;
      buf.writeln(
        '- ... and $remainingTopics more topics '
        '(total ${resolved.selectedUnits.length}/$totalLevelUnits units = ${resolved.overallSelectedPercent}% of ${section.level.badge})',
      );
    }

    return buf.toString().trim();
  }

  static String summarizeBadge({
    required LanguageCourse course,
    required CoachConversation conversation,
    UnifiedLevelPath? unifiedPath,
  }) {
    if (!conversation.contextEnabled || conversation.cefrLevel.isEmpty) {
      return '';
    }
    final resolved = resolveSelection(
      course: course,
      cefrLevel: conversation.cefrLevel,
      unitIdRaw: conversation.unitId,
      unifiedPath: unifiedPath,
    );
    if (resolved == null || resolved.selectedUnits.isEmpty) {
      if (course.sections.isEmpty) {
        return 'سطح ${conversation.cefrLevel.trim().toUpperCase()}';
      }
      return '';
    }

    final levelBadge = 'سطح ${resolved.section.level.badge}';
    if (resolved.allUnitsSelected) {
      return '$levelBadge • همه موضوع‌ها (${resolved.allUnits.length} یونیت)';
    }

    final topics = resolved.selectedTopics;
    if (topics.length == 1) {
      final t = topics.first;
      final pct = t.selectedPercent(resolved.selectedUnitIds);
      return '$levelBadge • ${t.titleFa} ($pct٪)';
    }

    return '$levelBadge • ${topics.length} موضوع (${resolved.selectedUnits.length} یونیت)';
  }
}

/// Authoritative server-synced tiered daily quota & Thinking budget for managed Kaya AI Coach.
class CoachQuotaStatus {
  final String tier;
  final String tierLabelFa;
  final int dailyLimit;
  final int usedToday;
  final int remainingToday;
  final int thinkingDailyLimit;
  final int thinkingUsedToday;
  final int thinkingRemainingToday;
  final bool thinkingAllowed;
  final int cooldownSeconds;
  final int cooldownRemainingMs;
  final int maxInputChars;
  final int contextWindowMessages;
  final int maxTokens;
  final String model;
  final bool aiReady;
  final String resetsAtIso;

  const CoachQuotaStatus({
    this.tier = 'free',
    this.tierLabelFa = 'طرح رایگان',
    this.dailyLimit = 10,
    this.usedToday = 0,
    this.remainingToday = 10,
    this.thinkingDailyLimit = 2,
    this.thinkingUsedToday = 0,
    this.thinkingRemainingToday = 2,
    this.thinkingAllowed = true,
    this.cooldownSeconds = 5,
    this.cooldownRemainingMs = 0,
    this.maxInputChars = 1000,
    this.contextWindowMessages = 10,
    this.maxTokens = 450,
    this.model = 'z-ai/glm-5.3-flash',
    this.aiReady = true,
    this.resetsAtIso = '',
  });

  bool get isPaid => tier == 'plus' || tier == 'pro';
  bool get unlimited => tier == 'pro';
  String get usageLabel => unlimited ? 'گفتگوی نامحدود' : 'سهمیه امروز: $remainingToday از $dailyLimit پیام';
  bool get isDailyLimitReached => !unlimited && remainingToday <= 0;
  bool get isThinkingLimitReached => tier == 'plus' || (!unlimited && thinkingRemainingToday <= 0) || !thinkingAllowed;

  CoachQuotaStatus copyWith({
    String? tier,
    String? tierLabelFa,
    int? dailyLimit,
    int? usedToday,
    int? remainingToday,
    int? thinkingDailyLimit,
    int? thinkingUsedToday,
    int? thinkingRemainingToday,
    bool? thinkingAllowed,
    int? cooldownSeconds,
    int? cooldownRemainingMs,
    int? maxInputChars,
    int? contextWindowMessages,
    int? maxTokens,
    String? model,
    bool? aiReady,
    String? resetsAtIso,
  }) {
    final nextDaily = dailyLimit ?? this.dailyLimit;
    final nextUsed = usedToday ?? this.usedToday;
    final nextRemaining = remainingToday ?? (nextDaily - nextUsed).clamp(0, nextDaily);
    final nextThinkLimit = thinkingDailyLimit ?? this.thinkingDailyLimit;
    final nextThinkUsed = thinkingUsedToday ?? this.thinkingUsedToday;
    final nextThinkRem =
        thinkingRemainingToday ?? (nextThinkLimit - nextThinkUsed).clamp(0, nextThinkLimit);
    return CoachQuotaStatus(
      tier: tier ?? this.tier,
      tierLabelFa: tierLabelFa ?? this.tierLabelFa,
      dailyLimit: nextDaily,
      usedToday: nextUsed,
      remainingToday: nextRemaining,
      thinkingDailyLimit: nextThinkLimit,
      thinkingUsedToday: nextThinkUsed,
      thinkingRemainingToday: nextThinkRem,
      thinkingAllowed: thinkingAllowed ?? (nextThinkRem > 0 && nextRemaining > 0),
      cooldownSeconds: cooldownSeconds ?? this.cooldownSeconds,
      cooldownRemainingMs: cooldownRemainingMs ?? this.cooldownRemainingMs,
      maxInputChars: maxInputChars ?? this.maxInputChars,
      contextWindowMessages: contextWindowMessages ?? this.contextWindowMessages,
      maxTokens: maxTokens ?? this.maxTokens,
      model: model ?? this.model,
      aiReady: aiReady ?? this.aiReady,
      resetsAtIso: resetsAtIso ?? this.resetsAtIso,
    );
  }

  factory CoachQuotaStatus.fromJson(Map<String, dynamic> j) {
    final limit = (j['dailyLimit'] as num?)?.toInt() ?? 10;
    final safeLimit = limit < 0 ? 0 : limit;
    final used = (j['usedToday'] as num?)?.toInt() ?? 0;
    final rem = (j['remainingToday'] as num?)?.toInt() ?? (safeLimit - used).clamp(0, safeLimit);

    final thinkLimitRaw = (j['thinkingDailyLimit'] as num?)?.toInt() ?? 2;
    final safeThinkLimit = thinkLimitRaw < 0 ? 0 : thinkLimitRaw;
    final thinkUsed = (j['thinkingUsedToday'] as num?)?.toInt() ?? 0;
    final thinkRem = (j['thinkingRemainingToday'] as num?)?.toInt() ??
        (safeThinkLimit - thinkUsed).clamp(0, safeThinkLimit);

    final rawTier = ((j['tier'] as String?) ?? 'free').trim().toLowerCase();
    final defaultTierLabel = switch (rawTier) {
      'plus' => 'اشتراک پلاس',
      'pro' => 'اشتراک حرفه‌ای',
      _ => 'طرح رایگان',
    };

    return CoachQuotaStatus(
      tier: rawTier.isEmpty ? 'free' : rawTier,
      tierLabelFa: ((j['tierLabelFa'] as String?) ?? '').trim().isNotEmpty
          ? (j['tierLabelFa'] as String).trim()
          : defaultTierLabel,
      dailyLimit: safeLimit,
      usedToday: used.clamp(0, safeLimit),
      remainingToday: rem.clamp(0, safeLimit),
      thinkingDailyLimit: safeThinkLimit,
      thinkingUsedToday: thinkUsed.clamp(0, safeThinkLimit),
      thinkingRemainingToday: thinkRem.clamp(0, safeThinkLimit),
      thinkingAllowed: (j['thinkingAllowed'] as bool?) ?? (thinkRem > 0 && rem > 0),
      cooldownSeconds: (j['cooldownSeconds'] as num?)?.toInt() ?? 5,
      cooldownRemainingMs: (j['cooldownRemainingMs'] as num?)?.toInt() ?? 0,
      maxInputChars: (j['maxInputChars'] as num?)?.toInt() ?? 1000,
      contextWindowMessages: (j['contextWindowMessages'] as num?)?.toInt() ?? 10,
      maxTokens: (j['maxTokens'] as num?)?.toInt() ?? 450,
      model: ((j['model'] as String?) ?? 'z-ai/glm-5.3-flash').trim(),
      aiReady: (j['aiReady'] as bool?) ?? true,
      resetsAtIso: (j['resetsAtIso'] as String?) ?? '',
    );
  }
}

/// Builds a strict 3-line learner memory summary (language & level, progress, recent mistakes)
/// so the Coach remembers the user's profile without bloating the context window.
class CoachLearnerSummaryBuilder {
  CoachLearnerSummaryBuilder._();

  static String build3LineSummary({
    required LanguageCourse course,
    required Map<String, int> completionCounts,
    required List<MistakeEntity> mistakes,
  }) {
    String currentCefr = 'A1';
    int totalLessons = 0;
    int completedLessons = 0;
    String activeUnitTitle = '';

    for (final section in course.sections) {
      int sectionCompleted = 0;
      for (final unit in section.units) {
        for (final lesson in unit.lessons) {
          totalLessons++;
          if ((completionCounts[lesson.id] ?? 0) >= 1) {
            completedLessons++;
            sectionCompleted++;
          } else if (activeUnitTitle.isEmpty) {
            activeUnitTitle = 'Unit ${unit.number} (${unit.titleFa})';
          }
        }
      }
      if (sectionCompleted > 0) {
        currentCefr = section.level.badge;
      }
    }

    final courseMistakes = mistakes
        .where((m) => m.courseId == course.id)
        .toList()
      ..sort((a, b) => b.createdAtMillis.compareTo(a.createdAtMillis));

    final recentMistakesText = courseMistakes.isEmpty
        ? 'None recorded yet'
        : courseMistakes.take(3).map((m) {
            final expected = m.correctAnswer.trim();
            final wrong = m.userWrongAnswer.trim();
            if (wrong.isNotEmpty && wrong != expected) {
              return '"$wrong" -> "$expected"';
            }
            return '"$expected"';
          }).join('; ');

    final line1 = 'Language: ${course.nameFa} (${course.nativeName}) | Active level: $currentCefr';
    final line2 = activeUnitTitle.isNotEmpty
        ? 'Progress: $completedLessons/$totalLessons lessons done | Current focus: $activeUnitTitle'
        : 'Progress: $completedLessons/$totalLessons lessons completed';
    final line3 = 'Recent mistakes to reinforce: $recentMistakesText';

    return '$line1\n$line2\n$line3';
  }
}

/// A learner grammar/spelling/vocabulary mistake detected automatically during Smart Coach chat.
class CoachDetectedMistake {
  final String wrong;
  final String correct;
  final String tipFa;

  const CoachDetectedMistake({
    required this.wrong,
    required this.correct,
    this.tipFa = '',
  });

  Map<String, dynamic> toJson() => {
        'wrong': wrong,
        'correct': correct,
        if (tipFa.isNotEmpty) 'tipFa': tipFa,
      };

  static CoachDetectedMistake? tryFromJson(dynamic raw) {
    if (raw is! Map) return null;
    final wrong = CoachMistakeExtractor.cleanField(raw['wrong']?.toString() ?? '', 120);
    final correct = CoachMistakeExtractor.cleanField(raw['correct']?.toString() ?? '', 120);
    final tipFa = CoachMistakeExtractor.cleanField(raw['tipFa']?.toString() ?? '', 160);
    if (wrong.isEmpty || correct.isEmpty) return null;
    if (wrong.toLowerCase() == correct.toLowerCase()) return null;
    return CoachDetectedMistake(wrong: wrong, correct: correct, tipFa: tipFa);
  }
}

/// Client-side parser & safety-net tag stripper matching the server's `[[MISTAKE: wrong => correct | tip]]` format.
class CoachMistakeExtractor {
  CoachMistakeExtractor._();

  static const int maxMistakesPerTurn = 2;
  static final RegExp _tagRegex = RegExp(r'\[\[\s*MISTAKE\s*:\s*([^\]]+?)\s*\]\]', caseSensitive: false);
  static final RegExp _truncatedTagRegex = RegExp(r'\[\[\s*MISTAKE\s*:[\s\S]*$', caseSensitive: false);
  static final RegExp _arrowRegex = RegExp(r'^(.*?)(?:=>|->|→)(.*)$');
  static final RegExp _wrappingQuotes = RegExp(r'''^["'`«»]+|["'`«»]+$''');
  static final RegExp _multiBlankLines = RegExp(r'\n{3,}');

  static String cleanField(String raw, int maxChars) {
    var s = raw.replaceAll('\u0000', '').trim();
    s = s.replaceAll(_wrappingQuotes, '').trim();
    if (s.length > maxChars) {
      s = s.substring(0, maxChars).trim();
    }
    return s;
  }

  static List<CoachDetectedMistake> parseServerList(dynamic raw) {
    if (raw is! List) return const [];
    final out = <CoachDetectedMistake>[];
    final seen = <String>{};
    for (final item in raw) {
      if (out.length >= maxMistakesPerTurn) break;
      final parsed = CoachDetectedMistake.tryFromJson(item);
      if (parsed == null) continue;
      final key = '${parsed.wrong.toLowerCase()}=>${parsed.correct.toLowerCase()}';
      if (seen.add(key)) {
        out.add(parsed);
      }
    }
    return out;
  }

  static ({String cleanReply, List<CoachDetectedMistake> mistakes}) extractFromText(String raw) {
    if (raw.isEmpty) {
      return (cleanReply: '', mistakes: const []);
    }

    final found = <CoachDetectedMistake>[];
    final seen = <String>{};
    for (final m in _tagRegex.allMatches(raw)) {
      if (found.length >= maxMistakesPerTurn) break;
      final body = (m.group(1) ?? '').trim();
      if (body.isEmpty) continue;

      final pipeIdx = body.indexOf('|');
      final pairPart = (pipeIdx >= 0 ? body.substring(0, pipeIdx) : body).trim();
      final tipPart = (pipeIdx >= 0 ? body.substring(pipeIdx + 1) : '').trim();

      final arrow = _arrowRegex.firstMatch(pairPart);
      if (arrow == null) continue;

      final wrong = cleanField(arrow.group(1) ?? '', 120);
      final correct = cleanField(arrow.group(2) ?? '', 120);
      final tipFa = cleanField(tipPart, 160);
      if (wrong.isEmpty || correct.isEmpty) continue;
      if (wrong.toLowerCase() == correct.toLowerCase()) continue;

      final key = '${wrong.toLowerCase()}=>${correct.toLowerCase()}';
      if (seen.add(key)) {
        found.add(CoachDetectedMistake(wrong: wrong, correct: correct, tipFa: tipFa));
      }
    }

    final clean = raw
        .replaceAll(_tagRegex, '')
        .replaceAll(_truncatedTagRegex, '')
        .replaceAll(RegExp(r'[ \t]+\n'), '\n')
        .replaceAll(_multiBlankLines, '\n\n')
        .trim();

    return (cleanReply: clean, mistakes: found);
  }

  static List<CoachDetectedMistake> mergeUnique(
    List<CoachDetectedMistake> primary,
    List<CoachDetectedMistake> secondary,
  ) {
    final out = <CoachDetectedMistake>[];
    final seen = <String>{};
    for (final item in [...primary, ...secondary]) {
      if (out.length >= maxMistakesPerTurn) break;
      final key = '${item.wrong.toLowerCase()}=>${item.correct.toLowerCase()}';
      if (seen.add(key)) {
        out.add(item);
      }
    }
    return out;
  }
}

extension _FirstOrNullExt<T> on Iterable<T> {
  T? get firstOrNull => isEmpty ? null : first;
}
