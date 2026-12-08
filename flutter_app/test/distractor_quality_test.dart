import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:poland/data/curriculum/cefr_vocab_bank_repository.dart';
import 'package:poland/data/curriculum/curriculum_repository.dart';
import 'package:poland/data/curriculum/distractor_quality_filter.dart';
import 'package:poland/data/curriculum/dynamic_session_engine.dart';
import 'package:poland/data/curriculum/lesson_round_engine.dart';
import 'package:poland/data/local/poland_entities.dart';
import 'package:poland/data/models/models.dart';

const _allCourseIds = <String>['en', 'es', 'de', 'fr', 'tr', 'ru', 'hy', 'zh', 'ar'];

void _assertExerciseClean(
  Exercise ex, {
  required String courseId,
  required String contextLabel,
  Map<String, String>? targetToFaMap,
}) {
  if (ex is MultipleChoiceExercise) {
    final isPersian = !ex.isReverseFaToEn;
    expect(
      ex.options.length,
      greaterThanOrEqualTo(2),
      reason: '[$contextLabel] MC ${ex.id} must have >= 2 options',
    );
    expect(
      ex.options.any((o) => o.trim().toLowerCase() == ex.correctAnswer.trim().toLowerCase()),
      isTrue,
      reason: '[$contextLabel] MC ${ex.id} missing correctAnswer "${ex.correctAnswer}" in ${ex.options}',
    );
    for (final opt in ex.options) {
      expect(
        DistractorQualityFilter.isCleanOptionText(opt, referenceCorrect: ex.correctAnswer),
        isTrue,
        reason: '[$contextLabel] MC ${ex.id} has dirty option "$opt" in ${ex.options}',
      );
      expect(opt.contains('='), isFalse, reason: '[$contextLabel] MC ${ex.id} leaked "=" in "$opt"');
      expect(opt.contains('|'), isFalse, reason: '[$contextLabel] MC ${ex.id} leaked "|" in "$opt"');
    }
    for (var i = 0; i < ex.options.length; i++) {
      for (var j = i + 1; j < ex.options.length; j++) {
        expect(
          DistractorQualityFilter.areOptionsConflicting(
            ex.options[i],
            ex.options[j],
            isPersianOptions: isPersian,
            targetToFaMap: targetToFaMap,
          ),
          isFalse,
          reason:
              '[$contextLabel] MC ${ex.id} (target="${ex.targetText}", correct="${ex.correctAnswer}") '
              'has conflicting options "${ex.options[i]}" vs "${ex.options[j]}" in ${ex.options}',
        );
      }
    }
  } else if (ex is ListeningExercise) {
    final isPersian =
        ex.correctAnswer.trim().toLowerCase() != ex.targetText.trim().toLowerCase() &&
        DistractorQualityFilter.looksLikePersianOption(ex.correctAnswer, courseId);
    expect(
      ex.options.any((o) => o.trim().toLowerCase() == ex.correctAnswer.trim().toLowerCase()),
      isTrue,
      reason: '[$contextLabel] Listening ${ex.id} missing correctAnswer "${ex.correctAnswer}" in ${ex.options}',
    );
    for (final opt in ex.options) {
      expect(
        DistractorQualityFilter.isCleanOptionText(opt, referenceCorrect: ex.correctAnswer),
        isTrue,
        reason: '[$contextLabel] Listening ${ex.id} has dirty option "$opt"',
      );
      expect(opt.contains('='), isFalse);
      expect(opt.contains('|'), isFalse);
    }
    for (var i = 0; i < ex.options.length; i++) {
      for (var j = i + 1; j < ex.options.length; j++) {
        expect(
          DistractorQualityFilter.areOptionsConflicting(
            ex.options[i],
            ex.options[j],
            isPersianOptions: isPersian,
            targetToFaMap: targetToFaMap,
          ),
          isFalse,
          reason:
              '[$contextLabel] Listening ${ex.id} has conflicting options '
              '"${ex.options[i]}" vs "${ex.options[j]}" in ${ex.options}',
        );
      }
    }
  } else if (ex is FillBlankExercise) {
    for (final opt in ex.options) {
      expect(opt.contains('='), isFalse, reason: '[$contextLabel] FillBlank ${ex.id} leaked "="');
      expect(opt.contains('|'), isFalse, reason: '[$contextLabel] FillBlank ${ex.id} leaked "|"');
    }
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('DistractorQualityFilter core rules', () {
    test('rejects MatchingPairsExercise serialized strings containing = or |', () {
      const leaked =
          'Good morning=صبح بخیر | Good night=شب بخیر | Good afternoon=بعدازظهر بخیر | Good evening=عصر بخیر';
      expect(DistractorQualityFilter.isCleanOptionText(leaked), isFalse);
      expect(DistractorQualityFilter.isCleanOptionText('Hello=سلام'), isFalse);
      expect(DistractorQualityFilter.isCleanOptionText('a | b'), isFalse);
      expect(DistractorQualityFilter.isCleanOptionText('I ___ a student'), isFalse);
      expect(DistractorQualityFilter.isCleanOptionText('ببخشید (جلب توجه)'), isTrue);
      expect(DistractorQualityFilter.isCleanOptionText('شب بخیر'), isTrue);
    });

    test('detects apology/sorry synonym & parenthetical conflicts', () {
      expect(
        DistractorQualityFilter.arePersianOptionsConflicting('ببخشید', 'ببخشید (جلب توجه)'),
        isTrue,
      );
      expect(
        DistractorQualityFilter.arePersianOptionsConflicting('ببخشید', 'ببخشید (برای جلب توجه)'),
        isTrue,
      );
      expect(
        DistractorQualityFilter.arePersianOptionsConflicting('متأسفم', 'ببخشید'),
        isTrue,
      );
      expect(
        DistractorQualityFilter.arePersianOptionsConflicting('متأسفم', 'ببخشید (جلب توجه)'),
        isTrue,
      );
      expect(
        DistractorQualityFilter.arePersianOptionsConflicting('متأسفم / ببخشید', 'ببخشید'),
        isTrue,
      );
      expect(
        DistractorQualityFilter.arePersianOptionsConflicting('ببخشید / خواهش می‌کنم', 'متأسفم'),
        isTrue,
      );
      expect(
        DistractorQualityFilter.arePersianOptionsConflicting('عذر می‌خواهم', 'متأسفم'),
        isTrue,
      );
      // Greeting/farewell/thanks synonyms
      expect(
        DistractorQualityFilter.arePersianOptionsConflicting('سلام', 'سلام و خوش‌آمدگویی'),
        isTrue,
      );
      expect(
        DistractorQualityFilter.arePersianOptionsConflicting('ممنونم', 'سپاسگزارم'),
        isTrue,
      );
      expect(
        DistractorQualityFilter.arePersianOptionsConflicting('خداحافظ', 'فعلاً خداحافظ'),
        isTrue,
      );
    });

    test('preserves valid distinct options and intentional grammatical contrasts', () {
      expect(
        DistractorQualityFilter.arePersianOptionsConflicting('صبح بخیر', 'شب بخیر'),
        isFalse,
      );
      expect(
        DistractorQualityFilter.arePersianOptionsConflicting('عصر بخیر', 'بعدازظهر بخیر'),
        isFalse,
      );
      expect(
        DistractorQualityFilter.arePersianOptionsConflicting('او (آقا / پسر)', 'او (خانم)'),
        isFalse,
      );
      expect(
        DistractorQualityFilter.arePersianOptionsConflicting('مال او (آقا)', 'مال او (خانم)'),
        isFalse,
      );
      expect(
        DistractorQualityFilter.arePersianOptionsConflicting(
          'رفته (با وسیله نقلیه)',
          'رفته (پیاده)',
        ),
        isFalse,
      );
      expect(
        DistractorQualityFilter.arePersianOptionsConflicting(
          'ببخشید، لطفاً می‌خواهم حساب کنم.',
          'ببخشید، منو کجاست؟',
        ),
        isFalse,
      );
    });

    test('interleaveWeakWordsIntoCoreExercises NEVER leaks MatchingPairsExercise.correctAnswer', () {
      final base = <Exercise>[
        const VocabIntroExercise(
          id: 'i1',
          promptFa: 'کلمه جدید',
          targetText: 'Good morning',
          meaningFa: 'صبح بخیر',
          grammarTipFa: '',
        ),
        const MatchingPairsExercise(
          id: 'm1',
          promptFa: 'جفت کن',
          pairs: [
            ('Good morning', 'صبح بخیر'),
            ('Good night', 'شب بخیر'),
            ('Good afternoon', 'بعدازظهر بخیر'),
            ('Good evening', 'عصر بخیر'),
          ],
          grammarTipFa: '',
        ),
      ];
      final weak = <WeakWordCandidate>[
        const WeakWordCandidate(
          targetWord: 'Excuse me',
          meaningFa: 'ببخشید (جلب توجه)',
        ),
      ];

      final enriched = DynamicSessionEngine.interleaveWeakWordsIntoCoreExercises(
        baseExercises: base,
        weakCandidates: weak,
        courseId: 'en',
        lessonId: 'en_a1_u1_l3',
      );
      final injected = enriched.where((e) => e.id.contains('_weak_')).cast<MultipleChoiceExercise>().toList();
      expect(injected.length, 1);
      final mc = injected.first;
      expect(mc.options.length, 4);
      _assertExerciseClean(mc, courseId: 'en', contextLabel: 'screenshot_regression');
    });

    test('collectWeakCandidates filters out any legacy corrupted mistakes containing = or |', () {
      final dirtyMistakes = <MistakeEntity>[
        const MistakeEntity(
          mistakeKey: 'bad1',
          courseId: 'en',
          promptFa: 'match',
          targetText: 'Good morning',
          correctAnswer: 'Good morning=صبح بخیر | Good night=شب بخیر',
          userWrongAnswer: '',
          grammarTipFa: '',
          createdAtMillis: 1,
        ),
        const MistakeEntity(
          mistakeKey: 'good1',
          courseId: 'en',
          promptFa: 'mc',
          targetText: 'Sorry',
          correctAnswer: 'متأسفم',
          userWrongAnswer: 'سلام',
          grammarTipFa: '',
          createdAtMillis: 2,
        ),
      ];
      final picked = DynamicSessionEngine.collectWeakCandidates(
        courseId: 'en',
        mistakes: dirtyMistakes,
        dueReviews: const [],
        excludeTargetsLower: const {},
      );
      expect(picked.length, 1);
      expect(picked.first.targetWord, 'Sorry');
      expect(picked.first.meaningFa, 'متأسفم');
    });
  });

  group('All 9 languages exhaustive curriculum & round-engine audit', () {
    setUpAll(() async {
      CurriculumRepository.resetForTest();
      await CurriculumRepository.ensureLoaded();
    });

    for (final courseId in _allCourseIds) {
      test('[$courseId] every static exercise, timed challenge, and all 4 generated rounds are 100% clean and conflict-free', () {
        final course = CurriculumRepository.getCourse(courseId);
        expect(course.units, isNotEmpty);

        var checkedExercises = 0;
        for (final unit in course.units) {
          for (final ex in unit.timedExercises) {
            _assertExerciseClean(
              ex,
              courseId: courseId,
              contextLabel: '$courseId:${unit.id}:timed',
            );
            checkedExercises++;
          }
          for (final lesson in unit.lessons) {
            // 1. Verify raw sanitized lesson exercises
            for (final ex in lesson.exercises) {
              _assertExerciseClean(
                ex,
                courseId: courseId,
                contextLabel: '$courseId:${lesson.id}:raw',
              );
              checkedExercises++;
            }

            // 2. Verify all 4 LessonRoundEngine rounds (0..3 completions)
            for (var c = 0; c < 4; c++) {
              final roundExercises = LessonRoundEngine.buildExercisesForRound(
                lesson: lesson,
                completionCount: c,
                courseId: courseId,
              );
              for (final ex in roundExercises) {
                _assertExerciseClean(
                  ex,
                  courseId: courseId,
                  contextLabel: '$courseId:${lesson.id}:round${c + 1}',
                );
                checkedExercises++;
              }
            }
          }
        }
        expect(checkedExercises, greaterThan(500));
      });
    }

    test('en_a1_u1_l2 (Sorry / Excuse me lesson) never pairs ببخشید, ببخشید (جلب توجه), and متأسفم together', () {
      final lesson = CurriculumRepository.findLesson('en', 'en_a1_u1_l2');
      expect(lesson, isNotNull);

      for (var c = 0; c < 4; c++) {
        final exercises = LessonRoundEngine.buildExercisesForRound(
          lesson: lesson!,
          completionCount: c,
          courseId: 'en',
        );
        for (final ex in exercises) {
          if (ex is MultipleChoiceExercise) {
            final apologyCount = ex.options
                .where((o) => o.contains('ببخشید') || o.contains('متأسفم') || o.contains('متاسفم'))
                .length;
            expect(
              apologyCount,
              lessThanOrEqualTo(1),
              reason: 'Round ${c + 1} ${ex.id} had multiple apology options: ${ex.options}',
            );
            final targetApologyCount = ex.options
                .where((o) =>
                    o.toLowerCase() == 'sorry' || o.toLowerCase() == 'excuse me')
                .length;
            expect(
              targetApologyCount,
              lessThanOrEqualTo(1),
              reason: 'Round ${c + 1} ${ex.id} had both Sorry and Excuse me: ${ex.options}',
            );
          }
        }
      }
    });
  });

  group('All 9 languages dynamic CEFR vocab session audit', () {
    for (final courseId in _allCourseIds) {
      test('[$courseId] dynamic vocab sessions (A1) with sorry/apology words have zero conflicts', () {
        final file = File('assets/vocab/$courseId/a1.json');
        expect(file.existsSync(), isTrue, reason: 'Missing ${file.path}');
        final decoded = jsonDecode(file.readAsStringSync()) as Map<String, dynamic>;
        final rawEntries = (decoded['entries'] as List<dynamic>)
            .map((e) => CefrVocabEntry.fromJson(
                  e as Map<String, dynamic>,
                  courseId: courseId,
                  levelCode: 'a1',
                ))
            .toList(growable: false);
        expect(rawEntries.length, greaterThanOrEqualTo(16));

        // Build targetToFaMap for verification
        final targetToFaMap = <String, String>{
          for (final e in rawEntries)
            DistractorQualityFilter.normalizeTargetCore(e.word): e.meaningFa,
        };

        // Pick first 8 entries PLUS any apology/greeting entries to stress-test synonym clusters
        final stressEntries = <CefrVocabEntry>[
          ...rawEntries.where((e) =>
              e.meaningFa.contains('ببخشید') ||
              e.meaningFa.contains('متأسف') ||
              e.meaningFa.contains('سلام') ||
              e.meaningFa.contains('ممنون')).take(8),
        ];
        if (stressEntries.length < 8) {
          for (final e in rawEntries) {
            if (!stressEntries.contains(e) && stressEntries.length < 8) {
              stressEntries.add(e);
            }
          }
        }

        final dummyLesson = LessonItem(
          id: '${courseId}_a1_dyn_test',
          unitId: '${courseId}_a1_dyn_u1',
          orderIndex: 0,
          titleFa: 'تست واژگان',
          topicFa: 'تست',
          iconType: LessonIconType.book,
          exercises: const [],
          isDynamicVocab: true,
          cefrLevelCode: 'a1',
        );

        final weak = <WeakWordCandidate>[
          WeakWordCandidate(
            targetWord: stressEntries.first.word,
            meaningFa: stressEntries.first.meaningFa,
          ),
        ];

        for (var c = 0; c < 4; c++) {
          final session = DynamicSessionEngine.buildDynamicVocabSession(
            lesson: dummyLesson,
            lessonEntries: stressEntries,
            levelPool: rawEntries,
            completionCount: c,
            courseId: courseId,
            weakCandidates: weak,
          );
          for (final ex in session) {
            _assertExerciseClean(
              ex,
              courseId: courseId,
              contextLabel: 'dynamic:$courseId:r${c + 1}',
              targetToFaMap: targetToFaMap,
            );
          }
        }

        final boss = DynamicSessionEngine.buildTimedBossExercises(
          unitId: '${courseId}_boss_test',
          unitEntries: stressEntries,
          levelPool: rawEntries,
          courseId: courseId,
        );
        for (final ex in boss) {
          _assertExerciseClean(
            ex,
            courseId: courseId,
            contextLabel: 'dynamic:$courseId:boss',
            targetToFaMap: targetToFaMap,
          );
        }
      });
    }
  });
}
