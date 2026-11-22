import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:poland/data/curriculum/curriculum_repository.dart';
import 'package:poland/data/curriculum/persian_pronunciation_engine.dart';
import 'package:poland/data/local/app_preferences.dart';
import 'package:poland/data/local/poland_database.dart';
import 'package:poland/data/local/poland_entities.dart';
import 'package:poland/data/models/models.dart';
import 'package:poland/main.dart';
import 'package:poland/system/audio_feedback_manager.dart';
import 'package:poland/ui/components/animated_poland_panda.dart';
import 'package:poland/ui/components/league_trophy_badge.dart';
import 'package:poland/ui/components/profile_avatar.dart';
import 'package:poland/ui/theme/poland_theme.dart';
import 'package:poland/viewmodel/poland_controller.dart';

Future<void> _loadRealFonts() async {
  Future<void> loadFont(String family, String path) async {
    final file = File(path);
    if (!file.existsSync()) return;
    final bytes = await file.readAsBytes();
    final loader = FontLoader(family)..addFont(Future.value(ByteData.sublistView(bytes)));
    await loader.load();
  }

  await loadFont('Vazirmatn', 'assets/fonts/vazirmatn.ttf');
  await loadFont('PlusJakartaSans', 'assets/fonts/plus_jakarta_sans.ttf');
  await loadFont('NotoSansArmenian', 'assets/fonts/noto_sans_armenian.ttf');
  await loadFont(
    'MaterialIcons',
    '/opt/flutter/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
  );
}

