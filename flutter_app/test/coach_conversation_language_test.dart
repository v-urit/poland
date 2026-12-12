import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:poland/data/curriculum/curriculum_repository.dart';
import 'package:poland/data/local/app_preferences.dart';
import 'package:poland/data/local/poland_database.dart';
import 'package:poland/data/local/poland_entities.dart';
import 'package:poland/data/models/coach_models.dart';
import 'package:poland/ui/screens/coach_screen.dart';
import 'package:poland/ui/theme/poland_theme.dart';
import 'package:poland/viewmodel/coach_controller.dart';
import 'package:poland/viewmodel/poland_controller.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    PolandDatabase.forceMemoryStore = true;
    SharedPreferences.setMockInitialValues({});
    CurriculumRepository.resetForTest();
    await PolandDatabase.instance.wipeAllUserData();
  });

  test('CurriculumRepository.getCourse preserves exact flag & metadata for unloaded languages', () async {
    // Simulate app startup when user switched active language to Spanish (only 'es' shard loaded)
    await CurriculumRepository.ensureLoaded(activeCourseId: 'es');

    expect(CurriculumRepository.isCourseLoaded('es'), isTrue);
    expect(CurriculumRepository.isCourseLoaded('en'), isFalse);
    expect(CurriculumRepository.isCourseLoaded('de'), isFalse);

    final en = CurriculumRepository.getCourse('en');
    expect(en.id, equals('en'));
    expect(en.flagEmoji, equals('🇬🇧'));
    expect(en.nameFa, equals('انگلیسی'));
    expect(en.ttsLanguageTag, equals('en-US'));

    final de = CurriculumRepository.getCourse('DE ');
    expect(de.id, equals('de'));
    expect(de.flagEmoji, equals('🇩🇪'));
    expect(de.nameFa, equals('آلمانی'));

    final fr = CurriculumRepository.getCourse('fr');
    expect(fr.id, equals('fr'));
    expect(fr.flagEmoji, equals('🇫🇷'));

    final es = CurriculumRepository.getCourse('es');
    expect(es.id, equals('es'));
    expect(es.flagEmoji, equals('🇪🇸'));
    expect(es.sections, isNotEmpty);
  });

  testWidgets('CoachScreen shows each conversation own language flag even after switching active course',
      (tester) async {
    tester.view.physicalSize = const Size(420, 820);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    late PolandController mainCtrl;
    late CoachController coachCtrl;

    await tester.runAsync(() async {
      // Simulate cold startup when user's active language is Spanish ('es'): ONLY 'es' shard loads
      await PolandDatabase.instance.upsertProfile(
        const UserProfileEntity(activeCourseId: 'es'),
      );
      await CurriculumRepository.ensureLoaded(activeCourseId: 'es');

      mainCtrl = PolandController();
      await mainCtrl.init();
      expect(mainCtrl.activeCourse.id, equals('es'));
      expect(CurriculumRepository.isCourseLoaded('en'), isFalse);
      expect(CurriculumRepository.isCourseLoaded('de'), isFalse);

      final now = DateTime.now().millisecondsSinceEpoch;
      await PolandDatabase.instance.upsertCoachConversation(
        CoachConversation(
          id: 'conv_en_1',
          accountKey: mainCtrl.activeAccountKey,
          courseId: 'en',
          title: 'گفتگو (انگلیسی)',
          lastMessage: 'Hello! How are you today?',
          createdAtMs: now - 3000,
          updatedAtMs: now - 1000,
        ),
      );
      await PolandDatabase.instance.upsertCoachConversation(
        CoachConversation(
          id: 'conv_de_1',
          accountKey: mainCtrl.activeAccountKey,
          courseId: 'de',
          title: 'گفتگو (آلمانی)',
          lastMessage: 'Guten Tag! Wie geht es dir?',
          createdAtMs: now - 2000,
          updatedAtMs: now - 500,
        ),
      );
      await PolandDatabase.instance.upsertCoachConversation(
        CoachConversation(
          id: 'conv_es_1',
          accountKey: mainCtrl.activeAccountKey,
          courseId: 'es',
          title: 'سلام',
          lastMessage: '¡Hola! ¿Cómo estás?',
          createdAtMs: now - 1000,
          updatedAtMs: now,
        ),
      );

      coachCtrl = CoachController();
      await coachCtrl.syncAccount(
        accountKey: mainCtrl.activeAccountKey,
        appSettings: const AppSettingsSnapshot(),
        forceReload: true,
      );
    });

    final boundaryKey = GlobalKey();
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<PolandController>.value(value: mainCtrl),
          ChangeNotifierProvider<CoachController>.value(value: coachCtrl),
        ],
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: PolandTheme.dark(),
          home: Directionality(
            textDirection: TextDirection.rtl,
            child: RepaintBoundary(
              key: boundaryKey,
              child: const Scaffold(
                body: CoachScreen(),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    // Each conversation MUST display its own language's flag (NOT three Spanish flags!)
    expect(find.text('🇬🇧'), findsOneWidget);
    expect(find.text('🇩🇪'), findsOneWidget);
    expect(find.text('🇪🇸'), findsOneWidget);

    // Capture visual proof PNG
    await tester.runAsync(() async {
      final boundary = boundaryKey.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final image = await boundary.toImage(pixelRatio: 1.0);
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      final outDir = Directory('../.visual_checks');
      if (!outDir.existsSync()) outDir.createSync(recursive: true);
      final outFile = File('${outDir.path}/coach_multilang_flags.png');
      await outFile.writeAsBytes(byteData!.buffer.asUint8List());
    });

    // Now open the English conversation while active app course is Spanish
    await tester.runAsync(() async {
      await coachCtrl.openConversation('conv_en_1');
    });
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    // Opened conversation MUST stay locked to English (NOT switch to Spanish!)
    expect(find.textContaining('مکالمه انگلیسی'), findsOneWidget);
    expect(CurriculumRepository.isCourseLoaded('en'), isTrue);

    mainCtrl.dispose();
    coachCtrl.dispose();
  });
}
