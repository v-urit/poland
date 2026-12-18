import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:poland/data/curriculum/curriculum_repository.dart';
import 'package:poland/data/curriculum/persian_pronunciation_engine.dart';
import 'package:poland/data/local/poland_database.dart';
import 'package:poland/data/models/models.dart';
import 'package:poland/data/poland_repository.dart';
import 'package:poland/ui/screens/lesson_screen.dart';
import 'package:poland/ui/screens/quests_shop_screen.dart';
import 'package:poland/ui/theme/poland_theme.dart';
import 'package:poland/viewmodel/poland_controller.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUpAll(() {
    PolandDatabase.forceMemoryStore = true;
    SharedPreferences.setMockInitialValues({});
    final coursesRaw = File('assets/curriculum/courses.json').readAsStringSync();
    CurriculumRepository.loadFromJsonString(coursesRaw);
    final lexRaw = File('assets/pronunciation/lexicons.json').readAsStringSync();
    PersianPronunciationEngine.loadFromJsonString(lexRaw);
  });

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
  });

  test('Completing normal, golden, and timed boss lessons awards zero gems', () async {
    final repo = PolandRepository();
    await repo.ensureSeeded();
    final initial = await repo.loadSnapshot();
    final startingGems = initial.profile.gems;

    // 1. Normal lesson completions (including reaching golden round 4)
    for (var round = 1; round <= 4; round++) {
      final outcome = await repo.completeLesson(
        courseId: 'en',
        lessonId: 'en_u1_l1',
        baseXp: 25,
        correctCount: 5,
      );
      expect(outcome.gemsEarned, 0, reason: 'Round $round must award 0 gems');
    }

    // 2. Timed boss completion
    final bossOutcome = await repo.completeLesson(
      courseId: 'en',
      unitIdForTimedBoss: 'en_u1',
      baseXp: 40,
      correctCount: 6,
      timedSecondsLeft: 25,
    );
    expect(bossOutcome.gemsEarned, 0, reason: 'Timed boss must award 0 gems');

    final after = await repo.loadSnapshot();
    expect(after.profile.gems, startingGems);
  });

  test('Heart refill costs exactly 150 gems in manifest and repository', () async {
    final heartOffer = CurriculumRepository.shopOffers.firstWhere((o) => o.id == 'heart_refill');
    expect(heartOffer.costGems, 150);
    expect(PolandRepository.heartRefillCostGems, 150);

    final repo = PolandRepository();
    await repo.ensureSeeded();

    // Spend hearts and ensure 149 gems is rejected
    final p = (await repo.loadSnapshot()).profile;
    await PolandDatabase.instance.upsertProfile(p.copyWith(hearts: 3, gems: 149));
    final failMsg = await repo.buyShopOffer(heartOffer);
    expect(failMsg, contains('الماس کافی نداری'));
    expect((await repo.loadSnapshot()).profile.hearts, 3);
    expect((await repo.loadSnapshot()).profile.gems, 149);

    // With 150 gems, heart refill succeeds and deducts 150 gems
    await PolandDatabase.instance.upsertProfile(p.copyWith(hearts: 3, gems: 150));
    final okMsg = await repo.buyShopOffer(heartOffer);
    expect(okMsg, contains('پر شد'));
    final after = (await repo.loadSnapshot()).profile;
    expect(after.hearts, after.maxHearts);
    expect(after.gems, 0);
  });

  testWidgets('QuestsShopScreen uses pure gems (no bamboo/chest) and LessonScreen hides gem reward', (tester) async {
    SharedPreferences.setMockInitialValues({
      'auth_token': 'tok_economy_test',
      'auth_provider': 'phone',
      'onboarding_done': true,
    });
    final ctrl = PolandController();
    await ctrl.init();

    tester.view.physicalSize = const Size(800, 2000);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(
      ChangeNotifierProvider<PolandController>.value(
        value: ctrl,
        child: MaterialApp(
          theme: PolandTheme.light(),
          home: const Scaffold(body: QuestsShopScreen()),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));

    // Must show 150 💎 for heart refill and ZERO bamboo emoji anywhere
    expect(find.text('150 💎'), findsOneWidget);
    expect(find.textContaining('🎋'), findsNothing);
    expect(find.textContaining('بامبو'), findsNothing);
    expect(find.textContaining('صندوقچه'), findsNothing);

    // Lesson completion card must show XP and Streak, and NO gem reward box
    ctrl.activeSession = ActiveLessonSession(
      titleFa: 'احوال‌پرسی پایه',
      subtitleFa: 'مرحله ۱ از ۴',
      courseId: 'en',
      ttsLanguageTag: 'en-US',
      lessonId: 'en_u1_l1',
      roundNumber: 1,
      exercises: const [],
      currentIndex: 5,
      correctCount: 5,
        finishOutcome: const LessonFinishOutcome(
          xpEarned: 35,
          gemsEarned: 0,
          newCompletionCount: 1,
          justBecameGolden: false,
          streakDays: 2,
          accuracyPercent: 92,
          elapsedSeconds: 115,
        ),
    );

    await tester.pumpWidget(
      ChangeNotifierProvider<PolandController>.value(
        value: ctrl,
        child: MaterialApp(
          theme: PolandTheme.light(),
          home: const LessonScreen(),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 1150));

    expect(find.text('امتیاز کل'), findsOneWidget);
    expect(find.text('92٪'), findsOneWidget);
    expect(find.text('1:55'), findsOneWidget);
    expect(find.text('الماس'), findsNothing);
  });
}
