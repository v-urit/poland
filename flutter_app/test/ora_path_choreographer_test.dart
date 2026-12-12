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
import 'package:poland/system/audio_feedback_manager.dart';
import 'package:poland/ui/components/animated_poland_panda.dart';
import 'package:poland/ui/components/ora/ora_path_choreographer.dart';
import 'package:poland/ui/components/tactile_components.dart';
import 'package:poland/ui/screens/learn_path_screen.dart';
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

  group('OraPathChoreographer pure unit tests', () {
    test('matches real A1 units to distinct thematic moods and varied positions/sides', () {
      final course = CurriculumRepository.getCourse('en');
      final a1Units = course.sections.first.units;
      expect(a1Units.length, greaterThanOrEqualTo(8));

      final choreos = <UnitOraChoreography>[];
      for (var i = 0; i < a1Units.length; i++) {
        choreos.add(
          OraPathChoreographer.forUnit(
            unit: a1Units[i],
            unitIdx: i,
            unitUnlocked: i == 0,
            bossUnlocked: false,
            bossCompleted: false,
            completionCounts: const {},
          ),
        );
      }

      // 1. Thematic accuracy on real A1 Persian units:
      expect(choreos[0].lessonPlacements.first.mood, PandaMood.speaking); // Unit 1: اولین کلمات و سلام
      expect(choreos[2].lessonPlacements.first.mood, PandaMood.thinking); // Unit 3: اعداد، شمارش و ساعت ساده
      expect(choreos[3].lessonPlacements.first.mood, PandaMood.chillGaming); // Unit 4: خانواده من و مالکیت
      expect(choreos[4].lessonPlacements.first.mood, PandaMood.eatingBamboo); // Unit 5: آب، نان، غذا و کافه
      expect(choreos[5].lessonPlacements.first.mood, PandaMood.surprised); // Unit 6: رنگ‌ها، اشیا
      expect(choreos[6].lessonPlacements.first.mood, PandaMood.sleeping); // Unit 7: خانه، اتاق‌ها
      expect(choreos[7].lessonPlacements.first.mood, PandaMood.coolSunglasses); // Unit 8: شغل‌ها و مکان‌های شهر

      // 2. No two consecutive units share the same primary mood across A1:
      for (var i = 1; i < choreos.length; i++) {
        expect(
          choreos[i].lessonPlacements.first.mood,
          isNot(equals(choreos[i - 1].lessonPlacements.first.mood)),
          reason: 'Units $i and ${i + 1} should not repeat the same primary Ora mood',
        );
      }

      // 3. Spatial variety: primary lesson row AND horizontal side alternate across units
      final primaryRows = choreos.take(4).map((c) => c.lessonPlacements.first.lessonIndex).toList();
      expect(primaryRows, equals([1, 3, 2, 4]));

      final primarySides = choreos.take(4).map((c) => c.lessonPlacements.first.onStartSide).toList();
      expect(primarySides, equals([true, false, true, false]));

      // 4. Spatial layout rhythm varies genuinely across 4 consecutive units
      // (row 1 is NOT occupied in every unit!):
      expect(choreos[0].lessonPlacements.map((p) => p.lessonIndex).toList(), equals([1, 4]));
      expect(choreos[1].lessonPlacements.map((p) => p.lessonIndex).toList(), equals([3]));
      expect(choreos[2].lessonPlacements.map((p) => p.lessonIndex).toList(), equals([2]));
      expect(choreos[3].lessonPlacements.map((p) => p.lessonIndex).toList(), equals([4, 2]));

      // Multi-Ora units place Oras on opposite sides with distinct moods
      for (final idx in [0, 3]) {
        final placements = choreos[idx].lessonPlacements;
        expect(placements.length, 2);
        expect(placements[0].onStartSide, isNot(equals(placements[1].onStartSide)));
        expect(placements[0].mood, isNot(equals(placements[1].mood)));
      }

      // 5. Boss gate moods vary across consecutive units (never stuck on kungFu!)
      final bossMoods = choreos.take(5).map((c) => c.bossMood).toSet();
      expect(bossMoods.length, greaterThanOrEqualTo(4));

      // 6. Mid-unit treasure chest side Ora appears on Pattern 2 units (idx 2, 6, ...)
      expect(choreos[0].chestSideMood, isNull);
      expect(choreos[1].chestSideMood, isNull);
      expect(choreos[2].chestSideMood, isNotNull);
      expect(choreos[6].chestSideMood, isNotNull);
    });

    test('reacts to unit mastery (golden & completed) and gate state (locked / active / completed)', () {
      final course = CurriculumRepository.getCourse('en');
      final unit1 = course.sections.first.units.first;

      final goldenCounts = {for (final l in unit1.lessons) l.id: 4};
      final goldenChoreo = OraPathChoreographer.forUnit(
        unit: unit1,
        unitIdx: 0,
        unitUnlocked: true,
        bossUnlocked: true,
        bossCompleted: true,
        completionCounts: goldenCounts,
      );
      expect(goldenChoreo.lessonPlacements.first.mood.isCelebration, isTrue);
      expect(goldenChoreo.bossMood.isCelebration, isTrue);

      final doneCounts = {for (final l in unit1.lessons) l.id: 1};
      final doneChoreo = OraPathChoreographer.forUnit(
        unit: unit1,
        unitIdx: 0,
        unitUnlocked: true,
        bossUnlocked: true,
        bossCompleted: false,
        completionCounts: doneCounts,
      );
      expect(doneChoreo.lessonPlacements.first.mood, PandaMood.approvingNod);
      expect(doneChoreo.bossMood.isCelebration, isFalse);
    });
  });

  group('LearnPathScreen visual & layout verification', () {
    testWidgets(
      'renders varied Ora placements with zero node overlap across 390px and 360px viewports',
      (tester) async {
        final ctrl = PolandController();
        await tester.runAsync(() async {
          await ctrl.init();
        });
        addTearDown(ctrl.dispose);

        for (final (label, size, isDark) in <(String, Size, bool)>[
          ('mobile390_light', const Size(390, 844), false),
          ('narrow360_dark', const Size(360, 800), true),
        ]) {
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
                  builder: (context, child) => Directionality(
                    textDirection: TextDirection.rtl,
                    child: child!,
                  ),
                  home: const Scaffold(body: LearnPathScreen()),
                ),
              ),
            ),
          );
          await tester.pump(const Duration(milliseconds: 500));
          expect(tester.takeException(), isNull, reason: 'No layout overflow on $label');

          // Capture Unit 1 top of path
          await _capture(tester, captureKey, '../.visual_checks/ora_path_u1_$label.png');

          // Verify zero overlap between visible Ora orbs and visible LessonPathNodes on Unit 1
          _assertNoOraNodeOverlap(tester, label: '$label/u1');

          // Scroll down into Unit 1 Boss Gate + Unit 2
          final scrollable = find.byType(Scrollable).first;
          await tester.drag(scrollable, const Offset(0, -680));
          await tester.pump(const Duration(milliseconds: 450));
          expect(tester.takeException(), isNull);
          await _capture(tester, captureKey, '../.visual_checks/ora_path_u2_$label.png');
          _assertNoOraNodeOverlap(tester, label: '$label/u2');

          // Scroll further down into Unit 3 (chest-side Ora + Unit 2 gate)
          await tester.drag(scrollable, const Offset(0, -820));
          await tester.pump(const Duration(milliseconds: 450));
          expect(tester.takeException(), isNull);
          await _capture(tester, captureKey, '../.visual_checks/ora_path_u3_$label.png');
          _assertNoOraNodeOverlap(tester, label: '$label/u3');

          // Verify multiple distinct Ora moods are rendered across the path
          final visibleOras = tester
              .widgetList<AnimatedPolandPanda>(find.byType(AnimatedPolandPanda))
              .map((w) => w.mood)
              .toSet();
          expect(
            visibleOras.length,
            greaterThanOrEqualTo(2),
            reason: 'Multiple distinct Ora moods should appear along the path ($label)',
          );
        }

        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      },
    );
  });
}

