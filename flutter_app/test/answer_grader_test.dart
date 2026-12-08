import 'package:flutter_test/flutter_test.dart';
import 'package:poland/data/curriculum/answer_grader.dart';
import 'package:poland/data/models/models.dart';
import 'package:poland/utils/answer_normalizer.dart';

void main() {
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
}
