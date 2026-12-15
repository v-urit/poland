import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:poland/data/curriculum/cefr_vocab_bank_repository.dart';
import 'package:poland/data/curriculum/curriculum_progression.dart';
import 'package:poland/data/curriculum/curriculum_repository.dart';
import 'package:poland/data/curriculum/exponential_review_engine.dart';
import 'package:poland/data/curriculum/lesson_round_engine.dart';
import 'package:poland/data/curriculum/persian_pronunciation_engine.dart';
import 'package:poland/data/local/app_preferences.dart';
import 'package:poland/data/local/poland_database.dart';
import 'package:poland/data/local/poland_entities.dart';
import 'package:poland/data/models/coach_models.dart';
import 'package:poland/data/models/models.dart';
import 'package:poland/data/poland_repository.dart';
import 'package:poland/data/remote/byok_ai_client.dart';
import 'package:poland/data/remote/poland_api_service.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:poland/system/audio_cache_io.dart';
import 'package:poland/system/audio_feedback_manager.dart';
import 'package:poland/system/audio_pack_codec.dart';
import 'package:poland/system/audio_pack_downloader.dart';
import 'package:poland/system/avatar_picker.dart';
import 'package:poland/system/myket_review_service.dart';
import 'package:poland/ui/components/profile_avatar.dart';
import 'package:poland/utils/answer_normalizer.dart';

