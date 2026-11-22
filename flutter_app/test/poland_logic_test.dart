import 'dart:io';
import 'dart:typed_data';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:poland/data/curriculum/curriculum_progression.dart';
import 'package:poland/data/curriculum/curriculum_repository.dart';
import 'package:poland/data/curriculum/lesson_round_engine.dart';
import 'package:poland/data/curriculum/persian_pronunciation_engine.dart';
import 'package:poland/data/local/app_preferences.dart';
import 'package:poland/data/local/poland_database.dart';
import 'package:poland/data/models/coach_models.dart';
import 'package:poland/data/models/models.dart';
import 'package:poland/data/poland_repository.dart';
import 'package:poland/data/remote/byok_ai_client.dart';
import 'package:poland/data/remote/poland_api_service.dart';
import 'package:poland/system/audio_cache_io.dart';
import 'package:poland/system/audio_feedback_manager.dart';
import 'package:poland/system/avatar_picker.dart';
import 'package:poland/system/google_sign_in_manager.dart';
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

      final en = CurriculumRepository.getCourse('en');
      expect(en.sections.length, 6);
      expect(en.sections.map((s) => s.units.length).toList(), [10, 10, 10, 10, 10, 6]);
      expect(en.units.length, 56);
      expect(en.units.fold<int>(0, (sum, u) => sum + u.lessons.length), 336);

      for (final id in ['es', 'de', 'zh', 'ar', 'ru', 'fr', 'tr', 'hy']) {
        final c = CurriculumRepository.getCourse(id);
        expect(c.sections.length, 6, reason: '$id should have 6 CEFR sections');
        expect(c.sections.map((s) => s.units.length).toList(), [4, 2, 2, 1, 1, 2]);
        expect(c.units.length, 12);
        expect(c.units.fold<int>(0, (sum, u) => sum + u.lessons.length), 72);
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
        completionCounts: {lesson.id: 2},
      );
      expect(prompt, contains('Selected CEFR Level: B2'));
      expect(prompt, contains(lesson.titleFa));
      expect(prompt, contains('2/4 rounds'));
    });

    test('supports default Select All, multiple units, and mixed per-unit lessons', () {
      final en = CurriculumRepository.getCourse('en');
      final a2Section = en.sections[1]; // A2 (10 units, 6 lessons each)
      final u1 = a2Section.units[0];
      final u2 = a2Section.units[1];

      // 1. Empty unitId/lessonId defaults to Select All units & all lessons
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
        lessonIdRaw: allConv.lessonId,
      )!;
      expect(resolvedAll.allUnitsSelected, isTrue);
      expect(resolvedAll.allLessonsOfSelectedUnitsSelected, isTrue);
      expect(
        CoachCurriculumContextBuilder.summarizeBadge(course: en, conversation: allConv),
        'سطح A2 • همه یونیت‌ها و درس‌ها',
      );

      // 2. Mixed: 1 lesson from Unit 1 + ALL lessons from Unit 2
      final mixedSelectedUnits = {u1.id, u2.id};
      final mixedSelectedLessons = {u1.lessons.first.id, ...u2.lessons.map((l) => l.id)};
      final encoded = CoachCurriculumContextBuilder.encodeSelection(
        section: a2Section,
        selectedUnitIds: mixedSelectedUnits,
        selectedLessonIds: mixedSelectedLessons,
      );
      final mixedConv = allConv.copyWith(
        unitId: encoded.unitId,
        lessonId: encoded.lessonId,
      );
      final prompt = CoachCurriculumContextBuilder.buildContextPrompt(
        course: en,
        conversation: mixedConv,
        completionCounts: {u1.lessons.first.id: 3},
      );
      expect(prompt, contains('Unit ${u1.number}'));
      expect(prompt, contains('Unit ${u2.number}'));
      expect(prompt, contains('1/${u1.lessons.length} lessons'));
      expect(prompt, contains('All ${u2.lessons.length} lessons'));
      expect(
        CoachCurriculumContextBuilder.summarizeBadge(course: en, conversation: mixedConv),
        'سطح A2 • 2 یونیت • ${1 + u2.lessons.length} درس',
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

    test('normalizes server base URLs and computes 40-char SHA-256 mistake keys', () {
      expect(PolandApiClient.normalizeBaseUrl('api.poland.ir'), 'https://api.poland.ir/');
      expect(PolandApiClient.normalizeBaseUrl('https://api.poland.ir///'), 'https://api.poland.ir/');
      final key = PolandRepository.computeMistakeKey('en', 'Hello', 'سلام');
      expect(key.length, 40);
      expect(GoogleSignInManager.sha256Hex('abc').length, 64);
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
  });
}
