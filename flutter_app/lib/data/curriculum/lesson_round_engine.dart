import '../models/models.dart';
import 'curriculum_repository.dart';
import 'distractor_quality_filter.dart';
import 'visual_concept_catalog.dart';

extension _IterableFirstOrNull<T> on Iterable<T> {
  T? get firstOrNull => isEmpty ? null : first;
}

class _TeachPair {
  final String target;
  final String fa;
  final String grammarTipFa;

  const _TeachPair({
    required this.target,
    required this.fa,
    this.grammarTipFa = '',
  });
}

/// Duolingo-grade 4-Round Progressive Mastery Engine across all 9 CEFR courses.
///
/// - Round 1 (completions == 0): Vocab intro cards + immediate Persian MC + Matching pairs.
/// - Round 2 (completions == 1): ZERO vocab intro cards. Tile-based spelling (letters/chunks,
///   NO keyboard) + Reverse Persian→Target MC + Listening + Word Bank/Fill-in-the-Blank.
/// - Round 3 (completions == 2): Sentence building + Guided keyboard typing (with hints) +
///   Reverse MC + Listening.
/// - Round 4 (completions >= 3): Golden / Legendary Challenge 🏆 — NO hints on keyboard typing +
///   Hard listening + Reverse MC + Speaking → turns lesson Golden (4/4).
class LessonRoundEngine {
  LessonRoundEngine._();

  static final RegExp _arabicPersianBlock =
      RegExp(r'[\u0600-\u06FF\u0750-\u077F\uFB50-\uFDFF\uFE70-\uFEFF]');
  static final RegExp _persianOnlyChars = RegExp(r'[پچژگیک]');
  static final RegExp _latinChars = RegExp(r'[A-Za-zÀ-ÖØ-öø-ÿĀ-ſĞğİıŞş]');
  static final RegExp _cyrillicChars = RegExp(r'[\u0400-\u04FF]');
  static final RegExp _armenianChars = RegExp(r'[\u0530-\u058F]');
  static final RegExp _cjkChars = RegExp(r'[\u4E00-\u9FFF]');
  static final RegExp _quotedFaRegex = RegExp(r'«([^»]+)»');
  static final RegExp _stripOuterPunct =
      RegExp(r"""^[.,!?;:'"’¿¡،؟。！？、։՜՞՝֊\-\(\)«»\s]+|[.,!?;:'"’¿¡،؟。！？、։՜՞՝֊\-\(\)«»\s]+$""");

  static String roundLabelFa(int completionCount) {
    final r = (completionCount + 1).clamp(1, 4);
    switch (r) {
      case 1:
        return 'مرحله ۱ از ۴ • آموزش کلمات و تست فوری';
      case 2:
        return 'مرحله ۲ از ۴ • چیدن حروف و شنیداری';
      case 3:
        return 'مرحله ۳ از ۴ • ساخت جمله و نوشتار با راهنما';
      default:
        return 'مرحله ۴ از ۴ · چالش طلایی';
    }
  }

  static String roundShortFa(int completionCount) {
    final r = (completionCount + 1).clamp(1, 4);
    switch (r) {
      case 1:
        return 'آموزش و تست';
      case 2:
        return 'چیدن حروف';
      case 3:
        return 'ساخت جمله';
      default:
        return 'چالش طلایی';
    }
  }

  /// Strictly verifies whether [text] belongs to the target language of [courseId]
  /// (and NOT Persian). Prevents mixed-language multiple choice bugs across all 9 languages.
  static bool isTargetLanguageText(String text, String courseId) {
    final t = text.trim();
    if (t.isEmpty || t.contains('___')) return false;
    switch (courseId) {
      case 'ar':
        // Arabic target phrases use Arabic script and never Persian-exclusive letters (پ چ ژ گ ی ک).
        return _arabicPersianBlock.hasMatch(t) &&
            !_persianOnlyChars.hasMatch(t) &&
            !_latinChars.hasMatch(t);
      case 'ru':
        return _cyrillicChars.hasMatch(t) && !_arabicPersianBlock.hasMatch(t);
      case 'hy':
        return _armenianChars.hasMatch(t) && !_arabicPersianBlock.hasMatch(t);
      case 'zh':
        return _cjkChars.hasMatch(t) && !_arabicPersianBlock.hasMatch(t);
      case 'en':
      case 'es':
      case 'de':
      case 'fr':
      case 'tr':
      default:
        return _latinChars.hasMatch(t) && !_arabicPersianBlock.hasMatch(t);
    }
  }

  /// Strictly verifies whether [text] is a Persian meaning/translation (and NOT foreign).
  static bool isPersianText(String text, String courseId) {
    final t = text.trim();
    if (t.isEmpty || t.contains('___')) return false;
    if (!_arabicPersianBlock.hasMatch(t)) return false;
    if (courseId == 'ar') {
      // For Arabic courses, Arabic-specific characters without Persian indicators are Arabic.
      if (_persianOnlyChars.hasMatch(t)) return true;
      final hasArabicMarkers = RegExp(r'[يكةأإآؤئ\u064B-\u065F]').hasMatch(t);
      return !hasArabicMarkers;
    }
    return !isTargetLanguageText(t, courseId);
  }

  static List<Exercise> buildExercisesForRound({
    required LessonItem lesson,
    required int completionCount,
    required String courseId,
  }) {
    final round = (completionCount + 1).clamp(1, 4);
    final raw = lesson.exercises;
    if (raw.isEmpty) return raw;

    final pairs = _extractTeachPairs(raw, courseId);
    if (pairs.isEmpty) return raw;

    switch (round) {
      case 1:
        return _buildRound1TeachAndCheck(lesson, raw, pairs, courseId);
      case 2:
        return _buildRound2TileSpellingAndListening(lesson, raw, pairs, courseId);
      case 3:
        return _buildRound3SentenceAndGuidedTyping(lesson, raw, pairs, courseId);
      default:
        return _buildRound4GoldenMastery(lesson, raw, pairs, courseId);
    }
  }

  static List<(String, String)> extractVerifiedPairs(
    LessonItem lesson, {
    String courseId = 'en',
  }) {
    return _extractTeachPairs(lesson.exercises, courseId)
        .map((p) => (p.target, p.fa))
        .toList(growable: false);
  }

