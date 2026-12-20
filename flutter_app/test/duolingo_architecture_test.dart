import 'package:poland/system/art_index.dart';
import 'package:poland/system/level_art_pack.dart';
import 'package:poland/data/curriculum/visual_concept_catalog.dart';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:flutter_test/flutter_test.dart';
import 'package:poland/data/curriculum/cefr_vocab_bank_repository.dart';
import 'package:poland/data/curriculum/curriculum_progression.dart';
import 'package:poland/data/curriculum/curriculum_repository.dart';
import 'package:poland/data/curriculum/dynamic_session_engine.dart';
import 'package:poland/data/curriculum/dynamic_vocab_path_builder.dart';
import 'package:poland/data/local/poland_entities.dart';
import 'package:poland/data/models/models.dart';
import 'package:poland/system/audio_cache_io.dart';

List<CefrVocabEntry> _makeSyntheticEntries({int wordCount = 86}) {
  const topics = ['سلام و احوالپرسی', 'غذا و رستوران', 'سفر و حمل‌ونقل'];
  return List.generate(wordCount, (i) {
    final topic = topics[i % topics.length];
    return CefrVocabEntry(
      id: 'en_a1_${i + 1}',
      courseId: 'en',
      levelCode: 'a1',
      word: 'word_${i + 1}',
      meaningFa: 'معنی_${i + 1}',
      pronunciationFa: 'تلفظ_${i + 1}',
      posFa: 'اسم',
      topicFa: topic,
      exampleTarget: 'I use word_${i + 1} every day.',
      exampleFa: 'من هر روز از معنی_${i + 1} استفاده می‌کنم.',
    );
  });
}

