import '../../utils/answer_normalizer.dart';
import '../models/models.dart';
import 'answer_synonym_matcher.dart';
import 'distractor_quality_filter.dart';

/// Pedagogical grading verdict returned by [AnswerGrader].
class GradeOutcome {
  final bool isCorrect;
  final String? positiveNoteFa;
  final bool isAcceptedSynonym;
  final bool isAcceptedTypo;
  final bool isSoClose;
  final List<String> missingTokens;

  const GradeOutcome({
    required this.isCorrect,
    this.positiveNoteFa,
    this.isAcceptedSynonym = false,
    this.isAcceptedTypo = false,
    this.isSoClose = false,
    this.missingTokens = const [],
  });
}

/// Result of checking whether a user-picked pair in [MatchingPairsExercise] is valid.
class PairMatchOutcome {
  final bool isMatch;
  final bool isSemanticMatch;
  final String? noteFa;

  const PairMatchOutcome({
    required this.isMatch,
    this.isSemanticMatch = false,
    this.noteFa,
  });
}

/// Smart, learner-friendly answer grading engine across all 9 languages.
class AnswerGrader {
  AnswerGrader._();

  static final RegExp _cjkRegex = RegExp(r'[\u4E00-\u9FFF]');
  static final RegExp _guillemetRegex = RegExp(r'«([^»]+)»');

  /// Canonical contraction expansions (post-`normalizeAnswer`, where apostrophes are stripped).
  static const Map<String, String> _englishContractions = <String, String>{
    'im': 'i am',
    'ive': 'i have',
    'id': 'i would',
    'ill': 'i will',
    'youre': 'you are',
    'youve': 'you have',
    'youll': 'you will',
    'youd': 'you would',
    'hes': 'he is',
    'shes': 'she is',
    'its': 'it is',
    'were': 'we are',
    'weve': 'we have',
    'well': 'we will',
    'theyre': 'they are',
    'theyve': 'they have',
    'theyll': 'they will',
    'thats': 'that is',
    'whats': 'what is',
    'whos': 'who is',
    'wheres': 'where is',
    'heres': 'here is',
    'theres': 'there is',
    'lets': 'let us',
    'dont': 'do not',
    'doesnt': 'does not',
    'didnt': 'did not',
    'cant': 'cannot',
    'wont': 'will not',
    'wouldnt': 'would not',
    'couldnt': 'could not',
    'shouldnt': 'should not',
    'isnt': 'is not',
    'arent': 'are not',
    'wasnt': 'was not',
    'werent': 'were not',
    'havent': 'have not',
    'hasnt': 'has not',
    'hadnt': 'had not',
  };

