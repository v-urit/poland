import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:poland/data/curriculum/cefr_vocab_bank_repository.dart';
import 'package:poland/data/curriculum/curriculum_repository.dart';
import 'package:poland/data/curriculum/dynamic_vocab_path_builder.dart';
import 'package:poland/data/curriculum/persian_pronunciation_engine.dart';
import 'package:poland/data/local/app_preferences.dart';
import 'package:poland/data/local/poland_database.dart';
import 'package:poland/data/local/poland_entities.dart';
import 'package:poland/data/models/coach_models.dart';
import 'package:poland/data/models/models.dart';
import 'package:poland/data/remote/poland_api_service.dart';
import 'package:poland/main.dart' show PolandApp;
import 'package:poland/ui/components/coach_formatted_text.dart';
import 'package:poland/ui/components/expandable_liquid_tab_bar.dart';
import 'package:poland/ui/screens/coach_screen.dart';
import 'package:poland/ui/theme/poland_theme.dart';
import 'package:poland/viewmodel/coach_controller.dart';
import 'package:poland/viewmodel/poland_controller.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> _capturePng(WidgetTester tester, GlobalKey key, String path) async {
  await tester.runAsync(() async {
    final boundary = key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final img = await boundary.toImage(pixelRatio: 2.0);
    final bytes = await img.toByteData(format: ui.ImageByteFormat.png);
    final file = File(path);
    await file.parent.create(recursive: true);
    await file.writeAsBytes(bytes!.buffer.asUint8List());
  });
}