Future<void> _captureBoundary(
  WidgetTester tester,
  GlobalKey key,
  String outPath,
) async {
  await tester.runAsync(() async {
    final boundary = key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final image = await boundary.toImage(pixelRatio: 2.0);
    final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
    image.dispose();
    final file = File(outPath);
    file.parent.createSync(recursive: true);
    await file.writeAsBytes(byteData!.buffer.asUint8List());
  });
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    PolandDatabase.forceMemoryStore = true;
    AudioFeedbackManager.disableNativeAudioForTest = true;
    SharedPreferences.setMockInitialValues({});
    await _loadRealFonts();
    await CurriculumRepository.ensureLoaded();
    await PersianPronunciationEngine.ensureLoaded();
  });

  testWidgets('Render showcase of all 7 articulated Panda moods and all 6 sculpted 3D League Trophies',
      (tester) async {
    tester.view.physicalSize = const Size(960, 760);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final pandaKey = GlobalKey();
    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: PolandTheme.light(),
        home: Directionality(
          textDirection: TextDirection.rtl,
          child: RepaintBoundary(
            key: pandaKey,
            child: Scaffold(
              backgroundColor: const Color(0xFFF6F8F5),
              body: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  children: [
                    const Text(
                      'پانداهای انیمیشنی پولند (۷ حالت)',
                      style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900),
                    ),
                    const SizedBox(height: 16),
                    Wrap(
                      spacing: 20,
                      runSpacing: 20,
                      alignment: WrapAlignment.center,
                      children: [
                        for (final mood in PandaMood.values)
                          Container(
                            width: 195,
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(color: const Color(0xFFE2E8F0)),
                            ),
                            child: Column(
                              children: [
                                AnimatedPolandPanda(mood: mood, size: 140),
                                const SizedBox(height: 8),
                                Text(
                                  mood.name,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w800,
                                    fontSize: 13,
                                  ),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 450));
    await _captureBoundary(tester, pandaKey, '../.visual_checks/01_all_7_pandas.png');

    final trophyKey = GlobalKey();
    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: PolandTheme.light(),
        home: Directionality(
          textDirection: TextDirection.rtl,
          child: RepaintBoundary(
            key: trophyKey,
            child: Scaffold(
              backgroundColor: const Color(0xFFF6F8F5),
              body: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Text(
                      'جام‌های سه‌بعدی لیگ پولند',
                      style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900),
                    ),
                    const SizedBox(height: 24),
                    Wrap(
                      spacing: 24,
                      runSpacing: 24,
                      alignment: WrapAlignment.center,
                      children: [
                        for (final tier in LeagueTier.values)
                          Container(
                            width: 130,
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(color: const Color(0xFFE2E8F0)),
                            ),
                            child: Column(
                              children: [
                                LeagueTrophyBadge(
                                  tier: tier,
                                  size: 96,
                                  isCurrent: tier == LeagueTier.diamond || tier == LeagueTier.gold,
                                  locked: tier == LeagueTier.emerald,
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  tier.titleFa,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w800,
                                    fontSize: 13,
                                  ),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 600));
    await _captureBoundary(tester, trophyKey, '../.visual_checks/02_all_trophies.png');
  });

  testWidgets('End-to-end mobile visual & interaction flow: Splash -> Auth -> LearnPath -> Lesson -> Leagues',
      (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final rootKey = GlobalKey();
    await tester.pumpWidget(
      RepaintBoundary(
        key: rootKey,
        child: const PolandBootstrap(),
      ),
    );

    // 1. Splash screen frame
    await tester.pump(const Duration(milliseconds: 450));
    expect(find.text('پولند'), findsWidgets);
    await _captureBoundary(tester, rootKey, '../.visual_checks/03_splash.png');

    // 2. Let splash timer (2200ms) + fade (550ms) finish -> AuthScreen
    await tester.pump(const Duration(milliseconds: 2400));
    await tester.pump(const Duration(milliseconds: 650));
    expect(find.textContaining('مهمان'), findsOneWidget);
    await _captureBoundary(tester, rootKey, '../.visual_checks/04_auth.png');

    // 3. Tap Guest button -> LearnPathScreen
    await tester.tap(find.textContaining('شروع سریع به‌صورت مهمان'));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('یادگیری'), findsWidgets);
    expect(find.text('معرفی'), findsWidgets);
    await _captureBoundary(tester, rootKey, '../.visual_checks/05_learn_path.png');

    // 4. Tap first lesson node -> LessonScreen
    final ctrl = tester.element(find.byType(PolandApp)).read<PolandController>();
    final firstLesson = ctrl.activeCourse.units.first.lessons.first;
    ctrl.startLesson(firstLesson);
    await tester.pump(const Duration(milliseconds: 350));
    await tester.pump(const Duration(milliseconds: 350));
    await _captureBoundary(tester, rootKey, '../.visual_checks/06_lesson.png');

    // Close lesson and switch to Leagues tab
    ctrl.exitSession();
    await tester.pump(const Duration(milliseconds: 250));
    await tester.tap(find.text('لیگ'));
    await tester.pump(const Duration(milliseconds: 500));
    await _captureBoundary(tester, rootKey, '../.visual_checks/07_leagues.png');

    // Switch to Shop/Quests and Profile to verify zero overflows & no Dynamic Icon in Profile
    await tester.tap(find.text('ماموریت'));
    await tester.pump(const Duration(milliseconds: 350));
    expect(find.text('بازیابی رایگان جان ❤️'), findsOneWidget);
    await _captureBoundary(tester, rootKey, '../.visual_checks/08_quests_shop.png');

    await tester.tap(find.text('پروفایل'));
    await tester.pump(const Duration(milliseconds: 350));
    expect(find.textContaining('آیکون پویا'), findsNothing);
    await _captureBoundary(tester, rootKey, '../.visual_checks/09_profile.png');

    // Switch to Coach tab -> verify empty state ("هیچ گفتگویی ایجاد نشده")
    await tester.tap(find.text('مربی'));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('هیچ گفتگویی ایجاد نشده'), findsOneWidget);
    await _captureBoundary(tester, rootKey, '../.visual_checks/10_coach_empty.png');

    // Open Coach API Settings Sheet -> verify all 5 BYOK providers exist
    await tester.tap(find.text('تنظیمات API و مدل'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Google AI Studio'), findsOneWidget);
    expect(find.text('OpenRouter'), findsOneWidget);
    expect(find.text('OpenCode'), findsOneWidget);
    expect(find.text('Claude (Anthropic)'), findsOneWidget);
    expect(find.text('OpenAI'), findsOneWidget);
    await _captureBoundary(tester, rootKey, '../.visual_checks/11_coach_settings.png');

    // Close settings sheet, create a new conversation, toggle Thinking ON, and open Curriculum Sidebar
    Navigator.of(tester.element(find.text('Google AI Studio'))).pop();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    await tester.tap(find.textContaining('شروع گفتگوی جدید'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('فکر کردن (Thinking): خاموش'), findsOneWidget);
    await tester.tap(find.text('فکر کردن (Thinking): خاموش'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('فکر کردن (Thinking): روشن'), findsOneWidget);
    await _captureBoundary(tester, rootKey, '../.visual_checks/12_coach_chat.png');

    // Open Curriculum Context Sidebar -> verify Select All units + inline Unit 1 lessons tree
    await tester.tap(find.text('مسیر درسی'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('مسیر درسی گفتگو'), findsOneWidget);
    expect(find.textContaining('انتخاب همه یونیت‌ها'), findsOneWidget);
    expect(find.textContaining('انتخاب همه درس‌های یونیت 1'), findsOneWidget);
    await _captureBoundary(tester, rootKey, '../.visual_checks/13_coach_sidebar.png');

    // Close sidebar, switch to Learn tab, and verify Turkish (tr) & Armenian (hy) courses
    Navigator.of(tester.element(find.text('مسیر درسی گفتگو'))).pop();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.text('یادگیری'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));

    // Switch to Turkish (A1-C2)
    await ctrl.switchCourse('tr');
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(ctrl.activeCourse.id, 'tr');
    expect(find.textContaining('ترکی'), findsWidgets);
    await _captureBoundary(tester, rootKey, '../.visual_checks/14_turkish_path.png');

    // Open Turkish first lesson
    ctrl.startLesson(ctrl.activeCourse.units.first.lessons.first);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await _captureBoundary(tester, rootKey, '../.visual_checks/15_turkish_lesson.png');
    ctrl.exitSession();
    await tester.pump(const Duration(milliseconds: 250));

    // Switch to Armenian (A1-C2)
    await ctrl.switchCourse('hy');
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(ctrl.activeCourse.id, 'hy');
    expect(find.textContaining('ارمنی'), findsWidgets);
    await _captureBoundary(tester, rootKey, '../.visual_checks/16_armenian_path.png');

    // Open Armenian first lesson
    ctrl.startLesson(ctrl.activeCourse.units.first.lessons.first);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await _captureBoundary(tester, rootKey, '../.visual_checks/17_armenian_lesson.png');
    ctrl.exitSession();
    await tester.pump(const Duration(milliseconds: 200));

    // Verify Round 2 (Tile Spelling, ZERO VocabIntro) & Round 4 (Golden Challenge)
    await ctrl.switchCourse('en');
    await tester.pump(const Duration(milliseconds: 300));
    final enLesson1 = ctrl.activeCourse.units.first.lessons.first;

    // Simulate 1 prior completion -> Round 2
    await PolandDatabase.instance.upsertLessonProgress(
      LessonProgressEntity(
        lessonId: enLesson1.id,
        courseId: 'en',
        completions: 1,
        isGolden: false,
        lastCompletedMillis: 1000,
      ),
    );
    await ctrl.init();
    ctrl.startLesson(enLesson1);
    await tester.pump(const Duration(milliseconds: 350));
    expect(find.text('املای بلوکی'), findsOneWidget);
    expect(find.text('یاد گرفتم! ادامه بده ✨'), findsNothing);
    await _captureBoundary(tester, rootKey, '../.visual_checks/19_round2_tile_spelling.png');

    // Advance to Exercise 2 of Round 2 (Reverse MC -> 4 English options)
    await ctrl.advanceExercise();
    await tester.pump(const Duration(milliseconds: 350));
    await _captureBoundary(tester, rootKey, '../.visual_checks/20_round2_reverse_mc.png');
    ctrl.exitSession();
    await tester.pump(const Duration(milliseconds: 200));

    // Simulate 3 prior completions -> Round 4 Golden Mastery Challenge
    await PolandDatabase.instance.upsertLessonProgress(
      LessonProgressEntity(
        lessonId: enLesson1.id,
        courseId: 'en',
        completions: 3,
        isGolden: false,
        lastCompletedMillis: 2000,
      ),
    );
    await ctrl.init();
    ctrl.startLesson(enLesson1);
    await tester.pump(const Duration(milliseconds: 350));
    await ctrl.advanceExercise(); // Exercise 2: Hintless Golden Keyboard Typing
    await tester.pump(const Duration(milliseconds: 350));
    expect(find.textContaining('چالش طلایی'), findsWidgets);
    await _captureBoundary(tester, rootKey, '../.visual_checks/21_round4_golden.png');
    ctrl.exitSession();
    await tester.pump(const Duration(milliseconds: 200));

    // Profile screen connected via Google + Avatar Manager Sheet (40 presets + remove-before-replace)
    await AppPreferences.instance.saveAuthSession(
      token: 'demo_jwt',
      username: 'sara_poland',
      userId: 'u_demo',
      email: 'sara.poland@gmail.com',
      avatarUrl: '',
      authProvider: 'google',
    );
    await ctrl.init();
    ctrl.selectTab(4);
    await tester.pump(const Duration(milliseconds: 350));

    // Open Avatar Manager Sheet at top of Profile -> verify 40 presets & pick preset:05 -> verify locked remove-first state
    await tester.tap(find.text('انتخاب یا آپلود عکس پروفایل'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 450));
    expect(find.text('۴۰ تصویر پیش‌فرض پروفایل'), findsOneWidget);
    await _captureBoundary(tester, rootKey, '../.visual_checks/23_avatar_picker_40.png');

    await ctrl.setPresetAvatar('preset:05');
    await tester.pump(const Duration(milliseconds: 350));
    expect(find.text('حذف عکس پروفایل'), findsOneWidget);
    expect(find.textContaining('ابتدا روی «حذف عکس پروفایل» بزنید'), findsOneWidget);
    await _captureBoundary(tester, rootKey, '../.visual_checks/24_avatar_remove_first.png');

    // Close the bottom sheet so we can inspect Profile top & bottom
    await tester.tap(find.byIcon(Icons.close_rounded));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));

    // Scroll down to bottom Connected Account card and verify Google + Email + Logout ONLY
    await tester.drag(find.byType(ListView).first, const Offset(0, -520));
    await tester.pump(const Duration(milliseconds: 350));
    expect(find.text('حساب متصل'), findsOneWidget);
    expect(find.text('متصل به حساب گوگل'), findsOneWidget);
    expect(find.text('sara.poland@gmail.com'), findsOneWidget);
    expect(find.text('خروج از حساب'), findsOneWidget);
    expect(find.textContaining('همگام‌سازی سرور Go'), findsNothing);
    await _captureBoundary(tester, rootKey, '../.visual_checks/22_profile_connected.png');
  });

  testWidgets('Render showcase of all 40 default profile avatars', (tester) async {
    tester.view.physicalSize = const Size(980, 740);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final gridKey = GlobalKey();
    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: PolandTheme.light(),
        home: Directionality(
          textDirection: TextDirection.rtl,
          child: RepaintBoundary(
            key: gridKey,
            child: Scaffold(
              backgroundColor: const Color(0xFFF6F8F5),
              body: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  children: [
                    const Text(
                      '۴۰ تصویر پیش‌فرض پروفایل پولند (بک‌گراندها و چهره‌های متفاوت)',
                      style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900),
                    ),
                    const SizedBox(height: 16),
                    Expanded(
                      child: GridView.builder(
                        itemCount: ProfileAvatarCatalog.presets.length,
                        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 8,
                          mainAxisSpacing: 14,
                          crossAxisSpacing: 14,
                        ),
                        itemBuilder: (_, idx) => Center(
                          child: PolandProfileAvatar(
                            avatarUrl: ProfileAvatarCatalog.presets[idx].id,
                            size: 86,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));
    await _captureBoundary(tester, gridKey, '../.visual_checks/18_all_40_avatars.png');
  });
}