  /// Grades any [Exercise] submission across all 9 languages.
  static GradeOutcome grade({
    required Exercise exercise,
    required String userAnswer,
    required String courseId,
    bool forceCorrect = false,
  }) {
    if (forceCorrect ||
        exercise is VocabIntroExercise ||
        exercise is MatchingPairsExercise) {
      return const GradeOutcome(isCorrect: true);
    }

    if (exercise is ImageSelectExercise) {
      final normUser = userAnswer.trim().toLowerCase();
      final normCorrect = exercise.correctConceptKey.trim().toLowerCase();
      return GradeOutcome(isCorrect: normUser.isNotEmpty && normUser == normCorrect);
    }

    if (exercise is ChatCompleteExercise) {
      final normUser = _canonicalWithContractions(userAnswer);
      final normCorrect = _canonicalWithContractions(exercise.correctAnswer);
      return GradeOutcome(isCorrect: normUser.isNotEmpty && normUser == normCorrect);
    }

    if (exercise is MultipleChoiceExercise) {
      final isPersian = !exercise.isReverseFaToEn;
      return _gradeChoice(
        userAnswer: userAnswer,
        correctAnswer: exercise.correctAnswer,
        isPersian: isPersian,
        courseId: courseId,
        promptFa: exercise.promptFa,
        sourceText: exercise.targetText,
      );
    }

    if (exercise is ListeningExercise) {
      final isPersian =
          exercise.correctAnswer.trim().toLowerCase() !=
              exercise.targetText.trim().toLowerCase() &&
          DistractorQualityFilter.looksLikePersianOption(
            exercise.correctAnswer,
            courseId,
          );
      return _gradeChoice(
        userAnswer: userAnswer,
        correctAnswer: exercise.correctAnswer,
        isPersian: isPersian,
        courseId: courseId,
        promptFa: exercise.promptFa,
        sourceText: exercise.targetText,
      );
    }

    if (exercise is FillBlankExercise) {
      final normUser = _canonicalWithContractions(userAnswer);
      final normCorrect = _canonicalWithContractions(exercise.correctAnswer);
      if (normUser.isEmpty) return const GradeOutcome(isCorrect: false);
      if (normUser == normCorrect) {
        return const GradeOutcome(isCorrect: true);
      }
      final hasConstraint = AnswerSynonymMatcher.hasExplicitWordConstraint(
        promptFa: exercise.promptFa,
        sourceText: exercise.translationFa,
      );
      if (!hasConstraint &&
          AnswerSynonymMatcher.areTargetClusterSynonyms(
            userAnswer,
            exercise.correctAnswer,
          )) {
        return GradeOutcome(
          isCorrect: true,
          isAcceptedSynonym: true,
          positiveNoteFa:
              'آفرین! «${userAnswer.trim()}» هم هم‌معنی و کاملاً درسته (پاسخ اصلی درس: «${exercise.correctAnswer}»)',
        );
      }
      return const GradeOutcome(isCorrect: false);
    }

    if (exercise is WordBankExercise) {
      final normUser = _canonicalWithContractions(userAnswer);
      final normCorrect = _canonicalWithContractions(exercise.correctAnswer);
      if (normUser.isEmpty) return const GradeOutcome(isCorrect: false);
      if (normUser == normCorrect) {
        return const GradeOutcome(isCorrect: true);
      }
      final hasConstraint = AnswerSynonymMatcher.hasExplicitWordConstraint(
        promptFa: exercise.promptFa,
        sourceText: exercise.targetText,
      );
      if (!hasConstraint) {
        final sourceFa = _extractPersianSource(
          promptFa: exercise.promptFa,
          sourceText: exercise.targetText,
          courseId: courseId,
        );
        if (AnswerSynonymMatcher.areTargetAnswersEquivalent(
          userAnswer: userAnswer,
          acceptedAnswer: exercise.correctAnswer,
          courseId: courseId,
          sourceMeaningFa: sourceFa,
        )) {
          return GradeOutcome(
            isCorrect: true,
            isAcceptedSynonym: true,
            positiveNoteFa:
                'آفرین! «${userAnswer.trim()}» هم هم‌معنی و کاملاً درسته (پاسخ اصلی درس: «${exercise.correctAnswer}»)',
          );
        }
      }

      if (!exercise.isLetterSpelling && exercise.orderedTokens.length >= 2) {
        final soClose = _detectSoCloseTokens(
          userAnswer: userAnswer,
          expectedTokens: exercise.orderedTokens,
          courseId: courseId,
        );
        if (soClose != null) return soClose;
      }
      return const GradeOutcome(isCorrect: false);
    }

    if (exercise is TypeTranslationExercise) {
      return _gradeTyping(
        userAnswer: userAnswer,
        acceptedAnswers: exercise.acceptedAnswers,
        courseId: courseId,
        promptFa: exercise.promptFa,
        sourceText: exercise.targetText,
      );
    }

    if (exercise is SpeakingExercise) {
      final heard = speechKey(userAnswer, courseId);
      final target = speechKey(exercise.targetText, courseId);
      if (heard.isEmpty) return const GradeOutcome(isCorrect: false);
      if (heard == target) return const GradeOutcome(isCorrect: true);
      final words = courseId == 'zh'
          ? target.runes.map(String.fromCharCode).toList()
          : target.split(' ');
      final matched = spokenPieces(words, heard, courseId: courseId);
      final missing = [for (var i = 0; i < words.length; i++) if (!matched.contains(i)) words[i]];
      return GradeOutcome(
        isCorrect: false,
        isSoClose: matched.isNotEmpty && missing.length <= 1,
        missingTokens: missing,
        positiveNoteFa: missing.isEmpty
            ? 'یک بار دیگر فقط عبارت روی کارت را بگو.'
            : 'دوباره روی «${missing.take(3).join('، ')}» تمرکز کن.',
      );
    }

    final exact = normalizeAnswer(userAnswer) == normalizeAnswer(exercise.correctAnswer);
    return GradeOutcome(isCorrect: exact);
  }

