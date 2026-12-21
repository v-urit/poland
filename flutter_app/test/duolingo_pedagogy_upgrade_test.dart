import 'dart:typed_data';
import 'package:crypto/crypto.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:poland/system/art_index.dart';
import 'package:poland/system/audio_cache_stub.dart' as memory;
import 'package:poland/system/audio_pack_downloader.dart';
import 'package:poland/system/level_art_pack.dart';
import 'dart:ui' as ui;
import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:poland/data/curriculum/answer_grader.dart';
import 'package:poland/data/curriculum/cefr_vocab_bank_repository.dart';
import 'package:poland/data/curriculum/curriculum_repository.dart';
import 'package:poland/data/curriculum/dynamic_session_engine.dart';
import 'package:poland/data/curriculum/lesson_round_engine.dart';
import 'package:poland/data/curriculum/persian_pronunciation_engine.dart';
import 'package:poland/data/curriculum/visual_concept_catalog.dart';
import 'package:poland/data/curriculum/word_hint_resolver.dart';
import 'package:poland/data/local/poland_database.dart';
import 'package:poland/data/models/models.dart';
import 'package:poland/system/audio_feedback_manager.dart';
import 'package:poland/ui/components/tappable_gloss_text.dart';
import 'package:poland/ui/components/vector_object_art.dart';
import 'package:poland/ui/screens/lesson_screen.dart';
import 'package:poland/ui/theme/poland_theme.dart';
import 'package:poland/viewmodel/poland_controller.dart';

