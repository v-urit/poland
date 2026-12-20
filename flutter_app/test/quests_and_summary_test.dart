import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:poland/data/curriculum/curriculum_repository.dart';
import 'package:poland/data/curriculum/persian_pronunciation_engine.dart';
import 'package:poland/data/local/app_preferences.dart';
import 'package:poland/data/local/poland_database.dart';
import 'package:poland/data/local/poland_entities.dart';
import 'package:poland/data/models/models.dart';
import 'package:poland/data/poland_repository.dart';
import 'package:poland/system/acoustic_sound_engine.dart';
import 'package:poland/system/audio_feedback_manager.dart';
import 'package:poland/ui/components/quest_progress_overlay.dart';
import 'package:poland/ui/components/quest_reward_box.dart';
import 'package:poland/ui/screens/lesson_screen.dart';
import 'package:poland/ui/screens/quests_shop_screen.dart';
import 'package:poland/ui/theme/poland_theme.dart';
import 'package:poland/viewmodel/poland_controller.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() {
    PolandDatabase.forceMemoryStore = true;
    AudioFeedbackManager.disableNativeAudioForTest = true;
    SharedPreferences.setMockInitialValues({});
    final coursesRaw = File('assets/curriculum/courses.json').readAsStringSync();
    CurriculumRepository.loadFromJsonString(coursesRaw);
    final lexRaw = File('assets/pronunciation/lexicons.json').readAsStringSync();
    PersianPronunciationEngine.loadFromJsonString(lexRaw);
  });

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
  });

  test('Progressive quests start easy on Day 1 and gradually scale harder on later days', () {
    final starter = ProgressiveQuestGenerator.generateDailyQuests(
      todayEpochDay: 20500,
      activeDaysCount: 1,
      streakDays: 1,
      totalXp: 0,
    );
    final growing = ProgressiveQuestGenerator.generateDailyQuests(
      todayEpochDay: 20504,
      activeDaysCount: 5,
      streakDays: 5,
      totalXp: 220,
    );
    final master = ProgressiveQuestGenerator.generateDailyQuests(
      todayEpochDay: 20514,
      activeDaysCount: 15,
      streakDays: 14,
      totalXp: 850,
    );

    expect(starter.length, 3);
    expect(growing.length, 3);
    expect(master.length, 3);

    for (final day in [starter, growing, master]) {
      expect(day[1].targetCount, greaterThanOrEqualTo(2));
      expect(day[2].targetCount, greaterThan(day[1].targetCount));
      for (final q in day) {
        final tier = QuestBoxTier.fromQuest(q);
        expect(q.rewardGems, inInclusiveRange(tier.minimumGems, tier.maximumGems));
      }
    }
    expect(growing.first.targetCount, greaterThan(starter.first.targetCount));
    expect(master.first.targetCount, greaterThan(growing.first.targetCount));
    final next = ProgressiveQuestGenerator.generateDailyQuests(
      todayEpochDay: 20501, activeDaysCount: 1, streakDays: 1, totalXp: 0);
    expect(next.last.titleFa, isNot(starter.last.titleFa));
    final veteran = ProgressiveQuestGenerator.generateDailyQuests(
      todayEpochDay: 20514, activeDaysCount: 60, streakDays: 60, totalXp: 850);
    expect(veteran.last.targetCount, greaterThan(master.last.targetCount));
    expect(starter[0].rewardGems < starter[1].rewardGems, isTrue);
    expect(starter[1].rewardGems < starter[2].rewardGems, isTrue);
  });

  test('Post-lesson QuestProgressOverlay triggers ONLY when at least one quest completes in that lesson', () {
    final monthInfo = PersianMonthInfo.fromDateTime(DateTime(2026, 12, 16));
    final growingQuests = ProgressiveQuestGenerator.generateDailyQuests(
      todayEpochDay: 20504,
      activeDaysCount: 5,
      streakDays: 5,
      totalXp: 200,
    );

    // Case 1: Partial progress (25/45 XP, one lesson) -> ZERO quests completed -> NO overlay!
    final partial = ProgressiveQuestGenerator.evaluateLessonProgress(
      currentQuests: growingQuests,
      xpDelta: 25,
      lessonsDelta: 1,
      correctDelta: 5,
      accuracyPercent: 83,
      monthlyPointsBefore: 4,
      monthInfo: monthInfo,
    );
    expect(partial.overlayEvent, isNull);
    expect(partial.pointsEarnedThisLesson, 0);
    expect(partial.updatedQuests[0].currentCount, 25);
    expect(partial.updatedQuests[1].currentCount, 1);

    // Case 2: Second lesson completes XP (45/45) AND Lessons (3/3) -> overlay triggers with +2 points!
    final completed = ProgressiveQuestGenerator.evaluateLessonProgress(
      currentQuests: partial.updatedQuests,
      xpDelta: 30,
      lessonsDelta: 2,
      correctDelta: 5,
      accuracyPercent: 88,
      monthlyPointsBefore: 4,
      monthInfo: monthInfo,
    );
    expect(completed.overlayEvent, isNotNull);
    expect(completed.overlayEvent!.hasNewlyCompletedQuest, isTrue);
    expect(completed.overlayEvent!.newlyCompletedQuestIds.length, 2);
    expect(completed.pointsEarnedThisLesson, 2);
    expect(completed.overlayEvent!.monthlyPointsBefore, 4);
    expect(completed.overlayEvent!.monthlyPointsAfter, 6);

    // Case 3: Third lesson falls below accuracy target -> NO new quest completed -> overlay stays NULL!
    final noNew = ProgressiveQuestGenerator.evaluateLessonProgress(
      currentQuests: completed.updatedQuests,
      xpDelta: 20,
      lessonsDelta: 1,
      correctDelta: 1,
      accuracyPercent: 75,
      monthlyPointsBefore: 6,
      monthInfo: monthInfo,
    );
    expect(noNew.overlayEvent, isNull);
    expect(noNew.pointsEarnedThisLesson, 0);
  });

  test('LessonPerformanceFormatter computes accuracy %, Persian rating labels, and MM:SS time', () {
    expect(
      LessonPerformanceFormatter.computeAccuracyPercent(correctCount: 8, wrongCount: 3),
      73,
    );
    expect(LessonPerformanceFormatter.accuracyLabelFa(100), 'فوق‌العاده');
    expect(LessonPerformanceFormatter.accuracyLabelFa(85), 'عالی');
    expect(LessonPerformanceFormatter.accuracyLabelFa(73), 'خوب');
    expect(LessonPerformanceFormatter.formatDurationMmSs(175), '2:55');
    expect(LessonPerformanceFormatter.speedLabelFa(75), 'سریع');
    expect(LessonPerformanceFormatter.speedLabelFa(175), 'خوش‌ریتم');
  });

  test('Daily quality is credited once per interval, within the tier budget', () {
    for (final tier in [QuestBoxTier.sapphire, QuestBoxTier.amethyst, QuestBoxTier.radiantGold]) {
      expect(tier.qualityCredit(0, 7, 7, 84), 0);
      expect(tier.qualityCredit(0, 7, 7, 85), tier.qualityBudget ~/ 2);
      expect(tier.qualityCredit(0, 7, 7, 95), tier.qualityBudget);
      for (var split = 0; split <= 7; split++) {
        final first = tier.qualityCredit(0, split, 7, 95);
        expect(first + tier.qualityCredit(split, 7, 7, 100), tier.qualityBudget);
        expect(first + tier.qualityCredit(split, 7, 7, 85), lessThanOrEqualTo(tier.qualityBudget));
      }
    }
  });

  test('Daily gems persist across lessons and freeze on completion', () {
    final day = ProgressiveQuestGenerator.generateDailyQuests(
        todayEpochDay: 20500, activeDaysCount: 1, streakDays: 1, totalXp: 0);
    final first = day.first;
    final month = PersianMonthInfo.fromDateTime(DateTime(2026, 12, 16));
    DailyQuestEntity apply(DailyQuestEntity q, int xp) {
      final result = ProgressiveQuestGenerator.evaluateLessonProgress(
        currentQuests: [q], xpDelta: xp, lessonsDelta: 1, correctDelta: 8,
        accuracyPercent: 100, monthlyPointsBefore: 0, monthInfo: month);
      return DailyQuestEntity.fromMap(result.updatedQuests.single.toMap());
    }
    final partial = apply(first, first.targetCount ~/ 2);
    expect(partial.rewardGems, greaterThan(first.rewardGems));
    final full = apply(partial, first.targetCount);
    expect(full.rewardGems, first.rewardGems + QuestBoxTier.sapphire.qualityBudget);
    expect(apply(full, 30).rewardGems, full.rewardGems);
    expect(apply(full.copyWith(claimed: true), 30).rewardGems, full.rewardGems);
  });

  test('Bundled interface effects are distinct and have click-free PCM boundaries', () async {
    const practiceMs = {
      'correct': 945, 'wrong': 645, 'wrong1': 540, 'wrong2': 940,
      'pair': 130, 'correct1': 135,
    };
    final keys = [
      ...practiceMs.keys, 'complete', 'mastery', 'stat1', 'stat', 'stat2',
      'chest', 'streak', 'tap', 'warning', 'correct2',
    ];
    final clips = await Future.wait(keys.map(AcousticSoundEngine.loadEffect));
    for (final bytes in clips) {
      expect(bytes.length, greaterThan(44));
      // RIFF....WAVE
      expect(bytes[0], 0x52);
      expect(bytes[1], 0x49);
      expect(bytes[2], 0x46);
      expect(bytes[3], 0x46);
      expect(bytes[8], 0x57);
      expect(bytes[9], 0x41);
      expect(bytes[10], 0x56);
      expect(bytes[11], 0x45);
    }

    for (var index = 0; index < clips.length; index++) {
      final clip = clips[index];
      final key = keys[index];
      final expectedMs = practiceMs[key];
      final rate = expectedMs == null ? 24000 : 48000;
      final header = ByteData.sublistView(clip, 0, 44);
      expect(header.getUint16(20, Endian.little), 1);
      expect(header.getUint16(22, Endian.little), 1);
      expect(header.getUint32(24, Endian.little), rate);
      expect(header.getUint32(28, Endian.little), rate * 2);
      expect(header.getUint16(34, Endian.little), 16);
      expect(header.getUint32(40, Endian.little), clip.length - 44);
      final pcm = ByteData.sublistView(clip, 44);
      expect(pcm.getInt16(0, Endian.little), 0);
      expect(pcm.getInt16(pcm.lengthInBytes - 2, Endian.little), 0);
      var peak = 0;
      for (var i = 0; i < pcm.lengthInBytes; i += 2) {
        final sample = pcm.getInt16(i, Endian.little).abs();
        if (sample > peak) peak = sample;
      }
      expect(peak, inInclusiveRange(1000, 18000));
      final ms = AcousticSoundEngine.effectDurationMs(clip);
      if (expectedMs != null) {
        expect(ms, expectedMs, reason: key);
      } else {
        expect(pcm.lengthInBytes, lessThanOrEqualTo(32000));
        expect(ms, pcm.lengthInBytes ~/ 48);
      }
      if (key == 'tap') expect(ms, lessThan(100));
      if (key == 'complete') expect(ms, 523);
      if (key == 'mastery') expect(ms, 640);
    }
    for (var i = 0; i < clips.length; i++) {
      for (var j = 0; j < i; j++) {
        expect(clips[i], isNot(equals(clips[j])), reason: 'Duplicate cues $i and $j');
      }
    }
  });

  test('Claiming tiered quest boxes and 30-point monthly grand box awards exact gems', () async {
    final repo = PolandRepository();
    await repo.ensureSeeded();
    final before = await repo.loadSnapshot();
    final startGems = before.profile.gems;

    // Complete a lesson that finishes the starter XP quest
    final outcome = await repo.completeLesson(
      courseId: 'en',
      lessonId: 'en_u1_l1',
      baseXp: 25,
      correctCount: 6,
      wrongCount: 1,
      elapsedSeconds: 112,
    );
    expect(outcome.gemsEarned, 0);
    expect(outcome.accuracyPercent, 86);
    expect(outcome.elapsedSeconds, 112);
    expect(outcome.questUpdate, isNotNull);
    expect(outcome.questUpdate!.hasNewlyCompletedQuest, isTrue);

    final midSnap = await repo.loadSnapshot();
    expect(midSnap.profile.gems, startGems, reason: 'Gems are only awarded when opening a quest box');

    final first = midSnap.dailyQuests.firstWhere((q) => q.id.startsWith('quest_xp_'));
    for (final q in midSnap.dailyQuests.where((q) => q.id != first.id)) {
      expect((await repo.claimQuestRewardWithDetails(q.id)).claimed, isFalse);
    }
    final attempts = await Future.wait([
      repo.claimQuestRewardWithDetails(first.id),
      repo.claimQuestRewardWithDetails(first.id),
    ]);
    expect(attempts.where((r) => r.claimed).length, 1);
    final afterDaily = await repo.loadSnapshot();
    expect(afterDaily.profile.gems, startGems + first.rewardGems);

    // Reach 30 monthly points and claim Monthly Grand Box (150 gems)
    final monthInfo = PersianMonthInfo.fromDateTime(DateTime.now());
    await AppPreferences.instance.addMonthlyQuestPoints(
      monthKey: monthInfo.monthKey,
      deltaPoints: 30,
    );
    final grandRes = await repo.claimMonthlyChallengeGrandBox();
    expect(grandRes.claimed, isTrue);
    expect(grandRes.rewardGems, 150);

    final afterGrand = await repo.loadSnapshot();
    expect(afterGrand.profile.gems, startGems + first.rewardGems + 150);
  });

  testWidgets('Render visual inspection sheet for Post-Lesson Stats, Quest Overlay, Gold Box Dialog, and Quests & Shop', (tester) async {
    SharedPreferences.setMockInitialValues({
      'auth_token': 'tok_quests_visual_test',
      'auth_provider': 'phone',
      'onboarding_done': true,
    });
    final ctrl = PolandController();
    await ctrl.init();

    // Prepare rich visual state for Quests & Shop
    final today = AppPreferences.currentEpochDay();
    await PolandDatabase.instance.upsertQuests([
      DailyQuestEntity(
        id: 'quest_xp_t1_$today',
        titleFa: 'کسب ۲۰ امتیاز XP امروز',
        subtitleFa: 'شروع آسان',
        targetCount: 20,
        currentCount: 20,
        rewardGems: 15,
        claimed: false,
        dateEpochDay: today,
      ),
      DailyQuestEntity(
        id: 'quest_lessons_t2_$today',
        titleFa: 'تکمیل ۲ درس یا تمرین',
        subtitleFa: 'دو مرحله امروز',
        targetCount: 2,
        currentCount: 1,
        rewardGems: 30,
        claimed: false,
        dateEpochDay: today,
      ),
      DailyQuestEntity(
        id: 'quest_correct_t3_$today',
        titleFa: 'پاسخ درست به ۱۲ تمرین',
        subtitleFa: 'جعبه طلایی اُرا',
        targetCount: 12,
        currentCount: 4,
        rewardGems: 50,
        claimed: false,
        dateEpochDay: today,
      ),
    ]);
    final monthInfo = PersianMonthInfo.fromDateTime(DateTime.now());
    await AppPreferences.instance.addMonthlyQuestPoints(
      monthKey: monthInfo.monthKey,
      deltaPoints: 7,
    );
    await ctrl.init();

    // Prepare post-lesson summary session
    final summaryCtrl = PolandController();
    await summaryCtrl.init();
    summaryCtrl.activeSession = ActiveLessonSession(
      titleFa: 'احوال‌پرسی و معرفی روزمره',
      subtitleFa: 'مرحله ۱ از ۴',
      courseId: 'en',
      ttsLanguageTag: 'en-US',
      lessonId: 'en_u1_l1',
      roundNumber: 1,
      exercises: const [],
      currentIndex: 6,
      correctCount: 8,
      wrongCount: 3,
      finishOutcome: const LessonFinishOutcome(
        xpEarned: 36,
        gemsEarned: 0,
        newCompletionCount: 1,
        justBecameGolden: false,
        streakDays: 3,
        accuracyPercent: 73,
        elapsedSeconds: 175,
      ),
    );

    final sampleOverlayEvent = LessonQuestUpdateEvent(
      pointsEarnedThisLesson: 2,
      newlyCompletedQuestIds: ['quest_xp_t1_$today', 'quest_lessons_t2_$today'],
      questDeltas: [
        QuestProgressDelta(
          questId: 'quest_xp_t1_$today',
          titleFa: 'کسب ۲۰ امتیاز XP امروز',
          previousCount: 0,
          newCount: 20,
          targetCount: 20,
          rewardGems: 15,
          claimed: true,
          justCompleted: true,
          boxTier: QuestBoxTier.sapphire,
        ),
        QuestProgressDelta(
          questId: 'quest_lessons_t2_$today',
          titleFa: 'تکمیل ۲ درس یا تمرین',
          previousCount: 1,
          newCount: 2,
          targetCount: 2,
          rewardGems: 30,
          claimed: false,
          justCompleted: true,
          boxTier: QuestBoxTier.amethyst,
        ),
        QuestProgressDelta(
          questId: 'quest_correct_t3_$today',
          titleFa: 'پاسخ درست به ۱۲ تمرین',
          previousCount: 2,
          newCount: 8,
          targetCount: 12,
          rewardGems: 50,
          claimed: false,
          justCompleted: false,
          boxTier: QuestBoxTier.radiantGold,
        ),
      ],
      monthlyTitleFa: monthInfo.challengeTitleFa,
      monthlyMonthNameFa: monthInfo.monthNameFa,
      monthlyPointsBefore: 5,
      monthlyPointsAfter: 7,
      monthlyTargetPoints: 30,
      monthlyDaysRemaining: monthInfo.daysRemaining,
    );

    tester.view.physicalSize = const Size(1640, 920);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    final boundaryKey = GlobalKey();
    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: PolandTheme.dark(),
        home: Directionality(
          textDirection: TextDirection.rtl,
          child: RepaintBoundary(
            key: boundaryKey,
            child: Container(
              color: const Color(0xFF050507),
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Expanded(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(24),
                      child: ChangeNotifierProvider<PolandController>.value(
                        value: summaryCtrl,
                        child: const LessonScreen(),
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(24),
                      child: QuestProgressOverlay(
                        event: sampleOverlayEvent,
                        onClaimQuest: (_) async => 30,
                        onContinue: () {},
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(24),
                      child: Container(
                        color: const Color(0xFF09090B),
                        child: const QuestRewardBoxOpeningDialog(
                          tier: QuestBoxTier.radiantGold,
                          rewardGems: 50,
                          questTitleFa: 'پاسخ درست به ۱۲ تمرین',
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(24),
                      child: ChangeNotifierProvider<PolandController>.value(
                        value: ctrl,
                        child: const Scaffold(body: QuestsShopScreen()),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );

    await tester.pump(const Duration(milliseconds: 1200));

    // Verify all 4 views rendered with expected Persian copy & zero bamboo/chest strings
    expect(find.text('امتیاز کل'), findsOneWidget);
    expect(find.text('73٪'), findsOneWidget);
    expect(find.text('2:55'), findsOneWidget);
    expect(find.text('2 امتیاز ماهانه گرفتی'), findsOneWidget);
    expect(find.textContaining('25 تا 35 الماس'), findsWidgets);
    expect(find.textContaining('15 الماس دریافت شد'), findsOneWidget);
    expect(find.textContaining('مأموریت‌های روزانه'), findsOneWidget);
    expect(find.textContaining('🎋'), findsNothing);
    expect(find.textContaining('صندوقچه'), findsNothing);

    // Save composite PNG for real visual inspection
    await tester.runAsync(() async {
      final boundary =
          boundaryKey.currentContext!.findRenderObject() as RenderRepaintBoundary;
      final img = await boundary.toImage(pixelRatio: 1.0);
      final byteData = await img.toByteData(format: ui.ImageByteFormat.png);
      final outDir = Directory('../.visual_checks');
      if (!outDir.existsSync()) outDir.createSync(recursive: true);
      File('${outDir.path}/quests_and_summary_sheet.png')
          .writeAsBytesSync(byteData!.buffer.asUint8List());
    });
  });

  test('PathChestPlanner enforces >=3-lesson pseudo-random spacing and majority-lowest mixed tiers', () {
    final lessons = List<String>.generate(120, (i) => 'en_a1_l${i + 1}');
    final planned = PathChestPlanner.planForLessonIds(
      courseId: 'en',
      levelCode: 'A1',
      orderedLessonIds: lessons,
    );

    expect(planned.isNotEmpty, isTrue);

    final sorted = planned.values.toList()
      ..sort((a, b) => a.globalLessonIndex.compareTo(b.globalLessonIndex));

    // First chest NEVER appears before 3 lessons completed (index >= 2)
    expect(sorted.first.globalLessonIndex, greaterThanOrEqualTo(PathChestPlanner.minLessonsBetweenChests - 1));

    // Every gap between consecutive chests is strictly >= 3 and <= 5, and NOT a rigid constant
    final gaps = <int>{};
    for (var i = 1; i < sorted.length; i++) {
      final gap = sorted[i].globalLessonIndex - sorted[i - 1].globalLessonIndex;
      expect(gap, greaterThanOrEqualTo(PathChestPlanner.minLessonsBetweenChests));
      expect(gap, lessThanOrEqualTo(PathChestPlanner.maxLessonsBetweenChests));
      gaps.add(gap);
    }
    expect(gaps.length, greaterThanOrEqualTo(2), reason: 'Spacing should vary pseudo-randomly');

    // Mostly lowest tier (bronze), but NOT exclusively bronze — mixes in higher tiers too!
    final bronzeCount = sorted.where((c) => c.tier == QuestBoxTier.bronze).length;
    final higherCount = sorted.where((c) => c.tier != QuestBoxTier.bronze).length;
    expect(bronzeCount, greaterThan(higherCount));
    expect(higherCount, greaterThanOrEqualTo(4));

    // Never 4 bronze chests in a row
    var bronzeRun = 0;
    for (final c in sorted) {
      bronzeRun = c.tier == QuestBoxTier.bronze ? bronzeRun + 1 : 0;
      expect(bronzeRun, lessThanOrEqualTo(3));
    }

    // Deterministic across repeated calls
    final plannedAgain = PathChestPlanner.planForLessonIds(
      courseId: 'en',
      levelCode: 'A1',
      orderedLessonIds: lessons,
    );
    expect(plannedAgain.keys.toList(), planned.keys.toList());
  });

  test('PolandRepository.claimPathRewardBox awards tier gems once and blocks double-claim', () async {
    final repo = PolandRepository();
    await repo.ensureSeeded();
    final before = await repo.loadSnapshot();
    const chest = PathRewardChestSpec(
      id: 'path_chest_en_a1_l3',
      afterLessonId: 'en_a1_l3',
      globalLessonIndex: 2,
      tier: QuestBoxTier.sapphire,
      rewardGems: 20,
    );

    final first = await repo.claimPathRewardBox(chest);
    expect(first.claimed, isTrue);
    expect(first.rewardGems, 20);

    final afterFirst = await repo.loadSnapshot();
    expect(afterFirst.profile.gems, before.profile.gems + 20);
    expect(afterFirst.settings.claimedPathRewardBoxIds.contains(chest.id), isTrue);

    final second = await repo.claimPathRewardBox(chest);
    expect(second.claimed, isFalse);
    expect(second.rewardGems, 0);

    final afterSecond = await repo.loadSnapshot();
    expect(afterSecond.profile.gems, before.profile.gems + 20);
  });

  testWidgets('Render crisp chest gallery (all tiers closed/open/locked) & full-screen opening celebration sheet',
      (tester) async {
    tester.view.physicalSize = const Size(1480, 820);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    final boundaryKey = GlobalKey();
    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: PolandTheme.dark(),
        home: Directionality(
          textDirection: TextDirection.rtl,
          child: RepaintBoundary(
            key: boundaryKey,
            child: Container(
              color: const Color(0xFF0E1318),
              padding: const EdgeInsets.all(18),
              child: Row(
                children: [
                  // Column 1: Clean Vector Chest Gallery (Closed, Open, Locked across tiers)
                  Expanded(
                    flex: 5,
                    child: Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: const Color(0xFF131A22),
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(color: const Color(0xFF27313D), width: 1.5),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        children: [
                          for (final tier in const [
                            QuestBoxTier.bronze,
                            QuestBoxTier.sapphire,
                            QuestBoxTier.amethyst,
                            QuestBoxTier.radiantGold,
                          ])
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceAround,
                              children: [
                                QuestBoxBadge(tier: tier, size: 74, isReadyToOpen: true),
                                QuestBoxBadge(tier: tier, size: 74, isOpened: true),
                                QuestBoxBadge(tier: tier, size: 74, isLocked: true),
                              ],
                            ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  // Column 2: Full-Screen Sapphire Chest Opening (peak burst)
                  Expanded(
                    flex: 4,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(24),
                      child: const QuestRewardBoxOpeningDialog(
                        tier: QuestBoxTier.sapphire,
                        rewardGems: 20,
                        questTitleFa: 'پاداش مسیر · جعبه آبی و طلایی',
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  // Column 3: Full-Screen Bronze Path Chest Opening (peak burst)
                  Expanded(
                    flex: 4,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(24),
                      child: const QuestRewardBoxOpeningDialog(
                        tier: QuestBoxTier.bronze,
                        rewardGems: 10,
                        questTitleFa: 'پاداش مسیر · جعبه برنزی',
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );

    await tester.pump();
    await tester.pump(const Duration(milliseconds: 1350));

    expect(find.byKey(const Key('chest_opening_hero_canvas')), findsNWidgets(2));
    expect(find.byKey(const Key('chest_reward_amount_pill')), findsNWidgets(2));

    await tester.runAsync(() async {
      final boundary =
          boundaryKey.currentContext!.findRenderObject() as RenderRepaintBoundary;
      final img = await boundary.toImage(pixelRatio: 1.25);
      final byteData = await img.toByteData(format: ui.ImageByteFormat.png);
      final outDir = Directory('../.visual_checks');
      if (!outDir.existsSync()) outDir.createSync(recursive: true);
      File('${outDir.path}/chests_and_opening_sheet.png')
          .writeAsBytesSync(byteData!.buffer.asUint8List());
    });
  });
}
