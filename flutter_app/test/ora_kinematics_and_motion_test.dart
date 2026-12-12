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
import 'package:poland/ui/components/ora/ora_kinematics.dart';
import 'package:poland/ui/components/ora/ora_orb_renderer.dart';
import 'package:poland/ui/components/panda/panda_mood_renderers.dart';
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

  group('OraPoseKinematics pure soft-body, one-shot settle & 2.5D physics tests', () {
    test('one-shot classification separates reactions from continuous ambient moods', () {
      expect(PandaMood.approvingNod.isOneShotReaction, isTrue);
      expect(PandaMood.disapprovingShake.isOneShotReaction, isTrue);
      for (final m in PandaMood.celebrationMoods) {
        expect(m.isOneShotReaction, isTrue, reason: '$m must play once and settle');
      }
      for (final m in PandaMood.defeatMoods) {
        expect(m.isOneShotReaction, isTrue, reason: '$m must play once and settle');
      }
      expect(PandaMood.eatingBamboo.isOneShotReaction, isFalse);
      expect(PandaMood.speaking.isOneShotReaction, isFalse);
      expect(PandaMood.listening.isOneShotReaction, isFalse);
      expect(PandaMood.thinking.isOneShotReaction, isFalse);
      expect(PandaMood.sleeping.isOneShotReaction, isFalse);
    });

    test('approvingNod performs a clear double head-nod and settles calmly at t=1.0', () {
      double maxPitch = -99;
      double minPitch = 99;
      double maxFlatten = 0;

      for (int i = 0; i <= 40; i++) {
        final t = i / 40.0;
        final k = OraPoseKinematics.compute(
          mood: PandaMood.approvingNod,
          rig: PandaRigState(breathe: 0.0, action: t, secondary: 0.0, blink: 0, particle: t),
        );
        if (k.pitchRad > maxPitch) maxPitch = k.pitchRad;
        if (k.pitchRad < minPitch) minPitch = k.pitchRad;
        if (k.bottomFlatten > maxFlatten) maxFlatten = k.bottomFlatten;
      }

      expect(maxPitch, greaterThan(0.28));
      expect(minPitch, lessThan(0.02));
      expect(maxFlatten, greaterThan(0.07));

      final settled = OraPoseKinematics.compute(
        mood: PandaMood.approvingNod,
        rig: const PandaRigState(breathe: 0.0, action: 1.0, secondary: 0.0, blink: 0, particle: 0),
      );
      expect(settled.pitchRad.abs(), lessThan(0.03));
      expect(settled.dy.abs(), lessThan(0.02));
      expect(settled.topLift, closeTo(0.0, 0.001));
    });

    test('disapprovingShake performs a clear 2.5D left-right head-shake and settles cleanly', () {
      double minYaw = 99;
      double maxYaw = -99;

      for (int i = 0; i <= 40; i++) {
        final t = i / 40.0;
        final k = OraPoseKinematics.compute(
          mood: PandaMood.disapprovingShake,
          rig: PandaRigState(breathe: 0.0, action: t, secondary: 0.0, blink: 0, particle: t),
        );
        if (k.yawRad < minYaw) minYaw = k.yawRad;
        if (k.yawRad > maxYaw) maxYaw = k.yawRad;
      }

      expect(minYaw, lessThan(-0.26), reason: 'Head-shake must visibly turn left in 2.5D');
      expect(maxYaw, greaterThan(0.26), reason: 'Head-shake must visibly turn right in 2.5D');

      final settled = OraPoseKinematics.compute(
        mood: PandaMood.disapprovingShake,
        rig: const PandaRigState(breathe: 0.0, action: 1.0, secondary: 0.0, blink: 0, particle: 0),
      );
      expect(settled.yawRad.abs(), lessThan(0.05), reason: 'Must stop shaking and center at rest');
      expect(settled.dx.abs(), lessThan(0.001));
      expect(settled.shearX.abs(), lessThan(0.001));
    });

    test('all 7 celebration moods and all 5 defeat moods deform organically and settle cleanly at t=1.0', () {
      expect(PandaMood.celebrationMoods.length, 7);
      expect(PandaMood.defeatMoods.length, 5);

      for (final mood in [...PandaMood.celebrationMoods, ...PandaMood.defeatMoods]) {
        double maxMotion = 0;
        for (int i = 0; i <= 40; i++) {
          final t = i / 40.0;
          final k = OraPoseKinematics.compute(
            mood: mood,
            rig: PandaRigState(breathe: 0.0, action: t, secondary: 0.0, blink: 0, particle: t),
          );
          final motion = (k.scaleX - 1.0).abs() +
              (k.scaleY - 1.0).abs() +
              k.topLift +
              k.bottomFlatten +
              k.shearX.abs() +
              k.yawRad.abs() * 0.2;
          if (motion > maxMotion) maxMotion = motion;
        }
        expect(maxMotion, greaterThan(0.14), reason: '$mood must have rich organic motion');

        final settled = OraPoseKinematics.compute(
          mood: mood,
          rig: const PandaRigState(breathe: 0.0, action: 1.0, secondary: 0.0, blink: 0, particle: 0),
        );
        expect(settled.dx.abs(), lessThan(0.001), reason: '$mood must stop horizontal sway at rest');
        expect(settled.shearX.abs(), lessThan(0.001), reason: '$mood must release shear at rest');
        expect(settled.topLift, closeTo(0.0, 0.001), reason: '$mood must release crown stretch at rest');
      }
    });

    test('all ambient and reaction tempos are calm, silky, and free of jerky cusps', () {
      for (final mood in PandaMood.values) {
        if (mood.isOneShotReaction) {
          expect(
            mood.actionDurationMs,
            greaterThanOrEqualTo(1750),
            reason: 'One-shot reaction $mood should move unhurriedly (>= 1750ms)',
          );
        } else {
          expect(
            mood.actionDurationMs,
            greaterThanOrEqualTo(2600),
            reason: 'Ambient mood $mood must breathe/float calmly (>= 2600ms)',
          );
        }
      }

      // Verify C¹ smoothness (zero sharp velocity spikes / abs-cusps) on continuous path moods
      for (final mood in [
        PandaMood.chillGaming,
        PandaMood.speaking,
        PandaMood.listening,
        PandaMood.kungFu,
        PandaMood.thinking,
        PandaMood.eatingBamboo,
        PandaMood.sleeping,
      ]) {
        const steps = 60;
        double? prevDy;
        double? prevVel;
        for (int i = 0; i <= steps; i++) {
          final t = i / steps;
          final k = OraPoseKinematics.compute(
            mood: mood,
            rig: PandaRigState(breathe: t, action: t, secondary: t, blink: 0, particle: t),
          );
          if (prevDy != null) {
            final vel = k.dy - prevDy;
            expect(
              vel.abs(),
              lessThan(0.006),
              reason: '$mood should not jump abruptly between frames',
            );
            if (prevVel != null) {
              expect(
                (vel - prevVel).abs(),
                lessThan(0.003),
                reason: '$mood should have zero sharp acceleration cusps',
              );
            }
            prevVel = vel;
          }
          prevDy = k.dy;
        }
      }
    });
  });

  testWidgets(
    'Render reverse defeat motion sheet and verify disapprovingShake + random defeat moods in LessonScreen',
    (tester) async {
      // 1. Capture 4-keyframe motion sheet for all 5 reverse/defeat moods (including t=1.0 settled rest!)
      tester.view.physicalSize = const Size(920, 760);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      const frames = <double>[0.18, 0.42, 0.66, 1.0];
      final sheetKey = GlobalKey();
      await tester.pumpWidget(
        MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: PolandTheme.dark(),
          home: Directionality(
            textDirection: TextDirection.rtl,
            child: RepaintBoundary(
              key: sheetKey,
              child: Scaffold(
                backgroundColor: const Color(0xFF0E1015),
                body: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Text(
                        '۵ حالت برعکس و دلجویانه اُرا (واکنش یک‌بار → آرامش طبیعی در فریم آخر)',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Expanded(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                          children: [
                            for (final mood in PandaMood.defeatMoods)
                              Row(
                                children: [
                                  SizedBox(
                                    width: 190,
                                    child: Text(
                                      mood.descriptionFa,
                                      style: const TextStyle(
                                        color: Color(0xFFE4E4E7),
                                        fontSize: 13,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                  for (final f in frames)
                                    Expanded(
                                      child: Center(
                                        child: SizedBox(
                                          width: 110,
                                          height: 110,
                                          child: CustomPaint(
                                            painter: OraOrbPainter(
                                              mood: mood,
                                              isDark: mood != PandaMood.disapprovingShake,
                                              rig: PandaRigState(
                                                breathe: 0.0,
                                                action: f,
                                                secondary: 0.0,
                                                blink: 0.0,
                                                particle: f,
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                          ],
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
      await tester.pump(const Duration(milliseconds: 100));
      expect(tester.takeException(), isNull);
      await _capture(tester, sheetKey, '../.visual_checks/ora_5_reverse_defeat_sheet.png');

      // 2. Verify inside LessonScreen: wrong answer renders disapprovingShake
      await PolandDatabase.instance.wipeAllUserData();
      final ctrl = PolandController();
      await ctrl.init();
      addTearDown(ctrl.dispose);

      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;

      final firstLesson = ctrl.activeCourse.units.first.lessons.first;
      const mcExercise = MultipleChoiceExercise(
        id: 'test_mc_wrong',
        promptFa: 'معنی کلمه زیر چیست؟',
        targetText: 'Hello',
        options: ['سلام', 'خداحافظ', 'ممنون', 'بله'],
        correctAnswer: 'سلام',
        grammarTipFa: 'معنی درست Hello سلام است.',
      );
      ctrl.activeSession = ActiveLessonSession(
        titleFa: 'احوال‌پرسی پایه',
        subtitleFa: 'مرحله ۱ از ۴ · آشنایی',
        courseId: 'en',
        ttsLanguageTag: 'en-US',
        lessonId: firstLesson.id,
        roundNumber: 1,
        exercises: const [mcExercise],
        currentIndex: 0,
        wrongCount: 1,
        feedback: const AnswerFeedback(
          isCorrect: false,
          correctAnswer: 'سلام',
          userAnswer: 'خداحافظ',
          grammarTipFa: 'معنی درست Hello سلام است.',
        ),
      );

      final wrongKey = GlobalKey();
      await tester.pumpWidget(
        ChangeNotifierProvider<PolandController>.value(
          value: ctrl,
          child: RepaintBoundary(
            key: wrongKey,
            child: MaterialApp(
              debugShowCheckedModeBanner: false,
              theme: PolandTheme.light(),
              home: const Directionality(
                textDirection: TextDirection.rtl,
                child: LessonScreen(),
              ),
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 240));
      expect(tester.takeException(), isNull);

      final wrongPandas = tester.widgetList<AnimatedPolandPanda>(find.byType(AnimatedPolandPanda)).toList();
      expect(wrongPandas, isNotEmpty);
      for (final p in wrongPandas) {
        expect(p.mood, PandaMood.disapprovingShake);
      }
      await _capture(tester, wrongKey, '../.visual_checks/lesson_in_progress_disapproving_shake.png');

      // 3. Verify out-of-hearts terminal notice picks across all 5 defeat moods cleanly
      final seenDefeat = <PandaMood>{};
      for (final seed in [0, 1, 2, 3, 4]) {
        ctrl.activeSession = ActiveLessonSession(
          titleFa: 'احوال‌پرسی پایه',
          subtitleFa: 'مرحله ۱ از ۴ · آشنایی',
          courseId: 'en',
          ttsLanguageTag: 'en-US',
          lessonId: firstLesson.id,
          roundNumber: 1,
          exercises: const [mcExercise],
          currentIndex: 0,
          wrongCount: 5,
          outOfHearts: true,
          victoryPoseSeed: seed,
        );
        await tester.pumpWidget(
          ChangeNotifierProvider<PolandController>.value(
            value: ctrl,
            child: MaterialApp(
              debugShowCheckedModeBanner: false,
              theme: PolandTheme.dark(),
              home: LessonScreen(key: ValueKey('defeat_$seed')),
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 300));
        expect(tester.takeException(), isNull);
        final panda = tester.widget<AnimatedPolandPanda>(find.byType(AnimatedPolandPanda));
        expect(panda.mood.isDefeat, isTrue);
        seenDefeat.add(panda.mood);
      }
      expect(seenDefeat.length, PandaMood.defeatMoods.length);
    },
  );
}