  /// Grades an option click in Today's Spaced-Repetition Review session.
  static GradeOutcome gradeReviewOption({
    required String chosen,
    required String canonicalMeaningFa,
    required String courseId,
  }) {
    return _gradeChoice(
      userAnswer: chosen,
      correctAnswer: canonicalMeaningFa,
      isPersian: true,
      courseId: courseId,
    );
  }

  /// Returns `true` if [option] should be highlighted as a valid answer for [exercise]
  /// (either the canonical answer or an equivalent valid answer).
  static bool isOptionValidForExercise(
    Exercise exercise,
    String option,
    String courseId,
  ) {
    return grade(
      exercise: exercise,
      userAnswer: option,
      courseId: courseId,
    ).isCorrect;
  }

  /// Checks whether picking [pickedLeft] with [pickedRight] is a valid match in
  /// [MatchingPairsExercise].
  ///
  /// Accepts:
  /// 1. Direct exact pair in [pairs].
  /// 2. Semantically equivalent Persian meaning match ONLY IF the remaining unmatched
  ///    pairs still admit a valid 1-to-1 matching (preventing board deadlocks!).
  static PairMatchOutcome canMatchPair({
    required List<(String, String)> pairs,
    required Set<String> matchedLeft,
    required Set<String> matchedRight,
    required String pickedLeft,
    required String pickedRight,
  }) {
    // 1. Direct exact pair match
    if (pairs.any((p) => p.$1 == pickedLeft && p.$2 == pickedRight)) {
      return const PairMatchOutcome(isMatch: true);
    }

    // 2. Semantic equivalence match (e.g., Sorry ↔ ببخشید (جلب توجه) and Excuse me ↔ متأسفم)
    final canonicalEntry = pairs.where((p) => p.$1 == pickedLeft).toList();
    if (canonicalEntry.isEmpty) {
      return const PairMatchOutcome(isMatch: false);
    }
    final canonicalRight = canonicalEntry.first.$2;
    if (!_areMatchingMeaningsCompatible(canonicalRight, pickedRight)) {
      return const PairMatchOutcome(isMatch: false);
    }

    // Verify remaining unmatched cards still have a valid 1-to-1 compatible matching
    final remLeft = pairs
        .map((p) => p.$1)
        .where((l) => l != pickedLeft && !matchedLeft.contains(l))
        .toList();
    final remRight = pairs
        .map((p) => p.$2)
        .where((r) => r != pickedRight && !matchedRight.contains(r))
        .toList();

    final canonicalByLeft = <String, String>{
      for (final p in pairs) p.$1: p.$2,
    };

    if (_hasPerfectCompatibleMatching(remLeft, remRight, canonicalByLeft)) {
      return PairMatchOutcome(
        isMatch: true,
        isSemanticMatch: true,
        noteFa: 'هر دو معنی هم‌خانواده درست هستند («$pickedLeft» ≈ «$canonicalRight»).',
      );
    }

    return const PairMatchOutcome(isMatch: false);
  }