void main() {
  test('Plus stops at 50 and Pro has no daily or Thinking limit', () {
    final plus = CoachQuotaStatus.fromJson({
      'tier': 'plus', 'dailyLimit': 50, 'usedToday': 49, 'thinkingDailyLimit': 0,
    });
    expect(plus.remainingToday, 1);
    expect(plus.isThinkingLimitReached, isTrue);
    expect(plus.copyWith(usedToday: 50).isDailyLimitReached, isTrue);
    final pro = CoachQuotaStatus.fromJson({
      'tier': 'pro', 'dailyLimit': -1, 'thinkingDailyLimit': -1,
      'usedToday': 500, 'thinkingAllowed': true,
    });
    expect(pro.isDailyLimitReached, isFalse);
    expect(pro.isThinkingLimitReached, isFalse);
  });

  setUpAll(() {
    PolandDatabase.forceMemoryStore = true;
    SharedPreferences.setMockInitialValues({});
    final coursesJson = File('assets/curriculum/courses.json').readAsStringSync();
    CurriculumRepository.loadFromJsonString(coursesJson);
    final lexJson = File('assets/pronunciation/lexicons.json').readAsStringSync();
    PersianPronunciationEngine.loadFromJsonString(lexJson);
  });

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
  });

  test('CoachLearnerSummaryBuilder outputs strictly 3 lines with level, progress, and course mistakes', () {
    final course = CurriculumRepository.getCourse('en');
    final firstLessonId = course.sections.first.units.first.lessons.first.id;
    final summary = CoachLearnerSummaryBuilder.build3LineSummary(
      course: course,
      completionCounts: {firstLessonId: 2},
      mistakes: const [
        MistakeEntity(
          mistakeKey: 'm1',
          courseId: 'en',
          promptFa: 'گذشته go',
          targetText: 'I went yesterday',
          userWrongAnswer: 'I go yesterday',
          correctAnswer: 'I went yesterday',
          grammarTipFa: 'گذشته go می‌شود went',
          createdAtMillis: 2000,
        ),
        MistakeEntity(
          mistakeKey: 'm2',
          courseId: 'de',
          promptFa: 'آرتیکل زن',
          targetText: 'die Frau',
          userWrongAnswer: 'der Frau',
          correctAnswer: 'die Frau',
          grammarTipFa: 'مونث die است',
          createdAtMillis: 3000,
        ),
      ],
    );

    final lines = summary.split('\n').where((l) => l.trim().isNotEmpty).toList();
    expect(lines.length, 3);
    expect(lines[0], contains('A1'));
    expect(lines[1], contains('1/'));
    expect(lines[2], contains('I went yesterday'));
    expect(lines[2], isNot(contains('die Frau')));
  });

  test('A delayed coach reply cannot update another account or start its cooldown', () async {
    final started = Completer<void>();
    final response = Completer<http.Response>();
    var messages = 0;
    final client = MockClient((req) async {
      if (req.url.path.endsWith('/managed-chat')) {
        messages++;
        if (!started.isCompleted) started.complete();
        return response.future;
      }
      return http.Response('{}', 200);
    });
    final coach = CoachController(
      api: PolandApiClient(client: client),
      overrideCoachBaseUrl: 'https://coach-test.local',
    );
    addTearDown(coach.dispose);
    await coach.syncAccount(accountKey: 'before', appSettings: const AppSettingsSnapshot());
    final course = CurriculumRepository.getCourse('en');
    Future<void> send() => coach.sendMessage(
          rawText: 'coffee',
          course: course,
          completionCounts: const {},
        );
    final pending = send();
    await send();
    await started.future.timeout(const Duration(seconds: 5));
    expect(messages, 1);
    expect(coach.isSending, isTrue);
    await coach.syncAccount(accountKey: 'after', appSettings: const AppSettingsSnapshot());
    expect(coach.isSending, isFalse);
    response.complete(http.Response(
      '{"reply":"old reply","quota":{"usedToday":4,"cooldownSeconds":5}}',
      200,
    ));
    await pending;
    expect(coach.conversations, isEmpty);
    expect(coach.activeMessages, isEmpty);
    expect(coach.activeConversation, isNull);
    expect(coach.cooldownSecondsLeft, 0);
    expect(coach.quotaStatus.usedToday, 0);
    expect(coach.errorMessage, isNull);
  });

  test('CoachController trims history, sends requestId + X-Idempotency-Key, and enforces separate Thinking & daily quotas', () async {
    final capturedRequests = <Map<String, dynamic>>[];
    final capturedIdemHeaders = <String?>[];

    final mockHttp = MockClient((req) async {
      if (req.url.path.endsWith('/api/v1/coach/quota')) {
        return http.Response(
          jsonEncode({
            'tier': 'free',
            'tierLabelFa': 'طرح رایگان',
            'dailyLimit': 10,
            'usedToday': 0,
            'remainingToday': 10,
            'thinkingDailyLimit': 2,
            'thinkingUsedToday': 0,
            'thinkingRemainingToday': 2,
            'thinkingAllowed': true,
            'cooldownSeconds': 5,
            'model': 'z-ai/glm-5.3-flash',
            'aiReady': true,
          }),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      }

      if (req.url.path.endsWith('/api/v1/coach/managed-chat')) {
        final body = jsonDecode(req.body) as Map<String, dynamic>;
        capturedRequests.add(body);
        capturedIdemHeaders.add(req.headers['X-Idempotency-Key']);
        return http.Response(
          jsonEncode({
            'requestId': body['requestId'],
            'reply': 'سلام! برای گذشته go باید از went استفاده کنی.',
            'thinkingContent': 'بررسی فعل بی‌قاعده go',
            'modelUsed': 'z-ai/glm-5.3-flash',
            'providerUsed': 'kaya_managed',
            'quota': {
              'tier': 'free',
              'tierLabelFa': 'طرح رایگان',
              'dailyLimit': 10,
              'usedToday': 1,
              'remainingToday': 9,
              'thinkingDailyLimit': 2,
              'thinkingUsedToday': 2,
              'thinkingRemainingToday': 0,
              'thinkingAllowed': false,
              'cooldownSeconds': 5,
              'model': 'z-ai/glm-5.3-flash',
              'aiReady': true,
            },
          }),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      }
      return http.Response('Not found', 404);
    });

    final ctrl = CoachController(
      api: PolandApiClient(client: mockHttp),
      overrideCoachBaseUrl: 'https://coach-test.local',
    );
    final course = CurriculumRepository.getCourse('en');

    await ctrl.syncAccount(
      accountKey: 'user_test_kaya',
      appSettings: const AppSettingsSnapshot(),
    );
    expect(ctrl.quotaStatus.remainingToday, 10);
    expect(ctrl.quotaStatus.thinkingRemainingToday, 2);

    // Seed 24 prior messages in an active conversation to verify strict 10-message trimming
    final conv = await ctrl.createConversation(course: course);
    ctrl.activeMessages = List.generate(
      24,
      (i) => CoachChatMessage(
        id: 'm_$i',
        conversationId: conv.id,
        accountKey: 'user_test_kaya',
        role: i.isEven ? 'user' : 'assistant',
        content: 'Message #$i',
        createdAtMs: 1000 + i,
      ),
    );

    ctrl.toggleThinkingForNextMessage(true);
    expect(ctrl.thinkingForNextMessage, isTrue);

    await ctrl.sendMessage(
      rawText: 'تفاوت go و went چیه؟',
      course: course,
      completionCounts: const {},
      mistakes: const [
        MistakeEntity(
          mistakeKey: 'e1',
          courseId: 'en',
          promptFa: 'زمان گذشته',
          targetText: 'went',
          userWrongAnswer: 'goed',
          correctAnswer: 'went',
          grammarTipFa: 'بی‌قاعده',
          createdAtMillis: 5000,
        ),
      ],
    );

    expect(capturedRequests.length, 1);
    final reqPayload = capturedRequests.first;
    expect((reqPayload['requestId'] as String?)?.isNotEmpty, isTrue);
    expect(capturedIdemHeaders.first, reqPayload['requestId']);
    final sentHistory = reqPayload['history'] as List<dynamic>;
    expect(sentHistory.length, 10);
    expect((sentHistory.first as Map<String, dynamic>)['content'], 'Message #14');
    expect((reqPayload['learnerSummary'] as String).split('\n').length, 3);
    expect(reqPayload['learnerSummary'], contains('went'));
    expect(ctrl.quotaStatus.remainingToday, 9);
    // Thinking quota reached 0 -> controller auto-resets toggle back to Standard fast mode
    expect(ctrl.quotaStatus.thinkingRemainingToday, 0);
    expect(ctrl.thinkingForNextMessage, isFalse);
    expect(ctrl.cooldownSecondsLeft, 5);
    expect(ctrl.canSendNow, isFalse);

    // Trying to re-enable Thinking when 0 remaining shows helpful notice and keeps it off
    ctrl.toggleThinkingForNextMessage(true);
    expect(ctrl.thinkingForNextMessage, isFalse);
    expect(ctrl.errorMessage, contains('تحلیل عمیق‌تر'));

    // Immediate second message during 5s cooldown must be blocked client-side before network
    await ctrl.sendMessage(
      rawText: 'اسپم سریع!',
      course: course,
      completionCounts: const {},
    );
    expect(capturedRequests.length, 1);
    expect(ctrl.errorMessage, contains('ثانیه'));

    ctrl.dispose();
  });

  testWidgets('CoachScreen hides all BYOK API UI, displays tier + daily & thinking quota cleanly', (tester) async {
    tester.view.physicalSize = const Size(412 * 2, 915 * 2);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final mainCtrl = PolandController();
    await mainCtrl.init();
    final coachCtrl = CoachController();
    final rootKey = GlobalKey();

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<PolandController>.value(value: mainCtrl),
          ChangeNotifierProvider<CoachController>.value(value: coachCtrl),
        ],
        child: MaterialApp(
          theme: PolandTheme.light(),
          home: Directionality(
            textDirection: TextDirection.rtl,
            child: RepaintBoundary(
              key: rootKey,
              child: const Scaffold(body: CoachScreen()),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));

    // Zero BYOK controls or labels anywhere on screen
    expect(find.textContaining('تنظیمات API'), findsNothing);
    expect(find.textContaining('کلید API'), findsNothing);
    expect(find.textContaining('OpenRouter'), findsNothing);
    expect(find.textContaining('OpenAI'), findsNothing);
    expect(find.textContaining('Google AI Studio'), findsNothing);
    expect(find.byIcon(Icons.vpn_key_rounded), findsNothing);
    expect(find.byIcon(Icons.tune_rounded), findsNothing);

    // Tier badge + Managed daily & Thinking quota cleanly visible
    expect(find.textContaining('طرح رایگان'), findsAtLeastNWidgets(1));
    expect(find.textContaining('سهمیه امروز: 10 از 10 پیام'), findsOneWidget);
    await _capturePng(tester, rootKey, '../.visual_checks/coach_managed_kaya_empty.png');

    // Open a new conversation and verify active chat view also has zero BYOK UI & shows Thinking quota
    await tester.tap(find.textContaining('شروع گفتگوی جدید'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));

    expect(find.byIcon(Icons.tune_rounded), findsNothing);
    expect(find.text('تحلیل عمیق‌تر (2/2)'), findsOneWidget);
    expect(find.textContaining('10 از 10 پیام امروز'), findsOneWidget);
    await _capturePng(tester, rootKey, '../.visual_checks/coach_managed_kaya_chat.png');

    coachCtrl.dispose();
  });

  test('CoachCurriculumContextBuilder computes unit-based percentages for UnifiedLevelPath topics without vocabulary dumps', () {
    final en = CurriculumRepository.getCourse('en');
    final a1Section = en.sections.first;
    final shardRaw = File('assets/vocab/en/a1.json').readAsStringSync();
    final entries = CefrVocabBankRepository.parseShardJson(
      shardRaw,
      courseId: 'en',
      levelCode: 'a1',
    );
    final unified = DynamicVocabPathBuilder.build(
      courseId: 'en',
      section: a1Section,
      levelEntries: entries.where((e) => e.topicFa == entries.first.topicFa).take(16).toList(),
    );

    final topics = CoachCurriculumContextBuilder.buildTopicNodes(
      a1Section,
      unifiedPath: unified,
    );
    // Find a 2-unit topic (e.g., خوراک و نوشیدنی has 16 words -> 2 units -> 50% each)
    final twoUnitTopic = topics.firstWhere((t) => t.units.length == 2);
    expect(twoUnitTopic.perUnitPercent, 50);

    final firstUnit = twoUnitTopic.units.first;
    final conv = CoachConversation(
      id: 'c_topic_50',
      accountKey: 'u1',
      courseId: 'en',
      title: 'تمرین موضوعی',
      contextEnabled: true,
      cefrLevel: 'A1',
      unitId: firstUnit.id,
      lessonId: '',
      createdAtMs: 1,
      updatedAtMs: 1,
    );

    // Mark all lessons in the first unit completed -> 50% of this 2-unit topic completed!
    final completionCounts = <String, int>{
      for (final l in firstUnit.lessons) l.id: 1,
    };

    final prompt = CoachCurriculumContextBuilder.buildContextPrompt(
      course: en,
      conversation: conv,
      completionCounts: completionCounts,
      unifiedPath: unified,
    );

    expect(prompt, contains('Standard: Oxford 3000 · CEFR A1'));
    expect(prompt, contains('Topic "${twoUnitTopic.titleFa}": 50% covered (1/2 units:'));
    expect(prompt, contains('completed 50% (1/2 units)'));
    // Zero vocabulary word dumps & compact token footprint
    expect(prompt, isNot(contains('Key vocabulary')));
    expect(prompt.length, lessThan(450));

    final badge = CoachCurriculumContextBuilder.summarizeBadge(
      course: en,
      conversation: conv,
      unifiedPath: unified,
    );
    expect(badge, 'سطح A1 • ${twoUnitTopic.titleFa} (50٪)');
  });

  testWidgets('Active chat opens as full-screen page hiding bottom nav bar, and Curriculum Sidebar shows Topics & Units without lessons', (tester) async {
    tester.view.physicalSize = const Size(390 * 2, 844 * 2);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    SharedPreferences.setMockInitialValues({
      'onboarding_done': true,
      'auth_token': 'test_active_session_token',
      'remote_user_id': 'paid_learner',
      'auth_provider': 'phone',
    });
    final shardRaw = File('assets/vocab/en/a1.json').readAsStringSync();
    CefrVocabBankRepository.seedCacheForTest(
      'en',
      CourseLevel.basic,
      CefrVocabBankRepository.parseShardJson(shardRaw, courseId: 'en', levelCode: 'a1'),
    );

    final mainCtrl = PolandController();
    await mainCtrl.init();
    mainCtrl.selectTab(2); // Coach tab
    await mainCtrl.ensureUnifiedLevelPath(CourseLevel.basic, courseId: 'en');
    final coachCtrl = CoachController();
    await coachCtrl.syncAccount(accountKey: mainCtrl.activeAccountKey, appSettings: mainCtrl.settings);
    coachCtrl.quotaStatus = const CoachQuotaStatus(tier: 'pro');
    mainCtrl.syncPaidAccount(mainCtrl.activeAccountKey);
    final appKey = GlobalKey();

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<PolandController>.value(value: mainCtrl),
          ChangeNotifierProvider<CoachController>.value(value: coachCtrl),
        ],
        child: RepaintBoundary(
          key: appKey,
          child: const PolandApp(),
        ),
      ),
    );
    // Dismiss splash screen cleanly
    await tester.pump(const Duration(milliseconds: 2700));
    await tester.pump(const Duration(milliseconds: 450));

    // On conversation list: bottom navigation bar MUST be visible
    expect(find.byType(ExpandableLiquidTabBar), findsOneWidget);
    await _capturePng(tester, appKey, '../.visual_checks/r1_chat_list_with_nav.png');

    // Tap "جدید" to open a new conversation (works whether list is empty or populated)
    await tester.tap(find.text('جدید'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));

    // Inside active chat: bottom navigation bar MUST be completely hidden
    expect(find.byType(ExpandableLiquidTabBar), findsNothing);
    expect(find.text('مسیر درسی'), findsOneWidget);
    await _capturePng(tester, appKey, '../.visual_checks/r1_active_chat_fullscreen.png');

    // Open Curriculum Sidebar ("مسیر درسی")
    await tester.tap(find.text('مسیر درسی'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    // Verify official standard + Topics & Units (NO lessons!)
    expect(find.textContaining('استاندارد مرجع: Oxford 3000 · CEFR A1'), findsOneWidget);
    expect(find.textContaining('موضوع‌ها و یونیت‌های سطح A1'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('خوراک و نوشیدنی'),
      200,
      scrollable: find.descendant(of: find.byType(Drawer), matching: find.byType(Scrollable)).first,
    );
    expect(find.text('خوراک و نوشیدنی'), findsOneWidget);
    final food = mainCtrl.unifiedPathFor('en', CourseLevel.basic)!.topicGroups
        .firstWhere((g) => g.titleFa == 'خوراک و نوشیدنی');
    expect(food.unitCount, 8);
    final share = (100 / food.unitCount).round();
    expect(find.textContaining('هر یونیت $share٪'), findsAtLeastNWidgets(1));
    expect(find.textContaining('انتخاب همه درس‌های یونیت'), findsNothing);

    // Expand topic "خوراک و نوشیدنی" and verify ONLY Units appear (no lessons)
    await tester.tap(find.text('خوراک و نوشیدنی'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));
    expect(find.textContaining('سهم $share٪ از موضوع'), findsAtLeastNWidgets(1));
    expect(find.textContaining('از ۴ دور'), findsNothing);
    expect(find.textContaining('درس 1:'), findsNothing);
    await _capturePng(tester, appKey, '../.visual_checks/r1_curriculum_topics_units.png');

    // Close drawer, then tap Back to return to conversation list
    Navigator.of(tester.element(find.byType(Drawer))).pop();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));

    await tester.tap(find.byIcon(Icons.arrow_back_rounded));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));

    // Back on conversation list: bottom navigation bar MUST reappear
    expect(find.byType(ExpandableLiquidTabBar), findsOneWidget);

    coachCtrl.dispose();
  });

  test('CoachMistakeExtractor strips tags safely and CoachController auto-saves detected chat mistakes into 3-line learner summary for next turn', () async {
    // 1. Direct extractor safety checks
    final extracted = CoachMistakeExtractor.extractFromText(
      'عالی بود! فقط گذشته go می‌شود went.\n'
      '[[MISTAKE: "I goed home" => "I went home" | گذشته بی‌قاعده go می‌شود went]]\n'
      '[[MISTAKE: same => same | برابر است]]\n'
      '[[MISTAKE: unclosed tag tail',
    );
    expect(extracted.cleanReply, 'عالی بود! فقط گذشته go می‌شود went.');
    expect(extracted.cleanReply, isNot(contains('[[MISTAKE')));
    expect(extracted.mistakes.length, 1);
    expect(extracted.mistakes.first.wrong, 'I goed home');
    expect(extracted.mistakes.first.correct, 'I went home');

    // 2. End-to-end flow: Turn 1 returns detectedMistakes -> PolandController persists to Mistake Bank
    //    -> Turn 2 automatically injects `"I goed to work" -> "I went to work"` into learnerSummary!
    final capturedSummaries = <String>[];
    var callCount = 0;

    final mockHttp = MockClient((req) async {
      if (req.url.path.endsWith('/api/v1/coach/quota')) {
        return http.Response(
          jsonEncode({
            'tier': 'free',
            'dailyLimit': 10,
            'usedToday': 0,
            'remainingToday': 10,
            'thinkingDailyLimit': 2,
            'thinkingUsedToday': 0,
            'thinkingRemainingToday': 2,
            'thinkingAllowed': true,
            'cooldownSeconds': 0,
            'model': 'z-ai/glm-5.3-flash',
            'aiReady': true,
          }),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      }

      if (req.url.path.endsWith('/api/v1/coach/managed-chat')) {
        callCount++;
        final body = jsonDecode(req.body) as Map<String, dynamic>;
        capturedSummaries.add((body['learnerSummary'] as String?) ?? '');

        if (callCount == 1) {
          return http.Response(
            jsonEncode({
              'requestId': body['requestId'],
              'reply': 'جمله درست اینه: I went to work yesterday.',
              'detectedMistakes': [
                {
                  'wrong': 'I goed to work',
                  'correct': 'I went to work',
                  'tipFa': 'گذشته فعل بی‌قاعده go می‌شود went',
                },
              ],
              'modelUsed': 'z-ai/glm-5.3-flash',
              'providerUsed': 'kaya_managed',
              'quota': {
                'tier': 'free',
                'dailyLimit': 10,
                'usedToday': 1,
                'remainingToday': 9,
                'thinkingDailyLimit': 2,
                'thinkingUsedToday': 0,
                'thinkingRemainingToday': 2,
                'thinkingAllowed': true,
                'cooldownSeconds': 0,
                'model': 'z-ai/glm-5.3-flash',
                'aiReady': true,
              },
            }),
            200,
            headers: {'content-type': 'application/json; charset=utf-8'},
          );
        }

        return http.Response(
          jsonEncode({
            'requestId': body['requestId'],
            'reply': 'آفرین! این بار کاملاً درست نوشتی.',
            'detectedMistakes': [],
            'modelUsed': 'z-ai/glm-5.3-flash',
            'providerUsed': 'kaya_managed',
            'quota': {
              'tier': 'free',
              'dailyLimit': 10,
              'usedToday': 2,
              'remainingToday': 8,
              'thinkingDailyLimit': 2,
              'thinkingUsedToday': 0,
              'thinkingRemainingToday': 2,
              'thinkingAllowed': true,
              'cooldownSeconds': 0,
              'model': 'z-ai/glm-5.3-flash',
              'aiReady': true,
            },
          }),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      }
      return http.Response('Not found', 404);
    });

    final mainCtrl = PolandController();
    await mainCtrl.init();
    final coachCtrl = CoachController(
      api: PolandApiClient(client: mockHttp),
      overrideCoachBaseUrl: 'https://coach-test.local',
    );
    final en = CurriculumRepository.getCourse('en');

    await coachCtrl.syncAccount(
      accountKey: 'user_autosave_mistake',
      appSettings: const AppSettingsSnapshot(),
    );

    // Turn 1: learner makes a mistake
    await coachCtrl.sendMessage(
      rawText: 'Yesterday I goed to work',
      course: en,
      completionCounts: mainCtrl.completionCounts,
      mistakes: mainCtrl.mistakes,
      onMistakesDetected: (detected) async {
        await mainCtrl.recordCoachChatMistakes(
          courseId: en.id,
          detectedMistakes: detected,
        );
      },
    );

    // Mistake must now be saved in Mistake Bank and visible bubble must be clean
    expect(
      mainCtrl.mistakes.any((m) => m.userWrongAnswer == 'I goed to work' && m.correctAnswer == 'I went to work'),
      isTrue,
    );
    expect(coachCtrl.activeMessages.last.content, 'جمله درست اینه: I went to work yesterday.');
    expect(coachCtrl.activeMessages.last.content, isNot(contains('[[MISTAKE')));

    // Turn 2: next chat turn automatically sends the saved mistake inside the 3-line learnerSummary
    await coachCtrl.sendMessage(
      rawText: 'Today I went to work early',
      course: en,
      completionCounts: mainCtrl.completionCounts,
      mistakes: mainCtrl.mistakes,
    );

    expect(capturedSummaries.length, 2);
    expect(capturedSummaries[1], contains('"I goed to work" -> "I went to work"'));
    expect(capturedSummaries[1].split('\n').length, 3);

    coachCtrl.dispose();
  });

  test('CoachRichTextParser formats Markdown blocks cleanly and isolates LTR punctuation inside RTL Persian', () {
    const sample = '''
آره، حتماً! ولی چون سطحت A1 هست، مکالمه‌مون رو **ساده و کوتاه** نگه می‌داریم.

**من:** Hello! How are you? *(سلام! حالت چطوره؟)*

> Yesterday I went to the park.

- **I am fine, thank you.** *(خوبم، ممنون)*
- یا: **I am fine. And you?** *(خوبم. تو چطور؟)*
''';

    final blocks = CoachRichTextParser.parseBlocks(sample);
    expect(blocks.length, 5);
    expect(blocks[0].type, CoachBlockType.paragraph);
    expect(blocks[2].type, CoachBlockType.blockquote);
    expect(blocks[3].type, CoachBlockType.bullet);
    expect(blocks[4].type, CoachBlockType.bullet);

    // Zero raw markdown markers in any parsed span
    for (final b in blocks) {
      for (final s in b.spans) {
        expect(s.text, isNot(contains('**')));
        expect(s.text, isNot(contains('*(')));
      }
    }

    // Embedded English phrases with ? and . must be wrapped in LRI...PDI isolates
    final line2Joined = blocks[1].spans.map((s) => s.text).join();
    expect(line2Joined, contains('${CoachRichTextParser.lri}Hello! How are you?${CoachRichTextParser.pdi}'));

    final bullet1Joined = blocks[3].spans.map((s) => s.text).join();
    expect(bullet1Joined, contains('${CoachRichTextParser.lri}I am fine, thank you.${CoachRichTextParser.pdi}'));

    final bullet2Joined = blocks[4].spans.map((s) => s.text).join();
    expect(bullet2Joined, contains('${CoachRichTextParser.lri}I am fine. And you?${CoachRichTextParser.pdi}'));

    // Markdown stripper removes all formatting for previews/TTS
    final stripped = CoachRichTextParser.stripMarkdown('**سطحت:** A1 *(مبتدی)*');
    expect(stripped, 'سطحت: A1 (مبتدی)');
  });

  testWidgets('CoachScreen renders rich BiDi teacher formatting cleanly in dark mode without raw asterisks or leaked thinking box', (tester) async {
    tester.view.physicalSize = const Size(390 * 2, 844 * 2);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final mainCtrl = PolandController();
    await mainCtrl.init();
    final coachCtrl = CoachController();
    addTearDown(coachCtrl.dispose);
    final en = CurriculumRepository.getCourse('en');
    final acctKey = mainCtrl.activeAccountKey;
    await coachCtrl.syncAccount(
      accountKey: acctKey,
      appSettings: mainCtrl.settings,
    );
    final conv = await coachCtrl.createConversation(course: en, title: 'سلام');
    coachCtrl.activeMessages = [
      CoachChatMessage(
        id: 'u_1',
        conversationId: conv.id,
        accountKey: acctKey,
        role: 'user',
        content: 'که اینطور و میتونیم مکالمه انگلیسی داشته باشیم؟',
        createdAtMs: 1000,
      ),
      CoachChatMessage(
        id: 'a_1',
        conversationId: conv.id,
        accountKey: acctKey,
        role: 'assistant',
        // Exact problematic message from user screenshot + leaked thinkingContent while thinkingEnabled is false
        content:
            'آره، حتماً! ولی چون سطحت A1 هست، مکالمه‌مون رو **ساده و کوتاه** نگه می‌داریم تا راحت جواب بدی. 😊\n\n'
            'بذار یه مکالمه کوچیک شروع کنیم:\n\n'
            '> Hello! How are you?\n'
            '*(سلام! حالت چطوره؟)*\n\n'
            'حالا تو جواب بده. یه راهنمایی:\n\n'
            '- **I am fine, thank you.** *(خوبم، ممنون)*\n'
            '- یا: **I am fine. And you?** *(خوبم. تو چطور؟)*\n\n'
            'نوبت توئه! ✍️',
        thinkingContent: 'Leaked scratchpad that must NOT appear in standard mode',
        thinkingEnabled: false,
        createdAtMs: 2000,
      ),
    ];

    final rootKey = GlobalKey();
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<PolandController>.value(value: mainCtrl),
          ChangeNotifierProvider<CoachController>.value(value: coachCtrl),
        ],
        child: MaterialApp(
          theme: PolandTheme.dark(),
          home: Directionality(
            textDirection: TextDirection.rtl,
            child: RepaintBoundary(
              key: rootKey,
              child: const Scaffold(body: CoachScreen()),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));

    // Zero raw markdown syntax visible and no leaked thinking panel when thinkingEnabled == false
    expect(find.textContaining('**'), findsNothing);
    expect(find.textContaining('*('), findsNothing);
    expect(find.text('مراحل تحلیل مربی'), findsNothing);
    expect(find.byType(CoachFormattedText), findsAtLeastNWidgets(1));

    await _capturePng(tester, rootKey, '../.visual_checks/r2_coach_formatted_dark.png');
  });

  test('CoachRichTextParser parses GFM tables, fenced copyable blocks, strikethrough, checklists, nested lists, links, and smart TTS selection', () {
    const rich = '''
### صرف فعل to be

| ضمیر | انگلیسی | معنی |
| :--- | :---: | ---: |
| من | **I am** | من هستم |
| تو | **You are** | تو هستی |

```english
Hello! My name is Sara.
Nice to meet you!
```

اصلاح سریع: ~~I goed home~~ ← **I went home** (منبع: [Oxford](https://example.com/oxford))

- [x] مرور سلام و احوالپرسی
- [ ] تمرین فعل‌های بی‌قاعده
  - زیرنکته: گذشته go می‌شود went

> How was your weekend?
''';

    final blocks = CoachRichTextParser.parseBlocks(rich);
    expect(blocks.any((b) => b.type == CoachBlockType.heading), isTrue);

    final tableBlock = blocks.firstWhere((b) => b.type == CoachBlockType.table);
    expect(tableBlock.table, isNotNull);
    expect(tableBlock.table!.columnCount, 3);
    expect(tableBlock.table!.rows.length, 2);
    expect(tableBlock.table!.alignments, [
      CoachTableAlign.start,
      CoachTableAlign.center,
      CoachTableAlign.end,
    ]);
    expect(tableBlock.table!.toPlainText(), contains('I am'));
    expect(tableBlock.table!.toPlainText(), isNot(contains('**')));

    final codeBlock = blocks.firstWhere((b) => b.type == CoachBlockType.codeBlock);
    expect(codeBlock.codeLanguage, 'english');
    expect(codeBlock.rawText, 'Hello! My name is Sara.\nNice to meet you!');

    final strikePara = blocks.firstWhere(
      (b) => b.type == CoachBlockType.paragraph && b.rawText.contains('~~I goed home~~'),
    );
    expect(strikePara.spans.any((s) => s.style == CoachSpanStyle.strikethrough && s.text.contains('I goed home')), isTrue);
    expect(strikePara.spans.any((s) => s.style == CoachSpanStyle.link && s.text.contains('Oxford') && s.url == 'https://example.com/oxford'), isTrue);

    final checklists = blocks.where((b) => b.type == CoachBlockType.checklist).toList();
    expect(checklists.length, 2);
    expect(checklists[0].checked, isTrue);
    expect(checklists[1].checked, isFalse);

    final nestedBullet = blocks.firstWhere((b) => b.type == CoachBlockType.bullet);
    expect(nestedBullet.indentLevel, 1);

    // Unclosed fenced block should still parse cleanly without losing content
    final unclosed = CoachRichTextParser.parseBlocks('```text\nGood morning!');
    expect(unclosed.length, 1);
    expect(unclosed.first.type, CoachBlockType.codeBlock);
    expect(unclosed.first.rawText, 'Good morning!');

    // extractBestSpeechText prefers target-language snippet over Persian intro heading
    final bestSpeech = CoachRichTextParser.extractBestSpeechText(rich);
    expect(bestSpeech, 'Hello! My name is Sara.\nNice to meet you!');
  });

  testWidgets('CoachScreen renders Markdown table, copyable template block, strikethrough, checklist, and clipboard copy actions in dark mode', (tester) async {
    tester.view.physicalSize = const Size(390 * 2, 844 * 2);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    String? copiedClipboardText;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.setData') {
        final args = call.arguments as Map<dynamic, dynamic>?;
        copiedClipboardText = args?['text'] as String?;
      }
      return null;
    });
    addTearDown(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, null);
    });

    final mainCtrl = PolandController();
    await mainCtrl.init();
    final coachCtrl = CoachController();
    addTearDown(coachCtrl.dispose);
    final en = CurriculumRepository.getCourse('en');
    final acctKey = mainCtrl.activeAccountKey;
    await coachCtrl.syncAccount(
      accountKey: acctKey,
      appSettings: mainCtrl.settings,
    );
    final conv = await coachCtrl.createConversation(course: en, title: 'جدول و قالب');
    coachCtrl.activeMessages = [
      CoachChatMessage(
        id: 'u_tbl',
        conversationId: conv.id,
        accountKey: acctKey,
        role: 'user',
        content: 'فعل to be رو با جدول و یه متن آماده معرفی خودت توضیح بده',
        createdAtMs: 1000,
      ),
      CoachChatMessage(
        id: 'a_tbl',
        conversationId: conv.id,
        accountKey: acctKey,
        role: 'assistant',
        content:
            '### صرف فعل to be در حال ساده\n\n'
            '| ضمیر | فعل | مثال |\n'
            '| :--- | :---: | :--- |\n'
            '| I | **am** | I am a student. |\n'
            '| You | **are** | You are kind. |\n'
            '| He / She | **is** | She is happy. |\n\n'
            'این قالب آماده رو می‌تونی کپی کنی و جای اسمش، اسم خودت رو بذاری:\n\n'
            '```english\n'
            'Hi! My name is Ali.\n'
            'I am learning English with Mestra.\n'
            '```\n\n'
            'نکته اصلاحی: ~~I is a student~~ ← **I am a student**\n\n'
            '- [x] یادگیری `am / is / are`\n'
            '- [ ] نوشتن معرفی ۲ خطی خودت',
        thinkingEnabled: false,
        createdAtMs: 2000,
      ),
    ];

    final rootKey = GlobalKey();
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<PolandController>.value(value: mainCtrl),
          ChangeNotifierProvider<CoachController>.value(value: coachCtrl),
        ],
        child: MaterialApp(
          theme: PolandTheme.dark(),
          home: Directionality(
            textDirection: TextDirection.rtl,
            child: RepaintBoundary(
              key: rootKey,
              child: const Scaffold(body: CoachScreen()),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));

    // Zero raw Markdown characters leaked
    expect(find.textContaining('**'), findsNothing);
    expect(find.textContaining('~~'), findsNothing);
    expect(find.textContaining('```'), findsNothing);
    expect(find.textContaining('|---'), findsNothing);

    // Table, copyable block, copy actions, and TTS controls rendered cleanly
    expect(find.text('جدول آموزشی'), findsOneWidget);
    expect(find.text('کپی جدول'), findsOneWidget);
    expect(find.text('ENGLISH'), findsOneWidget);
    expect(find.text('کپی'), findsAtLeastNWidgets(1));
    expect(find.text('کپی پاسخ'), findsOneWidget);
    expect(find.text('پخش صدا'), findsOneWidget);
    expect(find.text('تلفظ'), findsAtLeastNWidgets(1));

    await _capturePng(tester, rootKey, '../.visual_checks/r3_coach_tables_copy_dark.png');

    // Tap "کپی جدول" -> copies clean plain-text table and toggles feedback to "کپی شد"
    await tester.tap(find.text('کپی جدول'));
    await tester.pump();
    expect(copiedClipboardText, contains('I | am | I am a student.'));
    expect(copiedClipboardText, isNot(contains('**')));
    expect(find.text('کپی شد'), findsAtLeastNWidgets(1));

    // Advance past 1.6s reset timer so no pending timers fail widget test teardown
    await tester.pump(const Duration(milliseconds: 1700));
  });
}
