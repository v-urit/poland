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
import 'package:poland/data/local/poland_database.dart';
import 'package:poland/data/models/models.dart';
import 'package:poland/system/audio_feedback_manager.dart';
import 'package:poland/ui/components/animated_poland_panda.dart';
import 'package:poland/ui/components/tactile_components.dart';
import 'package:poland/ui/screens/lesson_screen.dart';
import 'package:poland/ui/theme/poland_theme.dart';
import 'package:poland/viewmodel/poland_controller.dart';

Future<void> _loadFonts() async {
  Future<void> loadFont(String family, String path) async {
    final file = File(path);
    if (!file.existsSync()) return;
    final bytes = await file.readAsBytes();
    final loader = FontLoader(family)..addFont(Future.value(ByteData.sublistView(bytes)));
    await loader.load();
  }

  await loadFont('Vazirmatn', 'assets/fonts/vazirmatn.ttf');
  await loadFont('PlusJakartaSans', 'assets/fonts/plus_jakarta_sans.ttf');
  await loadFont(
    'MaterialIcons',
    '/opt/flutter/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
  );
}

Future<void> _capture(WidgetTester tester, GlobalKey key, String outPath) async {
  await tester.runAsync(() async {
    final boundary = key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final image = await boundary.toImage(pixelRatio: 2.0);
    final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
    image.dispose();
    final file = File(outPath);
    file.parent.createSync(recursive: true);
    file.writeAsBytesSync(byteData!.buffer.asUint8List());
  });
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    PolandDatabase.forceMemoryStore = true;
    AudioFeedbackManager.disableNativeAudioForTest = true;
    SharedPreferences.setMockInitialValues({});
    await _loadFonts();
    await CurriculumRepository.ensureLoaded();
    await PersianPronunciationEngine.ensureLoaded();
  });

  testWidgets(
    'GoldenCelebrationOverlay is responsive with zero overflow across compact, landscape, and desktop',
    (tester) async {
      final viewports = <(String, Size, bool)>[
        ('compact_light', const Size(320, 568), false),
        ('mobile_dark', const Size(390, 844), true),
        ('landscape_light', const Size(667, 375), false),
        ('desktop_dark', const Size(1280, 800), true),
      ];

      for (final (label, size, isDark) in viewports) {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1.0;

        var dismissed = false;
        final captureKey = GlobalKey();
        await tester.pumpWidget(
          RepaintBoundary(
            key: captureKey,
            child: MaterialApp(
              debugShowCheckedModeBanner: false,
              theme: isDark ? PolandTheme.dark() : PolandTheme.light(),
              home: Scaffold(
                body: GoldenCelebrationOverlay(
                  lessonTitleFa: 'سلام و احوال‌پرسی روزمره در سفر و گفت‌وگو',
                  onDismiss: () => dismissed = true,
                ),
              ),
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 520));

        expect(tester.takeException(), isNull, reason: 'No overflow on $label');
        expect(find.text('این درس طلایی شد!'), findsOneWidget);
        expect(find.text('ادامه مسیر'), findsOneWidget);

        final panda = tester.widget<AnimatedPolandPanda>(find.byType(AnimatedPolandPanda));
        expect(panda.mood.isCelebration, isTrue);

        if (label == 'mobile_dark' || label == 'landscape_light') {
          await _capture(tester, captureKey, '../.visual_checks/golden_overlay_$label.png');
        }

        await tester.ensureVisible(find.text('ادامه مسیر'));
        await tester.tap(find.text('ادامه مسیر'));
        await tester.pump(const Duration(milliseconds: 100));
        expect(dismissed, isTrue, reason: 'Dismiss CTA must be tappable on $label');
      }

      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    },
  );

  testWidgets(
    'Lesson victory screen always shows joyful Ora and handles normal & golden completion responsively',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      await PolandDatabase.instance.wipeAllUserData();

      final ctrl = PolandController();
      await ctrl.init();
      addTearDown(ctrl.dispose);

      // Verify victoryPoseSeeds (0..6) produce ALL 7 distinct joyful celebration moods
      final seenMoods = <PandaMood>{};
      for (final seed in [0, 1, 2, 3, 4, 5, 6]) {
        ctrl.activeSession = ActiveLessonSession(
          titleFa: 'احوال‌پرسی پایه',
          subtitleFa: 'مرحله ۱ از ۴ · آشنایی',
          courseId: 'en',
          ttsLanguageTag: 'en-US',
          lessonId: 'en_u1_l1',
          roundNumber: 1,
          exercises: const [],
          currentIndex: 5,
          correctCount: 5,
          victoryPoseSeed: seed,
          finishOutcome: const LessonFinishOutcome(
            xpEarned: 35,
            gemsEarned: 15,
            newCompletionCount: 1,
            justBecameGolden: false,
            streakDays: 3,
          ),
        );

        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;

        final captureKey = GlobalKey();
        await tester.pumpWidget(
          ChangeNotifierProvider<PolandController>.value(
            value: ctrl,
            child: RepaintBoundary(
              key: captureKey,
              child: MaterialApp(
                debugShowCheckedModeBanner: false,
                theme: PolandTheme.light(),
                home: const LessonScreen(),
              ),
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 350));

        expect(tester.takeException(), isNull, reason: 'No overflow for normal seed $seed');
        final panda = tester.widget<AnimatedPolandPanda>(find.byType(AnimatedPolandPanda));
        expect(
          panda.mood.isCelebration,
          isTrue,
          reason: 'Normal lesson completion seed $seed must show a joyful celebration mood',
        );
        seenMoods.add(panda.mood);

        if (seed == 1) {
          await _capture(tester, captureKey, '../.visual_checks/victory_normal_light.png');
        }
      }
      expect(seenMoods.length, PandaMood.celebrationMoods.length);

      // Verify golden lesson victory across narrow portrait, compact landscape, and desktop dark
      final goldenViewports = <(String, Size, bool)>[
        ('narrow_light', const Size(320, 568), false),
        ('landscape_dark', const Size(667, 375), true),
        ('mobile_dark', const Size(390, 844), true),
      ];

      for (final (label, size, isDark) in goldenViewports) {
        ctrl.goldenCelebrationTitle = 'احوال‌پرسی پایه';
        ctrl.activeSession = ActiveLessonSession(
          titleFa: 'احوال‌پرسی پایه',
          subtitleFa: 'مرحله ۴ از ۴ · چالش طلایی',
          courseId: 'en',
          ttsLanguageTag: 'en-US',
          lessonId: 'en_u1_l1',
          roundNumber: 4,
          exercises: const [],
          currentIndex: 5,
          correctCount: 5,
          victoryPoseSeed: 1,
          finishOutcome: const LessonFinishOutcome(
            xpEarned: 75,
            gemsEarned: 45,
            newCompletionCount: 4,
            justBecameGolden: true,
            streakDays: 7,
          ),
        );

        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1.0;

        final captureKey = GlobalKey();
        await tester.pumpWidget(
          ChangeNotifierProvider<PolandController>.value(
            value: ctrl,
            child: RepaintBoundary(
              key: captureKey,
              child: MaterialApp(
                debugShowCheckedModeBanner: false,
                theme: isDark ? PolandTheme.dark() : PolandTheme.light(),
                home: const LessonScreen(),
              ),
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 420));

        expect(tester.takeException(), isNull, reason: 'No overflow on golden $label');
        expect(find.text('این درس طلایی شد!'), findsOneWidget);
        expect(find.text('تسلط کامل (۴ از ۴)'), findsOneWidget);
        final panda = tester.widget<AnimatedPolandPanda>(find.byType(AnimatedPolandPanda));
        expect(panda.mood.isCelebration, isTrue);

        await _capture(tester, captureKey, '../.visual_checks/victory_golden_$label.png');
      }

      // Tapping exit clears both activeSession and goldenCelebrationTitle (no duplicate modal)
      await tester.ensureVisible(find.text('برگشت به مسیر'));
      await tester.tap(find.text('برگشت به مسیر'));
      await tester.pump(const Duration(milliseconds: 120));
      expect(ctrl.activeSession, isNull);
      expect(ctrl.goldenCelebrationTitle, isNull);

      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    },
  );
}
