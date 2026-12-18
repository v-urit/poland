import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:poland/data/local/poland_database.dart';
import 'package:poland/data/local/poland_entities.dart';
import 'package:poland/data/models/models.dart';
import 'package:poland/ui/components/language_review_hub.dart';
import 'package:poland/ui/components/tactile_components.dart';
import 'package:poland/ui/theme/poland_theme.dart';
import 'package:poland/viewmodel/poland_controller.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    PolandDatabase.forceMemoryStore = true;
  });

  testWidgets('Golden LessonPathNode removes 4-segment ring, matches Duolingo sizing, and settles cleanly',
      (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: PolandTheme.dark(),
        home: Scaffold(
          body: Center(
            child: LessonPathNode(
              titleFa: 'سلام و خداحافظ',
              iconType: LessonIconType.star,
              completions: 4,
              unlocked: true,
              isCurrentNext: false,
              onTap: () {},
            ),
          ),
        ),
      ),
    );

    // If an infinite orbiting shimmer controller still existed, pumpAndSettle would time out!
    await tester.pumpAndSettle();
    expect(find.text('سلام و خداحافظ'), findsOneWidget);
    // Once golden (4/4), neither 'طلایی' nor the 4-segment progress ring should be rendered!
    expect(find.text('طلایی'), findsNothing);
    expect(find.textContaining('طلایی'), findsNothing);
    expect(find.byKey(const Key('lesson_node_progress_ring')), findsNothing);
    final discSize = tester.getSize(find.byKey(const Key('lesson_node_disc')));
    expect(discSize, const Size(LessonPathNode.discWidth, LessonPathNode.discHeight));
    final starIcon = tester.widget<Icon>(find.byIcon(Icons.star_rounded));
    expect(starIcon.size, LessonPathNode.starIconSize);

    // Non-golden (2/4) node MUST still display the 4-segment ring
    await tester.pumpWidget(
      MaterialApp(
        theme: PolandTheme.dark(),
        home: Scaffold(
          body: Center(
            child: LessonPathNode(
              titleFa: 'در حال پیشرفت',
              iconType: LessonIconType.book,
              completions: 2,
              unlocked: true,
              isCurrentNext: false,
              onTap: () {},
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('lesson_node_progress_ring')), findsOneWidget);
    expect(find.text('2 از ۴'), findsOneWidget);
  });

  testWidgets('TodayReviewSessionScreen removes interval-doubling copy on correct answer',
      (tester) async {
    final ctrl = PolandController();
    await tester.runAsync(() async {
      await ctrl.init();
    });

    const word = ReviewWordScheduleEntity(
      wordKey: 'en|hello',
      courseId: 'en',
      sourceLessonId: 'en_u1_l1',
      sourceLessonTitleFa: 'سلام و خداحافظ',
      targetText: 'Hello',
      meaningFa: 'سلام',
      pronunciationFa: 'هِلو',
      grammarTipFa: 'Hello ساده‌ترین راه سلام کردن در انگلیسی است.',
      intervalDays: 2,
      learnedEpochDay: 98,
      lastReviewedEpochDay: 98,
      dueDateEpochDay: 100,
    );
    const distractors = [
      word,
      ReviewWordScheduleEntity(
        wordKey: 'en|bye',
        courseId: 'en',
        targetText: 'Bye',
        meaningFa: 'خداحافظ',
        learnedEpochDay: 98,
        lastReviewedEpochDay: 98,
        dueDateEpochDay: 100,
      ),
      ReviewWordScheduleEntity(
        wordKey: 'en|yes',
        courseId: 'en',
        targetText: 'Yes',
        meaningFa: 'بله',
        learnedEpochDay: 98,
        lastReviewedEpochDay: 98,
        dueDateEpochDay: 100,
      ),
      ReviewWordScheduleEntity(
        wordKey: 'en|no',
        courseId: 'en',
        targetText: 'No',
        meaningFa: 'نه',
        learnedEpochDay: 98,
        lastReviewedEpochDay: 98,
        dueDateEpochDay: 100,
      ),
    ];
    const course = LanguageCourse(
      id: 'en',
      nameFa: 'انگلیسی',
      nativeName: 'English',
      flagEmoji: '🇬🇧',
      ttsLanguageTag: 'en-US',
      sections: [],
    );

    await tester.pumpWidget(
      ChangeNotifierProvider<PolandController>.value(
        value: ctrl,
        child: MaterialApp(
          theme: PolandTheme.dark(),
          home: Directionality(
            textDirection: TextDirection.rtl,
            child: TodayReviewSessionScreen(
              course: course,
              dueWords: const [word],
              distractorPool: distractors,
              todayEpochDay: 100,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('سلام'));
    await tester.pumpAndSettle();

    expect(find.text('عالیه!'), findsOneWidget);
    expect(find.textContaining('فاصله مرور دو برابر شد'), findsNothing);
    expect(find.textContaining('به ۴ روز بعد رفت'), findsNothing);
    expect(find.textContaining('Hello ساده‌ترین راه سلام کردن'), findsOneWidget);
  });

  testWidgets('Captures Dark & Light visual sheet comparing unstarted vs Duolingo Legendary Gold nodes',
      (tester) async {
    final repaintKey = GlobalKey();
    tester.view.physicalSize = const Size(1100, 620);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    Widget buildRow(bool isDark) {
      final bg = isDark ? const Color(0xFF09090B) : const Color(0xFFF8FAFC);
      return Theme(
        data: isDark ? PolandTheme.dark() : PolandTheme.light(),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 22),
          color: bg,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              // Unstarted Unit 39 (case 2: Calm Forest Emerald — NEVER gold!)
              LessonPathNode(
                titleFa: 'درس ۱: world, earth',
                iconType: LessonIconType.star,
                completions: 0,
                unlocked: true,
                isCurrentNext: false,
                unitAccentColor: isDark ? const Color(0xFF34D399) : const Color(0xFF16A34A),
                unitAccentShadow: isDark ? const Color(0xFF059669) : const Color(0xFF15803D),
                onTap: () {},
              ),
              // In-progress 2/4 (Graphite/Ivory)
              LessonPathNode(
                titleFa: 'لطفاً و ممنون',
                iconType: LessonIconType.book,
                completions: 2,
                unlocked: true,
                isCurrentNext: false,
                unitAccentColor: isDark ? const Color(0xFFF4F4F5) : const Color(0xFF18181B),
                unitAccentShadow: isDark ? const Color(0xFFA1A1AA) : const Color(0xFF09090B),
                onTap: () {},
              ),
              // Locked node
              LessonPathNode(
                titleFa: 'درس ۲: rain, snow',
                iconType: LessonIconType.book,
                completions: 0,
                unlocked: false,
                isCurrentNext: false,
                onTap: () {},
              ),
              // Duolingo Legendary Gold 4/4 (static, crisp white sparkles, sunlit #FFC800, diagonal sheen)
              LessonPathNode(
                titleFa: 'سلام و خداحافظ',
                iconType: LessonIconType.star,
                completions: 4,
                unlocked: true,
                isCurrentNext: false,
                onTap: () {},
              ),
            ],
          ),
        ),
      );
    }

    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        home: Scaffold(
          backgroundColor: const Color(0xFF18181B),
          body: Center(
            child: RepaintBoundary(
              key: repaintKey,
              child: SizedBox(
                width: 980,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    buildRow(true),
                    const Divider(height: 2, color: Color(0xFF27272A)),
                    buildRow(false),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.runAsync(() async {
      final boundary = repaintKey.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final image = await boundary.toImage(pixelRatio: 1.5);
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      final bytes = byteData!.buffer.asUint8List();

      final outDir = Directory('../.visual_checks');
      if (!outDir.existsSync()) outDir.createSync(recursive: true);
      final outFile = File('${outDir.path}/golden_nodes_sheet.png');
      await outFile.writeAsBytes(bytes);
      expect(outFile.existsSync(), isTrue);
      expect(bytes.length, greaterThan(15000));
    });
  });
}
