import '../../utils/answer_normalizer.dart';
import '../models/models.dart';
import 'distractor_quality_filter.dart';

/// Pedagogical grading verdict returned by [AnswerGrader].
class GradeOutcome {
  final bool isCorrect;
  final String? positiveNoteFa;
  final bool isAcceptedSynonym;
  final bool isAcceptedTypo;

  const GradeOutcome({
    required this.isCorrect,
    this.positiveNoteFa,
    this.isAcceptedSynonym = false,
    this.isAcceptedTypo = false,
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
///
/// Key pedagogical guarantees:
/// 1. Any semantically equivalent answer (e.g. `ببخشید` ↔ `متأسفم`, `سلام` ↔ `درود`,
///    `Sorry` ↔ `Excuse me`, `Thanks` ↔ `Thank you`) is accepted as **CORRECT** instead
///    of punishing or confusing the learner — with an encouraging note showing the lesson's
///    primary phrasing.
/// 2. Contractions and expanded forms (`I'm` ↔ `I am`, `don't` ↔ `do not`, etc.) are
///    treated as equal.
/// 3. Minor single-character typos on non-CJK words (>= 5 chars) are accepted with a
///    gentle spelling reminder instead of costing a heart.
/// 4. Matching Pairs accepts valid synonymous pairings without deadlocking remaining cards.
class AnswerGrader {
  AnswerGrader._();

  static final RegExp _cjkRegex = RegExp(r'[\u4E00-\u9FFF]');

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

    if (exercise is MultipleChoiceExercise) {
      final isPersian = !exercise.isReverseFaToEn;
      return _gradeChoice(
        userAnswer: userAnswer,
        correctAnswer: exercise.correctAnswer,
        isPersian: isPersian,
        courseId: courseId,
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
      );
    }

    if (exercise is FillBlankExercise) {
      final normUser = _canonicalWithContractions(userAnswer);
      final normCorrect = _canonicalWithContractions(exercise.correctAnswer);
      if (normUser == normCorrect) {
        return const GradeOutcome(isCorrect: true);
      }
      return const GradeOutcome(isCorrect: false);
    }

    if (exercise is WordBankExercise) {
      final normUser = _canonicalWithContractions(userAnswer);
      final normCorrect = _canonicalWithContractions(exercise.correctAnswer);
      if (normUser == normCorrect) {
        return const GradeOutcome(isCorrect: true);
      }
      return const GradeOutcome(isCorrect: false);
    }

    if (exercise is TypeTranslationExercise) {
      return _gradeTyping(
        userAnswer: userAnswer,
        acceptedAnswers: exercise.acceptedAnswers,
        courseId: courseId,
      );
    }

    if (exercise is SpeakingExercise) {
      final normUser = _canonicalWithContractions(userAnswer);
      final normTarget = _canonicalWithContractions(exercise.targetText);
      if (normUser.isEmpty) return const GradeOutcome(isCorrect: false);
      if (normUser == normTarget ||
          (normUser.length >= 3 && normTarget.contains(normUser)) ||
          _wordOverlapRatio(normUser, normTarget) >= 0.6 ||
          DistractorQualityFilter.areTargetOptionsConflicting(
            userAnswer,
            exercise.targetText,
          )) {
        return const GradeOutcome(isCorrect: true);
      }
      return const GradeOutcome(isCorrect: false);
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
  }) {
    final normUser = _canonicalWithContractions(userAnswer);
    final normCorrect = _canonicalWithContractions(correctAnswer);
    if (normUser.isEmpty) return const GradeOutcome(isCorrect: false);
    if (normUser == normCorrect) {
      return const GradeOutcome(isCorrect: true);
    }

    // Semantically equivalent answer (e.g. ببخشید vs متأسفم, ببخشید vs ببخشید (جلب توجه),
    // سلام vs درود, Sorry vs Excuse me) -> accept as CORRECT with clear positive feedback!
    final equivalent = DistractorQualityFilter.areOptionsConflicting(
      userAnswer,
      correctAnswer,
      isPersianOptions: isPersian,
    );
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

    // 2. Contraction / expanded form match (e.g. "I'm fine" <-> "I am fine")
    for (final accepted in acceptedAnswers) {
      if (_canonicalWithContractions(accepted) == expandedUser) {
        return GradeOutcome(
          isCorrect: true,
          positiveNoteFa: 'درسته! شکل معادل در این درس: «$accepted»',
        );
      }
    }

    // 3. Valid semantic synonym match (e.g., typing "Excuse me" for "Sorry" or "Hi" for "Hello")
    final isPersianExpected =
        DistractorQualityFilter.looksLikePersianOption(acceptedAnswers.first, courseId) &&
        courseId != 'ar';
    for (final accepted in acceptedAnswers) {
      final isSyn = DistractorQualityFilter.areOptionsConflicting(
        trimmedUser,
        accepted,
        isPersianOptions: isPersianExpected,
      );
      if (isSyn) {
        return GradeOutcome(
          isCorrect: true,
          isAcceptedSynonym: true,
          positiveNoteFa: 'آفرین! این معادل هم درسته (پاسخ اصلی درس: «$accepted»)',
        );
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

    return const GradeOutcome(isCorrect: false);
  }

  static String _canonicalWithContractions(String raw) {
    final norm = normalizeAnswer(raw);
    if (norm.isEmpty) return '';
    final words = norm.split(' ');
    final expanded = words.map((w) => _englishContractions[w] ?? w).join(' ');
    return expanded.replaceAll(RegExp(r'\s+'), ' ').trim();
  }

  static double _wordOverlapRatio(String a, String b) {
    final wa = a.split(' ').where((w) => w.isNotEmpty).toSet();
    final wb = b.split(' ').where((w) => w.isNotEmpty).toSet();
    if (wb.isEmpty) return 0;
    final hits = wa.intersection(wb).length;
    return hits / wb.length;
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