  // ---------------------------------------------------------------------------
  // ROUND 1: Vocab Intro + Immediate Forward MC + Matching Pairs (Approved flow)
  // ---------------------------------------------------------------------------
  static List<Exercise> _buildRound1TeachAndCheck(
    LessonItem lesson,
    List<Exercise> raw,
    List<_TeachPair> pairs,
    String courseId,
  ) {
    final result = <Exercise>[];
    final teachCount = pairs.length < 4 ? pairs.length : 4;
    final teachItems = pairs.take(teachCount).toList();
    final faPool = _buildFaDistractorPool(lesson, courseId, pairs, raw);

    for (var idx = 0; idx < teachItems.length; idx++) {
      final p = teachItems[idx];
      final visual = VisualConceptCatalog.match(
        targetText: p.target,
        meaningFa: p.fa,
      );
      result.add(
        VocabIntroExercise(
          id: '${lesson.id}_r1_intro_$idx',
          promptFa: 'کلمه و عبارت جدید',
          targetText: p.target,
          meaningFa: p.fa,
          grammarTipFa: p.grammarTipFa.isNotEmpty
              ? p.grammarTipFa
              : 'با دقت به تلفظ گوش بده و معنی فارسی آن را به خاطر بسپار.',
          indexLabelFa: 'کارت ${idx + 1} از $teachCount',
          visualConceptKey: visual?.name,
        ),
      );
      result.add(
        MultipleChoiceExercise(
          id: '${lesson.id}_r1_check_$idx',
          promptFa: 'تست فوری: معنی این عبارت چیست؟',
          targetText: p.target,
          options: _makeOptions(
            p.fa,
            faPool,
            seed: idx + 11,
            isPersianOptions: true,
            courseId: courseId,
          ),
          correctAnswer: p.fa,
          grammarTipFa: p.grammarTipFa,
          speakTarget: true,
          isReverseFaToEn: false,
        ),
      );
    }

    final imgSelect = _buildImageSelectFromPairs(
      id: '${lesson.id}_r1_img',
      pairs: pairs,
      courseId: courseId,
    );
    if (imgSelect != null) {
      result.add(imgSelect);
    }

    final matchPairs = pairs.take(4).map((p) => (p.target, p.fa)).toList();
    if (matchPairs.length >= 2) {
      result.add(
        MatchingPairsExercise(
          id: '${lesson.id}_r1_match',
          promptFa: 'مرور مرحله ۱: هر عبارت رو به معنیش وصل کن',
          pairs: matchPairs,
          grammarTipFa: 'مرور سریع همه عبارات تازه یادگرفته‌شده برای تثبیت در حافظه.',
        ),
      );
    }
    final fill = raw.whereType<FillBlankExercise>().firstOrNull;
    final bank = raw.whereType<WordBankExercise>().firstOrNull;
    if (fill != null) {
      result.add(_attachVisualToFillBlank(fill));
    } else if (bank != null) {
      result.add(_sanitizeWordBank(bank, pairs, courseId));
    }
    result.add(contextChat(
      id: '${lesson.id}_r1_chat',
      courseId: courseId,
      lines: matchPairs,
      seed: lesson.id.hashCode,
    ));
    return result;
  }

  // ---------------------------------------------------------------------------
  // ROUND 2: ZERO VocabIntro! Tile Spelling (No Keyboard) + Reverse MC + Listening
  // ---------------------------------------------------------------------------
  static List<Exercise> _buildRound2TileSpellingAndListening(
    LessonItem lesson,
    List<Exercise> raw,
    List<_TeachPair> pairs,
    String courseId,
  ) {
    final result = <Exercise>[];
    final targetToFaMap = <String, String>{};
    final targetPool = _buildTargetDistractorPool(
      lesson,
      courseId,
      pairs,
      raw,
      targetToFaMap: targetToFaMap,
    );

    // Prioritize crisp single-word items for letter/syllable tile spelling, falling back cleanly.
    final spellingOrdered = [...pairs]..sort((a, b) {
        final aSingle = !a.target.trim().contains(' ');
        final bSingle = !b.target.trim().contains(' ');
        if (aSingle != bSingle) return aSingle ? -1 : 1;
        return a.target.length.compareTo(b.target.length);
      });

    final spell0 = spellingOrdered[0];
    final spell1 = spellingOrdered[1 % spellingOrdered.length];
    final p0 = pairs[0];
    final p1 = pairs[1 % pairs.length];
    final p2 = pairs[2 % pairs.length];
    final p3 = pairs[3 % pairs.length];

    // 1. Tile Spelling #1 (replaces VocabIntro — NO keyboard typing!)
    result.add(
      _buildTileSpellingExercise(
        id: '${lesson.id}_r2_spell_0',
        pair: spell0,
        allPairs: pairs,
        courseId: courseId,
        seed: 21,
      ),
    );

    // 2. Reverse MC #1 (Persian → 4 strictly foreign options)
    result.add(
      MultipleChoiceExercise(
        id: '${lesson.id}_r2_rev_1',
        promptFa: 'کدام گزینه معادل دقیق این عبارت فارسی است؟',
        targetText: p1.fa,
        options: _makeOptions(
          p1.target,
          targetPool,
          seed: 22,
          isPersianOptions: false,
          courseId: courseId,
          targetToFaMap: targetToFaMap,
        ),
        correctAnswer: p1.target,
        grammarTipFa: p1.grammarTipFa,
        speakTarget: false,
        isReverseFaToEn: true,
      ),
    );

    // 3. Listening #1 (Audio → 4 strictly foreign options)
    result.add(
      ListeningExercise(
        id: '${lesson.id}_r2_listen_2',
        promptFa: 'گوش بده و عبارت دقیق را انتخاب کن',
        targetText: p2.target,
        options: _makeOptions(
          p2.target,
          targetPool,
          seed: 23,
          isPersianOptions: false,
          courseId: courseId,
          targetToFaMap: targetToFaMap,
        ),
        correctAnswer: p2.target,
        grammarTipFa: p2.grammarTipFa,
      ),
    );

    // 4. Tile Spelling #2 (second word/phrase using provided tiles, NO keyboard!)
    result.add(
      _buildTileSpellingExercise(
        id: '${lesson.id}_r2_spell_3',
        pair: spell1,
        allPairs: pairs,
        courseId: courseId,
        seed: 24,
      ),
    );

    // 5. Reverse MC #2 (Persian → 4 strictly foreign options)
    result.add(
      MultipleChoiceExercise(
        id: '${lesson.id}_r2_rev_4',
        promptFa: 'معادل دقیق این عبارت را انتخاب کن',
        targetText: p3.fa,
        options: _makeOptions(
          p3.target,
          targetPool,
          seed: 25,
          isPersianOptions: false,
          courseId: courseId,
          targetToFaMap: targetToFaMap,
        ),
        correctAnswer: p3.target,
        grammarTipFa: p3.grammarTipFa,
        speakTarget: false,
        isReverseFaToEn: true,
      ),
    );

    // 6. Context check: Fill-in-the-blank OR Word Bank phrase (sanitized so no spoiler)
    final fill = raw.whereType<FillBlankExercise>().firstOrNull;
    if (fill != null) {
      result.add(_attachVisualToFillBlank(fill));
    } else {
      final rawWb = raw.whereType<WordBankExercise>().firstOrNull;
      if (rawWb != null) {
        result.add(_sanitizeWordBank(rawWb, pairs, courseId));
      } else {
        result.add(
          _buildTileSpellingExercise(
            id: '${lesson.id}_r2_spell_5',
            pair: p0,
            allPairs: pairs,
            courseId: courseId,
            seed: 26,
          ),
        );
      }
    }

    // 7. Contextual 2-bubble Dialogue Check (Duolingo "Complete the chat")
    final chatEx = _buildChatCompleteFromPairs(
      id: '${lesson.id}_r2_chat',
      pairs: pairs,
      courseId: courseId,
      seed: lesson.id.hashCode + 29,
    );
    if (chatEx != null) {
      result.add(chatEx);
    }

    return result;
  }

