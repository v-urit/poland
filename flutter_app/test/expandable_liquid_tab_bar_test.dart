import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/visual_fonts.dart';

import 'package:poland/data/curriculum/curriculum_repository.dart';
import 'package:poland/data/curriculum/persian_pronunciation_engine.dart';
import 'package:poland/data/local/poland_database.dart';
import 'package:poland/data/models/models.dart';
import 'package:poland/main.dart';
import 'package:poland/system/audio_feedback_manager.dart';
import 'package:poland/ui/components/expandable_liquid_tab_bar.dart';
import 'package:poland/ui/theme/poland_theme.dart';
import 'package:poland/viewmodel/poland_controller.dart';

Future<void> _capturePng(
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
    SharedPreferences.setMockInitialValues({
      'onboarding_completed': true,
    });
    await loadVisualFonts();
    await CurriculumRepository.ensureLoaded();
    await PersianPronunciationEngine.ensureLoaded();
  });

  group('ExpandableBarLayout 3-tab strip + dual-orb (Chat & Profile) invariants', () {
    test('resolves non-overlapping 3-tab + Chat/Profile capsule proportions', () {
      for (final width in [360.0, 390.0, 430.0, 1280.0]) {
        final l = ExpandableBarLayout.resolve(screenWidth: width, bottomInset: 24);
        expect(l.rowWidth, lessThanOrEqualTo(ExpandableBarLayout.maxRowWidth));
        expect(l.accessoryWidth, equals(112.0));
        expect(l.tabStripWidth, greaterThanOrEqualTo(176));
        expect(l.pillWidth, greaterThanOrEqualTo(156));
        expect(l.profileCollapsedStart, greaterThan(l.chatCollapsedStart));
        expect(l.profileCollapsedStart + ExpandableBarLayout.avatarSize,
            lessThanOrEqualTo(l.rowWidth));
        expect(l.bottomOffset, greaterThanOrEqualTo(ExpandableBarLayout.minBottom));
      }
    });

    test('shadcn/ui Zinc Light and Dark themes match pure monochrome tokens', () {
      final light = PolandTheme.light();
      final dark = PolandTheme.dark();

      expect(light.scaffoldBackgroundColor, const Color(0xFFFAFAFA));
      expect(light.colorScheme.surface, const Color(0xFFFFFFFF));
      expect(light.colorScheme.onSurface, const Color(0xFF09090B));
      expect(light.colorScheme.primary, const Color(0xFF18181B));

      expect(dark.scaffoldBackgroundColor, const Color(0xFF09090B));
      expect(dark.colorScheme.surface, const Color(0xFF121215));
      expect(dark.colorScheme.onSurface, const Color(0xFFFAFAFA));
      expect(dark.colorScheme.primary, const Color(0xFFFAFAFA));
    });
  });

  testWidgets(
      '3-tab strip + Chat orb beside Profile orb with 1-tap navigation and visual captures',
      (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    SharedPreferences.setMockInitialValues({
      'auth_token': 'test_active_session_token',
      'auth_provider': 'phone',
      'onboarding_done': true,
    });
    final rootKey = GlobalKey();
    await tester.pumpWidget(
      RepaintBoundary(
        key: rootKey,
        child: const PolandBootstrap(),
      ),
    );

    await tester.pump(const Duration(milliseconds: 2400));
    await tester.pump(const Duration(milliseconds: 650));
    await tester.pump(const Duration(milliseconds: 500));

    final ctrl = tester.element(find.byType(PolandApp)).read<PolandController>();
    await ctrl.setThemeMode(ThemeModeSetting.light);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    // Verify 3-tab strip (یادگیری، لیگ، ماموریت) + Chat orb beside Profile orb, no EN
    expect(find.byType(ExpandableLiquidTabBar), findsOneWidget);
    expect(find.text('EN'), findsNothing);
    expect(find.text('مربی'), findsNothing);
    expect(find.text('یادگیری'), findsWidgets);
    expect(find.text('لیگ'), findsOneWidget);
    expect(find.text('ماموریت'), findsOneWidget);
    expect(find.byKey(const Key('expandable_tab_chat_orb')), findsOneWidget);
    expect(find.byKey(const Key('expandable_tab_profile_orb')), findsOneWidget);
    expect(find.byKey(const Key('expandable_profile_default_icon')), findsOneWidget);

    // 1. Capture Light Mode — 3-tab strip + [Chat | Profile] dual-orb capsule
    await _capturePng(tester, rootKey, '../.visual_checks/chat_orb_01_light_collapsed.png');

    // 2. Switch to Dark Mode and tap Chat orb ONCE -> navigates directly to Chat & expands چت pill!
    await ctrl.setThemeMode(ThemeModeSetting.dark);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    await tester.tap(find.byKey(const Key('expandable_tab_chat_orb')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 650));
    expect(ctrl.selectedTab, 2);
    expect(find.text('چت'), findsOneWidget);
    expect(find.text('گفتگو و تمرین'), findsOneWidget);
    expect(find.text('گفتگو با اُرا'), findsOneWidget);
    expect(find.text('۷۵۰٬۰۰۰ تومان در ماه'), findsOneWidget);
    expect(find.text('۱٬۵۰۰٬۰۰۰ تومان در ماه'), findsOneWidget);
    expect(find.textContaining('شروع گفتگوی جدید'), findsNothing);

    await _capturePng(tester, rootKey, '../.visual_checks/chat_orb_02_dark_chat_expanded.png');

    // 3. Tap Profile orb ONCE directly from Chat -> switches straight to Profile & expands پروفایل pill!
    await tester.tap(find.byKey(const Key('expandable_tab_profile_orb')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 650));
    expect(ctrl.selectedTab, 4);
    expect(find.text('پروفایل'), findsWidgets);
    expect(find.byKey(const Key('expandable_theme_menu_btn')), findsOneWidget);

    await _capturePng(tester, rootKey, '../.visual_checks/chat_orb_03_dark_profile_expanded.png');

    // 1 single tap on the collapsed primary orb returns immediately to Learn (tab 0)
    await tester.tap(find.byKey(const Key('expandable_tab_collapse_btn')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 650));
    expect(ctrl.selectedTab, 0);
    expect(find.text('یادگیری'), findsOneWidget);
    await _capturePng(tester, rootKey, '../.visual_checks/chat_orb_04_dark_collapsed.png');
    // Reproduce fast switches before the bar finishes animating.
    for (final tab in [3, 1, 3, 0, 1, 3, 2, 3, 2, 4, 0]) {
      ctrl.selectTab(tab);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 48));
      expect(ctrl.selectedTab, tab);
      expect(find.text('مأموریت‌های روزانه'), tab == 3 ? findsOneWidget : findsNothing);
      expect(find.text('رتبه‌بندی هفتگی'), tab == 1 ? findsOneWidget : findsNothing);
      expect(tester.takeException(), isNull);
    }
    await tester.pump(const Duration(milliseconds: 650));
    ctrl.openStreakCelebrationPreview();
    await tester.pump();
    expect(tester.getRect(find.byKey(const Key('streak_viewport'))),
        const Rect.fromLTWH(0, 0, 390, 844));
    expect(find.byKey(const Key('expandable_tab_profile_orb')).hitTestable(), findsNothing);

  });
}
