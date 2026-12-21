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
      expect(VisualConceptCatalog.match(targetText: 'поворот', meaningFa: 'پیچ، گردش'), VisualConceptId.a2RoadBend);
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

    test('Cross-level lesson vocabulary selects the reviewed downloadable art', () {
      const pairs = [
        ('ru_a2_0218', 'домофон', 'آیفون درِ ساختمان', VisualConceptId.artDoorIntercom),
        ('ar_a2_0281', 'دِهان', 'رنگ ساختمان، نقاشی دیوار', VisualConceptId.artHousePaint),
        ('ru_a2_0240', 'краска', 'رنگ (نقاشی یا ساختمان)', VisualConceptId.artHousePaint),
        ('es_a2_0138', 'trapo', 'دستمال نظافت', VisualConceptId.artCleaningCloth),
        ('ru_a2_0230', 'тряпка', 'دستمال نظافت', VisualConceptId.artCleaningCloth),
        ('ru_a2_0235', 'посуда', 'ظروف آشپزخانه', VisualConceptId.artDishes),
        ('zh_a2_0183', '厨具', 'وسایل آشپزخانه', VisualConceptId.artUtensils),
        ('en_a2_0369', 'appliance', 'لوازم برقی خانگی', VisualConceptId.artAppliances),
        ('es_a2_0108', 'comedor', 'اتاق غذاخوری', VisualConceptId.artDiningRoom),
        ('ru_a2_0225', 'кладовка', 'انباری کوچک داخل خانه', VisualConceptId.artPantry),
        ('zh_a2_0120', '房卡', 'کارت کلید اتاق هتل', VisualConceptId.artHotelKey),
        ('fr_a2_0310', 'guide', 'راهنمای سفر، کتاب راهنما', VisualConceptId.artTravelGuide),
        ('ru_a2_0320', 'путеводитель', 'کتاب راهنمای سفر', VisualConceptId.artTravelGuide),
        ('es_a2_0199', 'consigna', 'امانات چمدان', VisualConceptId.artLuggageLockers),
        ('fr_a2_0280', 'rayon', 'قفسه فروشگاه، بخش', VisualConceptId.artStoreAisle),
        ('tr_a2_0277', 'reyon', 'بخش یا راهروی کالا در فروشگاه', VisualConceptId.artStoreAisle),
        ('de_a2_0163', 'Kaufhaus', 'فروشگاه بزرگ چندطبقه', VisualConceptId.artDepartmentStore),
        ('fr_a2_0202', 'studio', 'آپارتمان یک‌اتاقه (استودیو)', VisualConceptId.artStudioFlat),
        ('fr_a2_0412', 'amphithéâtre', 'سالن آمفی‌تئاتر دانشگاه', VisualConceptId.artLectureHall),
        ('tr_a2_0449', 'çarşı', 'بازار سرپوشیده یا محلی', VisualConceptId.artCoveredBazaar),
        ('ru_a2_0219', 'подоконник', 'لبه پنجره، طاقچه پنجره', VisualConceptId.artWindowSill),
        ('ar_a2_0289', 'عِمارة', 'ساختمان مسکونی، آپارتمان‌سازی', VisualConceptId.artApartmentBlock),
        ('tr_a2_0698', 'kitap fuarı', 'نمایشگاه کتاب', VisualConceptId.artBookFair),
        ('ar_b1_1122', 'مَعْرِضُ الكِتاب', 'نمایشگاه کتاب', VisualConceptId.artBookFair),
        ('de_b1_0786', 'Buchmesse', 'نمایشگاه کتاب', VisualConceptId.artBookFair),
        ('hy_b1_0874', 'գրքի տոնավաճառ', 'نمایشگاه کتاب', VisualConceptId.artBookFair),
        ('ru_b1_0900', 'книжная ярмарка', 'نمایشگاه کتاب', VisualConceptId.artBookFair),
        ('es_a2_0289', 'oficina central', 'دفتر مرکزی', VisualConceptId.artHeadquarters),
        ('ar_b1_0585', 'مَقَرّ رَئيسِيّ', 'دفتر مرکزی', VisualConceptId.artHeadquarters),
        ('en_b1_0465', 'headquarters', 'دفتر مرکزی، ستاد اصلی', VisualConceptId.artHeadquarters),
        ('tr_b1_0236', 'merkez ofis', 'دفتر مرکزی', VisualConceptId.artHeadquarters),
        ('zh_b1_0246', '总部', 'دفتر مرکزی، ستاد اصلی', VisualConceptId.artHeadquarters),
        ('de_b2_0056', 'Zentrale', 'دفتر مرکزی', VisualConceptId.artHeadquarters),
        ('es_b2_0462', 'sede central', 'دفتر مرکزی', VisualConceptId.artHeadquarters),
        ('fr_b2_0022', 'siège', 'دفتر مرکزی', VisualConceptId.artHeadquarters),
        ('fr_a2_0253', 'chèque', 'چک بانکی', VisualConceptId.artCheque),
        ('ar_b1_0565', 'شِيك', 'چک بانکی', VisualConceptId.artCheque),
        ('es_b1_0254', 'cheque', 'چک بانکی', VisualConceptId.artCheque),
        ('es_a2_0405', 'factura', 'قبض، فاکتور', VisualConceptId.artInvoice),
        ('fr_a2_0263', 'facture', 'فاکتور، قبض', VisualConceptId.artInvoice),
        ('en_b1_0577', 'invoice', 'فاکتور رسمی', VisualConceptId.artInvoice),
        ('hy_b1_0279', 'հաշիվ-ապրանքագիր', 'فاکتور رسمی', VisualConceptId.artInvoice),
        ('fr_a2_0168', 'porc', 'گوشت خوک', VisualConceptId.artPork),
        ('es_a2_0531', 'cristal', 'شیشه، بلور', VisualConceptId.artGlassPane),
        ('ar_b1_1055', 'ساعة ذَكِيّة', 'ساعت هوشمند', VisualConceptId.artSmartwatch),
        ('en_b1_0834', 'smartwatch', 'ساعت هوشمند', VisualConceptId.artSmartwatch),
        ('tr_b1_0642', 'akıllı saat', 'ساعت هوشمند', VisualConceptId.artSmartwatch),
        ('ar_b1_1095', 'كابِل شَحْن', 'کابل شارژ', VisualConceptId.artChargingCable),
        ('ar_b1_1056', 'طابِعة ثُلاثِيّةُ الأَبْعاد', 'چاپگر سه‌بعدی', VisualConceptId.artPrinter3d),
        ('tr_b1_1346', 'üç boyutlu yazıcı', 'چاپگر سه‌بعدی', VisualConceptId.artPrinter3d),
        ('ar_b1_1239', 'شَريحة إِليكْترونِيّة', 'تراشه الکترونیکی، چیپ', VisualConceptId.artMicrochip),
        ('en_b1_0755', 'chip', 'تراشه الکترونیکی', VisualConceptId.artMicrochip),
        ('tr_b1_1344', 'çip', 'تراشه الکترونیکی', VisualConceptId.artMicrochip),
        ('zh_b1_0357', '芯片', 'تراشه الکترونیکی، چیپ', VisualConceptId.artMicrochip),
        ('de_b2_0418', 'Mikrochip', 'ریزتراشه الکترونیکی', VisualConceptId.artMicrochip),
        ('fr_b2_0803', 'puce', 'تراشه الکترونیکی', VisualConceptId.artMicrochip),
        ('ar_b1_1141', 'عود', 'ساز عود (بربط)', VisualConceptId.artOud),
        ('ar_b1_1142', 'قانون موسِيقِيّ', 'ساز قانون', VisualConceptId.artQanun),
        ('ar_b1_1216', 'مَحَطّة فَضائِيّة', 'ایستگاه فضایی', VisualConceptId.artSpaceStation),
        ('zh_b2_0754', '空间站', 'ایستگاه فضایی', VisualConceptId.artSpaceStation),
        ('ar_b1_1215', 'مَرْكَبة فَضائِيّة', 'فضاپیما', VisualConceptId.artSpacecraft),
        ('ar_b1_0911', 'سَيّارة كَهْرَبائِيّة', 'خودروی برقی', VisualConceptId.artElectricCar),
        ('de_b1_0808', 'Elektroauto', 'خودروی برقی', VisualConceptId.artElectricCar),
        ('tr_b1_0842', 'elektrikli araç', 'خودروی برقی', VisualConceptId.artElectricCar),
        ('es_b2_1452', 'vehículo eléctrico', 'خودروی برقی', VisualConceptId.artElectricCar),
        ('hy_b2_0927', 'էլեկտրամոբիլ', 'خودروی برقی', VisualConceptId.artElectricCar),
        ('ar_c1_2455', 'السَّيّاراتُ الكَهْرَبائِيّةُ النَّظيفة', 'خودروهای برقی کم‌آلاینده', VisualConceptId.artElectricCar),
        ('ar_b1_0922', 'سَدّ مائِيّ', 'سد آبی', VisualConceptId.artDam),
        ('fr_b2_1351', 'barrage', 'سد آبی و نیروگاهی', VisualConceptId.artDam),
        ('ar_b1_0932', 'شِعاب مَرْجانِيّة', 'صخره‌های مرجانی', VisualConceptId.artCoralReef),
        ('en_b1_1008', 'reef', 'صخره مرجانی', VisualConceptId.artCoralReef),
        ('de_b2_0667', 'Korallenriff', 'صخره مرجانی', VisualConceptId.artCoralReef),
        ('es_b2_1163', 'arrecife de coral', 'صخره مرجانی', VisualConceptId.artCoralReef),
        ('ru_b2_1205', 'коралловый риф', 'صخره مرجانی دریایی', VisualConceptId.artCoralReef),
        ('es_c1_2508', 'arrecife coralino', 'آب‌سنگ و صخره مرجانی', VisualConceptId.artCoralReef),
        ('fr_c1_1519', 'récif corallien', 'صخره مرجانی', VisualConceptId.artCoralReef),
        ('ar_b2_1454', 'جِهازُ تَنَفُّس', 'دستگاه تنفس مصنوعی (ونتیلاتور)', VisualConceptId.artVentilator),
        ('de_c1_0798', 'Glasfaserkabel', 'کابل فیبر نوری', VisualConceptId.artOpticalFiber),
        ('ar_b2_1627', 'رُوبوت صِناعِيّ', 'ربات صنعتی', VisualConceptId.artIndustrialRobot),
        ('tr_b2_1474', 'endüstriyel robot', 'ربات صنعتی', VisualConceptId.artIndustrialRobot),
        ('de_c1_0773', 'Industrieroboter', 'ربات صنعتی', VisualConceptId.artIndustrialRobot),
        ('es_b1_0918', 'molino eólico', 'توربین بادی', VisualConceptId.artWindTurbine),
        ('fr_b1_0383', 'éolienne', 'توربین بادی', VisualConceptId.artWindTurbine),
        ('ru_b1_0743', 'ветряная турбина', 'توربین بادی', VisualConceptId.artWindTurbine),
        ('ar_b2_1878', 'تُورْبين هَوائِيّ', 'توربین بادی', VisualConceptId.artWindTurbine),
        ('de_b2_0656', 'Windrad', 'توربین بادی', VisualConceptId.artWindTurbine),
        ('es_b2_1231', 'aerogenerador', 'توربین بادی مولد برق', VisualConceptId.artWindTurbine),
        ('ru_b2_1131', 'ветрогенератор', 'توربین بادی تولید برق', VisualConceptId.artWindTurbine),
        ('de_c1_1156', 'Windenergieanlage', 'توربین بادی مدرن', VisualConceptId.artWindTurbine),
        ('ar_b2_1877', 'مَحَطّة طاقة شَمْسِيّة', 'نیروگاه خورشیدی', VisualConceptId.artSolarPlant),
        ('hy_b2_0899', 'արևային կայան', 'نیروگاه خورشیدی', VisualConceptId.artSolarPlant),
        ('ru_b2_1130', 'солнечная электростанция', 'نیروگاه خورشیدی', VisualConceptId.artSolarPlant),
        ('hy_c1_2106', 'արևային ֆոտովոլտային կայան', 'نیروگاه خورشیدی فتوولتائیک', VisualConceptId.artSolarPlant),
        ('de_c2_4613', 'Solarkraftwerk', 'نیروگاه خورشیدی کلان', VisualConceptId.artSolarPlant),
        ('fr_b2_0901', 'ordinateur quantique', 'رایانه کوانتومی', VisualConceptId.artQuantumComputer),
        ('tr_b2_1267', 'kuantum bilgisayar', 'رایانه کوانتومی', VisualConceptId.artQuantumComputer),
        ('de_c1_0751', 'Quantencomputer', 'رایانه کوانتومی', VisualConceptId.artQuantumComputer),
        ('de_c2_2854', 'Quantenrechner', 'رایانه کوانتومی', VisualConceptId.artQuantumComputer),
        ('es_c1_2087', 'telescopio infrarrojo', 'تلسکوپ فروسرخ فضایی', VisualConceptId.artInfraredTelescope),
        ('en_b2_1264', 'baton', 'چوب رهبری ارکستر', VisualConceptId.artBaton),
        ('de_c2_3422', 'Baton', 'چوب رهبری ارکستر', VisualConceptId.artBaton),
        ('en_c1_2778', 'belfry', 'برج ناقوس کلیسا', VisualConceptId.artBellTower),
        ('ar_b1_0733', 'جِهاز هَضْمِيّ', 'دستگاه گوارش', VisualConceptId.artDigestiveSystem),
        ('ar_b1_0734', 'جِهاز تَنَفُّسِيّ', 'دستگاه تنفسی', VisualConceptId.artRespiratorySystem),
        ('fr_b2_1123', 'système respiratoire', 'دستگاه تنفسی', VisualConceptId.artRespiratorySystem),
        ('zh_b2_0831', '呼吸系统', 'دستگاه تنفسی', VisualConceptId.artRespiratorySystem),
        ('hy_c1_1410', 'երկաթբետոնե կարկաս', 'اسکلت بتنی مسلح', VisualConceptId.artConcreteFrame),
        ('de_c2_4556', 'Stahlbetonskelett', 'اسکلت بتن‌آرمه', VisualConceptId.artConcreteFrame),
        ('ru_c1_4128', 'жидкостный ракетный двигатель', 'موتور موشک سوخت مایع', VisualConceptId.artRocketEngine),
        ('hy_c2_2039', 'հեղուկ վառելիքով հրթիռային շարժիչ', 'موتور موشک سوخت مایع', VisualConceptId.artRocketEngine),
        ('de_a2_0241', 'Schalter', 'باجه (فروش بلیط یا پذیرش)', VisualConceptId.vocabTicketBooth),
        ('tr_a2_0500', 'bilet makinesi', 'دستگاه فروش بلیط و شارژ کارت', VisualConceptId.a2TicketMachine),
        ('hy_a2_0173', 'տոպրակ', 'کیسه / ساک خرید', VisualConceptId.vocabShoppingBag),
        ('zh_a2_0387', '剧场', 'سالن تئاتر، تماشاخانه', VisualConceptId.theatreStage),
        ('es_a2_0250', 'quiosco', 'دکه روزنامه‌فروشی', VisualConceptId.lexNewsstand),
        ('ar_b1_0794', 'غُرْفةُ العَمَلِيّات', 'اتاق عمل', VisualConceptId.operatingRoom),
      ];
      for (final (id, word, gloss, concept) in pairs) {
        final entry = CefrVocabEntry(
          id: id, courseId: id.substring(0, 2), levelCode: id.substring(3, 5),
          word: word, meaningFa: gloss, posFa: 'اسم', topicFa: '',
          pronunciationFa: '', exampleTarget: '', exampleFa: '',
        );
        expect(LevelArtPack.select([entry], const []), {concept}, reason: word);
        expect(artIndex, contains(concept));
        expect(VectorObjectArt.artwork, contains(concept));
      }
    });

    test('School, travel and technology vocabulary selects the reviewed downloadable art', () {
      const pairs = [
        ('ar_a2_0380', "مُنْتَج", "محصول، کالا", VisualConceptId.artMerchandise),
        ('ar_a2_0381', "بِضاعة", "کالا، جنس", VisualConceptId.artMerchandise),
        ('ar_a2_0396', "بَاقي المَبْلَغ", "بقیه پول، خرده‌پول برگشتی", VisualConceptId.artCashChange),
        ('ar_a2_0566', "عَقْدُ عَمَل", "قرارداد کار", VisualConceptId.contractDoc),
        ('de_a2_0007', "Erdgeschoss", "طبقه همکف", VisualConceptId.artGroundFloor),
        ('de_a2_0106', "Zutat", "ماده اولیه (آشپزی)", VisualConceptId.artIngredients),
        ('de_a2_0143', "Portion", "پرس (غذا)", VisualConceptId.platedMeal),
        ('de_a2_0159', "Wechselgeld", "بقیه پول", VisualConceptId.artCashChange),
        ('de_a2_0180', "Produkt", "محصول / کالا", VisualConceptId.artMerchandise),
        ('de_a2_0181', "Ware", "کالا / جنس", VisualConceptId.artMerchandise),
        ('de_a2_0251', "Arbeitsplatz", "محل کار / میز کار", VisualConceptId.artWorkstation),
        ('de_a2_0293', "Kopie", "کپی / رونوشت", VisualConceptId.artPhotocopy),
        ('de_a2_0296', "Amt", "اداره دولتی", VisualConceptId.artGovernmentOffice),
        ('de_a2_0297', "Behörde", "سازمان / نهاد دولتی", VisualConceptId.artGovernmentOffice),
        ('de_a2_0446', "Rätsel", "معما / جدول", VisualConceptId.artCrossword),
        ('en_a2_0130', "goods", "کالاها، اجناس", VisualConceptId.artMerchandise),
        ('en_a2_0420', "recipe", "دستور پخت", VisualConceptId.artCookbook),
        ('en_a2_0434', "portion", "پرس غذا، سهم", VisualConceptId.platedMeal),
        ('en_a2_0435', "ingredient", "ماده اولیه (غذا)", VisualConceptId.artIngredients),
        ('es_a2_0051', "ingrediente", "ماده اولیه غذا", VisualConceptId.artIngredients),
        ('es_a2_0093', "ración", "پرس غذا، سهم", VisualConceptId.platedMeal),
        ('es_a2_0407', "vuelto", "بقیه پول", VisualConceptId.artCashChange),
        ('es_a2_0414', "producto", "محصول، کالا", VisualConceptId.artMerchandise),
        ('fr_a2_0194', "recette", "دستور پخت", VisualConceptId.artCookbook),
        ('fr_a2_0195', "ingrédient", "ماده اولیه، محتویات", VisualConceptId.artIngredients),
        ('fr_a2_0234', "lessive", "لباس‌شویی، پودر لباس‌شویی", VisualConceptId.washingPowder),
        ('fr_a2_0307', "chambre d'hôtes", "اقامتگاه بوم‌گردی، مهمان‌خانه", VisualConceptId.artRuralGuesthouse),
        ('fr_a2_0318', "aller-retour", "بلیت رفت‌وبرگشت", VisualConceptId.artRoundTrip),
        ('fr_a2_0319', "aller simple", "بلیت یک‌طرفه", VisualConceptId.artOneWay),
        ('fr_a2_0393', "photocopie", "فتوکپی، کپی", VisualConceptId.artPhotocopy),
        ('fr_a2_0410', "cantine", "سلف، غذاخوری مدرسه", VisualConceptId.artSchoolCafeteria),
        ('fr_a2_0458', "poignet", "مچ دست", VisualConceptId.artWrist),
        ('fr_a2_0468', "ongle", "ناخن", VisualConceptId.artFingernail),
        ('hy_a2_0125', "վառելիք", "سوخت", VisualConceptId.vocabGasolineCan),
        ('hy_a2_0149', "մանր", "بقیه پول / ریز", VisualConceptId.artCashChange),
        ('hy_a2_0166', "ապրանք", "کالا / جنس", VisualConceptId.artMerchandise),
        ('hy_a2_0189', "պատճեն", "کپی / رونوشت", VisualConceptId.artPhotocopy),
        ('hy_a2_0514', "տարազ", "لباس سنتی ارمنی", VisualConceptId.artTaraz),
        ('ru_a2_0290', "порция", "پرس غذا، سهم", VisualConceptId.platedMeal),
        ('ru_a2_0291', "продукты", "مواد غذایی، خواربار", VisualConceptId.artGroceries),
        ('ru_a2_0300', "упаковка", "بسته‌بندی", VisualConceptId.artPackaging),
        ('tr_a2_0162', "porsiyon", "پرس غذا / سهم یک نفر", VisualConceptId.platedMeal),
        ('tr_a2_0241', "kiler", "انباری خوراکی / پستو", VisualConceptId.artPantry),
        ('tr_a2_0244', "zil", "زنگ در یا مدرسه", VisualConceptId.doorBell),
        ('tr_a2_0434', "danışma", "اطلاعات / میز راهنما", VisualConceptId.artInfoDesk),
        ('tr_a2_0457', "feribot", "کشتی خودروبر / فری‌بوت", VisualConceptId.artCarFerry),
        ('tr_a2_0465', "yakıt", "سوخت", VisualConceptId.vocabGasolineCan),
        ('tr_a2_0470', "sinyal", "چراغ راهنمای خودرو / سیگنال", VisualConceptId.artTurnSignal),
        ('tr_a2_0537', "fotokopi", "فتوکپی / رونوشت", VisualConceptId.artPhotocopy),
        ('tr_a2_0544', "kantin", "بوفه مدرسه یا دانشگاه", VisualConceptId.artSchoolKiosk),
        ('tr_a2_0694', "bulmaca", "جدول / معما", VisualConceptId.artCrossword),
        ('tr_a2_0712', "cam", "شیشه", VisualConceptId.artGlassPane),
        ('tr_a2_0793', "sıra numarası", "شماره نوبت", VisualConceptId.artQueueTicket),
        ('zh_a2_0152', "商品", "کالا، محصول", VisualConceptId.artMerchandise),
        ('zh_a2_0368', "操场", "زمین ورزش، حیاط ورزش مدرسه", VisualConceptId.artSchoolYard),
        ('ar_b1_0597', "تَعْبِئة وَتَغْليف", "بسته‌بندی کالا", VisualConceptId.artPackaging),
        ('ar_b1_1218', "مَرْصَد فَلَكِيّ", "رصدخانه", VisualConceptId.artObservatory),
        ('ar_b1_1242', "سَيّارة ذاتِيّةُ القِيادة", "خودروی خودران", VisualConceptId.artAutonomousCar),
        ('ar_b1_1309', "طابِق أَرْضِيّ", "طبقه همکف", VisualConceptId.artGroundFloor),
        ('de_b1_0004', "Arbeitsvertrag", "قرارداد کاری", VisualConceptId.contractDoc),
        ('de_b1_0333', "Verpackung", "بسته‌بندی", VisualConceptId.artPackaging),
        ('de_b1_0689', "Verpackungsmaterial", "مواد بسته‌بندی", VisualConceptId.artPackaging),
        ('de_b1_0798', "Rezeptbuch", "کتاب آشپزی", VisualConceptId.artCookbook),
        ('en_b1_1114', "observatory", "رصدخانه", VisualConceptId.artObservatory),
        ('es_b1_1234', "andamio", "داربست", VisualConceptId.artScaffold),
        ('fr_b1_0217', "produit", "محصول، کالا", VisualConceptId.artMerchandise),
        ('fr_b1_0595', "billetterie", "باجه فروش بلیت", VisualConceptId.vocabTicketBooth),
        ('fr_b1_0721', "carburant", "سوخت", VisualConceptId.vocabGasolineCan),
        ('fr_b1_0728', "emballage", "بسته‌بندی", VisualConceptId.artPackaging),
        ('fr_b1_0875', "mots croisés", "جدول کلمات متقاطع", VisualConceptId.artCrossword),
        ('fr_b1_0914', "rez-de-chaussée", "طبقه همکف", VisualConceptId.artGroundFloor),
        ('hy_b1_0259', "փաթեթավորում", "بسته‌بندی", VisualConceptId.artPackaging),
        ('hy_b1_1126', "բաղադրատոմս", "دستور پخت", VisualConceptId.artCookbook),
        ('hy_b1_1281', "աստղադիտարան", "رصدخانه", VisualConceptId.artObservatory),
        ('hy_b1_1350', "ապակի", "شیشه", VisualConceptId.artGlassPane),
        ('ru_b1_0307', "товар", "کالا، جنس", VisualConceptId.artMerchandise),
        ('ru_b1_0593', "стекло", "شیشه", VisualConceptId.artGlassPane),
        ('tr_b1_1149', "güvenlik kamerası", "دوربین مداربسته", VisualConceptId.artSecurityCamera),
        ('tr_b1_1341', "gözlemevi", "رصدخانه", VisualConceptId.artObservatory),
        ('tr_b1_1364', "ambalaj", "بسته‌بندی", VisualConceptId.artPackaging),
        ('de_b2_0623', "Kläranlage", "تصفیه‌خانه فاضلاب", VisualConceptId.artWastewaterPlant),
        ('de_b2_0840', "Mensa", "سلف‌سرویس دانشگاه", VisualConceptId.artSchoolCafeteria),
        ('de_b2_1120', "Blutdruckmessgerät", "دستگاه فشارسنج", VisualConceptId.pressureCuff),
        ('en_b2_0747', "microprocessor", "ریزپردازنده کامپیوتری", VisualConceptId.artMicrochip),
        ('en_b2_0793', "crossword", "جدول کلمات متقاطع", VisualConceptId.artCrossword),
        ('es_b2_0661', "microprocesador", "ریزپردازنده", VisualConceptId.artMicrochip),
        ('es_b2_1186', "depuradora", "تصفیه‌خانه فاضلاب و آب", VisualConceptId.artWastewaterPlant),
        ('fr_b2_0835', "véhicule autonome", "خودروی خودران", VisualConceptId.artAutonomousCar),
        ('fr_b2_1000', "microprocesseur", "ریزپردازنده رایانه‌ای", VisualConceptId.artMicrochip),
        ('fr_b2_1044', "prothèse", "پروتز و اندام مصنوعی", VisualConceptId.lexProstheticLeg),
        ('fr_b2_1638', "échafaudage", "داربست ساختمانی", VisualConceptId.artScaffold),
        ('fr_b2_1639', "grue", "جرثقیل ساختمانی", VisualConceptId.u1f3d7),
        ('hy_b2_0901', "ջրաէլեկտրակայան", "نیروگاه برق‌آبی", VisualConceptId.artHydropower),
        ('hy_b2_1052', "վերամբարձ կռունկ", "جرثقیل برجی", VisualConceptId.u1f3d7),
        ('ru_b2_0769', "микропроцессор", "ریزپردازنده", VisualConceptId.artMicrochip),
        ('ru_b2_0794', "обсерватория", "رصدخانه علمی", VisualConceptId.artObservatory),
        ('ru_b2_1132', "гидроэнергетика", "نیروگاه برق‌آبی، انرژی آبی", VisualConceptId.artHydropower),
        ('ru_b2_2003', "подъёмный кран", "جرثقیل برجی ساختمانی", VisualConceptId.u1f3d7),
        ('tr_b2_1391', "hidroelektrik santral", "نیروگاه برق‌آبی", VisualConceptId.artHydropower),
        ('tr_b2_1395', "elektrikli araç bataryası", "باتری خودروی برقی", VisualConceptId.artEvBattery),
        ('tr_b2_1412', "haberleşme uydusu", "ماهواره مخابراتی", VisualConceptId.u1f6f0),
        ('tr_b2_1442', "koruyucu donanım", "تجهیزات ایمنی فردی", VisualConceptId.artSafetyEquipment),
        ('zh_b2_0290', "劳务合同", "قرارداد کار و خدمات", VisualConceptId.contractDoc),
        ('zh_b2_0312', "复印件", "نسخه کپی سند", VisualConceptId.artPhotocopy),
        ('zh_b2_0616', "天文台", "رصدخانه اخترشناسی", VisualConceptId.artObservatory),
        ('zh_b2_0740', "水电", "برق آبی (نیروگاه برق‌آبی)", VisualConceptId.artHydropower),
        ('de_c1_1082', "Wasserkraftwerk", "نیروگاه برق‌آبی", VisualConceptId.artHydropower),
        ('es_c1_2294', "vehículo autónomo", "خودروی خودران هوشمند", VisualConceptId.artAutonomousCar),
        ('fr_c1_1168', "observatoire astronomique", "رصدخانه اخترشناسی", VisualConceptId.artObservatory),
        ('zh_c1_1495', "污水处理厂", "تصفیه‌خانه فاضلاب", VisualConceptId.artWastewaterPlant),
        ('de_c2_4719', "Klärwerk", "تصفیه‌خانه فاضلاب", VisualConceptId.artWastewaterPlant),
      ];
      for (final (id, word, gloss, concept) in pairs) {
        final entry = CefrVocabEntry(
          id: id, courseId: id.substring(0, 2), levelCode: id.substring(3, 5),
          word: word, meaningFa: gloss, posFa: 'اسم', topicFa: '',
          pronunciationFa: '', exampleTarget: '', exampleFa: '',
        );
        expect(LevelArtPack.select([entry], const []), {concept}, reason: word);
        expect(artIndex, contains(concept));
        expect(VectorObjectArt.artwork, contains(concept));
      }
    });

    test('Reviewed A2 meanings select the correct downloadable picture', () {
      const pairs = [
        ('hy_a2_0138', "լեռնանցք", "گردنه کوهستانی", VisualConceptId.artMountainPass),
        ('tr_a2_0425', "yayla", "ییلاق / فلات سرسبز کوهستانی", VisualConceptId.artPlateau),
        ('tr_a2_0423', "kaplıca", "چشمه آب‌گرم درمانی", VisualConceptId.artThermalSpring),
        ('hy_a2_0102', "ձոր", "دره عمیق / تنگه", VisualConceptId.artRiverCanyon),
        ('tr_a2_0450', "iskele", "اسکله مسافربری", VisualConceptId.artPassengerPier),
        ('ru_a2_0308', "набережная", "ساحل‌راه، پیاده‌روی کنار رود", VisualConceptId.artRiverWalk),
        ('es_a2_0171', "mirador", "سکوی تماشا، چشم‌انداز", VisualConceptId.artLookout),
        ('de_a2_0474', "Ufer", "کرانه / ساحل رود و دریاچه", VisualConceptId.artRiverbank),
        ('hy_a2_0101', "ափ", "کرانه / ساحل (رود یا دریاچه)", VisualConceptId.artRiverbank),
        ('tr_a2_0408', "el bagajı", "بار دستی داخل کابین هواپیما", VisualConceptId.artCabinBag),
        ('en_a2_0259', "baggage", "چمدان، بار مسافر", VisualConceptId.artCabinBag),
        ('ar_a2_0407', "أَمْتِعة", "چمدان‌ها، بار سفر", VisualConceptId.artCabinBag),
        ('hy_a2_0081', "ուղեբեռ", "بار سفر / چمدان‌ها", VisualConceptId.artCabinBag),
        ('ar_a2_0404', "بَوّابة", "گیت، دروازه سوار شدن", VisualConceptId.artBoardingGate),
        ('de_a2_0219', "Sitzplatz", "صندلی رزروشده / جای نشستن", VisualConceptId.artReservedSeat),
        ('de_a2_0215', "Umleitung", "مسیر انحرافی", VisualConceptId.artDetour),
        ('tr_a2_0483', "tek yön", "یک‌طرفه (خیابان)", VisualConceptId.artOneWayStreet),
        ('tr_a2_0761', "gişe", "باجه / گیشه اداری یا بانکی", VisualConceptId.artServiceWindow),
        ('es_a2_0781', "ventanilla", "باجه اداری، پنجره خودرو", VisualConceptId.artServiceWindow),
        ('fr_a2_0298', "guichet", "باجه", VisualConceptId.artServiceWindow),
        ('ru_a2_0344', "створка", "لنگه پنجره یا در (تایپ سفر)", VisualConceptId.artCasement),
        ('ru_a2_0224', "прихожая", "ورودی آپارتمان، هال ورودی", VisualConceptId.artEntryHall),
        ('hy_a2_0542', "տոնածառ", "درخت کریسمس / درخت سال نو", VisualConceptId.artChristmasTree),
        ('es_a2_0487', "baraja", "دسته ورق بازی", VisualConceptId.artPlayingCards),
        ('en_a2_0623', "craft", "صنایع دستی، هنر دستی", VisualConceptId.artHandicrafts),
        ('es_a2_0200', "recuerdo local", "صنایع دستی محلی", VisualConceptId.artHandicrafts),
        ('tr_a2_0690', "el işi", "صنایع دستی / کاردستی", VisualConceptId.artHandicrafts),
        ('tr_a2_0682', "albüm", "آلبوم موسیقی یا عکس", VisualConceptId.artPhotoAlbum),
        ('fr_a2_0538', "bande dessinée", "داستان مصور، کمیک", VisualConceptId.artComic),
        ('hy_a2_0070', "օրագիր", "دفتر خاطرات روزانه", VisualConceptId.artDiary),
        ('fr_a2_0395', "agenda", "دفترچه برنامه‌ریزی", VisualConceptId.artPlanner),
        ('zh_a2_0196', "说明书", "دفترچه راهنما", VisualConceptId.artManual),
        ('de_a2_0429', "Zeichnung", "طراحی / نقاشی خطی", VisualConceptId.artSketch),
        ('hy_a2_0557', "մանրանկարչություն", "نگارگری / مینیاتور", VisualConceptId.artMiniature),
        ('tr_a2_0689', "ebru", "هنر ابروباد (نقاشی روی آب)", VisualConceptId.artMarbling),
        ('zh_a2_0260', "书法", "خوشنویسی", VisualConceptId.artInkBrush),
        ('tr_a2_0237', "kombi", "پکیج گرمایشی خانگی", VisualConceptId.artCombiBoiler),
        ('en_a2_0361', "heating", "سیستم گرمایش", VisualConceptId.artRadiator),
        ('ar_a2_0276', "تَدْفِئة", "گرمایش، سیستم گرمایشی", VisualConceptId.artRadiator),
        ('ru_a2_0208', "отопление", "سیستم گرمایش", VisualConceptId.artRadiator),
        ('de_a2_0340', "Akku", "باتری شارژی (موبایل/لپ‌تاپ)", VisualConceptId.artPhoneBattery),
        ('tr_a2_0590', "atölye", "کارگاه هنری یا فنی", VisualConceptId.artArtStudio),
        ('en_a2_0505', "crop", "محصول کشاورزی", VisualConceptId.artHarvest),
        ('ru_a2_0495', "урожай", "محصول کشاورزی، برداشت", VisualConceptId.artHarvest),
        ('en_a2_0535', "litter", "زباله ریخته‌شده در محیط", VisualConceptId.artLitter),
        ('en_a2_0346', "dust", "گردوغبار", VisualConceptId.artDust),
        ('ar_a2_0269', "غُبار", "گردوغبار", VisualConceptId.artDust),
        ('en_a2_0515', "fog", "مه غلیظ", VisualConceptId.artFog),
        ('ar_a2_0659', "ضَباب", "مه غلیظ", VisualConceptId.artFog),
        ('en_a2_0527', "horizon", "افق", VisualConceptId.artHorizon),
        ('de_a2_0458', "Sturm", "طوفان باد", VisualConceptId.artWindstorm),
        ('zh_a2_0246', "零食", "تنقلات، هله‌هوله", VisualConceptId.artSnacks),
        ('zh_a2_0190', "日用品", "لوازم مصرفی روزانه", VisualConceptId.artEssentials),
        ('fr_a2_0457', "articulation", "مفصل", VisualConceptId.artJoint),
        ('tr_a2_0362', "eklem", "مفصل", VisualConceptId.artJoint),
        ('fr_a2_0478', "fracture", "شکستگی استخوان", VisualConceptId.artFracture),
        ('ru_a2_0412', "перелом", "شکستگی استخوان", VisualConceptId.artFracture),
        ('tr_a2_0365', "kırık", "شکستگی / شکسته", VisualConceptId.artFracture),
        ('tr_a2_0373', "röntgen", "عکس‌برداری رادیولوژی", VisualConceptId.artXray),
        ('ar_a2_0456', "كَدْمة", "کبودی، کوفتگی", VisualConceptId.artBruise),
        ('de_a2_0290', "Unterlage", "مدرک / سند اداری", VisualConceptId.artDocuments),
        ('tr_a2_0573', "evrak", "مدارک اداری / اوراق", VisualConceptId.artDocuments),
        ('ru_a2_0365', "справка", "گواهی اداری / استعلام", VisualConceptId.artDocuments),
        ('tr_a2_0755', "ikamet", "اقامتگاه قانونی / مجوز اقامت", VisualConceptId.artDocuments),
        ('zh_a2_0181', "水电费", "قبض آب و برق", VisualConceptId.artUtilityBill),
        ('ru_a2_0250', "коммунальные услуги", "قبوض آب و برق و گاز", VisualConceptId.artUtilityBill),
        ('ar_a2_0585', "تَوْقيع", "امضا", VisualConceptId.artSignature),
        ('es_a2_0287', "firma", "امضا", VisualConceptId.artSignature),
        ('fr_a2_0391', "signature", "امضا", VisualConceptId.artSignature),
        ('ru_a2_0363', "подпись", "امضا", VisualConceptId.artSignature),
        ('tr_a2_0571', "imza", "امضا", VisualConceptId.artSignature),
        ('es_a2_0313', "apuntes", "جزوه، یادداشت‌های کلاسی", VisualConceptId.artClassNotes),
        ('en_a2_0113', "agency", "آژانس، نمایندگی", VisualConceptId.artTravelAgency),
        ('fr_a2_0308', "agence", "آژانس مسافرتی، دفتر", VisualConceptId.artTravelAgency),
        ('fr_a2_0163', "pâtisserie", "شیرینی‌فروشی، شیرینی", VisualConceptId.artPastryShop),
        ('es_a2_0191', "puerto deportivo", "اسکله تفریحی", VisualConceptId.artMarina),
        ('tr_a2_0417', "tarihi eser", "اثر تاریخی", VisualConceptId.artLandmark),
        ('ru_a2_0303', "достопримечательность", "جاذبه دیدنی، اثر تاریخی", VisualConceptId.artLandmark),
        ('de_a2_0230', "Sehenswürdigkeit", "جاذبه گردشگری", VisualConceptId.artLandmark),
        ('hy_a2_0092', "տեսարժան վայր", "جاذبه دیدنی", VisualConceptId.artLandmark),
        ('ar_a2_0437', "مَعْلَم سِياحِيّ", "جاذبه گردشگری، بنای دیدنی", VisualConceptId.artLandmark),
        ('zh_a2_0105', "名胜古迹", "آثار باستانی و جاذبه‌های تاریخی", VisualConceptId.artLandmark),
        ('en_a2_0622', "costume", "لباس نمایش، لباس محلی", VisualConceptId.artCostume),
        ('tr_a2_0328', "desen", "نقش / طرح پارچه", VisualConceptId.artPatterns),
        ('hy_a2_0556', "նախշ", "نقش‌ونگار / طرح تزیینی", VisualConceptId.artPatterns),
        ('en_a2_0608', "album", "آلبوم (موسیقی یا عکس)", VisualConceptId.artMusicAlbum),
        ('de_a2_0428', "Foto", "عکس", VisualConceptId.artPrint),
        ('tr_a2_0658', "senaryo", "فیلم‌نامه", VisualConceptId.artScreenplay),
        ('tr_a2_0517', "rapor", "گزارش", VisualConceptId.artReport),
        ('fr_a2_0389', "rapport", "گزارش", VisualConceptId.artReport),
        ('ru_a2_0361', "отчёт", "گزارش", VisualConceptId.artReport),
        ('hy_a2_0373', "հաշվետվություն", "گزارش کاری", VisualConceptId.artReport),
        ('es_a2_0282', "informe", "گزارش", VisualConceptId.artReport),
        ('ar_a2_0515', "تَقْرير", "گزارش", VisualConceptId.artReport),
        ('zh_a2_0081', "报告", "گزارش، گزارش دادن", VisualConceptId.artReport),
        ('ar_a2_0384', "ضَمان", "گارانتی، ضمانت", VisualConceptId.artWarranty),
        ('de_a2_0178', "Garantie", "گارانتی / ضمانت", VisualConceptId.artWarranty),
        ('es_a2_0413', "garantía", "ضمانت‌نامه، گارانتی", VisualConceptId.artWarranty),
        ('fr_a2_0265', "garantie", "ضمانت، گارانتی", VisualConceptId.artWarranty),
        ('hy_a2_0171', "երաշխիք", "ضمانت / گارانتی", VisualConceptId.artWarranty),
        ('tr_a2_0274', "garanti", "ضمانت / گارانتی", VisualConceptId.artWarranty),
        ('zh_a2_0197', "保修", "گارانتی، ضمانت تعمیر", VisualConceptId.artWarranty),
        ('ar_a2_0517', "اِخْتِبار", "آزمون، تست", VisualConceptId.artExamSheet),
        ('es_a2_0314', "prueba", "آزمون، تست", VisualConceptId.artExamSheet),
        ('fr_a2_0432', "contrôle", "آزمون کلاسی، بررسی", VisualConceptId.artExamSheet),
        ('hy_a2_0305', "ստուգարք", "آزمون کلاسی / امتحان میان‌ترم", VisualConceptId.artExamSheet),
        ('zh_a2_0341', "二维码", "رمزینه پاسخ سریع، کد دوبعدی", VisualConceptId.artQrTile),
        ('es_a2_0176', "folleto", "بروشور، دفترچه راهنما", VisualConceptId.artTourismLeaflet),
        ('en_a2_0263', "brochure", "بروشور، دفترچه راهنما", VisualConceptId.artTourismLeaflet),
        ('en_a2_0111', "advertisement", "آگهی، تبلیغ", VisualConceptId.artClassified),
        ('de_a2_0259', "Stellenanzeige", "آگهی استخدام", VisualConceptId.artClassified),
        ('tr_a2_0564', "iş ilanı", "آگهی استخدام", VisualConceptId.artClassified),
        ('es_a2_0482', "anuncio", "آگهی، تبلیغ", VisualConceptId.artClassified),
        ('fr_a2_0535', "annonce", "آگهی، اعلان", VisualConceptId.artClassified),
        ('de_a2_0307', "Stundenplan", "برنامه هفتگی کلاس‌ها", VisualConceptId.artWeeklyGrid),
        ('ar_a2_0072', "جَدْوَل", "جدول زمانی، برنامه هفتگی", VisualConceptId.artWeeklyGrid),
        ('fr_a2_0408', "emploi du temps", "برنامه هفتگی کلاس‌ها", VisualConceptId.artWeeklyGrid),
        ('hy_a2_0048', "խարույկ", "آتش کمپ / آتش شبانه", VisualConceptId.a2Campfire),
        ('ar_a2_0301', "وَصْفة", "دستور پخت، رسپی", VisualConceptId.artCookbook),
        ('tr_a2_0160', "tarif", "دستور پخت (و توصیف مسیر)", VisualConceptId.artCookbook),
        ('ar_a2_0302', "مُكَوِّنات", "مواد اولیه، ترکیبات", VisualConceptId.artIngredients),
        ('tr_a2_0161', "malzeme", "مواد اولیه / مصالح", VisualConceptId.artIngredients),
        ('ru_a2_0324', "поворот", "پیچ، گردش", VisualConceptId.a2RoadBend),
        ('tr_a2_0543', "karne", "کارنامه تحصیلی", VisualConceptId.lexReportCard),
        ('ru_a2_0248', "мастерская", "کارگاه تعمیر یا هنر", VisualConceptId.lexWorkshop),
        ('tr_a2_0794', "nüfus müdürlüğü", "اداره ثبت احوال", VisualConceptId.artGovernmentOffice),
        ('ar_a2_0481', "بَشَرة", "پوست صورت و بدن", VisualConceptId.vocabSkinCrossSection),
        ('de_a2_0298', "Antrag", "درخواست کتبی رسمی", VisualConceptId.vocabPaperForm),
        ('es_a2_0776', "solicitud", "درخواست رسمی، فرم", VisualConceptId.vocabPaperForm),
        ('hy_a2_0183', "դիմում", "درخواست کتبی / فرم تقاضا", VisualConceptId.vocabPaperForm),
        ('ru_a2_0366', "заявление", "درخواست کتبی، تقاضانامه", VisualConceptId.vocabPaperForm),
        ('tr_a2_0763', "dilekçe", "درخواست کتبی / عریضه اداری", VisualConceptId.vocabPaperForm),
        ('es_a2_0221', "carné", "گواهینامه، کارت عضویت", VisualConceptId.vocabDrivingLicenseWithCarSymbol),
        ('de_a2_0232', "Reiseführer", "کتاب یا شخص راهنمای سفر", VisualConceptId.artTravelGuide),
        ('hy_a2_0090', "ուղեցույց", "راهنمای گردشگری / کتابچه راهنما", VisualConceptId.vocabTourGuide),
        ('ru_a2_0302', "гид", "راهنمای گردشگری", VisualConceptId.vocabTourGuide),
        ('zh_a2_0064', "导游", "راهنمای گردشگری", VisualConceptId.vocabTourGuide),
        ('ar_a2_0411', "مُرْشِد سِياحِيّ", "راهنمای گردشگری", VisualConceptId.vocabTourGuide),
        ('en_a2_0252', "accommodation", "اقامتگاه، محل اقامت", VisualConceptId.vocabGuesthouse),
        ('de_a2_0222', "Unterkunft", "اقامتگاه", VisualConceptId.vocabGuesthouse),
        ('es_a2_0153', "alojamiento", "اقامتگاه", VisualConceptId.vocabGuesthouse),
        ('tr_a2_0401', "konaklama", "اقامت / اسکان در سفر", VisualConceptId.vocabGuesthouse),
        ('hy_a2_0140', "շրջակայք", "اطراف / حومه", VisualConceptId.vocabSuburbanHouses),
        ('es_a2_0775', "certificado", "گواهی، تصدیق", VisualConceptId.awardCertificate),
        ('tr_a2_0595', "anlaşma", "توافق / قرارداد همکاری", VisualConceptId.contractDoc),
        ('fr_a2_0530', "revue", "نشریه، فصلنامه", VisualConceptId.magazine),
        ('es_a2_0318', "aula", "کلاس (اتاق درس)", VisualConceptId.classroom),
        ('tr_a2_0503', "ortaokul", "مدرسه راهنمایی / متوسطه اول", VisualConceptId.school),
        ('fr_a2_0506', "portable", "گوشی همراه، لپ‌تاپ", VisualConceptId.phone),
        ('ru_a2_0318', "валюта", "ارز، پول رایج", VisualConceptId.money),
        ('tr_a2_0724', "kutup", "قطب جغرافیایی", VisualConceptId.cardPolarRegion),
        ('tr_a2_0653', "sergi", "نمایشگاه هنری", VisualConceptId.cardArtGallery),
        ('ru_a2_0201', "жильё", "مسکن، محل سکونت", VisualConceptId.house),
        ('ar_a2_0290', "مَسْكَن", "اقامتگاه، منزل مسکونی", VisualConceptId.house),
        ('es_a2_0236', "ida", "رفت (بلیط)", VisualConceptId.artOneWay),
        ('de_a2_0325', "Seite", "صفحه (کتاب یا وب) / سمت", VisualConceptId.vocabSingleBookPage),
        ('ar_a2_0397', "فَرْع", "شعبه", VisualConceptId.u1f3e6),
        ('tr_a2_0591', "şube", "شعبه", VisualConceptId.u1f3e6),
        ('es_a2_0290', "sucursal", "شعبه", VisualConceptId.u1f3e6),
        ('de_a2_0368', "Krankschreibung", "گواهی استعلاجی", VisualConceptId.artDocuments),
        ('es_a2_0376', "consulta", "ویزیت پزشک، مطب", VisualConceptId.vocabDoctorOffice),
      ];
      for (final (id, word, gloss, concept) in pairs) {
        final entry = CefrVocabEntry(
          id: id, courseId: id.substring(0, 2), levelCode: id.substring(3, 5),
          word: word, meaningFa: gloss, posFa: 'اسم', topicFa: '',
          pronunciationFa: '', exampleTarget: '', exampleFa: '',
        );
        expect(LevelArtPack.select([entry], const []), {concept}, reason: word);
        expect(artIndex, contains(concept));
        expect(VectorObjectArt.artwork, contains(concept));
      }
    });

    test('Unrelated homographs are not illustrated', () {
      for (final (word, gloss) in const [
        ("chat", "گپ زدن، گفتگو کردن"),
        ("sore", "دردناک، کوفته، ملتهب"),
        ("brief", "کوتاه، مختصر"),
        ("مُتَعاوِن", "همکار، یاری‌رسان"),
        ("sauer", "ترش / عصبانی"),
        ("lluvioso", "بارانی"),
        ("plein", "پر، مملو"),
        ("ավտոմատ", "خودکار / اتوماتیک"),
        ("полный", "پر، کامل"),
        ("kıvırcık", "فر / مجعد"),
        ("kâr", "سود (تجاری)"),
        ("tur", "تور گردشگری / گشت گروهی"),
        ("评论", "نظر نوشتن، دیدگاه، نقد"),
        ("stage", "دوره کارآموزی"),
        ("résumé", "خلاصه"),
        ("yetenekli", "بااستعداد / هنرمند"),
      ]) {
        expect(VisualConceptCatalog.match(targetText: word, meaningFa: gloss), isNull, reason: word);
      }
    });

    test('Reviewed herbs, berries, honey and sunflower resolve to lesson art', () {
      for (final (word, gloss, id) in const [
        ("ռեհան", "ریحان", VisualConceptId.artBasil),
        ("համեմ", "گشنیز", VisualConceptId.artCilantro),
        ("թարխուն", "ترخون", VisualConceptId.artTarragon),
        ("մոշ", "تمشک سیاه", VisualConceptId.artBlackberry),
        ("ազնվամորի", "تمشک سرخ", VisualConceptId.artRaspberry),
        ("عَسل طَبيعِيّ", "عسل ارگانیک و طبیعی", VisualConceptId.honey),
        ("ուրց", "آویشن کوهی", VisualConceptId.cardThyme),
        ("արևածաղիկ", "گل آفتابگردان", VisualConceptId.u1f33b),
      ]) {
        expect(VisualConceptCatalog.match(targetText: word, meaningFa: gloss), id);
        expect(artIndex, contains(id));
        expect(VectorObjectArt.artwork, contains(id));
      }
    });

    test('Reviewed specimen and kitchen vocabulary selects lesson art', () {
      for (final (word, gloss, id) in const [
        ("kingfisher", "ماهی‌خورک و پرنده فیروزه‌ای‌رنگ با منقار خنجری که بی‌تلاطم برای شکار ماهی در آب شیرجه می‌زند", VisualConceptId.artKingfisher),
        ("kestrel", "دلیجه و شاهین کوچک چابک نامدار به درجاپروازی در باد برای رصد جوندگان علفزار", VisualConceptId.artKestrel),
        ("marmot", "موش کوهی آلپی و جونده بزرگ اجتماعی که با سوت‌های هشداردهنده کلونی را از عقاب آگاه می‌کند", VisualConceptId.artAlpineMarmot),
        ("cicada", "زنجره و حشره آوازخوان با چرخه‌های زندگی زیرزمینی دقیقاً سیزده و هفده‌ساله", VisualConceptId.artCicada),
        ("limpet", "کلاه‌صدف و نرم‌تن شکم‌پای مخروطی‌صدف که با چسبندگی حیرت‌آور به صخره‌های موج‌خیز می‌چسبد", VisualConceptId.artLimpet),
        ("bromeliad", "بروملیاد و گیاه گرمسیری هوازی یا زمینی هم‌خانواده آناناس با مخزن آب برگی", VisualConceptId.artBromeliad),
        ("cichlid", "سیچلید و خانواده ماهیان آب‌شیرین نماد گونه‌زایی انفجاری در دریاچه‌های آفریقا", VisualConceptId.artCichlid),
        ("lichen", "گلسنگ", VisualConceptId.artLichen),
        ("liquen", "گلسنگ و همزیستی قارچ و جلبک", VisualConceptId.artLichen),
        ("reptile", "خزنده", VisualConceptId.artReptile),
        ("սողուն", "خزنده", VisualConceptId.artReptile),
        ("pollinator", "حشره یا جانور گرده‌افشان", VisualConceptId.artPollinator),
        ("ave paseriforme", "گنجشک‌سان و پرنده آوازخوان شاخه‌نشین", VisualConceptId.artPasserine),
        ("cnidario", "گزنده‌تبار مانند عروس دریایی و شقایق", VisualConceptId.artCnidarian),
        ("gasterópodo", "شکم‌پا مانند حلزون و لیسه", VisualConceptId.artGastropod),
        ("bivalve", "دوکفه‌ای و نرم‌تن دارای دو صدف لولادار مانند صدف خوراکی، میتیل و اسکالوپ", VisualConceptId.artBivalve),
        ("bivalvo", "دوکفه‌ای مانند صدف و گوش‌ماهی", VisualConceptId.artBivalve),
        ("invertebrate", "بی‌مهره و هر جانوری که فاقد ستون مهره‌ها باشد و بیش از نودوپنج درصد گونه‌های جانوری را می‌سازد", VisualConceptId.artInvertebrate),
        ("amphibian", "دوزیست", VisualConceptId.artAmphibian),
        ("երկկենցաղ", "دوزیست", VisualConceptId.artAmphibian),
        ("amphibien", "دوزیست", VisualConceptId.artAmphibian),
        ("coleoptera", "سخت‌بالپوشان یا سوسک‌ها و بزرگ‌ترین راسته تمام حشرات و جانوران روی زمین", VisualConceptId.artColeoptera),
        ("arthropod", "بندپا و پرتنوع‌ترین شاخه جانوران دارای اسکلت بیرونی کیتینی و پاهای بندبند", VisualConceptId.artArthropod),
        ("passoire", "آبکش", VisualConceptId.artColander),
        ("քամիչ", "آبکش / صافی", VisualConceptId.artColander),
        ("քերիչ", "رنده", VisualConceptId.artGrater),
        ("bouilloire", "کتری برقی", VisualConceptId.artElectricKettle),
        ("mixeur", "مخلوط‌کن، همزن", VisualConceptId.artBlender),
      ]) {
        expect(VisualConceptCatalog.match(targetText: word, meaningFa: gloss), id);
        expect(artIndex, contains(id));
        expect(VectorObjectArt.artwork, contains(id));
      }
    });

    test('Mudstone and amphibious are not organism names', () {
      expect(VisualConceptCatalog.match(targetText: 'mudstone', meaningFa: 'گِل‌سنگ، سنگ رسوبیِ ریزدانه و بی‌لایه‌بندی ورقه‌ای'), isNull);
      expect(VisualConceptCatalog.match(targetText: 'amphibious', meaningFa: 'دوزیست، توانمند به زیست یا عملیات در خشکی و آب'), isNull);
    });

    test('Reviewed animal and plant vocabulary selects lesson art', () {
      for (final (word, gloss, id) in const [
        ("կակաչ", "گل شقایق", VisualConceptId.artOrientalPoppy),
        ("bryophyte", "خزه‌تبار (گیاهان بدون آوند اولیه)", VisualConceptId.artMossPlant),
        ("briófito", "خزه‌تبار و گیاه بی‌آوند رطوبت‌دوست", VisualConceptId.artMossPlant),
        ("mammal", "پستاندار", VisualConceptId.artMammalia),
        ("կաթնասուն", "پستاندار", VisualConceptId.artMammalia),
        ("Säugetier", "پستاندار", VisualConceptId.artMammalia),
        ("Zugvogel", "پرنده مهاجر", VisualConceptId.artMigratingBird),
        ("طُيور مُهاجِرة", "پرندگان مهاجر", VisualConceptId.artMigratingBird),
        ("oiseau migrateur", "پرنده مهاجر", VisualConceptId.artMigratingBird),
        ("pinnípedo", "باله‌پا مانند فک، شیر دریایی و گراز دریایی", VisualConceptId.artPinniped),
        ("canid", "سگ‌سان و پستاندار گوشت‌خوار اجتماعی عضو خانواده گرگ، روباه و شغال", VisualConceptId.artCanid),
        ("cánido", "سگ‌سان مانند گرگ، روباه و شغال", VisualConceptId.artCanid),
        ("félido", "گربه‌سان مانند پلنگ، جگوار و سیاه‌گوش", VisualConceptId.artFelid),
        ("primate", "نخستی‌سان مانند میمون، لمور و شمپانزه", VisualConceptId.artPrimate),
        ("marsupial", "کیسه‌دار و پستانداری که نوزاد بسیار نارس خود را درون کیسه شکمی پرورش می‌دهد مانند کانگورو و کوالا", VisualConceptId.artMarsupial),
        ("marsupial", "کیسه‌دار با رشد نوزاد درون کیسه", VisualConceptId.artMarsupial),
        ("ave pelágica", "پرنده دریازی دور از ساحل", VisualConceptId.artPelagicBird),
        ("nectarívoro", "شهدخوار و گرده‌افشان گل‌ها", VisualConceptId.artNectarivore),
        ("isopod", "جورپا و سخت‌پوست دارای هفت جفت پای همسان از خرخاکی‌های باغچه تا غول‌های ژرف‌زی", VisualConceptId.artIsopod),
        ("cephalopod", "سرپا و نرم‌تن دریایی باهوش مانند اختاپوس، ماهی مرکب و ناتیلوس", VisualConceptId.artCephalopod),
        ("molusco cefalópodo", "نرم‌تن سرپا مانند اختاپوس و سپیداج", VisualConceptId.artCephalopod),
        ("equinodermo", "خارپوست مانند ستاره دریایی و توتیا", VisualConceptId.artEchinoderm),
        ("anuran", "بی‌دم و دوزیست عضو راسته قورباغه‌ها و وزغ‌ها در جانورشناسی مهره‌داران", VisualConceptId.artAnuran),
        ("hexapod", "شش‌پا و بندپای خشکی‌زی از زیرشاخه شامل حشرات و دم‌فنری‌ها با سه جفت پا", VisualConceptId.artHexapod),
        ("hymenoptera", "راسته پرده‌بالان شامل زنبورها، مورچه‌ها و زنبورهای انگل‌وار با رفتارهای اجتماعی پیشرفته", VisualConceptId.artHymenoptera),
        ("hemiptera", "راسته نیم‌بالان شامل سن‌ها، زنجره‌ها و شته‌ها با خرطوم مکنده شیره", VisualConceptId.artHemiptera),
        ("lepidoptera", "راسته پولک‌بالان شامل پروانه‌ها و شب‌پره‌ها با بال‌های پوشیده از پولک‌های میکروسکوپی رنگین", VisualConceptId.artLepidoptera),
        ("chelicerate", "گیره‌دار و شاخه بندپایان فاقد شاخک شامل عنکبوت‌ها، عقرب‌ها و خرچنگ نعل‌اسبی", VisualConceptId.artChelicerate),
        ("chelonian", "لاک‌پشت‌سان و خزنده عضو راسته لاک‌پشت‌های خشکی‌زی، آب‌شیرین و دریایی", VisualConceptId.artChelonian),
        ("lagomorph", "خرگوش‌سان و پستاندار گیاه‌خوار دارای دو جفت دندان پیش بالایی شامل خرگوش‌ها و پیکاها", VisualConceptId.artLagomorph),
        ("corvid", "کلاغ‌سان و عضو خانواده بسیار باهوش پرندگان شامل کلاغ، زاغ، جیجاق و قرقاولک", VisualConceptId.artCorvid),
        ("bovid", "گاوسان و پستاندار سم‌دار شاخ‌دائم از خانواده گاو، بز کوهی و غزال", VisualConceptId.artBovid),
        ("rumiante", "نشخوارکننده با معده چهاربخشی", VisualConceptId.artRuminant),
        ("ungulado", "سم‌دار مانند گوزن، اسب و بز کوهی", VisualConceptId.artUngulate),
        ("basidiomycete", "قارچ چتری بازیدیومیست شامل قارچ‌های کلاهک‌دار، زنگ غلات و پاف‌بال", VisualConceptId.artBasidiomycete),
        ("angiosperm", "نهان‌دانه و گیاه گلدار دارای تخمدان محافظ دانه و مسلط بر پوشش گیاهی زمین", VisualConceptId.artAngiosperm),
        ("angiosperma", "نهان‌دانه و گیاه گلدار میوه‌ساز", VisualConceptId.artAngiosperm),
        ("inflorescence", "گل‌آذین و آرایش ساختاری خوشه‌ای، چتری یا سنبله‌ای گروهی از گل‌ها بر یک محور", VisualConceptId.artInflorescence),
        ("inflorescencia", "گل‌آذین و آرایش خوشه‌ای گل‌ها روی ساقه", VisualConceptId.artInflorescence),
        ("granivore", "دانه‌خوار و جانوری که غذای اصلی او دانه‌های غنی از انرژی گیاهان است", VisualConceptId.artGranivore),
        ("granívoro", "دانه‌خوار با منقار مخروطی نیرومند", VisualConceptId.artGranivore),
        ("insectivore", "حشره‌خوار و جاندار یا گیاهی که بخش عمده نیاز غذایی یا نیتروژنی خود را از حشرات تأمین می‌کند", VisualConceptId.artInsectivore),
        ("insectívoro", "حشره‌خوار و کنترل‌کننده آفات", VisualConceptId.artInsectivore),
        ("tubérculo", "غده ساقه‌ای زیرزمینی پرنشاسته", VisualConceptId.artTuber),
        ("bulbo", "پیاز گیاهی و اندام ذخیره زیرزمینی", VisualConceptId.artPlantBulb),
        ("raíz pivotante", "ریشه راست و عمودی ژرف‌رو", VisualConceptId.artTaproot),
        ("drupa", "شفته و میوه هسته‌دار گوشتی مانند هلو و زیتون", VisualConceptId.artDrupe),
        ("hesperidium", "مرکب‌میوه و سته پوست‌چرمی بخش‌بندی‌شده ویژه تیره مرکبات همچون پرتقال و لیمو", VisualConceptId.artHesperidium),
        ("leguminosa", "تیره بقولات تثبیت‌کننده نیتروژن خاک", VisualConceptId.artFabaceae),
        ("gramínea", "تیره گندمیان شامل گندم، برنج و علف‌ها", VisualConceptId.artPoaceae),
        ("labiada", "تیره نعناعیان معطر با ساقه چهارگوش", VisualConceptId.artLamiaceae),
        ("solanácea", "تیره بادنجانیان شامل گوجه، سیب‌زمینی و فلفل", VisualConceptId.artSolanaceae),
        ("cucurbitácea", "تیره کدوییان بالارونده با پیچک", VisualConceptId.artCucurbitaceae),
        ("crucifer", "چلیپایی و گیاه دارای چهار گلبرگ صلیبی‌شکل در خانواده خردل، ترب و کلم", VisualConceptId.artCrucifer),
        ("rosácea", "تیره گل‌سرخیان شامل سیب، بادام و گل سرخ", VisualConceptId.artRosaceae),
        ("compuesta", "تیره کاسنیان با گل‌آذین نهنجی", VisualConceptId.artAsteraceae),
        ("artrópodo", "بندپا با اسکلت بیرونی کیتینی", VisualConceptId.artArthropod),
        ("cnidarian", "گزنده‌تبار و جانور دریایی دارای یاخته‌های گزنده شامل عروس دریایی، مرجان و شقایق", VisualConceptId.artCnidarian),
        ("osteíctio", "استخوان‌ماهی با اسکلت استخوانی", VisualConceptId.artCichlid),
      ]) {
        expect(VisualConceptCatalog.match(targetText: word, meaningFa: gloss), id);
        expect(artIndex, contains(id));
        expect(VectorObjectArt.artwork, contains(id));
      }
    });

    test('Reviewed multilingual entries select their art in the level pack', () async {
      const expected = <VisualConceptId, List<String>>{
        VisualConceptId.a2Monument: ['en_c2_3490'],
        VisualConceptId.a2Plastic: ['de_b2_0478'],
        VisualConceptId.a2Pottery: ['es_c2_3906', 'fr_b2_1457'],
        VisualConceptId.a2SpeedLimit: ['de_b1_0811', 'zh_b2_1412'],
        VisualConceptId.a2TrafficSign: ['de_b1_0813', 'hy_b1_0569'],
        VisualConceptId.airport: ['zh_b2_1381'],
        VisualConceptId.artApartmentBlock: ['zh_b1_0597'],
        VisualConceptId.artArtStudio: ['fr_b1_0220'],
        VisualConceptId.artAutonomousCar: ['es_c1_2477'],
        VisualConceptId.artBruise: ['en_b1_1153', 'fr_b2_1166'],
        VisualConceptId.artCabinBag: ['es_b1_1113', 'fr_b1_0828', 'hy_b1_0531', 'ru_b1_0904'],
        VisualConceptId.artCanid: ['en_c1_3327'],
        VisualConceptId.artCheque: ['en_c2_1558'],
        VisualConceptId.artComic: ['fr_c2_4083', 'fr_c2_4447'],
        VisualConceptId.artCostume: ['tr_b1_1031'],
        VisualConceptId.artCoveredBazaar: ['ar_c2_3121', 'en_b2_1276'],
        VisualConceptId.artDetour: ['fr_b2_1672'],
        VisualConceptId.artFog: ['en_b1_1081'],
        VisualConceptId.artHandicrafts: ['de_b2_1212', 'ru_c2_7226', 'zh_b2_1180', 'zh_c2_4999'],
        VisualConceptId.artHarvest: ['de_b1_0350', 'en_a2_0525', 'es_b1_0967', 'fr_b1_0752', 'tr_b1_0852'],
        VisualConceptId.artHeadquarters: ['fr_b1_0221'],
        VisualConceptId.artIndustrialRobot: ['hy_c1_2204', 'ru_c2_6024'],
        VisualConceptId.artJoint: ['en_b1_1205', 'es_b1_0846'],
        VisualConceptId.artKingfisher: ['es_c2_2841'],
        VisualConceptId.artLandmark: ['en_b1_0944', 'es_c1_3441', 'zh_b2_1173'],
        VisualConceptId.artMammalia: ['es_c2_2821'],
        VisualConceptId.artManual: ['en_b1_0649'],
        VisualConceptId.artMarina: ['en_b1_0952'],
        VisualConceptId.artMerchandise: ['en_b1_0546'],
        VisualConceptId.artMicrochip: ['en_b1_0758', 'hy_b1_0749', 'tr_b2_1289'],
        VisualConceptId.artMiniature: ['de_c2_3392', 'en_b2_1231', 'ru_c1_5072'],
        VisualConceptId.artMountainPass: ['de_c2_4672'],
        VisualConceptId.artMusicAlbum: ['fr_b1_0547'],
        VisualConceptId.artObservatory: ['fr_b2_0699'],
        VisualConceptId.artOpticalFiber: ['ar_b1_1048', 'ar_b2_1637', 'de_b2_0424', 'en_b1_0738', 'es_b1_0533', 'fr_b1_0480', 'tr_b2_1494', 'zh_b2_0696'],
        VisualConceptId.artOud: ['ar_c2_3225'],
        VisualConceptId.artPassengerPier: ['en_b1_0941', 'fr_b2_1786'],
        VisualConceptId.artPelagicBird: ['en_c2_5891'],
        VisualConceptId.artQanun: ['ar_c2_3226'],
        VisualConceptId.artRiverCanyon: ['en_b1_0899', 'en_b1_0934', 'en_c2_4319', 'es_b1_0933', 'es_c2_4248', 'es_c2_4375', 'fr_b2_1289', 'ru_b1_0720', 'tr_b1_0921'],
        VisualConceptId.artRocketEngine: ['ru_c2_4586'],
        VisualConceptId.artSketch: ['en_b1_1362'],
        VisualConceptId.artThermalSpring: ['en_c2_4180', 'ru_b1_0694'],
        VisualConceptId.artUtilityBill: ['ar_b1_1320'],
        VisualConceptId.artWastewaterPlant: ['es_c1_3437', 'hy_b2_0920'],
        VisualConceptId.artWindTurbine: ['en_b1_0795'],
        VisualConceptId.artWrist: ['en_c2_3137'],
        VisualConceptId.atticRoom: ['es_b2_1441'],
        VisualConceptId.author: ['en_a2_0612'],
        VisualConceptId.bookcase: ['fr_b1_0925'],
        VisualConceptId.butter: ['fr_c2_6346', 'fr_c2_6406'],
        VisualConceptId.cableCar: ['fr_c2_3309'],
        VisualConceptId.carSteeringWheel: ['hy_b1_0574'],
        VisualConceptId.carTyre: ['de_b1_0827'],
        VisualConceptId.cardAmphibole: ['en_c2_2195'],
        VisualConceptId.cardAnchorage: ['es_c2_4219'],
        VisualConceptId.cardArmenianKhachkarCrossStone: ['en_c2_3848'],
        VisualConceptId.cardArtGallery: ['es_c1_3052'],
        VisualConceptId.cardAvalanche: ['en_b1_1016', 'fr_b1_0779'],
        VisualConceptId.cardBasRelief: ['en_b2_1180', 'fr_b2_1459', 'fr_c1_1839'],
        VisualConceptId.cardBasilica: ['en_b2_1962'],
        VisualConceptId.cardBiochar: ['en_b2_0938', 'zh_c1_1512'],
        VisualConceptId.cardCassiterite: ['en_c2_2260'],
        VisualConceptId.cardCello: ['en_c2_3724'],
        VisualConceptId.cardDew: ['ar_b1_0951', 'en_b1_1040'],
        VisualConceptId.cardEpidote: ['en_c2_2365'],
        VisualConceptId.cardFamilyTree: ['ru_b2_2055'],
        VisualConceptId.cardFertilizerBag: ['es_b2_1168', 'fr_b1_0757'],
        VisualConceptId.cardFootpath: ['en_b1_0997'],
        VisualConceptId.cardIlmenite: ['en_c2_2433'],
        VisualConceptId.cardIndustrialMachinery: ['en_b1_0757'],
        VisualConceptId.cardKneeLigament: ['en_b2_1120'],
        VisualConceptId.cardMolybdenite: ['en_c2_2482'],
        VisualConceptId.cardOilTanker: ['ru_b2_2974'],
        VisualConceptId.cardPasture: ['en_b1_1093', 'fr_b2_1294', 'fr_b2_1304'],
        VisualConceptId.cardPeatBog: ['en_b2_1013', 'en_c2_4282', 'es_c1_2631', 'fr_b2_1281', 'fr_c2_2906'],
        VisualConceptId.cardPigmentPowder: ['en_b2_1243'],
        VisualConceptId.cardPulsar: ['en_c2_2092', 'es_c2_1900'],
        VisualConceptId.cardQuasar: ['en_c2_2110', 'es_c2_1901'],
        VisualConceptId.cardRadioTelescope: ['es_c2_2016'],
        VisualConceptId.cardSilhouette: ['zh_c2_5076'],
        VisualConceptId.cardSilverBars: ['ru_c2_1097'],
        VisualConceptId.cardSkeleton: ['en_b1_1247'],
        VisualConceptId.cardSteppe: ['fr_b2_1283'],
        VisualConceptId.cardTaiga: ['es_c2_2711'],
        VisualConceptId.cardTitanite: ['en_c2_2554'],
        VisualConceptId.cardTownship: ['en_c1_0716'],
        VisualConceptId.cardVineyard: ['fr_b2_1279'],
        VisualConceptId.cardWarehouse: ['en_b1_0478', 'fr_b2_0062', 'ru_b1_0335', 'zh_b1_0588'],
        VisualConceptId.cave: ['es_b1_0963'],
        VisualConceptId.coastLine: ['en_b1_1117'],
        VisualConceptId.countryCottage: ['fr_b2_1769'],
        VisualConceptId.cow: ['en_c2_2742'],
        VisualConceptId.customer: ['hy_a2_0142'],
        VisualConceptId.driver: ['fr_a2_0322', 'fr_b2_1729'],
        VisualConceptId.farm: ['hy_b2_1814'],
        VisualConceptId.firstAidBox: ['de_b2_1116'],
        VisualConceptId.furniture: ['es_b1_1237', 'fr_b2_1745'],
        VisualConceptId.glacier: ['zh_b1_0662'],
        VisualConceptId.gothicCathedral: ['es_c1_3170'],
        VisualConceptId.grandchild: ['hy_b1_0136'],
        VisualConceptId.hair: ['hy_a1_0309', 'ru_a1_0609'],
        VisualConceptId.headache: ['fr_b2_1179'],
        VisualConceptId.hill: ['en_c2_4210'],
        VisualConceptId.identityBadge: ['en_b1_0379'],
        VisualConceptId.lexAcropolis: ['es_c1_3119', 'tr_c1_3055'],
        VisualConceptId.lexAmmoniteFossil: ['en_c1_3656'],
        VisualConceptId.lexAnkleTendon: ['fr_b2_1018'],
        VisualConceptId.lexAragonite: ['en_c2_2206'],
        VisualConceptId.lexAzurite: ['en_c2_2223'],
        VisualConceptId.lexBismuthCrystal: ['en_c2_2233'],
        VisualConceptId.lexCaldera: ['es_c2_4135'],
        VisualConceptId.lexCalligrapher: ['en_b2_1185'],
        VisualConceptId.lexChart: ['zh_b1_0276'],
        VisualConceptId.lexChloroplast: ['en_c2_2669'],
        VisualConceptId.lexConsulate: ['en_b2_0847', 'es_c1_0716'],
        VisualConceptId.lexCourtroom: ['en_b1_1417', 'en_b1_1482', 'es_b2_1269', 'ru_c2_2191'],
        VisualConceptId.lexDentalImplant: ['zh_c1_1045'],
        VisualConceptId.lexDiatom: ['es_c2_2785'],
        VisualConceptId.lexDiplomat: ['en_b1_1424', 'en_c2_1252', 'zh_b2_0030'],
        VisualConceptId.lexDolomite: ['en_c1_1937'],
        VisualConceptId.lexEarthEmbankment: ['en_b2_0960'],
        VisualConceptId.lexFilmDirector: ['fr_b2_1441'],
        VisualConceptId.lexFlood: ['zh_b2_0897'],
        VisualConceptId.lexFoldedBrochure: ['de_b1_0548', 'en_b1_0851', 'en_b1_0862', 'es_b2_1039', 'es_b2_1540'],
        VisualConceptId.lexForeheadHighlighted: ['ru_c2_1084'],
        VisualConceptId.lexGenerator: ['ru_b2_2608'],
        VisualConceptId.lexGlacialMoraine: ['es_c2_4154', 'fr_c1_2302'],
        VisualConceptId.lexHematite: ['en_c2_2418', 'es_c2_2328'],
        VisualConceptId.lexHostel: ['es_b2_1524'],
        VisualConceptId.lexIntestines: ['en_b2_1118'],
        VisualConceptId.lexLaserBeam: ['ar_b2_1648'],
        VisualConceptId.lexMalachite: ['en_c2_2467'],
        VisualConceptId.lexMarbleBust: ['en_b2_1184'],
        VisualConceptId.lexMeadow: ['en_b1_1079'],
        VisualConceptId.lexMoss: ['fr_b2_1394'],
        VisualConceptId.lexMountainPeak: ['ar_b1_0883', 'de_b1_0359', 'en_b1_0988', 'es_b1_0925', 'fr_b1_0766', 'fr_b2_1293'],
        VisualConceptId.lexMuscoviteMica: ['en_c2_2489'],
        VisualConceptId.lexMycelium: ['es_c2_2781'],
        VisualConceptId.lexOasis: ['fr_b2_1287'],
        VisualConceptId.lexOintmentTube: ['en_b1_1226'],
        VisualConceptId.lexPalace: ['ru_c2_1102'],
        VisualConceptId.lexPalimpsest: ['es_c1_2824', 'tr_c1_3077'],
        VisualConceptId.lexPlateau: ['de_b2_0717', 'de_c2_4597', 'en_b1_0968', 'es_b2_1245', 'es_c2_4245', 'fr_b2_1290'],
        VisualConceptId.lexPowerInverter: ['ru_b2_2681'],
        VisualConceptId.lexSavanna: ['fr_b2_1284', 'ru_b2_3029'],
        VisualConceptId.lexSportsCoach: ['ar_b1_1409', 'de_b1_0757', 'es_a2_0360', 'fr_a2_0600', 'hy_a2_0251', 'zh_a2_0369'],
        VisualConceptId.lexSproutingSeed: ['en_b1_1115'],
        VisualConceptId.lexStream: ['en_b1_1023', 'en_b1_1033'],
        VisualConceptId.lexSupercomputer: ['de_c2_2643', 'fr_c1_1080'],
        VisualConceptId.lexSynapse: ['es_c1_1502', 'fr_b2_1117'],
        VisualConceptId.lexTomboloBeachIsland: ['es_c2_4163'],
        VisualConceptId.lexTower: ['es_c1_3211', 'fr_b2_1782'],
        VisualConceptId.lexTvPresenter: ['en_b1_0806', 'fr_b1_0457', 'ru_b2_1643'],
        VisualConceptId.lexZiggurat: ['es_c1_3153'],
        VisualConceptId.manuscript: ['ar_b1_1176', 'de_c1_1918', 'en_c1_2381', 'es_c1_3027', 'fr_c2_1589', 'hy_c1_1225', 'hy_c2_0427', 'tr_b2_1710'],
        VisualConceptId.neighborhood: ['de_b2_1758', 'de_c2_4805', 'en_c1_0627', 'tr_b1_1113', 'zh_b1_0570'],
        VisualConceptId.newspaper: ['de_b1_0484'],
        VisualConceptId.picAmphitheatre: ['en_b2_1268'],
        VisualConceptId.picAnnelid: ['en_c2_2590', 'es_c2_2799'],
        VisualConceptId.picAphid: ['en_c2_2596'],
        VisualConceptId.picAqueduct: ['en_b2_1271'],
        VisualConceptId.picArtEasel: ['de_c2_3493', 'en_b1_1297', 'fr_b2_1567'],
        VisualConceptId.picAsteroid: ['en_c2_1901', 'hy_b2_1707'],
        VisualConceptId.picAtomizer: ['en_c2_1908'],
        VisualConceptId.picAudioAmplifier: ['en_c2_1862', 'es_b1_0531'],
        VisualConceptId.picAxolotl: ['en_c2_2619'],
        VisualConceptId.picBarnacle: ['en_c2_2622'],
        VisualConceptId.picBassoon: ['en_c2_3701', 'ru_c1_3065'],
        VisualConceptId.picBlankCanvas: ['en_b1_1277', 'es_b1_0703', 'fr_b1_0555', 'ru_b1_0845'],
        VisualConceptId.picBoardroom: ['en_b1_0381', 'es_b1_0369', 'tr_b1_0295'],
        VisualConceptId.picBodhran: ['en_c2_3706'],
        VisualConceptId.picBookLectern: ['en_c2_3859'],
        VisualConceptId.picBronzeGong: ['en_c2_3808'],
        VisualConceptId.picCameraLens: ['ar_b1_1167', 'en_b1_0755', 'zh_b1_0329'],
        VisualConceptId.picCapybara: ['en_c2_2649'],
        VisualConceptId.picCarapace: ['en_c2_2650'],
        VisualConceptId.picCassowary: ['en_c2_2653'],
        VisualConceptId.picCastanets: ['en_c2_3719'],
        VisualConceptId.picCedarTree: ['en_b1_1027'],
        VisualConceptId.picChariot: ['en_b2_1909'],
        VisualConceptId.picChrysalis: ['en_c2_2676'],
        VisualConceptId.picCircuitBoard: ['ar_b1_1236', 'de_b2_0465', 'de_c1_0812', 'en_b1_0716'],
        VisualConceptId.picCoelacanth: ['en_c2_2690'],
        VisualConceptId.picColobus: ['en_c2_2694', 'es_c2_2842'],
        VisualConceptId.picCondor: ['en_c2_2697', 'es_c2_2836'],
        VisualConceptId.picCoralAtoll: ['en_b2_1905', 'es_b2_1248', 'es_c2_4284', 'fr_c1_2423'],
        VisualConceptId.picCornet: ['en_c2_3746'],
        VisualConceptId.picCrutches: ['de_b1_0558', 'en_b1_1166'],
        VisualConceptId.picCrystalChandelier: ['en_c2_3728'],
        VisualConceptId.picCurlew: ['en_c2_2719'],
        VisualConceptId.picCuttlefish: ['en_c2_2720'],
        VisualConceptId.picCypressTree: ['en_b1_1036'],
        VisualConceptId.picDeepFjord: ['en_b1_0924', 'es_c2_4156', 'es_c2_4357', 'fr_c1_2424', 'ru_b2_3039'],
        VisualConceptId.picDefibrillator: ['en_b2_1081', 'fr_b2_1128'],
        VisualConceptId.picDesktopPc: ['en_b1_0728'],
        VisualConceptId.picDoubleBass: ['en_c2_3745'],
        VisualConceptId.picElectricMotor: ['ar_b2_1652', 'en_b1_0762', 'ru_b2_2677'],
        VisualConceptId.picEuphonium: ['en_c2_3780'],
        VisualConceptId.picEyeDoctor: ['ar_b1_0797', 'de_b2_1109', 'es_b1_0865', 'es_b2_1071', 'fr_a2_0493', 'hy_b1_0392', 'ru_b1_0641'],
        VisualConceptId.picFemur: ['en_b2_1099'],
        VisualConceptId.picFilmActress: ['en_a2_0607', 'fr_b1_0520'],
        VisualConceptId.picFlatbedScanner: ['en_b1_0780', 'es_b1_0580', 'fr_b1_0417', 'ru_b1_0565'],
        VisualConceptId.picFlightAttendant: ['ar_b1_0821', 'es_a2_0185', 'es_b1_1120', 'hy_a2_0390', 'ru_b2_3131', 'tr_a2_0414'],
        VisualConceptId.picFloorBlueprint: ['en_b1_1272', 'es_b2_1422'],
        VisualConceptId.picFruitOrchard: ['en_b1_1088', 'fr_b1_0754', 'zh_b2_1341'],
        VisualConceptId.picFruitingBody: ['es_c2_2783'],
        VisualConceptId.picGalleon: ['en_b2_1917'],
        VisualConceptId.picGodwit: ['en_c2_2737', 'es_c2_2833'],
        VisualConceptId.picGoshawk: ['en_c2_2741'],
        VisualConceptId.picGrebe: ['en_c2_2745'],
        VisualConceptId.picGrosbeak: ['en_c2_2747'],
        VisualConceptId.picGrotto: ['en_c2_3812'],
        VisualConceptId.picGuanaco: ['en_c2_2748'],
        VisualConceptId.picHarpsichord: ['en_c1_3540', 'en_c2_3725', 'en_c2_3739', 'es_c2_3844', 'ru_c1_3063'],
        VisualConceptId.picHoatzin: ['en_c2_2808'],
        VisualConceptId.picHominoid: ['en_c2_2823'],
        VisualConceptId.picHoopoe: ['en_c2_2831'],
        VisualConceptId.picHornbill: ['en_c2_2832'],
        VisualConceptId.picHotGeyser: ['en_b2_1958', 'es_c2_4364', 'ru_b2_2886'],
        VisualConceptId.picHoverfly: ['en_c2_2835'],
        VisualConceptId.picHyrax: ['en_c2_2854'],
        VisualConceptId.picIbex: ['en_c2_2855'],
        VisualConceptId.picIbis: ['en_c2_2856'],
        VisualConceptId.picIguana: ['en_c2_2862'],
        VisualConceptId.picImpala: ['en_c2_2867'],
        VisualConceptId.picIndri: ['en_c2_2872'],
        VisualConceptId.picInnerCourtyard: ['ar_c1_2631', 'de_b2_1724', 'en_b1_1289', 'es_b2_1413', 'es_b2_1415', 'tr_c1_3345'],
        VisualConceptId.picIslandCluster: ['en_b1_0893', 'es_b1_0930', 'fr_b1_0812', 'ru_b2_2980'],
        VisualConceptId.picJacana: ['en_c2_2897'],
        VisualConceptId.picJackdaw: ['en_c2_2896'],
        VisualConceptId.picJerboa: ['en_c2_2898'],
        VisualConceptId.picJewelerLoupe: ['en_c2_3866'],
        VisualConceptId.picJudgeGavel: ['en_b2_0868'],
        VisualConceptId.picKinkajou: ['en_c2_2905', 'es_c2_2837'],
        VisualConceptId.picKiwiBird: ['en_c2_2906'],
        VisualConceptId.picKoto: ['en_c2_3852'],
        VisualConceptId.picKrater: ['en_c2_3853'],
        VisualConceptId.picKudu: ['en_c2_2907'],
        VisualConceptId.picLamprey: ['en_c2_2911'],
        VisualConceptId.picLandslide: ['de_b2_0713', 'de_c1_1141', 'en_b1_1074', 'fr_b2_1389', 'fr_c2_2931', 'hy_b1_0645', 'ru_b2_1147', 'tr_b1_0836', 'zh_c1_1143'],
        VisualConceptId.picLangur: ['en_c2_2913'],
        VisualConceptId.picLapwing: ['en_c2_2914'],
        VisualConceptId.picLedger: ['en_b1_0540'],
        VisualConceptId.picLungfish: ['en_c2_2923'],
        VisualConceptId.picMacaw: ['en_c2_2926'],
        VisualConceptId.picMacrame: ['en_c2_3876'],
        VisualConceptId.picManatee: ['en_c2_2928'],
        VisualConceptId.picMangroveTree: ['ar_b2_1972', 'de_c2_2054', 'en_b2_0998', 'es_c1_2652', 'fr_c1_1518', 'fr_c2_2905', 'zh_b2_0903'],
        VisualConceptId.picMarimba: ['en_c2_3880'],
        VisualConceptId.picMarten: ['en_c2_2932'],
        VisualConceptId.picMedusa: ['en_c2_2936'],
        VisualConceptId.picMelodica: ['en_c2_3888'],
        VisualConceptId.picMetalFoundry: ['de_c2_4742', 'en_c2_1732'],
        VisualConceptId.picMinaret: ['en_b2_1318', 'en_c1_2357', 'es_c2_3597', 'zh_c2_5132'],
        VisualConceptId.picMonotreme: ['es_c2_2819'],
        VisualConceptId.picMustelid: ['es_c2_2828'],
        VisualConceptId.picNeuron: ['ar_b2_1468', 'en_b2_1129', 'fr_b2_1116', 'zh_b2_0833'],
        VisualConceptId.picOakAcorn: ['en_b1_1010'],
        VisualConceptId.picObelisk: ['en_b2_1323', 'es_c1_3156', 'es_c2_3710', 'tr_c1_3127'],
        VisualConceptId.picOboe: ['en_c2_3929', 'zh_b2_1200'],
        VisualConceptId.picOcarina: ['en_c2_3931'],
        VisualConceptId.picOrigamiCrane: ['en_b2_1900'],
        VisualConceptId.picPagoda: ['en_b2_1923'],
        VisualConceptId.picPaintPalette: ['en_b1_1339', 'fr_b1_0561'],
        VisualConceptId.picPanpipes: ['en_c2_3946'],
        VisualConceptId.picPeopleCrowd: ['en_a2_0079'],
        VisualConceptId.picPhysiotherapist: ['es_b1_0866', 'fr_a2_0494'],
        VisualConceptId.picPinkBlossom: ['en_b1_1020'],
        VisualConceptId.picPostman: ['fr_a2_0385', 'hy_a2_0182'],
        VisualConceptId.picPottersClay: ['en_b1_1283'],
        VisualConceptId.picPotteryKiln: ['en_b1_1320'],
        VisualConceptId.picPowerAdapter: ['en_b1_0701', 'es_b1_0528', 'fr_b1_0484'],
        VisualConceptId.picRadarDish: ['en_b1_0773', 'ru_b2_3073', 'zh_b2_0691'],
        VisualConceptId.picReceptionClerk: ['es_a2_0157'],
        VisualConceptId.picReedMarsh: ['en_b1_1078', 'en_b2_0999', 'en_b2_1041', 'en_b2_1996', 'en_c1_1948', 'es_b1_0936', 'es_b2_1161', 'es_c1_2506', 'es_c1_2651', 'es_c2_2709', 'fr_b1_0771', 'fr_b2_1280', 'fr_c1_1517', 'fr_c2_2949', 'hy_b1_0670', 'ru_b1_0724', 'tr_b1_0871', 'zh_b1_0663'],
        VisualConceptId.picRenaissanceLute: ['en_c2_3872'],
        VisualConceptId.picRepairTechnician: ['de_a2_0039', 'en_b1_0474', 'es_b1_0323', 'fr_a2_0372', 'tr_a2_0299', 'tr_a2_0581'],
        VisualConceptId.picRiverDelta: ['de_c2_2106', 'en_b1_0917', 'fr_b2_1373'],
        VisualConceptId.picRiverPebble: ['en_b1_1094'],
        VisualConceptId.picRockBoulder: ['en_b1_1022'],
        VisualConceptId.picRosePetal: ['en_b1_1097', 'es_b1_0977'],
        VisualConceptId.picSailCatamaran: ['en_b1_1903'],
        VisualConceptId.picSandDune: ['de_b2_0725', 'en_b1_0919', 'fr_b2_1288'],
        VisualConceptId.picSantur: ['en_c2_3774'],
        VisualConceptId.picSeaCucumber: ['en_c2_2818'],
        VisualConceptId.picSeaKelp: ['en_b2_1997'],
        VisualConceptId.picSeaSponge: ['es_c2_2791'],
        VisualConceptId.picServerRack: ['en_b1_0783'],
        VisualConceptId.picSingingChoir: ['ar_b1_1147', 'de_b1_0715', 'en_a2_0619', 'es_b1_0721', 'hy_a2_0510', 'ru_b2_1401', 'tr_a2_0679', 'zh_c2_5039'],
        VisualConceptId.picSmallChapel: ['en_c2_3729'],
        VisualConceptId.picStoneArch: ['en_b1_1261', 'en_b1_1263', 'zh_b2_1168'],
        VisualConceptId.picStoneColumn: ['en_b1_1342', 'fr_b2_1618'],
        VisualConceptId.picStoneFortress: ['en_b1_0928', 'es_c1_3212'],
        VisualConceptId.picThyroid: ['ar_b2_1469', 'de_b2_1155', 'en_b2_1166', 'hy_b2_0649'],
        VisualConceptId.picTileMosaic: ['ar_b1_1153', 'en_b1_1331'],
        VisualConceptId.picTiledDome: ['ar_b2_2106', 'en_b1_1294', 'es_b2_1411', 'fr_b2_1620', 'hy_b1_0933', 'ru_b2_1320', 'zh_b2_1167'],
        VisualConceptId.picTrackRunner: ['en_a2_0440'],
        VisualConceptId.picTrainConductor: ['de_b1_0832', 'fr_a2_0320'],
        VisualConceptId.picTvAntenna: ['en_b1_0704'],
        VisualConceptId.picTwinBrothers: ['fr_a2_0060', 'hy_b1_0104'],
        VisualConceptId.picVeniceGondola: ['en_b1_1907'],
        VisualConceptId.picVeterinarian: ['es_a2_0276', 'fr_b1_0288'],
        VisualConceptId.picVolcanicCrater: ['en_b1_0912', 'es_b1_0964', 'fr_b2_1218', 'ru_b2_3045'],
        VisualConceptId.picWaitingLine: ['es_a2_0197', 'ru_a2_0294'],
        VisualConceptId.picWallFresco: ['en_b1_1310'],
        VisualConceptId.picWallTapestry: ['de_c2_3398', 'en_b1_1372', 'fr_b2_1456'],
        VisualConceptId.picWasteLandfill: ['en_b1_1073', 'es_b1_0910'],
        VisualConceptId.picWaterPlant: ['en_c2_2840', 'es_c2_2757'],
        VisualConceptId.picWeavingLoom: ['en_b1_1323'],
        VisualConceptId.picWeddingCouple: ['ar_b1_1448', 'de_a1_0091', 'es_a2_0003', 'hy_a1_0153', 'ru_a1_0294', 'tr_a1_0290', 'zh_b1_0853'],
        VisualConceptId.picWhiteMarble: ['en_b1_1325', 'es_b1_1230', 'es_c2_2342'],
        VisualConceptId.picWifiRouter: ['en_b1_0779'],
        VisualConceptId.picWindGauge: ['en_b2_0931', 'es_c2_4274', 'ru_b2_3111'],
        VisualConceptId.picWoodChisel: ['en_b1_1280'],
        VisualConceptId.picYoungTree: ['en_b1_1113', 'ru_b2_1236'],
        VisualConceptId.railwayTrack: ['en_b1_0972', 'hy_b2_1031'],
        VisualConceptId.rainForest: ['de_b2_0631', 'es_b2_1242'],
        VisualConceptId.river: ['fr_b1_0747'],
        VisualConceptId.scenicView: ['en_b1_0981', 'es_b2_1546'],
        VisualConceptId.school: ['de_b1_0138'],
        VisualConceptId.seaCliff: ['es_b2_1194'],
        VisualConceptId.seaCove: ['es_b2_1615', 'es_b2_1616', 'ru_b2_3040'],
        VisualConceptId.siblingChild: ['ru_a2_0153', 'ru_a2_0154'],
        VisualConceptId.skinCreamJar: ['en_b1_1211'],
        VisualConceptId.townSquare: ['en_b1_0969', 'es_b1_1264', 'tr_b2_1799', 'tr_c1_3339'],
        VisualConceptId.train: ['ru_c1_3886'],
        VisualConceptId.u1f321: ['zh_b1_0645'],
        VisualConceptId.u1f332: ['en_b2_0949', 'en_c2_2752'],
        VisualConceptId.u1f333: ['de_b2_0702'],
        VisualConceptId.u1f347: ['en_c2_2875'],
        VisualConceptId.u1f433: ['en_c2_2660', 'es_c2_2826'],
        VisualConceptId.u1f43b: ['en_b2_1010'],
        VisualConceptId.u1f445: ['tr_a1_0611'],
        VisualConceptId.u1f45b: ['en_c2_1477', 'fr_b1_0958'],
        VisualConceptId.u1f468_200d_1f3a8: ['fr_b1_0286'],
        VisualConceptId.u1f469_200d_1f4bc: ['de_b1_0084', 'en_a2_0127', 'zh_a2_0056'],
        VisualConceptId.u1f469_200d_2695_fe0f: ['ar_b1_0720', 'ar_b1_0721', 'ar_b2_1492', 'de_b1_0543', 'de_b1_0544', 'en_b1_1232', 'fr_a2_0492', 'fr_b1_0652', 'hy_b2_0659', 'ru_a2_0422', 'ru_b1_0638', 'tr_b1_0783', 'zh_c1_1049'],
        VisualConceptId.u1f480: ['en_c1_2383'],
        VisualConceptId.u1f48a: ['de_b2_1021'],
        VisualConceptId.u1f4da: ['zh_b2_0550'],
        VisualConceptId.u1f50b: ['ru_b1_0523'],
        VisualConceptId.u1f512: ['fr_b1_0917'],
        VisualConceptId.u1f534: ['zh_a1_0385'],
        VisualConceptId.u1f535: ['zh_a1_0387'],
        VisualConceptId.u1f680: ['ar_b1_1281', 'de_c2_2763', 'ru_c1_4091', 'zh_b2_0752'],
        VisualConceptId.u1f682: ['fr_b2_1733'],
        VisualConceptId.u1f6a6: ['ru_c1_3903', 'ru_c1_3977'],
        VisualConceptId.u1f6b4: ['fr_a2_0325'],
        VisualConceptId.u1f7e1: ['zh_a1_0395'],
        VisualConceptId.u1f7e2: ['zh_a1_0393'],
        VisualConceptId.u1f987: ['en_c2_2666', 'es_c2_2824'],
        VisualConceptId.u1f988: ['en_c2_2672', 'es_c2_2808'],
        VisualConceptId.u1f989: ['es_c2_2832'],
        VisualConceptId.u1f993: ['en_b1_1070', 'hy_b2_1700'],
        VisualConceptId.u1f9ea: ['fr_b2_0795'],
        VisualConceptId.u1f9fb: ['fr_b1_0690'],
        VisualConceptId.u1faa8: ['de_b2_0710'],
        VisualConceptId.u2693: ['fr_b2_1741', 'ru_b2_2972'],
        VisualConceptId.u26aa: ['zh_a1_0389'],
        VisualConceptId.u26ab: ['zh_a1_0391'],
        VisualConceptId.village: ['en_b1_1908'],
        VisualConceptId.vocabAirConditioner: ['es_b1_1217'],
        VisualConceptId.vocabAlley: ['en_b1_1260', 'es_b1_1270', 'hy_b1_0044'],
        VisualConceptId.vocabBasement: ['fr_b2_1631'],
        VisualConceptId.vocabBorderCheckpoint: ['ar_b1_0861', 'de_b1_0878', 'en_b1_0904', 'es_b1_1158', 'es_b2_1617', 'tr_b1_0913', 'zh_b2_0046'],
        VisualConceptId.vocabBulletTrain: ['ar_b1_0859', 'es_b2_1387', 'ru_b2_1873', 'tr_b1_1133', 'zh_b1_0771'],
        VisualConceptId.vocabBusTerminal: ['en_b1_0989', 'fr_c2_3477'],
        VisualConceptId.vocabCarbonNanotubeLattice: ['es_c2_2066', 'ru_c1_4007', 'ru_c1_4179', 'ru_c2_4958'],
        VisualConceptId.vocabCompanyBoss: ['ar_b2_0741', 'de_b1_0017', 'es_b1_0316', 'fr_b2_0032', 'hy_b2_0021', 'ru_a2_0373', 'tr_b2_0435'],
        VisualConceptId.vocabDictionary: ['en_b1_0660', 'en_b1_1891', 'es_b1_0457', 'es_c2_1032', 'fr_b2_0681', 'fr_c1_2104', 'hy_b1_0357', 'hy_b2_0539', 'ru_b2_1771', 'tr_b2_0596', 'zh_b2_1110'],
        VisualConceptId.vocabDiploma: ['es_b1_0499'],
        VisualConceptId.vocabEntranceDoorwayArrowIn: ['hy_b1_0035', 'tr_b1_1200'],
        VisualConceptId.vocabFabricRolls: ['en_b1_1375'],
        VisualConceptId.vocabFarmersMarket: ['es_b1_1263', 'tr_b1_1172'],
        VisualConceptId.vocabGrassyPlains: ['de_c2_4673', 'en_b1_0967', 'en_b2_1021', 'zh_b1_0507', 'zh_b2_1356'],
        VisualConceptId.vocabGuesthouse: ['de_b2_1677'],
        VisualConceptId.vocabLawyer: ['en_b2_0852'],
        VisualConceptId.vocabMerchantWithGoods: ['fr_a2_0373', 'fr_b2_0028', 'tr_a2_0582'],
        VisualConceptId.vocabMonastery: ['en_b2_1901', 'es_b2_1574'],
        VisualConceptId.vocabNaturalWaterSpring: ['es_b1_0966', 'ru_c1_4581'],
        VisualConceptId.vocabParkPavilion: ['en_b1_1341', 'en_c1_2299'],
        VisualConceptId.vocabPetroglyphStone: ['en_b2_1328', 'es_c1_3019', 'hy_b2_1542'],
        VisualConceptId.vocabStudentDormitory: ['fr_c2_3423'],
        VisualConceptId.vocabSuburbanHouses: ['en_b1_0961', 'en_b2_1338', 'tr_b1_1130'],
        VisualConceptId.vocabTheaterStage: ['zh_b1_0483'],
        VisualConceptId.vocabTourGuide: ['de_b2_1787', 'es_a2_0193', 'ru_b2_2867', 'tr_b1_0914'],
        VisualConceptId.vocabTreeLinedBoulevard: ['en_b1_0898'],
        VisualConceptId.vocabWoodLogs: ['en_b1_1130'],
        VisualConceptId.vocabYogurtDrinkMint: ['hy_b1_1140'],
        VisualConceptId.waterfall: ['en_b1_1026', 'es_b1_0934'],
        VisualConceptId.yard: ['zh_b1_0581'],
      };
      final pending = <String, VisualConceptId>{
        for (final group in expected.entries)
          for (final id in group.value) id: group.key,
      };
      final shards = pending.keys.map((id) {
        final parts = id.split('_');
        return (parts[0], parts[1]);
      }).toSet();
      for (final (language, level) in shards) {
        final raw = await rootBundle.loadString(
          'assets/vocab/$language/$level.json',
          cache: false,
        );
        final entries = CefrVocabBankRepository.parseShardJson(
          raw, courseId: language, levelCode: level,
        );
        for (final word in entries) {
          final id = pending.remove(word.id);
          if (id == null) continue;
          expect(LevelArtPack.select([word], const []), {id}, reason: word.id);
          expect(artIndex, contains(id));
          expect(VectorObjectArt.artwork, contains(id));
        }
      }
      expect(pending, isEmpty);
    });

    test('Incidental mentions in longer definitions stay unillustrated', () {
      for (final (word, gloss) in const [
        ("guardrail", "حفاظ نظارتی و حد ایمنی در مدیریت ریسک الگوریتمی"),
        ("iconographie religieuse et lecture des symboles", "شمایل‌نگاری و نمادشناسی در تاریخ هنر دینی دانش خوانش رنگ‌ها، گل نیلوفر، درخت سرو، هاله نور و خطاطی در نگارگری، نقاشی دیواری و تندیس‌های تاریخی موزه‌ها"),
        ("coopération entre médecine du sport, kinésithérapie et préparation physique", "کار تیمی هماهنگ میان پزشک، فیزیوتراپیست، تغذیه‌شناس و مربی حول سلامت فردی ورزشکار"),
        ("dôme de chaleur", "گنبد حرارتی پایدار"),
        ("diapir", "گنبد نمکی یا توده نفوذیِ بالاآمده در لایه‌ها"),
        ("распределённый реестр и блокчейн", "دفتر کل توزیع‌شده و زنجیره بلوک"),
      ]) {
        expect(VisualConceptCatalog.match(targetText: word, meaningFa: gloss), isNull);
      }
    });

    test('Every concept has one unique cell in a decodable atlas', () async {
      final cells = VectorObjectArt.artwork;
      expect(cells.keys.toSet(), VisualConceptId.values.toSet());
      expect(cells.values.toSet(), List.generate(1784, (i) => i).toSet());
      final paths = cells.values.map(VectorObjectArt.assetFor).toSet();
      expect(paths, hasLength(29));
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