  // ---------------------------------------------------------------------------
  // ROUND 3: Sentence Building + Guided Keyboard Typing (With Hints) + Reverse MC
  // ---------------------------------------------------------------------------
  static List<Exercise> _buildRound3SentenceAndGuidedTyping(
    LessonItem lesson,
    List<Exercise> raw,
    List<_TeachPair> pairs,
    String courseId,
  ) {
    final result = <Exercise>[];
    final targetToFaMap = <String, String>{};
    final targetPool = _buildTargetDistractorPool(
      lesson,
      courseId,
      pairs,
      raw,
      targetToFaMap: targetToFaMap,
    );
    final p0 = pairs[0];
    final p1 = pairs[1 % pairs.length];
    final p2 = pairs[2 % pairs.length];
    final p3 = pairs[3 % pairs.length];

    // 1. Fill-in-the-Blank or Word Bank sentence
    final fill = raw.whereType<FillBlankExercise>().firstOrNull;
    if (fill != null) {
      result.add(_attachVisualToFillBlank(fill));
    } else {
      final rawWb = raw.whereType<WordBankExercise>().firstOrNull;
      result.add(
        rawWb != null
            ? _sanitizeWordBank(rawWb, pairs, courseId)
            : _buildWordBankFromPair('${lesson.id}_r3_wb_0', p2, pairs, targetPool),
      );
    }

    // 2. Guided Keyboard Typing #1 (WITH spelling hint)
    result.add(
      TypeTranslationExercise(
        id: '${lesson.id}_r3_type_1',
        promptFa: 'نوشتن با راهنما: ترجمه این عبارت رو بنویس',
        targetText: p0.fa,
        acceptedAnswers: [p0.target],
        hintFa: _buildSpellingHint(p0.target, courseId),
        grammarTipFa: p0.grammarTipFa,
      ),
    );

    // 3. Reverse MC (4 strictly foreign options)
    result.add(
      MultipleChoiceExercise(
        id: '${lesson.id}_r3_rev_2',
        promptFa: 'کدام گزینه ترجمه درست این عبارت است؟',
        targetText: p3.fa,
        options: _makeOptions(
          p3.target,
          targetPool,
          seed: 32,
          isPersianOptions: false,
          courseId: courseId,
          targetToFaMap: targetToFaMap,
        ),
        correctAnswer: p3.target,
        grammarTipFa: p3.grammarTipFa,
        speakTarget: false,
        isReverseFaToEn: true,
      ),
    );

    // 4. Listening Word Bank OR standard Word Bank sentence production
    final listenWb = _buildListeningWordBankFromPair(
      '${lesson.id}_r3_lwb_3',
      p1,
      pairs,
      targetPool,
      courseId,
    );
    if (listenWb != null) {
      result.add(listenWb);
    } else {
      final rawWb = raw.whereType<WordBankExercise>().firstOrNull;
      if (rawWb != null && !result.any((e) => e.id == rawWb.id)) {
        result.add(_sanitizeWordBank(rawWb, pairs, courseId));
      } else {
        result.add(_buildWordBankFromPair('${lesson.id}_r3_wb_3', p1, pairs, targetPool));
      }
    }

    // 5. Guided Keyboard Typing #2 (WITH spelling hint)
    result.add(
      TypeTranslationExercise(
        id: '${lesson.id}_r3_type_4',
        promptFa: 'ترجمه این عبارت رو درست بنویس',
        targetText: p1.fa,
        acceptedAnswers: [p1.target],
        hintFa: _buildSpellingHint(p1.target, courseId),
        grammarTipFa: p1.grammarTipFa,
      ),
    );

    // 6. Listening verification (4 strictly foreign options)
    result.add(
      ListeningExercise(
        id: '${lesson.id}_r3_listen_5',
        promptFa: 'گوش بده و عبارت دقیق را انتخاب کن',
        targetText: p2.target,
        options: _makeOptions(
          p2.target,
          targetPool,
          seed: 35,
          isPersianOptions: false,
          courseId: courseId,
          targetToFaMap: targetToFaMap,
        ),
        correctAnswer: p2.target,
        grammarTipFa: p2.grammarTipFa,
      ),
    );

    return result;
  }

  // ---------------------------------------------------------------------------
  // ROUND 4: Golden / Legendary Mastery 🏆 — NO Hints, Hard Recall, Speaking
  // ---------------------------------------------------------------------------
  static List<Exercise> _buildRound4GoldenMastery(
    LessonItem lesson,
    List<Exercise> raw,
    List<_TeachPair> pairs,
    String courseId,
  ) {
    final result = <Exercise>[];
    final targetToFaMap = <String, String>{};
    final targetPool = _buildTargetDistractorPool(
      lesson,
      courseId,
      pairs,
      raw,
      targetToFaMap: targetToFaMap,
    );

    final p0 = pairs[0];
    final p1 = pairs[1 % pairs.length];
    final p2 = pairs[2 % pairs.length];
    final p3 = pairs[3 % pairs.length];

    // 1. Hard Listening (4 strictly foreign options)
    result.add(
      ListeningExercise(
        id: '${lesson.id}_r4_listen_0',
        promptFa: 'خوب گوش بده و گزینه درست رو انتخاب کن',
        targetText: p1.target,
        options: _makeOptions(
          p1.target,
          targetPool,
          seed: 41,
          isPersianOptions: false,
          courseId: courseId,
          targetToFaMap: targetToFaMap,
        ),
        correctAnswer: p1.target,
        grammarTipFa: p1.grammarTipFa,
      ),
    );

    // 2. Hard Keyboard Typing #1 — NO HINT (Duolingo Legendary style!)
    result.add(
      TypeTranslationExercise(
        id: '${lesson.id}_r4_type_1',
        promptFa: 'این بار بدون راهنما ترجمه‌اش رو بنویس',
        targetText: p2.fa,
        acceptedAnswers: [p2.target],
        hintFa: '',
        grammarTipFa: p2.grammarTipFa,
      ),
    );

    // 3. Reverse MC (4 strictly foreign options)
    result.add(
      MultipleChoiceExercise(
        id: '${lesson.id}_r4_rev_2',
        promptFa: 'معادل درستش کدومه؟',
        targetText: p3.fa,
        options: _makeOptions(
          p3.target,
          targetPool,
          seed: 43,
          isPersianOptions: false,
          courseId: courseId,
          targetToFaMap: targetToFaMap,
        ),
        correctAnswer: p3.target,
        grammarTipFa: p3.grammarTipFa,
        speakTarget: false,
        isReverseFaToEn: true,
      ),
    );

    // 4. Context Production: Fill-in-the-blank OR Tile Spelling
    final fill = raw.whereType<FillBlankExercise>().firstOrNull;
    if (fill != null) {
      result.add(_attachVisualToFillBlank(fill));
    } else {
      result.add(
        _buildTileSpellingExercise(
          id: '${lesson.id}_r4_spell_3',
          pair: p0,
          allPairs: pairs,
          courseId: courseId,
          seed: 44,
        ),
      );
    }

    // 5. Hard Keyboard Typing #2 — NO HINT
    result.add(
      TypeTranslationExercise(
        id: '${lesson.id}_r4_type_4',
        promptFa: 'خودت بدون راهنما بنویسش',
        targetText: p0.fa,
        acceptedAnswers: [p0.target],
        hintFa: '',
        grammarTipFa: p0.grammarTipFa,
      ),
    );

    // 6. Final Golden Speaking Challenge
    final speaking = raw.whereType<SpeakingExercise>().firstOrNull ??
        SpeakingExercise(
          id: '${lesson.id}_r4_speak_5',
          promptFa: 'حالا با صدای بلند بگو',
          targetText: p1.target,
          meaningFa: p1.fa,
          grammarTipFa: p1.grammarTipFa,
        );
    result.add(speaking);

    return result;
  }