void _assertNoOraNodeOverlap(WidgetTester tester, {required String label}) {
  final oraElements = find.byType(AnimatedPolandPanda).evaluate().toList();
  final nodeElements = find.byType(LessonPathNode).evaluate().toList();

  for (final oraEl in oraElements) {
    // Skip Oras inside TimedBossNode cards (those are inside the card Row, not beside LessonPathNodes)
    final insideBoss = oraEl.findAncestorWidgetOfExactType<TimedBossNode>() != null;
    if (insideBoss) continue;

    final oraBox = oraEl.renderObject as RenderBox?;
    if (oraBox == null || !oraBox.attached || !oraBox.hasSize) continue;
    final oraRect = oraBox.localToGlobal(Offset.zero) & oraBox.size;

    for (final nodeEl in nodeElements) {
      final nodeBox = nodeEl.renderObject as RenderBox?;
      if (nodeBox == null || !nodeBox.attached || !nodeBox.hasSize) continue;
      final nodeRect = nodeBox.localToGlobal(Offset.zero) & nodeBox.size;

      // Shrink by 4px tolerance for soft outer glow aura
      final overlap = oraRect.deflate(4).intersect(nodeRect.deflate(4));
      expect(
        overlap.isEmpty || overlap.width <= 0 || overlap.height <= 0,
        isTrue,
        reason: 'Ora ($oraRect) overlapped LessonPathNode ($nodeRect) on $label',
      );
    }
  }
}
