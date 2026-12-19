import 'dart:math';
import '../local/poland_entities.dart';
import '../models/models.dart';
import 'cefr_vocab_bank_repository.dart';
import 'distractor_quality_filter.dart';
import 'lesson_round_engine.dart';
import 'visual_concept_catalog.dart';

/// Weak or spaced-repetition word candidate interleaved into dynamic sessions (Duolingo Birdbrain style).
class WeakWordCandidate {
  final String targetWord;
  final String meaningFa;
  final String grammarTipFa;

  const WeakWordCandidate({
    required this.targetWord,
    required this.meaningFa,
    this.grammarTipFa = '',
  });
}

/// Duolingo-grade Dynamic Session Engine:
/// Synthesizes 12–16 varied, progressive challenges on demand from up to 8 new CEFR words
/// plus 2–3 interleaved weak/due review words — zero static exercise bloat!
class DynamicSessionEngine {
  DynamicSessionEngine._();

  /// Collects up to [limit] weak/due review candidates for the active language,
  /// excluding words already being taught in the current lesson.
  static List<WeakWordCandidate> collectWeakCandidates({
    required String courseId,
    required List<MistakeEntity> mistakes,
    required List<ReviewWordScheduleEntity> dueReviews,
    required Set<String> excludeTargetsLower,
    int limit = 3,
  }) {
    final result = <WeakWordCandidate>[];
    final seen = <String>{...excludeTargetsLower};

    // 1. Prioritize recent language-specific mistakes
    for (final m in mistakes) {
      if (result.length >= limit) break;
      if (m.courseId != courseId) continue;
      final t = m.targetText.trim();
      final a = m.correctAnswer.trim();
      if (t.isEmpty || a.isEmpty) continue;
      if (!DistractorQualityFilter.isCleanOptionText(t) ||
          !DistractorQualityFilter.isCleanOptionText(a)) {
        continue;
      }
      if (!LessonRoundEngine.isTargetLanguageText(t, courseId)) continue;
      if (!LessonRoundEngine.isPersianText(a, courseId)) continue;
      final key = t.toLowerCase();
      if (seen.add(key)) {
        result.add(
          WeakWordCandidate(
            targetWord: t,
            meaningFa: a,
            grammarTipFa: m.grammarTipFa.isNotEmpty ? m.grammarTipFa : 'مرور هوشمند اشتباه قبلی',
          ),
        );
      }
    }

    // 2. Fill remaining slots from due spaced-repetition review schedules
    for (final r in dueReviews) {
      if (result.length >= limit) break;
      if (r.courseId != courseId) continue;
      final t = r.targetText.trim();
      final a = r.meaningFa.trim();
      if (t.isEmpty || a.isEmpty) continue;
      if (!DistractorQualityFilter.isCleanOptionText(t) ||
          !DistractorQualityFilter.isCleanOptionText(a)) {
        continue;
      }
      final key = t.toLowerCase();
      if (seen.add(key)) {
        result.add(
          WeakWordCandidate(
            targetWord: t,
            meaningFa: a,
            grammarTipFa: 'مرور زمان‌بندی‌شده (دوره ${r.intervalDays} روزه)',
          ),
        );
      }
    }

    return result;
  }

  /// Generates a complete 12–16 challenge session for a dynamic CEFR vocabulary lesson.
  static List<Exercise> buildDynamicVocabSession({
    required LessonItem lesson,
    required List<CefrVocabEntry> lessonEntries,
    required List<CefrVocabEntry> levelPool,
    required int completionCount,
    required String courseId,
    List<WeakWordCandidate> weakCandidates = const [],
  }) {
    if (lessonEntries.isEmpty) return const [];

    final round = (completionCount + 1).clamp(1, 4);
    final seed = lesson.id.hashCode ^ (round * 7919);
    final rng = Random(seed);

    final pool = levelPool.isNotEmpty ? levelPool : lessonEntries;
    final faPool = _buildPersianPool(pool);
    final targetPool = _buildTargetPool(pool);
    final targetToFaMap = _buildTargetToFaMap(pool);

    if (lesson.isUnitMasteryReview) {
      return _buildMasteryReviewSession(
        lesson: lesson,
        unitEntries: lessonEntries,
        faPool: faPool,
        targetPool: targetPool,
        targetToFaMap: targetToFaMap,
        weakCandidates: weakCandidates,
        courseId: courseId,
        rng: rng,
      );
    }

    switch (round) {
      case 1:
        return _buildRound1(
          lesson: lesson,
          entries: lessonEntries,
          faPool: faPool,
          targetPool: targetPool,
          targetToFaMap: targetToFaMap,
          weakCandidates: weakCandidates,
          courseId: courseId,
          rng: rng,
        );
      case 2:
        return _buildRound2(
          lesson: lesson,
          entries: lessonEntries,
          faPool: faPool,
          targetPool: targetPool,
          targetToFaMap: targetToFaMap,
          weakCandidates: weakCandidates,
          courseId: courseId,
          rng: rng,
        );
      case 3:
        return _buildRound3(
          lesson: lesson,
          entries: lessonEntries,
          faPool: faPool,
          targetPool: targetPool,
          targetToFaMap: targetToFaMap,
          weakCandidates: weakCandidates,
          courseId: courseId,
          rng: rng,
        );
      default:
        return _buildRound4Golden(
          lesson: lesson,
          entries: lessonEntries,
          faPool: faPool,
          targetPool: targetPool,
          targetToFaMap: targetToFaMap,
          weakCandidates: weakCandidates,
          courseId: courseId,
          rng: rng,
        );
    }
  }