  // ---------------------------------------------------------------------------
  // Pair Extraction & Strictly Validated Distractor Pools
  // ---------------------------------------------------------------------------
  static List<_TeachPair> _extractTeachPairs(List<Exercise> raw, String courseId) {
    final seen = <String>{};
    final out = <_TeachPair>[];

    void addPair(String target, String fa, {String tip = ''}) {
      final t = target.trim();
      final f = fa.trim();
      if (t.isEmpty || f.isEmpty || t.contains('___') || f.contains('___')) return;
      if (!isTargetLanguageText(t, courseId)) return;
      if (!isPersianText(f, courseId)) return;
      if (seen.add(t.toLowerCase())) {
        out.add(_TeachPair(target: t, fa: f, grammarTipFa: tip));
      }
    }

    for (final ex in raw) {
      switch (ex) {
        case VocabIntroExercise():
          addPair(ex.targetText, ex.meaningFa, tip: ex.grammarTipFa);
        case MultipleChoiceExercise():
          if (ex.isReverseFaToEn) {
            addPair(ex.correctAnswer, ex.targetText, tip: ex.grammarTipFa);
          } else {
            addPair(ex.targetText, ex.correctAnswer, tip: ex.grammarTipFa);
          }
        case MatchingPairsExercise():
          for (final p in ex.pairs) {
            addPair(p.$1, p.$2, tip: ex.grammarTipFa);
          }
        case SpeakingExercise():
          addPair(ex.targetText, ex.meaningFa, tip: ex.grammarTipFa);
        case ListeningExercise():
          // In courses.json, ListeningExercise has targetText=foreign and correctAnswer=Persian meaning!
          if (isTargetLanguageText(ex.targetText, courseId) &&
              isPersianText(ex.correctAnswer, courseId)) {
            addPair(ex.targetText, ex.correctAnswer, tip: ex.grammarTipFa);
          }
        case TypeTranslationExercise():
          if (ex.acceptedAnswers.isNotEmpty) {
            final fa = isPersianText(ex.targetText, courseId)
                ? ex.targetText
                : _extractQuotedPersian(ex.promptFa, courseId);
            if (fa != null) {
              addPair(ex.acceptedAnswers.first, fa, tip: ex.grammarTipFa);
            }
          }
        case WordBankExercise():
          final fa = isPersianText(ex.targetText, courseId)
              ? ex.targetText
              : _extractQuotedPersian(ex.promptFa, courseId);
          if (fa != null) {
            addPair(ex.correctAnswer, fa, tip: ex.grammarTipFa);
          }
        case FillBlankExercise():
          if (ex.translationFa.trim().isNotEmpty) {
            addPair(ex.targetText, ex.translationFa, tip: ex.grammarTipFa);
          }
        case ImageSelectExercise():
        case ChatCompleteExercise():
          break;
      }
    }
    return out;
  }

  static String? _extractQuotedPersian(String promptFa, String courseId) {
    final m = _quotedFaRegex.firstMatch(promptFa);
    if (m != null) {
      final candidate = m.group(1)?.trim() ?? '';
      if (isPersianText(candidate, courseId)) return candidate;
    }
    return null;
  }

  static List<String> _buildFaDistractorPool(
    LessonItem lesson,
    String courseId,
    List<_TeachPair> pairs,
    List<Exercise> raw,
  ) {
    final pool = <String>{};
    void addFa(String s) {
      final c = s.trim();
      if (DistractorQualityFilter.isCleanOptionText(c) && isPersianText(c, courseId)) {
        pool.add(c);
      }
    }

    for (final p in pairs) {
      addFa(p.fa);
    }
    for (final ex in raw) {
      if (ex is MultipleChoiceExercise && !ex.isReverseFaToEn) {
        for (final opt in ex.options) {
          addFa(opt);
        }
      } else if (ex is ListeningExercise) {
        for (final opt in ex.options) {
          addFa(opt);
        }
      }
    }

    // Supplement generously (>= 12 candidates) from sibling lessons so removing synonyms
    // still yields diverse, same-level distractors before touching neutral fallbacks.
    if (pool.length < 12 && CurriculumRepository.isLoaded) {
      _supplementPoolsFromCourse(lesson, courseId, faPool: pool);
    }

    if (pool.length < 8) {
      pool.addAll(DistractorQualityFilter.neutralPersianFallbacks);
    }
    return pool.toList(growable: false);
  }