import 'support/visual_fonts.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    await loadVisualFonts();
    PolandDatabase.forceMemoryStore = true;
    AudioFeedbackManager.disableNativeAudioForTest = true;
    SharedPreferences.setMockInitialValues({});
    await CurriculumRepository.ensureLoaded();
    await PersianPronunciationEngine.ensureLoaded();
    WordHintResolver.invalidateCourseCache();
  });

  group('VisualConceptCatalog across all 9 languages', () {
    test('The example sense wins over homographs in the gloss', () {
      VisualConceptId? art(String w, String m) =>
          VisualConceptCatalog.match(targetText: w, meaningFa: m);
      expect(art('لَحْظة', 'لحظه، دم'), isNull);
      expect(art('secret', 'راز، سرّ'), isNull);
      expect(art('plan', 'برنامه، نقشه'), isNull);
      expect(art('palm', 'درخت نخل، کف دست'), VisualConceptId.u1f334);
      expect(art('sello', 'مُهر، تمبر'), VisualConceptId.officeStamp);
      expect(art('cajero', 'دستگاه خودپرداز، صندوقدار'), VisualConceptId.cashMachine);
      expect(art('piqûre', 'آمپول، نیش حشره'), VisualConceptId.mosquitoBiteSpot);
      expect(art('cabine', 'اتاق پرو، کابین'), VisualConceptId.fittingRoom);
    });

    test('Maps concrete physical objects in all 9 languages + Persian and skips abstract words', () {
      const concreteSamples = <(String target, String fa, VisualConceptId expected)>[
        ('coffee', 'قهوه', VisualConceptId.coffee),
        ('café', 'قهوه', VisualConceptId.coffee),
        ('Kaffee', 'قهوه', VisualConceptId.coffee),
        ('kahve', 'قهوه', VisualConceptId.coffee),
        ('قهوة', 'قهوه', VisualConceptId.coffee),
        ('кофе', 'قهوه', VisualConceptId.coffee),
        ('咖啡', 'قهوه', VisualConceptId.coffee),
        ('սուրճ', 'قهوه', VisualConceptId.coffee),
        ('Tee', 'چای', VisualConceptId.tea),
        ('Wasser', 'آب', VisualConceptId.water),
        ('Milch', 'شیر', VisualConceptId.milk),
        ('Zucker', 'شکر', VisualConceptId.sugar),
        ('Kekse', 'بیسکویت', VisualConceptId.cookie),
        ('bread', 'نان', VisualConceptId.bread),
        ('apple', 'سیب', VisualConceptId.apple),
        ('car', 'ماشین', VisualConceptId.car),
      ];

      for (final sample in concreteSamples) {
        final found = VisualConceptCatalog.match(
          targetText: sample.$1,
          meaningFa: sample.$2,
        );
        expect(found, sample.$3, reason: 'Expected ${sample.$3} for ${sample.$1}');
      }

      const abstractWords = <(String target, String fa)>[
        ('Hello', 'سلام'),
        ('Thank you', 'ممنون'),
        ('happy', 'خوشحال'),
        ('important', 'مهم'),
        ('please', 'لطفاً'),
      ];
      for (final abs in abstractWords) {
        final found = VisualConceptCatalog.match(
          targetText: abs.$1,
          meaningFa: abs.$2,
        );
        expect(found, isNull, reason: 'Abstract word "${abs.$1}" must not get object art');
      }
    });

    test('Shared artwork resolves across courses and keeps distinct nouns separate', () {
      expect(VisualConceptCatalog.match(meaningFa: 'پرستار'), VisualConceptId.nurse);
      for (final word in ['nurse', 'enfermera', 'Krankenschwester', 'infirmière', 'hemşire', 'ممرضة', 'медсестра', '护士', 'բուժքույր']) {
        expect(VisualConceptCatalog.match(targetText: word), VisualConceptId.nurse, reason: word);
      }
      expect(VisualConceptCatalog.match(meaningFa: 'مهندس'), VisualConceptId.engineer);
      for (final word in ['engineer', 'ingeniero', 'Ingenieur', 'ingénieur', 'mühendis', 'مهندس', 'инженер', '工程师', 'ինժեներ']) {
        expect(VisualConceptCatalog.match(targetText: word), VisualConceptId.engineer, reason: word);
      }
      expect(VisualConceptCatalog.match(meaningFa: 'فلفل دلمه‌ای'), VisualConceptId.bellPepper);
      for (final word in ['bell pepper', 'pimiento morrón', 'Paprikaschote', 'poivron', 'dolmalık biber', 'فلفل حلو', 'болгарский перец', '甜椒', 'քաղցր պղպեղ']) {
        expect(VisualConceptCatalog.match(targetText: word), VisualConceptId.bellPepper, reason: word);
      }
      expect(VisualConceptCatalog.match(meaningFa: 'مترو'), VisualConceptId.u1f687);
      expect(VisualConceptCatalog.match(targetText: 'subway'), VisualConceptId.u1f687);
      expect(VisualConceptCatalog.match(meaningFa: 'قطار'), VisualConceptId.train);
      expect(VisualConceptCatalog.match(targetText: 'garlic', meaningFa: 'سیر'), VisualConceptId.u1f9c4);
      expect(VisualConceptCatalog.match(targetText: 'full', meaningFa: 'سیر'), isNull);
    });

    test('New illustrations match complete glosses across all courses', () {
      for (final id in VisualConceptId.values.skip(496)) {
        expect(VisualConceptCatalog.match(meaningFa: id.defaultLabelFa), id, reason: id.name);
      }
      for (final word in ['kitchen', 'cocina', 'cuisine', 'Küche', 'مَطْبَخ', 'кухня', 'mutfak', '厨房', 'խոհանոց']) {
        expect(VisualConceptCatalog.match(targetText: word, meaningFa: 'آشپزخانه'), VisualConceptId.kitchen);
      }
      expect(VisualConceptCatalog.match(meaningFa: 'شیر آب'), VisualConceptId.tap);
      expect(VisualConceptCatalog.match(meaningFa: 'دندان‌پزشک'), VisualConceptId.dentist);
      expect(VisualConceptCatalog.match(meaningFa: 'ماشین لباس‌شویی'), VisualConceptId.washer);
      expect(VisualConceptCatalog.match(meaningFa: 'برنامه خرید کردن'), isNull);
    });

    test('Additional illustrated words resolve from the shared Persian gloss', () {
      for (final id in VisualConceptId.values.skip(560)) {
        expect(VisualConceptCatalog.match(meaningFa: id.defaultLabelFa), id);
      }
    });

    test('Distinguish a road turn from a screw and reuse synonyms', () {
      expect(VisualConceptCatalog.match(targetText: 'поворот', meaningFa: 'پیچ، گردش'), isNull);
      expect(VisualConceptCatalog.match(targetText: 'vida', meaningFa: 'پیچ'), VisualConceptId.cardScrew);
      expect(VisualConceptCatalog.match(meaningFa: 'دکه'), VisualConceptId.lexNewsstand);
    });

    test('Match distinct A1 places and household items across languages', () {
      for (final item in {
        'داروخانه': VisualConceptId.medicineShop,
        'بیمارستان': VisualConceptId.hospital,
        'درمانگاه': VisualConceptId.vocabClinic,
        'کافه': VisualConceptId.coffeeShop,
        'رستوران': VisualConceptId.restaurant,
        'لیوان': VisualConceptId.waterGlass,
        'فنجان': VisualConceptId.cup,
        'صبحانه': VisualConceptId.breakfastTray,
        'سوپرمارکت': VisualConceptId.u1f3ea,
      }.entries) {
        expect(VisualConceptCatalog.match(meaningFa: item.key), item.value);
      }
    });

    test('Reviewed vocabulary distinguishes words with identical Persian glosses', () {
      expect(VisualConceptCatalog.match(targetText: 'comb', meaningFa: 'شانه'), VisualConceptId.hairComb);
      expect(VisualConceptCatalog.match(targetText: 'мышь', meaningFa: 'موس رایانه / موش'), VisualConceptId.u1f5b1);
      expect(VisualConceptCatalog.match(targetText: 'قَمَر', meaningFa: 'ماه'), VisualConceptId.moon);
      expect(VisualConceptCatalog.match(targetText: 'month', meaningFa: 'ماه'), isNull);
      expect(VisualConceptCatalog.match(targetText: 'bar', meaningFa: 'بار، کافه‌رستوران'), VisualConceptId.barCounter);
      expect(VisualConceptCatalog.match(targetText: 'vez', meaningFa: 'بار، دفعه'), isNull);
    });

    test('Every HD image has a distinct content address', () {
      expect(artIndex.keys.toSet(), VisualConceptId.values.toSet());
      expect(artIndex.values.map((item) => item.$1).toSet().length, artIndex.length);
    });

    test('Image packs skip shared assets, recover corruption and respect pause', () async {
      final cache = memory.AudioFileCache();
      const id = VisualConceptId.reading;
      final bytes = Uint8List.fromList([1, 2, 3]);
      final digest = sha256.convert(bytes).toString();
      var requests = 0;
      final client = MockClient((req) async {
        requests++;
        expect(req.url.path, '/art/v1/$digest');
        return http.Response.bytes(requests == 1 ? [1, 2, 4] : bytes, 200);
      });
      final pack = LevelArtPack(cache, client, index: {id: (digest, bytes.length)});
      Future<void> run(PackDownloadCancelToken token) =>
          pack.download('https://example.org/', {id}, token, (_, __) {});
      await run(PackDownloadCancelToken()..cancel());
      expect(requests, 0);
      await expectLater(run(PackDownloadCancelToken()), throwsStateError);
      expect(await pack.read(id), isNull);
      await Future.wait([run(PackDownloadCancelToken()), run(PackDownloadCancelToken())]);
      expect(await pack.ready({id}), isTrue);
      await run(PackDownloadCancelToken());
      expect(requests, 2);
      await cache.writeBytes('art', digest, Uint8List(3), ext: 'webp');
      await run(PackDownloadCancelToken());
      expect(requests, 3);
      expect(await pack.read(id), bytes);
      await cache.clearAll();
      expect(await pack.ready({id}), isFalse);
      client.close();
    });

    test('A2 lesson vocabulary selects the reviewed downloadable art', () {
      const pairs = [
        ('infusión', 'دمنوش گیاهی', VisualConceptId.a2HerbalTea),
        ('lata', 'قوطی کنسرو', VisualConceptId.a2TinCan),
        ('سَخّان ماء', 'آبگرمکن', VisualConceptId.a2WaterHeater),
        ('Badehose', 'مایو مردانه', VisualConceptId.a2SwimShorts),
        ('Brettspiel', 'بازی رومیزی', VisualConceptId.a2BoardGame),
        ('volet', 'کرکره پنجره', VisualConceptId.a2Shutters),
        ('قاعةُ القِراءة', 'سالن مطالعه', VisualConceptId.a2ReadingRoom),
        ('placard', 'کمد دیواری', VisualConceptId.a2BuiltInWardrobe),
        ('villa', 'ویلا', VisualConceptId.a2Villa),
        ('péage', 'عوارضی جاده', VisualConceptId.a2TollBooth),
        ('cancha', 'زمین بازی', VisualConceptId.a2SportsCourt),
        ('parque de atracciones', 'شهربازی', VisualConceptId.a2AmusementPark),
        ('դհոլ', 'دهل ارمنی', VisualConceptId.a2Dhol),
        ('թոնիր', 'تنور سنتی', VisualConceptId.a2Tonir),
        ('костёр', 'آتش اردوگاه', VisualConceptId.a2Campfire),
        ('купе', 'کوپه قطار', VisualConceptId.a2TrainCompartment),
        ('дача', 'ویلای ییلاقی، باغ‌ویلا', VisualConceptId.a2Dacha),
        ('virage', 'پیچ جاده', VisualConceptId.a2RoadBend),
        ('navigasyon', 'مسیریاب', VisualConceptId.a2Gps),
        ('örgü', 'بافتنی', VisualConceptId.a2Knitting),
        ('meşe', 'درخت بلوط', VisualConceptId.a2OakTree),
        ('çınar', 'درخت چنار', VisualConceptId.a2PlaneTree),
        ('itfaiye', 'آتش‌نشانی', VisualConceptId.a2FireStation),
        ('comisaría', 'کلانتری', VisualConceptId.a2PoliceStation),
        ('Denkmal', 'بنای یادبود', VisualConceptId.a2Monument),
        ('monument', 'بنای یادبود، اثر تاریخی', VisualConceptId.a2Monument),
        ('monumento', 'بنای تاریخی، یادبود', VisualConceptId.a2Monument),
        ('monument', 'بنای تاریخی', VisualConceptId.a2Monument),
        ('կավագործություն', 'سفالگری', VisualConceptId.a2Pottery),
        ('seramik', 'سفالگری / سرامیک', VisualConceptId.a2Pottery),
        ('体育馆', 'سالن ورزشی، ورزشگاه سرپوشیده', VisualConceptId.a2IndoorArena),
        ('taksi durağı', 'ایستگاه تاکسی', VisualConceptId.a2TaxiRank),
        ('hız sınırı', 'محدودیت سرعت', VisualConceptId.a2SpeedLimit),
        ('levha', 'تابلوی راهنمایی و رانندگی', VisualConceptId.a2TrafficSign),
        ('señal', 'تابلو راهنمایی، علامت', VisualConceptId.a2TrafficSign),
        ('panneau', 'تابلوی راهنمایی', VisualConceptId.a2TrafficSign),
        ('korna', 'بوق خودرو', VisualConceptId.a2CarHorn),
        ('étiquette', 'برچسب قیمت', VisualConceptId.a2PriceTag),
        ('etiqueta', 'برچسب قیمت/مشخصات', VisualConceptId.a2PriceTag),
        ('պիտակ', 'برچسب قیمت / اتیکت', VisualConceptId.a2PriceTag),
        ('etiket', 'برچسب قیمت یا مشخصات', VisualConceptId.a2PriceTag),
        ('تَهْوِية', 'تهویه هوا', VisualConceptId.a2Ventilation),
        ('تَحْليل دَم', 'آزمایش خون', VisualConceptId.a2BloodTest),
        ('frost', 'یخبندان سبک، شبنم یخ‌زده', VisualConceptId.a2Frost),
        ('Frost', 'یخبندان / سرمازدگی', VisualConceptId.a2Frost),
        ('霜', 'شبنم یخ‌زده، یخبندان صبحگاهی', VisualConceptId.a2Frost),
        ('Beilage', 'دورچین غذا', VisualConceptId.a2SideDish),
        ('гарнир', 'دورچین، مخلفات کنار غذا', VisualConceptId.a2SideDish),
        ('moustache', 'سبیل', VisualConceptId.a2Moustache),
        ('bıyık', 'سبیل', VisualConceptId.a2Moustache),
        ('nota', 'نت موسیقی', VisualConceptId.a2MusicalNote),
        ('Altpapier', 'کاغذ باطله (بازیافتی)', VisualConceptId.a2WastePaper),
        ('Glasflasche', 'بطری شیشه‌ای', VisualConceptId.a2GlassBottle),
        ('shuttle', 'شاتل، اتوبوس رفت‌وبرگشت فرودگاه', VisualConceptId.a2AirportShuttle),
        ('Automat', 'دستگاه خودکار', VisualConceptId.a2TicketMachine),
        ('metal', 'فلز', VisualConceptId.a2Metal),
        ('Plastik', 'پلاستیک', VisualConceptId.a2Plastic),
        ('plástico', 'پلاستیک', VisualConceptId.a2Plastic),
        ('plastik', 'پلاستیک', VisualConceptId.a2Plastic),
      ];
      for (final (word, gloss, concept) in pairs) {
        final entry = CefrVocabEntry(
          id: 'a2_$word', courseId: 'test', levelCode: 'a2',
          word: word, meaningFa: gloss, posFa: 'اسم', topicFa: '',
          pronunciationFa: '', exampleTarget: '', exampleFa: '',
        );
        expect(LevelArtPack.select([entry], const []), {concept}, reason: word);
        expect(artIndex, contains(concept));
        expect(VectorObjectArt.artwork, contains(concept));
      }
    });

    test('Every concept has one unique cell in a decodable atlas', () async {
      final cells = VectorObjectArt.artwork;
      expect(cells.keys.toSet(), VisualConceptId.values.toSet());
      expect(cells.values.toSet(), List.generate(1408, (i) => i).toSet());
      final paths = cells.values.map(VectorObjectArt.assetFor).toSet();
      expect(paths, hasLength(23));
      for (final path in paths) {
        final bytes = await rootBundle.load(path);
        final codec = await ui.instantiateImageCodec(
          bytes.buffer.asUint8List(bytes.offsetInBytes, bytes.lengthInBytes),
        );
        final image = (await codec.getNextFrame()).image;
        final featured = path.endsWith('vocabulary.webp');
        expect(image.width, 640);
        expect(image.height, featured ? 480 : 640);
        image.dispose();
        codec.dispose();
      }
    });

    testWidgets('Every page renders from its first through last cell', (tester) async {
      final cells = VectorObjectArt.artwork;
      final paths = cells.values.map(VectorObjectArt.assetFor).toSet();
      for (final path in paths) {
        final ids = cells.keys.where((id) => VectorObjectArt.assetFor(cells[id]!) == path);
        await tester.pumpWidget(MaterialApp(home: Scaffold(body: Wrap(children: [
          for (final id in ids) VectorObjectArt(concept: id, size: 44),
        ]))));
        await tester.pumpAndSettle();
        expect(find.byType(Image), findsNWidgets(ids.length));
        expect(tester.takeException(), isNull);
      }
    });

    test('Pictograms use the complete meaning and avoid cross-language false positives', () {
      expect(VisualConceptCatalog.match(targetText: 'the', meaningFa: 'حرف تعریف'), isNull);
      expect(VisualConceptCatalog.match(targetText: 'in', meaningFa: 'در'), isNull);
      expect(VisualConceptCatalog.match(targetText: 'lion', meaningFa: 'شیر')?.symbol, '🦁');
      expect(VisualConceptCatalog.match(targetText: 'milk', meaningFa: 'شیر'), VisualConceptId.milk);
      for (final target in ['elephant','Elefant','éléphant','elefante','fil','слон','فيل','大象','փիղ']) {
        expect(VisualConceptCatalog.match(targetText: target, meaningFa: 'فیل')?.symbol, '🐘');
      }
      for (final concept in VisualConceptId.values) {
        expect(VisualConceptCatalog.fromKey(concept.name), concept);
        final choices = VisualConceptCatalog.distractorConceptsFor(correct: concept);
        expect({...choices, concept}.length, 4);
      }
    });

    test('FillBlank matcher resolves visual concept from sentence context', () {
      final found = VisualConceptCatalog.matchForBlank(
        correctAnswer: 'Kaffee',
        sentenceWithBlank: '___ mit Zucker, bitte!',
        translationFa: 'قهوه با شکر، لطفاً!',
      );
      expect(found, isNotNull);
      expect([VisualConceptId.coffee, VisualConceptId.sugar].contains(found), isTrue);
    });
  });

  group('WordHintResolver across all 9 languages', () {
    test('Resolves 1–3 concise Persian glosses for words across all 9 languages', () {
      expect(WordHintResolver.hintsForToken('Kaffee?', courseId: 'de'), contains('قهوه'));
      expect(WordHintResolver.hintsForToken('oder', courseId: 'de'), contains('یا'));
      expect(WordHintResolver.hintsForToken('cookies', courseId: 'en'), isNotEmpty);
      expect(WordHintResolver.hintsForToken('café', courseId: 'fr'), contains('قهوه'));
      expect(WordHintResolver.hintsForToken('agua', courseId: 'es'), contains('آب'));
      expect(WordHintResolver.hintsForToken('çay', courseId: 'tr'), contains('چای'));
      expect(WordHintResolver.hintsForToken('ماء', courseId: 'ar'), contains('آب'));
      expect(WordHintResolver.hintsForToken('кофе', courseId: 'ru'), contains('قهوه'));
      expect(WordHintResolver.hintsForToken('սուրճ', courseId: 'hy'), contains('قهوه'));

      final zhTokens = WordHintResolver.tokenize('茶还是咖啡？', courseId: 'zh');
      expect(zhTokens.any((t) => t.display == '茶' && t.hasHint), isTrue);
      expect(zhTokens.any((t) => t.display == '咖啡' && t.hasHint), isTrue);
      expect(zhTokens.last.display, '？');
      expect(zhTokens.last.hasHint, isFalse);
      final mixed = WordHintResolver.tokenize('茶！ 咖啡🍵', courseId: 'zh');
      expect(mixed.map((t) => t.display), ['茶', '！', ' ', '咖啡', '🍵']);
    });
  });

  group('So-Close orange partial-correct grading & controller retry', () {
    test('AnswerGrader flags missing token in multi-word sentence as isSoClose', () {
      const wb = WordBankExercise(
        id: 'wb_so_close',
        promptFa: 'ترجمه کن',
        targetText: 'بیسکویت و چای، خداحافظ.',
        orderedTokens: ['Cookies', 'and', 'tea', 'bye'],
        distractors: ['water', 'please'],
        grammarTipFa: '',
      );

      final outcome = AnswerGrader.grade(
        exercise: wb,
        userAnswer: 'Cookies tea bye',
        courseId: 'en',
      );
      expect(outcome.isCorrect, isFalse);
      expect(outcome.isSoClose, isTrue);
      expect(outcome.missingTokens, contains('and'));

      final completelyWrong = AnswerGrader.grade(
        exercise: wb,
        userAnswer: 'water please',
        courseId: 'en',
      );
      expect(completelyWrong.isCorrect, isFalse);
      expect(completelyWrong.isSoClose, isFalse);
    });

    test('PolandController keeps hearts and retries same exercise on isSoClose', () async {
      final ctrl = PolandController();
      await ctrl.init();

      const wb = WordBankExercise(
        id: 'wb_ctrl_test',
        promptFa: 'چیدن کلمات',
        targetText: 'چای یا قهوه؟',
        orderedTokens: ['Tea', 'or', 'coffee'],
        distractors: ['water'],
        grammarTipFa: '',
      );

      ctrl.activeSession = const ActiveLessonSession(
        titleFa: 'آزمون نزدیک بود',
        subtitleFa: 'مرحله آزمایشی',
        courseId: 'en',
        ttsLanguageTag: 'en-US',
        exercises: [wb],
      );

      final heartsBefore = ctrl.profile.hearts;
      await ctrl.submitAnswer('Tea coffee');

      final sess = ctrl.activeSession!;
      expect(ctrl.profile.hearts, heartsBefore);
      expect(sess.wrongCount, 0);
      expect(sess.outOfHearts, isFalse);
      expect(sess.feedback, isNotNull);
      expect(sess.feedback!.isSoClose, isTrue);
      expect(sess.currentIndex, 0);

      ctrl.retryCurrentExercise();
      expect(ctrl.activeSession!.feedback, isNull);
      expect(ctrl.activeSession!.currentIndex, 0);

      await ctrl.submitAnswer('Tea or coffee');
      expect(ctrl.activeSession!.feedback!.isCorrect, isTrue);
    });
  });

  group('Engine upgrades across all 9 languages', () {
    test('LessonRoundEngine generates ChatComplete in Round 2 for all 9 courses and ImageSelect on concrete rounds', () {
      for (final course in CurriculumRepository.allCourses) {
        final cid = course.id;
        final lesson = course.sections.first.units.first.lessons.first;
        final r1 = LessonRoundEngine.buildExercisesForRound(
          lesson: lesson,
          completionCount: 0,
          courseId: cid,
        );
        final r2 = LessonRoundEngine.buildExercisesForRound(
          lesson: lesson,
          completionCount: 1,
          courseId: cid,
        );
        expect(r1.isNotEmpty, isTrue, reason: '$cid r1');
        expect(r2.whereType<ChatCompleteExercise>().isNotEmpty, isTrue, reason: '$cid r2 chat');
      }
    });

    test('Ora stays on topic and gives a meaningful target-language reply', () {
      final cafe = LessonRoundEngine.contextChat(
        id: 'coffee', courseId: 'de', seed: 1,
        lines: const [('Kaffee', 'قهوه'), ('Tee', 'چای')],
      );
      expect(cafe.speakerLineTarget, 'Tee oder Kaffee?');
      expect(cafe.correctAnswer, 'Tee, bitte!');
      final school = LessonRoundEngine.contextChat(
        id: 'school', courseId: 'de', seed: 0,
        lines: const [('Ich lese ein Buch.', 'کتابی می‌خوانم.'), ('Ich schreibe.', 'می‌نویسم.')],
      );
      expect(school.speakerLineFa, contains('کتابی'));
      expect(school.correctAnswer, 'Ich lese ein Buch.');
      expect(school.options.toSet(), hasLength(2));
    });

    test('DynamicSessionEngine injects ImageSelect, ChatComplete, and isPreviousMistake reviews cleanly', () {
      CefrVocabEntry entry(String word, String meaning, String example, String translation) =>
          CefrVocabEntry(
            id: 'en_a1_$word',
            word: word,
            courseId: 'en',
            levelCode: 'a1',
            meaningFa: meaning,
            posFa: 'اسم',
            topicFa: word == 'book' ? 'مدرسه' : 'خوراکی‌ها',
            pronunciationFa: '',
            exampleTarget: example,
            exampleFa: translation,
          );
      final pool = [
        entry('coffee', 'قهوه', 'Coffee with milk, please.', 'قهوه با شیر، لطفاً.'),
        entry('tea', 'چای', 'Tea or coffee?', 'چای یا قهوه؟'),
        entry('water', 'آب', 'I want cold water.', 'آب سرد می‌خواهم.'),
        entry('milk', 'شیر', 'Milk and sugar.', 'شیر و شکر.'),
        entry('sugar', 'شکر', 'Tea with sugar.', 'چای با شکر.'),
        entry('bread', 'نان', 'Fresh warm bread.', 'نان گرم تازه.'),
        entry('apple', 'سیب', 'A red apple.', 'یک سیب قرمز.'),
        entry('book', 'کتاب', 'Read a good book.', 'یک کتاب خوب بخوان.'),
      ];
      const lesson = LessonItem(
        id: 'dyn_en_u1_l1',
        unitId: 'dyn_en_u1',
        titleFa: 'کافه و نوشیدنی',
        orderIndex: 1,
        topicFa: 'خوراکی‌ها',
        iconType: LessonIconType.book,
        exercises: [],
        isDynamicVocab: true,
        cefrLevelCode: 'a1',
        vocabStartIndex: 0,
        vocabEndIndex: 8,
      );
      const weak = [
        WeakWordCandidate(targetWord: 'cookie', meaningFa: 'بیسکویت'),
      ];

      final r1 = DynamicSessionEngine.buildDynamicVocabSession(
        lesson: lesson,
        lessonEntries: pool,
        levelPool: pool,
        completionCount: 0,
        courseId: 'en',
        weakCandidates: weak,
      );
      final r2 = DynamicSessionEngine.buildDynamicVocabSession(
        lesson: lesson,
        lessonEntries: pool,
        levelPool: pool,
        completionCount: 1,
        courseId: 'en',
        weakCandidates: weak,
      );

      expect(r1.whereType<VocabIntroExercise>().every((e) =>
          e.exampleTarget.isNotEmpty && e.exampleFa.isNotEmpty), isTrue);
      expect(r1.length, inInclusiveRange(12, 16));
      expect(r1.whereType<ImageSelectExercise>().length, 1);
      expect(r1.whereType<MultipleChoiceExercise>().any((m) => m.isPreviousMistake), isTrue);
      expect(r2.length, inInclusiveRange(12, 16));
      expect(r2.whereType<ChatCompleteExercise>().length, 1);
    });
  });

  group('UI widget checks: TappableGlossText, ImageSelect, ChatComplete, So-Close Banner', () {
    test('Speech retries do not lose hearts or complete the exercise', () async {
      final ctrl = PolandController();
      await ctrl.init();
      final hearts = ctrl.profile.hearts;
      ctrl.activeSession = const ActiveLessonSession(
        titleFa: 'تمرین', subtitleFa: '', courseId: 'ru', ttsLanguageTag: 'ru-RU',
        exercises: [SpeakingExercise(id: 'voice', promptFa: 'تکرار کن', targetText: 'Я хочу чая',
            meaningFa: 'چای می‌خواهم', grammarTipFa: '')],
      );
      for (final text in ['', 'hello', 'Я хочу', 'Я хочу кофе']) {
        expect(ctrl.speechRetryHint(text), isNotNull);
        expect(ctrl.profile.hearts, hearts);
        expect(ctrl.activeSession!.feedback, isNull);
      }
      expect(ctrl.speechRetryHint('Я хочу чая.'), isNull);
      ctrl.dispose();
    });

    testWidgets('TappableGlossText opens floating Persian gloss popover when tapped', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: PolandTheme.light(),
          home: const Scaffold(
            body: Center(
              child: TappableGlossText(
                text: 'Tee oder Kaffee?',
                courseId: 'de',
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Tee'));
      await tester.pumpAndSettle();

      expect(find.text('چای'), findsOneWidget);
    });

    testWidgets('LessonScreen renders ImageSelectExercise 2x2 art, ChatComplete, and orange So-Close banner', (tester) async {
      tester.view.physicalSize = const Size(412, 915);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final ctrl = PolandController();
      await ctrl.init();

      const imgEx = ImageSelectExercise(
        id: 'ui_img_1',
        promptFa: 'کدام تصویر این عبارت را نشان می‌دهد؟',
        targetText: 'coffee',
        correctConceptKey: 'coffee',
        options: [
          ImageChoiceOption(conceptKey: 'coffee', labelTarget: 'coffee', labelFa: 'قهوه'),
          ImageChoiceOption(conceptKey: 'tea', labelTarget: 'tea', labelFa: 'چای'),
          ImageChoiceOption(conceptKey: 'water', labelTarget: 'water', labelFa: 'آب'),
          ImageChoiceOption(conceptKey: 'milk', labelTarget: 'milk', labelFa: 'شیر'),
        ],
        grammarTipFa: 'coffee یعنی قهوه',
      );

      const chatEx = ChatCompleteExercise(
        id: 'ui_chat_1',
        promptFa: 'گفت‌وگو رو کامل کن',
        speakerLineTarget: 'Tea or coffee?',
        speakerLineFa: 'چای یا قهوه؟',
        options: ['Tea, please!', 'Hello!'],
        correctAnswer: 'Tea, please!',
        grammarTipFa: 'please یعنی لطفاً',
        speakerAvatarSeed: 2,
      );

      const wbEx = WordBankExercise(
        id: 'ui_wb_1',
        promptFa: 'این جمله رو ترجمه کن',
        targetText: 'چای یا قهوه؟',
        orderedTokens: ['Tea', 'or', 'coffee'],
        distractors: ['water'],
        grammarTipFa: '',
        isPreviousMistake: true,
      );

      ctrl.activeSession = const ActiveLessonSession(
        titleFa: 'درس آزمایشی',
        subtitleFa: 'مرحله ۱',
        courseId: 'en',
        ttsLanguageTag: 'en-US',
        exercises: [imgEx, chatEx, wbEx],
      );

      final lessonKey = GlobalKey();
      await tester.pumpWidget(
        ChangeNotifierProvider<PolandController>.value(
          value: ctrl,
          child: MaterialApp(
            theme: PolandTheme.light(),
            home: RepaintBoundary(
              key: lessonKey,
              child: const Directionality(
                textDirection: TextDirection.rtl,
                child: LessonScreen(),
              ),
            ),
          ),
        ),
      );
      await tester.pump();

      // 1. ImageSelectExercise shows 4 VectorObjectArt illustrations
      expect(find.byType(VectorObjectArt), findsNWidgets(4));

      await tester.pump(const Duration(milliseconds: 320));
      await captureVisual(tester, lessonKey, '../.visual_checks/lesson_image.png');

      // Advance to ChatCompleteExercise
      await tester.tap(find.byKey(const ValueKey('image-coffee')));
      await tester.pump(const Duration(milliseconds: 200));
      await tester.tap(find.text('بررسی پاسخ'));
      await tester.pump(const Duration(milliseconds: 260));
      expect(ctrl.activeSession!.feedback!.isCorrect, isTrue);
      await tester.pump();
      expect(find.text('ادامه'), findsOneWidget);
      await ctrl.advanceExercise();
      await tester.pump();

      // 2. ChatCompleteExercise shows speaker bubble and reply options
      expect(find.text('گفت‌وگو رو کامل کن'), findsOneWidget);
      expect(find.text('Tea, please!'), findsOneWidget);
      expect(find.text('Hello!'), findsOneWidget);

      // Advance to WordBankExercise with isPreviousMistake + So-Close trigger
      await tester.pump(const Duration(milliseconds: 260));
      await captureVisual(tester, lessonKey, '../.visual_checks/lesson_dialogue.png');
      await tester.tap(find.text('Tea, please!'));
      await tester.pump();
      await tester.tap(find.text('بررسی پاسخ'));
      await tester.pump(const Duration(milliseconds: 260));
      expect(ctrl.activeSession!.feedback!.isCorrect, isTrue);
      await tester.pump();
      await ctrl.advanceExercise();
      await tester.pump();

      expect(find.text('اشتباه قبلی'), findsOneWidget);
      await tester.pump(const Duration(milliseconds: 300));
      await tester.tap(find.text('Tea'));
      await tester.pump();
      await tester.tap(find.text('coffee'));
      await tester.pump();
      await tester.tap(find.text('بررسی پاسخ'));
      await tester.pump();

      expect(find.text('نزدیک بود! دوباره امتحان کن'), findsOneWidget);
      expect(find.text('تلاش دوباره'), findsOneWidget);

      await tester.pump(const Duration(milliseconds: 320));
      await captureVisual(tester, lessonKey, '../.visual_checks/lesson_retry.png');
      await tester.tap(find.text('تلاش دوباره'));
      await tester.pump();
      expect(find.text('نزدیک بود! دوباره امتحان کن'), findsNothing);
      // The selected words survive the retry. Move coffee after the missing "or".
      for (final word in ['coffee', 'or', 'coffee']) {
        await tester.tap(find.text(word));
        await tester.pump();
      }
      await tester.tap(find.text('بررسی پاسخ'));
      await tester.pump();
      expect(ctrl.activeSession!.feedback!.isCorrect, isTrue);
    });
  });
}
