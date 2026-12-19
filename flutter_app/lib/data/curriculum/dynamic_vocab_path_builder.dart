import '../models/models.dart';
import 'cefr_vocab_bank_repository.dart';

/// Navigation jump target for the Learn Path's Topic Quick-Jump sheet.
class TopicJumpGroup {
  final String id;
  final String titleFa;
  final bool isCoreGrammar;
  final int firstUnitIndex;
  final int unitCount;
  final int totalWords;
  final List<String> lessonIds;

  const TopicJumpGroup({
    required this.id,
    required this.titleFa,
    required this.isCoreGrammar,
    required this.firstUnitIndex,
    required this.unitCount,
    required this.totalWords,
    required this.lessonIds,
  });
}

/// Unified level path combining curated Grammar/Conversation core units
/// followed seamlessly by deterministic CEFR thematic vocabulary units.
class UnifiedLevelPath {
  final String courseId;
  final CourseLevel level;
  final List<UnitItem> coreUnits;
  final List<UnitItem> vocabUnits;
  final List<UnitItem> allUnits;
  final List<TopicJumpGroup> topicGroups;
  final List<CefrVocabEntry> levelEntries;
  final Map<String, List<CefrVocabEntry>> _lessonEntriesById;
  final Map<String, List<CefrVocabEntry>> _unitEntriesById;

  const UnifiedLevelPath({
    required this.courseId,
    required this.level,
    required this.coreUnits,
    required this.vocabUnits,
    required this.allUnits,
    required this.topicGroups,
    required this.levelEntries,
    required Map<String, List<CefrVocabEntry>> lessonEntriesById,
    required Map<String, List<CefrVocabEntry>> unitEntriesById,
  })  : _lessonEntriesById = lessonEntriesById,
        _unitEntriesById = unitEntriesById;

  int get firstVocabUnitIndex => coreUnits.length;
  bool get hasVocabUnits => vocabUnits.isNotEmpty;

  List<CefrVocabEntry> entriesForLesson(String lessonId) =>
      _lessonEntriesById[lessonId] ?? const [];

  List<CefrVocabEntry> entriesForUnit(String unitId) =>
      _unitEntriesById[unitId] ?? const [];

  LessonItem? findLesson(String lessonId) {
    for (final u in allUnits) {
      for (final l in u.lessons) {
        if (l.id == lessonId) return l;
      }
    }
    return null;
  }

  UnitItem? findUnit(String unitId) {
    for (final u in allUnits) {
      if (u.id == unitId) return u;
    }
    return null;
  }

  /// Returns the rolling window `[currentLesson, next1, next2]` across the unified path
  /// for Duolingo-style background audio prefetching.
  List<LessonItem> rollingWindowFromLesson(String lessonId, {int lookahead = 2}) {
    final flat = allUnits.expand((u) => u.lessons).toList(growable: false);
    final idx = flat.indexWhere((l) => l.id == lessonId);
    if (idx < 0) return flat.take(lookahead + 1).toList(growable: false);
    final end = (idx + 1 + lookahead).clamp(0, flat.length);
    return flat.sublist(idx, end);
  }
}

/// Deterministic builder that transforms a CEFR level's vocabulary shard into
/// Short thematic units with cumulative practice and a final review
/// appended seamlessly after the level's curated Grammar & Conversation core units.
class DynamicVocabPathBuilder {
  DynamicVocabPathBuilder._();

  static const int newWords = 4;
  static const int maxWordsPerUnit = 2 * newWords;

  static const _lessonIcons = <LessonIconType>[
    LessonIconType.star,
    LessonIconType.book,
    LessonIconType.headphones,
    LessonIconType.chat,
    LessonIconType.grammar,
  ];