  static List<String> _buildTargetDistractorPool(
    LessonItem lesson,
    String courseId,
    List<_TeachPair> pairs,
    List<Exercise> raw, {
    Map<String, String>? targetToFaMap,
  }) {
    final pool = <String>{};
    void addTarget(String s, {String? fa}) {
      final c = s.trim();
      if (DistractorQualityFilter.isCleanOptionText(c) && isTargetLanguageText(c, courseId)) {
        pool.add(c);
        if (targetToFaMap != null && fa != null && DistractorQualityFilter.isCleanOptionText(fa)) {
          targetToFaMap.putIfAbsent(DistractorQualityFilter.normalizeTargetCore(c), () => fa.trim());
          targetToFaMap.putIfAbsent(c.toLowerCase(), () => fa.trim());
        }
      }
    }

    for (final p in pairs) {
      addTarget(p.target, fa: p.fa);
    }
    for (final ex in raw) {
      if (ex is MultipleChoiceExercise && ex.isReverseFaToEn) {
        addTarget(ex.correctAnswer, fa: ex.targetText);
        for (final opt in ex.options) {
          addTarget(opt);
        }
      } else if (ex is MultipleChoiceExercise && !ex.isReverseFaToEn) {
        addTarget(ex.targetText, fa: ex.correctAnswer);
      } else if (ex is ListeningExercise) {
        addTarget(
          ex.targetText,
          fa: isPersianText(ex.correctAnswer, courseId) ? ex.correctAnswer : null,
        );
        for (final opt in ex.options) {
          addTarget(opt);
        }
      } else if (ex is MatchingPairsExercise) {
        for (final p in ex.pairs) {
          addTarget(p.$1, fa: p.$2);
        }
      }
    }

    // Supplement generously (>= 12 candidates) from sibling lessons in the same unit/course
    if (pool.length < 12 && CurriculumRepository.isLoaded) {
      _supplementPoolsFromCourse(
        lesson,
        courseId,
        targetPool: pool,
        targetToFaMap: targetToFaMap,
      );
    }

    // Final guaranteed neutral per-language fallback (never clashes with greetings/apologies)
    if (pool.length < 8) {
      for (final fb in DistractorQualityFilter.neutralTargetFallbacks(courseId)) {
        addTarget(fb);
      }
    }

    return pool.toList(growable: false);
  }

  static void _supplementPoolsFromCourse(
    LessonItem lesson,
    String courseId, {
    Set<String>? targetPool,
    Set<String>? faPool,
    Map<String, String>? targetToFaMap,
  }) {
    final course = CurriculumRepository.getCourse(courseId);
    final unit = CurriculumRepository.findUnit(courseId, lesson.unitId);

    void harvestLesson(LessonItem other) {
      if (other.id == lesson.id) return;
      for (final p in _extractTeachPairs(other.exercises, courseId)) {
        final cleanT = DistractorQualityFilter.isCleanOptionText(p.target) &&
            isTargetLanguageText(p.target, courseId);
        final cleanF = DistractorQualityFilter.isCleanOptionText(p.fa) &&
            isPersianText(p.fa, courseId);
        if (targetPool != null && cleanT) {
          targetPool.add(p.target);
        }
        if (faPool != null && cleanF) {
          faPool.add(p.fa);
        }
        if (targetToFaMap != null && cleanT && cleanF) {
          targetToFaMap.putIfAbsent(
            DistractorQualityFilter.normalizeTargetCore(p.target),
            () => p.fa,
          );
          targetToFaMap.putIfAbsent(p.target.toLowerCase(), () => p.fa);
        }
      }
    }

    // 1. Same unit first (closest CEFR difficulty & vocabulary domain)
    if (unit != null) {
      for (final other in unit.lessons) {
        harvestLesson(other);
        if ((targetPool == null || targetPool.length >= 14) &&
            (faPool == null || faPool.length >= 14)) {
          return;
        }
      }
    }

    // 2. Sibling units in the same course
    for (final u in course.units) {
      if (u.id == lesson.unitId) continue;
      for (final other in u.lessons) {
        harvestLesson(other);
        if ((targetPool == null || targetPool.length >= 14) &&
            (faPool == null || faPool.length >= 14)) {
          return;
        }
      }
    }
  }

  static List<String> _makeOptions(
    String correct,
    List<String> pool, {
    required int seed,
    required bool isPersianOptions,
    required String courseId,
    Map<String, String>? targetToFaMap,
  }) {
    return DistractorQualityFilter.pickCleanOptions(
      correct: correct,
      candidates: pool,
      seed: seed,
      isPersianOptions: isPersianOptions,
      courseId: courseId,
      targetToFaMap: targetToFaMap,
    );
  }

  // ---------------------------------------------------------------------------
  // Round 2 Tile-Based Spelling Builder (Letters/Chunks for Words, Word Tiles for Phrases)
  // ---------------------------------------------------------------------------
  static WordBankExercise _buildTileSpellingExercise({
    required String id,
    required _TeachPair pair,
    required List<_TeachPair> allPairs,
    required String courseId,
    required int seed,
  }) {
    final cleaned = pair.target.replaceAll(_stripOuterPunct, '').trim();
    final words = cleaned.split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();

    // Multi-word non-CJK phrase → crisp word-tile spelling/assembly (no keyboard)
    if (words.length >= 2 && courseId != 'zh') {
      final distractors = <String>[];
      final used = words.map((w) => w.toLowerCase()).toSet();
      for (final other in allPairs) {
        if (other.target == pair.target) continue;
        for (final w in other.target
            .replaceAll(_stripOuterPunct, '')
            .split(RegExp(r'\s+'))
            .where((s) => s.isNotEmpty)) {
          if (used.add(w.toLowerCase()) && distractors.length < 3) {
            distractors.add(w);
          }
        }
      }
      if (distractors.length < 2) {
        for (final fb in DistractorQualityFilter.neutralTargetFallbacks(courseId)) {
          final w = fb.split(' ').first;
          if (used.add(w.toLowerCase()) && distractors.length < 2) {
            distractors.add(w);
          }
        }
      }
      return WordBankExercise(
        id: id,
        promptFa: 'این عبارت رو با چیدن کارت‌های زیر بساز',
        targetText: pair.fa,
        orderedTokens: words,
        distractors: distractors,
        grammarTipFa: pair.grammarTipFa,
        isLetterSpelling: false,
      );
    }

    // Single word (or CJK expression) → genuine Letter/Syllable Tile Spelling (NO keyboard!)
    final graphemes = _splitGraphemeUnits(cleaned.replaceAll(' ', ''));
    final List<String> orderedTiles;
    if (graphemes.length <= 10) {
      orderedTiles = graphemes;
    } else {
      // Group long words (>10 letters, e.g. Armenian/Turkish/German compounds) into 2–3 char syllable chunks
      orderedTiles = <String>[];
      final chunkSize = graphemes.length > 14 ? 3 : 2;
      for (var i = 0; i < graphemes.length; i += chunkSize) {
        final end = (i + chunkSize < graphemes.length) ? i + chunkSize : graphemes.length;
        orderedTiles.add(graphemes.sublist(i, end).join());
      }
    }

    final distractors = _buildSpellingTileDistractors(
      orderedTiles: orderedTiles,
      allPairs: allPairs,
      courseId: courseId,
      seed: seed,
    );

    return WordBankExercise(
      id: id,
      promptFa: 'این کلمه رو با حروف زیر بساز',
      targetText: pair.fa,
      orderedTokens: orderedTiles,
      distractors: distractors,
      grammarTipFa: pair.grammarTipFa,
      isLetterSpelling: true,
    );
  }