void main() {
  for (final course in ['en', 'es', 'fr', 'de', 'ar', 'ru', 'tr', 'zh', 'hy']) {
    test('Visual vocabulary audit $course', () {
      final parsed = LanguageCourse.fromJson(jsonDecode(
        File('assets/curriculum/courses/$course.json').readAsStringSync(),
      ) as Map<String, dynamic>);
      var total = 0;
      var hits = 0;
      final concepts = <VisualConceptId>{};
      for (final level in ['a1', 'a2', 'b1', 'b2', 'c1', 'c2']) {
        final raw = File('assets/vocab/$course/$level.json').readAsStringSync();
        final words = CefrVocabBankRepository.parseShardJson(raw, courseId: course, levelCode: level);
        final section = parsed.sections.firstWhere((s) => s.level.badge.toLowerCase() == level);
        final images = LevelArtPack.forLevel(words, section);
        final bytes = images.fold<int>(0, (sum, id) => sum + artIndex[id]!.$2);
        // ignore: avoid_print
        print('ART_PACK $course $level ${images.length} $bytes');
        expect(bytes, greaterThan(0));
        total += words.length;
        for (final word in words) {
          final concept = VisualConceptCatalog.match(targetText: word.word, meaningFa: word.meaningFa);
          if (concept != null) {
            hits++;
            concepts.add(concept);
          }
        }
      }
      // ignore: avoid_print
      print('VISUAL_AUDIT $course $hits/$total concepts=${concepts.length}');
      expect(concepts, isNotEmpty);
    }, timeout: const Timeout(Duration(minutes: 3)));
  }
  group('1. Per-Language Sharded Manifest & Lazy Loading', () {
    test('manifest.json and all 9 per-language course shards exist and parse cleanly', () {
      final manifestFile = File('assets/curriculum/manifest.json');
      expect(manifestFile.existsSync(), isTrue);

      final manifest = jsonDecode(manifestFile.readAsStringSync()) as Map<String, dynamic>;
      final courses = (manifest['courseSummaries'] as List<dynamic>).cast<Map<String, dynamic>>();
      expect(courses.length, 9);

      final expectedIds = {'en', 'es', 'de', 'fr', 'tr', 'ar', 'ru', 'zh', 'hy'};
      final actualIds = courses.map((c) => c['id'] as String).toSet();
      expect(actualIds, expectedIds);

      for (final c in courses) {
        final summary = CourseSummary.fromJson(c);
        expect(summary.levels.length, 6);
        final shardFile = File('assets/curriculum/courses/${summary.id}.json');
        expect(shardFile.existsSync(), isTrue, reason: 'Missing shard for ${summary.id}');
        final parsed = LanguageCourse.fromJson(
          jsonDecode(shardFile.readAsStringSync()) as Map<String, dynamic>,
        );
        expect(parsed.id, summary.id);
        expect(parsed.sections.length, 6);
      }
    });

    test('single-language shard loads without requiring all 9 languages', () {
      CurriculumRepository.resetForTest();
      final enJson = File('assets/curriculum/courses/en.json').readAsStringSync();
      final enCourse = LanguageCourse.fromJson(jsonDecode(enJson) as Map<String, dynamic>);
      expect(enCourse.id, 'en');
      expect(enCourse.sections.first.level, CourseLevel.basic);
      expect(enCourse.sections.first.units.isNotEmpty, isTrue);
    });
  });

  group('2. DynamicVocabPathBuilder (8 words/lesson, 5+1 nodes/unit, Topic Quick-Jump)', () {
    late LanguageCourse enCourse;

    setUpAll(() {
      final enJson = File('assets/curriculum/courses/en.json').readAsStringSync();
      enCourse = LanguageCourse.fromJson(jsonDecode(enJson) as Map<String, dynamic>);
    });

    test('builds unified path preserving core units + cumulative four-word waves + mastery review', () {
      final section = enCourse.sections.first;
      final entries = _makeSyntheticEntries(wordCount: 86);

      final path = DynamicVocabPathBuilder.build(
        courseId: 'en',
        section: section,
        levelEntries: entries,
      );

      expect(path.coreUnits.length, section.units.length);
      expect(path.vocabUnits.isNotEmpty, isTrue);
      expect(path.allUnits.length, path.coreUnits.length + path.vocabUnits.length);
      expect(path.topicGroups.expand((g) => g.unitsIn(path.allUnits)).expand((u) => u.lessons).map((l) => l.id),
          orderedEquals(path.allUnits.expand((u) => u.lessons).map((l) => l.id)));
      // Core Grammar group + 3 distinct vocabulary topics = 4 groups
      expect(path.topicGroups.where((g) => !g.isCoreGrammar).length, 3);

      // Every non-mastery dynamic lesson has 1..8 words, covering 100% of entries
      final coveredWords = <String>{};
      for (final unit in path.vocabUnits) {
        expect(unit.isDynamicVocab, isTrue);
        expect(unit.sourceKind, UnitSourceKind.vocab);
        expect(unit.lessons.isNotEmpty, isTrue);
        expect(unit.lessons.last.isUnitMasteryReview, isTrue);

        final regularLessons = unit.lessons.where((l) => !l.isUnitMasteryReview).toList();
        expect(regularLessons.length, inInclusiveRange(1, 5));
        final seen = <String>{};
        for (final lesson in regularLessons) {
          expect(lesson.id.startsWith('dv_en_a1_'), isTrue);
          final lessonWords = path.entriesForLesson(lesson.id);
          expect(lessonWords.length, inInclusiveRange(1, 8));
          final ids = lessonWords.map((e) => e.id).toSet();
          expect(ids.containsAll(seen), isTrue);
          expect(ids.difference(seen).length, inInclusiveRange(1, 4));
          seen.addAll(ids);
          coveredWords.addAll(ids);
        }
      }
      expect(coveredWords.length, entries.length);
    });

    test('real English A1 1000-word CEFR shard builds ~25+ thematic vocab units cleanly', () {
      final rawShard = File('assets/vocab/en/a1.json').readAsStringSync();
      final entries = CefrVocabBankRepository.parseShardJson(
        rawShard,
        courseId: 'en',
        levelCode: 'a1',
      );
      final section = enCourse.sections.first;

      final path = DynamicVocabPathBuilder.build(
        courseId: 'en',
        section: section,
        levelEntries: entries,
      );

      expect(path.levelEntries.length, entries.length);
      expect(path.vocabUnits.length, greaterThanOrEqualTo(20));
      expect(path.topicGroups.where((g) => !g.isCoreGrammar).isNotEmpty, isTrue);

      final flatLessons = path.allUnits.expand((u) => u.lessons).toList();
      final window = path.rollingWindowFromLesson(flatLessons.first.id, lookahead: 2);
      expect(window.length, 3);
      expect(window[0].id, flatLessons[0].id);
      expect(window[1].id, flatLessons[1].id);
      expect(window[2].id, flatLessons[2].id);
    });

    test('progression unlocks both Core Unit 0 AND the first Dynamic Vocab Unit immediately', () {
      final section = enCourse.sections.first;
      final path = DynamicVocabPathBuilder.build(
        courseId: 'en',
        section: section,
        levelEntries: _makeSyntheticEntries(wordCount: 50),
      );

      const emptyProgress = <String, int>{};
      expect(
        CurriculumProgression.isUnitUnlockedInList(path.allUnits, 0, emptyProgress),
        isTrue,
      );
      final firstVocabUnitIdx = path.coreUnits.length;
      expect(
        CurriculumProgression.isUnitUnlockedInList(
          path.allUnits,
          firstVocabUnitIdx,
          emptyProgress,
        ),
        isTrue,
      );
      expect(
        CurriculumProgression.isLessonUnlockedInList(
          path.allUnits,
          firstVocabUnitIdx,
          0,
          emptyProgress,
        ),
        isTrue,
      );
    });
  });

  group('3. DynamicSessionEngine (12-16 exercises, Rounds 1-4, Weak-Word Interleaving)', () {
    final pool = _makeSyntheticEntries(wordCount: 48);
    final lessonEntries = pool.take(8).toList();
    const sampleLesson = LessonItem(
      id: 'dv_en_a1_t0_p0_l0',
      unitId: 'dv_en_a1_t0_p0',
      orderIndex: 0,
      titleFa: 'درس ۱: سلام و احوالپرسی',
      topicFa: 'سلام و احوالپرسی',
      iconType: LessonIconType.star,
      exercises: [],
      isDynamicVocab: true,
      cefrLevelCode: 'a1',
      vocabStartIndex: 0,
      vocabEndIndex: 8,
    );
    const weakWords = [
      WeakWordCandidate(
        targetWord: 'airport',
        meaningFa: 'فرودگاه',
        grammarTipFa: 'مرور اشتباه قبلی',
      ),
      WeakWordCandidate(
        targetWord: 'ticket',
        meaningFa: 'بلیط',
        grammarTipFa: 'مرور زمان‌بندی‌شده',
      ),
    ];

    test('Round 1 generates 12-16 exercises with VocabIntro + mixed drills + weak words', () {
      final ex = DynamicSessionEngine.buildDynamicVocabSession(
        lesson: sampleLesson,
        lessonEntries: lessonEntries,
        levelPool: pool,
        completionCount: 0,
        courseId: 'en',
        weakCandidates: weakWords,
      );

      expect(ex.length, inInclusiveRange(12, 16));
      expect(ex.whereType<VocabIntroExercise>().length, greaterThanOrEqualTo(4));
      expect(ex.whereType<MatchingPairsExercise>().length, greaterThanOrEqualTo(1));
      expect(ex.any((e) => e.id.contains('_weak_')), isTrue);
      for (final mc in ex.whereType<MultipleChoiceExercise>()) {
        expect(mc.options.length, 4);
        expect(mc.options.toSet().length, 4);
        expect(mc.options.contains(mc.correctAnswer), isTrue);
      }
    });

    test('Round 2 has ZERO VocabIntro cards and 12-16 active drills', () {
      final ex = DynamicSessionEngine.buildDynamicVocabSession(
        lesson: sampleLesson,
        lessonEntries: lessonEntries,
        levelPool: pool,
        completionCount: 1,
        courseId: 'en',
        weakCandidates: weakWords,
      );

      expect(ex.length, inInclusiveRange(12, 16));
      expect(ex.whereType<VocabIntroExercise>().isEmpty, isTrue);
      expect(ex.whereType<ListeningExercise>().isNotEmpty, isTrue);
    });

    test('Round 4 (Golden Mastery) includes hint-free TypeTranslation and Speaking', () {
      final ex = DynamicSessionEngine.buildDynamicVocabSession(
        lesson: sampleLesson,
        lessonEntries: lessonEntries,
        levelPool: pool,
        completionCount: 3,
        courseId: 'en',
        weakCandidates: weakWords,
      );

      expect(ex.length, inInclusiveRange(12, 16));
      expect(ex.whereType<VocabIntroExercise>().isEmpty, isTrue);
      expect(ex.whereType<TypeTranslationExercise>().isNotEmpty, isTrue);
      expect(ex.whereType<SpeakingExercise>().isNotEmpty, isTrue);
    });

    test('collectWeakCandidates merges mistakes and due review schedules without duplicates', () {
      final merged = DynamicSessionEngine.collectWeakCandidates(
        courseId: 'en',
        mistakes: const [
          MistakeEntity(
            mistakeKey: 'k1',
            courseId: 'en',
            promptFa: 'p',
            targetText: 'Water',
            correctAnswer: 'آب',
            userWrongAnswer: 'نان',
            grammarTipFa: 'tip',
            createdAtMillis: 100,
          ),
        ],
        dueReviews: const [
          ReviewWordScheduleEntity(
            wordKey: 'w1',
            courseId: 'en',
            cefrLevel: 'a1',
            targetText: 'water', // duplicate case-insensitive
            meaningFa: 'آب',
            pronunciationFa: 'واتر',
            grammarTipFa: '',
            sourceLessonId: 'l1',
            sourceLessonTitleFa: 'درس ۱',
            intervalDays: 2,
            learnedEpochDay: 8,
            lastReviewedEpochDay: 8,
            dueDateEpochDay: 10,
          ),
          ReviewWordScheduleEntity(
            wordKey: 'w2',
            courseId: 'en',
            cefrLevel: 'a1',
            targetText: 'Bread',
            meaningFa: 'نان',
            pronunciationFa: 'برد',
            grammarTipFa: '',
            sourceLessonId: 'l1',
            sourceLessonTitleFa: 'درس ۱',
            intervalDays: 4,
            learnedEpochDay: 6,
            lastReviewedEpochDay: 6,
            dueDateEpochDay: 10,
          ),
        ],
        excludeTargetsLower: const {},
        limit: 3,
      );

      expect(merged.length, 2);
      expect(merged.map((w) => w.targetWord.toLowerCase()).toList(), ['water', 'bread']);
    });
  });

  group('4. Global Bounded LRU Audio Cache (Cross-Language Eviction + Protected Window)', () {
    test('evicts oldest cross-language clips while preserving protected rolling-window keys', () async {
      final tempDir = await Directory.systemTemp.createTemp('poland_lru_test_');
      try {
        final cache = AudioFileCache(
          maxTotalBytes: 10 * 1024,
          overrideRootDir: tempDir,
        );

        final payload = Uint8List(3 * 1024); // 3 KB per clip
        await cache.writeBytes('en', 'old_clip_1', payload);
        await Future<void>.delayed(const Duration(milliseconds: 30));
        await cache.writeBytes('es', 'old_clip_2', payload);
        await Future<void>.delayed(const Duration(milliseconds: 30));
        await cache.writeBytes('de', 'active_window_1', payload);
        await Future<void>.delayed(const Duration(milliseconds: 30));
        await cache.writeBytes('de', 'active_window_2', payload);

        await cache.evictGlobalLru(
          maxBytes: 10 * 1024,
          protectedFullKeys: {'de:active_window_1', 'de:active_window_2'},
        );

        final stat = await cache.globalStat();
        expect(stat.totalBytes, lessThanOrEqualTo(10 * 1024));
        expect(await cache.hasClip('de', 'active_window_1'), isTrue);
        expect(await cache.hasClip('de', 'active_window_2'), isTrue);
        expect(await cache.hasClip('en', 'old_clip_1'), isFalse);
      } finally {
        if (await tempDir.exists()) {
          await tempDir.delete(recursive: true);
        }
      }
    });
  });
}