  /// Generates 10 fast-paced mixed challenges for a dynamic unit's Timed Boss Challenge.
  static List<Exercise> buildTimedBossExercises({
    required String unitId,
    required List<CefrVocabEntry> unitEntries,
    required List<CefrVocabEntry> levelPool,
    required String courseId,
  }) {
    if (unitEntries.isEmpty) return const [];
    final rng = Random(unitId.hashCode ^ 4242);
    final pool = levelPool.isNotEmpty ? levelPool : unitEntries;
    final faPool = _buildPersianPool(pool);
    final targetPool = _buildTargetPool(pool);
    final targetToFaMap = _buildTargetToFaMap(pool);
    final picked = List<CefrVocabEntry>.from(unitEntries)..shuffle(rng);
    final selected = picked.take(10).toList();
    final out = <Exercise>[];

    for (var i = 0; i < selected.length; i++) {
      final e = selected[i];
      if (i % 3 == 0) {
        out.add(_makeForwardMc('${unitId}_boss_f_$i', e, faPool, courseId, rng));
      } else if (i % 3 == 1) {
        out.add(_makeReverseMc('${unitId}_boss_r_$i', e, targetPool, targetToFaMap, courseId, rng));
      } else {
        out.add(_makeListening('${unitId}_boss_l_$i', e, faPool, courseId, rng));
      }
    }
    return out;
  }

  /// Enriches a curated core grammar lesson with up to 2 interleaved weak/due words
  /// so core lessons also benefit from adaptive weak-word review.
  static List<Exercise> interleaveWeakWordsIntoCoreExercises({
    required List<Exercise> baseExercises,
    required List<WeakWordCandidate> weakCandidates,
    required String courseId,
    required String lessonId,
  }) {
    if (baseExercises.isEmpty || weakCandidates.isEmpty) return baseExercises;
    final rng = Random(lessonId.hashCode ^ 1337);
    final out = List<Exercise>.from(baseExercises);

    // Harvest ONLY clean individual Persian meanings — NEVER MatchingPairsExercise.correctAnswer!
    final extraFa = <String>[];
    final seenFa = <String>{};
    void addCleanFa(String candidate) {
      final c = candidate.trim();
      if (!DistractorQualityFilter.isCleanOptionText(c)) return;
      if (!LessonRoundEngine.isPersianText(c, courseId)) return;
      if (seenFa.add(c.toLowerCase())) extraFa.add(c);
    }

    for (final ex in baseExercises) {
      switch (ex) {
        case VocabIntroExercise():
          addCleanFa(ex.meaningFa);
        case MultipleChoiceExercise():
          if (!ex.isReverseFaToEn) {
            addCleanFa(ex.correctAnswer);
            for (final o in ex.options) {
              addCleanFa(o);
            }
          } else {
            addCleanFa(ex.targetText);
          }
        case MatchingPairsExercise():
          for (final p in ex.pairs) {
            addCleanFa(p.$2);
          }
        case ListeningExercise():
          if (LessonRoundEngine.isPersianText(ex.correctAnswer, courseId)) {
            addCleanFa(ex.correctAnswer);
            for (final o in ex.options) {
              addCleanFa(o);
            }
          }
        case SpeakingExercise():
          addCleanFa(ex.meaningFa);
        case WordBankExercise():
        case FillBlankExercise():
        case TypeTranslationExercise():
        case ImageSelectExercise():
        case ChatCompleteExercise():
          break;
      }
    }

    final toInject = weakCandidates
        .where((w) =>
            DistractorQualityFilter.isCleanOptionText(w.targetWord) &&
            DistractorQualityFilter.isCleanOptionText(w.meaningFa))
        .take(2)
        .toList();
    for (var i = 0; i < toInject.length; i++) {
      final w = toInject[i];
      final opts = _pickOptions(
        w.meaningFa,
        extraFa,
        rng,
        isPersianOptions: true,
        courseId: courseId,
      );
      final mc = MultipleChoiceExercise(
        id: '${lessonId}_weak_$i',
        promptFa: 'مرور هوشمند 🧠 یادت میاد معنی این کلمه چیه؟',
        targetText: w.targetWord,
        options: opts,
        correctAnswer: w.meaningFa,
        grammarTipFa: w.grammarTipFa,
        speakTarget: true,
        isPreviousMistake: true,
      );
      final insertPos = (out.length - 1).clamp(1, out.length);
      out.insert(insertPos, mc);
    }
    return out;
  }