  /// Splits text into display-safe letter units, keeping combining diacritics/harakat
  /// attached to their base character so no broken floating marks ever appear on a tile.
  static List<String> _splitGraphemeUnits(String word) {
    final units = <String>[];
    for (final rune in word.runes) {
      final isCombining = (rune >= 0x0300 && rune <= 0x036F) ||
          (rune >= 0x064B && rune <= 0x065F) ||
          rune == 0x0670;
      final ch = String.fromCharCode(rune);
      if (isCombining && units.isNotEmpty) {
        units[units.length - 1] = '${units.last}$ch';
      } else {
        units.add(ch);
      }
    }
    return units;
  }

  static List<String> _buildSpellingTileDistractors({
    required List<String> orderedTiles,
    required List<_TeachPair> allPairs,
    required String courseId,
    required int seed,
  }) {
    final isChunkMode = orderedTiles.any((t) => _splitGraphemeUnits(t).length > 1);
    final used = orderedTiles.map((t) => t.toLowerCase()).toSet();
    final out = <String>[];

    if (isChunkMode) {
      // Pull plausible 2-char chunks from sibling words in the lesson
      for (final p in allPairs) {
        final g = _splitGraphemeUnits(p.target.replaceAll(_stripOuterPunct, '').replaceAll(' ', ''));
        for (var i = 0; i + 2 <= g.length; i += 2) {
          final chunk = '${g[i]}${g[i + 1]}'.toLowerCase();
          if (used.add(chunk) && out.length < 2) {
            out.add(chunk);
          }
        }
      }
    }

    final alphabet = _scriptDistractorLetters(courseId);
    final targetCount = isChunkMode ? 2 : 3;
    for (var i = 0; i < alphabet.length && out.length < targetCount; i++) {
      final pick = alphabet[(seed + i * 3) % alphabet.length];
      if (used.add(pick.toLowerCase())) {
        out.add(pick);
      }
    }
    return out;
  }

  static List<String> _scriptDistractorLetters(String courseId) {
    switch (courseId) {
      case 'tr':
        return const ['a', 'e', 'i', 'ı', 'o', 'ö', 'u', 'ü', 'k', 'l', 'm', 'n', 'r', 's', 'ş', 't', 'ç'];
      case 'de':
        return const ['a', 'e', 'i', 'o', 'u', 'ä', 'ö', 'ü', 'n', 'r', 's', 't', 'h', 'l', 'k', 'm'];
      case 'fr':
        return const ['a', 'e', 'é', 'i', 'o', 'u', 'n', 'r', 's', 't', 'l', 'm', 'p', 'c', 'd'];
      case 'es':
        return const ['a', 'e', 'i', 'o', 'u', 'n', 'r', 's', 'l', 't', 'd', 'c', 'm', 'p', 'ñ'];
      case 'ru':
        return const ['а', 'е', 'и', 'о', 'у', 'н', 'р', 'с', 'т', 'л', 'м', 'к', 'п', 'д', 'в'];
      case 'hy':
        return const ['ա', 'ե', 'ի', 'ո', 'ու', 'ն', 'ր', 'ս', 'տ', 'լ', 'մ', 'կ', 'պ', 'բ', 'հ'];
      case 'zh':
        return const ['好', '我', '你', '是', '的', '了', '不', '在', '有', '人', '这', '中'];
      case 'ar':
        return const ['ا', 'ل', 'م', 'ن', 'ر', 'س', 'ت', 'ب', 'ي', 'و', 'ع', 'د', 'ك', 'ه'];
      case 'en':
      default:
        return const ['a', 'e', 'i', 'o', 'u', 'n', 'r', 's', 't', 'l', 'm', 'd', 'c', 'p', 'h'];
    }
  }

  static WordBankExercise _sanitizeWordBank(
    WordBankExercise rawWb,
    List<_TeachPair> pairs,
    String courseId,
  ) {
    if (isPersianText(rawWb.targetText, courseId)) return rawWb;
    final fromPrompt = _extractQuotedPersian(rawWb.promptFa, courseId);
    final matchPair = pairs
        .where((p) => p.target.trim().toLowerCase() == rawWb.correctAnswer.trim().toLowerCase())
        .firstOrNull;
    final cleanFa = fromPrompt ?? matchPair?.fa ?? rawWb.promptFa;
    return WordBankExercise(
      id: rawWb.id,
      promptFa: 'کلمات را به ترتیب درست کنار هم بچین',
      targetText: cleanFa,
      orderedTokens: rawWb.orderedTokens,
      distractors: rawWb.distractors,
      grammarTipFa: rawWb.grammarTipFa,
      isLetterSpelling: rawWb.isLetterSpelling,
    );
  }

  static WordBankExercise _buildWordBankFromPair(
    String id,
    _TeachPair pair,
    List<_TeachPair> allPairs,
    List<String> targetPool,
  ) {
    final tokens = pair.target
        .replaceAll(_stripOuterPunct, '')
        .split(RegExp(r'\s+'))
        .where((s) => s.isNotEmpty)
        .toList();
    final ordered = tokens.isNotEmpty ? tokens : [pair.target];
    final used = ordered.map((w) => w.toLowerCase()).toSet();
    final distractors = <String>[];
    for (final other in allPairs) {
      if (other.target != pair.target) {
        for (final w in other.target
            .replaceAll(_stripOuterPunct, '')
            .split(RegExp(r'\s+'))
            .where((s) => s.isNotEmpty)) {
          if (used.add(w.toLowerCase()) && distractors.length < 3) {
            distractors.add(w);
          }
        }
      }
    }
    if (distractors.length < 2) {
      for (final other in targetPool) {
        for (final w in other.split(RegExp(r'\s+')).where((s) => s.isNotEmpty)) {
          if (used.add(w.toLowerCase()) && distractors.length < 2) {
            distractors.add(w);
          }
        }
      }
    }
    return WordBankExercise(
      id: id,
      promptFa: 'کلمات را به ترتیب درست کنار هم بچین',
      targetText: pair.fa,
      orderedTokens: ordered,
      distractors: distractors,
      grammarTipFa: pair.grammarTipFa,
      isLetterSpelling: false,
    );
  }

  static String _buildSpellingHint(String target, String courseId) {
    final clean = target.trim();
    if (clean.isEmpty) return '';
    if (courseId == 'zh') {
      final units = _splitGraphemeUnits(clean);
      if (units.isEmpty) return '';
      return 'شروع با «${units.first}» (${units.length} حرف)';
    }
    final words = clean.split(RegExp(r'\s+'));
    return words.map((w) {
      final units = _splitGraphemeUnits(w);
      if (units.isEmpty) return '';
      if (units.length <= 2) return '${units.first}_';
      return '${units.first}${'_' * (units.length - 1)}';
    }).join(' ');
  }