  static UnifiedLevelPath build({
    required String courseId,
    required CourseSection section,
    required List<CefrVocabEntry> levelEntries,
  }) {
    final levelCode = CefrVocabBankRepository.levelCodeOf(section.level);
    final coreUnits = section.units;
    final vocabUnits = <UnitItem>[];
    final topicGroups = <TopicJumpGroup>[];
    final lessonEntriesById = <String, List<CefrVocabEntry>>{};
    final unitEntriesById = <String, List<CefrVocabEntry>>{};

    // Group 0: Core Grammar & Conversation Units
    if (coreUnits.isNotEmpty) {
      topicGroups.add(
        TopicJumpGroup(
          id: 'core_${courseId}_$levelCode',
          titleFa: 'گرامر و مکالمه پایه (${section.level.badge})',
          isCoreGrammar: true,
          firstUnitIndex: 0,
          unitCount: coreUnits.length,
          totalWords: 0,
          lessonIds: coreUnits.expand((u) => u.lessons.map((l) => l.id)).toList(growable: false),
        ),
      );
    }

    // Preserve exact topic order from the CEFR shard
    final topicOrder = <String>[];
    final entriesByTopic = <String, List<CefrVocabEntry>>{};
    for (final entry in levelEntries) {
      final topic = entry.topicFa.trim().isEmpty ? 'واژگان عمومی' : entry.topicFa.trim();
      if (!entriesByTopic.containsKey(topic)) {
        topicOrder.add(topic);
        entriesByTopic[topic] = <CefrVocabEntry>[];
      }
      entriesByTopic[topic]!.add(entry);
    }

    var nextUnitNumber = coreUnits.isNotEmpty
        ? coreUnits.map((u) => u.number).reduce((a, b) => a > b ? a : b) + 1
        : 1;



    for (var topicIdx = 0; topicIdx < topicOrder.length; topicIdx++) {
      final topicName = topicOrder[topicIdx];
      final topicWords = entriesByTopic[topicName]!;
      if (topicWords.isEmpty) continue;

      final partCount = (topicWords.length / maxWordsPerUnit).ceil();
      final topicFirstUnitIndex = coreUnits.length + vocabUnits.length;
      final topicLessonIds = <String>[];

      for (var partIdx = 0; partIdx < partCount; partIdx++) {
        final sliceStart = partIdx * maxWordsPerUnit;
        final sliceEnd = (sliceStart + maxWordsPerUnit).clamp(0, topicWords.length);
        final unitWords = topicWords.sublist(sliceStart, sliceEnd);

        // A previous 40-word unit had five lessons of eight words each.
        // Keep the completion key for the same eight words, never another topic slice.
        final legacyId = 'dv_${courseId}_${levelCode}_t${topicIdx + 1}_p${partIdx ~/ 5 + 1}_l${partIdx % 5 + 1}';
        final unitId = '${legacyId}_focus';
        final lessons = <LessonItem>[];
        final lessonCount = (unitWords.length / newWords).ceil();
        for (var lIdx = 0; lIdx < lessonCount; lIdx++) {
          final start = lIdx * newWords;
          final wEnd = (start + newWords).clamp(0, unitWords.length);
          final chunk = unitWords.sublist(0, wEnd);
          final lessonId = lIdx == lessonCount - 1 ? legacyId : '${legacyId}_intro';
          final preview = chunk.skip(start).take(2).map((e) => e.word).join('، ');
          final lessonTitle = lIdx == 0 ? 'آشنایی با $preview' : 'مرور و کاربرد · $preview';

          lessons.add(
            LessonItem(
              id: lessonId,
              unitId: unitId,
              orderIndex: lIdx,
              titleFa: lessonTitle,
              topicFa: topicName,
              iconType: _lessonIcons[lIdx % _lessonIcons.length],
              exercises: const [], // Dynamically generated on session start!
              isDynamicVocab: true,
              cefrLevelCode: levelCode,
              vocabStartIndex: sliceStart,
              vocabEndIndex: sliceStart + wEnd,
            ),
          );
          lessonEntriesById[lessonId] = chunk;
          topicLessonIds.add(lessonId);
        }

        // Final Unit Mastery Review node (TROPHY) covering all words in this unit
        final masteryId = '${unitId}_mastery';
        lessons.add(
          LessonItem(
            id: masteryId,
            unitId: unitId,
            orderIndex: lessons.length,
            titleFa: 'آزمون پایان یونیت $nextUnitNumber',
            topicFa: topicName,
            iconType: LessonIconType.trophy,
            exercises: const [],
            isDynamicVocab: true,
            cefrLevelCode: levelCode,
            vocabStartIndex: sliceStart,
            vocabEndIndex: sliceEnd,
            isUnitMasteryReview: true,
          ),
        );
        lessonEntriesById[masteryId] = unitWords;
        topicLessonIds.add(masteryId);

        final unitTitle = partCount > 1
            ? '$topicName · بخش ${partIdx + 1}'
            : topicName;
        final unitSubtitle =
            '${unitWords.length} واژه پرکاربرد سطح ${section.level.badge} · $lessonCount درس و آزمون پایان یونیت';
        final guideBuffer = StringBuffer()
          ..writeln('موضوع: $topicName (سطح ${section.level.badge})')
          ..writeln('تعداد واژگان این یونیت: ${unitWords.length} واژه استاندارد')
          ..writeln('')
          ..writeln('نمونه واژگان کلیدی این یونیت:');
        for (final w in unitWords.take(10)) {
          final pron = w.pronunciationFa.isNotEmpty ? ' (${w.pronunciationFa})' : '';
          guideBuffer.writeln('• ${w.word}$pron — ${w.meaningFa}');
        }

        final unit = UnitItem(
          id: unitId,
          number: nextUnitNumber,
          titleFa: unitTitle,
          subtitleFa: unitSubtitle,
          grammarGuideFa: guideBuffer.toString().trim(),
          lessons: lessons,
          timedChallengeTitleFa: 'چالش زمان‌دار · $unitTitle',
          timedChallengeSeconds: 90,
          timedExercises: const [],
          sourceKind: UnitSourceKind.vocab,
          topicFa: topicName,
          cefrLevelCode: levelCode,
          vocabWordCount: unitWords.length,
        );

        vocabUnits.add(unit);
        unitEntriesById[unitId] = unitWords;
        nextUnitNumber++;
      }

      topicGroups.add(
        TopicJumpGroup(
          id: 'topic_${courseId}_${levelCode}_${topicIdx + 1}',
          titleFa: topicName,
          isCoreGrammar: false,
          firstUnitIndex: topicFirstUnitIndex,
          unitCount: partCount,
          totalWords: topicWords.length,
          lessonIds: topicLessonIds,
        ),
      );
    }

    return UnifiedLevelPath(
      courseId: courseId,
      level: section.level,
      coreUnits: coreUnits,
      vocabUnits: vocabUnits,
      allUnits: <UnitItem>[...coreUnits, ...vocabUnits],
      topicGroups: topicGroups,
      levelEntries: levelEntries,
      lessonEntriesById: lessonEntriesById,
      unitEntriesById: unitEntriesById,
    );
  }
}