  // ---------------------------------------------------------------------------
  // ROUND 1: 8 New Words in 2 Mini-Waves + Matching + Contextual Check + Weak Review (14–16 ex)
  // ---------------------------------------------------------------------------
  static List<Exercise> _buildRound1({
    required LessonItem lesson,
    required List<CefrVocabEntry> entries,
    required List<String> faPool,
    required List<String> targetPool,
    required Map<String, String> targetToFaMap,
    required List<WeakWordCandidate> weakCandidates,
    required String courseId,
    required Random rng,
  }) {
    final out = <Exercise>[];
    final split = entries.length > 4 ? 4 : entries.length;
    final wave1 = entries.sublist(0, split);
    final wave2 = entries.length > split ? entries.sublist(split) : const <CefrVocabEntry>[];

    // Wave 1: introduce first 4 words -> immediate check -> matching pairs
    final cumulative = lesson.unitId.endsWith('_focus') && wave2.isNotEmpty;
    for (var i = 0; i < wave1.length; i++) {
      if (cumulative) {
        out.add(_makeReverseMc('${lesson.id}_recall_$i', wave1[i], targetPool, targetToFaMap, courseId, rng));
        continue;
      }
      out.add(_makeIntro('${lesson.id}_r1_intro_$i', wave1[i], i + 1, entries.length));
    }
    out.add(_makeForwardMc('${lesson.id}_r1_mc_0', wave1.first, faPool, courseId, rng));
    if (wave1.length >= 2) {
      out.add(
        MatchingPairsExercise(
          id: '${lesson.id}_r1_match_1',
          promptFa: 'واژه‌های بخش اول را با معنی فارسی جفت کن:',
          pairs: wave1.map((e) => (e.word, e.meaningFa)).toList(growable: false),
          grammarTipFa: 'تلفظ و معنی واژه‌ها را مرور کن.',
        ),
      );
    }

    // Wave 2: introduce remaining words -> image select (or MC) -> matching pairs
    if (wave2.isNotEmpty) {
      for (var i = 0; i < wave2.length; i++) {
        out.add(_makeIntro('${lesson.id}_r1_intro_${split + i}', wave2[i], split + i + 1, entries.length));
      }
      final imgEx = _makeImageSelect('${lesson.id}_r1_img_1', entries, courseId, rng);
      out.add(imgEx ?? _makeForwardMc('${lesson.id}_r1_mc_1', wave2.first, faPool, courseId, rng));
      if (wave2.length >= 2) {
        out.add(
          MatchingPairsExercise(
            id: '${lesson.id}_r1_match_2',
            promptFa: 'واژه‌های بخش دوم را با معنی فارسی جفت کن:',
            pairs: wave2.map((e) => (e.word, e.meaningFa)).toList(growable: false),
            grammarTipFa: 'حالا واژه‌های تازه را با قبلی‌ها تمرین کن.',
          ),
        );
      }
    }

    if (wave2.isEmpty && lesson.unitId.endsWith('_focus')) {
      out.add(_makeImageSelect('${lesson.id}_picture', entries, courseId, rng) ??
          _makeReverseMc('${lesson.id}_recall', entries.last, targetPool, targetToFaMap, courseId, rng));
      out.add(_makeTileSpelling('${lesson.id}_spell', entries.last, courseId, rng));
      out.add(_makeListening('${lesson.id}_listen', entries.first, faPool, courseId, rng));
      out.add(_makeSpeaking('${lesson.id}_voice', entries[entries.length ~/ 2]));
    }

    // Listening + Contextual Example check
    out.add(_makeListening('${lesson.id}_r1_lis_0', entries[entries.length > 2 ? 2 : 0], faPool, courseId, rng));

    final exampleEntry = entries.firstWhere(
      (e) => _canMakeFillBlank(e),
      orElse: () => entries.last,
    );
    if (_canMakeFillBlank(exampleEntry)) {
      out.add(_makeFillBlank('${lesson.id}_r1_fb_0', exampleEntry, targetPool, targetToFaMap, courseId, rng));
    } else {
      out.add(_makeReverseMc('${lesson.id}_r1_rev_0', entries.last, targetPool, targetToFaMap, courseId, rng));
    }

    // Interleave 2 weak/due words (keeps total 14–16 exercises)
    _appendWeakReviews(
      out: out,
      lessonId: '${lesson.id}_r1',
      weakCandidates: weakCandidates.take(2).toList(),
      faPool: faPool,
      courseId: courseId,
      rng: rng,
    );

    return out;
  }

  // ---------------------------------------------------------------------------
  // ROUND 2: ZERO Intro Cards — Tile Spelling + Listening + Reverse MC + Fill Blank (13–15 ex)
  // ---------------------------------------------------------------------------
  static List<Exercise> _buildRound2({
    required LessonItem lesson,
    required List<CefrVocabEntry> entries,
    required List<String> faPool,
    required List<String> targetPool,
    required Map<String, String> targetToFaMap,
    required List<WeakWordCandidate> weakCandidates,
    required String courseId,
    required Random rng,
  }) {
    final out = <Exercise>[];
    final split = entries.length > 4 ? 4 : entries.length;

    // 1. Matching pairs for Wave 1
    if (split >= 2) {
      out.add(
        MatchingPairsExercise(
          id: '${lesson.id}_r2_match_1',
          promptFa: 'شروع سریع: جفت‌های بخش اول رو پیدا کن',
          pairs: entries.sublist(0, split).map((e) => (e.word, e.meaningFa)).toList(growable: false),
          grammarTipFa: 'یادآوری سریع واژه‌های مرحله اول',
        ),
      );
    }

    // 2. Reverse Persian -> Target MC (2 items) + 1 contextual Chat Complete
    for (var i = 0; i < entries.length && i < 2; i++) {
      out.add(_makeReverseMc('${lesson.id}_r2_rev_$i', entries[i], targetPool, targetToFaMap, courseId, rng));
    }
    out.add(_makeChatComplete('${lesson.id}_r2_chat_0', courseId, rng, entries));

    // 3. Listening drills (3 items)
    for (var i = 0; i < 3; i++) {
      final e = entries[(i + 3) % entries.length];
      out.add(_makeListening('${lesson.id}_r2_lis_$i', e, faPool, courseId, rng));
    }

    // 4. Tile Spelling / Word Bank (3 items — NO keyboard yet)
    for (var i = 0; i < 3; i++) {
      final e = entries[(i * 2) % entries.length];
      out.add(_makeTileSpelling('${lesson.id}_r2_spell_$i', e, courseId, rng));
    }

    // 5. Contextual Fill-in-the-Blank from authentic example sentences (2 items)
    var fbCount = 0;
    for (var i = 0; i < entries.length && fbCount < 2; i++) {
      if (_canMakeFillBlank(entries[i])) {
        out.add(_makeFillBlank('${lesson.id}_r2_fb_$fbCount', entries[i], targetPool, targetToFaMap, courseId, rng));
        fbCount++;
      }
    }
    while (fbCount < 2) {
      final e = entries[(fbCount + 5) % entries.length];
      out.add(_makeForwardMc('${lesson.id}_r2_f_$fbCount', e, faPool, courseId, rng));
      fbCount++;
    }

    // 6. Matching pairs for Wave 2
    if (entries.length - split >= 2) {
      out.add(
        MatchingPairsExercise(
          id: '${lesson.id}_r2_match_2',
          promptFa: 'جفت‌های بخش دوم را با سرعت کامل کن:',
          pairs: entries.sublist(split).map((e) => (e.word, e.meaningFa)).toList(growable: false),
          grammarTipFa: 'مرور نهایی همه واژه‌های درس',
        ),
      );
    }

    // 7. Interleave 2 weak/due words
    _appendWeakReviews(
      out: out,
      lessonId: '${lesson.id}_r2',
      weakCandidates: weakCandidates.take(2).toList(),
      faPool: faPool,
      courseId: courseId,
      rng: rng,
    );

    return out;
  }