  static FillBlankExercise _attachVisualToFillBlank(FillBlankExercise fill) {
    if (fill.visualConceptKey != null && fill.visualConceptKey!.isNotEmpty) {
      return fill;
    }
    final concept = VisualConceptCatalog.matchForBlank(
      correctAnswer: fill.correctAnswer,
      sentenceWithBlank: fill.sentenceWithBlank,
      translationFa: fill.translationFa,
    );
    if (concept == null) return fill;
    return FillBlankExercise(
      id: fill.id,
      promptFa: fill.promptFa,
      sentenceWithBlank: fill.sentenceWithBlank,
      translationFa: fill.translationFa,
      options: fill.options,
      correctAnswer: fill.correctAnswer,
      grammarTipFa: fill.grammarTipFa,
      visualConceptKey: concept.name,
    );
  }

  static ImageSelectExercise? _buildImageSelectFromPairs({
    required String id,
    required List<_TeachPair> pairs,
    required String courseId,
  }) {
    final matched = <(_TeachPair pair, VisualConceptId concept)>[];
    for (final p in pairs) {
      final c = VisualConceptCatalog.match(targetText: p.target, meaningFa: p.fa);
      if (c != null) {
        matched.add((p, c));
      }
    }
    if (matched.isEmpty) return null;

    final picked = matched[id.hashCode.abs() % matched.length];
    final correctConcept = picked.$2;
    final distractors = VisualConceptCatalog.distractorConceptsFor(
      correct: correctConcept,
      preferredPool: matched.map((m) => m.$2).toList(growable: false),
      count: 3,
      seed: id.hashCode,
    );

    final options = <ImageChoiceOption>[
      ImageChoiceOption(
        conceptKey: correctConcept.name,
        labelTarget: picked.$1.target,
        labelFa: picked.$1.fa,
      ),
      for (final d in distractors)
        ImageChoiceOption(
          conceptKey: d.name,
          labelTarget: '',
          labelFa: d.defaultLabelFa,
        ),
    ];

    // Deterministic rotation
    final rot = (id.hashCode.abs() + courseId.hashCode.abs()) % options.length;
    final rotated = <ImageChoiceOption>[
      for (var i = 0; i < options.length; i++) options[(i + rot) % options.length],
    ];

    return ImageSelectExercise(
      id: id,
      promptFa: 'کدام تصویر این عبارت را نشان می‌دهد؟',
      targetText: picked.$1.target,
      correctConceptKey: correctConcept.name,
      options: rotated,
      grammarTipFa: picked.$1.grammarTipFa.isNotEmpty
          ? picked.$1.grammarTipFa
          : '«${picked.$1.target}» به معنی «${picked.$1.fa}» است.',
    );
  }

  static WordBankExercise? _buildListeningWordBankFromPair(
    String id,
    _TeachPair pair,
    List<_TeachPair> allPairs,
    List<String> targetPool,
    String courseId,
  ) {
    final cleaned = pair.target.replaceAll(_stripOuterPunct, '').trim();
    final tokens = cleaned.split(RegExp(r'\s+')).where((s) => s.isNotEmpty).toList();
    if (tokens.length < 2 || courseId == 'zh') return null;

    final base = _buildWordBankFromPair(id, pair, allPairs, targetPool);
    return WordBankExercise(
      id: id,
      promptFa: 'گوش بده و کلمه‌هایی که می‌شنوی رو بچین',
      targetText: pair.target,
      orderedTokens: base.orderedTokens,
      distractors: base.distractors,
      grammarTipFa: '${pair.target} — ${pair.fa}',
      isLetterSpelling: false,
      isListeningWordBank: true,
    );
  }

  static const Map<String, List<_ChatTemplate>> _chatTemplatesByCourse = {
    'en': [
      _ChatTemplate(
        speakerLine: 'Tea or coffee?',
        speakerFa: 'چای یا قهوه؟',
        reply: 'Tea, please.',
        distractor: 'Hello!',
        tipFa: 'در پاسخ به پیشنهاد نوشیدنی معمولاً با «please» مؤدبانه پاسخ می‌دهیم.',
      ),
      _ChatTemplate(
        speakerLine: 'How are you?',
        speakerFa: 'حالت چطوره؟',
        reply: 'I am fine, thank you!',
        distractor: 'Goodbye!',
        tipFa: 'برای پاسخ محترمانه به احوال‌پرسی از «thank you» استفاده کن.',
      ),
    ],
    'de': [
      _ChatTemplate(
        speakerLine: 'Tee oder Kaffee?',
        speakerFa: 'چای یا قهوه؟',
        reply: 'Tee, bitte!',
        distractor: 'Hallo!',
        tipFa: '«bitte» یعنی لطفاً؛ برای سفارش در کافه بسیار پرکاربرد است.',
      ),
      _ChatTemplate(
        speakerLine: 'Mit Zucker oder Milch?',
        speakerFa: 'با شکر یا شیر؟',
        reply: 'Mit Milch, bitte.',
        distractor: 'Tschüss!',
        tipFa: 'حرف اضافه «mit» همیشه به معنی «با» به کار می‌رود.',
      ),
    ],
    'es': [
      _ChatTemplate(
        speakerLine: '¿Té o café?',
        speakerFa: 'چای یا قهوه؟',
        reply: 'Té, por favor.',
        distractor: '¡Hola!',
        tipFa: 'عبارت «por favor» به معنی «لطفاً» است.',
      ),
      _ChatTemplate(
        speakerLine: '¿Cómo estás?',
        speakerFa: 'حالت چطوره؟',
        reply: 'Bien, gracias.',
        distractor: 'Adiós.',
        tipFa: '«gracias» برای تشکر کوتاه به کار می‌رود.',
      ),
    ],
    'fr': [
      _ChatTemplate(
        speakerLine: 'Thé ou café ?',
        speakerFa: 'چای یا قهوه؟',
        reply: "Thé, s'il vous plaît.",
        distractor: 'Bonjour !',
        tipFa: "«s'il vous plaît» حالت مؤدبانه «لطفاً» در فرانسوی است.",
      ),
      _ChatTemplate(
        speakerLine: 'Avec du lait ?',
        speakerFa: 'با شیر؟',
        reply: 'Oui, merci.',
        distractor: 'Au revoir !',
        tipFa: '«Oui, merci» کوتاه‌ترین پاسخ محترمانه برای قبول پیشنهاد است.',
      ),
    ],
    'tr': [
      _ChatTemplate(
        speakerLine: 'Çay mı kahve mi?',
        speakerFa: 'چای یا قهوه؟',
        reply: 'Çay, lütfen.',
        distractor: 'Merhaba!',
        tipFa: 'در ترکی پسوند سؤالی «mı / mi» بعد از هر گزینه می‌آید.',
      ),
      _ChatTemplate(
        speakerLine: 'Nasılsın?',
        speakerFa: 'حالت چطوره؟',
        reply: 'İyiyim, teşekkürler.',
        distractor: 'Güle güle!',
        tipFa: '«İyiyim» یعنی «خوب هستم».',
      ),
    ],
    'ar': [
      _ChatTemplate(
        speakerLine: 'شاي أم قهوة؟',
        speakerFa: 'چای یا قهوه؟',
        reply: 'شاي، من فضلك.',
        distractor: 'مرحباً!',
        tipFa: '«من فضلك» یعنی لطفاً؛ پس از انتخاب نوشیدنی عالی است.',
      ),
      _ChatTemplate(
        speakerLine: 'كيف حالك؟',
        speakerFa: 'حالت چطوره؟',
        reply: 'بخير، شكراً.',
        distractor: 'مع السلامة!',
        tipFa: 'پاسخ رایج و صمیمی احوال‌پرسی در عربی «بخير، شكراً» است.',
      ),
    ],
    'ru': [
      _ChatTemplate(
        speakerLine: 'Чай или кофе?',
        speakerFa: 'چای یا قهوه؟',
        reply: 'Чай, пожалуйста.',
        distractor: 'Привет!',
        tipFa: '«пожалуйста» هم به معنی «لطفاً» و هم «خواهش می‌کنم» است.',
      ),
      _ChatTemplate(
        speakerLine: 'Как дела?',
        speakerFa: 'اوضاع چطوره؟',
        reply: 'Хорошо, спасибо!',
        distractor: 'Пока!',
        tipFa: 'پاسخ پرکاربرد احوال‌پرسی در روسی «Хорошо, спасибо!» است.',
      ),
    ],
    'zh': [
      _ChatTemplate(
        speakerLine: '茶还是咖啡？',
        speakerFa: 'چای یا قهوه؟',
        reply: '请给我茶。',
        distractor: '你好！',
        tipFa: '«还是» برای پرسیدن «یا» در جمله‌های سؤالی به کار می‌رود.',
      ),
      _ChatTemplate(
        speakerLine: '你好吗？',
        speakerFa: 'حالت چطوره؟',
        reply: '我很好，谢谢！',
        distractor: '再见！',
        tipFa: '«谢谢» یعنی ممنون و «再见» یعنی خداحافظ.',
      ),
    ],
    'hy': [
      _ChatTemplate(
        speakerLine: 'Թե՞յ, թե՞ սուրճ։',
        speakerFa: 'چای یا قهوه؟',
        reply: 'Թեյ, խնդրում եմ։',
        distractor: 'Բարև։',
        tipFa: '«խնդրում եմ» به معنی «لطفاً / خواهش می‌کنم» است.',
      ),
      _ChatTemplate(
        speakerLine: 'Ինչպե՞ս ես։',
        speakerFa: 'حالت چطوره؟',
        reply: 'Լավ եմ, շնորհակալություն։',
        distractor: 'Ցտեսություն։',
        tipFa: '«Լավ եմ» یعنی «خوبم».',
      ),
    ],
  };