  static bool _areMatchingMeaningsCompatible(String a, String b) {
    if (normalizeAnswer(a) == normalizeAnswer(b)) return true;
    return DistractorQualityFilter.arePersianOptionsConflicting(a, b);
  }

  static bool _hasPerfectCompatibleMatching(
    List<String> lefts,
    List<String> rights,
    Map<String, String> canonicalByLeft,
  ) {
    if (lefts.length != rights.length) return false;
    if (lefts.isEmpty) return true;

    final used = List<bool>.filled(rights.length, false);
    bool dfs(int idx) {
      if (idx == lefts.length) return true;
      final canonical = canonicalByLeft[lefts[idx]] ?? '';
      for (var j = 0; j < rights.length; j++) {
        if (used[j]) continue;
        if (_areMatchingMeaningsCompatible(canonical, rights[j])) {
          used[j] = true;
          if (dfs(idx + 1)) return true;
          used[j] = false;
        }
      }
      return false;
    }

    return dfs(0);
  }

  static GradeOutcome _gradeChoice({
    required String userAnswer,
    required String correctAnswer,
    required bool isPersian,
    required String courseId,
    String promptFa = '',
    String sourceText = '',
  }) {
    final normUser = _canonicalWithContractions(userAnswer);
    final normCorrect = _canonicalWithContractions(correctAnswer);
    if (normUser.isEmpty) return const GradeOutcome(isCorrect: false);
    if (normUser == normCorrect) {
      return const GradeOutcome(isCorrect: true);
    }

    // Respect explicit disambiguation when prompt/source specifies a particular word/register
    final hasConstraint = AnswerSynonymMatcher.hasExplicitWordConstraint(
      promptFa: promptFa,
      sourceText: sourceText,
    );
    if (hasConstraint) {
      return const GradeOutcome(isCorrect: false);
    }

    // Semantically equivalent answer (e.g. ببخشید vs متأسفم, ببخشید vs ببخشید (جلب توجه),
    // سلام vs درود, Sorry vs Excuse me, Hello vs Hi) -> accept as CORRECT!
    final equivalent = isPersian
        ? DistractorQualityFilter.arePersianOptionsConflicting(
            userAnswer,
            correctAnswer,
          )
        : (DistractorQualityFilter.areTargetOptionsConflicting(
              userAnswer,
              correctAnswer,
            ) ||
            AnswerSynonymMatcher.areTargetAnswersEquivalent(
              userAnswer: userAnswer,
              acceptedAnswer: correctAnswer,
              courseId: courseId,
              sourceMeaningFa: _extractPersianSource(
                promptFa: promptFa,
                sourceText: sourceText,
                courseId: courseId,
              ),
            ));
    if (equivalent) {
      return GradeOutcome(
        isCorrect: true,
        isAcceptedSynonym: true,
        positiveNoteFa: 'این معنی هم کاملاً درسته! معادل دیگر در این درس: «$correctAnswer»',
      );
    }

    return const GradeOutcome(isCorrect: false);
  }