  // ---------------------------------------------------------------------------
  // ROUND 3: Sentence Word Bank + Fill-Blank + Guided Typing + Listening (13–15 ex)
  // ---------------------------------------------------------------------------
  static List<Exercise> _buildRound3({
    required LessonItem lesson,
    required List<CefrVocabEntry> entries,
    required List<String> faPool,
    required List<String> targetPool,
    required Map<String, String> targetToFaMap,
    required List<WeakWordCandidate> weakCandidates,
    required String courseId,
    required Random rng,
  }) {
    final out = <Exercise>[];

    // 1. Sentence Word Bank from authentic examples (or multi-word phrase bank) (3 items)
    for (var i = 0; i < 3; i++) {
      final e = entries[i % entries.length];
      out.add(_makeSentenceOrSpellingBank('${lesson.id}_r3_wb_$i', e, targetPool, courseId, rng));
    }

    // 2. Contextual Fill-Blank (3 items)
    var fbCount = 0;
    for (var i = 0; i < entries.length && fbCount < 3; i++) {
      if (_canMakeFillBlank(entries[i])) {
        out.add(_makeFillBlank('${lesson.id}_r3_fb_$fbCount', entries[i], targetPool, targetToFaMap, courseId, rng));
        fbCount++;
      }
    }
    while (fbCount < 3) {
      out.add(_makeReverseMc('${lesson.id}_r3_revfb_$fbCount', entries[(fbCount + 3) % entries.length], targetPool, targetToFaMap, courseId, rng));
      fbCount++;
    }

    // 3. Guided Typing with masked hint (3 items)
    for (var i = 0; i < 3; i++) {
      final e = entries[(i + 2) % entries.length];
      out.add(_makeTyping('${lesson.id}_r3_type_$i', e, guidedHint: true, courseId: courseId));
    }

    // 4. Listening (2 items) + Reverse MC (2 items)
    out.add(_makeListening('${lesson.id}_r3_lis_0', entries[entries.length > 5 ? 5 : 0], faPool, courseId, rng));
    out.add(_makeListening('${lesson.id}_r3_lis_1', entries[entries.length > 6 ? 6 : entries.length - 1], faPool, courseId, rng));
    out.add(_makeReverseMc('${lesson.id}_r3_rev_0', entries[entries.length > 4 ? 4 : 0], targetPool, targetToFaMap, courseId, rng));
    out.add(_makeReverseMc('${lesson.id}_r3_rev_1', entries.last, targetPool, targetToFaMap, courseId, rng));

    // 5. Interleave 2 weak/due words
    _appendWeakReviews(
      out: out,
      lessonId: '${lesson.id}_r3',
      weakCandidates: weakCandidates.take(2).toList(),
      faPool: faPool,
      courseId: courseId,
      rng: rng,
    );

    return out;
  }

  // ---------------------------------------------------------------------------
  // ROUND 4: Golden Challenge 🏆 — Unassisted Typing + Hard Listening + Speaking (13–15 ex)
  // ---------------------------------------------------------------------------
  static List<Exercise> _buildRound4Golden({
    required LessonItem lesson,
    required List<CefrVocabEntry> entries,
    required List<String> faPool,
    required List<String> targetPool,
    required Map<String, String> targetToFaMap,
    required List<WeakWordCandidate> weakCandidates,
    required String courseId,
    required Random rng,
  }) {
    final out = <Exercise>[];

    // 1. Unassisted Typing — NO hints (4 items)
    for (var i = 0; i < 4; i++) {
      final e = entries[i % entries.length];
      out.add(_makeTyping('${lesson.id}_r4_type_$i', e, guidedHint: false, courseId: courseId));
    }

    // 2. Listening (3 items)
    for (var i = 0; i < 3; i++) {
      final e = entries[(i + 4) % entries.length];
      out.add(_makeListening('${lesson.id}_r4_lis_$i', e, faPool, courseId, rng));
    }

    // 3. Reverse MC (3 items)
    for (var i = 0; i < 3; i++) {
      final e = entries[(i + 1) % entries.length];
      out.add(_makeReverseMc('${lesson.id}_r4_rev_$i', e, targetPool, targetToFaMap, courseId, rng));
    }

    // 4. Speaking mastery (2 items)
    for (var i = 0; i < 2; i++) {
      final e = entries[(i * 3) % entries.length];
      out.add(_makeSpeaking('${lesson.id}_r4_spk_$i', e));
    }

    // 5. Interleave 2–3 weak/due words
    _appendWeakReviews(
      out: out,
      lessonId: '${lesson.id}_r4',
      weakCandidates: weakCandidates.take(3).toList(),
      faPool: faPool,
      courseId: courseId,
      rng: rng,
    );

    return out;
  }