  static ChatCompleteExercise? _buildChatCompleteFromPairs({
    required String id,
    required List<_TeachPair> pairs,
    required String courseId,
    required int seed,
  }) {
    return contextChat(
      id: id,
      lines: pairs.map((p) => (p.target, p.fa)).toList(),
      courseId: courseId,
      seed: seed,
    );
  }

  /// Pick a real exchange only when it fits this lesson. Otherwise Ora
  /// asks the learner to express a specific idea using the current examples.
  static ChatCompleteExercise contextChat({
    required String id,
    required String courseId,
    required List<(String, String)> lines,
    required int seed,
  }) {
    final templates = _chatTemplatesByCourse[courseId] ?? const <_ChatTemplate>[];
    final words = lines.expand((l) => l.$2.split(RegExp(r'[،؟!.,؛ ]+'))).toSet();
    bool has(List<String> terms) => terms.any(words.contains);
    final scene = templates.where((t) => switch (t.speakerFa) {
      'چای یا قهوه؟' => has(['چای', 'قهوه']),
      'با شکر یا شیر؟' => has(['شکر', 'قند']) || (has(['شیر']) && has(['نوشیدنی', 'قهوه', 'چای'])),
      'با شیر؟' => has(['شیر']) && has(['چای', 'قهوه', 'نوشیدنی']),
      _ => has(['سلام', 'احوال', 'چطوری', 'چطوره', 'حالت']),
    }).toList();
    final tpl = scene.isEmpty ? null : scene[seed.abs() % scene.length];
    const ask = {'en':'How would you say this?', 'de':'Wie sagst du das?',
      'fr':'Comment tu dis ça ?', 'es':'¿Cómo se dice?', 'tr':'Bunu nasıl söylersin?',
      'ar':'كيف تقول هذا؟', 'ru':'Как это сказать?', 'zh':'这个怎么说？', 'hy':'Ինչպե՞ս կասես սա։'};
    const unsure = {'en':"I don’t know.", 'de':'Ich weiß es nicht.', 'fr':'Je ne sais pas.',
      'es':'No lo sé.', 'tr':'Bilmiyorum.', 'ar':'لا أعرف.', 'ru':'Я не знаю.',
      'zh':'我不知道。', 'hy':'Չգիտեմ։'};
    final line = lines[seed.abs() % lines.length];
    final other = lines.where((l) => l.$1.toLowerCase() != line.$1.toLowerCase() && l.$2 != line.$2).firstOrNull;
    final answer = tpl?.reply ?? line.$1;
    final alt = tpl?.distractor ?? other?.$1 ?? unsure[courseId] ?? unsure['en']!;
    final wrong = alt == answer ? templates.first.reply : alt;
    final meaning = switch (tpl?.speakerFa) {
      'چای یا قهوه؟' => 'چای، لطفاً.',
      'با شکر یا شیر؟' => 'با شیر، لطفاً.',
      'با شیر؟' => 'بله، ممنون.',
      null => line.$2,
      _ => 'خوبم، ممنون.',
    };
    return ChatCompleteExercise(
      id: id,
      promptFa: 'جواب اُرا رو انتخاب کن',
      speakerLineTarget: tpl?.speakerLine ?? ask[courseId] ?? ask['en']!,
      speakerLineFa: tpl?.speakerFa ?? '«${line.$2}»',
      options: seed.isEven ? [answer, wrong] : [wrong, answer],
      correctAnswer: answer,
      grammarTipFa: tpl == null ? meaning : '$meaning\n${tpl.tipFa}',
    );
  }
}

class _ChatTemplate {
  final String speakerLine;
  final String speakerFa;
  final String reply;
  final String distractor;
  final String tipFa;

  const _ChatTemplate({
    required this.speakerLine,
    required this.speakerFa,
    required this.reply,
    required this.distractor,
    required this.tipFa,
  });
}