  static GradeOutcome _gradeTyping({
    required String userAnswer,
    required List<String> acceptedAnswers,
    required String courseId,
    String promptFa = '',
    String sourceText = '',
  }) {
    final trimmedUser = userAnswer.trim();
    if (trimmedUser.isEmpty || acceptedAnswers.isEmpty) {
      return const GradeOutcome(isCorrect: false);
    }

    final normUser = normalizeAnswer(trimmedUser);
    final expandedUser = _canonicalWithContractions(trimmedUser);

    // 1. Exact normalized match
    for (final accepted in acceptedAnswers) {
      if (normalizeAnswer(accepted) == normUser) {
        return const GradeOutcome(isCorrect: true);
      }
    }

    // Check whether the prompt/source explicitly constrains WHICH word/form is intended
    // (e.g. `سلام (صمیمی)`, `سلام (رسمی)`, `ببخشید (جلب توجه)`, `شروع با حرف H`, `شکل مخفف`)
    final hasExplicitConstraint = AnswerSynonymMatcher.hasExplicitWordConstraint(
      promptFa: promptFa,
      sourceText: sourceText,
    );
    final normPromptAndSource =
        DistractorQualityFilter.normalizePersianCore('$promptFa $sourceText');
    final constrainsContractionForm =
        normPromptAndSource.contains('مخفف') || normPromptAndSource.contains('شکل کامل');

    // 2. Contraction / expanded form match (e.g. "I'm fine" <-> "I am fine")
    if (!constrainsContractionForm) {
      for (final accepted in acceptedAnswers) {
        if (_canonicalWithContractions(accepted) == expandedUser) {
          return GradeOutcome(
            isCorrect: true,
            positiveNoteFa: 'درسته! شکل معادل در این درس: «$accepted»',
          );
        }
      }
    }

    // 3. Valid semantic synonym match (e.g., typing "hi" or "hey" for "سلام" / "Hello",
    //    "bye" for "Goodbye", "mom" for "Mother", "big" for "Large", "Hi Ali" for "Hello Ali").
    //    Disabled ONLY when the prompt/source explicitly specifies a particular word/register/form.
    if (!hasExplicitConstraint) {
      final isPersianExpected =
          DistractorQualityFilter.looksLikePersianOption(acceptedAnswers.first, courseId) &&
          courseId != 'ar';
      final sourceFa = _extractPersianSource(
        promptFa: promptFa,
        sourceText: sourceText,
        courseId: courseId,
      );

      for (final accepted in acceptedAnswers) {
        final expandedAccepted = _canonicalWithContractions(accepted);
        final isSyn = isPersianExpected
            ? DistractorQualityFilter.arePersianOptionsConflicting(
                trimmedUser,
                accepted,
              )
            : (AnswerSynonymMatcher.areTargetAnswersEquivalent(
                  userAnswer: trimmedUser,
                  acceptedAnswer: accepted,
                  courseId: courseId,
                  sourceMeaningFa: sourceFa,
                ) ||
                AnswerSynonymMatcher.areTargetAnswersEquivalent(
                  userAnswer: expandedUser,
                  acceptedAnswer: expandedAccepted,
                  courseId: courseId,
                  sourceMeaningFa: sourceFa,
                ));
        if (isSyn) {
          return GradeOutcome(
            isCorrect: true,
            isAcceptedSynonym: true,
            positiveNoteFa:
                'آفرین! «$trimmedUser» هم هم‌معنی و کاملاً درسته (پاسخ اصلی درس: «$accepted»)',
          );
        }
      }
    }

    // 4. Duolingo-style minor typo tolerance for non-CJK scripts
    if (!_cjkRegex.hasMatch(normUser)) {
      for (final accepted in acceptedAnswers) {
        final normAcc = normalizeAnswer(accepted);
        if (_cjkRegex.hasMatch(normAcc)) continue;
        final maxEdits = normAcc.length >= 13
            ? 2
            : (normAcc.length >= 5 ? 1 : 0);
        if (maxEdits == 0) continue;
        final dist = _levenshtein(normUser, normAcc);
        if (dist > 0 && dist <= maxEdits) {
          return GradeOutcome(
            isCorrect: true,
            isAcceptedTypo: true,
            positiveNoteFa: 'درسته! فقط یک غلط املایی کوچک داشت — املای دقیق: «$accepted»',
          );
        }
      }
    }

    // 5. Duolingo-style "So close!" partial-correct / forgotten-word retry (no heart lost)
    for (final accepted in acceptedAnswers) {
      final normAcc = _canonicalWithContractions(accepted);
      if (expandedUser.replaceAll(' ', '') == normAcc.replaceAll(' ', '') &&
          expandedUser != normAcc) {
        return const GradeOutcome(
          isCorrect: false,
          isSoClose: true,
          positiveNoteFa: 'نزدیک بود! فاصله بین کلمات رو اصلاح کن و دوباره بزن.',
        );
      }
      final accTokens = normAcc.split(' ').where((t) => t.isNotEmpty).toList();
      if (accTokens.length >= 2) {
        final soClose = _detectSoCloseTokens(
          userAnswer: trimmedUser,
          expectedTokens: accepted.split(RegExp(r'\s+')).where((t) => t.isNotEmpty).toList(),
          courseId: courseId,
        );
        if (soClose != null) return soClose;
      }
    }

    return const GradeOutcome(isCorrect: false);
  }