  // ---------------------------------------------------------------------------
  // UNIT MASTERY REVIEW (Lesson 6 🏆 — spans all ~40 words of the unit, 14–16 ex)
  // ---------------------------------------------------------------------------
  static List<Exercise> _buildMasteryReviewSession({
    required LessonItem lesson,
    required List<CefrVocabEntry> unitEntries,
    required List<String> faPool,
    required List<String> targetPool,
    required Map<String, String> targetToFaMap,
    required List<WeakWordCandidate> weakCandidates,
    required String courseId,
    required Random rng,
  }) {
    final shuffled = List<CefrVocabEntry>.from(unitEntries)..shuffle(rng);
    final sample = shuffled.take(12).toList();
    final out = <Exercise>[];

    // 2 Matching Pairs (8 words)
    if (sample.length >= 4) {
      out.add(
        MatchingPairsExercise(
          id: '${lesson.id}_m_match_1',
          promptFa: 'آزمون پایان یونیت: هر کلمه رو به معنیش وصل کن',
          pairs: sample.take(4).map((e) => (e.word, e.meaningFa)).toList(growable: false),
          grammarTipFa: 'مرور ترکیبی از کل یونیت',
        ),
      );
    }

    // 3 Listening
    for (var i = 0; i < 3 && i < sample.length; i++) {
      out.add(_makeListening('${lesson.id}_m_lis_$i', sample[(i + 4) % sample.length], faPool, courseId, rng));
    }

    // 3 Reverse MC
    for (var i = 0; i < 3 && i < sample.length; i++) {
      out.add(_makeReverseMc('${lesson.id}_m_rev_$i', sample[(i + 1) % sample.length], targetPool, targetToFaMap, courseId, rng));
    }

    // 2 Fill Blank (or Forward MC fallback)
    var fb = 0;
    for (final e in sample) {
      if (fb >= 2) break;
      if (_canMakeFillBlank(e)) {
        out.add(_makeFillBlank('${lesson.id}_m_fb_$fb', e, targetPool, targetToFaMap, courseId, rng));
        fb++;
      }
    }
    while (fb < 2) {
      out.add(_makeForwardMc('${lesson.id}_m_f_$fb', sample[(fb + 2) % sample.length], faPool, courseId, rng));
      fb++;
    }

    // 2 Guided Typing + 1 Word Bank + 1 Speaking
    out.add(_makeTyping('${lesson.id}_m_type_0', sample[0], guidedHint: true, courseId: courseId));
    if (sample.length > 1) {
      out.add(_makeTyping('${lesson.id}_m_type_1', sample[1], guidedHint: true, courseId: courseId));
    }
    out.add(_makeSentenceOrSpellingBank('${lesson.id}_m_wb_0', sample.last, targetPool, courseId, rng));
    final line = sample.firstWhere(
      (e) => e.exampleTarget.trim().isNotEmpty && e.exampleFa.trim().isNotEmpty &&
          e.exampleTarget.length <= 72 && e.exampleTarget.toLowerCase().contains(e.word.toLowerCase()),
      orElse: () => sample.first,
    );
    final id = '${lesson.id}_m_spk_0';
    out.add(line.exampleTarget.trim().isEmpty || line.exampleFa.trim().isEmpty || line.exampleTarget.length > 72
        ? _makeSpeaking(id, line)
        : SpeakingExercise(id: id, promptFa: 'جمله را با صدای بلند بخوان',
            targetText: line.exampleTarget, meaningFa: line.exampleFa, grammarTipFa: _buildTip(line)));

    // 2 Weak-word reviews
    _appendWeakReviews(
      out: out,
      lessonId: '${lesson.id}_m',
      weakCandidates: weakCandidates.take(2).toList(),
      faPool: faPool,
      courseId: courseId,
      rng: rng,
    );

    return out;
  }

  // ---------------------------------------------------------------------------
  // EXERCISE FACTORIES
  // ---------------------------------------------------------------------------
  static VocabIntroExercise _makeIntro(String id, CefrVocabEntry e, int num, int total) {
    final tipParts = <String>[];
    if (e.posFa.isNotEmpty) tipParts.add('نقش: ${e.posFa}');
    if (e.pronunciationFa.isNotEmpty) tipParts.add('تلفظ: ${e.pronunciationFa}');
    if (e.exampleTarget.isNotEmpty) {
      tipParts.add('مثال: ${e.exampleTarget}${e.exampleFa.isNotEmpty ? ' — ${e.exampleFa}' : ''}');
    }
    final visual = VisualConceptCatalog.match(
      targetText: e.word,
      meaningFa: e.meaningFa,
    );
    return VocabIntroExercise(
      id: id,
      promptFa: 'کلمه جدید رو ببین و به تلفظش گوش بده:',
      targetText: e.word,
      meaningFa: e.meaningFa,
      grammarTipFa: tipParts.join('\n'),
      indexLabelFa: 'واژه $num از $total',
      visualConceptKey: visual?.name,
    );
  }

