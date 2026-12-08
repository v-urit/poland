import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:poland/data/curriculum/cefr_vocab_bank_repository.dart';
import 'package:poland/data/curriculum/curriculum_progression.dart';
import 'package:poland/data/curriculum/curriculum_repository.dart';
import 'package:poland/data/local/app_preferences.dart';
import 'package:poland/data/local/poland_database.dart';
import 'package:poland/data/local/poland_entities.dart';
import 'package:poland/data/models/models.dart';
import 'package:poland/system/audio_feedback_manager.dart';
import 'package:poland/ui/screens/learn_path_screen.dart';
import 'package:poland/ui/theme/poland_theme.dart';
import 'package:poland/viewmodel/poland_controller.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    AudioFeedbackManager.disableNativeAudioForTest = true;
    PolandDatabase.forceMemoryStore = true;

    final manifestRaw = File('assets/curriculum/manifest.json').readAsStringSync();
    final enRaw = File('assets/curriculum/courses/en.json').readAsStringSync();
    final enMap = jsonDecode(enRaw) as Map<String, dynamic>;
    final manifestJson = jsonDecode(manifestRaw) as Map<String, dynamic>;

    CurriculumRepository.loadFromJsonString(
      jsonEncode({
        'courses': [enMap],
        'coachScenarios': manifestJson['coachScenarios'],
        'shopOffers': manifestJson['shopOffers'],
      }),
    );

    final a1Raw = File('assets/vocab/en/a1.json').readAsStringSync();
    final a1Entries = CefrVocabBankRepository.parseShardJson(
      a1Raw,
      courseId: 'en',
      levelCode: 'a1',
    );
    CefrVocabBankRepository.seedCacheForTest('en', CourseLevel.basic, a1Entries);
  });

  setUp(() async {
    SharedPreferences.setMockInitialValues({'onboarding_done': true});
    await AppPreferences.instance.clearPathAnchors();
    await PolandDatabase.instance.wipeAllUserData();
  });

  group('Unit Jump Anchor & Preceding Stage-1 Auto-Completion Logic', () {
    test('precedingLessonIdsToMarkStageOne marks all untouched lessons in units 0..U-1 and preserves existing/golden lessons', () async {
      final ctrl = PolandController();
      await ctrl.init();
      final unified = await ctrl.ensureUnifiedLevelPath(CourseLevel.basic, courseId: 'en');
      expect(unified.allUnits.length, greaterThanOrEqualTo(28));

      final unit1 = unified.allUnits[0];
      final unit2 = unified.allUnits[1];
      final unit28 = unified.allUnits[27];

      // Pre-seed: Unit 1 Lesson 1 is ALREADY Golden (4/4), Unit 2 Lesson 1 is Stage 2 (2/4)
      final existing = <String, int>{
        unit1.lessons.first.id: 4,
        unit2.lessons.first.id: 2,
      };

      final toMark = CurriculumProgression.precedingLessonIdsToMarkStageOne(
        allUnits: unified.allUnits,
        completedLessonId: unit28.lessons.first.id,
        existingCompletions: existing,
      );

      // Already-completed/golden lessons are NEVER returned to be overwritten
      expect(toMark, isNot(contains(unit1.lessons.first.id)));
      expect(toMark, isNot(contains(unit2.lessons.first.id)));

      // Untouched lessons in Units 1..27 ARE returned
      expect(toMark, contains(unit1.lessons[1].id));
      expect(toMark, contains(unified.allUnits[26].lessons.last.id));

      // Lessons inside Unit 28 itself or later units are NOT returned
      for (final l in unit28.lessons) {
        expect(toMark, isNot(contains(l.id)));
      }
      if (unified.allUnits.length > 28) {
        for (final l in unified.allUnits[28].lessons) {
          expect(toMark, isNot(contains(l.id)));
        }
      }
    });

    test('anchored unit unlocks immediately without unlocking unrelated future units', () async {
      final ctrl = PolandController();
      await ctrl.init();
      final unified = await ctrl.ensureUnifiedLevelPath(CourseLevel.basic, courseId: 'en');
      final unit28 = unified.allUnits[27];

      // Before anchoring: Unit 28 is locked
      expect(
        CurriculumProgression.isUnitUnlockedInList(unified.allUnits, 27, const {}),
        isFalse,
      );
      expect(
        CurriculumProgression.isLessonUnlockedInList(unified.allUnits, 27, 0, const {}),
        isFalse,
      );

      // After anchoring to Unit 28: Unit 28 Lesson 1 is unlocked, Lesson 2 stays locked until Lesson 1 is done
      expect(
        CurriculumProgression.isUnitUnlockedInList(
          unified.allUnits,
          27,
          const {},
          anchoredUnitId: unit28.id,
        ),
        isTrue,
      );
      expect(
        CurriculumProgression.isLessonUnlockedInList(
          unified.allUnits,
          27,
          0,
          const {},
          anchoredUnitId: unit28.id,
        ),
        isTrue,
      );
      expect(
        CurriculumProgression.isLessonUnlockedInList(
          unified.allUnits,
          27,
          1,
          const {},
          anchoredUnitId: unit28.id,
        ),
        isFalse,
      );
      // Unrelated Unit 29 stays locked
      if (unified.allUnits.length > 28) {
        expect(
          CurriculumProgression.isUnitUnlockedInList(
            unified.allUnits,
            28,
            const {},
            anchoredUnitId: unit28.id,
          ),
          isFalse,
        );
      }
    });

    test('completing Unit 28 Lesson 1 auto-marks Units 1..27 as Stage 1 (non-golden), preserves Golden, and keeps anchor on Unit 28', () async {
      final ctrl = PolandController();
      await ctrl.init();
      final unified = await ctrl.ensureUnifiedLevelPath(CourseLevel.basic, courseId: 'en');
      final unit1 = unified.allUnits[0];
      final unit28 = unified.allUnits[27];

      // Pre-mark Unit 1 Lesson 1 as Golden (4/4)
      await PolandDatabase.instance.upsertLessonProgress(
        LessonProgressEntity(
          lessonId: unit1.lessons.first.id,
          courseId: 'en',
          completions: 4,
          isGolden: true,
          lastCompletedMillis: 123456,
        ),
      );
      await ctrl.init();

      // Jump anchor to Unit 28 and complete its Lesson 1
      await ctrl.setPathAnchor(
        courseId: 'en',
        level: CourseLevel.basic,
        unitId: unit28.id,
      );
      ctrl.startLesson(unit28.lessons.first, level: CourseLevel.basic);
      expect(ctrl.activeSession, isNotNull);

      final totalEx = ctrl.activeSession!.exercises.length;
      for (var i = 0; i < totalEx; i++) {
        await ctrl.advanceExercise(countAsCorrect: true);
      }
      expect(ctrl.activeSession!.finishOutcome, isNotNull);
      ctrl.exitSession();

      // Verify anchor stayed on Unit 28 (NOT Unit 1!)
      expect(ctrl.focusedUnitIdFor('en', CourseLevel.basic), equals(unit28.id));

      // Verify Unit 1 Lesson 1 stayed Golden (4/4)
      final u1l1 = ctrl.lessonProgress[unit1.lessons.first.id]!;
      expect(u1l1.completions, equals(4));
      expect(u1l1.isGolden, isTrue);

      // Verify all other lessons in Units 1..27 are now Stage 1 (completions == 1, isGolden == false)
      for (var ui = 0; ui < 27; ui++) {
        for (final l in unified.allUnits[ui].lessons) {
          if (l.id == unit1.lessons.first.id) continue;
          final prog = ctrl.lessonProgress[l.id];
          expect(prog, isNotNull, reason: 'Expected ${l.id} in unit ${ui + 1} to be marked Stage 1');
          expect(prog!.completions, equals(1));
          expect(prog.isGolden, isFalse);
        }
      }

      // Verify Unit 28 Lesson 1 is Stage 1 and Lesson 2 is untouched & unlocked next
      expect(ctrl.lessonProgress[unit28.lessons[0].id]?.completions, equals(1));
      expect(ctrl.lessonProgress[unit28.lessons[0].id]?.isGolden, isFalse);
      expect(ctrl.lessonProgress[unit28.lessons[1].id], isNull);
      expect(
        CurriculumProgression.isLessonUnlockedInList(
          unified.allUnits,
          27,
          1,
          ctrl.completionCounts,
          anchoredUnitId: unit28.id,
        ),
        isTrue,
      );

      // Verify anchor persists cleanly across a fresh controller init (reload)
      final reloaded = PolandController();
      await reloaded.init();
      expect(reloaded.focusedUnitIdFor('en', CourseLevel.basic), equals(unit28.id));
      expect(reloaded.focusedLevelFor('en'), equals(CourseLevel.basic));
    });
  });

  group('LearnPathScreen Sticky Quick-Jump Bar & Direct Unit Jump Widget Tests', () {
    testWidgets('Sticky Topic Quick-Jump bar stays pinned while scrolling and jumps to Unit 28 by number', (tester) async {
      tester.view.physicalSize = const Size(412, 915);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      final ctrl = PolandController();
      await ctrl.init();
      await ctrl.ensureUnifiedLevelPath(CourseLevel.basic, courseId: 'en');

      await tester.pumpWidget(
        ChangeNotifierProvider<PolandController>.value(
          value: ctrl,
          child: MaterialApp(
            theme: PolandTheme.light(),
            home: const Directionality(
              textDirection: TextDirection.rtl,
              child: Scaffold(body: LearnPathScreen()),
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 200));

      final barFinder = find.byKey(const ValueKey('sticky_topic_jump_bar'));
      expect(barFinder, findsOneWidget);
      final initialTop = tester.getTopLeft(barFinder).dy;

      // Scroll far down the CustomScrollView -> sticky bar MUST stay at the exact same Y coordinate!
      await tester.drag(find.byType(CustomScrollView), const Offset(0, -1400));
      await tester.pump(const Duration(milliseconds: 200));

      expect(barFinder, findsOneWidget);
      expect(find.text('پرش موضوعی'), findsOneWidget);
      expect(tester.getTopLeft(barFinder).dy, equals(initialTop));

      expect(ctrl.focusedUnitIdFor('en', CourseLevel.basic), isNull);

      // Tap sticky Topic Quick-Jump button -> search "28" -> tap Unit 28 inside the sheet
      await tester.tap(find.text('پرش موضوعی'));
      await tester.pump(const Duration(milliseconds: 350));

      await tester.enterText(find.byType(TextField), '28');
      await tester.pump(const Duration(milliseconds: 200));

      final sheetFinder = find.byType(DraggableScrollableSheet);
      final unit28Row = find
          .descendant(of: sheetFinder, matching: find.textContaining('یونیت ۲۸'))
          .first;
      expect(unit28Row, findsOneWidget);
      await tester.tap(unit28Row);
      await tester.pump(const Duration(milliseconds: 600));

      final unified = ctrl.unifiedPathFor('en', CourseLevel.basic)!;
      final expectedUnit28 = unified.allUnits.firstWhere((u) => u.number == 28);
      expect(ctrl.focusedUnitIdFor('en', CourseLevel.basic), equals(expectedUnit28.id));
    });

    testWidgets('Completing a lesson for the first time auto-scrolls to the newly unlocked next lesson, while replaying does not', (tester) async {
      tester.view.physicalSize = const Size(412, 915);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      final ctrl = PolandController();
      await ctrl.init();
      final unified = await ctrl.ensureUnifiedLevelPath(CourseLevel.basic, courseId: 'en');
      final unit1 = unified.allUnits[0];
      final unit2 = unified.allUnits[1];

      // Pure helper checks: Lesson 1 -> Lesson 2, Last Lesson of Unit 1 -> Unit 2 Lesson 1
      final nextInSameUnit = CurriculumProgression.nextUnlockedLessonAfterFirstCompletion(
        allUnits: unified.allUnits,
        completedLessonId: unit1.lessons[0].id,
      );
      expect(nextInSameUnit?.unitId, equals(unit1.id));
      expect(nextInSameUnit?.lessonId, equals(unit1.lessons[1].id));

      final nextAcrossUnits = CurriculumProgression.nextUnlockedLessonAfterFirstCompletion(
        allUnits: unified.allUnits,
        completedLessonId: unit1.lessons.last.id,
      );
      expect(nextAcrossUnits?.unitId, equals(unit2.id));
      expect(nextAcrossUnits?.lessonId, equals(unit2.lessons.first.id));

      // Active cue highlights newly unlocked Lesson 2 (0 completions) instead of Lesson 1 (1 completion)
      expect(
        CurriculumProgression.nextActiveLessonIndexInUnit(
          unit1,
          {unit1.lessons[0].id: 1},
        ),
        equals(1),
      );

      await tester.pumpWidget(
        ChangeNotifierProvider<PolandController>.value(
          value: ctrl,
          child: MaterialApp(
            theme: PolandTheme.light(),
            home: Directionality(
              textDirection: TextDirection.rtl,
              child: Scaffold(
                body: Consumer<PolandController>(
                  builder: (_, c, __) => Stack(
                    children: [
                      Offstage(
                        offstage: c.activeSession != null,
                        child: const LearnPathScreen(),
                      ),
                      if (c.activeSession != null)
                        const SizedBox.expand(child: ColoredBox(color: Colors.white)),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 200));

      final scrollView = tester.widget<CustomScrollView>(find.byType(CustomScrollView));
      final scrollCtrl = scrollView.controller!;
      final offsetBefore = scrollCtrl.offset;

      // 1. Complete Unit 1 Lesson 1 for the FIRST time
      ctrl.startLesson(unit1.lessons[0], level: CourseLevel.basic);
      await tester.pump();
      final totalEx = ctrl.activeSession!.exercises.length;
      for (var i = 0; i < totalEx; i++) {
        await ctrl.advanceExercise(countAsCorrect: true);
      }
      expect(ctrl.pendingPathScrollTarget, isNotNull);
      expect(ctrl.pendingPathScrollTarget!.lessonId, equals(unit1.lessons[1].id));

      // Exit victory screen -> LearnPathScreen becomes visible and smoothly scrolls down to Lesson 2!
      ctrl.exitSession();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pump(const Duration(milliseconds: 600));

      expect(ctrl.pendingPathScrollTarget, isNull);
      expect(scrollCtrl.offset, greaterThan(offsetBefore));

      // 2. Replaying Unit 1 Lesson 1 a SECOND time must NOT set pendingPathScrollTarget
      ctrl.startLesson(unit1.lessons[0], level: CourseLevel.basic);
      await tester.pump();
      final replayEx = ctrl.activeSession!.exercises.length;
      for (var i = 0; i < replayEx; i++) {
        await ctrl.advanceExercise(countAsCorrect: true);
      }
      expect(ctrl.pendingPathScrollTarget, isNull);
      ctrl.exitSession();
      await tester.pump(const Duration(milliseconds: 200));
    });
  });
}