  static GradeOutcome? _detectSoCloseTokens({
    required String userAnswer,
    required List<String> expectedTokens,
    required String courseId,
  }) {
    if (expectedTokens.length < 2) return null;
    final cleanExpected = expectedTokens
        .map((t) => _canonicalWithContractions(t))
        .where((t) => t.isNotEmpty)
        .toList();
    if (cleanExpected.length < 2) return null;

    final userWordsRaw = userAnswer.trim().split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
    final cleanUser = userWordsRaw.map(_canonicalWithContractions).where((t) => t.isNotEmpty).toList();
    if (cleanUser.isEmpty || cleanUser.length > cleanExpected.length + 1) {
      return null;
    }

    final matchedExpectedIndices = <int>{};
    for (var i = 0; i < cleanExpected.length; i++) {
      final expTok = cleanExpected[i];
      final hit = cleanUser.any((uTok) =>
          uTok == expTok ||
          AnswerSynonymMatcher.areTargetClusterSynonyms(uTok, expTok));
      if (hit) matchedExpectedIndices.add(i);
    }

    final ratio = matchedExpectedIndices.length / cleanExpected.length;
    if (matchedExpectedIndices.isEmpty || ratio < 0.5) {
      return null;
    }

    final missing = <String>[];
    for (var i = 0; i < expectedTokens.length; i++) {
      if (!matchedExpectedIndices.contains(i)) {
        final display = expectedTokens[i].replaceAll(RegExp(r'^[.,!?;:،؟]+|[.,!?;:،؟]+$'), '');
        if (display.isNotEmpty) missing.add(display);
      }
    }

    if (missing.isEmpty && cleanUser.length == cleanExpected.length) {
      return const GradeOutcome(
        isCorrect: false,
        isSoClose: true,
        missingTokens: [],
        positiveNoteFa: 'نزدیک بود! کلمات درسته، فقط ترتیبشون رو اصلاح کن و دوباره بزن.',
      );
    }

    if (missing.isNotEmpty) {
      final missedDisplay = missing.take(2).join(' ');
      return GradeOutcome(
        isCorrect: false,
        isSoClose: true,
        missingTokens: missing,
        positiveNoteFa: 'نزدیک بود! «$missedDisplay» رو جا انداختی — دوباره امتحان کن!',
      );
    }

    return const GradeOutcome(
      isCorrect: false,
      isSoClose: true,
      positiveNoteFa: 'نزدیک بود! یه کلمه اضافه‌تر گذاشتی — دوباره امتحان کن!',
    );
  }

  /// Extracts the Persian meaning shown to the learner from either [sourceText]
  /// (dynamic/round-engine exercises) or `«...»` inside [promptFa] (static JSON exercises).
  static String _extractPersianSource({
    required String promptFa,
    required String sourceText,
    required String courseId,
  }) {
    final trimmedSource = sourceText.trim();
    if (trimmedSource.isNotEmpty &&
        DistractorQualityFilter.looksLikePersianOption(trimmedSource, courseId) &&
        courseId != 'ar') {
      return trimmedSource;
    }
    final match = _guillemetRegex.firstMatch(promptFa);
    if (match != null) {
      final inner = (match.group(1) ?? '').trim();
      if (inner.isNotEmpty) return inner;
    }
    if (courseId == 'ar' && trimmedSource.isNotEmpty) {
      return trimmedSource;
    }
    return '';
  }