  static MultipleChoiceExercise _makeForwardMc(
    String id,
    CefrVocabEntry e,
    List<String> faPool,
    String courseId,
    Random rng,
  ) {
    return MultipleChoiceExercise(
      id: id,
      promptFa: 'معنی درست این واژه کدام است؟',
      targetText: e.word,
      options: _pickOptions(
        e.meaningFa,
        faPool,
        rng,
        isPersianOptions: true,
        courseId: courseId,
      ),
      correctAnswer: e.meaningFa,
      grammarTipFa: _buildTip(e),
      speakTarget: true,
      isReverseFaToEn: false,
    );
  }

  static MultipleChoiceExercise _makeReverseMc(
    String id,
    CefrVocabEntry e,
    List<String> targetPool,
    Map<String, String> targetToFaMap,
    String courseId,
    Random rng,
  ) {
    return MultipleChoiceExercise(
      id: id,
      promptFa: 'کدام واژه به معنی زیر است؟',
      targetText: e.meaningFa,
      options: _pickOptions(
        e.word,
        targetPool,
        rng,
        isPersianOptions: false,
        courseId: courseId,
        targetToFaMap: targetToFaMap,
      ),
      correctAnswer: e.word,
      grammarTipFa: _buildTip(e),
      speakTarget: false,
      isReverseFaToEn: true,
    );
  }

  static ListeningExercise _makeListening(
    String id,
    CefrVocabEntry e,
    List<String> faPool,
    String courseId,
    Random rng,
  ) {
    return ListeningExercise(
      id: id,
      promptFa: 'گوش بده و معنی درست را انتخاب کن:',
      targetText: e.word,
      options: _pickOptions(
        e.meaningFa,
        faPool,
        rng,
        isPersianOptions: true,
        courseId: courseId,
      ),
      correctAnswer: e.meaningFa,
      grammarTipFa: _buildTip(e),
    );
  }

  static bool _canMakeFillBlank(CefrVocabEntry e) {
    final ex = e.exampleTarget.trim();
    final w = e.word.trim();
    if (ex.isEmpty || w.isEmpty || ex.length <= w.length + 4) return false;
    return ex.toLowerCase().contains(w.toLowerCase());
  }

  static FillBlankExercise _makeFillBlank(
    String id,
    CefrVocabEntry e,
    List<String> targetPool,
    Map<String, String> targetToFaMap,
    String courseId,
    Random rng,
  ) {
    final ex = e.exampleTarget.trim();
    final w = e.word.trim();
    final idx = ex.toLowerCase().indexOf(w.toLowerCase());
    final matched = idx >= 0 ? ex.substring(idx, idx + w.length) : w;
    final blanked = idx >= 0
        ? '${ex.substring(0, idx)}___${ex.substring(idx + w.length)}'
        : '$ex ___';
    final visual = VisualConceptCatalog.matchForBlank(
      correctAnswer: matched,
      sentenceWithBlank: blanked,
      translationFa: e.exampleFa.isNotEmpty ? e.exampleFa : e.meaningFa,
    );
    return FillBlankExercise(
      id: id,
      promptFa: 'جای خالی جمله را با واژه مناسب کامل کن:',
      sentenceWithBlank: blanked,
      translationFa: e.exampleFa.isNotEmpty ? e.exampleFa : e.meaningFa,
      options: _pickOptions(
        matched,
        targetPool,
        rng,
        isPersianOptions: false,
        courseId: courseId,
        targetToFaMap: targetToFaMap,
      ),
      correctAnswer: matched,
      grammarTipFa: _buildTip(e),
      visualConceptKey: visual?.name,
    );
  }

  static WordBankExercise _makeTileSpelling(
    String id,
    CefrVocabEntry e,
    String courseId,
    Random rng,
  ) {
    final target = e.word.trim();
    final tokens = _splitIntoTiles(target, courseId);
    final distractors = _buildTileDistractors(tokens, courseId, rng);
    return WordBankExercise(
      id: id,
      promptFa: 'حروف درست «${e.meaningFa}» رو کنار هم بچین:',
      targetText: e.meaningFa,
      orderedTokens: tokens,
      distractors: distractors,
      grammarTipFa: _buildTip(e),
      isLetterSpelling: !target.contains(' '),
    );
  }

  static WordBankExercise _makeSentenceOrSpellingBank(
    String id,
    CefrVocabEntry e,
    List<String> targetPool,
    String courseId,
    Random rng,
  ) {
    final ex = e.exampleTarget.trim();
    if (courseId != 'zh' && ex.isNotEmpty) {
      final words = ex.split(RegExp(r'\s+')).where((t) => t.isNotEmpty).toList();
      if (words.length >= 3 && words.length <= 8) {
        final dist = <String>[];
        for (var tries = 0; tries < 20 && dist.length < 2; tries++) {
          final cand = targetPool[rng.nextInt(targetPool.length)].split(' ').first.trim();
          if (cand.isNotEmpty && !words.contains(cand) && !dist.contains(cand)) {
            dist.add(cand);
          }
        }
        final isListening = ex.isNotEmpty && rng.nextBool();
        return WordBankExercise(
          id: id,
          promptFa: isListening
              ? 'گوش بده و جمله‌ای که می‌شنوی رو بساز:'
              : 'جمله زیر را با واژه‌ها بساز:',
          targetText: isListening
              ? ex
              : (e.exampleFa.isNotEmpty ? e.exampleFa : e.meaningFa),
          orderedTokens: words,
          distractors: dist,
          grammarTipFa: _buildTip(e),
          isLetterSpelling: false,
          isListeningWordBank: isListening,
        );
      }
    }
    return _makeTileSpelling(id, e, courseId, rng);
  }

