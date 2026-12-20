import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:poland/data/models/models.dart';
import 'package:poland/ui/components/streak_celebration_overlay.dart';
import 'package:poland/ui/theme/poland_theme.dart';

void main() {
  group('StreakTransitionCalculator strict Day-1 & Freeze/Break rules', () {
    test('Day 1 start (0 -> 1) triggers interactive dayOneStart celebration', () {
      final res = StreakTransitionCalculator.compute(
        previousStreak: 0,
        previousLastActiveEpochDay: 0,
        todayEpochDay: 20500,
        previousStreakFreezes: 1,
        alreadyCelebratedToday: false,
        existingActiveEpochDays: const {},
      );
      expect(res.newStreak, 1);
      expect(res.celebration, isNotNull);
      expect(res.celebration!.kind, StreakCelebrationKind.dayOneStart);
      expect(res.celebration!.previousStreak, 0);
      expect(res.celebration!.newStreak, 1);
      expect(res.celebration!.requiresInteractiveIgnition, isTrue);
      expect(res.celebration!.activeEpochDays.contains(20500), isTrue);
    });

    test('Migrated brand-new profile seeded with streak=1 and no active days still ignites Day 1', () {
      final res = StreakTransitionCalculator.compute(
        previousStreak: 1,
        previousLastActiveEpochDay: 20500,
        todayEpochDay: 20500,
        previousStreakFreezes: 1,
        alreadyCelebratedToday: false,
        existingActiveEpochDays: const {},
      );
      expect(res.newStreak, 1);
      expect(res.celebration, isNotNull);
      expect(res.celebration!.kind, StreakCelebrationKind.dayOneStart);
      expect(res.celebration!.requiresInteractiveIgnition, isTrue);
    });

    test('Day 2, Day 3, and consecutive days without a freeze NEVER show the animation', () {
      final day2 = StreakTransitionCalculator.compute(
        previousStreak: 1,
        previousLastActiveEpochDay: 20500,
        todayEpochDay: 20501,
        previousStreakFreezes: 1,
        alreadyCelebratedToday: false,
        existingActiveEpochDays: const {20500},
      );
      expect(day2.newStreak, 2);
      expect(day2.celebration, isNull);

      final day3 = StreakTransitionCalculator.compute(
        previousStreak: 2,
        previousLastActiveEpochDay: 20501,
        todayEpochDay: 20502,
        previousStreakFreezes: 1,
        alreadyCelebratedToday: false,
        existingActiveEpochDays: const {20500, 20501},
      );
      expect(day3.newStreak, 3);
      expect(day3.celebration, isNull);

      final day7 = StreakTransitionCalculator.compute(
        previousStreak: 6,
        previousLastActiveEpochDay: 20505,
        todayEpochDay: 20506,
        previousStreakFreezes: 1,
        alreadyCelebratedToday: false,
        existingActiveEpochDays: const {20500, 20501, 20502, 20503, 20504, 20505},
      );
      expect(day7.newStreak, 7);
      expect(day7.celebration, isNull);
    });

    test('Returning after 1 missed day with a Streak Freeze triggers freezeSaved with interactive ignition', () {
      final res = StreakTransitionCalculator.compute(
        previousStreak: 5,
        previousLastActiveEpochDay: 20500,
        todayEpochDay: 20502,
        previousStreakFreezes: 2,
        alreadyCelebratedToday: false,
        existingActiveEpochDays: const {20500},
      );
      expect(res.newStreak, 6);
      expect(res.newStreakFreezes, 1);
      expect(res.celebration, isNotNull);
      expect(res.celebration!.kind, StreakCelebrationKind.freezeSaved);
      expect(res.celebration!.usedStreakFreeze, isTrue);
      expect(res.celebration!.requiresInteractiveIgnition, isTrue);
    });

    test('Returning after a multi-day break without a freeze triggers comebackAfterBreak', () {
      final res = StreakTransitionCalculator.compute(
        previousStreak: 6,
        previousLastActiveEpochDay: 20500,
        todayEpochDay: 20505,
        previousStreakFreezes: 0,
        alreadyCelebratedToday: false,
        existingActiveEpochDays: const {20500},
      );
      expect(res.newStreak, 1);
      expect(res.celebration, isNotNull);
      expect(res.celebration!.kind, StreakCelebrationKind.comebackAfterBreak);
      expect(res.celebration!.daysAway, 4);
      expect(res.celebration!.requiresInteractiveIgnition, isTrue);
    });

    test('Same-day repeat after celebration suppresses duplicate animation', () {
      final repeat = StreakTransitionCalculator.compute(
        previousStreak: 1,
        previousLastActiveEpochDay: 20500,
        todayEpochDay: 20500,
        previousStreakFreezes: 1,
        alreadyCelebratedToday: true,
        existingActiveEpochDays: const {20500},
      );
      expect(repeat.newStreak, 1);
      expect(repeat.celebration, isNull);
    });

    test('buildPersianWeekSlots returns 7 Saturday..Friday slots with today highlighted', () {
      const today = 20500;
      final slots = StreakTransitionCalculator.buildPersianWeekSlots(
        todayEpochDay: today,
        activeEpochDays: const {today - 1, today},
        currentStreak: 2,
      );
      expect(slots.length, 7);
      expect(slots.first.labelFa, 'ش');
      expect(slots.last.labelFa, 'ج');
      expect(slots.where((s) => s.isToday).length, 1);
      expect(slots.firstWhere((s) => s.isToday).isCompleted, isTrue);
    });
  });

  testWidgets('StreakCelebrationOverlay runs full 5-stage Day 1 swipe-up ignition choreography',
      (tester) async {
    var dismissed = false;
    final event = StreakCelebrationEvent(
      kind: StreakCelebrationKind.dayOneStart,
      previousStreak: 0,
      newStreak: 1,
      daysAway: 0,
      usedStreakFreeze: false,
      activeEpochDays: const {20500},
      todayEpochDay: 20500,
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: PolandTheme.dark(),
        home: StreakCelebrationOverlay(
          event: event,
          onDismiss: () => dismissed = true,
          onOpenWidgetPromo: () {},
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 150));

    // Stage 0 (00:00): minimal dark flame + prompt, NO premature CTA button
    expect(find.byKey(const Key('streak_ignite_prompt')), findsOneWidget);
    expect(find.byKey(const Key('streak_continue_cta')), findsNothing);
    expect(find.byKey(const Key('streak_week_strip')), findsNothing);

    // Swipe up to ignite!
    await tester.fling(
      find.byKey(const Key('streak_ignite_gesture_area')),
      const Offset(0, -320),
      900,
    );
    await tester.pump(const Duration(milliseconds: 420));

    // Stage 1 (00:01): curved golden ribbons + gray `۰` counter; subtitle & strip not yet shown
    expect(find.byKey(const Key('streak_big_counter')), findsOneWidget);
    expect(find.text('۰'), findsOneWidget);
    expect(find.byKey(const Key('streak_day_label')), findsNothing);
    expect(find.byKey(const Key('streak_continue_cta')), findsNothing);

    // Stage 2 & 3 (00:03–00:04): blazing flame + orange `۱` + speech bubble + Ora + `روز زنجیره`
    await tester.pump(const Duration(milliseconds: 1750));
    expect(find.text('۱'), findsOneWidget);
    expect(find.byKey(const Key('streak_speech_bubble')), findsOneWidget);
    expect(find.text('می‌تونی هر روز تمرین کنی؟'), findsOneWidget);
    expect(find.byKey(const Key('streak_ora_mascot')), findsOneWidget);
    expect(find.byKey(const Key('streak_day_label')), findsOneWidget);

    // Stage 4 & 5 (00:06–00:08): borderless 7-day strip + dropped checkmark + bottom CTA
    await tester.pump(const Duration(milliseconds: 1200));
    expect(find.byKey(const Key('streak_week_strip')), findsOneWidget);
    expect(find.byKey(const Key('streak_today_check_badge')), findsOneWidget);
    expect(find.byKey(const Key('streak_continue_cta')), findsOneWidget);
    expect(find.text('تا فردا می‌بینمت!'), findsOneWidget);

    await tester.tap(find.byKey(const Key('streak_continue_cta')));
    await tester.pump(const Duration(milliseconds: 120));
    expect(dismissed, isTrue);
  });

  testWidgets('Streak fills a loose RTL stack before and after ignition', (tester) async {
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    for (final size in const [
      Size(280, 560), Size(320, 568), Size(360, 800), Size(412, 915),
      Size(800, 360), Size(768, 1024), Size(1280, 800),
    ]) {
      tester.view.physicalSize = size;
      await tester.pumpWidget(MaterialApp(
        theme: PolandTheme.dark(),
        home: MediaQuery(
          data: MediaQueryData(size: size, textScaler: const TextScaler.linear(1.4),
              padding: const EdgeInsets.only(top: 28, bottom: 18)),
          child: Directionality(
            textDirection: TextDirection.rtl,
            child: Stack(children: [
              const SizedBox.expand(),
              StreakCelebrationOverlay(
                key: ValueKey(size),
                event: StreakCelebrationEvent(
                  kind: StreakCelebrationKind.dayOneStart, previousStreak: 0,
                  newStreak: 1, daysAway: 0, usedStreakFreeze: false,
                  activeEpochDays: const {20500}, todayEpochDay: 20500),
                onDismiss: () {}, onOpenWidgetPromo: () {},
              ),
            ]),
          ),
        ),
      ));
      final viewport = find.byKey(const Key('streak_viewport'));
      expect(tester.getRect(viewport), Offset.zero & size);
      expect(tester.getCenter(find.byKey(const Key('streak_flame_canvas'))).dx,
          closeTo(size.width / 2, .1));
      await tester.tapAt(Offset(4, size.height / 2));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 3400));
      expect(tester.getRect(viewport), Offset.zero & size);
      final button = find.byKey(const Key('streak_continue_cta'));
      await tester.ensureVisible(button);
      await tester.pump();
      expect(button.hitTestable(), findsOneWidget);
      expect(tester.takeException(), isNull, reason: '$size');
    }
  });

  testWidgets('Render 4-stage Streak Ignition visual filmstrip (00:00 -> 00:01 -> 00:03 -> 00:08)',
      (tester) async {
    final repaintKey = GlobalKey();
    tester.view.physicalSize = const Size(1440, 760);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final dayOneEvent = StreakCelebrationEvent(
      kind: StreakCelebrationKind.dayOneStart,
      previousStreak: 0,
      newStreak: 1,
      daysAway: 0,
      usedStreakFreeze: false,
      activeEpochDays: const {20500},
      todayEpochDay: 20500,
    );

    final p1Key = GlobalKey();
    final p2Key = GlobalKey();
    final p3Key = GlobalKey();
    final p4Key = GlobalKey();

    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: PolandTheme.dark(),
        home: RepaintBoundary(
          key: repaintKey,
          child: Row(
            children: [
              Expanded(
                child: KeyedSubtree(
                  key: p1Key,
                  child: StreakCelebrationOverlay(
                    event: dayOneEvent,
                    onDismiss: () {},
                    onOpenWidgetPromo: () {},
                  ),
                ),
              ),
              const VerticalDivider(width: 2, color: Color(0xFF27272A)),
              Expanded(
                child: KeyedSubtree(
                  key: p2Key,
                  child: StreakCelebrationOverlay(
                    event: dayOneEvent,
                    onDismiss: () {},
                    onOpenWidgetPromo: () {},
                  ),
                ),
              ),
              const VerticalDivider(width: 2, color: Color(0xFF27272A)),
              Expanded(
                child: KeyedSubtree(
                  key: p3Key,
                  child: StreakCelebrationOverlay(
                    event: dayOneEvent,
                    onDismiss: () {},
                    onOpenWidgetPromo: () {},
                  ),
                ),
              ),
              const VerticalDivider(width: 2, color: Color(0xFF27272A)),
              Expanded(
                child: KeyedSubtree(
                  key: p4Key,
                  child: StreakCelebrationOverlay(
                    event: dayOneEvent,
                    onDismiss: () {},
                    onOpenWidgetPromo: () {},
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 100));

    // Stagger ignition across panels 4, 3, and 2 while keeping panel 1 at Stage 0 (00:00)!
    // Panel 4 -> full completed frame (t = 1.0, 00:08: week strip + dropped checkmark + CTA)
    await tester.tap(find.descendant(of: find.byKey(p4Key), matching: find.byKey(const Key('streak_ignite_gesture_area'))));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 1200));

    // Panel 3 -> Beat 3 (t ≈ 0.64, 00:04: blazing flame + Ora + speech bubble + `۱` + `روز زنجیره`)
    await tester.tap(find.descendant(of: find.byKey(p3Key), matching: find.byKey(const Key('streak_ignite_gesture_area'))));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 1580));

    // Panel 2 -> Beat 1 (t ≈ 0.15, 00:01: sweeping curved golden ribbons + diamond stars + gray `۰`)
    await tester.tap(find.descendant(of: find.byKey(p2Key), matching: find.byKey(const Key('streak_ignite_gesture_area'))));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 480));

    await tester.runAsync(() async {
      final boundary = repaintKey.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final img = await boundary.toImage(pixelRatio: 1.25);
      final bytes = (await img.toByteData(format: ui.ImageByteFormat.png))!.buffer.asUint8List();
      final outDir = Directory('../.visual_checks');
      if (!outDir.existsSync()) outDir.createSync(recursive: true);
      final outFile = File('${outDir.path}/streak_system_sheet.png');
      await outFile.writeAsBytes(bytes);
      expect(outFile.existsSync(), isTrue);
    });
  });
}