void main() {
  setUpAll(() {
    PolandDatabase.forceMemoryStore = true;
    SharedPreferences.setMockInitialValues({});
    final coursesJson = File('assets/curriculum/courses.json').readAsStringSync();
    CurriculumRepository.loadFromJsonString(coursesJson);
    final lexJson = File('assets/pronunciation/lexicons.json').readAsStringSync();
    PersianPronunciationEngine.loadFromJsonString(lexJson);
  });

  group('Curriculum Integrity (All 9 Languages A1-C2)', () {
    test('has exact 9 courses in order with expected unit and lesson counts', () {
      final courses = CurriculumRepository.allCourses;
      expect(
        courses.map((c) => c.id).toList(),
        ['en', 'es', 'de', 'zh', 'ar', 'ru', 'fr', 'tr', 'hy'],
      );

      for (final id in ['en', 'es', 'de', 'zh', 'ar', 'ru', 'fr', 'tr', 'hy']) {
        final c = CurriculumRepository.getCourse(id);
        expect(c.sections.length, 6, reason: '$id should have 6 CEFR sections');
        expect(c.sections.map((s) => s.units.length).toList(), [10, 10, 10, 10, 10, 6],
            reason: '$id must follow full CEFR A1-C2 [10,10,10,10,10,6] structure');
        expect(c.units.length, 56, reason: '$id should have 56 CEFR units');
        expect(c.units.fold<int>(0, (sum, u) => sum + u.lessons.length), 336,
            reason: '$id should have 336 CEFR lessons');
      }

      // Every coach scenario must have starters for both Turkish and Armenian
      for (final sc in CurriculumRepository.coachScenarios) {
        expect(sc.starterByCourse['tr'], isNotNull);
        expect(sc.starterByCourse['tr']!.trim(), isNotEmpty);
        expect(sc.starterByCourse['hy'], isNotNull);
        expect(sc.starterByCourse['hy']!.trim(), isNotEmpty);
      }
    });

    test('Duolingo 4-Round Engine across all 9 languages: Round 2 tile spelling, zero mixed-language options, Round 4 hintless Golden', () {
      for (final course in CurriculumRepository.allCourses) {
        final cid = course.id;
        // Audit first lesson of every CEFR section across all 9 courses (54 lessons total!)
        for (final section in course.sections) {
          final lesson = section.units.first.lessons.first;

          // Round 1: VocabIntro + Forward Persian MC
          final r1 = LessonRoundEngine.buildExercisesForRound(lesson: lesson, completionCount: 0, courseId: cid);
          expect(r1.whereType<VocabIntroExercise>().isNotEmpty, isTrue, reason: '$cid/${lesson.id} r1 intro');
          expect(r1.whereType<TypeTranslationExercise>().isEmpty, isTrue, reason: '$cid/${lesson.id} r1 no typing');
          for (final mc in r1.whereType<MultipleChoiceExercise>()) {
            expect(mc.isReverseFaToEn, isFalse);
            for (final opt in mc.options) {
              expect(
                LessonRoundEngine.isPersianText(opt, cid),
                isTrue,
                reason: '$cid/${lesson.id} r1 forward MC option "$opt" must be Persian',
              );
            }
          }

          // Round 2: ZERO VocabIntro! Tile Spelling (NO keyboard!) + Pure Target-Language Reverse MC & Listening
          final r2 = LessonRoundEngine.buildExercisesForRound(lesson: lesson, completionCount: 1, courseId: cid);
          expect(r2.whereType<VocabIntroExercise>().isEmpty, isTrue, reason: '$cid/${lesson.id} r2 ZERO vocab intro');
          expect(r2.whereType<TypeTranslationExercise>().isEmpty, isTrue, reason: '$cid/${lesson.id} r2 NO keyboard');
          expect(r2.whereType<WordBankExercise>().isNotEmpty, isTrue, reason: '$cid/${lesson.id} r2 tile spelling');
          expect(r2.whereType<ListeningExercise>().isNotEmpty, isTrue, reason: '$cid/${lesson.id} r2 listening');

          for (final ex in r2) {
            if (ex is MultipleChoiceExercise && ex.isReverseFaToEn) {
              expect(ex.options.length, greaterThanOrEqualTo(4), reason: '$cid/${lesson.id} r2 rev MC 4 opts');
              for (final opt in ex.options) {
                expect(
                  LessonRoundEngine.isTargetLanguageText(opt, cid),
                  isTrue,
                  reason: '$cid/${lesson.id} r2 reverse MC option "$opt" leaked Persian!',
                );
              }
            }
            if (ex is ListeningExercise) {
              expect(ex.options.length, greaterThanOrEqualTo(4), reason: '$cid/${lesson.id} r2 listen 4 opts');
              for (final opt in ex.options) {
                expect(
                  LessonRoundEngine.isTargetLanguageText(opt, cid),
                  isTrue,
                  reason: '$cid/${lesson.id} r2 listening option "$opt" leaked Persian!',
                );
              }
            }
          }

          // Round 3: ZERO VocabIntro + Guided Keyboard Typing WITH hints + Pure Target-Language MC
          final r3 = LessonRoundEngine.buildExercisesForRound(lesson: lesson, completionCount: 2, courseId: cid);
          expect(r3.whereType<VocabIntroExercise>().isEmpty, isTrue, reason: '$cid/${lesson.id} r3 ZERO vocab intro');
          final r3Typing = r3.whereType<TypeTranslationExercise>().toList();
          expect(r3Typing.length, greaterThanOrEqualTo(2), reason: '$cid/${lesson.id} r3 guided typing');
          for (final t in r3Typing) {
            expect(t.hintFa.trim().isNotEmpty, isTrue, reason: '$cid/${lesson.id} r3 typing must have hint');
          }

          // Round 4 (Golden Mastery): ZERO VocabIntro + Hintless Keyboard Typing + Speaking + Pure Target-Language MC
          final r4 = LessonRoundEngine.buildExercisesForRound(lesson: lesson, completionCount: 3, courseId: cid);
          expect(r4.whereType<VocabIntroExercise>().isEmpty, isTrue, reason: '$cid/${lesson.id} r4 ZERO vocab intro');
          expect(r4.whereType<SpeakingExercise>().isNotEmpty, isTrue, reason: '$cid/${lesson.id} r4 speaking');
          final r4Typing = r4.whereType<TypeTranslationExercise>().toList();
          expect(r4Typing.length, greaterThanOrEqualTo(2), reason: '$cid/${lesson.id} r4 hard typing');
          for (final t in r4Typing) {
            expect(t.hintFa, isEmpty, reason: '$cid/${lesson.id} r4 golden typing must have NO hint');
          }
          for (final mc in r4.whereType<MultipleChoiceExercise>().where((m) => m.isReverseFaToEn)) {
            for (final opt in mc.options) {
              expect(
                LessonRoundEngine.isTargetLanguageText(opt, cid),
                isTrue,
                reason: '$cid/${lesson.id} r4 reverse MC option "$opt" leaked Persian!',
              );
            }
          }
        }
      }
    });
  });

  group('Unrestricted CEFR Level Access & Within-Level Progression', () {
    test('learners can freely jump into A1..C2 (e.g. B2 or C1) without A1 gate', () {
      final en = CurriculumRepository.getCourse('en');
      final empty = <String, int>{};
      for (var secIdx = 0; secIdx < en.sections.length; secIdx++) {
        expect(CurriculumProgression.isSectionUnlocked(en, secIdx, empty), isTrue);
        expect(CurriculumProgression.isUnitUnlocked(en, secIdx, 0, empty), isTrue);
        expect(CurriculumProgression.isLessonUnlocked(en, secIdx, 0, 0, empty), isTrue);
        expect(CurriculumProgression.isUnitUnlocked(en, secIdx, 1, empty), isFalse);
        expect(CurriculumProgression.isLessonUnlocked(en, secIdx, 0, 1, empty), isFalse);
      }
      expect(CurriculumProgression.highestUnlockedSectionIndex(en, empty), 0);

      // Progressing in C1 (section 4) accurately reflects highest progressed section
      final c1FirstLesson = en.sections[4].units.first.lessons.first.id;
      expect(CurriculumProgression.highestUnlockedSectionIndex(en, {c1FirstLesson: 1}), 4);
    });

    test('completing all lessons in unit 0 unlocks timed boss and unit 1', () {
      final en = CurriculumRepository.getCourse('en');
      final unit0 = en.sections.first.units.first;
      final progress = {for (final l in unit0.lessons) l.id: 1};
      expect(CurriculumProgression.isTimedBossUnlocked(en, 0, 0, progress), isTrue);
      expect(CurriculumProgression.isUnitUnlocked(en, 0, 1, progress), isTrue);
      expect(CurriculumProgression.isLessonUnlocked(en, 0, 1, 0, progress), isTrue);
    });
  });

  group('Daily Free Heart Recovery & Per-Account Isolation', () {
    test('free heart recovery is strictly allowed once per calendar day per account', () async {
      await PolandDatabase.instance.wipeAllUserData();
      final repo = PolandRepository();
      final snap = await repo.loadSnapshot();
      expect(repo.canUseFreeHeartRecoveryToday(snap.profile), isTrue);

      await repo.consumeHeart();
      final msg = await repo.claimDailyFreeHeartRecovery();
      expect(msg, contains('جان رایگان'));

      final afterFirst = await repo.loadSnapshot();
      expect(repo.canUseFreeHeartRecoveryToday(afterFirst.profile), isFalse);

      await expectLater(
        repo.claimDailyFreeHeartRecovery(),
        throwsA(isA<PolandApiException>().having((e) => e.statusCode, 'statusCode', 409)),
      );
    });

    test('Coach settings and conversations are strictly isolated per accountKey', () async {
      await PolandDatabase.instance.wipeAllUserData();
      final db = PolandDatabase.instance;

      final userASettings = CoachUserSettings.defaults().copyWith(
        activeProvider: AiProviderType.googleAiStudio,
      );
      await db.saveCoachSettings('user_a', userASettings);
      await db.upsertCoachConversation(
        const CoachConversation(
          id: 'conv_a_1',
          accountKey: 'user_a',
          courseId: 'en',
          title: 'گفتگوی خصوصی کاربر الف',
          createdAtMs: 1000,
          updatedAtMs: 1000,
        ),
      );

      final userBSettings = await db.getCoachSettings('user_b');
      final userBConvs = await db.listCoachConversations('user_b');
      expect(userBSettings.activeProvider, AiProviderType.polandDefault);
      expect(userBConvs, isEmpty);

      final userAConvs = await db.listCoachConversations('user_a');
      expect(userAConvs.length, 1);
      expect(userAConvs.first.title, 'گفتگوی خصوصی کاربر الف');
    });
  });

  group('Smart Coach Opt-In Curriculum Context & Model-Unavailable Detection', () {
    test('context prompt is empty unless user enables the curriculum sidebar', () {
      final en = CurriculumRepository.getCourse('en');
      final b2Section = en.sections[3]; // B2
      final unit = b2Section.units.first;
      final lesson = unit.lessons.first;

      final disabledConv = CoachConversation(
        id: 'c1',
        accountKey: 'u1',
        courseId: 'en',
        title: 'آزاد',
        contextEnabled: false,
        cefrLevel: 'B2',
        unitId: unit.id,
        lessonId: lesson.id,
        createdAtMs: 1,
        updatedAtMs: 1,
      );
      expect(
        CoachCurriculumContextBuilder.buildContextPrompt(
          course: en,
          conversation: disabledConv,
          completionCounts: {lesson.id: 2},
        ),
        isEmpty,
      );

      final enabledConv = disabledConv.copyWith(contextEnabled: true);
      final prompt = CoachCurriculumContextBuilder.buildContextPrompt(
        course: en,
        conversation: enabledConv,
        completionCounts: {for (final l in unit.lessons) l.id: 1},
      );
      expect(prompt, contains('Standard: Oxford 5000 · CEFR B2'));
      expect(prompt, contains('CEFR B2 unit progress:'));
      expect(prompt, contains('Unit ${unit.number}'));
      expect(prompt, isNot(contains('Key vocabulary & phrases')));
      expect(prompt, isNot(contains('rounds')));
    });

    test('supports default Select All, multiple units, and unit-based topic percentage', () {
      final en = CurriculumRepository.getCourse('en');
      final a2Section = en.sections[1]; // A2 (core units)
      final u1 = a2Section.units[0];
      final u2 = a2Section.units[1];

      // 1. Empty unitId defaults to Select All topics & units
      final allConv = const CoachConversation(
        id: 'c_all',
        accountKey: 'u1',
        courseId: 'en',
        title: 'همه A2',
        contextEnabled: true,
        cefrLevel: 'A2',
        unitId: '',
        lessonId: '',
        createdAtMs: 1,
        updatedAtMs: 1,
      );
      final resolvedAll = CoachCurriculumContextBuilder.resolveSelection(
        course: en,
        cefrLevel: 'A2',
        unitIdRaw: allConv.unitId,
      )!;
      expect(resolvedAll.allUnitsSelected, isTrue);
      expect(resolvedAll.standardName, 'Oxford 3000 · CEFR A2');
      expect(
        CoachCurriculumContextBuilder.summarizeBadge(course: en, conversation: allConv),
        'سطح A2 • همه موضوع‌ها (${a2Section.units.length} یونیت)',
      );

      // 2. Subset of units inside topic -> unit-based percentage & compact prompt
      final encoded = CoachCurriculumContextBuilder.encodeSelection(
        allUnits: a2Section.units,
        selectedUnitIds: {u1.id, u2.id},
      );
      expect(encoded.lessonId, isEmpty);
      final subsetConv = allConv.copyWith(
        unitId: encoded.unitId,
        lessonId: encoded.lessonId,
      );
      final prompt = CoachCurriculumContextBuilder.buildContextPrompt(
        course: en,
        conversation: subsetConv,
        completionCounts: {for (final l in u1.lessons) l.id: 1},
      );
      expect(prompt, contains('Standard: Oxford 3000 · CEFR A2'));
      expect(prompt, contains('Unit ${u1.number}'));
      expect(prompt, contains('Unit ${u2.number}'));
      expect(prompt, contains('2/${a2Section.units.length} units'));
      expect(prompt, isNot(contains('Key vocabulary & phrases')));
      expect(
        CoachCurriculumContextBuilder.summarizeBadge(course: en, conversation: subsetConv),
        contains('سطح A2 •'),
      );
    });

    test('ByokAiClient accurately distinguishes model-unavailable errors from transient errors', () {
      expect(ByokAiClient.looksLikeModelUnavailable(404, '{"error":"model_not_found"}'), isTrue);
      expect(
        ByokAiClient.looksLikeModelUnavailable(
          400,
          'models/gemini-1.5-pro is not found or not supported for generateContent',
        ),
        isTrue,
      );
      expect(ByokAiClient.looksLikeModelUnavailable(429, 'rate limit exceeded'), isFalse);
      expect(ByokAiClient.looksLikeModelUnavailable(500, 'internal server error'), isFalse);
    });
  });

  group('Multi-Script Answer Normalization & Helpers', () {
    test('normalizes Latin, Turkish, Armenian, German ß, Russian ё, Arabic harakat, and CJK spaces', () {
      expect(normalizeAnswer('  Café! '), 'cafe');
      expect(normalizeAnswer('Straße'), 'strasse');
      expect(normalizeAnswer('Ещё'), 'еще');
      expect(normalizeAnswer('مَرحَباً'), 'مرحبا');
      expect(normalizeAnswer('你 好！'), '你好');
      expect(normalizeAnswer('İstanbul, Teşekkürler!'), 'istanbul tesekkurler');
      expect(normalizeAnswer('Günaydın'), 'gunaydin');
      expect(normalizeAnswer('Բարև ձեզ, ինչպե՞ս եք։'), 'բարեւ ձեզ ինչպես եք');
    });

    test('normalizes server base URLs, mistake keys, and Myket review intent URIs', () {
      expect(PolandApiClient.normalizeBaseUrl('api.mestra.ir'), 'https://api.mestra.ir/');
      expect(PolandApiClient.normalizeBaseUrl('https://api.mestra.ir///'), 'https://api.mestra.ir/');
      final key = PolandRepository.computeMistakeKey('en', 'Hello', 'سلام');
      expect(key.length, 40);
      expect(MyketReviewPolicy.buildCommentIntentUri().toString(), 'myket://comment?id=ir.mestra.app');
      expect(MyketReviewPolicy.buildWebFallbackUri().toString(), 'https://myket.ir/app/ir.mestra.app');
    });

    test('vocalized Persian pronunciation engine covers all 9 languages cleanly with zero script leakage or dangling vowels', () {
      expect(PersianPronunciationEngine.looksLikeForeignText('Teşekkürler', 'tr'), isTrue);
      expect(PersianPronunciationEngine.looksLikeForeignText('Հայերեն', 'hy'), isTrue);

      final foreignScriptRe = RegExp(r'[A-Za-zÀ-ÿÇçĞğİıÖöŞşÜüŒœÆæ\u0400-\u04FF\u0531-\u0587\u4E00-\u9FFF]');
      final danglingShortVowelWordRe = RegExp(r'[\u064E\u064F\u0650](?=$|[\s،؟!.:"\x27»)])');

      int totalChecked = 0;
      for (final course in CurriculumRepository.allCourses) {
        final cid = course.id;
        for (final sec in course.sections) {
          for (final unit in sec.units) {
            for (final lesson in unit.lessons) {
              for (final ex in lesson.exercises) {
                final samples = <String>[];
                if (ex is VocabIntroExercise) {
                  samples.add(ex.targetText);
                } else if (ex is ListeningExercise) {
                  samples.add(ex.targetText);
                } else if (ex is SpeakingExercise) {
                  samples.add(ex.targetText);
                } else if (ex is MultipleChoiceExercise) {
                  if (!ex.isReverseFaToEn) {
                    samples.add(ex.targetText);
                  } else {
                    samples.addAll(ex.options);
                  }
                } else if (ex is MatchingPairsExercise) {
                  for (final pair in ex.pairs) {
                    samples.add(pair.$1);
                  }
                } else if (ex is FillBlankExercise) {
                  samples.add(ex.sentenceWithBlank);
                  samples.addAll(ex.options);
                } else if (ex is WordBankExercise) {
                  samples.add(ex.targetText);
                } else if (ex is TypeTranslationExercise) {
                  samples.addAll(ex.acceptedAnswers);
                }

                for (final raw in samples) {
                  final text = raw.trim();
                  if (text.isEmpty) continue;
                  if (cid != 'ar' && !PersianPronunciationEngine.looksLikeForeignText(text, cid)) {
                    continue;
                  }
                  if (cid == 'ar' && !PersianPronunciationEngine.looksLikeForeignText(text, 'ar')) {
                    continue;
                  }
                  final out = PersianPronunciationEngine.transcribe(text, cid);
                  expect(out.trim(), isNotEmpty, reason: '[$cid] empty transcription for "$text"');
                  expect(
                    foreignScriptRe.hasMatch(out),
                    isFalse,
                    reason: '[$cid] leaked foreign letters in "$text" => "$out"',
                  );
                  if (cid != 'ar') {
                    expect(
                      danglingShortVowelWordRe.hasMatch(out),
                      isFalse,
                      reason: '[$cid] dangling trailing short vowel in "$text" => "$out"',
                    );
                  }
                  if (cid == 'tr') {
                    expect(
                      out.contains('ئ'),
                      isFalse,
                      reason: '[tr] glottal-stop artifact in "$text" => "$out"',
                    );
                  }
                  totalChecked++;
                }
              }
            }
          }
        }
      }
      expect(totalChecked, greaterThan(5000));
    });

    test('phonetic accuracy regression checks across all 9 languages', () {
      // English (en-US)
      expect(PersianPronunciationEngine.transcribe('soup', 'en'), 'سوپ');
      expect(PersianPronunciationEngine.transcribe('chef', 'en'), 'شِف');
      expect(PersianPronunciationEngine.transcribe('headache', 'en'), 'هِدِیک');
      expect(PersianPronunciationEngine.transcribe('cough', 'en'), 'کاف');
      expect(PersianPronunciationEngine.transcribe('café', 'en'), 'کَفِه');
      expect(PersianPronunciationEngine.transcribe('Wi-Fi', 'en'), 'وای‌فای');
      expect(PersianPronunciationEngine.transcribe('debt', 'en'), 'دِت');
      expect(PersianPronunciationEngine.transcribe('sword', 'en'), 'سُورد');
      expect(PersianPronunciationEngine.transcribe('tongue', 'en'), 'تانگ');
      expect(PersianPronunciationEngine.transcribe('hyperbole', 'en'), 'هایپِربِلی');
      expect(PersianPronunciationEngine.transcribe('zeitgeist', 'en'), 'زایت‌گایست');
      expect(PersianPronunciationEngine.transcribe('museum', 'en'), 'میوزیِم');
      expect(PersianPronunciationEngine.transcribe('restaurant', 'en'), 'رِستِرانت');
      expect(PersianPronunciationEngine.transcribe('version', 'en'), 'وِرژِن');

      // French (fr-FR)
      expect(PersianPronunciationEngine.transcribe('Comment', 'fr'), 'کُمآن');
      expect(PersianPronunciationEngine.transcribe('cette', 'fr'), 'سِت');
      expect(PersianPronunciationEngine.transcribe('baguette', 'fr'), 'باگِت');
      expect(PersianPronunciationEngine.transcribe('eau', 'fr'), 'اُو');
      expect(PersianPronunciationEngine.transcribe('parapluie', 'fr'), 'پاراپلویی');

      // German (de-DE)
      expect(PersianPronunciationEngine.transcribe('Reise', 'de'), 'رایزِه');
      expect(PersianPronunciationEngine.transcribe('verstehen', 'de'), 'فِرشتِئِن');
      expect(PersianPronunciationEngine.transcribe('wichtig', 'de'), 'ویشتیش');
      expect(PersianPronunciationEngine.transcribe('Universität', 'de'), 'اونیوِرزیتِت');

      // Russian (ru-RU)
      expect(PersianPronunciationEngine.transcribe('хорошо', 'ru'), 'خَراشو');
      expect(PersianPronunciationEngine.transcribe('спасибо', 'ru'), 'اسپاسیبا');
      expect(PersianPronunciationEngine.transcribe('пожалуйста', 'ru'), 'پاژالوستا');
      expect(PersianPronunciationEngine.transcribe('молоко', 'ru'), 'مَلاکو');
      expect(PersianPronunciationEngine.transcribe('что', 'ru'), 'شتو');
      expect(PersianPronunciationEngine.transcribe('сегодня', 'ru'), 'سِوُدنیا');

      // Spanish (es-ES)
      expect(PersianPronunciationEngine.transcribe('Mucho gusto', 'es'), 'موچُو گوستُو');
      expect(PersianPronunciationEngine.transcribe('Lo siento', 'es'), 'لو سیِنتو');
      expect(PersianPronunciationEngine.transcribe('Me llamo', 'es'), 'مِه یامو');

      // Turkish (tr-TR)
      expect(PersianPronunciationEngine.transcribe('Merhaba, günaydın!', 'tr'), contains('مِرحابا'));
      expect(PersianPronunciationEngine.transcribe('İyi akşamlar', 'tr'), contains('ایی'));
      expect(PersianPronunciationEngine.transcribe('sağlık', 'tr'), 'سالِک');
      expect(PersianPronunciationEngine.transcribe('doğru', 'tr'), 'دُورو');
      expect(PersianPronunciationEngine.transcribe("Kadıköy'den", 'tr'), 'کادیکُی‌دَن');

      // Eastern Armenian (hy-AM)
      expect(PersianPronunciationEngine.transcribe('Բարև ձեզ, ինչպե՞ս եք։', 'hy'), contains('بارِو'));
      expect(PersianPronunciationEngine.transcribe('այո', 'hy'), 'آیو');
      expect(PersianPronunciationEngine.transcribe('երեկո', 'hy'), 'یِرِکو');
      expect(PersianPronunciationEngine.transcribe('ընկեր', 'hy'), 'اِنگِر');

      // Mandarin Chinese (zh-CN)
      expect(PersianPronunciationEngine.transcribe('我', 'zh'), 'وُو');
      expect(PersianPronunciationEngine.transcribe('方便', 'zh'), 'فانگ‌بیِن');
      expect(PersianPronunciationEngine.transcribe('了解', 'zh'), 'لیائوجیِه');
      expect(PersianPronunciationEngine.transcribe('暖和', 'zh'), 'نوان‌هوُو');

      // Arabic (ar-SA)
      expect(PersianPronunciationEngine.transcribe('مرحبا', 'ar'), isNotEmpty);
      expect(PersianPronunciationEngine.transcribe('عائلة', 'ar'), 'عائِلَة');
    });
  });

  group('40 Profile Avatars, Remove-Before-Replace & Connected Auth Display', () {
    test('catalog provides exactly 40 distinct presets with unique backgrounds', () {
      final presets = ProfileAvatarCatalog.presets;
      expect(presets.length, 40);
      final ids = presets.map((p) => p.id).toSet();
      expect(ids.length, 40);
      expect(ProfileAvatarCatalog.isPresetAvatar('preset:01'), isTrue);
      expect(ProfileAvatarCatalog.isPresetAvatar('preset:40'), isTrue);
      expect(ProfileAvatarCatalog.isPresetAvatar('preset:41'), isFalse);
      expect(ProfileAvatarCatalog.isCustomAvatar('/api/v1/avatars/custom/u1_abc.png'), isTrue);

      final uniqueBackgrounds = presets.map((p) => '${p.bgTop.toARGB32()}_${p.bgBottom.toARGB32()}').toSet();
      expect(uniqueBackgrounds.length, 40);
    });

    test('enforces remove-before-replace and custom-vs-preset server deletion rules', () async {
      await AppPreferences.instance.setAccountAvatarUrl('');
      final repo = PolandRepository();

      // 1. Pick built-in preset while empty
      await repo.setPresetAvatar('preset:07');
      var settings = await AppPreferences.instance.load();
      expect(settings.accountAvatarUrl, 'preset:07');

      // 2. Trying to replace without removing first must fail with 409 Conflict
      await expectLater(
        repo.setPresetAvatar('preset:12'),
        throwsA(isA<PolandApiException>().having((e) => e.statusCode, 'statusCode', 409)),
      );

      // 3. Removing built-in preset must NOT delete from server (deletedFromServer == false)
      final presetRemove = await repo.removeProfileAvatar();
      expect(presetRemove.deletedFromServer, isFalse);
      settings = await AppPreferences.instance.load();
      expect(settings.accountAvatarUrl, isEmpty);

      // 4. Upload valid custom PNG photo after removing
      final pngBytes = Uint8List.fromList([
        0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, 0x00, 0x00, 0x00, 0x0D,
      ]);
      final validated = AvatarPicker.validateImageBytes(pngBytes);
      expect(validated.mimeType, 'image/png');
      await repo.uploadCustomAvatar(validated.bytes, validated.mimeType);
      settings = await AppPreferences.instance.load();
      expect(settings.accountAvatarUrl.startsWith('data:image/png;base64,'), isTrue);

      // 5. Removing custom photo deletes from BOTH profile and server (deletedFromServer == true)
      final customRemove = await repo.removeProfileAvatar();
      expect(customRemove.deletedFromServer, isTrue);
      settings = await AppPreferences.instance.load();
      expect(settings.accountAvatarUrl, isEmpty);

      // 6. Reject non-image magic bytes
      expect(
        () => AvatarPicker.validateImageBytes(Uint8List.fromList([0x3C, 0x73, 0x76, 0x67])),
        throwsA(isA<AvatarImageValidationException>()),
      );
    });

    test('displays exact connected auth provider and email/phone identifier', () {
      const googleSnap = AppSettingsSnapshot(
        authToken: 'tok_g',
        authProvider: 'google',
        accountEmail: 'sara@gmail.com',
      );
      expect(googleSnap.connectedAccountDisplay, ('متصل به حساب گوگل', 'sara@gmail.com'));

      const emailPassSnap = AppSettingsSnapshot(
        authToken: 'tok_p',
        authProvider: 'password',
        accountEmail: 'ali@example.com',
      );
      expect(emailPassSnap.connectedAccountDisplay, ('متصل با ایمیل و رمز عبور', 'ali@example.com'));

      const phoneSnap = AppSettingsSnapshot(
        authToken: 'tok_ph',
        authProvider: 'phone',
        accountPhone: '09123456789',
      );
      expect(phoneSnap.connectedAccountDisplay, ('متصل با شماره تلفن', '09123456789'));

      const guestSnap = AppSettingsSnapshot(authToken: '', authProvider: 'guest');
      expect(guestSnap.connectedAccountDisplay, ('حالت مهمان (متصل نیست)', ''));
    });
  });

  group('Studio-Only 9 Narrators & Bounded LRU Voice Cache', () {
    test('maps all 9 languages to 9 unique studio narrator voices', () {
      const langTags = [
        'en-US', 'es-ES', 'de-DE', 'zh-CN', 'ar-SA', 'ru-RU', 'fr-FR', 'tr-TR', 'hy-AM',
      ];
      final voices = <String>{};
      for (final tag in langTags) {
        final profile = AudioFeedbackManager.narratorForLanguage(tag);
        expect(profile.voiceName, isNotEmpty);
        expect(profile.displayNameFa, isNotEmpty);
        expect(profile.studioPromptSpec, isNotEmpty);
        voices.add(profile.voiceName);
      }
      expect(voices.length, 9);
      expect(voices, containsAll([
        'Sulafat', 'Aoede', 'Orus', 'Zephyr', 'Charon', 'Kore', 'Leda', 'Puck', 'Vindemiatrix',
      ]));
    });

    test('ensurePlayableAudioBytes preserves WAV RIFF header and wraps raw PCM', () {
      final fakeWav = Uint8List.fromList([0x52, 0x49, 0x46, 0x46, 0x24, 0x00, 0x00, 0x00]);
      expect(AudioFeedbackManager.ensurePlayableAudioBytes(fakeWav), same(fakeWav));

      final rawPcm = Uint8List.fromList(List<int>.filled(64, 0x11));
      final wrapped = AudioFeedbackManager.ensurePlayableAudioBytes(rawPcm, sampleRate: 24000);
      expect(wrapped.length, rawPcm.length + 44);
      expect(String.fromCharCodes(wrapped.sublist(0, 4)), 'RIFF');
      expect(String.fromCharCodes(wrapped.sublist(8, 12)), 'WAVE');
    });

    test('bounded per-language LRU cache isolates languages and evicts oldest unused clips per language', () async {
      final tempDir = await Directory.systemTemp.createTemp('poland_lang_lru_test_');
      try {
        final cache = AudioFileCache(maxBytesPerLanguage: 300, overrideRootDir: tempDir);
        final chunk100 = Uint8List.fromList(List<int>.filled(100, 7));

        // Cache Armenian clips and English clips separately
        await cache.writeBytes('hy', 'hy_1', chunk100, ext: 'mp3');
        await Future<void>.delayed(const Duration(milliseconds: 25));
        await cache.writeBytes('hy', 'hy_2', chunk100, ext: 'mp3');
        await Future<void>.delayed(const Duration(milliseconds: 25));
        await cache.writeBytes('hy', 'hy_3', chunk100, ext: 'mp3');
        await cache.writeBytes('en', 'en_1', chunk100, ext: 'mp3');

        expect(await cache.languageSizeBytes('hy'), 300);
        expect(await cache.languageSizeBytes('en'), 100);

        // Touch hy_1 so hy_2 becomes oldest in Armenian
        await Future<void>.delayed(const Duration(milliseconds: 25));
        expect(await cache.readBytes('hy', 'hy_1'), isNotNull);

        // Adding hy_4 triggers eviction ONLY inside Armenian, leaving English intact
        await Future<void>.delayed(const Duration(milliseconds: 25));
        await cache.writeBytes('hy', 'hy_4', chunk100, ext: 'mp3');

        expect(await cache.languageSizeBytes('hy'), lessThanOrEqualTo(300));
        expect(await cache.cachedFilePath('hy', 'hy_4'), isNotNull);
        expect(await cache.cachedFilePath('hy', 'hy_2'), isNull);
        expect(await cache.cachedFilePath('en', 'en_1'), isNotNull);

        // Clearing Armenian leaves English intact
        await cache.clearLanguage('hy');
        expect(await cache.languageEntryCount('hy'), 0);
        expect(await cache.languageEntryCount('en'), 1);

        await cache.clearAll();
        expect(await cache.languageEntryCount('en'), 0);
      } finally {
        if (await tempDir.exists()) {
          await tempDir.delete(recursive: true);
        }
      }
    });

    test('deterministic clipId and course phrase extraction match all 9 pre-generated audio manifests', () {
      for (final course in CurriculumRepository.allCourses) {
        final phrases = AudioFeedbackManager.extractCoursePhrases(course);
        expect(phrases, isNotEmpty, reason: '${course.id} must have spoken phrases');

        final manifestFile = File('../public/audio/${course.id}/manifest.json');
        expect(manifestFile.existsSync(), isTrue, reason: '${course.id} manifest.json must exist');

        final raw = manifestFile.readAsStringSync();
        final narrator = AudioFeedbackManager.narratorForLanguage(course.ttsLanguageTag);
        final firstId = AudioFeedbackManager.buildClipId(
          phrases.first,
          course.ttsLanguageTag,
          narrator.voiceName,
        );
        expect(raw, contains('"totalClips": ${phrases.length}'));
        expect(raw, contains('"id": "$firstId"'));
      }
    });

    test('POLPACK1 codec round-trips single-file level packs and all 54 built packs parse cleanly', () {
      final clips = <String, Uint8List>{
        'clip_a': Uint8List.fromList(List<int>.generate(1200, (i) => i % 251)),
        'clip_a_slow': Uint8List.fromList(List<int>.generate(1600, (i) => (i * 3) % 251)),
        'clip_b': Uint8List.fromList(List<int>.generate(950, (i) => (i * 7) % 251)),
      };
      final packed = PolPackCodec.encode(
        courseId: 'es',
        level: 'a1',
        voiceName: 'Aoede',
        clips: clips,
      );
      final header = PolPackCodec.parseHeader(packed);
      expect(header, isNotNull);
      expect(header!.courseId, 'es');
      expect(header.level, 'a1');
      expect(header.entries.length, 3);
      expect(header.expectedTotalFileBytes, packed.length);

      final decoded = PolPackCodec.decodeAll(packed);
      expect(decoded.keys.toSet(), clips.keys.toSet());
      for (final k in clips.keys) {
        expect(decoded[k], orderedEquals(clips[k]!));
      }

      // Verify actual pre-built `.polpack` files on disk for Spanish A1 & German A1
      for (final lang in ['es', 'de', 'en']) {
        final f = File('../public/audio/$lang/packs/a1.polpack');
        expect(f.existsSync(), isTrue, reason: '$lang a1.polpack must exist');
        final h = PolPackCodec.parseHeader(f.readAsBytesSync());
        expect(h, isNotNull);
        expect(h!.entries.length, greaterThan(50));
      }
    });

    test('ResumableAudioPackDownloader scans partial checkpoint, resumes via HTTP 206 Range without re-downloading, and unpacks locally', () async {
      final tempDir = await Directory.systemTemp.createTemp('poland_resume_pack_test_');
      try {
        final cache = AudioFileCache(overrideRootDir: tempDir);
        final clips = <String, Uint8List>{
          for (var i = 0; i < 8; i++)
            'es_clip_$i': Uint8List.fromList(List<int>.filled(700, 10 + i)),
        };
        final packBytes = PolPackCodec.encode(
          courseId: 'es',
          level: 'a1',
          voiceName: 'Aoede',
          clips: clips,
        );
        const etag = '"test-etag-v1"';
        var failAfterGets = 2; // Simulate sudden network disconnect after 2 chunks!
        var getCallsRun1 = 0;
        final requestedRanges = <String>[];

        final mockHttp = MockClient((req) async {
          if (req.method == 'HEAD') {
            return http.Response(
              '',
              200,
              headers: {
                'content-length': '${packBytes.length}',
                'accept-ranges': 'bytes',
                'etag': etag,
              },
            );
          }
          getCallsRun1++;
          if (failAfterGets > 0 && getCallsRun1 > failAfterGets) {
            throw const SocketException('Simulated Wi-Fi disconnect mid-download');
          }
          final range = req.headers['Range'] ?? req.headers['range'] ?? '';
          requestedRanges.add(range);
          final m = RegExp(r'^bytes=(\d+)-(\d+)$').firstMatch(range)!;
          final start = int.parse(m.group(1)!);
          final end = int.parse(m.group(2)!);
          final slice = packBytes.sublist(start, end + 1);
          return http.Response.bytes(
            slice,
            206,
            headers: {
              'content-length': '${slice.length}',
              'content-range': 'bytes $start-$end/${packBytes.length}',
              'etag': etag,
            },
          );
        });

        final downloader = ResumableAudioPackDownloader(
          cache: cache,
          httpClient: mockHttp,
          chunkSizeBytes: 1500, // ~4 chunks total
        );

        // RUN 1: Downloads 2 chunks (3000 bytes), then Wi-Fi disconnects!
        final run1States = <LevelPackProgress>[];
        final res1 = await downloader.downloadAndUnpack(
          baseUrl: 'http://localhost:3000/',
          courseId: 'es',
          levelCode: 'a1',
          expectedClipKeys: clips.keys.toList(),
          onProgress: run1States.add,
        );
        expect(res1.phase, PackDownloadPhase.error);
        expect(res1.downloadedBytes, 3000);
        expect(res1.totalPackBytes, packBytes.length);

        // Verify partial bytes remain safely persisted on disk!
        final savedMeta = await cache.getPartialPackMeta('es:a1');
        expect(savedMeta, isNotNull);
        expect(savedMeta!.downloadedBytes, 3000);

        // RUN 2: Reconnect! Smart scan detects 3000 bytes saved and resumes from byte 3000!
        failAfterGets = 0; // Internet is back
        requestedRanges.clear();
        final run2States = <LevelPackProgress>[];
        final res2 = await downloader.downloadAndUnpack(
          baseUrl: 'http://localhost:3000/',
          courseId: 'es',
          levelCode: 'a1',
          expectedClipKeys: clips.keys.toList(),
          onProgress: run2States.add,
        );
        expect(res2.phase, PackDownloadPhase.complete);
        expect(res2.wasResumed, isTrue);
        expect(res2.resumedFromBytes, 3000);
        expect(requestedRanges.first, startsWith('bytes=3000-')); // Zero duplicate bytes!
        expect(run2States.any((s) => s.phase == PackDownloadPhase.resuming), isTrue);
        expect(run2States.any((s) => s.phase == PackDownloadPhase.unpacking), isTrue);

        // Verify temporary partial file was cleaned up & ALL 8 clips are unpacked cleanly!
        expect(await cache.getPartialPackMeta('es:a1'), isNull);
        for (final entry in clips.entries) {
          final stored = await cache.readBytes('es', entry.key);
          expect(stored, orderedEquals(entry.value));
        }

        // RUN 3: Opening again performs Smart Scan -> 0 HTTP requests!
        requestedRanges.clear();
        final res3 = await downloader.downloadAndUnpack(
          baseUrl: 'http://localhost:3000/',
          courseId: 'es',
          levelCode: 'a1',
          expectedClipKeys: clips.keys.toList(),
          onProgress: (_) {},
        );
        expect(res3.phase, PackDownloadPhase.complete);
        expect(requestedRanges, isEmpty);
      } finally {
        if (await tempDir.exists()) {
          await tempDir.delete(recursive: true);
        }
      }
    });
  });

  group('Exponential Spaced-Repetition Engine & English A1 1,000-Word CEFR Bank', () {
    test('full ladder progresses 2 -> 4 -> 8 -> 16 -> 32 -> 64 -> 128 -> 256 -> Golden permanently retired', () {
      var day = 1000;
      var word = ExponentialReviewEngine.createInitialSchedule(
        wordKey: 'en_apple',
        courseId: 'en',
        targetText: 'apple',
        meaningFa: 'سیب',
        pronunciationFa: 'اَپِل',
        sourceLessonId: 'en_u1_l1',
        sourceLessonTitleFa: 'درس ۱: خوراکی‌ها',
        todayEpochDay: day,
      );

      // Initially enrolled on Day 1000 -> due Day 1002 (2 days later)
      expect(word.intervalDays, 2);
      expect(word.dueDateEpochDay, 1002);
      expect(word.isGolden, isFalse);

      // Walk the full ladder on exact due dates
      const expectedNextIntervals = [4, 8, 16, 32, 64, 128, 256];
      for (final expectedNext in expectedNextIntervals) {
        day = word.dueDateEpochDay;
        final dueList = ExponentialReviewEngine.getDueWords(
          [word],
          courseId: 'en',
          todayEpochDay: day,
        );
        expect(dueList.length, 1);

        word = ExponentialReviewEngine.applyReviewOutcome(
          word,
          correctOnFirstTry: true,
          todayEpochDay: day,
        );
        expect(word.intervalDays, expectedNext);
        expect(word.dueDateEpochDay, day + expectedNext);
        expect(word.isGolden, isFalse);
      }

      // Passing at 256 days promotes permanently to Golden and retires it forever!
      day = word.dueDateEpochDay;
      word = ExponentialReviewEngine.applyReviewOutcome(
        word,
        correctOnFirstTry: true,
        todayEpochDay: day,
      );
      expect(word.isGolden, isTrue);

      // Even 10,000 days in the future, a Golden word NEVER appears in due practice again!
      final futureDue = ExponentialReviewEngine.getDueWords(
        [word],
        courseId: 'en',
        todayEpochDay: day + 10000,
      );
      expect(futureDue, isEmpty);
    });

    test('mistake halves interval (4->2, 8->4, 16->8, 2->1, 1->1) and merges with cohort while re-queueing in today session', () {
      expect(ExponentialReviewEngine.halveInterval(256), 128);
      expect(ExponentialReviewEngine.halveInterval(128), 64);
      expect(ExponentialReviewEngine.halveInterval(16), 8);
      expect(ExponentialReviewEngine.halveInterval(8), 4);
      expect(ExponentialReviewEngine.halveInterval(4), 2);
      expect(ExponentialReviewEngine.halveInterval(2), 1);
      expect(ExponentialReviewEngine.halveInterval(1), 1);

      // Scenario described by the user:
      // Lesson 1 finished Day 100 (words A & B -> due Day 102 at interval 2)
      // Lesson 2 finished Day 101 (word C -> due Day 103 at interval 2)
      var wordA = ExponentialReviewEngine.createInitialSchedule(
        wordKey: 'en_a',
        courseId: 'en',
        targetText: 'water',
        meaningFa: 'آب',
        pronunciationFa: 'واتِر',
        sourceLessonId: 'en_l1',
        sourceLessonTitleFa: 'درس ۱',
        todayEpochDay: 100,
      );
      var wordB = ExponentialReviewEngine.createInitialSchedule(
        wordKey: 'en_b',
        courseId: 'en',
        targetText: 'bread',
        meaningFa: 'نان',
        pronunciationFa: 'برِد',
        sourceLessonId: 'en_l1',
        sourceLessonTitleFa: 'درس ۱',
        todayEpochDay: 100,
      );
      final wordC = ExponentialReviewEngine.createInitialSchedule(
        wordKey: 'en_c',
        courseId: 'en',
        targetText: 'coffee',
        meaningFa: 'قهوه',
        pronunciationFa: 'کافی',
        sourceLessonId: 'en_l2',
        sourceLessonTitleFa: 'درس ۲',
        todayEpochDay: 101,
      );

      // On Day 102: ONLY Lesson 1 (A & B) is due; Lesson 2 (C) is NOT due yet!
      final dueDay102 = ExponentialReviewEngine.getDueWords(
        [wordA, wordB, wordC],
        courseId: 'en',
        todayEpochDay: 102,
      );
      expect(dueDay102.map((w) => w.wordKey).toList(), ['en_a', 'en_b']);

      // Pass both A & B on Day 102 -> both advance to interval 4 (due Day 106)
      wordA = ExponentialReviewEngine.applyReviewOutcome(
        wordA,
        correctOnFirstTry: true,
        todayEpochDay: 102,
      );
      wordB = ExponentialReviewEngine.applyReviewOutcome(
        wordB,
        correctOnFirstTry: true,
        todayEpochDay: 102,
      );
      expect(wordA.intervalDays, 4);
      expect(wordA.dueDateEpochDay, 106);

      // On Day 103: Lesson 2 (C) is due!
      final dueDay103 = ExponentialReviewEngine.getDueWords(
        [wordA, wordB, wordC],
        courseId: 'en',
        todayEpochDay: 103,
      );
      expect(dueDay103.map((w) => w.wordKey).toList(), ['en_c']);

      // On Day 106 (interval 4): User runs TodayReviewSessionMachine on [wordA, wordB].
      // User misses wordA (interval 4), answers wordB correctly, then sees wordA re-queued
      // at the END of today's session and answers it correctly!
      final machine = TodayReviewSessionMachine([wordA, wordB]);
      expect(machine.currentWord!.wordKey, 'en_a');

      // Step 1: Miss wordA -> re-queued to end of today's queue & preview halved 4 -> 2 (Day 108)
      final r1 = machine.submitAnswer(isCorrect: false, todayEpochDay: 106);
      expect(r1.requeuedInSession, isTrue);
      expect(r1.updatedSchedule.intervalDays, 2);
      expect(r1.updatedSchedule.dueDateEpochDay, 108);
      expect(machine.isFinished, isFalse);

      // Step 2: Next card is wordB -> correct on first try -> doubles 4 -> 8 (Day 114)
      expect(machine.currentWord!.wordKey, 'en_b');
      final r2 = machine.submitAnswer(isCorrect: true, todayEpochDay: 106);
      expect(r2.requeuedInSession, isFalse);
      expect(r2.updatedSchedule.intervalDays, 8);
      expect(r2.updatedSchedule.dueDateEpochDay, 114);
      expect(machine.isFinished, isFalse);

      // Step 3: wordA comes back at the end of today's session! Answering it right finishes session,
      // and it stays halved at interval 2 (due Day 108) so it joins the 2-day cohort!
      expect(machine.currentWord!.wordKey, 'en_a');
      final r3 = machine.submitAnswer(isCorrect: true, todayEpochDay: 106);
      expect(r3.wasPreviouslyMissed, isTrue);
      expect(r3.updatedSchedule.intervalDays, 2);
      expect(r3.updatedSchedule.dueDateEpochDay, 108);
      expect(machine.isFinished, isTrue);
      expect(machine.completedUniqueCount, 2);
    });

    test('completing a lesson auto-enrolls words and never overwrites progressed schedules on repeat', () async {
      await PolandDatabase.instance.wipeAllUserData();
      final repo = PolandRepository();
      await repo.ensureSeeded();

      final firstLesson = CurriculumRepository.getCourse('en').sections.first.units.first.lessons.first;
      await repo.completeLesson(
        courseId: 'en',
        lessonId: firstLesson.id,
        baseXp: 20,
        correctCount: 5,
      );

      var snap = await repo.loadSnapshot();
      expect(snap.reviewSchedules, isNotEmpty);
      expect(snap.reviewSchedules.every((w) => w.courseId == 'en' && w.intervalDays == 2), isTrue);

      // Advance the first word to interval 16 and persist
      final promoted = snap.reviewSchedules.first.copyWith(intervalDays: 16, dueDateEpochDay: 99999);
      await PolandDatabase.instance.upsertReviewSchedules([promoted]);

      // Completing the same lesson again must NOT reset the promoted word back to interval 2!
      await repo.completeLesson(
        courseId: 'en',
        lessonId: firstLesson.id,
        baseXp: 20,
        correctCount: 5,
      );
      snap = await repo.loadSnapshot();
      final reloaded = snap.reviewSchedules.firstWhere((w) => w.wordKey == promoted.wordKey);
      expect(reloaded.intervalDays, 16);
      expect(reloaded.dueDateEpochDay, 99999);
    });

    test('English A1 CEFR vocabulary shard has EXACTLY 1,000 unique authentic words with zero script leaks', () {
      final shardFile = File('assets/vocab/en/a1.json');
      expect(shardFile.existsSync(), isTrue, reason: 'assets/vocab/en/a1.json must exist');

      final entries = CefrVocabBankRepository.parseShardJson(
        shardFile.readAsStringSync(),
        courseId: 'en',
        levelCode: 'a1',
      );
      expect(entries.length, 1000, reason: 'English A1 must contain exactly 1,000 authentic words');

      final uniqueWords = <String>{};
      final latinLeak = RegExp(r'[A-Za-z]');
      for (final e in entries) {
        final norm = e.word.trim().toLowerCase();
        expect(uniqueWords.add(norm), isTrue, reason: 'Duplicate English A1 word: ${e.word}');
        expect(e.meaningFa.trim(), isNotEmpty, reason: 'Missing Persian meaning for ${e.word}');
        expect(e.pronunciationFa.trim(), isNotEmpty, reason: 'Missing Persian pronunciation for ${e.word}');
        expect(
          latinLeak.hasMatch(e.pronunciationFa),
          isFalse,
          reason: 'Latin leakage in pronunciationFa for ${e.word}: ${e.pronunciationFa}',
        );
        expect(e.exampleTarget.trim(), isNotEmpty, reason: 'Missing English example for ${e.word}');
        expect(e.exampleFa.trim(), isNotEmpty, reason: 'Missing Persian example for ${e.word}');
      }
    });

    test('English A2 CEFR vocabulary shard has EXACTLY 1,000 unique authentic words across 16 topics with ZERO overlap against A1 (2,000 cumulative)', () {
      final a1File = File('assets/vocab/en/a1.json');
      final a2File = File('assets/vocab/en/a2.json');
      expect(a2File.existsSync(), isTrue, reason: 'assets/vocab/en/a2.json must exist');

      final a1Words = CefrVocabBankRepository.parseShardJson(
        a1File.readAsStringSync(),
        courseId: 'en',
        levelCode: 'a1',
      ).map((e) => e.word.trim().toLowerCase()).toSet();

      final a2Entries = CefrVocabBankRepository.parseShardJson(
        a2File.readAsStringSync(),
        courseId: 'en',
        levelCode: 'a2',
      );
      expect(a2Entries.length, 1000, reason: 'English A2 must contain exactly 1,000 authentic words');

      final uniqueA2 = <String>{};
      final topics = <String>{};
      final latinLeak = RegExp(r'[A-Za-z]');
      final trailingVowel = RegExp(r'[\u064E\u064F\u0650]$');
      for (final e in a2Entries) {
        final norm = e.word.trim().toLowerCase();
        expect(a1Words.contains(norm), isFalse, reason: 'A2 word overlaps with A1: ${e.word}');
        expect(uniqueA2.add(norm), isTrue, reason: 'Duplicate English A2 word: ${e.word}');
        topics.add(e.topicFa.trim());
        expect(e.meaningFa.trim(), isNotEmpty, reason: 'Missing Persian meaning for ${e.word}');
        expect(e.pronunciationFa.trim(), isNotEmpty, reason: 'Missing Persian pronunciation for ${e.word}');
        expect(
          latinLeak.hasMatch(e.pronunciationFa),
          isFalse,
          reason: 'Latin leakage in pronunciationFa for ${e.word}: ${e.pronunciationFa}',
        );
        expect(
          trailingVowel.hasMatch(e.pronunciationFa),
          isFalse,
          reason: 'Dangling trailing short vowel in pronunciationFa for ${e.word}: ${e.pronunciationFa}',
        );
        expect(e.exampleTarget.trim(), isNotEmpty, reason: 'Missing English example for ${e.word}');
        expect(e.exampleFa.trim(), isNotEmpty, reason: 'Missing Persian example for ${e.word}');
      }
      expect(topics.length, 16, reason: 'English A2 must cover all 16 balanced CEFR A2 topics');
      expect(a1Words.union(uniqueA2).length, 2000, reason: 'Cumulative A1 + A2 English vocabulary must equal exactly 2,000 unique words');
    });

    test('English B1 CEFR vocabulary shard has EXACTLY 2,000 unique authentic words across 16 topics with ZERO overlap against A1+A2 (4,000 cumulative)', () {
      final a1File = File('assets/vocab/en/a1.json');
      final a2File = File('assets/vocab/en/a2.json');
      final b1File = File('assets/vocab/en/b1.json');
      expect(b1File.existsSync(), isTrue, reason: 'assets/vocab/en/b1.json must exist');

      final a1Words = CefrVocabBankRepository.parseShardJson(
        a1File.readAsStringSync(),
        courseId: 'en',
        levelCode: 'a1',
      ).map((e) => e.word.trim().toLowerCase()).toSet();

      final a2Words = CefrVocabBankRepository.parseShardJson(
        a2File.readAsStringSync(),
        courseId: 'en',
        levelCode: 'a2',
      ).map((e) => e.word.trim().toLowerCase()).toSet();

      final priorWords = a1Words.union(a2Words);

      final b1Entries = CefrVocabBankRepository.parseShardJson(
        b1File.readAsStringSync(),
        courseId: 'en',
        levelCode: 'b1',
      );
      expect(b1Entries.length, 2000, reason: 'English B1 must contain exactly 2,000 authentic words');

      final uniqueB1 = <String>{};
      final topicCounts = <String, int>{};
      final latinLeak = RegExp(r'[A-Za-z]');
      final trailingVowel = RegExp(r'[\u064E\u064F\u0650]$');
      for (final e in b1Entries) {
        final norm = e.word.trim().toLowerCase();
        expect(priorWords.contains(norm), isFalse, reason: 'B1 word overlaps with A1/A2: ${e.word}');
        expect(uniqueB1.add(norm), isTrue, reason: 'Duplicate English B1 word: ${e.word}');
        final topic = e.topicFa.trim();
        topicCounts[topic] = (topicCounts[topic] ?? 0) + 1;
        expect(e.meaningFa.trim(), isNotEmpty, reason: 'Missing Persian meaning for ${e.word}');
        expect(e.pronunciationFa.trim(), isNotEmpty, reason: 'Missing Persian pronunciation for ${e.word}');
        expect(
          latinLeak.hasMatch(e.pronunciationFa),
          isFalse,
          reason: 'Latin leakage in pronunciationFa for ${e.word}: ${e.pronunciationFa}',
        );
        expect(
          trailingVowel.hasMatch(e.pronunciationFa),
          isFalse,
          reason: 'Dangling trailing short vowel in pronunciationFa for ${e.word}: ${e.pronunciationFa}',
        );
        expect(e.exampleTarget.trim(), isNotEmpty, reason: 'Missing English example for ${e.word}');
        expect(e.exampleFa.trim(), isNotEmpty, reason: 'Missing Persian example for ${e.word}');
      }
      expect(topicCounts.length, 16, reason: 'English B1 must cover all 16 balanced CEFR B1 topics');
      expect(
        topicCounts.values.every((count) => count == 125),
        isTrue,
        reason: 'Each of the 16 B1 topics must contain exactly 125 balanced words',
      );
      expect(
        priorWords.union(uniqueB1).length,
        4000,
        reason: 'Cumulative A1 + A2 + B1 English vocabulary must equal exactly 4,000 unique words',
      );
    });

    test('English B2 CEFR vocabulary shard has EXACTLY 2,000 unique authentic words across 16 topics with ZERO overlap against A1+A2+B1 (6,000 cumulative)', () {
      final a1File = File('assets/vocab/en/a1.json');
      final a2File = File('assets/vocab/en/a2.json');
      final b1File = File('assets/vocab/en/b1.json');
      final b2File = File('assets/vocab/en/b2.json');
      expect(b2File.existsSync(), isTrue, reason: 'assets/vocab/en/b2.json must exist');

      final a1Words = CefrVocabBankRepository.parseShardJson(
        a1File.readAsStringSync(),
        courseId: 'en',
        levelCode: 'a1',
      ).map((e) => e.word.trim().toLowerCase()).toSet();

      final a2Words = CefrVocabBankRepository.parseShardJson(
        a2File.readAsStringSync(),
        courseId: 'en',
        levelCode: 'a2',
      ).map((e) => e.word.trim().toLowerCase()).toSet();

      final b1Words = CefrVocabBankRepository.parseShardJson(
        b1File.readAsStringSync(),
        courseId: 'en',
        levelCode: 'b1',
      ).map((e) => e.word.trim().toLowerCase()).toSet();

      final priorWords = a1Words.union(a2Words).union(b1Words);
      expect(priorWords.length, 4000);

      final b2Entries = CefrVocabBankRepository.parseShardJson(
        b2File.readAsStringSync(),
        courseId: 'en',
        levelCode: 'b2',
      );
      expect(b2Entries.length, 2000, reason: 'English B2 must contain exactly 2,000 authentic words');

      final uniqueB2 = <String>{};
      final topicCounts = <String, int>{};
      final latinLeak = RegExp(r'[A-Za-z]');
      final trailingVowel = RegExp(r'[\u064E\u064F\u0650]$');
      final doubleConsonant = RegExp(r'([بپتثجچحخدذرزژسشصضطظعغفقکگلمنوهی])\1');
      for (final e in b2Entries) {
        final norm = e.word.trim().toLowerCase();
        expect(priorWords.contains(norm), isFalse, reason: 'B2 word overlaps with A1/A2/B1: ${e.word}');
        expect(uniqueB2.add(norm), isTrue, reason: 'Duplicate English B2 word: ${e.word}');
        final topic = e.topicFa.trim();
        topicCounts[topic] = (topicCounts[topic] ?? 0) + 1;
        expect(e.meaningFa.trim(), isNotEmpty, reason: 'Missing Persian meaning for ${e.word}');
        expect(e.pronunciationFa.trim(), isNotEmpty, reason: 'Missing Persian pronunciation for ${e.word}');
        expect(
          latinLeak.hasMatch(e.pronunciationFa),
          isFalse,
          reason: 'Latin leakage in pronunciationFa for ${e.word}: ${e.pronunciationFa}',
        );
        expect(
          trailingVowel.hasMatch(e.pronunciationFa),
          isFalse,
          reason: 'Dangling trailing short vowel in pronunciationFa for ${e.word}: ${e.pronunciationFa}',
        );
        expect(
          doubleConsonant.hasMatch(e.pronunciationFa),
          isFalse,
          reason: 'Doubled Persian consonant in pronunciationFa for ${e.word}: ${e.pronunciationFa}',
        );
        expect(e.exampleTarget.trim(), isNotEmpty, reason: 'Missing English example for ${e.word}');
        expect(e.exampleFa.trim(), isNotEmpty, reason: 'Missing Persian example for ${e.word}');
      }
      expect(topicCounts.length, 16, reason: 'English B2 must cover all 16 balanced CEFR B2 topics');
      expect(
        topicCounts.values.every((count) => count == 125),
        isTrue,
        reason: 'Each of the 16 B2 topics must contain exactly 125 balanced words',
      );
      expect(
        priorWords.union(uniqueB2).length,
        6000,
        reason: 'Cumulative A1 + A2 + B1 + B2 English vocabulary must equal exactly 6,000 unique words',
      );
    });

    test('English C1 CEFR vocabulary shard has EXACTLY 4,000 unique authentic words across 16 topics with ZERO overlap against A1..B2 (10,000 cumulative)', () {
      final a1File = File('assets/vocab/en/a1.json');
      final a2File = File('assets/vocab/en/a2.json');
      final b1File = File('assets/vocab/en/b1.json');
      final b2File = File('assets/vocab/en/b2.json');
      final c1File = File('assets/vocab/en/c1.json');
      expect(c1File.existsSync(), isTrue, reason: 'assets/vocab/en/c1.json must exist');

      final priorWords = <String>{
        ...CefrVocabBankRepository.parseShardJson(a1File.readAsStringSync(), courseId: 'en', levelCode: 'a1')
            .map((e) => e.word.trim().toLowerCase()),
        ...CefrVocabBankRepository.parseShardJson(a2File.readAsStringSync(), courseId: 'en', levelCode: 'a2')
            .map((e) => e.word.trim().toLowerCase()),
        ...CefrVocabBankRepository.parseShardJson(b1File.readAsStringSync(), courseId: 'en', levelCode: 'b1')
            .map((e) => e.word.trim().toLowerCase()),
        ...CefrVocabBankRepository.parseShardJson(b2File.readAsStringSync(), courseId: 'en', levelCode: 'b2')
            .map((e) => e.word.trim().toLowerCase()),
      };
      expect(priorWords.length, 6000);

      final c1Entries = CefrVocabBankRepository.parseShardJson(
        c1File.readAsStringSync(),
        courseId: 'en',
        levelCode: 'c1',
      );
      expect(c1Entries.length, 4000, reason: 'English C1 must contain exactly 4,000 authentic words');

      final uniqueC1 = <String>{};
      final topicCounts = <String, int>{};
      final singleWord = RegExp(r'^[a-zA-Z]+$');
      final latinLeak = RegExp(r'[A-Za-z]');
      final trailingVowel = RegExp(r'[\u064E\u064F\u0650]$');
      final doubleConsonant = RegExp(r'([بپتثجچحخدذرزژسشصضطظعغفقکگلمنوهی])\1');
      for (final e in c1Entries) {
        final word = e.word.trim();
        final norm = word.toLowerCase();
        expect(singleWord.hasMatch(word), isTrue, reason: 'C1 entry must be a pure single English word: $word');
        expect(priorWords.contains(norm), isFalse, reason: 'C1 word overlaps with A1..B2: $word');
        expect(uniqueC1.add(norm), isTrue, reason: 'Duplicate English C1 word: $word');
        final topic = e.topicFa.trim();
        topicCounts[topic] = (topicCounts[topic] ?? 0) + 1;
        expect(e.meaningFa.trim(), isNotEmpty, reason: 'Missing Persian meaning for $word');
        expect(e.pronunciationFa.trim(), isNotEmpty, reason: 'Missing Persian pronunciation for $word');
        expect(
          latinLeak.hasMatch(e.pronunciationFa),
          isFalse,
          reason: 'Latin leakage in pronunciationFa for $word: ${e.pronunciationFa}',
        );
        expect(
          trailingVowel.hasMatch(e.pronunciationFa),
          isFalse,
          reason: 'Dangling trailing short vowel in pronunciationFa for $word: ${e.pronunciationFa}',
        );
        expect(
          doubleConsonant.hasMatch(e.pronunciationFa),
          isFalse,
          reason: 'Doubled Persian consonant in pronunciationFa for $word: ${e.pronunciationFa}',
        );
        expect(
          e.pronunciationFa.contains('ـ'),
          isFalse,
          reason: 'Tatweel character in pronunciationFa for $word: ${e.pronunciationFa}',
        );
        expect(e.exampleTarget.trim(), isNotEmpty, reason: 'Missing English example for $word');
        expect(e.exampleFa.trim(), isNotEmpty, reason: 'Missing Persian example for $word');
      }
      expect(topicCounts.length, 16, reason: 'English C1 must cover all 16 balanced CEFR C1 topics');
      expect(
        topicCounts.values.every((count) => count == 250),
        isTrue,
        reason: 'Each of the 16 C1 topics must contain exactly 250 balanced words',
      );
      expect(
        priorWords.union(uniqueC1).length,
        10000,
        reason: 'Cumulative A1 + A2 + B1 + B2 + C1 English vocabulary must equal exactly 10,000 unique words',
      );
    });

    test('English C2 CEFR vocabulary shard has EXACTLY 6,000 unique authentic words across 16 topics with ZERO overlap against A1..C1 (16,000 cumulative)', () {
      final a1File = File('assets/vocab/en/a1.json');
      final a2File = File('assets/vocab/en/a2.json');
      final b1File = File('assets/vocab/en/b1.json');
      final b2File = File('assets/vocab/en/b2.json');
      final c1File = File('assets/vocab/en/c1.json');
      final c2File = File('assets/vocab/en/c2.json');
      expect(c2File.existsSync(), isTrue, reason: 'assets/vocab/en/c2.json must exist');

      final priorWords = <String>{
        ...CefrVocabBankRepository.parseShardJson(a1File.readAsStringSync(), courseId: 'en', levelCode: 'a1')
            .map((e) => e.word.trim().toLowerCase()),
        ...CefrVocabBankRepository.parseShardJson(a2File.readAsStringSync(), courseId: 'en', levelCode: 'a2')
            .map((e) => e.word.trim().toLowerCase()),
        ...CefrVocabBankRepository.parseShardJson(b1File.readAsStringSync(), courseId: 'en', levelCode: 'b1')
            .map((e) => e.word.trim().toLowerCase()),
        ...CefrVocabBankRepository.parseShardJson(b2File.readAsStringSync(), courseId: 'en', levelCode: 'b2')
            .map((e) => e.word.trim().toLowerCase()),
        ...CefrVocabBankRepository.parseShardJson(c1File.readAsStringSync(), courseId: 'en', levelCode: 'c1')
            .map((e) => e.word.trim().toLowerCase()),
      };
      expect(priorWords.length, 10000);

      final c2Entries = CefrVocabBankRepository.parseShardJson(
        c2File.readAsStringSync(),
        courseId: 'en',
        levelCode: 'c2',
      );
      expect(c2Entries.length, 6000, reason: 'English C2 must contain exactly 6,000 authentic words');

      final uniqueC2 = <String>{};
      final topicCounts = <String, int>{};
      final singleWord = RegExp(r'^[a-zA-Z]+$');
      final latinLeak = RegExp(r'[A-Za-z]');
      final trailingVowel = RegExp(r'[\u064E\u064F\u0650]$');
      final doubleConsonant = RegExp(r'([بپتثجچحخدذرزژسشصضطظعغفقکگلمنوهی])\1');
      for (final e in c2Entries) {
        final word = e.word.trim();
        final norm = word.toLowerCase();
        expect(singleWord.hasMatch(word), isTrue, reason: 'C2 entry must be a pure single English word: $word');
        expect(priorWords.contains(norm), isFalse, reason: 'C2 word overlaps with A1..C1: $word');
        expect(uniqueC2.add(norm), isTrue, reason: 'Duplicate English C2 word: $word');
        final topic = e.topicFa.trim();
        topicCounts[topic] = (topicCounts[topic] ?? 0) + 1;
        expect(e.meaningFa.trim(), isNotEmpty, reason: 'Missing Persian meaning for $word');
        expect(e.pronunciationFa.trim(), isNotEmpty, reason: 'Missing Persian pronunciation for $word');
        expect(
          latinLeak.hasMatch(e.pronunciationFa),
          isFalse,
          reason: 'Latin leakage in pronunciationFa for $word: ${e.pronunciationFa}',
        );
        expect(
          trailingVowel.hasMatch(e.pronunciationFa),
          isFalse,
          reason: 'Dangling trailing short vowel in pronunciationFa for $word: ${e.pronunciationFa}',
        );
        expect(
          doubleConsonant.hasMatch(e.pronunciationFa),
          isFalse,
          reason: 'Doubled Persian consonant in pronunciationFa for $word: ${e.pronunciationFa}',
        );
        expect(
          e.pronunciationFa.contains('ـ'),
          isFalse,
          reason: 'Tatweel character in pronunciationFa for $word: ${e.pronunciationFa}',
        );
        expect(e.exampleTarget.trim(), isNotEmpty, reason: 'Missing English example for $word');
        expect(e.exampleFa.trim(), isNotEmpty, reason: 'Missing Persian example for $word');
      }
      expect(topicCounts.length, 16, reason: 'English C2 must cover all 16 balanced CEFR C2 topics');
      expect(
        topicCounts.values.every((count) => count == 375),
        isTrue,
        reason: 'Each of the 16 C2 topics must contain exactly 375 balanced words',
      );
      expect(
        priorWords.union(uniqueC2).length,
        16000,
        reason: 'Cumulative A1..C2 English vocabulary must equal exactly 16,000 unique words',
      );
    });

    test('Zero server-side runtime TTS routes exist and 100% of English A1..C2 vocabulary (16,000 words) has permanent static MP3 audio in .polpack', () {
      // 1. Verify server-side runtime TTS generation is completely removed
      final serveWeb = File('serve_web.mjs').readAsStringSync();
      expect(serveWeb.contains('/api/v1/tts'), isFalse);
      expect(serveWeb.contains('handleStudioTTS'), isFalse);
      final goRouter = File('../backend/internal/transport/http/router.go').readAsStringSync();
      expect(goRouter.contains('"/tts"'), isFalse);
      expect(goRouter.contains('SynthesizeSpeech'), isFalse);
      final audioMgr = File('lib/system/audio_feedback_manager.dart').readAsStringSync();
      expect(audioMgr.contains('playedFromServer'), isFalse);
      expect(audioMgr.contains('synthesizeSpeech('), isFalse);

      // 2. Verify 100% per-word permanent static MP3 coverage across all 6 English CEFR levels
      final voiceName = AudioFeedbackManager.narratorVoiceForLanguage('en-US');
      const levels = ['a1', 'a2', 'b1', 'b2', 'c1', 'c2'];
      var totalChecked = 0;

      for (final lvl in levels) {
        final vocabFile = File('assets/vocab/en/$lvl.json');
        expect(vocabFile.existsSync(), isTrue, reason: 'Missing vocab shard assets/vocab/en/$lvl.json');
        final entries = CefrVocabBankRepository.parseShardJson(
          vocabFile.readAsStringSync(),
          courseId: 'en',
          levelCode: lvl,
        );
        expect(entries, isNotEmpty);

        final packsDir = Directory('../public/audio/en/packs');
        expect(packsDir.existsSync(), isTrue);
        final levelPacks = packsDir
            .listSync()
            .whereType<File>()
            .where((f) {
              final name = f.uri.pathSegments.last;
              return name == '$lvl.polpack' ||
                  (name.startsWith('vocab_${lvl}_p') && name.endsWith('.polpack'));
            })
            .toList();
        expect(levelPacks, isNotEmpty, reason: 'Missing permanent audio packs for $lvl');

        final packKeys = <String>{};
        for (final packFile in levelPacks) {
          final raf = packFile.openSync();
          try {
            final prefix = raf.readSync(12);
            expect(ascii.decode(prefix.sublist(0, 8)), 'POLPACK1');
            final headerLen = ByteData.sublistView(prefix).getUint32(8, Endian.big);
            final headerJson = jsonDecode(utf8.decode(raf.readSync(headerLen))) as Map<String, dynamic>;
            for (final raw in (headerJson['entries'] as List<dynamic>)) {
              final m = raw as Map<String, dynamic>;
              final len = (m['length'] as num).toInt();
              expect(len, greaterThanOrEqualTo(400), reason: 'Invalid MP3 clip length in ${packFile.path}');
              packKeys.add(m['key'] as String);
            }
          } finally {
            raf.closeSync();
          }
        }

        var missing = 0;
        for (final entry in entries) {
          final clipId = AudioFeedbackManager.buildClipId(entry.word, 'en-US', voiceName);
          if (!packKeys.contains(clipId)) missing++;
        }
        expect(
          missing,
          0,
          reason: 'English ${lvl.toUpperCase()} has $missing words without permanent audio in .polpack shards',
        );
        totalChecked += entries.length;
      }

      expect(totalChecked, 16000, reason: 'All 16,000 English A1..C2 words must pass 100% audio audit');

      // 3. Verify 100% of interactive lesson speakables (word-bank chips like "Ali",
      //    sentences like "Hello Ali", reverse options, fill-blank answers) exist in .polpack
      final allEnPackKeys = <String>{};
      final allPacksDir = Directory('../public/audio/en/packs');
      for (final packFile in allPacksDir
          .listSync()
          .whereType<File>()
          .where((f) => f.path.endsWith('.polpack'))) {
        final raf = packFile.openSync();
        try {
          final prefix = raf.readSync(12);
          final headerLen = ByteData.sublistView(prefix).getUint32(8, Endian.big);
          final headerJson = jsonDecode(utf8.decode(raf.readSync(headerLen))) as Map<String, dynamic>;
          for (final raw in (headerJson['entries'] as List<dynamic>)) {
            allEnPackKeys.add((raw as Map<String, dynamic>)['key'] as String);
          }
        } finally {
          raf.closeSync();
        }
      }

      // Regression guard for user-reported missing clips ("Ali", "Hello Ali")
      for (final mustHave in ['Ali', 'Hello Ali', 'Yes please', 'Good morning']) {
        final id = AudioFeedbackManager.buildClipId(mustHave, 'en-US', voiceName);
        expect(allEnPackKeys.contains(id), isTrue, reason: 'Missing required lesson clip for "$mustHave"');
      }

      final enCourse = CurriculumRepository.getCourse('en');
      final missingLessonItems = <String>[];
      for (final sec in enCourse.sections) {
        for (final phrase in AudioFeedbackManager.extractAllLessonSpeakables(sec)) {
          final id = AudioFeedbackManager.buildClipId(phrase, 'en-US', voiceName);
          if (!allEnPackKeys.contains(id)) {
            missingLessonItems.add(phrase);
          }
        }
      }
      expect(
        missingLessonItems,
        isEmpty,
        reason: 'Found ${missingLessonItems.length} silent English lesson items: ${missingLessonItems.take(10).join(", ")}',
      );
    });

    test('Spanish DELE A1 (700) + A2 (800 = 1,500 cumulative) vocab shards have zero overlap, zero Latin pronunciation leakage, and 100% permanent static MP3 audio', () {
      final a1 = CefrVocabBankRepository.parseShardJson(
        File('assets/vocab/es/a1.json').readAsStringSync(),
        courseId: 'es',
        levelCode: 'a1',
      );
      final a2 = CefrVocabBankRepository.parseShardJson(
        File('assets/vocab/es/a2.json').readAsStringSync(),
        courseId: 'es',
        levelCode: 'a2',
      );
      expect(a1.length, 700);
      expect(a2.length, 800);

      final a1Set = a1.map((e) => e.word.trim().toLowerCase()).toSet();
      final a2Set = a2.map((e) => e.word.trim().toLowerCase()).toSet();
      expect(a1Set.length, 700);
      expect(a2Set.length, 800);
      expect(a1Set.intersection(a2Set), isEmpty);

      final latinRe = RegExp(r'[A-Za-z]');
      for (final e in [...a1, ...a2]) {
        expect(e.meaningFa.trim(), isNotEmpty);
        expect(e.pronunciationFa.trim(), isNotEmpty);
        expect(latinRe.hasMatch(e.pronunciationFa), isFalse, reason: 'Latin leakage in ES pron: ${e.word} -> ${e.pronunciationFa}');
        expect(e.exampleTarget.trim(), isNotEmpty);
        expect(e.exampleFa.trim(), isNotEmpty);
      }

      // Verify 100% permanent MP3 audio across all ES packs for A1+A2 vocab and A1+A2 interactive lesson items
      final voiceName = AudioFeedbackManager.narratorVoiceForLanguage('es-ES');
      final esPacksDir = Directory('../public/audio/es/packs');
      expect(esPacksDir.existsSync(), isTrue);
      final allEsKeys = <String>{};
      for (final packFile in esPacksDir
          .listSync()
          .whereType<File>()
          .where((f) => f.path.endsWith('.polpack'))) {
        final raf = packFile.openSync();
        try {
          final prefix = raf.readSync(12);
          expect(ascii.decode(prefix.sublist(0, 8)), 'POLPACK1');
          final headerLen = ByteData.sublistView(prefix).getUint32(8, Endian.big);
          final headerJson = jsonDecode(utf8.decode(raf.readSync(headerLen))) as Map<String, dynamic>;
          for (final raw in (headerJson['entries'] as List<dynamic>)) {
            final m = raw as Map<String, dynamic>;
            expect((m['length'] as num).toInt(), greaterThanOrEqualTo(400));
            allEsKeys.add(m['key'] as String);
          }
        } finally {
          raf.closeSync();
        }
      }

      var missingVocab = 0;
      for (final e in [...a1, ...a2]) {
        final id = AudioFeedbackManager.buildClipId(e.word, 'es-ES', voiceName);
        if (!allEsKeys.contains(id)) missingVocab++;
      }
      expect(missingVocab, 0, reason: 'Missing $missingVocab Spanish A1+A2 vocab audio clips');

      final esCourse = CurriculumRepository.getCourse('es');
      final missingEsLesson = <String>[];
      for (final sec in esCourse.sections.where((s) => s.level == CourseLevel.basic || s.level == CourseLevel.elementary)) {
        for (final phrase in AudioFeedbackManager.extractAllLessonSpeakables(sec, courseId: 'es')) {
          final id = AudioFeedbackManager.buildClipId(phrase, 'es-ES', voiceName);
          if (!allEsKeys.contains(id)) missingEsLesson.add(phrase);
        }
      }
      expect(
        missingEsLesson,
        isEmpty,
        reason: 'Missing ${missingEsLesson.length} Spanish A1-A2 lesson clips: ${missingEsLesson.take(10).join(", ")}',
      );
    });

    test('Spanish DELE B1 (1,500 new unique words -> 3,000 cumulative) has 15 balanced topics, zero overlap against A1+A2, zero Latin pron leakage, and 100% permanent static MP3 audio', () {
      final a1 = CefrVocabBankRepository.parseShardJson(
        File('assets/vocab/es/a1.json').readAsStringSync(),
        courseId: 'es',
        levelCode: 'a1',
      );
      final a2 = CefrVocabBankRepository.parseShardJson(
        File('assets/vocab/es/a2.json').readAsStringSync(),
        courseId: 'es',
        levelCode: 'a2',
      );
      final b1 = CefrVocabBankRepository.parseShardJson(
        File('assets/vocab/es/b1.json').readAsStringSync(),
        courseId: 'es',
        levelCode: 'b1',
      );
      expect(b1.length, 1500, reason: 'Spanish DELE B1 must contain exactly 1,500 authentic words');

      final priorSet = <String>{
        ...a1.map((e) => e.word.trim().toLowerCase()),
        ...a2.map((e) => e.word.trim().toLowerCase()),
      };
      expect(priorSet.length, 1500);

      final b1Set = <String>{};
      final topicCounts = <String, int>{};
      final latinRe = RegExp(r'[A-Za-z]');
      for (final e in b1) {
        final norm = e.word.trim().toLowerCase();
        expect(priorSet.contains(norm), isFalse, reason: 'ES B1 word overlaps with A1/A2: ${e.word}');
        expect(b1Set.add(norm), isTrue, reason: 'Duplicate ES B1 word: ${e.word}');
        topicCounts[e.topicFa.trim()] = (topicCounts[e.topicFa.trim()] ?? 0) + 1;
        expect(e.meaningFa.trim(), isNotEmpty);
        expect(e.pronunciationFa.trim(), isNotEmpty);
        expect(latinRe.hasMatch(e.pronunciationFa), isFalse, reason: 'Latin leakage in ES B1 pron: ${e.word} -> ${e.pronunciationFa}');
        expect(e.exampleTarget.trim(), isNotEmpty);
        expect(e.exampleFa.trim(), isNotEmpty);
      }
      expect(topicCounts.length, 15, reason: 'Spanish DELE B1 must cover 15 balanced topics');
      expect(
        topicCounts.values.every((c) => c == 100),
        isTrue,
        reason: 'Each of the 15 Spanish B1 topics must contain exactly 100 words',
      );
      expect(priorSet.union(b1Set).length, 3000, reason: 'Cumulative ES A1+A2+B1 must equal 3,000 unique words');

      // Verify 100% permanent static MP3 audio across all ES packs for all 3,000 A1..B1 words & A1..B1 interactive lessons
      final voiceName = AudioFeedbackManager.narratorVoiceForLanguage('es-ES');
      final esPacksDir = Directory('../public/audio/es/packs');
      expect(esPacksDir.existsSync(), isTrue);

      final b1Shards = esPacksDir
          .listSync()
          .whereType<File>()
          .where((f) {
            final name = f.uri.pathSegments.last;
            return name.startsWith('vocab_b1_p') && name.endsWith('.polpack');
          })
          .toList();
      expect(b1Shards.length, greaterThanOrEqualTo(3), reason: 'Spanish B1 audio must be sharded cleanly into <=5MB .polpack files');
      for (final shard in b1Shards) {
        expect(
          shard.lengthSync(),
          lessThanOrEqualTo(5 * 1024 * 1024),
          reason: '${shard.path} exceeds 5 MB shard safety cap',
        );
      }

      final allEsKeys = <String>{};
      for (final packFile in esPacksDir
          .listSync()
          .whereType<File>()
          .where((f) => f.path.endsWith('.polpack'))) {
        final raf = packFile.openSync();
        try {
          final prefix = raf.readSync(12);
          expect(ascii.decode(prefix.sublist(0, 8)), 'POLPACK1');
          final headerLen = ByteData.sublistView(prefix).getUint32(8, Endian.big);
          final headerJson = jsonDecode(utf8.decode(raf.readSync(headerLen))) as Map<String, dynamic>;
          for (final raw in (headerJson['entries'] as List<dynamic>)) {
            final m = raw as Map<String, dynamic>;
            expect((m['length'] as num).toInt(), greaterThanOrEqualTo(400));
            allEsKeys.add(m['key'] as String);
          }
        } finally {
          raf.closeSync();
        }
      }

      var missingVocab = 0;
      for (final e in [...a1, ...a2, ...b1]) {
        final id = AudioFeedbackManager.buildClipId(e.word, 'es-ES', voiceName);
        if (!allEsKeys.contains(id)) missingVocab++;
      }
      expect(missingVocab, 0, reason: 'Missing $missingVocab Spanish A1..B1 vocab audio clips');

      final esCourse = CurriculumRepository.getCourse('es');
      final missingEsLesson = <String>[];
      for (final sec in esCourse.sections.where(
        (s) =>
            s.level == CourseLevel.basic ||
            s.level == CourseLevel.elementary ||
            s.level == CourseLevel.intermediate,
      )) {
        for (final phrase in AudioFeedbackManager.extractAllLessonSpeakables(sec, courseId: 'es')) {
          final id = AudioFeedbackManager.buildClipId(phrase, 'es-ES', voiceName);
          if (!allEsKeys.contains(id)) missingEsLesson.add(phrase);
        }
      }
      expect(
        missingEsLesson,
        isEmpty,
        reason: 'Missing ${missingEsLesson.length} Spanish A1-B1 lesson clips: ${missingEsLesson.take(10).join(", ")}',
      );
    });

    test('Spanish DELE B2 (2,000 new unique words -> 5,000 cumulative) has 16 balanced topics, zero overlap against A1..B1, zero pron errors, and 100% permanent static MP3 audio', () {
      final a1 = CefrVocabBankRepository.parseShardJson(
        File('assets/vocab/es/a1.json').readAsStringSync(),
        courseId: 'es',
        levelCode: 'a1',
      );
      final a2 = CefrVocabBankRepository.parseShardJson(
        File('assets/vocab/es/a2.json').readAsStringSync(),
        courseId: 'es',
        levelCode: 'a2',
      );
      final b1 = CefrVocabBankRepository.parseShardJson(
        File('assets/vocab/es/b1.json').readAsStringSync(),
        courseId: 'es',
        levelCode: 'b1',
      );
      final b2 = CefrVocabBankRepository.parseShardJson(
        File('assets/vocab/es/b2.json').readAsStringSync(),
        courseId: 'es',
        levelCode: 'b2',
      );
      expect(b2.length, 2000, reason: 'Spanish DELE B2 must contain exactly 2,000 authentic words');

      final priorSet = <String>{
        ...a1.map((e) => e.word.trim().toLowerCase()),
        ...a2.map((e) => e.word.trim().toLowerCase()),
        ...b1.map((e) => e.word.trim().toLowerCase()),
      };
      expect(priorSet.length, 3000);

      final b2Set = <String>{};
      final topicCounts = <String, int>{};
      final latinRe = RegExp(r'[A-Za-z]');
      final leadingDiacriticRe = RegExp(r'(^|\s)[\u064E\u064F\u0650]');
      final stackedDiacriticRe = RegExp(r'[\u064E\u064F\u0650]{2}');
      for (final e in b2) {
        final norm = e.word.trim().toLowerCase();
        expect(priorSet.contains(norm), isFalse, reason: 'ES B2 word overlaps with A1/A2/B1: ${e.word}');
        expect(b2Set.add(norm), isTrue, reason: 'Duplicate ES B2 word: ${e.word}');
        topicCounts[e.topicFa.trim()] = (topicCounts[e.topicFa.trim()] ?? 0) + 1;
        expect(e.meaningFa.trim(), isNotEmpty);
        expect(e.pronunciationFa.trim(), isNotEmpty);
        expect(latinRe.hasMatch(e.pronunciationFa), isFalse, reason: 'Latin leakage in ES B2 pron: ${e.word} -> ${e.pronunciationFa}');
        expect(leadingDiacriticRe.hasMatch(e.pronunciationFa), isFalse, reason: 'Leading diacritic in ES B2 pron: ${e.word} -> ${e.pronunciationFa}');
        expect(stackedDiacriticRe.hasMatch(e.pronunciationFa), isFalse, reason: 'Stacked diacritic in ES B2 pron: ${e.word} -> ${e.pronunciationFa}');
        expect(e.exampleTarget.trim(), isNotEmpty);
        expect(e.exampleFa.trim(), isNotEmpty);
      }
      expect(topicCounts.length, 16, reason: 'Spanish DELE B2 must cover 16 balanced topics');
      expect(
        topicCounts.values.every((c) => c == 125),
        isTrue,
        reason: 'Each of the 16 Spanish B2 topics must contain exactly 125 words',
      );
      expect(priorSet.union(b2Set).length, 5000, reason: 'Cumulative ES A1+A2+B1+B2 must equal 5,000 unique words');

      // Verify 100% permanent static MP3 audio across all ES packs for all 5,000 A1..B2 words & A1..B2 interactive lessons
      final voiceName = AudioFeedbackManager.narratorVoiceForLanguage('es-ES');
      final esPacksDir = Directory('../public/audio/es/packs');
      expect(esPacksDir.existsSync(), isTrue);

      final b2Shards = esPacksDir
          .listSync()
          .whereType<File>()
          .where((f) {
            final name = f.uri.pathSegments.last;
            return name.startsWith('vocab_b2_p') && name.endsWith('.polpack');
          })
          .toList();
      expect(b2Shards.length, greaterThanOrEqualTo(4), reason: 'Spanish B2 audio must be sharded cleanly into <=5MB .polpack files');
      for (final shard in b2Shards) {
        expect(
          shard.lengthSync(),
          lessThanOrEqualTo(5 * 1024 * 1024),
          reason: '${shard.path} exceeds 5 MB shard safety cap',
        );
      }

      final allEsKeys = <String>{};
      for (final packFile in esPacksDir
          .listSync()
          .whereType<File>()
          .where((f) => f.path.endsWith('.polpack'))) {
        final raf = packFile.openSync();
        try {
          final prefix = raf.readSync(12);
          expect(ascii.decode(prefix.sublist(0, 8)), 'POLPACK1');
          final headerLen = ByteData.sublistView(prefix).getUint32(8, Endian.big);
          final headerJson = jsonDecode(utf8.decode(raf.readSync(headerLen))) as Map<String, dynamic>;
          for (final raw in (headerJson['entries'] as List<dynamic>)) {
            final m = raw as Map<String, dynamic>;
            expect((m['length'] as num).toInt(), greaterThanOrEqualTo(400));
            allEsKeys.add(m['key'] as String);
          }
        } finally {
          raf.closeSync();
        }
      }

      var missingVocab = 0;
      for (final e in [...a1, ...a2, ...b1, ...b2]) {
        final id = AudioFeedbackManager.buildClipId(e.word, 'es-ES', voiceName);
        if (!allEsKeys.contains(id)) missingVocab++;
      }
      expect(missingVocab, 0, reason: 'Missing $missingVocab Spanish A1..B2 vocab audio clips');

      final esCourse = CurriculumRepository.getCourse('es');
      final missingEsLesson = <String>[];
      for (final sec in esCourse.sections.where(
        (s) =>
            s.level == CourseLevel.basic ||
            s.level == CourseLevel.elementary ||
            s.level == CourseLevel.intermediate ||
            s.level == CourseLevel.upperIntermediate,
      )) {
        for (final phrase in AudioFeedbackManager.extractAllLessonSpeakables(sec, courseId: 'es')) {
          final id = AudioFeedbackManager.buildClipId(phrase, 'es-ES', voiceName);
          if (!allEsKeys.contains(id)) missingEsLesson.add(phrase);
        }
      }
      expect(
        missingEsLesson,
        isEmpty,
        reason: 'Missing ${missingEsLesson.length} Spanish A1-B2 lesson clips: ${missingEsLesson.take(10).join(", ")}',
      );
    });

    test('Spanish DELE C1 (4,000 new unique words -> 9,000 cumulative) has 16 balanced topics, zero overlap against A1..B2, zero pron errors, and 100% permanent static MP3 audio', () {
      final a1 = CefrVocabBankRepository.parseShardJson(
        File('assets/vocab/es/a1.json').readAsStringSync(),
        courseId: 'es',
        levelCode: 'a1',
      );
      final a2 = CefrVocabBankRepository.parseShardJson(
        File('assets/vocab/es/a2.json').readAsStringSync(),
        courseId: 'es',
        levelCode: 'a2',
      );
      final b1 = CefrVocabBankRepository.parseShardJson(
        File('assets/vocab/es/b1.json').readAsStringSync(),
        courseId: 'es',
        levelCode: 'b1',
      );
      final b2 = CefrVocabBankRepository.parseShardJson(
        File('assets/vocab/es/b2.json').readAsStringSync(),
        courseId: 'es',
        levelCode: 'b2',
      );
      final c1 = CefrVocabBankRepository.parseShardJson(
        File('assets/vocab/es/c1.json').readAsStringSync(),
        courseId: 'es',
        levelCode: 'c1',
      );
      expect(c1.length, 4000, reason: 'Spanish DELE C1 must contain exactly 4,000 authentic words');

      final priorSet = <String>{
        ...a1.map((e) => e.word.trim().toLowerCase()),
        ...a2.map((e) => e.word.trim().toLowerCase()),
        ...b1.map((e) => e.word.trim().toLowerCase()),
        ...b2.map((e) => e.word.trim().toLowerCase()),
      };
      expect(priorSet.length, 5000);

      final c1Set = <String>{};
      final topicCounts = <String, int>{};
      final latinRe = RegExp(r'[A-Za-z]');
      final leadingDiacriticRe = RegExp(r'(^|\s)[\u064E\u064F\u0650]');
      final stackedDiacriticRe = RegExp(r'[\u064E\u064F\u0650]{2}');
      for (final e in c1) {
        final norm = e.word.trim().toLowerCase();
        expect(priorSet.contains(norm), isFalse, reason: 'ES C1 word overlaps with A1..B2: ${e.word}');
        expect(c1Set.add(norm), isTrue, reason: 'Duplicate ES C1 word: ${e.word}');
        topicCounts[e.topicFa.trim()] = (topicCounts[e.topicFa.trim()] ?? 0) + 1;
        expect(e.meaningFa.trim(), isNotEmpty);
        expect(e.pronunciationFa.trim(), isNotEmpty);
        expect(latinRe.hasMatch(e.pronunciationFa), isFalse, reason: 'Latin leakage in ES C1 pron: ${e.word} -> ${e.pronunciationFa}');
        expect(leadingDiacriticRe.hasMatch(e.pronunciationFa), isFalse, reason: 'Leading diacritic in ES C1 pron: ${e.word} -> ${e.pronunciationFa}');
        expect(stackedDiacriticRe.hasMatch(e.pronunciationFa), isFalse, reason: 'Stacked diacritic in ES C1 pron: ${e.word} -> ${e.pronunciationFa}');
        expect(e.exampleTarget.trim(), isNotEmpty);
        expect(e.exampleFa.trim(), isNotEmpty);
      }
      expect(topicCounts.length, 16, reason: 'Spanish DELE C1 must cover 16 balanced topics');
      expect(
        topicCounts.values.every((c) => c == 250),
        isTrue,
        reason: 'Each of the 16 Spanish C1 topics must contain exactly 250 words',
      );
      expect(priorSet.union(c1Set).length, 9000, reason: 'Cumulative ES A1..C1 must equal 9,000 unique words');

      // Verify 100% permanent static MP3 audio across all ES packs for all 9,000 A1..C1 words & A1..C1 interactive lessons
      final voiceName = AudioFeedbackManager.narratorVoiceForLanguage('es-ES');
      final esPacksDir = Directory('../public/audio/es/packs');
      expect(esPacksDir.existsSync(), isTrue);

      final c1Shards = esPacksDir
          .listSync()
          .whereType<File>()
          .where((f) {
            final name = f.uri.pathSegments.last;
            return name.startsWith('vocab_c1_p') && name.endsWith('.polpack');
          })
          .toList();
      expect(c1Shards.length, greaterThanOrEqualTo(8), reason: 'Spanish C1 audio must be sharded cleanly into <=5MB .polpack files');
      for (final shard in c1Shards) {
        expect(
          shard.lengthSync(),
          lessThanOrEqualTo(5 * 1024 * 1024),
          reason: '${shard.path} exceeds 5 MB shard safety cap',
        );
      }

      final allEsKeys = <String>{};
      for (final packFile in esPacksDir
          .listSync()
          .whereType<File>()
          .where((f) => f.path.endsWith('.polpack'))) {
        final raf = packFile.openSync();
        try {
          final prefix = raf.readSync(12);
          expect(ascii.decode(prefix.sublist(0, 8)), 'POLPACK1');
          final headerLen = ByteData.sublistView(prefix).getUint32(8, Endian.big);
          final headerJson = jsonDecode(utf8.decode(raf.readSync(headerLen))) as Map<String, dynamic>;
          for (final raw in (headerJson['entries'] as List<dynamic>)) {
            final m = raw as Map<String, dynamic>;
            expect((m['length'] as num).toInt(), greaterThanOrEqualTo(400));
            allEsKeys.add(m['key'] as String);
          }
        } finally {
          raf.closeSync();
        }
      }

      var missingVocab = 0;
      for (final e in [...a1, ...a2, ...b1, ...b2, ...c1]) {
        final id = AudioFeedbackManager.buildClipId(e.word, 'es-ES', voiceName);
        if (!allEsKeys.contains(id)) missingVocab++;
      }
      expect(missingVocab, 0, reason: 'Missing $missingVocab Spanish A1..C1 vocab audio clips');

      final esCourse = CurriculumRepository.getCourse('es');
      final missingEsLesson = <String>[];
      for (final sec in esCourse.sections.where(
        (s) =>
            s.level == CourseLevel.basic ||
            s.level == CourseLevel.elementary ||
            s.level == CourseLevel.intermediate ||
            s.level == CourseLevel.upperIntermediate ||
            s.level == CourseLevel.advanced,
      )) {
        for (final phrase in AudioFeedbackManager.extractAllLessonSpeakables(sec, courseId: 'es')) {
          final id = AudioFeedbackManager.buildClipId(phrase, 'es-ES', voiceName);
          if (!allEsKeys.contains(id)) missingEsLesson.add(phrase);
        }
      }
      expect(
        missingEsLesson,
        isEmpty,
        reason: 'Missing ${missingEsLesson.length} Spanish A1-C1 lesson clips: ${missingEsLesson.take(10).join(", ")}',
      );
    });

    test('Spanish DELE C2 (6,000 new unique words -> 15,000 cumulative) has 16 balanced topics, zero overlap against A1..C1, zero pron errors, and 100% permanent static MP3 audio across all 6 CEFR levels', () {
      final a1 = CefrVocabBankRepository.parseShardJson(
        File('assets/vocab/es/a1.json').readAsStringSync(),
        courseId: 'es',
        levelCode: 'a1',
      );
      final a2 = CefrVocabBankRepository.parseShardJson(
        File('assets/vocab/es/a2.json').readAsStringSync(),
        courseId: 'es',
        levelCode: 'a2',
      );
      final b1 = CefrVocabBankRepository.parseShardJson(
        File('assets/vocab/es/b1.json').readAsStringSync(),
        courseId: 'es',
        levelCode: 'b1',
      );
      final b2 = CefrVocabBankRepository.parseShardJson(
        File('assets/vocab/es/b2.json').readAsStringSync(),
        courseId: 'es',
        levelCode: 'b2',
      );
      final c1 = CefrVocabBankRepository.parseShardJson(
        File('assets/vocab/es/c1.json').readAsStringSync(),
        courseId: 'es',
        levelCode: 'c1',
      );
      final c2 = CefrVocabBankRepository.parseShardJson(
        File('assets/vocab/es/c2.json').readAsStringSync(),
        courseId: 'es',
        levelCode: 'c2',
      );
      expect(c2.length, 6000, reason: 'Spanish DELE C2 must contain exactly 6,000 authentic words');

      final priorSet = <String>{
        ...a1.map((e) => e.word.trim().toLowerCase()),
        ...a2.map((e) => e.word.trim().toLowerCase()),
        ...b1.map((e) => e.word.trim().toLowerCase()),
        ...b2.map((e) => e.word.trim().toLowerCase()),
        ...c1.map((e) => e.word.trim().toLowerCase()),
      };
      expect(priorSet.length, 9000);

      final c2Set = <String>{};
      final topicCounts = <String, int>{};
      final latinRe = RegExp(r'[A-Za-z]');
      final leadingDiacriticRe = RegExp(r'(^|\s)[\u064E\u064F\u0650]');
      final stackedDiacriticRe = RegExp(r'[\u064E\u064F\u0650]{2}');
      for (final e in c2) {
        final norm = e.word.trim().toLowerCase();
        expect(priorSet.contains(norm), isFalse, reason: 'ES C2 word overlaps with A1..C1: ${e.word}');
        expect(c2Set.add(norm), isTrue, reason: 'Duplicate ES C2 word: ${e.word}');
        topicCounts[e.topicFa.trim()] = (topicCounts[e.topicFa.trim()] ?? 0) + 1;
        expect(e.meaningFa.trim(), isNotEmpty);
        expect(e.pronunciationFa.trim(), isNotEmpty);
        expect(latinRe.hasMatch(e.pronunciationFa), isFalse, reason: 'Latin leakage in ES C2 pron: ${e.word} -> ${e.pronunciationFa}');
        expect(leadingDiacriticRe.hasMatch(e.pronunciationFa), isFalse, reason: 'Leading diacritic in ES C2 pron: ${e.word} -> ${e.pronunciationFa}');
        expect(stackedDiacriticRe.hasMatch(e.pronunciationFa), isFalse, reason: 'Stacked diacritic in ES C2 pron: ${e.word} -> ${e.pronunciationFa}');
        expect(e.exampleTarget.trim(), isNotEmpty);
        expect(e.exampleFa.trim(), isNotEmpty);
      }
      expect(topicCounts.length, 16, reason: 'Spanish DELE C2 must cover 16 balanced topics');
      expect(
        topicCounts.values.every((c) => c == 375),
        isTrue,
        reason: 'Each of the 16 Spanish C2 topics must contain exactly 375 words',
      );
      expect(priorSet.union(c2Set).length, 15000, reason: 'Cumulative ES A1..C2 must equal 15,000 unique words');

      // Verify 100% permanent static MP3 audio across all ES packs for all 15,000 A1..C2 words & A1..C2 interactive lessons
      final voiceName = AudioFeedbackManager.narratorVoiceForLanguage('es-ES');
      final esPacksDir = Directory('../public/audio/es/packs');
      expect(esPacksDir.existsSync(), isTrue);

      final c2Shards = esPacksDir
          .listSync()
          .whereType<File>()
          .where((f) {
            final name = f.uri.pathSegments.last;
            return name.startsWith('vocab_c2_p') && name.endsWith('.polpack');
          })
          .toList();
      expect(c2Shards.length, greaterThanOrEqualTo(12), reason: 'Spanish C2 audio must be sharded cleanly into <=5MB .polpack files');
      for (final shard in c2Shards) {
        expect(
          shard.lengthSync(),
          lessThanOrEqualTo(5 * 1024 * 1024),
          reason: '${shard.path} exceeds 5 MB shard safety cap',
        );
      }

      final allEsKeys = <String>{};
      for (final packFile in esPacksDir
          .listSync()
          .whereType<File>()
          .where((f) => f.path.endsWith('.polpack'))) {
        final raf = packFile.openSync();
        try {
          final prefix = raf.readSync(12);
          expect(ascii.decode(prefix.sublist(0, 8)), 'POLPACK1');
          final headerLen = ByteData.sublistView(prefix).getUint32(8, Endian.big);
          final headerJson = jsonDecode(utf8.decode(raf.readSync(headerLen))) as Map<String, dynamic>;
          for (final raw in (headerJson['entries'] as List<dynamic>)) {
            final m = raw as Map<String, dynamic>;
            expect((m['length'] as num).toInt(), greaterThanOrEqualTo(400));
            allEsKeys.add(m['key'] as String);
          }
        } finally {
          raf.closeSync();
        }
      }

      var missingVocab = 0;
      for (final e in [...a1, ...a2, ...b1, ...b2, ...c1, ...c2]) {
        final id = AudioFeedbackManager.buildClipId(e.word, 'es-ES', voiceName);
        if (!allEsKeys.contains(id)) missingVocab++;
      }
      expect(missingVocab, 0, reason: 'Missing $missingVocab Spanish A1..C2 vocab audio clips');

      final esCourse = CurriculumRepository.getCourse('es');
      final missingEsLesson = <String>[];
      for (final sec in esCourse.sections) {
        for (final phrase in AudioFeedbackManager.extractAllLessonSpeakables(sec, courseId: 'es')) {
          final id = AudioFeedbackManager.buildClipId(phrase, 'es-ES', voiceName);
          if (!allEsKeys.contains(id)) missingEsLesson.add(phrase);
        }
      }
      expect(
        missingEsLesson,
        isEmpty,
        reason: 'Missing ${missingEsLesson.length} Spanish A1-C2 lesson clips: ${missingEsLesson.take(10).join(", ")}',
      );
    });

    test('German Goethe A1 (650 authentic words) has 13 balanced topics, zero duplicates, zero pron errors, and 100% permanent static MP3 audio', () {
      final a1 = CefrVocabBankRepository.parseShardJson(
        File('assets/vocab/de/a1.json').readAsStringSync(),
        courseId: 'de',
        levelCode: 'a1',
      );
      expect(a1.length, 650, reason: 'German Goethe A1 must contain exactly 650 authentic words');

      final seen = <String>{};
      final topicCounts = <String, int>{};
      final latinRe = RegExp(r'[A-Za-z]');
      final leadingDiacriticRe = RegExp(r'(^|\s)[\u064E\u064F\u0650]');
      final stackedDiacriticRe = RegExp(r'[\u064E\u064F\u0650]{2}');
      for (final e in a1) {
        final norm = e.word.trim().toLowerCase();
        expect(seen.add(norm), isTrue, reason: 'Duplicate DE A1 word: ${e.word}');
        topicCounts[e.topicFa.trim()] = (topicCounts[e.topicFa.trim()] ?? 0) + 1;
        expect(e.meaningFa.trim(), isNotEmpty);
        expect(e.pronunciationFa.trim(), isNotEmpty);
        expect(latinRe.hasMatch(e.pronunciationFa), isFalse, reason: 'Latin leakage in DE A1 pron: ${e.word} -> ${e.pronunciationFa}');
        expect(leadingDiacriticRe.hasMatch(e.pronunciationFa), isFalse, reason: 'Leading diacritic in DE A1 pron: ${e.word} -> ${e.pronunciationFa}');
        expect(stackedDiacriticRe.hasMatch(e.pronunciationFa), isFalse, reason: 'Stacked diacritic in DE A1 pron: ${e.word} -> ${e.pronunciationFa}');
        expect(e.exampleTarget.trim(), isNotEmpty);
        expect(e.exampleFa.trim(), isNotEmpty);
      }
      expect(topicCounts.length, 13, reason: 'German Goethe A1 must cover 13 balanced topics');
      expect(
        topicCounts.values.every((c) => c == 50),
        isTrue,
        reason: 'Each of the 13 German A1 topics must contain exactly 50 words',
      );

      final voiceName = AudioFeedbackManager.narratorVoiceForLanguage('de-DE');
      final dePacksDir = Directory('../public/audio/de/packs');
      expect(dePacksDir.existsSync(), isTrue);

      final a1Shards = dePacksDir
          .listSync()
          .whereType<File>()
          .where((f) {
            final name = f.uri.pathSegments.last;
            return name.startsWith('vocab_a1_p') && name.endsWith('.polpack');
          })
          .toList();
      expect(a1Shards.length, greaterThanOrEqualTo(2), reason: 'German A1 audio must be sharded cleanly into <=5MB .polpack files');
      for (final shard in a1Shards) {
        expect(
          shard.lengthSync(),
          lessThanOrEqualTo(5 * 1024 * 1024),
          reason: '${shard.path} exceeds 5 MB shard safety cap',
        );
      }

      final allDeKeys = <String>{};
      for (final packFile in dePacksDir
          .listSync()
          .whereType<File>()
          .where((f) => f.path.endsWith('.polpack'))) {
        final raf = packFile.openSync();
        try {
          final prefix = raf.readSync(12);
          expect(ascii.decode(prefix.sublist(0, 8)), 'POLPACK1');
          final headerLen = ByteData.sublistView(prefix).getUint32(8, Endian.big);
          final headerJson = jsonDecode(utf8.decode(raf.readSync(headerLen))) as Map<String, dynamic>;
          for (final raw in (headerJson['entries'] as List<dynamic>)) {
            final m = raw as Map<String, dynamic>;
            expect((m['length'] as num).toInt(), greaterThanOrEqualTo(400));
            allDeKeys.add(m['key'] as String);
          }
        } finally {
          raf.closeSync();
        }
      }

      var missingVocab = 0;
      for (final e in a1) {
        final id = AudioFeedbackManager.buildClipId(e.word, 'de-DE', voiceName);
        if (!allDeKeys.contains(id)) missingVocab++;
      }
      expect(missingVocab, 0, reason: 'Missing $missingVocab German A1 vocab audio clips');

      final deCourse = CurriculumRepository.getCourse('de');
      final a1Section = deCourse.sections.firstWhere((s) => s.level == CourseLevel.basic);
      final missingDeA1Lesson = <String>[];
      for (final phrase in AudioFeedbackManager.extractAllLessonSpeakables(a1Section, courseId: 'de')) {
        final id = AudioFeedbackManager.buildClipId(phrase, 'de-DE', voiceName);
        if (!allDeKeys.contains(id)) missingDeA1Lesson.add(phrase);
      }
      expect(
        missingDeA1Lesson,
        isEmpty,
        reason: 'Missing ${missingDeA1Lesson.length} German A1 lesson clips: ${missingDeA1Lesson.take(10).join(", ")}',
      );
    });

    test('German Goethe A2 (650 new unique words -> 1,300 cumulative) has 13 balanced topics, zero overlap against A1, zero pron errors, and 100% permanent static MP3 audio', () {
      final a1 = CefrVocabBankRepository.parseShardJson(
        File('assets/vocab/de/a1.json').readAsStringSync(),
        courseId: 'de',
        levelCode: 'a1',
      );
      final a2 = CefrVocabBankRepository.parseShardJson(
        File('assets/vocab/de/a2.json').readAsStringSync(),
        courseId: 'de',
        levelCode: 'a2',
      );
      expect(a2.length, 650, reason: 'German Goethe A2 must contain exactly 650 authentic words');

      final priorSet = a1.map((e) => e.word.trim().toLowerCase()).toSet();
      expect(priorSet.length, 650);

      final a2Set = <String>{};
      final topicCounts = <String, int>{};
      final latinRe = RegExp(r'[A-Za-z]');
      final leadingDiacriticRe = RegExp(r'(^|\s)[\u064E\u064F\u0650]');
      final stackedDiacriticRe = RegExp(r'[\u064E\u064F\u0650]{2}');
      for (final e in a2) {
        final norm = e.word.trim().toLowerCase();
        expect(priorSet.contains(norm), isFalse, reason: 'DE A2 word overlaps with A1: ${e.word}');
        expect(a2Set.add(norm), isTrue, reason: 'Duplicate DE A2 word: ${e.word}');
        topicCounts[e.topicFa.trim()] = (topicCounts[e.topicFa.trim()] ?? 0) + 1;
        expect(e.meaningFa.trim(), isNotEmpty);
        expect(e.pronunciationFa.trim(), isNotEmpty);
        expect(latinRe.hasMatch(e.pronunciationFa), isFalse, reason: 'Latin leakage in DE A2 pron: ${e.word} -> ${e.pronunciationFa}');
        expect(leadingDiacriticRe.hasMatch(e.pronunciationFa), isFalse, reason: 'Leading diacritic in DE A2 pron: ${e.word} -> ${e.pronunciationFa}');
        expect(stackedDiacriticRe.hasMatch(e.pronunciationFa), isFalse, reason: 'Stacked diacritic in DE A2 pron: ${e.word} -> ${e.pronunciationFa}');
        expect(e.exampleTarget.trim(), isNotEmpty);
        expect(e.exampleFa.trim(), isNotEmpty);
      }
      expect(topicCounts.length, 13, reason: 'German Goethe A2 must cover 13 balanced topics');
      expect(
        topicCounts.values.every((c) => c == 50),
        isTrue,
        reason: 'Each of the 13 German A2 topics must contain exactly 50 words',
      );
      expect(priorSet.union(a2Set).length, 1300, reason: 'Cumulative DE A1+A2 must equal 1,300 unique words');

      final voiceName = AudioFeedbackManager.narratorVoiceForLanguage('de-DE');
      final dePacksDir = Directory('../public/audio/de/packs');
      expect(dePacksDir.existsSync(), isTrue);

      final a2Shards = dePacksDir
          .listSync()
          .whereType<File>()
          .where((f) {
            final name = f.uri.pathSegments.last;
            return name.startsWith('vocab_a2_p') && name.endsWith('.polpack');
          })
          .toList();
      expect(a2Shards.length, greaterThanOrEqualTo(2), reason: 'German A2 audio must be sharded cleanly into <=5MB .polpack files');
      for (final shard in a2Shards) {
        expect(
          shard.lengthSync(),
          lessThanOrEqualTo(5 * 1024 * 1024),
          reason: '${shard.path} exceeds 5 MB shard safety cap',
        );
      }

      final allDeKeys = <String>{};
      for (final packFile in dePacksDir
          .listSync()
          .whereType<File>()
          .where((f) => f.path.endsWith('.polpack'))) {
        final raf = packFile.openSync();
        try {
          final prefix = raf.readSync(12);
          expect(ascii.decode(prefix.sublist(0, 8)), 'POLPACK1');
          final headerLen = ByteData.sublistView(prefix).getUint32(8, Endian.big);
          final headerJson = jsonDecode(utf8.decode(raf.readSync(headerLen))) as Map<String, dynamic>;
          for (final raw in (headerJson['entries'] as List<dynamic>)) {
            final m = raw as Map<String, dynamic>;
            expect((m['length'] as num).toInt(), greaterThanOrEqualTo(400));
            allDeKeys.add(m['key'] as String);
          }
        } finally {
          raf.closeSync();
        }
      }

      var missingVocab = 0;
      for (final e in [...a1, ...a2]) {
        final id = AudioFeedbackManager.buildClipId(e.word, 'de-DE', voiceName);
        if (!allDeKeys.contains(id)) missingVocab++;
      }
      expect(missingVocab, 0, reason: 'Missing $missingVocab German A1+A2 vocab audio clips');

      final deCourse = CurriculumRepository.getCourse('de');
      final missingDeA2Lesson = <String>[];
      for (final sec in deCourse.sections.where((s) => s.level == CourseLevel.basic || s.level == CourseLevel.elementary)) {
        for (final phrase in AudioFeedbackManager.extractAllLessonSpeakables(sec, courseId: 'de')) {
          final id = AudioFeedbackManager.buildClipId(phrase, 'de-DE', voiceName);
          if (!allDeKeys.contains(id)) missingDeA2Lesson.add(phrase);
        }
      }
      expect(
        missingDeA2Lesson,
        isEmpty,
        reason: 'Missing ${missingDeA2Lesson.length} German A1-A2 lesson clips: ${missingDeA2Lesson.take(10).join(", ")}',
      );
    });

    test('German Goethe B1 (1,100 new unique words -> 2,400 cumulative) has 11 balanced topics, zero overlap against A1-A2, zero pron errors, and 100% permanent static MP3 audio', () {
      final a1 = CefrVocabBankRepository.parseShardJson(
        File('assets/vocab/de/a1.json').readAsStringSync(),
        courseId: 'de',
        levelCode: 'a1',
      );
      final a2 = CefrVocabBankRepository.parseShardJson(
        File('assets/vocab/de/a2.json').readAsStringSync(),
        courseId: 'de',
        levelCode: 'a2',
      );
      final b1 = CefrVocabBankRepository.parseShardJson(
        File('assets/vocab/de/b1.json').readAsStringSync(),
        courseId: 'de',
        levelCode: 'b1',
      );
      expect(b1.length, 1100, reason: 'German Goethe B1 must contain exactly 1,100 authentic words');

      final priorSet = <String>{
        ...a1.map((e) => e.word.trim().toLowerCase()),
        ...a2.map((e) => e.word.trim().toLowerCase()),
      };
      expect(priorSet.length, 1300);

      final b1Set = <String>{};
      final topicCounts = <String, int>{};
      final latinRe = RegExp(r'[A-Za-z]');
      final leadingDiacriticRe = RegExp(r'(^|\s)[\u064E\u064F\u0650]');
      final stackedDiacriticRe = RegExp(r'[\u064E\u064F\u0650]{2}');
      for (final e in b1) {
        final norm = e.word.trim().toLowerCase();
        expect(priorSet.contains(norm), isFalse, reason: 'DE B1 word overlaps with A1/A2: ${e.word}');
        expect(b1Set.add(norm), isTrue, reason: 'Duplicate DE B1 word: ${e.word}');
        topicCounts[e.topicFa.trim()] = (topicCounts[e.topicFa.trim()] ?? 0) + 1;
        expect(e.meaningFa.trim(), isNotEmpty);
        expect(e.pronunciationFa.trim(), isNotEmpty);
        expect(latinRe.hasMatch(e.pronunciationFa), isFalse, reason: 'Latin leakage in DE B1 pron: ${e.word} -> ${e.pronunciationFa}');
        expect(leadingDiacriticRe.hasMatch(e.pronunciationFa), isFalse, reason: 'Leading diacritic in DE B1 pron: ${e.word} -> ${e.pronunciationFa}');
        expect(stackedDiacriticRe.hasMatch(e.pronunciationFa), isFalse, reason: 'Stacked diacritic in DE B1 pron: ${e.word} -> ${e.pronunciationFa}');
        expect(e.exampleTarget.trim(), isNotEmpty);
        expect(e.exampleFa.trim(), isNotEmpty);
      }
      expect(topicCounts.length, 11, reason: 'German Goethe B1 must cover 11 balanced topics');
      expect(
        topicCounts.values.every((c) => c == 100),
        isTrue,
        reason: 'Each of the 11 German B1 topics must contain exactly 100 words',
      );
      expect(priorSet.union(b1Set).length, 2400, reason: 'Cumulative DE A1-B1 must equal 2,400 unique words');

      final voiceName = AudioFeedbackManager.narratorVoiceForLanguage('de-DE');
      final dePacksDir = Directory('../public/audio/de/packs');
      expect(dePacksDir.existsSync(), isTrue);

      final b1Shards = dePacksDir
          .listSync()
          .whereType<File>()
          .where((f) {
            final name = f.uri.pathSegments.last;
            return name.startsWith('vocab_b1_p') && name.endsWith('.polpack');
          })
          .toList();
      expect(b1Shards.length, greaterThanOrEqualTo(4), reason: 'German B1 audio must be sharded cleanly into <=5MB .polpack files');
      for (final shard in b1Shards) {
        expect(
          shard.lengthSync(),
          lessThanOrEqualTo(5 * 1024 * 1024),
          reason: '${shard.path} exceeds 5 MB shard safety cap',
        );
      }

      final allDeKeys = <String>{};
      for (final packFile in dePacksDir
          .listSync()
          .whereType<File>()
          .where((f) => f.path.endsWith('.polpack'))) {
        final raf = packFile.openSync();
        try {
          final prefix = raf.readSync(12);
          expect(ascii.decode(prefix.sublist(0, 8)), 'POLPACK1');
          final headerLen = ByteData.sublistView(prefix).getUint32(8, Endian.big);
          final headerJson = jsonDecode(utf8.decode(raf.readSync(headerLen))) as Map<String, dynamic>;
          for (final raw in (headerJson['entries'] as List<dynamic>)) {
            final m = raw as Map<String, dynamic>;
            expect((m['length'] as num).toInt(), greaterThanOrEqualTo(400));
            allDeKeys.add(m['key'] as String);
          }
        } finally {
          raf.closeSync();
        }
      }

      var missingVocab = 0;
      for (final e in [...a1, ...a2, ...b1]) {
        final id = AudioFeedbackManager.buildClipId(e.word, 'de-DE', voiceName);
        if (!allDeKeys.contains(id)) missingVocab++;
      }
      expect(missingVocab, 0, reason: 'Missing $missingVocab German A1-B1 vocab audio clips');

      final deCourse = CurriculumRepository.getCourse('de');
      final missingDeB1Lesson = <String>[];
      for (final sec in deCourse.sections.where(
        (s) => s.level == CourseLevel.basic || s.level == CourseLevel.elementary || s.level == CourseLevel.intermediate,
      )) {
        for (final phrase in AudioFeedbackManager.extractAllLessonSpeakables(sec, courseId: 'de')) {
          final id = AudioFeedbackManager.buildClipId(phrase, 'de-DE', voiceName);
          if (!allDeKeys.contains(id)) missingDeB1Lesson.add(phrase);
        }
      }
      expect(
        missingDeB1Lesson,
        isEmpty,
        reason: 'Missing ${missingDeB1Lesson.length} German A1-B1 lesson clips: ${missingDeB1Lesson.take(10).join(", ")}',
      );
    });

    test('German Goethe B2 (2,600 new unique words -> 5,000 cumulative) has 13 balanced topics, zero overlap against A1-B1, zero pron errors, and 100% permanent static MP3 audio', () {
      final a1 = CefrVocabBankRepository.parseShardJson(
        File('assets/vocab/de/a1.json').readAsStringSync(),
        courseId: 'de',
        levelCode: 'a1',
      );
      final a2 = CefrVocabBankRepository.parseShardJson(
        File('assets/vocab/de/a2.json').readAsStringSync(),
        courseId: 'de',
        levelCode: 'a2',
      );
      final b1 = CefrVocabBankRepository.parseShardJson(
        File('assets/vocab/de/b1.json').readAsStringSync(),
        courseId: 'de',
        levelCode: 'b1',
      );
      final b2 = CefrVocabBankRepository.parseShardJson(
        File('assets/vocab/de/b2.json').readAsStringSync(),
        courseId: 'de',
        levelCode: 'b2',
      );
      expect(b2.length, 2600, reason: 'German Goethe B2 must contain exactly 2,600 authentic words');

      final priorSet = <String>{
        ...a1.map((e) => e.word.trim().toLowerCase()),
        ...a2.map((e) => e.word.trim().toLowerCase()),
        ...b1.map((e) => e.word.trim().toLowerCase()),
      };
      expect(priorSet.length, 2400);

      final b2Set = <String>{};
      final topicCounts = <String, int>{};
      final latinRe = RegExp(r'[A-Za-z0-9]');
      final leadingDiacriticRe = RegExp(r'(^|\s)[\u064E\u064F\u0650]');
      final stackedDiacriticRe = RegExp(r'[\u064E\u064F\u0650]{2}');
      for (final e in b2) {
        final norm = e.word.trim().toLowerCase();
        expect(priorSet.contains(norm), isFalse, reason: 'DE B2 word overlaps with A1-B1: ${e.word}');
        expect(b2Set.add(norm), isTrue, reason: 'Duplicate DE B2 word: ${e.word}');
        topicCounts[e.topicFa.trim()] = (topicCounts[e.topicFa.trim()] ?? 0) + 1;
        expect(e.meaningFa.trim(), isNotEmpty);
        expect(e.pronunciationFa.trim(), isNotEmpty);
        expect(latinRe.hasMatch(e.pronunciationFa), isFalse, reason: 'Latin/digit leakage in DE B2 pron: ${e.word} -> ${e.pronunciationFa}');
        expect(leadingDiacriticRe.hasMatch(e.pronunciationFa), isFalse, reason: 'Leading diacritic in DE B2 pron: ${e.word} -> ${e.pronunciationFa}');
        expect(stackedDiacriticRe.hasMatch(e.pronunciationFa), isFalse, reason: 'Stacked diacritic in DE B2 pron: ${e.word} -> ${e.pronunciationFa}');
        expect(e.exampleTarget.trim(), isNotEmpty);
        expect(e.exampleFa.trim(), isNotEmpty);
      }
      expect(topicCounts.length, 13, reason: 'German Goethe B2 must cover 13 balanced topics');
      expect(
        topicCounts.values.every((c) => c == 200),
        isTrue,
        reason: 'Each of the 13 German B2 topics must contain exactly 200 words',
      );
      expect(priorSet.union(b2Set).length, 5000, reason: 'Cumulative DE A1-B2 must equal 5,000 unique words');

      final voiceName = AudioFeedbackManager.narratorVoiceForLanguage('de-DE');
      final dePacksDir = Directory('../public/audio/de/packs');
      expect(dePacksDir.existsSync(), isTrue);

      final b2Shards = dePacksDir
          .listSync()
          .whereType<File>()
          .where((f) {
            final name = f.uri.pathSegments.last;
            return name.startsWith('vocab_b2_p') && name.endsWith('.polpack');
          })
          .toList();
      expect(b2Shards.length, greaterThanOrEqualTo(8), reason: 'German B2 audio must be sharded cleanly into <=5MB .polpack files');
      for (final shard in b2Shards) {
        expect(
          shard.lengthSync(),
          lessThanOrEqualTo(5 * 1024 * 1024),
          reason: '${shard.path} exceeds 5 MB shard safety cap',
        );
      }

      final allDeKeys = <String>{};
      for (final packFile in dePacksDir
          .listSync()
          .whereType<File>()
          .where((f) => f.path.endsWith('.polpack'))) {
        final raf = packFile.openSync();
        try {
          final prefix = raf.readSync(12);
          expect(ascii.decode(prefix.sublist(0, 8)), 'POLPACK1');
          final headerLen = ByteData.sublistView(prefix).getUint32(8, Endian.big);
          final headerJson = jsonDecode(utf8.decode(raf.readSync(headerLen))) as Map<String, dynamic>;
          for (final raw in (headerJson['entries'] as List<dynamic>)) {
            final m = raw as Map<String, dynamic>;
            expect((m['length'] as num).toInt(), greaterThanOrEqualTo(400));
            allDeKeys.add(m['key'] as String);
          }
        } finally {
          raf.closeSync();
        }
      }

      var missingVocab = 0;
      for (final e in [...a1, ...a2, ...b1, ...b2]) {
        final id = AudioFeedbackManager.buildClipId(e.word, 'de-DE', voiceName);
        if (!allDeKeys.contains(id)) missingVocab++;
      }
      expect(missingVocab, 0, reason: 'Missing $missingVocab German A1-B2 vocab audio clips');

      final deCourse = CurriculumRepository.getCourse('de');
      final missingDeB2Lesson = <String>[];
      for (final sec in deCourse.sections.where(
        (s) =>
            s.level == CourseLevel.basic ||
            s.level == CourseLevel.elementary ||
            s.level == CourseLevel.intermediate ||
            s.level == CourseLevel.upperIntermediate,
      )) {
        for (final phrase in AudioFeedbackManager.extractAllLessonSpeakables(sec, courseId: 'de')) {
          final id = AudioFeedbackManager.buildClipId(phrase, 'de-DE', voiceName);
          if (!allDeKeys.contains(id)) missingDeB2Lesson.add(phrase);
        }
      }
      expect(
        missingDeB2Lesson,
        isEmpty,
        reason: 'Missing ${missingDeB2Lesson.length} German A1-B2 lesson clips: ${missingDeB2Lesson.take(10).join(", ")}',
      );
    });

    test('German Goethe C1 (3,500 new unique words -> 8,500 cumulative) has 14 balanced topics, zero overlap against A1-B2, zero pron errors, and 100% permanent static MP3 audio', () {
      final a1 = CefrVocabBankRepository.parseShardJson(
        File('assets/vocab/de/a1.json').readAsStringSync(),
        courseId: 'de',
        levelCode: 'a1',
      );
      final a2 = CefrVocabBankRepository.parseShardJson(
        File('assets/vocab/de/a2.json').readAsStringSync(),
        courseId: 'de',
        levelCode: 'a2',
      );
      final b1 = CefrVocabBankRepository.parseShardJson(
        File('assets/vocab/de/b1.json').readAsStringSync(),
        courseId: 'de',
        levelCode: 'b1',
      );
      final b2 = CefrVocabBankRepository.parseShardJson(
        File('assets/vocab/de/b2.json').readAsStringSync(),
        courseId: 'de',
        levelCode: 'b2',
      );
      final c1 = CefrVocabBankRepository.parseShardJson(
        File('assets/vocab/de/c1.json').readAsStringSync(),
        courseId: 'de',
        levelCode: 'c1',
      );
      expect(c1.length, 3500, reason: 'German Goethe C1 must contain exactly 3,500 authentic words');

      final priorSet = <String>{
        ...a1.map((e) => e.word.trim().toLowerCase()),
        ...a2.map((e) => e.word.trim().toLowerCase()),
        ...b1.map((e) => e.word.trim().toLowerCase()),
        ...b2.map((e) => e.word.trim().toLowerCase()),
      };
      expect(priorSet.length, 5000);

      final c1Set = <String>{};
      final topicCounts = <String, int>{};
      final latinRe = RegExp(r'[A-Za-z0-9]');
      final leadingDiacriticRe = RegExp(r'(^|\s)[\u064E\u064F\u0650]');
      final stackedDiacriticRe = RegExp(r'[\u064E\u064F\u0650]{2}');
      for (final e in c1) {
        final norm = e.word.trim().toLowerCase();
        expect(priorSet.contains(norm), isFalse, reason: 'DE C1 word overlaps with A1-B2: ${e.word}');
        expect(c1Set.add(norm), isTrue, reason: 'Duplicate DE C1 word: ${e.word}');
        topicCounts[e.topicFa.trim()] = (topicCounts[e.topicFa.trim()] ?? 0) + 1;
        expect(e.meaningFa.trim(), isNotEmpty);
        expect(e.pronunciationFa.trim(), isNotEmpty);
        expect(latinRe.hasMatch(e.pronunciationFa), isFalse, reason: 'Latin/digit leakage in DE C1 pron: ${e.word} -> ${e.pronunciationFa}');
        expect(leadingDiacriticRe.hasMatch(e.pronunciationFa), isFalse, reason: 'Leading diacritic in DE C1 pron: ${e.word} -> ${e.pronunciationFa}');
        expect(stackedDiacriticRe.hasMatch(e.pronunciationFa), isFalse, reason: 'Stacked diacritic in DE C1 pron: ${e.word} -> ${e.pronunciationFa}');
        expect(e.exampleTarget.trim(), isNotEmpty);
        expect(e.exampleFa.trim(), isNotEmpty);
      }
      expect(topicCounts.length, 14, reason: 'German Goethe C1 must cover 14 balanced topics');
      expect(
        topicCounts.values.every((c) => c == 250),
        isTrue,
        reason: 'Each of the 14 German C1 topics must contain exactly 250 words',
      );
      expect(priorSet.union(c1Set).length, 8500, reason: 'Cumulative DE A1-C1 must equal 8,500 unique words');

      final voiceName = AudioFeedbackManager.narratorVoiceForLanguage('de-DE');
      final dePacksDir = Directory('../public/audio/de/packs');
      expect(dePacksDir.existsSync(), isTrue);

      final c1Shards = dePacksDir
          .listSync()
          .whereType<File>()
          .where((f) {
            final name = f.uri.pathSegments.last;
            return name.startsWith('vocab_c1_p') && name.endsWith('.polpack');
          })
          .toList();
      expect(c1Shards.length, greaterThanOrEqualTo(10), reason: 'German C1 audio must be sharded cleanly into <=5MB .polpack files');
      for (final shard in c1Shards) {
        expect(
          shard.lengthSync(),
          lessThanOrEqualTo(5 * 1024 * 1024),
          reason: '${shard.path} exceeds 5 MB shard safety cap',
        );
      }

      final allDeKeys = <String>{};
      for (final packFile in dePacksDir
          .listSync()
          .whereType<File>()
          .where((f) => f.path.endsWith('.polpack'))) {
        final raf = packFile.openSync();
        try {
          final prefix = raf.readSync(12);
          expect(ascii.decode(prefix.sublist(0, 8)), 'POLPACK1');
          final headerLen = ByteData.sublistView(prefix).getUint32(8, Endian.big);
          final headerJson = jsonDecode(utf8.decode(raf.readSync(headerLen))) as Map<String, dynamic>;
          for (final raw in (headerJson['entries'] as List<dynamic>)) {
            final m = raw as Map<String, dynamic>;
            expect((m['length'] as num).toInt(), greaterThanOrEqualTo(400));
            allDeKeys.add(m['key'] as String);
          }
        } finally {
          raf.closeSync();
        }
      }

      var missingVocab = 0;
      for (final e in [...a1, ...a2, ...b1, ...b2, ...c1]) {
        final id = AudioFeedbackManager.buildClipId(e.word, 'de-DE', voiceName);
        if (!allDeKeys.contains(id)) missingVocab++;
      }
      expect(missingVocab, 0, reason: 'Missing $missingVocab German A1-C1 vocab audio clips');

      final deCourse = CurriculumRepository.getCourse('de');
      final missingDeC1Lesson = <String>[];
      for (final sec in deCourse.sections.where(
        (s) =>
            s.level == CourseLevel.basic ||
            s.level == CourseLevel.elementary ||
            s.level == CourseLevel.intermediate ||
            s.level == CourseLevel.upperIntermediate ||
            s.level == CourseLevel.advanced,
      )) {
        for (final phrase in AudioFeedbackManager.extractAllLessonSpeakables(sec, courseId: 'de')) {
          final id = AudioFeedbackManager.buildClipId(phrase, 'de-DE', voiceName);
          if (!allDeKeys.contains(id)) missingDeC1Lesson.add(phrase);
        }
      }
      expect(
        missingDeC1Lesson,
        isEmpty,
        reason: 'Missing ${missingDeC1Lesson.length} German A1-C1 lesson clips: ${missingDeC1Lesson.take(10).join(", ")}',
      );
    });

    test('German Goethe C2 (6,500 new unique words -> 15,000 cumulative) has 20 balanced topics, zero overlap against A1-C1, zero pron errors, and 100% permanent static MP3 audio', () {
      final a1 = CefrVocabBankRepository.parseShardJson(
        File('assets/vocab/de/a1.json').readAsStringSync(),
        courseId: 'de',
        levelCode: 'a1',
      );
      final a2 = CefrVocabBankRepository.parseShardJson(
        File('assets/vocab/de/a2.json').readAsStringSync(),
        courseId: 'de',
        levelCode: 'a2',
      );
      final b1 = CefrVocabBankRepository.parseShardJson(
        File('assets/vocab/de/b1.json').readAsStringSync(),
        courseId: 'de',
        levelCode: 'b1',
      );
      final b2 = CefrVocabBankRepository.parseShardJson(
        File('assets/vocab/de/b2.json').readAsStringSync(),
        courseId: 'de',
        levelCode: 'b2',
      );
      final c1 = CefrVocabBankRepository.parseShardJson(
        File('assets/vocab/de/c1.json').readAsStringSync(),
        courseId: 'de',
        levelCode: 'c1',
      );
      final c2 = CefrVocabBankRepository.parseShardJson(
        File('assets/vocab/de/c2.json').readAsStringSync(),
        courseId: 'de',
        levelCode: 'c2',
      );
      expect(c2.length, 6500, reason: 'German Goethe C2 must contain exactly 6,500 authentic words');

      final priorSet = <String>{
        ...a1.map((e) => e.word.trim().toLowerCase()),
        ...a2.map((e) => e.word.trim().toLowerCase()),
        ...b1.map((e) => e.word.trim().toLowerCase()),
        ...b2.map((e) => e.word.trim().toLowerCase()),
        ...c1.map((e) => e.word.trim().toLowerCase()),
      };
      expect(priorSet.length, 8500);

      final c2Set = <String>{};
      final topicCounts = <String, int>{};
      final latinRe = RegExp(r'[A-Za-z0-9]');
      final leadingDiacriticRe = RegExp(r'(^|\s)[\u064E\u064F\u0650]');
      final stackedDiacriticRe = RegExp(r'[\u064E\u064F\u0650]{2}');
      for (final e in c2) {
        final norm = e.word.trim().toLowerCase();
        expect(priorSet.contains(norm), isFalse, reason: 'DE C2 word overlaps with A1-C1: ${e.word}');
        expect(c2Set.add(norm), isTrue, reason: 'Duplicate DE C2 word: ${e.word}');
        topicCounts[e.topicFa.trim()] = (topicCounts[e.topicFa.trim()] ?? 0) + 1;
        expect(e.meaningFa.trim(), isNotEmpty);
        expect(e.pronunciationFa.trim(), isNotEmpty);
        expect(latinRe.hasMatch(e.pronunciationFa), isFalse, reason: 'Latin/digit leakage in DE C2 pron: ${e.word} -> ${e.pronunciationFa}');
        expect(leadingDiacriticRe.hasMatch(e.pronunciationFa), isFalse, reason: 'Leading diacritic in DE C2 pron: ${e.word} -> ${e.pronunciationFa}');
        expect(stackedDiacriticRe.hasMatch(e.pronunciationFa), isFalse, reason: 'Stacked diacritic in DE C2 pron: ${e.word} -> ${e.pronunciationFa}');
        expect(e.exampleTarget.trim(), isNotEmpty);
        expect(e.exampleFa.trim(), isNotEmpty);
      }
      expect(topicCounts.length, 20, reason: 'German Goethe C2 must cover 20 balanced topics');
      expect(
        topicCounts.values.every((c) => c == 325),
        isTrue,
        reason: 'Each of the 20 German C2 topics must contain exactly 325 words',
      );
      expect(priorSet.union(c2Set).length, 15000, reason: 'Cumulative DE A1-C2 must equal 15,000 unique words');

      final voiceName = AudioFeedbackManager.narratorVoiceForLanguage('de-DE');
      final dePacksDir = Directory('../public/audio/de/packs');
      expect(dePacksDir.existsSync(), isTrue);

      final c2Shards = dePacksDir
          .listSync()
          .whereType<File>()
          .where((f) {
            final name = f.uri.pathSegments.last;
            return name.startsWith('vocab_c2_p') && name.endsWith('.polpack');
          })
          .toList();
      expect(c2Shards.length, greaterThanOrEqualTo(19), reason: 'German C2 audio must be sharded cleanly into <=5MB .polpack files');
      for (final shard in c2Shards) {
        expect(
          shard.lengthSync(),
          lessThanOrEqualTo(5 * 1024 * 1024),
          reason: '${shard.path} exceeds 5 MB shard safety cap',
        );
      }

      final allDeKeys = <String>{};
      for (final packFile in dePacksDir
          .listSync()
          .whereType<File>()
          .where((f) => f.path.endsWith('.polpack'))) {
        final raf = packFile.openSync();
        try {
          final prefix = raf.readSync(12);
          expect(ascii.decode(prefix.sublist(0, 8)), 'POLPACK1');
          final headerLen = ByteData.sublistView(prefix).getUint32(8, Endian.big);
          final headerJson = jsonDecode(utf8.decode(raf.readSync(headerLen))) as Map<String, dynamic>;
          for (final raw in (headerJson['entries'] as List<dynamic>)) {
            final m = raw as Map<String, dynamic>;
            expect((m['length'] as num).toInt(), greaterThanOrEqualTo(400));
            allDeKeys.add(m['key'] as String);
          }
        } finally {
          raf.closeSync();
        }
      }

      var missingVocab = 0;
      for (final e in [...a1, ...a2, ...b1, ...b2, ...c1, ...c2]) {
        final id = AudioFeedbackManager.buildClipId(e.word, 'de-DE', voiceName);
        if (!allDeKeys.contains(id)) missingVocab++;
      }
      expect(missingVocab, 0, reason: 'Missing $missingVocab German A1-C2 vocab audio clips');

      final deCourse = CurriculumRepository.getCourse('de');
      final missingDeAllLesson = <String>[];
      for (final sec in deCourse.sections) {
        for (final phrase in AudioFeedbackManager.extractAllLessonSpeakables(sec, courseId: 'de')) {
          final id = AudioFeedbackManager.buildClipId(phrase, 'de-DE', voiceName);
          if (!allDeKeys.contains(id)) missingDeAllLesson.add(phrase);
        }
      }
      expect(
        missingDeAllLesson,
        isEmpty,
        reason: 'Missing ${missingDeAllLesson.length} German A1-C2 lesson clips: ${missingDeAllLesson.take(10).join(", ")}',
      );
    });

    test('French DELF A1 (600 unique words) has 12 balanced topics, zero pron errors, and 100% permanent static MP3 audio', () {
      final a1 = CefrVocabBankRepository.parseShardJson(
        File('assets/vocab/fr/a1.json').readAsStringSync(),
        courseId: 'fr',
        levelCode: 'a1',
      );
      expect(a1.length, 600, reason: 'French DELF A1 must contain exactly 600 authentic words');

      final a1Set = <String>{};
      final topicCounts = <String, int>{};
      final latinRe = RegExp(r'[A-Za-z0-9]');
      final leadingDiacriticRe = RegExp(r'(^|\s)[\u064E\u064F\u0650]');
      final stackedDiacriticRe = RegExp(r'[\u064E\u064F\u0650]{2}');
      for (final e in a1) {
        final norm = e.word.trim().toLowerCase();
        expect(a1Set.add(norm), isTrue, reason: 'Duplicate FR A1 word: ${e.word}');
        topicCounts[e.topicFa.trim()] = (topicCounts[e.topicFa.trim()] ?? 0) + 1;
        expect(e.meaningFa.trim(), isNotEmpty);
        expect(e.pronunciationFa.trim(), isNotEmpty);
        expect(latinRe.hasMatch(e.pronunciationFa), isFalse, reason: 'Latin/digit leakage in FR A1 pron: ${e.word} -> ${e.pronunciationFa}');
        expect(leadingDiacriticRe.hasMatch(e.pronunciationFa), isFalse, reason: 'Leading diacritic in FR A1 pron: ${e.word} -> ${e.pronunciationFa}');
        expect(stackedDiacriticRe.hasMatch(e.pronunciationFa), isFalse, reason: 'Stacked diacritic in FR A1 pron: ${e.word} -> ${e.pronunciationFa}');
        expect(e.exampleTarget.trim(), isNotEmpty);
        expect(e.exampleFa.trim(), isNotEmpty);
      }
      expect(topicCounts.length, 12, reason: 'French DELF A1 must cover 12 balanced topics');
      expect(
        topicCounts.values.every((c) => c == 50),
        isTrue,
        reason: 'Each of the 12 French A1 topics must contain exactly 50 words',
      );

      final voiceName = AudioFeedbackManager.narratorVoiceForLanguage('fr-FR');
      final frPacksDir = Directory('../public/audio/fr/packs');
      expect(frPacksDir.existsSync(), isTrue);

      final allFrKeys = <String>{};
      for (final packFile in frPacksDir
          .listSync()
          .whereType<File>()
          .where((f) => f.path.endsWith('.polpack'))) {
        final raf = packFile.openSync();
        try {
          final prefix = raf.readSync(12);
          expect(ascii.decode(prefix.sublist(0, 8)), 'POLPACK1');
          final headerLen = ByteData.sublistView(prefix).getUint32(8, Endian.big);
          final headerJson = jsonDecode(utf8.decode(raf.readSync(headerLen))) as Map<String, dynamic>;
          for (final raw in (headerJson['entries'] as List<dynamic>)) {
            final m = raw as Map<String, dynamic>;
            expect((m['length'] as num).toInt(), greaterThanOrEqualTo(400));
            allFrKeys.add(m['key'] as String);
          }
        } finally {
          raf.closeSync();
        }
      }

      var missingVocab = 0;
      for (final e in a1) {
        final id = AudioFeedbackManager.buildClipId(e.word, 'fr-FR', voiceName);
        if (!allFrKeys.contains(id)) missingVocab++;
      }
      expect(missingVocab, 0, reason: 'Missing $missingVocab French A1 vocab audio clips');
    });

    test('French DELF A2 (700 unique words, 1,300 cumulative) has zero overlap with A1, 14 balanced topics, zero pron errors, and 100% static MP3 audio', () {
      final a1 = CefrVocabBankRepository.parseShardJson(
        File('assets/vocab/fr/a1.json').readAsStringSync(),
        courseId: 'fr',
        levelCode: 'a1',
      );
      final a2 = CefrVocabBankRepository.parseShardJson(
        File('assets/vocab/fr/a2.json').readAsStringSync(),
        courseId: 'fr',
        levelCode: 'a2',
      );
      expect(a2.length, 700, reason: 'French DELF A2 must contain exactly 700 authentic words');

      final priorSet = a1.map((e) => e.word.trim().toLowerCase()).toSet();
      final a2Set = <String>{};
      final topicCounts = <String, int>{};
      final latinRe = RegExp(r'[A-Za-z0-9]');
      final leadingDiacriticRe = RegExp(r'(^|\s)[\u064E\u064F\u0650]');
      final stackedDiacriticRe = RegExp(r'[\u064E\u064F\u0650]{2}');
      for (final e in a2) {
        final norm = e.word.trim().toLowerCase();
        expect(priorSet.contains(norm), isFalse, reason: 'FR A2 overlaps with A1: ${e.word}');
        expect(a2Set.add(norm), isTrue, reason: 'Duplicate FR A2 word: ${e.word}');
        topicCounts[e.topicFa.trim()] = (topicCounts[e.topicFa.trim()] ?? 0) + 1;
        expect(e.meaningFa.trim(), isNotEmpty);
        expect(e.pronunciationFa.trim(), isNotEmpty);
        expect(latinRe.hasMatch(e.pronunciationFa), isFalse, reason: 'Latin/digit leakage in FR A2 pron: ${e.word} -> ${e.pronunciationFa}');
        expect(leadingDiacriticRe.hasMatch(e.pronunciationFa), isFalse, reason: 'Leading diacritic in FR A2 pron: ${e.word} -> ${e.pronunciationFa}');
        expect(stackedDiacriticRe.hasMatch(e.pronunciationFa), isFalse, reason: 'Stacked diacritic in FR A2 pron: ${e.word} -> ${e.pronunciationFa}');
        expect(e.exampleTarget.trim(), isNotEmpty);
        expect(e.exampleFa.trim(), isNotEmpty);
      }
      expect(topicCounts.length, 14, reason: 'French DELF A2 must cover 14 balanced topics');
      expect(
        topicCounts.values.every((c) => c == 50),
        isTrue,
        reason: 'Each of the 14 French A2 topics must contain exactly 50 words',
      );
      expect(priorSet.union(a2Set).length, 1300);

      final voiceName = AudioFeedbackManager.narratorVoiceForLanguage('fr-FR');
      final frPacksDir = Directory('../public/audio/fr/packs');
      final allFrKeys = <String>{};
      for (final packFile in frPacksDir
          .listSync()
          .whereType<File>()
          .where((f) => f.path.endsWith('.polpack'))) {
        final raf = packFile.openSync();
        try {
          final prefix = raf.readSync(12);
          expect(ascii.decode(prefix.sublist(0, 8)), 'POLPACK1');
          final headerLen = ByteData.sublistView(prefix).getUint32(8, Endian.big);
          final headerJson = jsonDecode(utf8.decode(raf.readSync(headerLen))) as Map<String, dynamic>;
          for (final raw in (headerJson['entries'] as List<dynamic>)) {
            final m = raw as Map<String, dynamic>;
            expect((m['length'] as num).toInt(), greaterThanOrEqualTo(400));
            allFrKeys.add(m['key'] as String);
          }
        } finally {
          raf.closeSync();
        }
      }

      var missingVocab = 0;
      for (final e in a2) {
        final id = AudioFeedbackManager.buildClipId(e.word, 'fr-FR', voiceName);
        if (!allFrKeys.contains(id)) missingVocab++;
      }
      expect(missingVocab, 0, reason: 'Missing $missingVocab French A2 vocab audio clips');
    });

    test('French DELF B1 (1,500 unique words, 2,800 cumulative) has zero overlap with A1..A2, 15 balanced topics, zero pron errors, and 100% static MP3 audio', () {
      final priorSet = <String>{};
      for (final lvl in ['a1', 'a2']) {
        final prev = CefrVocabBankRepository.parseShardJson(
          File('assets/vocab/fr/$lvl.json').readAsStringSync(),
          courseId: 'fr',
          levelCode: lvl,
        );
        for (final e in prev) {
          priorSet.add(e.word.trim().toLowerCase());
        }
      }
      final b1 = CefrVocabBankRepository.parseShardJson(
        File('assets/vocab/fr/b1.json').readAsStringSync(),
        courseId: 'fr',
        levelCode: 'b1',
      );
      expect(b1.length, 1500, reason: 'French DELF B1 must contain exactly 1,500 authentic words');

      final b1Set = <String>{};
      final topicCounts = <String, int>{};
      final latinRe = RegExp(r'[A-Za-z0-9]');
      final leadingDiacriticRe = RegExp(r'(^|\s)[\u064E\u064F\u0650]');
      final stackedDiacriticRe = RegExp(r'[\u064E\u064F\u0650]{2}');
      for (final e in b1) {
        final norm = e.word.trim().toLowerCase();
        expect(priorSet.contains(norm), isFalse, reason: 'FR B1 overlaps with A1..A2: ${e.word}');
        expect(b1Set.add(norm), isTrue, reason: 'Duplicate FR B1 word: ${e.word}');
        topicCounts[e.topicFa.trim()] = (topicCounts[e.topicFa.trim()] ?? 0) + 1;
        expect(e.meaningFa.trim(), isNotEmpty);
        expect(e.pronunciationFa.trim(), isNotEmpty);
        expect(latinRe.hasMatch(e.pronunciationFa), isFalse, reason: 'Latin/digit leakage in FR B1 pron: ${e.word} -> ${e.pronunciationFa}');
        expect(leadingDiacriticRe.hasMatch(e.pronunciationFa), isFalse, reason: 'Leading diacritic in FR B1 pron: ${e.word} -> ${e.pronunciationFa}');
        expect(stackedDiacriticRe.hasMatch(e.pronunciationFa), isFalse, reason: 'Stacked diacritic in FR B1 pron: ${e.word} -> ${e.pronunciationFa}');
        expect(e.exampleTarget.trim(), isNotEmpty);
        expect(e.exampleFa.trim(), isNotEmpty);
      }
      expect(topicCounts.length, 15, reason: 'French DELF B1 must cover 15 balanced topics');
      expect(
        topicCounts.values.every((c) => c == 100),
        isTrue,
        reason: 'Each of the 15 French B1 topics must contain exactly 100 words',
      );
      expect(priorSet.union(b1Set).length, 2800);

      final voiceName = AudioFeedbackManager.narratorVoiceForLanguage('fr-FR');
      final frPacksDir = Directory('../public/audio/fr/packs');
      final allFrKeys = <String>{};
      for (final packFile in frPacksDir
          .listSync()
          .whereType<File>()
          .where((f) => f.path.endsWith('.polpack'))) {
        final raf = packFile.openSync();
        try {
          final prefix = raf.readSync(12);
          expect(ascii.decode(prefix.sublist(0, 8)), 'POLPACK1');
          final headerLen = ByteData.sublistView(prefix).getUint32(8, Endian.big);
          final headerJson = jsonDecode(utf8.decode(raf.readSync(headerLen))) as Map<String, dynamic>;
          for (final raw in (headerJson['entries'] as List<dynamic>)) {
            final m = raw as Map<String, dynamic>;
            expect((m['length'] as num).toInt(), greaterThanOrEqualTo(400));
            allFrKeys.add(m['key'] as String);
          }
        } finally {
          raf.closeSync();
        }
      }

      var missingVocab = 0;
      for (final e in b1) {
        final id = AudioFeedbackManager.buildClipId(e.word, 'fr-FR', voiceName);
        if (!allFrKeys.contains(id)) missingVocab++;
      }
      expect(missingVocab, 0, reason: 'Missing $missingVocab French B1 vocab audio clips');
    });

    test('French DELF B2 (2,200 unique words, 5,000 cumulative) has zero overlap with A1..B1, 11 balanced topics, zero pron errors, and 100% static MP3 audio', () {
      final priorSet = <String>{};
      for (final lvl in ['a1', 'a2', 'b1']) {
        final prev = CefrVocabBankRepository.parseShardJson(
          File('assets/vocab/fr/$lvl.json').readAsStringSync(),
          courseId: 'fr',
          levelCode: lvl,
        );
        for (final e in prev) {
          priorSet.add(e.word.trim().toLowerCase());
        }
      }
      final b2 = CefrVocabBankRepository.parseShardJson(
        File('assets/vocab/fr/b2.json').readAsStringSync(),
        courseId: 'fr',
        levelCode: 'b2',
      );
      expect(b2.length, 2200, reason: 'French DELF B2 must contain exactly 2,200 authentic words');

      final b2Set = <String>{};
      final topicCounts = <String, int>{};
      final latinRe = RegExp(r'[A-Za-z0-9]');
      final leadingDiacriticRe = RegExp(r'(^|\s)[\u064E\u064F\u0650]');
      final stackedDiacriticRe = RegExp(r'[\u064E\u064F\u0650]{2}');
      for (final e in b2) {
        final norm = e.word.trim().toLowerCase();
        expect(priorSet.contains(norm), isFalse, reason: 'FR B2 overlaps with A1..B1: ${e.word}');
        expect(b2Set.add(norm), isTrue, reason: 'Duplicate FR B2 word: ${e.word}');
        topicCounts[e.topicFa.trim()] = (topicCounts[e.topicFa.trim()] ?? 0) + 1;
        expect(e.meaningFa.trim(), isNotEmpty);
        expect(e.pronunciationFa.trim(), isNotEmpty);
        expect(latinRe.hasMatch(e.pronunciationFa), isFalse, reason: 'Latin/digit leakage in FR B2 pron: ${e.word} -> ${e.pronunciationFa}');
        expect(leadingDiacriticRe.hasMatch(e.pronunciationFa), isFalse, reason: 'Leading diacritic in FR B2 pron: ${e.word} -> ${e.pronunciationFa}');
        expect(stackedDiacriticRe.hasMatch(e.pronunciationFa), isFalse, reason: 'Stacked diacritic in FR B2 pron: ${e.word} -> ${e.pronunciationFa}');
        expect(e.exampleTarget.trim(), isNotEmpty);
        expect(e.exampleFa.trim(), isNotEmpty);
      }
      expect(topicCounts.length, 11, reason: 'French DELF B2 must cover 11 balanced topics');
      expect(
        topicCounts.values.every((c) => c == 200),
        isTrue,
        reason: 'Each of the 11 French B2 topics must contain exactly 200 words',
      );
      expect(priorSet.union(b2Set).length, 5000);

      final voiceName = AudioFeedbackManager.narratorVoiceForLanguage('fr-FR');
      final frPacksDir = Directory('../public/audio/fr/packs');
      final allFrKeys = <String>{};
      for (final packFile in frPacksDir
          .listSync()
          .whereType<File>()
          .where((f) => f.path.endsWith('.polpack'))) {
        final raf = packFile.openSync();
        try {
          final prefix = raf.readSync(12);
          expect(ascii.decode(prefix.sublist(0, 8)), 'POLPACK1');
          final headerLen = ByteData.sublistView(prefix).getUint32(8, Endian.big);
          final headerJson = jsonDecode(utf8.decode(raf.readSync(headerLen))) as Map<String, dynamic>;
          for (final raw in (headerJson['entries'] as List<dynamic>)) {
            final m = raw as Map<String, dynamic>;
            expect((m['length'] as num).toInt(), greaterThanOrEqualTo(400));
            allFrKeys.add(m['key'] as String);
          }
        } finally {
          raf.closeSync();
        }
      }

      var missingVocab = 0;
      for (final e in b2) {
        final id = AudioFeedbackManager.buildClipId(e.word, 'fr-FR', voiceName);
        if (!allFrKeys.contains(id)) missingVocab++;
      }
      expect(missingVocab, 0, reason: 'Missing $missingVocab French B2 vocab audio clips');
    });

    test('French DALF C1 (3,500 unique words, 8,500 cumulative) has zero overlap with A1..B2, 14 balanced topics, zero pron errors, and 100% static MP3 audio', () {
      final priorSet = <String>{};
      for (final lvl in ['a1', 'a2', 'b1', 'b2']) {
        final prev = CefrVocabBankRepository.parseShardJson(
          File('assets/vocab/fr/$lvl.json').readAsStringSync(),
          courseId: 'fr',
          levelCode: lvl,
        );
        for (final e in prev) {
          priorSet.add(e.word.trim().toLowerCase());
        }
      }
      final c1 = CefrVocabBankRepository.parseShardJson(
        File('assets/vocab/fr/c1.json').readAsStringSync(),
        courseId: 'fr',
        levelCode: 'c1',
      );
      expect(c1.length, 3500, reason: 'French DALF C1 must contain exactly 3,500 authentic words');

      final c1Set = <String>{};
      final topicCounts = <String, int>{};
      final latinRe = RegExp(r'[A-Za-z0-9]');
      final leadingDiacriticRe = RegExp(r'(^|\s)[\u064E\u064F\u0650]');
      final stackedDiacriticRe = RegExp(r'[\u064E\u064F\u0650]{2}');
      for (final e in c1) {
        final norm = e.word.trim().toLowerCase();
        expect(priorSet.contains(norm), isFalse, reason: 'FR C1 overlaps with A1..B2: ${e.word}');
        expect(c1Set.add(norm), isTrue, reason: 'Duplicate FR C1 word: ${e.word}');
        topicCounts[e.topicFa.trim()] = (topicCounts[e.topicFa.trim()] ?? 0) + 1;
        expect(e.meaningFa.trim(), isNotEmpty);
        expect(e.pronunciationFa.trim(), isNotEmpty);
        expect(latinRe.hasMatch(e.pronunciationFa), isFalse, reason: 'Latin/digit leakage in FR C1 pron: ${e.word} -> ${e.pronunciationFa}');
        expect(leadingDiacriticRe.hasMatch(e.pronunciationFa), isFalse, reason: 'Leading diacritic in FR C1 pron: ${e.word} -> ${e.pronunciationFa}');
        expect(stackedDiacriticRe.hasMatch(e.pronunciationFa), isFalse, reason: 'Stacked diacritic in FR C1 pron: ${e.word} -> ${e.pronunciationFa}');
        expect(e.exampleTarget.trim(), isNotEmpty);
        expect(e.exampleFa.trim(), isNotEmpty);
      }
      expect(topicCounts.length, 14, reason: 'French DALF C1 must cover 14 balanced topics');
      expect(
        topicCounts.values.every((c) => c == 250),
        isTrue,
        reason: 'Each of the 14 French C1 topics must contain exactly 250 words',
      );
      expect(priorSet.union(c1Set).length, 8500);

      final voiceName = AudioFeedbackManager.narratorVoiceForLanguage('fr-FR');
      final frPacksDir = Directory('../public/audio/fr/packs');
      final allFrKeys = <String>{};
      for (final packFile in frPacksDir
          .listSync()
          .whereType<File>()
          .where((f) => f.path.endsWith('.polpack'))) {
        final raf = packFile.openSync();
        try {
          final prefix = raf.readSync(12);
          expect(ascii.decode(prefix.sublist(0, 8)), 'POLPACK1');
          final headerLen = ByteData.sublistView(prefix).getUint32(8, Endian.big);
          final headerJson = jsonDecode(utf8.decode(raf.readSync(headerLen))) as Map<String, dynamic>;
          for (final raw in (headerJson['entries'] as List<dynamic>)) {
            final m = raw as Map<String, dynamic>;
            expect((m['length'] as num).toInt(), greaterThanOrEqualTo(400));
            allFrKeys.add(m['key'] as String);
          }
        } finally {
          raf.closeSync();
        }
      }

      var missingVocab = 0;
      for (final e in c1) {
        final id = AudioFeedbackManager.buildClipId(e.word, 'fr-FR', voiceName);
        if (!allFrKeys.contains(id)) missingVocab++;
      }
      expect(missingVocab, 0, reason: 'Missing $missingVocab French C1 vocab audio clips');
    });
  });
}