  static TypeTranslationExercise _makeTyping(
    String id,
    CefrVocabEntry e, {
    required bool guidedHint,
    required String courseId,
  }) {
    final clean = e.word.trim();
    final hint = guidedHint ? _buildMaskedHint(clean) : '';
    return TypeTranslationExercise(
      id: id,
      promptFa: guidedHint
          ? 'معادل این واژه را با کمک راهنما بنویس:'
          : 'این بار بدون راهنما معادلش رو بنویس:',
      targetText: e.meaningFa,
      acceptedAnswers: [clean],
      hintFa: hint,
      grammarTipFa: _buildTip(e),
    );
  }

  static SpeakingExercise _makeSpeaking(String id, CefrVocabEntry e) {
    return SpeakingExercise(
      id: id,
      promptFa: 'با صدای بلند تلفظ کن:',
      targetText: e.word,
      meaningFa: e.meaningFa,
      grammarTipFa: _buildTip(e),
    );
  }

  static void _appendWeakReviews({
    required List<Exercise> out,
    required String lessonId,
    required List<WeakWordCandidate> weakCandidates,
    required List<String> faPool,
    required String courseId,
    required Random rng,
  }) {
    for (var i = 0; i < weakCandidates.length; i++) {
      final w = weakCandidates[i];
      if (!DistractorQualityFilter.isCleanOptionText(w.targetWord) ||
          !DistractorQualityFilter.isCleanOptionText(w.meaningFa)) {
        continue;
      }
      out.add(
        MultipleChoiceExercise(
          id: '${lessonId}_weak_$i',
          promptFa: 'مرور هوشمند 🧠 یادت میاد معنی این کلمه چیه؟',
          targetText: w.targetWord,
          options: _pickOptions(
            w.meaningFa,
            faPool,
            rng,
            isPersianOptions: true,
            courseId: courseId,
          ),
          correctAnswer: w.meaningFa,
          grammarTipFa: w.grammarTipFa,
          speakTarget: true,
          isReverseFaToEn: false,
          isPreviousMistake: true,
        ),
      );
    }
  }

  static ImageSelectExercise? _makeImageSelect(
    String id,
    List<CefrVocabEntry> entries,
    String courseId,
    Random rng,
  ) {
    final matched = <(CefrVocabEntry entry, VisualConceptId concept)>[];
    for (final e in entries) {
      final c = VisualConceptCatalog.match(targetText: e.word, meaningFa: e.meaningFa);
      if (c != null) matched.add((e, c));
    }
    if (matched.isEmpty) return null;

    final picked = matched[rng.nextInt(matched.length)];
    final correctConcept = picked.$2;
    final distractors = VisualConceptCatalog.distractorConceptsFor(
      correct: correctConcept,
      preferredPool: matched.map((m) => m.$2).toList(growable: false),
      count: 3,
      seed: id.hashCode + courseId.hashCode,
    );

    final options = <ImageChoiceOption>[
      ImageChoiceOption(
        conceptKey: correctConcept.name,
        labelTarget: picked.$1.word,
        labelFa: picked.$1.meaningFa,
      ),
      for (final d in distractors)
        ImageChoiceOption(
          conceptKey: d.name,
          labelTarget: '',
          labelFa: d.defaultLabelFa,
        ),
    ]..shuffle(rng);

    return ImageSelectExercise(
      id: id,
      promptFa: 'کدام تصویر این واژه را نشان می‌دهد؟',
      targetText: picked.$1.word,
      correctConceptKey: correctConcept.name,
      options: options,
      grammarTipFa: _buildTip(picked.$1),
    );
  }

  static ChatCompleteExercise _makeChatComplete(
    String id,
    String courseId,
    Random rng,
    List<CefrVocabEntry> entries,
  ) {
    final words = entries.toList()..shuffle(rng);
    final first = words.first;
    final second = words.firstWhere(
      (e) => e.word.toLowerCase() != first.word.toLowerCase() && e.meaningFa != first.meaningFa,
      orElse: () => first,
    );
    final single = first == second;
    const connectors = {'en': 'or', 'fr': 'ou', 'de': 'oder', 'es': 'o', 'tr': 'yoksa',
      'ru': 'или', 'ar': 'أم', 'zh': '还是', 'hy': 'թե'};
    const yes = {'en': 'Yes', 'fr': 'Oui', 'de': 'Ja', 'es': 'Sí', 'tr': 'Evet',
      'ru': 'Да', 'ar': 'نعم', 'zh': '是', 'hy': 'Այո'};
    const no = {'en': 'No', 'fr': 'Non', 'de': 'Nein', 'es': 'No', 'tr': 'Hayır',
      'ru': 'Нет', 'ar': 'لا', 'zh': '不是', 'hy': 'Ոչ'};
    final pick = rng.nextBool() ? first : second;
    final sep = courseId == 'zh' ? '' : ' ';
    final query = single ? first.word :
        '${first.word}$sep${connectors[courseId] ?? 'or'}$sep${second.word}';
    final answer = single ? (yes[courseId] ?? 'Yes') : pick.word;
    final options = single ? [answer, no[courseId] ?? 'No'] : [first.word, second.word];
    options.shuffle(rng);
    return ChatCompleteExercise(
      id: id,
      promptFa: single ? 'پاسخ مثبت بده' : 'در جواب «${pick.meaningFa}» را انتخاب کن',
      speakerLineTarget: courseId == 'es' ? '¿$query?' :
          courseId == 'zh' ? '$query？' : courseId == 'ar' ? '$query؟' : '$query?',
      speakerLineFa: single ? '${first.meaningFa}؟' : '${first.meaningFa} یا ${second.meaningFa}؟',
      options: options,
      correctAnswer: answer,
      grammarTipFa: _buildTip(pick),
      speakerAvatarSeed: 1 + rng.nextInt(5),
    );
  }