  static String _canonicalWithContractions(String raw) {
    final norm = normalizeAnswer(raw);
    if (norm.isEmpty) return '';
    final words = norm.split(' ');
    final expanded = words.map((w) => _englishContractions[w] ?? w).join(' ');
    return expanded.replaceAll(RegExp(r'\s+'), ' ').trim();
  }

  static String speechKey(String raw, String courseId) {
    var text = raw.replaceAll(RegExp(r'[–—…，、：؛«»“”]'), ' ').replaceAll('’', "'").trim();
    if (courseId == 'en') {
      // Only expand real contractions, never the ordinary words well, were or ill.
      text = text.replaceAllMapped(RegExp(r"[a-zA-Z]+'[a-zA-Z]+"), (m) {
        final word = m[0]!.toLowerCase();
        return _englishContractions[word.replaceAll("'", '')] ?? word;
      });
    }
    if (courseId == 'tr') text = text.replaceAll('I', 'ı').replaceAll('İ', 'i');
    if (const {'tr', 'de', 'fr', 'es'}.contains(courseId)) {
      return text.toLowerCase().replaceAll('ß', 'ss')
          .replaceAll(RegExp(r'''[.,!?;:'"¿¡()«»]'''), '')
          .replaceAll(RegExp(r'[\s-]+'), ' ').trim();
    }
    return normalizeAnswer(text);
  }

  /// Ordered word alignment for live revisions, insertions and repeated tokens.
  static Set<int> spokenPieces(List<String> pieces, String transcript, {String courseId = 'en'}) {
    final heard = speechKey(transcript, courseId);
    if (heard.isEmpty) return {};
    final han = RegExp(r'[一-鿿]').hasMatch(heard);
    List<String> units(String s) => han ? s.runes.map(String.fromCharCode).toList() : s.split(' ');
    final input = units(heard).take(256).toList();
    final expected = <String>[];
    final owners = <int>[];
    for (var i = 0; i < pieces.length; ++i) {
      final token = speechKey(pieces[i], courseId);
      if (token.isEmpty) continue;
      final parts = units(token);
      if (expected.length + parts.length > 256) break;
      expected.addAll(parts);
      owners.addAll(List.filled(parts.length, i));
    }
    final dp = List.generate(expected.length + 1, (_) => List.filled(input.length + 1, 0));
    for (int i = expected.length - 1; i >= 0; i--) {
      for (int j = input.length - 1; j >= 0; j--) {
        dp[i][j] = expected[i] == input[j] ? 1 + dp[i+1][j+1]
            : dp[i+1][j] >= dp[i][j+1] ? dp[i+1][j] : dp[i][j+1];
      }
    }
    final result = owners.toSet();
    var i = 0, j = 0;
    while (i < expected.length) {
      if (j < input.length && expected[i] == input[j]) {
        i++;
        j++;
      } else if (j < input.length && dp[i][j+1] > dp[i+1][j]) {
        j++;
      } else {
        result.remove(owners[i++]);
      }
    }
    return result;
  }

  static int _levenshtein(String a, String b) {
    if (a == b) return 0;
    if (a.isEmpty) return b.length;
    if (b.isEmpty) return a.length;

    final ra = a.runes.toList(growable: false);
    final rb = b.runes.toList(growable: false);
    final m = ra.length;
    final n = rb.length;

    var prev = List<int>.generate(n + 1, (j) => j);
    var curr = List<int>.filled(n + 1, 0);

    for (var i = 1; i <= m; i++) {
      curr[0] = i;
      for (var j = 1; j <= n; j++) {
        final cost = ra[i - 1] == rb[j - 1] ? 0 : 1;
        final del = prev[j] + 1;
        final ins = curr[j - 1] + 1;
        final sub = prev[j - 1] + cost;
        var best = del < ins ? del : ins;
        if (sub < best) best = sub;
        curr[j] = best;
      }
      final tmp = prev;
      prev = curr;
      curr = tmp;
    }
    return prev[n];
  }
}
