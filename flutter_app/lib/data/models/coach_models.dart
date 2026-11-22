import '../curriculum/lesson_round_engine.dart';
import 'models.dart';

/// Supported AI providers for Smart Coach (each user can connect their own API key).
enum AiProviderType {
  polandDefault(
    id: 'poland_default',
    labelFa: 'سرور پولند (پیش‌فرض)',
    shortLabel: 'سرور پولند',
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

/// Resolved multi-unit & multi-lesson curriculum selection for a single CEFR level.
class ResolvedCurriculumSelection {
  final CourseSection section;
  final Set<String> selectedUnitIds;
  final Set<String> selectedLessonIds;

  const ResolvedCurriculumSelection({
    required this.section,
    required this.selectedUnitIds,
    required this.selectedLessonIds,
  });

  bool get allUnitsSelected =>
      section.units.isNotEmpty &&
      section.units.every((u) => selectedUnitIds.contains(u.id));

  List<UnitItem> get selectedUnits =>
      section.units.where((u) => selectedUnitIds.contains(u.id)).toList();

  List<LessonItem> selectedLessonsForUnit(UnitItem unit) {
    if (!selectedUnitIds.contains(unit.id)) return const [];
    return unit.lessons.where((l) => selectedLessonIds.contains(l.id)).toList();
  }

  bool isAllLessonsSelectedInUnit(UnitItem unit) =>
      unit.lessons.isNotEmpty &&
      unit.lessons.every((l) => selectedLessonIds.contains(l.id));

  bool get allLessonsOfSelectedUnitsSelected =>
      selectedUnits.isNotEmpty &&
      selectedUnits.every(isAllLessonsSelectedInUnit);

  int get totalSelectedLessons =>
      selectedUnits.fold<int>(0, (sum, u) => sum + selectedLessonsForUnit(u).length);
}

/// Builds the opt-in curriculum context prompt ONLY when the user has enabled
/// the Curriculum Sidebar and selected a CEFR Level with one/multiple/all Units & Lessons.
///
/// Encoding convention (backward-compatible with single IDs & PostgreSQL TEXT columns):
/// - `unitId == ""` -> ALL units in the selected CEFR section (default Select All)
/// - `unitId == "NONE"` -> zero units currently selected
/// - `unitId == "u1,u2"` -> exact subset of units
/// - `lessonId == ""` -> ALL lessons belonging to the selected units (default Select All)
/// - `lessonId == "NONE"` -> zero lessons currently selected
/// - `lessonId == "l1,l2,..."` -> exact subset of lessons across the selected units
class CoachCurriculumContextBuilder {
  CoachCurriculumContextBuilder._();

  static const String noneToken = 'NONE';

  static ResolvedCurriculumSelection? resolveSelection({
    required LanguageCourse course,
    required String cefrLevel,
    required String unitIdRaw,
    required String lessonIdRaw,
  }) {
    if (course.sections.isEmpty) return null;
    final normLevel = cefrLevel.trim().toUpperCase();
    final section = normLevel.isEmpty
        ? course.sections.first
        : (course.sections
                .where((s) => s.level.badge.toUpperCase() == normLevel)
                .firstOrNull ??
            course.sections.first);

    final validUnitIds = section.units.map((u) => u.id).toSet();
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

    final allowedLessons = section.units
        .where((u) => selectedUnits.contains(u.id))
        .expand((u) => u.lessons.map((l) => l.id))
        .toSet();

    final trimmedLessonRaw = lessonIdRaw.trim();
    Set<String> selectedLessons;
    if (trimmedLessonRaw == noneToken || selectedUnits.isEmpty) {
      selectedLessons = <String>{};
    } else if (trimmedLessonRaw.isEmpty) {
      selectedLessons = Set<String>.from(allowedLessons);
    } else {
      selectedLessons = trimmedLessonRaw
          .split(',')
          .map((e) => e.trim())
          .where((id) => id.isNotEmpty && allowedLessons.contains(id))
          .toSet();
      if (selectedLessons.isEmpty) {
        selectedLessons = Set<String>.from(allowedLessons);
      }
    }

    return ResolvedCurriculumSelection(
      section: section,
      selectedUnitIds: selectedUnits,
      selectedLessonIds: selectedLessons,
    );
  }

  /// Serializes unit & lesson sets compactly ("" means Select All).
  static ({String unitId, String lessonId}) encodeSelection({
    required CourseSection section,
    required Set<String> selectedUnitIds,
    required Set<String> selectedLessonIds,
  }) {
    final validUnits = section.units.where((u) => selectedUnitIds.contains(u.id)).toList();
    if (validUnits.isEmpty) {
      return (unitId: noneToken, lessonId: noneToken);
    }

    final allUnits = validUnits.length == section.units.length;
    final unitStr = allUnits ? '' : validUnits.map((u) => u.id).join(',');

    final allowedLessons = validUnits.expand((u) => u.lessons.map((l) => l.id)).toList();
    final keptLessons = allowedLessons.where(selectedLessonIds.contains).toList();
    if (keptLessons.isEmpty) {
      return (unitId: unitStr, lessonId: noneToken);
    }
    final allLessons = keptLessons.length == allowedLessons.length;
    final lessonStr = allLessons ? '' : keptLessons.join(',');

    return (unitId: unitStr, lessonId: lessonStr);
  }

  static String buildContextPrompt({
    required LanguageCourse course,
    required CoachConversation conversation,
    required Map<String, int> completionCounts,
  }) {
    if (!conversation.contextEnabled || conversation.cefrLevel.trim().isEmpty) {
      return '';
    }
    final resolved = resolveSelection(
      course: course,
      cefrLevel: conversation.cefrLevel,
      unitIdRaw: conversation.unitId,
      lessonIdRaw: conversation.lessonId,
    );
    if (resolved == null ||
        resolved.selectedUnits.isEmpty ||
        resolved.totalSelectedLessons == 0) {
      return '';
    }

    final section = resolved.section;
    final buf = StringBuffer()
      ..writeln('Language: ${course.nameFa} (${course.nativeName})')
      ..writeln('Selected CEFR Level: ${section.level.badge} — ${section.titleFa}');

    final levelLessons = section.units.expand((u) => u.lessons).toList();
    final completedInLevel =
        levelLessons.where((l) => (completionCounts[l.id] ?? 0) >= 1).length;
    buf.writeln(
      'Learner overall progress in ${section.level.badge}: '
      '$completedInLevel of ${levelLessons.length} lessons completed.',
    );

    if (resolved.allUnitsSelected && resolved.allLessonsOfSelectedUnitsSelected) {
      buf.writeln(
        'Selected Scope: ALL units (${resolved.selectedUnits.length} units) '
        'and ALL lessons (${resolved.totalSelectedLessons} lessons) in ${section.level.badge}.',
      );
    } else {
      buf.writeln(
        'Selected Scope: ${resolved.selectedUnits.length} unit(s), '
        '${resolved.totalSelectedLessons} lesson(s).',
      );
    }

    final sampleVocab = <(String, String)>[];
    final seenVocab = <String>{};

    for (final unit in resolved.selectedUnits) {
      final pickedLessons = resolved.selectedLessonsForUnit(unit);
      if (pickedLessons.isEmpty) continue;
      final doneInUnit =
          unit.lessons.where((l) => (completionCounts[l.id] ?? 0) >= 1).length;
      final allInUnit = pickedLessons.length == unit.lessons.length;

      buf.writeln(
        '- Unit ${unit.number}: ${unit.titleFa} '
        '(Progress: $doneInUnit/${unit.lessons.length} done; '
        'Selected: ${allInUnit ? "All ${unit.lessons.length} lessons" : "${pickedLessons.length}/${unit.lessons.length} lessons"})',
      );
      if (resolved.selectedUnits.length <= 3 && unit.grammarGuideFa.isNotEmpty) {
        buf.writeln('  Grammar: ${unit.grammarGuideFa}');
      }

      if (!allInUnit || resolved.selectedUnits.length <= 2) {
        for (final lesson in pickedLessons) {
          final rounds = (completionCounts[lesson.id] ?? 0).clamp(0, 4);
          buf.writeln('    • ${lesson.titleFa} (Topic: ${lesson.topicFa}, Mastery: $rounds/4 rounds)');
        }
      }

      if (sampleVocab.length < 14) {
        for (final lesson in pickedLessons) {
          for (final pair in LessonRoundEngine.extractVerifiedPairs(lesson)) {
            if (seenVocab.add(pair.$1.toLowerCase())) {
              sampleVocab.add(pair);
              if (sampleVocab.length >= 14) break;
            }
          }
          if (sampleVocab.length >= 14) break;
        }
      }
    }

    if (sampleVocab.isNotEmpty) {
      buf.writeln('Key vocabulary & phrases from selected lessons:');
      for (final p in sampleVocab) {
        buf.writeln('  - ${p.$1} = ${p.$2}');
      }
    }

    return buf.toString().trim();
  }

  static String summarizeBadge({
    required LanguageCourse course,
    required CoachConversation conversation,
  }) {
    if (!conversation.contextEnabled || conversation.cefrLevel.isEmpty) {
      return '';
    }
    final resolved = resolveSelection(
      course: course,
      cefrLevel: conversation.cefrLevel,
      unitIdRaw: conversation.unitId,
      lessonIdRaw: conversation.lessonId,
    );
    if (resolved == null ||
        resolved.selectedUnits.isEmpty ||
        resolved.totalSelectedLessons == 0) {
      return '';
    }

    final levelBadge = 'سطح ${resolved.section.level.badge}';
    if (resolved.allUnitsSelected && resolved.allLessonsOfSelectedUnitsSelected) {
      return '$levelBadge • همه یونیت‌ها و درس‌ها';
    }

    final units = resolved.selectedUnits;
    if (units.length == 1) {
      final u = units.first;
      final lessons = resolved.selectedLessonsForUnit(u);
      if (lessons.length == u.lessons.length) {
        return '$levelBadge • یونیت ${u.number} (همه درس‌ها)';
      }
      if (lessons.length == 1) {
        return '$levelBadge • یونیت ${u.number} • ${lessons.first.titleFa}';
      }
      return '$levelBadge • یونیت ${u.number} (${lessons.length} درس)';
    }

    if (resolved.allLessonsOfSelectedUnitsSelected) {
      return '$levelBadge • ${units.length} یونیت (همه درس‌ها)';
    }
    return '$levelBadge • ${units.length} یونیت • ${resolved.totalSelectedLessons} درس';
  }
}

extension _FirstOrNullExt<T> on Iterable<T> {
  T? get firstOrNull => isEmpty ? null : first;
}