  static String _buildTip(CefrVocabEntry e) {
    final parts = <String>[];
    if (e.pronunciationFa.isNotEmpty) parts.add('تلفظ: ${e.pronunciationFa}');
    if (e.exampleTarget.isNotEmpty) {
      parts.add('${e.exampleTarget}${e.exampleFa.isNotEmpty ? ' (${e.exampleFa})' : ''}');
    }
    return parts.join(' · ');
  }

  static List<String> _buildPersianPool(List<CefrVocabEntry> pool) {
    final seen = <String>{};
    final out = <String>[];
    for (final e in pool) {
      final m = e.meaningFa.trim();
      if (DistractorQualityFilter.isCleanOptionText(m) && seen.add(m)) out.add(m);
    }
    return out;
  }

  static List<String> _buildTargetPool(List<CefrVocabEntry> pool) {
    final seen = <String>{};
    final out = <String>[];
    for (final e in pool) {
      final w = e.word.trim();
      if (DistractorQualityFilter.isCleanOptionText(w) && seen.add(w)) out.add(w);
    }
    return out;
  }

  static Map<String, String> _buildTargetToFaMap(List<CefrVocabEntry> pool) {
    final map = <String, String>{};
    for (final e in pool) {
      final w = e.word.trim();
      final m = e.meaningFa.trim();
      if (DistractorQualityFilter.isCleanOptionText(w) &&
          DistractorQualityFilter.isCleanOptionText(m)) {
        map.putIfAbsent(DistractorQualityFilter.normalizeTargetCore(w), () => m);
        map.putIfAbsent(w.toLowerCase(), () => m);
      }
    }
    return map;
  }

  static List<String> _pickOptions(
    String correct,
    List<String> pool,
    Random rng, {
    required bool isPersianOptions,
    required String courseId,
    Map<String, String>? targetToFaMap,
  }) {
    final seed = rng.nextInt(1 << 20);
    return DistractorQualityFilter.pickCleanOptions(
      correct: correct,
      candidates: pool,
      seed: seed,
      isPersianOptions: isPersianOptions,
      courseId: courseId,
      targetToFaMap: targetToFaMap,
    );
  }

  static List<String> _splitIntoTiles(String target, String courseId) {
    if (target.contains(' ')) {
      final words = target.split(RegExp(r'\s+')).where((s) => s.isNotEmpty).toList();
      if (words.length >= 2) return words;
    }
    final runes = target.runes.map((r) => String.fromCharCode(r)).toList();
    if (courseId == 'zh' || runes.length <= 6) {
      return runes;
    }
    // Chunk longer words into readable 2-character syllables so tiles stay compact
    final chunks = <String>[];
    for (var i = 0; i < runes.length; i += 2) {
      final end = (i + 2).clamp(0, runes.length);
      chunks.add(runes.sublist(i, end).join());
    }
    return chunks;
  }

  static List<String> _buildTileDistractors(List<String> tokens, String courseId, Random rng) {
    const pools = <String, List<String>>{
      'ru': ['а', 'о', 'е', 'н', 'т', 'р', 'с'],
      'hy': ['ա', 'ե', 'ն', 'ր', 'ս', 'տ', 'կ'],
      'ar': ['ا', 'ل', 'م', 'ن', 'ر', 'ب', 'ت'],
      'zh': ['的', '一', '是', '不', '了', '人', '在'],
      'default': ['a', 'e', 'i', 'n', 'r', 's', 't'],
    };
    final alphabet = pools[courseId] ?? pools['default']!;
    final out = <String>[];
    for (var i = 0; i < alphabet.length && out.length < 2; i++) {
      final cand = alphabet[(rng.nextInt(alphabet.length) + i) % alphabet.length];
      if (!tokens.contains(cand) && !out.contains(cand)) {
        out.add(cand);
      }
    }
    return out;
  }

  static String _buildMaskedHint(String target) {
    final runes = target.runes.map((r) => String.fromCharCode(r)).toList();
    if (runes.length <= 2) return 'تعداد حرف: ${runes.length}';
    final buf = StringBuffer();
    for (var i = 0; i < runes.length; i++) {
      final ch = runes[i];
      if (i == 0 || i == runes.length - 1 || ch == ' ') {
        buf.write(ch);
      } else {
        buf.write('_');
      }
    }
    return 'راهنما: ${buf.toString()}';
  }
}
