import 'dart:math' as math;
import 'dart:typed_data';
import 'package:poland/system/practice_signal.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:poland/data/curriculum/answer_grader.dart';
import 'package:poland/data/curriculum/answer_synonym_matcher.dart';
import 'package:poland/data/curriculum/cefr_vocab_bank_repository.dart';
import 'package:poland/data/models/models.dart';
import 'package:poland/utils/answer_normalizer.dart';

void main() {
  test('Practice rejects silence, clipped recordings and short input', () {
    expect(SpeechTrace.measure(Uint8List(32000), 16000).valid, isFalse);
    expect(SpeechTrace.measure(Uint8List(12), 16000).valid, isFalse);
    final loud = ByteData(32000);
    for (var i = 0; i < loud.lengthInBytes; i += 2) {
      loud.setInt16(i, 32767, Endian.little);
    }
    expect(SpeechTrace.measure(loud.buffer.asUint8List(), 16000).valid, isFalse);
  });

  test('Pitch direction, time and pauses are measured separately from transcription', () {
    SpeechTrace tone(int hz, double duration, double slope, {bool gap = false}) {
      final audio = ByteData(2 * (duration * hz).round());
      for (int i = 0; i < audio.lengthInBytes ~/ 2; i++) {
        final t = i / hz;
        if (gap && t > .3 && t < .7) continue;
        final phase = 2 * math.pi * (140*t + .5*slope*t*t);
        audio.setInt16(2*i, (12000*math.sin(phase)).round(), Endian.little);
      }
      return SpeechTrace.measure(audio.buffer.asUint8List(), hz);
    }
    final rising = tone(16000, 1, 120);
    final falling = tone(24000, 1, -50);
    expect(rising.valid && falling.valid, isTrue);
    expect(rising.seconds, closeTo(1, .05));
    expect(rising.ending, greaterThan(1.8));
    expect(falling.ending, lessThan(-1.8));
    expect(falling.compare(rising).length, greaterThan(1));
    expect(tone(22050, 1, 40, gap: true).pauseShare, greaterThan(.25));
  });

  test('Speaking requires the complete ordered utterance', () {
    const prompt = SpeakingExercise(id: 's', promptFa: '', targetText: 'Tea or coffee?',
        meaningFa: 'چای یا قهوه؟', grammarTipFa: '');
    bool accepted(String input) => AnswerGrader.grade(
        exercise: prompt, userAnswer: input, courseId: 'en').isCorrect;
    expect(accepted('TEA or coffee'), isTrue);
    for (final input in ['', 'tea', 'coffee or tea', 'tea coffee', 'tea or coffee please']) {
      expect(accepted(input), isFalse);
    }
    expect(AnswerGrader.spokenPieces(['Tee', ' ', 'und', ' ', 'Tee!'], 'tee und'), {0, 2});
    expect(AnswerGrader.spokenPieces(['你好', '世界'], '你 好'), {0});
    expect(AnswerGrader.spokenPieces(['مَاء', 'بَارِد'], 'ماء بارد'), {0, 1});
  });
  test('Speech alignment handles repeated words, revisions and language-specific contrasts', () {
    expect(AnswerGrader.spokenPieces(['go','to','the','park'], 'to the park go'), {1,2,3});
    expect(AnswerGrader.spokenPieces(['go','go'], 'go'), {0});
    expect(AnswerGrader.spokenPieces(['你好','世界'], '你好世', courseId: 'zh'), {0});
    expect(AnswerGrader.speechKey("we’ll", 'en'), 'we will');
    expect(AnswerGrader.speechKey('well', 'en'), 'well');
    expect(AnswerGrader.speechKey('ILIK', 'tr'), 'ılık');
    expect(AnswerGrader.speechKey('schön', 'de'), isNot('schon'));
    expect(AnswerGrader.speechKey('año', 'es'), isNot('ano'));
    expect(AnswerGrader.speechKey('Thé !', 'fr'), 'thé');
    expect(AnswerGrader.speechKey('Привет!', 'ru'), 'привет');
    expect(AnswerGrader.speechKey('Բարև։', 'hy'), AnswerGrader.speechKey('բարև', 'hy'));
    expect(AnswerGrader.speechKey('مَرْحَبًا', 'ar'), 'مرحبا');
  });

  group('normalizeAnswer Persian & multi-script robustness', () {
    test('unifies Persian ZWNJ, spacing after می, and Yeh/Waw variants', () {
      expect(normalizeAnswer('می‌خواهم'), normalizeAnswer('میخواهم'));
      expect(normalizeAnswer('می‌خواهم'), normalizeAnswer('می خواهم'));
      expect(normalizeAnswer('متأسفم'), normalizeAnswer('متاسفم'));
      expect(normalizeAnswer('مسئله'), normalizeAnswer('مسیله'));
    });
  });

  group('AnswerGrader MultipleChoice & TodayReview semantic grading', () {
    test('accepts any semantically valid synonym option for Sorry/Excuse me instead of punishing user', () {
      const ex = MultipleChoiceExercise(
        id: 'mc_sorry',
        promptFa: 'معنی درست چیست؟',
        targetText: 'Sorry',
        options: ['متأسفم', 'ببخشید', 'ببخشید (جلب توجه)', 'صبح بخیر'],
        correctAnswer: 'متأسفم',
        grammarTipFa: '',
      );

      final exact = AnswerGrader.grade(exercise: ex, userAnswer: 'متأسفم', courseId: 'en');
      expect(exact.isCorrect, isTrue);
      expect(exact.isAcceptedSynonym, isFalse);

      final syn1 = AnswerGrader.grade(exercise: ex, userAnswer: 'ببخشید', courseId: 'en');
      expect(syn1.isCorrect, isTrue);
      expect(syn1.isAcceptedSynonym, isTrue);
      expect(syn1.positiveNoteFa, isNotNull);

      final syn2 = AnswerGrader.grade(
        exercise: ex,
        userAnswer: 'ببخشید (جلب توجه)',
        courseId: 'en',
      );
      expect(syn2.isCorrect, isTrue);
      expect(syn2.isAcceptedSynonym, isTrue);

      final wrong = AnswerGrader.grade(exercise: ex, userAnswer: 'صبح بخیر', courseId: 'en');
      expect(wrong.isCorrect, isFalse);
    });

    test('preserves strict grading for deliberate grammatical contrasts like He vs She', () {
      const ex = MultipleChoiceExercise(
        id: 'mc_he',
        promptFa: 'معنی درست چیست؟',
        targetText: 'He',
        options: ['او (آقا / پسر)', 'او (خانم)', 'من', 'ما'],
        correctAnswer: 'او (آقا / پسر)',
        grammarTipFa: '',
      );

      expect(
        AnswerGrader.grade(exercise: ex, userAnswer: 'او (آقا / پسر)', courseId: 'en').isCorrect,
        isTrue,
      );
      expect(
        AnswerGrader.grade(exercise: ex, userAnswer: 'او (خانم)', courseId: 'en').isCorrect,
        isFalse,
      );
    });

    test('accepts target-language synonyms in Reverse MC across languages', () {
      const ex = MultipleChoiceExercise(
        id: 'mc_rev_sorry',
        promptFa: 'معادل درست؟',
        targetText: 'ببخشید',
        options: ['Sorry', 'Excuse me', 'Book', 'Water'],
        correctAnswer: 'Sorry',
        grammarTipFa: '',
        isReverseFaToEn: true,
      );

      final syn = AnswerGrader.grade(exercise: ex, userAnswer: 'Excuse me', courseId: 'en');
      expect(syn.isCorrect, isTrue);
      expect(syn.isAcceptedSynonym, isTrue);

      final wrong = AnswerGrader.grade(exercise: ex, userAnswer: 'Book', courseId: 'en');
      expect(wrong.isCorrect, isFalse);
    });

    test('TodayReview gradeReviewOption accepts semantically equivalent Persian answers', () {
      final res = AnswerGrader.gradeReviewOption(
        chosen: 'ببخشید',
        canonicalMeaningFa: 'متأسفم',
        courseId: 'en',
      );
      expect(res.isCorrect, isTrue);
      expect(res.isAcceptedSynonym, isTrue);
      expect(res.positiveNoteFa, isNotNull);

      final wrong = AnswerGrader.gradeReviewOption(
        chosen: 'کتاب',
        canonicalMeaningFa: 'متأسفم',
        courseId: 'en',
      );
      expect(wrong.isCorrect, isFalse);
    });
  });

  group('AnswerGrader TypeTranslation contractions, synonyms & typo tolerance', () {
    test('accepts English contractions and expanded forms interchangeably', () {
      const ex = TypeTranslationExercise(
        id: 'type_contraction',
        promptFa: 'بنویس',
        targetText: 'من خوبم',
        acceptedAnswers: ["I'm fine"],
        hintFa: '',
        grammarTipFa: '',
      );

      expect(
        AnswerGrader.grade(exercise: ex, userAnswer: 'I am fine', courseId: 'en').isCorrect,
        isTrue,
      );
      expect(
        AnswerGrader.grade(exercise: ex, userAnswer: 'im fine', courseId: 'en').isCorrect,
        isTrue,
      );
    });

    test('accepts minor 1-character typos on >=5 char words with spelling note, rejects wrong short words', () {
      const longWord = TypeTranslationExercise(
        id: 'type_de',
        promptFa: 'بنویس',
        targetText: 'ببخشید',
        acceptedAnswers: ['Entschuldigung'],
        hintFa: '',
        grammarTipFa: '',
      );
      final typo = AnswerGrader.grade(
        exercise: longWord,
        userAnswer: 'Entschudigung',
        courseId: 'de',
      );
      expect(typo.isCorrect, isTrue);
      expect(typo.isAcceptedTypo, isTrue);
      expect(typo.positiveNoteFa, contains('Entschuldigung'));

      const shortWord = TypeTranslationExercise(
        id: 'type_short',
        promptFa: 'بنویس',
        targetText: 'گربه',
        acceptedAnswers: ['cat'],
        hintFa: '',
        grammarTipFa: '',
      );
      expect(
        AnswerGrader.grade(exercise: shortWord, userAnswer: 'car', courseId: 'en').isCorrect,
        isFalse,
      );
    });

    test('accepts valid synonyms in Typing across all 9 languages', () {
      final cases = <(String, String, String)>[
        ('en', 'Sorry', 'Excuse me'),
        ('es', 'Lo siento', 'Perdón'),
        ('de', 'Tut mir leid', 'Entschuldigung'),
        ('fr', 'Désolé', 'Excusez-moi'),
        ('tr', 'Merhaba', 'Selam'),
        ('ru', 'Простите', 'Извините'),
        ('hy', 'Կներեք', 'Ներեցեք'),
        ('zh', '对不起', '请问'),
        ('ar', 'آسف', 'عفواً'),
      ];

      for (final (cid, canonical, typed) in cases) {
        final ex = TypeTranslationExercise(
          id: 'type_syn_$cid',
          promptFa: 'بنویس',
          targetText: 'ببخشید',
          acceptedAnswers: [canonical],
          hintFa: '',
          grammarTipFa: '',
        );
        final res = AnswerGrader.grade(exercise: ex, userAnswer: typed, courseId: cid);
        expect(res.isCorrect, isTrue, reason: 'Expected $cid "$typed" to match "$canonical"');
      }
    });

    test('does NOT apply 1-char typo tolerance to Chinese characters', () {
      const zh = TypeTranslationExercise(
        id: 'type_zh',
        promptFa: 'بنویس',
        targetText: 'سلام',
        acceptedAnswers: ['你好'],
        hintFa: '',
        grammarTipFa: '',
      );
      expect(
        AnswerGrader.grade(exercise: zh, userAnswer: '你们', courseId: 'zh').isCorrect,
        isFalse,
      );
    });
  });

  group('AnswerGrader MatchingPairs deadlock-free semantic matching', () {
    test('accepts swapped synonymous pairs (Sorry ↔ ببخشید (جلب توجه) & Excuse me ↔ متأسفم) without deadlocking', () {
      const pairs = <(String, String)>[
        ('Please', 'لطفاً'),
        ('Thank you', 'ممنونم'),
        ('Sorry', 'متأسفم'),
        ('Excuse me', 'ببخشید (جلب توجه)'),
      ];
      final matchedLeft = <String>{};
      final matchedRight = <String>{};

      // User matches Sorry with ببخشید (جلب توجه)
      final first = AnswerGrader.canMatchPair(
        pairs: pairs,
        matchedLeft: matchedLeft,
        matchedRight: matchedRight,
        pickedLeft: 'Sorry',
        pickedRight: 'ببخشید (جلب توجه)',
      );
      expect(first.isMatch, isTrue);
      expect(first.isSemanticMatch, isTrue);
      matchedLeft.add('Sorry');
      matchedRight.add('ببخشید (جلب توجه)');

      // Remaining Excuse me with متأسفم must ALSO succeed!
      final second = AnswerGrader.canMatchPair(
        pairs: pairs,
        matchedLeft: matchedLeft,
        matchedRight: matchedRight,
        pickedLeft: 'Excuse me',
        pickedRight: 'متأسفم',
      );
      expect(second.isMatch, isTrue);
      matchedLeft.add('Excuse me');
      matchedRight.add('متأسفم');

      // Wrong pairing still rejected!
      final wrong = AnswerGrader.canMatchPair(
        pairs: pairs,
        matchedLeft: matchedLeft,
        matchedRight: matchedRight,
        pickedLeft: 'Please',
        pickedRight: 'ممنونم',
      );
      expect(wrong.isMatch, isFalse);
    });

    test('accepts Russian Простите ↔ ببخشید and Извините ↔ متأسفم / ببخشید cleanly', () {
      const pairs = <(String, String)>[
        ('Спасибо', 'ممنون'),
        ('Простите', 'متأسفم / ببخشید'),
        ('Извините', 'ببخشید'),
      ];
      final matchedLeft = <String>{};
      final matchedRight = <String>{};

      final r1 = AnswerGrader.canMatchPair(
        pairs: pairs,
        matchedLeft: matchedLeft,
        matchedRight: matchedRight,
        pickedLeft: 'Простите',
        pickedRight: 'ببخشید',
      );
      expect(r1.isMatch, isTrue);
      matchedLeft.add('Простите');
      matchedRight.add('ببخشید');

      final r2 = AnswerGrader.canMatchPair(
        pairs: pairs,
        matchedLeft: matchedLeft,
        matchedRight: matchedRight,
        pickedLeft: 'Извините',
        pickedRight: 'متأسفم / ببخشید',
      );
      expect(r2.isMatch, isTrue);
    });
  });

  group('AnswerGrader universal synonym matching & explicit disambiguation guard', () {
    tearDown(CefrVocabBankRepository.clearCache);

    test('accepts hi, Hi, hey, greetings when general prompt asks for سلام (Hello/greeting)', () {
      const exHello = TypeTranslationExercise(
        id: 'type_salam_hello',
        promptFa: 'کلمه انگلیسیش رو بنویسید',
        targetText: 'سلام',
        acceptedAnswers: ['Hello'],
        hintFa: 'H____',
        grammarTipFa: '',
      );

      for (final ans in ['hi', 'Hi', 'HI!', 'hey', 'hello', 'greetings']) {
        final verdict = AnswerGrader.grade(
          exercise: exHello,
          userAnswer: ans,
          courseId: 'en',
        );
        expect(verdict.isCorrect, isTrue, reason: 'Expected "$ans" to be accepted for سلام');
      }

      final hiVerdict = AnswerGrader.grade(
        exercise: exHello,
        userAnswer: 'hi',
        courseId: 'en',
      );
      expect(hiVerdict.isAcceptedSynonym, isTrue);
      expect(hiVerdict.positiveNoteFa, contains('Hello'));

      // Also works when canonical is "greeting" (سلام و احوال‌پرسی)
      const exGreeting = TypeTranslationExercise(
        id: 'type_salam_greeting',
        promptFa: 'معادل این واژه را بنویس:',
        targetText: 'سلام و احوال‌پرسی',
        acceptedAnswers: ['greeting'],
        hintFa: '',
        grammarTipFa: '',
      );
      expect(
        AnswerGrader.grade(exercise: exGreeting, userAnswer: 'hi', courseId: 'en').isCorrect,
        isTrue,
      );
    });

    test('accepts broad English synonym pairs and US/UK spelling equivalents', () {
      final pairs = <(String fa, String canonical, String synonym)>[
        ('خداحافظ', 'Goodbye', 'bye'),
        ('ممنون', 'Thank you', 'thanks'),
        ('مادر', 'Mother', 'mom'),
        ('پدر', 'Father', 'dad'),
        ('بزرگ', 'Large', 'big'),
        ('کوچک', 'Little', 'small'),
        ('فیلم', 'Film', 'movie'),
        ('فروشگاه', 'Store', 'shop'),
        ('ماشین', 'Automobile', 'car'),
        ('مبل', 'Couch', 'sofa'),
        ('پاییز', 'Autumn', 'fall'),
        ('تعطیلات', 'Vacation', 'holiday'),
        ('رنگ', 'Color', 'colour'),
        ('سریع', 'Quick', 'fast'),
        ('خوشحال', 'Glad', 'happy'),
        ('شروع کردن', 'Start', 'begin'),
        ('تعمیر کردن', 'Repair', 'fix'),
        ('شاید', 'Perhaps', 'maybe'),
        ('بله', 'Yes', 'yeah'),
        ('نه', 'No', 'nope'),
        ('خانه', 'House', 'home'),
        ('باهوش', 'Clever', 'smart'),
        ('آپارتمان', 'Apartment', 'flat'),
      ];

      for (final (fa, canonical, synonym) in pairs) {
        final ex = TypeTranslationExercise(
          id: 'syn_${canonical.toLowerCase()}',
          promptFa: 'کلمه انگلیسیش رو بنویسید',
          targetText: fa,
          acceptedAnswers: [canonical],
          hintFa: '',
          grammarTipFa: '',
        );
        final res = AnswerGrader.grade(
          exercise: ex,
          userAnswer: synonym,
          courseId: 'en',
        );
        expect(
          res.isCorrect,
          isTrue,
          reason: 'Expected "$synonym" to be accepted for "$fa" ($canonical)',
        );
      }
    });

    test('supports phrase-level word-by-word synonym substitution and contractions', () {
      const exAli = TypeTranslationExercise(
        id: 'phrase_hi_ali',
        promptFa: 'بنویس: «سلام، علی!»',
        targetText: 'سلام، علی!',
        acceptedAnswers: ['Hello Ali'],
        hintFa: '',
        grammarTipFa: '',
      );
      expect(
        AnswerGrader.grade(exercise: exAli, userAnswer: 'Hi Ali', courseId: 'en').isCorrect,
        isTrue,
      );

      const exMom = TypeTranslationExercise(
        id: 'phrase_my_mom',
        promptFa: 'بنویس: «مادر من»',
        targetText: 'My mother',
        acceptedAnswers: ['My mother'],
        hintFa: '',
        grammarTipFa: '',
      );
      expect(
        AnswerGrader.grade(exercise: exMom, userAnswer: 'My mom', courseId: 'en').isCorrect,
        isTrue,
      );

      const exBigHome = TypeTranslationExercise(
        id: 'phrase_big_home',
        promptFa: 'ترجمه این عبارت رو بنویس',
        targetText: 'یک خانه بزرگ',
        acceptedAnswers: ['A big house'],
        hintFa: '',
        grammarTipFa: '',
      );
      expect(
        AnswerGrader.grade(exercise: exBigHome, userAnswer: 'A large home', courseId: 'en').isCorrect,
        isTrue,
      );

      const exGlad = TypeTranslationExercise(
        id: 'phrase_glad',
        promptFa: 'بنویس: «من خوشحالم»',
        targetText: 'من خوشحالم',
        acceptedAnswers: ['I am happy'],
        hintFa: '',
        grammarTipFa: '',
      );
      expect(
        AnswerGrader.grade(exercise: exGlad, userAnswer: "I'm glad", courseId: 'en').isCorrect,
        isTrue,
      );
    });

    test('dynamically accepts any two words sharing the same Persian meaning in loaded CEFR vocab bank', () {
      CefrVocabBankRepository.seedCacheForTest('en', CourseLevel.upperIntermediate, const [
        CefrVocabEntry(
          id: 'test_v1',
          courseId: 'en',
          levelCode: 'b2',
          word: 'crimson',
          posFa: 'صفت',
          topicFa: 'رنگ‌ها',
          meaningFa: 'قرمز سیر',
          pronunciationFa: 'کریمزن',
          exampleTarget: '',
          exampleFa: '',
        ),
        CefrVocabEntry(
          id: 'test_v2',
          courseId: 'en',
          levelCode: 'b2',
          word: 'scarlet',
          posFa: 'صفت',
          topicFa: 'رنگ‌ها',
          meaningFa: 'قرمز سیر',
          pronunciationFa: 'اسکارلت',
          exampleTarget: '',
          exampleFa: '',
        ),
      ]);

      const ex = TypeTranslationExercise(
        id: 'type_crimson',
        promptFa: 'معادل این واژه را بنویس:',
        targetText: 'قرمز سیر',
        acceptedAnswers: ['crimson'],
        hintFa: '',
        grammarTipFa: '',
      );
      final res = AnswerGrader.grade(
        exercise: ex,
        userAnswer: 'scarlet',
        courseId: 'en',
      );
      expect(res.isCorrect, isTrue);
      expect(res.isAcceptedSynonym, isTrue);
    });

    test('enforces exact specified word when prompt/source explicitly clarifies register, dialect, or form', () {
      // 1. Informal register explicitly specified: سلام (صمیمی) -> requires hi, rejects hello
      const exInformal = TypeTranslationExercise(
        id: 'explicit_informal',
        promptFa: 'کلمه انگلیسیش رو بنویسید',
        targetText: 'سلام (صمیمی)',
        acceptedAnswers: ['hi'],
        hintFa: '',
        grammarTipFa: '',
      );
      expect(
        AnswerSynonymMatcher.hasExplicitWordConstraint(
          promptFa: exInformal.promptFa,
          sourceText: exInformal.targetText,
        ),
        isTrue,
      );
      expect(
        AnswerGrader.grade(exercise: exInformal, userAnswer: 'hi', courseId: 'en').isCorrect,
        isTrue,
      );
      expect(
        AnswerGrader.grade(exercise: exInformal, userAnswer: 'hello', courseId: 'en').isCorrect,
        isFalse,
      );

      // 2. Formal register explicitly specified: سلام (رسمی) -> requires Hello, rejects hi
      const exFormal = TypeTranslationExercise(
        id: 'explicit_formal',
        promptFa: 'کلمه انگلیسیش رو بنویسید',
        targetText: 'سلام (رسمی)',
        acceptedAnswers: ['Hello'],
        hintFa: '',
        grammarTipFa: '',
      );
      expect(
        AnswerGrader.grade(exercise: exFormal, userAnswer: 'Hello', courseId: 'en').isCorrect,
        isTrue,
      );
      expect(
        AnswerGrader.grade(exercise: exFormal, userAnswer: 'hi', courseId: 'en').isCorrect,
        isFalse,
      );

      // 3. Context nuance explicitly specified: ببخشید (جلب توجه) -> requires Excuse me, rejects Sorry
      const exExcuse = TypeTranslationExercise(
        id: 'explicit_excuse',
        promptFa: 'ترجمه این عبارت رو بنویس',
        targetText: 'ببخشید (جلب توجه)',
        acceptedAnswers: ['Excuse me'],
        hintFa: '',
        grammarTipFa: '',
      );
      expect(
        AnswerGrader.grade(exercise: exExcuse, userAnswer: 'Excuse me', courseId: 'en').isCorrect,
        isTrue,
      );
      expect(
        AnswerGrader.grade(exercise: exExcuse, userAnswer: 'Sorry', courseId: 'en').isCorrect,
        isFalse,
      );

      // 4. Starting-letter / prompt cue explicitly specified
      const exLetterCue = TypeTranslationExercise(
        id: 'explicit_letter',
        promptFa: 'کلمه انگلیسی سلام (شروع با حرف H) را بنویسید',
        targetText: 'سلام',
        acceptedAnswers: ['Hello'],
        hintFa: '',
        grammarTipFa: '',
      );
      expect(
        AnswerGrader.grade(exercise: exLetterCue, userAnswer: 'Hello', courseId: 'en').isCorrect,
        isTrue,
      );
      expect(
        AnswerGrader.grade(exercise: exLetterCue, userAnswer: 'hi', courseId: 'en').isCorrect,
        isFalse,
      );

      // 5. Dialect explicitly specified: پاییز (آمریکایی) -> requires fall, rejects autumn
      const exDialect = TypeTranslationExercise(
        id: 'explicit_dialect',
        promptFa: 'کلمه انگلیسیش رو بنویسید',
        targetText: 'پاییز (آمریکایی)',
        acceptedAnswers: ['fall'],
        hintFa: '',
        grammarTipFa: '',
      );
      expect(
        AnswerGrader.grade(exercise: exDialect, userAnswer: 'fall', courseId: 'en').isCorrect,
        isTrue,
      );
      expect(
        AnswerGrader.grade(exercise: exDialect, userAnswer: 'autumn', courseId: 'en').isCorrect,
        isFalse,
      );

      // 6. Contraction form explicitly requested: شکل مخفف -> requires I'm fine, rejects I am fine
      const exShortForm = TypeTranslationExercise(
        id: 'explicit_short',
        promptFa: 'شکل مخفف «من خوبم» را بنویس',
        targetText: 'من خوبم',
        acceptedAnswers: ["I'm fine"],
        hintFa: '',
        grammarTipFa: '',
      );
      expect(
        AnswerGrader.grade(exercise: exShortForm, userAnswer: "I'm fine", courseId: 'en').isCorrect,
        isTrue,
      );
      expect(
        AnswerGrader.grade(exercise: exShortForm, userAnswer: 'I am fine', courseId: 'en').isCorrect,
        isFalse,
      );
    });

    test('supports synonyms in WordBank & FillBlank while rejecting unrelated wrong answers', () {
      const wb = WordBankExercise(
        id: 'wb_hello_ali',
        promptFa: 'بساز: «سلام، علی!»',
        targetText: 'Hello Ali',
        orderedTokens: ['Hello', 'Ali'],
        distractors: ['Hi', 'Bye'],
        grammarTipFa: '',
      );
      expect(
        AnswerGrader.grade(exercise: wb, userAnswer: 'Hi Ali', courseId: 'en').isCorrect,
        isTrue,
      );
      expect(
        AnswerGrader.grade(exercise: wb, userAnswer: 'Bye Ali', courseId: 'en').isCorrect,
        isFalse,
      );

      const fb = FillBlankExercise(
        id: 'fb_large',
        promptFa: 'جای خالی را پر کن',
        sentenceWithBlank: 'This is a ___ house.',
        translationFa: 'این یک خانه بزرگ است.',
        options: ['big', 'large', 'small', 'red'],
        correctAnswer: 'large',
        grammarTipFa: '',
      );
      expect(
        AnswerGrader.grade(exercise: fb, userAnswer: 'big', courseId: 'en').isCorrect,
        isTrue,
      );
      expect(
        AnswerGrader.grade(exercise: fb, userAnswer: 'small', courseId: 'en').isCorrect,
        isFalse,
      );

      // Zero false positives on unrelated words
      const exHello = TypeTranslationExercise(
        id: 'type_neg_check',
        promptFa: 'کلمه انگلیسیش رو بنویسید',
        targetText: 'سلام',
        acceptedAnswers: ['Hello'],
        hintFa: '',
        grammarTipFa: '',
      );
      for (final wrong in ['book', 'goodbye', 'water', 'no', 'good morning']) {
        expect(
          AnswerGrader.grade(exercise: exHello, userAnswer: wrong, courseId: 'en').isCorrect,
          isFalse,
          reason: 'Expected "$wrong" NOT to match Hello',
        );
      }
    });
  });
}
