import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:poland/data/curriculum/cefr_vocab_bank_repository.dart';
import 'package:poland/data/curriculum/curriculum_repository.dart';
import 'package:poland/data/local/poland_entities.dart';
import 'package:poland/data/models/models.dart';
import 'package:poland/system/audio_feedback_manager.dart';
import 'package:poland/ui/components/language_review_hub.dart';
import 'package:poland/ui/screens/learn_path_screen.dart';
import 'package:poland/ui/screens/profile_screen.dart';
import 'package:poland/ui/theme/poland_theme.dart';
import 'package:poland/viewmodel/poland_controller.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    AudioFeedbackManager.disableNativeAudioForTest = true;
    SharedPreferences.setMockInitialValues({
      'poland_onboarding_done': true,
    });

    // Seed CurriculumRepository from disk shards (same assets loaded at runtime)
    final manifestRaw = File('assets/curriculum/manifest.json').readAsStringSync();
    final enRaw = File('assets/curriculum/courses/en.json').readAsStringSync();
    final enMap = jsonDecode(enRaw) as Map<String, dynamic>;
    final manifestJson = jsonDecode(manifestRaw) as Map<String, dynamic>;
    final summaries = ((manifestJson['courseSummaries'] as List<dynamic>))
        .map((e) => CourseSummary.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();

    CurriculumRepository.loadFromJsonString(
      jsonEncode({
        'courses': [enMap],
        'coachScenarios': manifestJson['coachScenarios'],
        'shopOffers': manifestJson['shopOffers'],
      }),
    );
    expect(summaries.length, 9);

    // Seed real English A1 1,000-word CEFR shard into cache
    final a1Raw = File('assets/vocab/en/a1.json').readAsStringSync();
    final a1Entries = CefrVocabBankRepository.parseShardJson(
      a1Raw,
      courseId: 'en',
      levelCode: 'a1',
    );
    CefrVocabBankRepository.seedCacheForTest('en', CourseLevel.basic, a1Entries);
  });

  testWidgets('LearnPathScreen renders virtualized unified path, Topic Quick-Jump sheet, and launches dynamic vocab lesson', (tester) async {
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    final ctrl = PolandController();
    ctrl.isReady = true;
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

    // Verify Topic Quick-Jump & Vocab Bank action bar rendered cleanly with zero exceptions
    expect(tester.takeException(), isNull);
    expect(find.text('فصل‌ها'), findsOneWidget);
    expect(find.text('واژه‌نامه A1'), findsOneWidget);

    // Tap Topic Quick-Jump button -> verify bottom sheet opens with Core Grammar + CEFR topics
    await tester.tap(find.text('فصل‌ها'));
    await tester.pump(const Duration(milliseconds: 350));
    expect(tester.takeException(), isNull);
    expect(find.descendant(of: find.byType(DraggableScrollableSheet), matching: find.textContaining('فصل ۱ ·')).first, findsOneWidget);
    expect(find.byType(TextField), findsOneWidget);

    // Close sheet and start a real Dynamic CEFR Vocab Lesson directly via controller
    Navigator.of(tester.element(find.descendant(of: find.byType(DraggableScrollableSheet), matching: find.textContaining('فصل ۱ ·')).first)).pop();
    await tester.pump(const Duration(milliseconds: 250));

    final unified = ctrl.unifiedPathFor('en', CourseLevel.basic)!;
    expect(unified.vocabUnits.length, greaterThanOrEqualTo(20));
    final firstDynamicLesson = unified.vocabUnits.first.lessons.first;
    ctrl.startLesson(firstDynamicLesson, level: CourseLevel.basic);
    await tester.pump();

    expect(ctrl.activeSession, isNotNull);
    expect(ctrl.activeSession!.exercises.length, inInclusiveRange(12, 16));
    expect(ctrl.activeSession!.dynamicVocabEntries.length, 4);
  });

  testWidgets('ProfileScreen renders offline audio and artwork card cleanly', (tester) async {
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    final ctrl = PolandController();
    ctrl.isReady = true;

    await tester.pumpWidget(
      ChangeNotifierProvider<PolandController>.value(
        value: ctrl,
        child: MaterialApp(
          theme: PolandTheme.light(),
          home: const Directionality(
            textDirection: TextDirection.rtl,
            child: Scaffold(body: ProfileScreen()),
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 150));

    // Scroll down to Smart Audio Cache section
    await tester.drag(find.byType(ListView), const Offset(0, -450));
    await tester.pump(const Duration(milliseconds: 200));

    expect(tester.takeException(), isNull);
    expect(find.text('صدا و تصویر آفلاین'), findsOneWidget);
    expect(find.text('پاک کردن همهٔ صداها و تصاویر'), findsOneWidget);
  });

  testWidgets('Review is removed from LearnPathScreen and accessible per language via ProfileScreen', (tester) async {
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    final ctrl = PolandController();
    ctrl.isReady = true;
    await ctrl.ensureUnifiedLevelPath(CourseLevel.basic, courseId: 'en');
    final today = ctrl.todayEpochDay;
    ctrl.reviewSchedules = [
      ReviewWordScheduleEntity(
        wordKey: 'en::hello',
        courseId: 'en',
        sourceLessonId: 'en_u1_l1',
        sourceLessonTitleFa: 'سلام و احوالپرسی',
        targetText: 'hello',
        meaningFa: 'سلام',
        pronunciationFa: 'هِلو',
        intervalDays: 1,
        learnedEpochDay: today - 1,
        dueDateEpochDay: today,
        lastReviewedEpochDay: today - 1,
        isGolden: false,
        reviewCount: 1,
      ),
    ];

    // 1. LearnPathScreen MUST NOT render LanguageReviewCardsStrip or review banners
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
    expect(find.byType(LanguageReviewCardsStrip), findsNothing);
    expect(find.textContaining('کارت‌های مرور هوشمند'), findsNothing);

    // 2. ProfileScreen shows the dedicated Review entry -> taps into ReviewLanguagesScreen -> taps English -> opens LanguageReviewHubScreen
    await tester.pumpWidget(
      ChangeNotifierProvider<PolandController>.value(
        value: ctrl,
        child: MaterialApp(
          theme: PolandTheme.light(),
          home: const Directionality(
            textDirection: TextDirection.rtl,
            child: Scaffold(body: ProfileScreen()),
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 200));

    final reviewCard = find.byKey(const ValueKey('profile_review_entry_card'));
    expect(reviewCard, findsOneWidget);
    expect(find.text('مرور زبان‌ها'), findsOneWidget);

    await tester.tap(reviewCard);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 450));

    // Per-language list screen is visible with English card
    expect(find.byType(ReviewLanguagesScreen), findsOneWidget);
    expect(find.text('انتخاب زبان برای مرور'), findsOneWidget);
    expect(find.text('انگلیسی'), findsOneWidget);

    // Tap English -> opens full LanguageReviewHubScreen with Overview & Words tabs
    await tester.tap(find.text('انگلیسی'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 450));

    expect(find.byType(LanguageReviewHubScreen), findsOneWidget);
    expect(find.text('مرور هوشمند انگلیسی'), findsOneWidget);
    expect(find.textContaining('صفحه کلی'), findsOneWidget);
    expect(find.text('واژگان (1)'), findsOneWidget);
  });
}
