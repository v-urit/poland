import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:poland/data/curriculum/cefr_vocab_bank_repository.dart';
import 'package:poland/data/curriculum/curriculum_repository.dart';
import 'package:poland/data/curriculum/exponential_review_engine.dart';
import 'package:poland/data/curriculum/persian_pronunciation_engine.dart';
import 'package:poland/data/local/app_preferences.dart';
import 'package:poland/data/local/poland_database.dart';
import 'package:poland/data/local/poland_entities.dart';
import 'package:poland/data/models/models.dart';
import 'package:poland/main.dart';
import 'package:poland/system/audio_feedback_manager.dart';
import 'package:poland/system/audio_pack_downloader.dart';
import 'package:poland/ui/components/animated_poland_panda.dart';
import 'package:poland/ui/components/cefr_vocab_bank_screen.dart';
import 'package:poland/ui/components/language_review_hub.dart';
import 'package:poland/ui/components/league_trophy_badge.dart';
import 'package:poland/ui/components/poland_loading_views.dart';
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
    tester.view.physicalSize = const Size(1240, 1360);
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
              backgroundColor: const Color(0xFFFAFAFA),
              body: Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
                  children: [
                    const Text(
                      'حالت‌های انیمیشنی اُرا — حالت روشن (۲۴ حالت)',
                      style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900),
                    ),
                    const SizedBox(height: 14),
                    Wrap(
                      spacing: 14,
                      runSpacing: 14,
                      alignment: WrapAlignment.center,
                      children: [
                        for (final mood in PandaMood.values)
                          Container(
                            width: 210,
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(color: const Color(0xFFE4E4E7)),
                            ),
                            child: Column(
                              children: [
                                AnimatedPolandPanda(mood: mood, size: 122),
                                const SizedBox(height: 6),
                                Text(
                                  mood.descriptionFa,
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w800,
                                    fontSize: 12.5,
                                    color: Color(0xFF18181B),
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

    final oraDarkKey = GlobalKey();
    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: PolandTheme.dark(),
        home: Directionality(
          textDirection: TextDirection.rtl,
          child: RepaintBoundary(
            key: oraDarkKey,
            child: Scaffold(
              backgroundColor: const Color(0xFF09090B),
              body: Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
                  children: [
                    const Text(
                      'حالت‌های انیمیشنی اُرا — حالت تاریک (۲۴ حالت)',
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w900,
                        color: Color(0xFFFAFAFA),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Wrap(
                      spacing: 14,
                      runSpacing: 14,
                      alignment: WrapAlignment.center,
                      children: [
                        for (final mood in PandaMood.values)
                          Container(
                            width: 210,
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                            decoration: BoxDecoration(
                              color: const Color(0xFF18181B),
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(color: const Color(0xFF27272A)),
                            ),
                            child: Column(
                              children: [
                                AnimatedPolandPanda(mood: mood, size: 122),
                                const SizedBox(height: 6),
                                Text(
                                  mood.descriptionFa,
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w800,
                                    fontSize: 12.5,
                                    color: Color(0xFFFAFAFA),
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
    await _captureBoundary(tester, oraDarkKey, '../.visual_checks/01b_all_7_ora_dark.png');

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
                      'جام‌های سه‌بعدی لیگ مِسترا',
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
    expect(find.text('مِسترا'), findsWidgets);
    await _captureBoundary(tester, rootKey, '../.visual_checks/03_splash.png');

    // 2. Let splash timer (2200ms) + fade (550ms) finish -> Mandatory AuthScreen (no guest bypass)
    await tester.pump(const Duration(milliseconds: 2400));
    await tester.pump(const Duration(milliseconds: 650));
    expect(find.textContaining('مهمان'), findsNothing);
    expect(find.text('ورود و ثبت‌نام با شماره موبایل'), findsOneWidget);
    await _captureBoundary(tester, rootKey, '../.visual_checks/04_auth.png');

    // 3. Activate authenticated session -> LearnPathScreen
    await AppPreferences.instance.saveAuthSession(
      token: 'test_active_session_token',
      username: 'u_demo',
      userId: 'u_demo',
      phone: '09123456789',
      authProvider: 'phone',
    );
    final authCtrl = tester.element(find.byType(PolandApp)).read<PolandController>();
    await authCtrl.init();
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

    await tester.tap(find.byKey(const Key('expandable_tab_profile_orb')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.textContaining('آیکون پویا'), findsNothing);
    await _captureBoundary(tester, rootKey, '../.visual_checks/09_profile.png');

    // Switch directly to Chat via the Chat orb beside Profile (1 single tap!)
    await tester.tap(find.byKey(const Key('expandable_tab_chat_orb')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('هیچ گفتگویی ایجاد نشده'), findsOneWidget);
    await _captureBoundary(tester, rootKey, '../.visual_checks/10_coach_empty.png');

    // Verify BYOK API settings are completely removed and managed daily quota is displayed
    expect(find.text('تنظیمات API و مدل'), findsNothing);
    expect(find.textContaining('کلید API اختصاصی'), findsNothing);
    expect(find.textContaining('سهمیه امروز: 10 از 10 پیام'), findsOneWidget);

    await tester.tap(find.textContaining('شروع گفتگوی جدید'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('تحلیل عمیق‌تر: خاموش'), findsOneWidget);
    await tester.tap(find.text('تحلیل عمیق‌تر: خاموش'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('تحلیل عمیق‌تر: روشن'), findsOneWidget);
    await _captureBoundary(tester, rootKey, '../.visual_checks/12_coach_chat.png');

    // Open Curriculum Context Sidebar -> verify Select All units + inline Unit 1 lessons tree
    await tester.tap(find.text('مسیر درسی'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('مسیر درسی گفتگو'), findsOneWidget);
    expect(find.textContaining('انتخاب همه یونیت‌ها'), findsOneWidget);
    expect(find.textContaining('انتخاب همه درس‌های یونیت 1'), findsOneWidget);
    await _captureBoundary(tester, rootKey, '../.visual_checks/13_coach_sidebar.png');

    // Close sidebar, return to primary tabs via the collapsed orb, then tap Learn tab
    Navigator.of(tester.element(find.text('مسیر درسی گفتگو'))).pop();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.byKey(const Key('expandable_tab_collapse_btn')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 550));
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
    expect(find.text('چیدن حروف'), findsOneWidget);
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
    await tester.pump(const Duration(seconds: 5));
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
                      '۴۰ تصویر پیش‌فرض پروفایل مِسترا (بک‌گراندها و چهره‌های متفاوت)',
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

  testWidgets('LanguagePackDownloadScreen shows live LTR linear progress and auto-dismisses at 100%',
      (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final esCourse = CurriculumRepository.getCourse('es');
    var dismissed = false;
    final key = GlobalKey();

    AudioFeedbackManager.instance.levelPacksNotifier.value = {
      'es:a1': const LevelPackProgress(
        courseId: 'es',
        levelCode: 'a1',
        phase: PackDownloadPhase.resuming,
        downloadedBytes: 917504,
        totalPackBytes: 1576960,
        resumedFromBytes: 688128,
        totalClips: 104,
      ),
    };

    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: PolandTheme.light(),
        home: Directionality(
          textDirection: TextDirection.rtl,
          child: RepaintBoundary(
            key: key,
            child: LanguagePackDownloadScreen(
              course: esCourse,
              level: CourseLevel.basic,
              onDismiss: () => dismissed = true,
              onRetry: () {},
            ),
          ),
        ),
      ),
    );

    await tester.pump(const Duration(milliseconds: 450));
    expect(find.textContaining('سطح A1'), findsOneWidget);
    expect(find.textContaining('ادامه دانلود از ٪۴۴'), findsOneWidget);
    expect(find.textContaining('٪۵۱'), findsOneWidget);

    // Guarantee ZERO vertical layout bounce across animation frames
    final baselineY = tester.getTopLeft(find.byType(LtrLinearProgressBar)).dy;
    for (final stepMs in [120, 240, 360, 480]) {
      await tester.pump(Duration(milliseconds: stepMs));
      final currentY = tester.getTopLeft(find.byType(LtrLinearProgressBar)).dy;
      expect(
        currentY,
        equals(baselineY),
        reason: 'Download screen must not shift vertically during animation (+${stepMs}ms)',
      );
    }

    // Verify LtrLinearProgressBar enforces strict TextDirection.ltr inside RTL app
    final barDir = tester.widget<Directionality>(
      find.descendant(
        of: find.byType(LtrLinearProgressBar),
        matching: find.byType(Directionality),
      ),
    );
    expect(barDir.textDirection, TextDirection.ltr);

    await _captureBoundary(tester, key, '../.visual_checks/19_language_download_loading.png');

    // Complete download & local unpacking -> switches to 100% and auto-dismisses
    AudioFeedbackManager.instance.levelPacksNotifier.value = {
      'es:a1': const LevelPackProgress(
        courseId: 'es',
        levelCode: 'a1',
        phase: PackDownloadPhase.complete,
        downloadedBytes: 1576960,
        totalPackBytes: 1576960,
        unpackedClips: 104,
        totalClips: 104,
      ),
    };
    await tester.pump(const Duration(milliseconds: 250));
    expect(find.textContaining('٪۱۰۰'), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 700));
    expect(dismissed, isTrue);

    AudioFeedbackManager.instance.levelPacksNotifier.value = {};
  });

  testWidgets('Render & verify LanguageReviewHubScreen (Overview + Learned Vocab) and CefrVocabBankScreen (1,000 EN A1 words)',
      (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await PolandDatabase.instance.wipeAllUserData();
    SharedPreferences.setMockInitialValues({'onboarding_done': true});

    final ctrl = PolandController();
    await ctrl.init();
    final today = ctrl.todayEpochDay;

    // Seed realistic multi-stage English review schedules (due today, upcoming, golden)
    await PolandDatabase.instance.upsertReviewSchedules([
      ReviewWordScheduleEntity(
        wordKey: 'en_hello',
        courseId: 'en',
        cefrLevel: 'a1',
        targetText: 'hello',
        meaningFa: 'سلام',
        pronunciationFa: 'هِلو',
        grammarTipFa: 'Hello, how are you today? — سلام، امروز حالت چطور است؟',
        sourceLessonId: 'en_u1_l1',
        sourceLessonTitleFa: 'درس ۱: سلام و آشنایی',
        intervalDays: 2,
        learnedEpochDay: today - 2,
        lastReviewedEpochDay: today - 2,
        dueDateEpochDay: today,
      ),
      ReviewWordScheduleEntity(
        wordKey: 'en_water',
        courseId: 'en',
        cefrLevel: 'a1',
        targetText: 'water',
        meaningFa: 'آب',
        pronunciationFa: 'واتِر',
        grammarTipFa: 'Drink plenty of water. — آب فراوان بنوش.',
        sourceLessonId: 'en_u1_l1',
        sourceLessonTitleFa: 'درس ۱: سلام و آشنایی',
        intervalDays: 4,
        learnedEpochDay: today - 6,
        lastReviewedEpochDay: today - 4,
        dueDateEpochDay: today,
      ),
      ReviewWordScheduleEntity(
        wordKey: 'en_book',
        courseId: 'en',
        cefrLevel: 'a1',
        targetText: 'book',
        meaningFa: 'کتاب',
        pronunciationFa: 'بوک',
        sourceLessonId: 'en_u1_l2',
        sourceLessonTitleFa: 'درس ۲: مدرسه و کتاب',
        intervalDays: 16,
        learnedEpochDay: today - 30,
        lastReviewedEpochDay: today - 4,
        dueDateEpochDay: today + 12,
      ),
      ReviewWordScheduleEntity(
        wordKey: 'en_family',
        courseId: 'en',
        cefrLevel: 'a1',
        targetText: 'family',
        meaningFa: 'خانواده',
        pronunciationFa: 'فَمِلی',
        sourceLessonId: 'en_u1_l1',
        sourceLessonTitleFa: 'درس ۱: سلام و آشنایی',
        intervalDays: 256,
        learnedEpochDay: today - 520,
        lastReviewedEpochDay: today - 1,
        dueDateEpochDay: today - 1,
        isGolden: true,
        reviewCount: 9,
      ),
    ]);
    await ctrl.init();

    // 1. Capture Language Review Hub — Tab 1 (Overview / Today's Due Lessons)
    final hubKey = GlobalKey();
    await tester.pumpWidget(
      ChangeNotifierProvider<PolandController>.value(
        value: ctrl,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: PolandTheme.light(),
          home: RepaintBoundary(
            key: hubKey,
            child: const LanguageReviewHubScreen(courseId: 'en', initialTab: 0),
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 350));
    expect(find.textContaining('تمرین امروز آماده است!'), findsOneWidget);
    expect(find.textContaining('شروع تمرین امروز (2 واژه)'), findsOneWidget);
    expect(find.textContaining('درس ۱: سلام و آشنایی'), findsOneWidget);
    await _captureBoundary(tester, hubKey, '../.visual_checks/25_review_hub_overview.png');

    // 2. Switch to Tab 2 (All Learned Words so far) & capture
    await tester.tap(find.textContaining('واژگان (4)'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('hello'), findsOneWidget);
    expect(find.text('family'), findsOneWidget);
    expect(find.textContaining('طلایی'), findsWidgets);
    await _captureBoundary(tester, hubKey, '../.visual_checks/26_review_hub_vocab.png');

    // 3. Seed & render CEFR Vocabulary Bank (English A1 — 1,000 Authentic Words)
    final a1Entries = CefrVocabBankRepository.parseShardJson(
      File('assets/vocab/en/a1.json').readAsStringSync(),
      courseId: 'en',
      levelCode: 'a1',
    );
    CefrVocabBankRepository.seedCacheForTest('en', CourseLevel.basic, a1Entries);

    final bankKey = GlobalKey();
    await tester.pumpWidget(
      ChangeNotifierProvider<PolandController>.value(
        value: ctrl,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: PolandTheme.light(),
          home: RepaintBoundary(
            key: bankKey,
            child: CefrVocabBankScreen(
              course: CurriculumRepository.getCourse('en'),
              level: CourseLevel.basic,
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    expect(find.textContaining('1000 واژه استاندارد سطح A1'), findsOneWidget);
    expect(find.textContaining('واژه جدید به مرور من'), findsNothing);
    expect(find.text('افزودن به مرور'), findsWidgets);
    await _captureBoundary(tester, bankKey, '../.visual_checks/27_en_a1_vocab_bank.png');

    // Tap individual Add to Review on a single A1 word and verify review count increases by 1!
    final beforeCount = ctrl.reviewSchedulesForCourse('en').length;
    await tester.tap(find.text('افزودن به مرور').first);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    expect(ctrl.reviewSchedulesForCourse('en').length, equals(beforeCount + 1));

    // 4. Seed & render CEFR Vocabulary Bank (Phase 2: English A2 — 1,000 Authentic Words)
    final a2Entries = CefrVocabBankRepository.parseShardJson(
      File('assets/vocab/en/a2.json').readAsStringSync(),
      courseId: 'en',
      levelCode: 'a2',
    );
    CefrVocabBankRepository.seedCacheForTest('en', CourseLevel.elementary, a2Entries);

    final a2BankKey = GlobalKey();
    await tester.pumpWidget(
      ChangeNotifierProvider<PolandController>.value(
        value: ctrl,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: PolandTheme.light(),
          home: RepaintBoundary(
            key: a2BankKey,
            child: CefrVocabBankScreen(
              course: CurriculumRepository.getCourse('en'),
              level: CourseLevel.elementary,
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    expect(find.textContaining('بانک واژگان انگلیسی · A2'), findsOneWidget);
    expect(find.textContaining('1000 واژه استاندارد سطح A2'), findsOneWidget);
    expect(find.textContaining('واژه جدید به مرور من'), findsNothing);
    expect(find.text('افزودن به مرور'), findsWidgets);
    await _captureBoundary(tester, a2BankKey, '../.visual_checks/28_en_a2_vocab_bank.png');

    // Enroll a single A2 word directly into exponential spaced-repetition review!
    final beforeA2Count = ctrl.reviewSchedulesForCourse('en').length;
    await tester.tap(find.text('افزودن به مرور').first);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    expect(ctrl.reviewSchedulesForCourse('en').length, equals(beforeA2Count + 1));

    // 5. Seed & render CEFR Vocabulary Bank (Phase 3: English B1 — 2,000 Authentic Words)
    final b1Entries = CefrVocabBankRepository.parseShardJson(
      File('assets/vocab/en/b1.json').readAsStringSync(),
      courseId: 'en',
      levelCode: 'b1',
    );
    CefrVocabBankRepository.seedCacheForTest('en', CourseLevel.intermediate, b1Entries);

    final b1BankKey = GlobalKey();
    await tester.pumpWidget(
      ChangeNotifierProvider<PolandController>.value(
        value: ctrl,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: PolandTheme.light(),
          home: RepaintBoundary(
            key: b1BankKey,
            child: CefrVocabBankScreen(
              course: CurriculumRepository.getCourse('en'),
              level: CourseLevel.intermediate,
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    expect(find.textContaining('بانک واژگان انگلیسی · B1'), findsOneWidget);
    expect(find.textContaining('2000 واژه استاندارد سطح B1'), findsOneWidget);
    expect(find.text('افزودن به مرور'), findsWidgets);
    await _captureBoundary(tester, b1BankKey, '../.visual_checks/29_en_b1_vocab_bank.png');

    final beforeB1Count = ctrl.reviewSchedulesForCourse('en').length;
    await tester.tap(find.text('افزودن به مرور').first);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    expect(ctrl.reviewSchedulesForCourse('en').length, equals(beforeB1Count + 1));

    // 6. Seed & render CEFR Vocabulary Bank (Phase 4: English B2 — 2,000 Authentic Words)
    final b2Entries = CefrVocabBankRepository.parseShardJson(
      File('assets/vocab/en/b2.json').readAsStringSync(),
      courseId: 'en',
      levelCode: 'b2',
    );
    CefrVocabBankRepository.seedCacheForTest('en', CourseLevel.upperIntermediate, b2Entries);

    final b2BankKey = GlobalKey();
    await tester.pumpWidget(
      ChangeNotifierProvider<PolandController>.value(
        value: ctrl,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: PolandTheme.light(),
          home: RepaintBoundary(
            key: b2BankKey,
            child: CefrVocabBankScreen(
              course: CurriculumRepository.getCourse('en'),
              level: CourseLevel.upperIntermediate,
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    expect(find.textContaining('بانک واژگان انگلیسی · B2'), findsOneWidget);
    expect(find.textContaining('2000 واژه استاندارد سطح B2'), findsOneWidget);
    expect(find.text('افزودن به مرور'), findsWidgets);
    await _captureBoundary(tester, b2BankKey, '../.visual_checks/30_en_b2_vocab_bank.png');

    final beforeB2Count = ctrl.reviewSchedulesForCourse('en').length;
    await tester.tap(find.text('افزودن به مرور').first);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    expect(ctrl.reviewSchedulesForCourse('en').length, equals(beforeB2Count + 1));

    // 7. Seed & render CEFR Vocabulary Bank (Phase 5: English C1 — 4,000 Authentic Words)
    final c1Entries = CefrVocabBankRepository.parseShardJson(
      File('assets/vocab/en/c1.json').readAsStringSync(),
      courseId: 'en',
      levelCode: 'c1',
    );
    CefrVocabBankRepository.seedCacheForTest('en', CourseLevel.advanced, c1Entries);

    final c1BankKey = GlobalKey();
    await tester.pumpWidget(
      ChangeNotifierProvider<PolandController>.value(
        value: ctrl,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: PolandTheme.light(),
          home: RepaintBoundary(
            key: c1BankKey,
            child: CefrVocabBankScreen(
              course: CurriculumRepository.getCourse('en'),
              level: CourseLevel.advanced,
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    expect(find.textContaining('بانک واژگان انگلیسی · C1'), findsOneWidget);
    expect(find.textContaining('4000 واژه استاندارد سطح C1'), findsOneWidget);
    expect(find.text('افزودن به مرور'), findsWidgets);
    await _captureBoundary(tester, c1BankKey, '../.visual_checks/31_en_c1_vocab_bank.png');

    final beforeC1Count = ctrl.reviewSchedulesForCourse('en').length;
    await tester.tap(find.text('افزودن به مرور').first);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    expect(ctrl.reviewSchedulesForCourse('en').length, equals(beforeC1Count + 1));

    // 8. Seed & render CEFR Vocabulary Bank (Phase 6: English C2 — 6,000 Authentic Words · Cambridge CPE)
    final c2Entries = CefrVocabBankRepository.parseShardJson(
      File('assets/vocab/en/c2.json').readAsStringSync(),
      courseId: 'en',
      levelCode: 'c2',
    );
    CefrVocabBankRepository.seedCacheForTest('en', CourseLevel.mastery, c2Entries);

    final c2BankKey = GlobalKey();
    await tester.pumpWidget(
      ChangeNotifierProvider<PolandController>.value(
        value: ctrl,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: PolandTheme.light(),
          home: RepaintBoundary(
            key: c2BankKey,
            child: CefrVocabBankScreen(
              course: CurriculumRepository.getCourse('en'),
              level: CourseLevel.mastery,
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    expect(find.textContaining('بانک واژگان انگلیسی · C2'), findsOneWidget);
    expect(find.textContaining('6000 واژه استاندارد سطح C2'), findsOneWidget);
    expect(find.textContaining('Cambridge CPE'), findsOneWidget);
    expect(find.text('افزودن به مرور'), findsWidgets);
    await _captureBoundary(tester, c2BankKey, '../.visual_checks/32_en_c2_vocab_bank.png');

    final beforeC2Count = ctrl.reviewSchedulesForCourse('en').length;
    await tester.tap(find.text('افزودن به مرور').first);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    expect(ctrl.reviewSchedulesForCourse('en').length, equals(beforeC2Count + 1));

    // 9. Seed & render CEFR Vocabulary Bank (Spanish DELE A2 — 800 Authentic Words · Instituto Cervantes)
    final esA2Entries = CefrVocabBankRepository.parseShardJson(
      File('assets/vocab/es/a2.json').readAsStringSync(),
      courseId: 'es',
      levelCode: 'a2',
    );
    CefrVocabBankRepository.seedCacheForTest('es', CourseLevel.elementary, esA2Entries);

    final esA2BankKey = GlobalKey();
    await tester.pumpWidget(
      ChangeNotifierProvider<PolandController>.value(
        value: ctrl,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: PolandTheme.light(),
          home: RepaintBoundary(
            key: esA2BankKey,
            child: CefrVocabBankScreen(
              course: CurriculumRepository.getCourse('es'),
              level: CourseLevel.elementary,
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    expect(find.textContaining('بانک واژگان اسپانیایی · A2'), findsOneWidget);
    expect(find.textContaining('800 واژه استاندارد سطح A2'), findsOneWidget);
    expect(find.textContaining('Instituto Cervantes'), findsOneWidget);
    expect(find.text('افزودن به مرور'), findsWidgets);
    await _captureBoundary(tester, esA2BankKey, '../.visual_checks/33_es_a2_vocab_bank.png');

    final beforeEsCount = ctrl.reviewSchedulesForCourse('es').length;
    await tester.tap(find.text('افزودن به مرور').first);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    expect(ctrl.reviewSchedulesForCourse('es').length, equals(beforeEsCount + 1));

    // 10. Seed & render CEFR Vocabulary Bank (Spanish DELE B1 — 1,500 Authentic Words · Instituto Cervantes)
    final esB1Entries = CefrVocabBankRepository.parseShardJson(
      File('assets/vocab/es/b1.json').readAsStringSync(),
      courseId: 'es',
      levelCode: 'b1',
    );
    CefrVocabBankRepository.seedCacheForTest('es', CourseLevel.intermediate, esB1Entries);

    final esB1BankKey = GlobalKey();
    await tester.pumpWidget(
      ChangeNotifierProvider<PolandController>.value(
        value: ctrl,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: PolandTheme.light(),
          home: RepaintBoundary(
            key: esB1BankKey,
            child: CefrVocabBankScreen(
              course: CurriculumRepository.getCourse('es'),
              level: CourseLevel.intermediate,
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    expect(find.textContaining('بانک واژگان اسپانیایی · B1'), findsOneWidget);
    expect(find.textContaining('1500 واژه استاندارد سطح B1'), findsOneWidget);
    expect(find.textContaining('Instituto Cervantes'), findsOneWidget);
    expect(find.text('افزودن به مرور'), findsWidgets);
    await _captureBoundary(tester, esB1BankKey, '../.visual_checks/34_es_b1_vocab_bank.png');

    final beforeEsB1Count = ctrl.reviewSchedulesForCourse('es').length;
    await tester.tap(find.text('افزودن به مرور').first);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    expect(ctrl.reviewSchedulesForCourse('es').length, equals(beforeEsB1Count + 1));

    // 11. Seed & render CEFR Vocabulary Bank (Spanish DELE B2 — 2,000 Authentic Words · Instituto Cervantes)
    final esB2Entries = CefrVocabBankRepository.parseShardJson(
      File('assets/vocab/es/b2.json').readAsStringSync(),
      courseId: 'es',
      levelCode: 'b2',
    );
    CefrVocabBankRepository.seedCacheForTest('es', CourseLevel.upperIntermediate, esB2Entries);

    final esB2BankKey = GlobalKey();
    await tester.pumpWidget(
      ChangeNotifierProvider<PolandController>.value(
        value: ctrl,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: PolandTheme.light(),
          home: RepaintBoundary(
            key: esB2BankKey,
            child: CefrVocabBankScreen(
              course: CurriculumRepository.getCourse('es'),
              level: CourseLevel.upperIntermediate,
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    expect(find.textContaining('بانک واژگان اسپانیایی · B2'), findsOneWidget);
    expect(find.textContaining('2000 واژه استاندارد سطح B2'), findsOneWidget);
    expect(find.textContaining('Instituto Cervantes'), findsOneWidget);
    expect(find.text('افزودن به مرور'), findsWidgets);
    await _captureBoundary(tester, esB2BankKey, '../.visual_checks/35_es_b2_vocab_bank.png');

    final beforeEsB2Count = ctrl.reviewSchedulesForCourse('es').length;
    await tester.tap(find.text('افزودن به مرور').first);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    expect(ctrl.reviewSchedulesForCourse('es').length, equals(beforeEsB2Count + 1));

    // 12. Seed & render CEFR Vocabulary Bank (Spanish DELE C1 — 4,000 Authentic Words · Instituto Cervantes)
    final esC1Entries = CefrVocabBankRepository.parseShardJson(
      File('assets/vocab/es/c1.json').readAsStringSync(),
      courseId: 'es',
      levelCode: 'c1',
    );
    CefrVocabBankRepository.seedCacheForTest('es', CourseLevel.advanced, esC1Entries);

    final esC1BankKey = GlobalKey();
    await tester.pumpWidget(
      ChangeNotifierProvider<PolandController>.value(
        value: ctrl,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: PolandTheme.light(),
          home: RepaintBoundary(
            key: esC1BankKey,
            child: CefrVocabBankScreen(
              course: CurriculumRepository.getCourse('es'),
              level: CourseLevel.advanced,
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    expect(find.textContaining('بانک واژگان اسپانیایی · C1'), findsOneWidget);
    expect(find.textContaining('4000 واژه استاندارد سطح C1'), findsOneWidget);
    expect(find.textContaining('Instituto Cervantes'), findsOneWidget);
    expect(find.text('افزودن به مرور'), findsWidgets);
    await _captureBoundary(tester, esC1BankKey, '../.visual_checks/36_es_c1_vocab_bank.png');

    final beforeEsC1Count = ctrl.reviewSchedulesForCourse('es').length;
    await tester.tap(find.text('افزودن به مرور').first);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    expect(ctrl.reviewSchedulesForCourse('es').length, equals(beforeEsC1Count + 1));

    // 13. Seed & render CEFR Vocabulary Bank (Spanish DELE C2 — 6,000 Authentic Words · Instituto Cervantes)
    final esC2Entries = CefrVocabBankRepository.parseShardJson(
      File('assets/vocab/es/c2.json').readAsStringSync(),
      courseId: 'es',
      levelCode: 'c2',
    );
    CefrVocabBankRepository.seedCacheForTest('es', CourseLevel.mastery, esC2Entries);

    final esC2BankKey = GlobalKey();
    await tester.pumpWidget(
      ChangeNotifierProvider<PolandController>.value(
        value: ctrl,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: PolandTheme.light(),
          home: RepaintBoundary(
            key: esC2BankKey,
            child: CefrVocabBankScreen(
              course: CurriculumRepository.getCourse('es'),
              level: CourseLevel.mastery,
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    expect(find.textContaining('بانک واژگان اسپانیایی · C2'), findsOneWidget);
    expect(find.textContaining('6000 واژه استاندارد سطح C2'), findsOneWidget);
    expect(find.textContaining('Instituto Cervantes'), findsOneWidget);
    expect(find.text('افزودن به مرور'), findsWidgets);
    await _captureBoundary(tester, esC2BankKey, '../.visual_checks/37_es_c2_vocab_bank.png');

    final beforeEsC2Count = ctrl.reviewSchedulesForCourse('es').length;
    await tester.tap(find.text('افزودن به مرور').first);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    expect(ctrl.reviewSchedulesForCourse('es').length, equals(beforeEsC2Count + 1));

    // 14. Seed & render CEFR Vocabulary Bank (German Goethe A1 — 650 Authentic Words · Goethe-Institut)
    final deA1Entries = CefrVocabBankRepository.parseShardJson(
      File('assets/vocab/de/a1.json').readAsStringSync(),
      courseId: 'de',
      levelCode: 'a1',
    );
    CefrVocabBankRepository.seedCacheForTest('de', CourseLevel.basic, deA1Entries);

    final deA1BankKey = GlobalKey();
    await tester.pumpWidget(
      ChangeNotifierProvider<PolandController>.value(
        value: ctrl,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: PolandTheme.light(),
          home: RepaintBoundary(
            key: deA1BankKey,
            child: CefrVocabBankScreen(
              course: CurriculumRepository.getCourse('de'),
              level: CourseLevel.basic,
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    expect(find.textContaining('بانک واژگان آلمانی · A1'), findsOneWidget);
    expect(find.textContaining('650 واژه استاندارد سطح A1'), findsOneWidget);
    expect(find.textContaining('Goethe-Institut'), findsOneWidget);
    expect(find.text('افزودن به مرور'), findsWidgets);
    await _captureBoundary(tester, deA1BankKey, '../.visual_checks/38_de_a1_vocab_bank.png');

    final beforeDeA1Count = ctrl.reviewSchedulesForCourse('de').length;
    await tester.tap(find.text('افزودن به مرور').first);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    expect(ctrl.reviewSchedulesForCourse('de').length, equals(beforeDeA1Count + 1));

    // 15. Seed & render CEFR Vocabulary Bank (German Goethe A2 — 650 Authentic Words · Goethe-Institut)
    final deA2Entries = CefrVocabBankRepository.parseShardJson(
      File('assets/vocab/de/a2.json').readAsStringSync(),
      courseId: 'de',
      levelCode: 'a2',
    );
    CefrVocabBankRepository.seedCacheForTest('de', CourseLevel.elementary, deA2Entries);

    final deA2BankKey = GlobalKey();
    await tester.pumpWidget(
      ChangeNotifierProvider<PolandController>.value(
        value: ctrl,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: PolandTheme.light(),
          home: RepaintBoundary(
            key: deA2BankKey,
            child: CefrVocabBankScreen(
              course: CurriculumRepository.getCourse('de'),
              level: CourseLevel.elementary,
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    expect(find.textContaining('بانک واژگان آلمانی · A2'), findsOneWidget);
    expect(find.textContaining('650 واژه استاندارد سطح A2'), findsOneWidget);
    expect(find.textContaining('Goethe-Institut'), findsOneWidget);
    expect(find.text('افزودن به مرور'), findsWidgets);
    await _captureBoundary(tester, deA2BankKey, '../.visual_checks/39_de_a2_vocab_bank.png');

    final beforeDeA2Count = ctrl.reviewSchedulesForCourse('de').length;
    await tester.tap(find.text('افزودن به مرور').first);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    expect(ctrl.reviewSchedulesForCourse('de').length, equals(beforeDeA2Count + 1));

    // 16. Seed & render CEFR Vocabulary Bank (German Goethe B1 — 1,100 Authentic Words · Goethe-Institut)
    final deB1Entries = CefrVocabBankRepository.parseShardJson(
      File('assets/vocab/de/b1.json').readAsStringSync(),
      courseId: 'de',
      levelCode: 'b1',
    );
    CefrVocabBankRepository.seedCacheForTest('de', CourseLevel.intermediate, deB1Entries);

    final deB1BankKey = GlobalKey();
    await tester.pumpWidget(
      ChangeNotifierProvider<PolandController>.value(
        value: ctrl,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: PolandTheme.light(),
          home: RepaintBoundary(
            key: deB1BankKey,
            child: CefrVocabBankScreen(
              course: CurriculumRepository.getCourse('de'),
              level: CourseLevel.intermediate,
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    expect(find.textContaining('بانک واژگان آلمانی · B1'), findsOneWidget);
    expect(find.textContaining('1100 واژه استاندارد سطح B1'), findsOneWidget);
    expect(find.textContaining('Goethe-Institut'), findsOneWidget);
    expect(find.text('افزودن به مرور'), findsWidgets);
    await _captureBoundary(tester, deB1BankKey, '../.visual_checks/40_de_b1_vocab_bank.png');

    final beforeDeB1Count = ctrl.reviewSchedulesForCourse('de').length;
    await tester.tap(find.text('افزودن به مرور').first);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    expect(ctrl.reviewSchedulesForCourse('de').length, equals(beforeDeB1Count + 1));

    // 17. Seed & render CEFR Vocabulary Bank (German Goethe B2 — 2,600 Authentic Words · Goethe-Institut)
    final deB2Entries = CefrVocabBankRepository.parseShardJson(
      File('assets/vocab/de/b2.json').readAsStringSync(),
      courseId: 'de',
      levelCode: 'b2',
    );
    CefrVocabBankRepository.seedCacheForTest('de', CourseLevel.upperIntermediate, deB2Entries);

    final deB2BankKey = GlobalKey();
    await tester.pumpWidget(
      ChangeNotifierProvider<PolandController>.value(
        value: ctrl,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: PolandTheme.light(),
          home: RepaintBoundary(
            key: deB2BankKey,
            child: CefrVocabBankScreen(
              course: CurriculumRepository.getCourse('de'),
              level: CourseLevel.upperIntermediate,
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    expect(find.textContaining('بانک واژگان آلمانی · B2'), findsOneWidget);
    expect(find.textContaining('2600 واژه استاندارد سطح B2'), findsOneWidget);
    expect(find.textContaining('Goethe-Institut'), findsOneWidget);
    expect(find.text('افزودن به مرور'), findsWidgets);
    await _captureBoundary(tester, deB2BankKey, '../.visual_checks/41_de_b2_vocab_bank.png');

    final beforeDeB2Count = ctrl.reviewSchedulesForCourse('de').length;
    await tester.tap(find.text('افزودن به مرور').first);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    expect(ctrl.reviewSchedulesForCourse('de').length, equals(beforeDeB2Count + 1));

    // 18. Seed & render CEFR Vocabulary Bank (German Goethe C1 — 3,500 Authentic Words · Goethe-Institut)
    final deC1Entries = CefrVocabBankRepository.parseShardJson(
      File('assets/vocab/de/c1.json').readAsStringSync(),
      courseId: 'de',
      levelCode: 'c1',
    );
    CefrVocabBankRepository.seedCacheForTest('de', CourseLevel.advanced, deC1Entries);

    final deC1BankKey = GlobalKey();
    await tester.pumpWidget(
      ChangeNotifierProvider<PolandController>.value(
        value: ctrl,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: PolandTheme.light(),
          home: RepaintBoundary(
            key: deC1BankKey,
            child: CefrVocabBankScreen(
              course: CurriculumRepository.getCourse('de'),
              level: CourseLevel.advanced,
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    expect(find.textContaining('بانک واژگان آلمانی · C1'), findsOneWidget);
    expect(find.textContaining('3500 واژه استاندارد سطح C1'), findsOneWidget);
    expect(find.textContaining('Goethe-Institut'), findsOneWidget);
    expect(find.text('افزودن به مرور'), findsWidgets);
    await _captureBoundary(tester, deC1BankKey, '../.visual_checks/42_de_c1_vocab_bank.png');

    final beforeDeC1Count = ctrl.reviewSchedulesForCourse('de').length;
    await tester.tap(find.text('افزودن به مرور').first);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    expect(ctrl.reviewSchedulesForCourse('de').length, equals(beforeDeC1Count + 1));
  });
}


