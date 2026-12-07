import 'dart:async';
import 'dart:math';
import 'package:flutter/foundation.dart';
import '../data/curriculum/cefr_vocab_bank_repository.dart';
import '../data/curriculum/curriculum_progression.dart';
import '../data/curriculum/curriculum_repository.dart';
import '../data/curriculum/dynamic_session_engine.dart';
import '../data/curriculum/dynamic_vocab_path_builder.dart';
import '../data/curriculum/exponential_review_engine.dart';
import '../data/curriculum/lesson_round_engine.dart';
import '../data/curriculum/persian_pronunciation_engine.dart';
import '../data/local/app_preferences.dart';
import '../data/local/poland_entities.dart';
import '../data/models/models.dart';
import '../data/poland_repository.dart';
import '../data/remote/ai_repository.dart';
import '../system/audio_feedback_manager.dart';
import '../system/dynamic_icon_manager.dart';
import '../system/google_sign_in_manager.dart';
import '../utils/answer_normalizer.dart';

class AnswerFeedback {
  final bool isCorrect;
  final String correctAnswer;
  final String userAnswer;
  final String grammarTipFa;
  final String? aiExplanation;
  final bool isLoadingAi;

  const AnswerFeedback({
    required this.isCorrect,
    required this.correctAnswer,
    required this.userAnswer,
    required this.grammarTipFa,
    this.aiExplanation,
    this.isLoadingAi = false,
  });

  AnswerFeedback copyWith({
    String? aiExplanation,
    bool? isLoadingAi,
  }) =>
      AnswerFeedback(
        isCorrect: isCorrect,
        correctAnswer: correctAnswer,
        userAnswer: userAnswer,
        grammarTipFa: grammarTipFa,
        aiExplanation: aiExplanation ?? this.aiExplanation,
        isLoadingAi: isLoadingAi ?? this.isLoadingAi,
      );
}

class ActiveLessonSession {
  final String titleFa;
  final String subtitleFa;
  final String courseId;
  final String ttsLanguageTag;
  final String? lessonId;
  final String? unitIdForTimedBoss;
  final String? jumpTargetLessonId;
  final bool isHeartRecovery;
  final bool isMistakeReview;
  final int roundNumber;
  final List<Exercise> exercises;
  final int currentIndex;
  final int correctCount;
  final int wrongCount;
  final int? timedSecondsLeft;
  final int? timedTotalSeconds;
  final AnswerFeedback? feedback;
  final bool outOfHearts;
  final bool timedOut;
  final LessonFinishOutcome? finishOutcome;
  final int victoryPoseSeed;
  final String? dynamicLevelCode;
  final List<CefrVocabEntry> dynamicVocabEntries;

  const ActiveLessonSession({
    required this.titleFa,
    required this.subtitleFa,
    required this.courseId,
    required this.ttsLanguageTag,
    this.lessonId,
    this.unitIdForTimedBoss,
    this.jumpTargetLessonId,
    this.isHeartRecovery = false,
    this.isMistakeReview = false,
    this.roundNumber = 1,
    required this.exercises,
    this.currentIndex = 0,
    this.correctCount = 0,
    this.wrongCount = 0,
    this.timedSecondsLeft,
    this.timedTotalSeconds,
    this.feedback,
    this.outOfHearts = false,
    this.timedOut = false,
    this.finishOutcome,
    this.victoryPoseSeed = 0,
    this.dynamicLevelCode,
    this.dynamicVocabEntries = const [],
  });

  Exercise? get currentExercise =>
      (currentIndex >= 0 && currentIndex < exercises.length) ? exercises[currentIndex] : null;

  double get progress => exercises.isEmpty ? 0.0 : currentIndex / exercises.length;

  ActiveLessonSession copyWith({
    int? currentIndex,
    int? correctCount,
    int? wrongCount,
    int? timedSecondsLeft,
    AnswerFeedback? feedback,
    bool clearFeedback = false,
    bool? outOfHearts,
    bool? timedOut,
    LessonFinishOutcome? finishOutcome,
  }) {
    return ActiveLessonSession(
      titleFa: titleFa,
      subtitleFa: subtitleFa,
      courseId: courseId,
      ttsLanguageTag: ttsLanguageTag,
      lessonId: lessonId,
      unitIdForTimedBoss: unitIdForTimedBoss,
      jumpTargetLessonId: jumpTargetLessonId,
      isHeartRecovery: isHeartRecovery,
      isMistakeReview: isMistakeReview,
      roundNumber: roundNumber,
      exercises: exercises,
      currentIndex: currentIndex ?? this.currentIndex,
      correctCount: correctCount ?? this.correctCount,
      wrongCount: wrongCount ?? this.wrongCount,
      timedSecondsLeft: timedSecondsLeft ?? this.timedSecondsLeft,
      timedTotalSeconds: timedTotalSeconds ?? this.timedTotalSeconds,
      feedback: clearFeedback ? null : (feedback ?? this.feedback),
      outOfHearts: outOfHearts ?? this.outOfHearts,
      timedOut: timedOut ?? this.timedOut,
      finishOutcome: finishOutcome ?? this.finishOutcome,
      victoryPoseSeed: victoryPoseSeed,
      dynamicLevelCode: dynamicLevelCode,
      dynamicVocabEntries: dynamicVocabEntries,
    );
  }
}

class PolandController extends ChangeNotifier {
  PolandController({
    PolandRepository? repository,
    AiRepository? aiRepository,
  })  : _repo = repository ?? PolandRepository(),
        _ai = aiRepository ?? AiRepository();

  final PolandRepository _repo;
  final AiRepository _ai;

  bool isReady = false;
  int selectedTab = 0;

  UserProfileEntity profile = const UserProfileEntity();
  Map<String, LessonProgressEntity> lessonProgress = const {};
  Map<String, UnitTimedChallengeEntity> timedChallenges = const {};
  List<MistakeEntity> mistakes = const [];
  List<DailyQuestEntity> dailyQuests = const [];
  List<SocialMemberEntity> socialMembers = const [];
  List<ReviewWordScheduleEntity> reviewSchedules = const [];
  AppSettingsSnapshot settings = const AppSettingsSnapshot();

  ActiveLessonSession? activeSession;
  String? goldenCelebrationTitle;
  String? snackbarMessage;
  String? downloadingLanguageCourseId;
  CourseLevel? downloadingLevel;
  bool isCourseSwitching = false;

  bool authBusy = false;
  String? authError;
  bool syncBusy = false;

  Timer? _countdownTimer;
  final Map<String, UnifiedLevelPath> _unifiedPaths = {};
  final Set<String> _loadingUnifiedKeys = {};

  LanguageCourse get activeCourse => CurriculumRepository.getCourse(profile.activeCourseId);

  static String _unifiedKey(String courseId, CourseLevel level) =>
      '${courseId.trim().toLowerCase()}_${level.badge.toLowerCase()}';

  static CourseLevel _courseLevelFromCode(String? code) {
    final lower = (code ?? '').trim().toLowerCase();
    for (final lvl in CourseLevel.values) {
      if (lvl.badge.toLowerCase() == lower) return lvl;
    }
    return CourseLevel.basic;
  }

  UnifiedLevelPath? unifiedPathFor(String courseId, CourseLevel level) =>
      _unifiedPaths[_unifiedKey(courseId, level)];

  bool isUnifiedPathLoading(String courseId, CourseLevel level) =>
      _loadingUnifiedKeys.contains(_unifiedKey(courseId, level));

  Map<String, int> get completionCounts =>
      lessonProgress.map((k, v) => MapEntry(k, v.completions));

  List<MistakeEntity> get activeCourseMistakes =>
      mistakes.where((m) => m.courseId == profile.activeCourseId).toList();

  int get todayEpochDay => AppPreferences.currentEpochDay();

  List<LanguageReviewSummary> get languageReviewSummaries =>
      ExponentialReviewEngine.buildLanguageSummaries(
        reviewSchedules,
        todayEpochDay: todayEpochDay,
      );

  List<ReviewWordScheduleEntity> reviewSchedulesForCourse(String courseId) =>
      reviewSchedules.where((w) => w.courseId == courseId).toList();

  List<ReviewWordScheduleEntity> dueReviewWordsForCourse(String courseId) =>
      ExponentialReviewEngine.getDueWords(
        reviewSchedules,
        courseId: courseId,
        todayEpochDay: todayEpochDay,
      );

  LeagueTier get currentLeagueTier => LeagueTier.fromWeeklyXp(profile.weeklyXp);

  bool get shouldShowAuthOnboarding => !settings.onboardingDone && !settings.isSignedIn;

  bool get canUseFreeHeartRecoveryToday => _repo.canUseFreeHeartRecoveryToday(profile);

  String get activeAccountKey =>
      settings.isSignedIn && settings.remoteUserId.isNotEmpty ? settings.remoteUserId : 'guest';

  Future<void> init() async {
    // Duolingo-style lightweight startup:
    // 1. Load tiny 7 KB manifest + pronunciation rules + local user snapshot first.
    await Future.wait([
      CurriculumRepository.ensureManifestLoaded(),
      PersianPronunciationEngine.ensureLoaded(),
      _reloadSnapshot(),
    ]);
    // 2. Load ONLY the active language shard (~1 MB instead of all 9 languages).
    await CurriculumRepository.ensureCourseLoaded(profile.activeCourseId);

    AudioFeedbackManager.instance.soundEffectsEnabled = settings.soundEffectsEnabled;
    AudioFeedbackManager.instance.autoSpeechEnabled = settings.autoSpeechEnabled;
    unawaited(AudioFeedbackManager.instance.refreshGlobalCacheStat());
    unawaited(DynamicIconManager.syncIconForInactivity());
    isReady = true;
    notifyListeners();
    if (!shouldShowAuthOnboarding) {
      unawaited(ensureActiveLanguagePackReady());
    }
  }

  /// Lazily loads the CEFR vocabulary shard for `(course, level)` and builds
  /// the unified learning path (Core Grammar + Auto-Generated CEFR Vocab units),
  /// then silently prefetches audio for ONLY the current + next 2 lessons.
  Future<UnifiedLevelPath> ensureUnifiedLevelPath(
    CourseLevel level, {
    String? courseId,
  }) async {
    final cid = (courseId ?? profile.activeCourseId).trim().toLowerCase();
    await CurriculumRepository.ensureCourseLoaded(cid);
    final course = CurriculumRepository.getCourse(cid);
    final section = course.sections.firstWhere(
      (s) => s.level == level,
      orElse: () => course.sections.first,
    );
    final key = _unifiedKey(cid, section.level);
    final cached = _unifiedPaths[key];
    if (cached != null) {
      _prefetchDefaultWindowForPath(course, cached);
      return cached;
    }

    if (_loadingUnifiedKeys.contains(key)) {
      return DynamicVocabPathBuilder.build(
        courseId: cid,
        section: section,
        levelEntries: const [],
      );
    }

    _loadingUnifiedKeys.add(key);
    notifyListeners();
    try {
      List<CefrVocabEntry> entries = const [];
      try {
        entries = await CefrVocabBankRepository.loadLevelVocab(cid, section.level);
      } catch (_) {
        entries = const [];
      }
      final built = DynamicVocabPathBuilder.build(
        courseId: cid,
        section: section,
        levelEntries: entries,
      );
      _unifiedPaths[key] = built;
      _prefetchDefaultWindowForPath(course, built);
      return built;
    } finally {
      _loadingUnifiedKeys.remove(key);
      notifyListeners();
    }
  }

  void _prefetchDefaultWindowForPath(LanguageCourse course, UnifiedLevelPath path) {
    if (AudioFeedbackManager.disableNativeAudioForTest) return;
    final counts = completionCounts;
    // Pick first unlocked incomplete lesson, or the very first lesson in the path
    LessonItem? focusLesson;
    for (var ui = 0; ui < path.allUnits.length; ui++) {
      final unit = path.allUnits[ui];
      if (!CurriculumProgression.isUnitUnlockedInList(path.allUnits, ui, counts)) {
        continue;
      }
      for (var li = 0; li < unit.lessons.length; li++) {
        final lesson = unit.lessons[li];
        if ((counts[lesson.id] ?? 0) == 0) {
          focusLesson = lesson;
          break;
        }
      }
      if (focusLesson != null) break;
    }
    if (focusLesson == null) {
      for (final u in path.allUnits) {
        if (u.lessons.isNotEmpty) {
          focusLesson = u.lessons.first;
          break;
        }
      }
    }
    if (focusLesson == null) return;

    final window = path.rollingWindowFromLesson(focusLesson.id, lookahead: 2);
    unawaited(
      AudioFeedbackManager.instance.prefetchRollingLessons(
        course: course,
        windowLessons: window,
        unifiedPath: path,
      ),
    );
  }

  /// Triggers silent rolling prefetch for `[lessonId, next1, next2]` in the given level.
  void prefetchWindowAroundLesson({
    required CourseLevel level,
    required String lessonId,
  }) {
    if (AudioFeedbackManager.disableNativeAudioForTest) return;
    final course = activeCourse;
    final path = unifiedPathFor(course.id, level);
    if (path == null) return;
    final window = path.rollingWindowFromLesson(lessonId, lookahead: 2);
    if (window.isEmpty) return;
    unawaited(
      AudioFeedbackManager.instance.prefetchRollingLessons(
        course: course,
        windowLessons: window,
        unifiedPath: path,
      ),
    );
  }

  /// Duolingo-style non-blocking background preparation:
  /// Never blocks the learner with a full-level download screen — loads the
  /// unified CEFR path and silently prefetches ONLY the next 3 lessons' audio.
  Future<void> ensureActiveLanguagePackReady({CourseLevel? level}) async {
    final targetLevel = level ?? _defaultActiveLevelFor(activeCourse);
    await ensureUnifiedLevelPath(targetLevel);
  }

  Future<void> ensureLevelAudioPackReady(CourseLevel level) =>
      ensureActiveLanguagePackReady(level: level);

  CourseLevel _defaultActiveLevelFor(LanguageCourse course) {
    final idx = CurriculumProgression.highestUnlockedSectionIndex(course, completionCounts);
    if (idx >= 0 && idx < course.sections.length) {
      return course.sections[idx].level;
    }
    return CourseLevel.basic;
  }

  void dismissLanguageDownloadOverlay() {
    if (downloadingLanguageCourseId == null && downloadingLevel == null) return;
    downloadingLanguageCourseId = null;
    downloadingLevel = null;
    notifyListeners();
  }

  void retryLanguageDownload() {
    unawaited(ensureActiveLanguagePackReady(level: downloadingLevel));
  }

  Future<void> clearAudioCache() async {
    await AudioFeedbackManager.instance.clearAllAudioCache();
    showBanner('حافظه صداها خالی شد ✨');
    notifyListeners();
  }

  Future<void> _reloadSnapshot() async {
    final snap = await _repo.loadSnapshot();
    profile = snap.profile;
    lessonProgress = snap.lessonProgress;
    timedChallenges = snap.timedChallenges;
    mistakes = snap.mistakes;
    dailyQuests = snap.dailyQuests;
    socialMembers = snap.socialMembers;
    reviewSchedules = snap.reviewSchedules;
    settings = snap.settings;
  }

  void selectTab(int index) {
    if (selectedTab == index) return;
    selectedTab = index.clamp(0, 4);
    notifyListeners();
  }

  void showBanner(String msg) {
    snackbarMessage = msg;
    notifyListeners();
  }

  void consumeBanner() {
    snackbarMessage = null;
  }

  Future<void> switchCourse(String courseId) async {
    isCourseSwitching = true;
    notifyListeners();
    try {
      await CurriculumRepository.ensureCourseLoaded(courseId);
      await _repo.switchCourse(courseId);
      await _reloadSnapshot();
      showBanner('دوره ${activeCourse.nameFa} انتخاب شد ${activeCourse.flagEmoji}');
      unawaited(ensureActiveLanguagePackReady());
    } finally {
      isCourseSwitching = false;
      notifyListeners();
    }
  }

  // =========================================================================
  // LESSON & CHALLENGE SESSIONS
  // =========================================================================
  void startLesson(LessonItem lesson, {CourseLevel? level}) {
    if (profile.hearts <= 0) {
      showBanner('جانت تموم شده! از تمرین رایگان یا فروشگاه بامبو جان بگیر ❤️');
      return;
    }
    final completions = lessonProgress[lesson.id]?.completions ?? 0;

    if (lesson.isDynamicVocab) {
      final targetLevel = level ?? _courseLevelFromCode(lesson.cefrLevelCode);
      final path = unifiedPathFor(activeCourse.id, targetLevel);
      if (path == null) {
        unawaited(ensureUnifiedLevelPath(targetLevel));
        showBanner('در حال آماده‌سازی واژگان این سطح، لطفاً لحظه‌ای صبر کن...');
        return;
      }
      final entries = path.entriesForLesson(lesson.id);
      if (entries.isEmpty) {
        showBanner('واژه‌ای برای این درس یافت نشد.');
        return;
      }
      final weakWords = DynamicSessionEngine.collectWeakCandidates(
        courseId: activeCourse.id,
        mistakes: activeCourseMistakes,
        dueReviews: dueReviewWordsForCourse(activeCourse.id),
        excludeTargetsLower: {for (final e in entries) e.word.trim().toLowerCase()},
        limit: 3,
      );
      final exercises = DynamicSessionEngine.buildDynamicVocabSession(
        lesson: lesson,
        lessonEntries: entries,
        levelPool: path.levelEntries,
        completionCount: completions,
        courseId: activeCourse.id,
        weakCandidates: weakWords,
      );
      prefetchWindowAroundLesson(level: targetLevel, lessonId: lesson.id);

      _startSession(
        ActiveLessonSession(
          titleFa: lesson.titleFa,
          subtitleFa: lesson.isUnitMasteryReview
              ? 'مرور جامع فصل · تثبیت واژگان'
              : LessonRoundEngine.roundLabelFa(completions),
          courseId: activeCourse.id,
          ttsLanguageTag: activeCourse.ttsLanguageTag,
          lessonId: lesson.id,
          roundNumber: (completions + 1).clamp(1, 4),
          exercises: exercises,
          victoryPoseSeed: Random().nextInt(1000),
          dynamicLevelCode: targetLevel.badge.toLowerCase(),
          dynamicVocabEntries: entries,
        ),
      );
      return;
    }

    // Core curated lesson + Duolingo-style weak-word interleaving (up to 2 review cards)
    final baseExercises = LessonRoundEngine.buildExercisesForRound(
      lesson: lesson,
      completionCount: completions,
      courseId: activeCourse.id,
    );
    final coreTargets = {
      for (final ex in baseExercises) ex.targetText.trim().toLowerCase(),
    };
    final weakWords = DynamicSessionEngine.collectWeakCandidates(
      courseId: activeCourse.id,
      mistakes: activeCourseMistakes,
      dueReviews: dueReviewWordsForCourse(activeCourse.id),
      excludeTargetsLower: coreTargets,
      limit: 2,
    );
    final exercises = DynamicSessionEngine.interleaveWeakWordsIntoCoreExercises(
      baseExercises: baseExercises,
      weakCandidates: weakWords,
      courseId: activeCourse.id,
      lessonId: lesson.id,
    );
    if (level != null) {
      prefetchWindowAroundLesson(level: level, lessonId: lesson.id);
    }

    _startSession(
      ActiveLessonSession(
        titleFa: lesson.titleFa,
        subtitleFa: LessonRoundEngine.roundLabelFa(completions),
        courseId: activeCourse.id,
        ttsLanguageTag: activeCourse.ttsLanguageTag,
        lessonId: lesson.id,
        roundNumber: (completions + 1).clamp(1, 4),
        exercises: exercises,
        victoryPoseSeed: Random().nextInt(1000),
      ),
    );
  }

  void startTimedBoss(UnitItem unit, {CourseLevel? level}) {
    if (profile.hearts <= 0) {
      showBanner('برای ورود به چالش زمان‌دار حداقل ۱ جان نیاز داری ❤️');
      return;
    }
    List<Exercise> exercises;
    if (unit.isDynamicVocab) {
      final targetLevel = level ?? _courseLevelFromCode(unit.cefrLevelCode);
      final path = unifiedPathFor(activeCourse.id, targetLevel);
      if (path == null) {
        unawaited(ensureUnifiedLevelPath(targetLevel));
        return;
      }
      exercises = DynamicSessionEngine.buildTimedBossExercises(
        unitId: unit.id,
        unitEntries: path.entriesForUnit(unit.id),
        levelPool: path.levelEntries,
        courseId: activeCourse.id,
      );
    } else {
      exercises = unit.timedExercises.isNotEmpty
          ? unit.timedExercises
          : unit.lessons.expand((l) => l.exercises.take(2)).take(6).toList();
    }
    if (exercises.isEmpty) return;

    _startSession(
      ActiveLessonSession(
        titleFa: unit.timedChallengeTitleFa.isNotEmpty
            ? unit.timedChallengeTitleFa
            : 'چالش زمان‌دار فصل ${unit.number}',
        subtitleFa: 'پاسخ سریع قبل از اتمام زمان ⏱️',
        courseId: activeCourse.id,
        ttsLanguageTag: activeCourse.ttsLanguageTag,
        unitIdForTimedBoss: unit.id,
        exercises: exercises,
        timedSecondsLeft: unit.timedChallengeSeconds,
        timedTotalSeconds: unit.timedChallengeSeconds,
        victoryPoseSeed: Random().nextInt(1000),
      ),
    );
    _startCountdownTimer();
  }

  void startHeartRecoveryPractice() {
    if (!canUseFreeHeartRecoveryToday) {
      showBanner('امروز قبلاً بازیابی رایگان جان را برای این حساب انجام داده‌ای. فردا دوباره فعال می‌شود ❤️');
      return;
    }
    final lessons = CurriculumProgression.completedOrStarterLessonsFor(
      activeCourse,
      completionCounts,
    );
    final pool = <Exercise>[];
    for (final l in lessons.take(4)) {
      for (final ex in l.exercises) {
        if (ex is MultipleChoiceExercise || ex is ListeningExercise || ex is MatchingPairsExercise) {
          pool.add(ex);
        }
      }
    }
    if (pool.isEmpty && lessons.isNotEmpty) {
      pool.addAll(lessons.first.exercises.take(4));
    }
    final picked = (List<Exercise>.from(pool)..shuffle()).take(5).toList();
    if (picked.isEmpty) return;

    _startSession(
      ActiveLessonSession(
        titleFa: 'تمرین بازیابی جان ❤️',
        subtitleFa: 'این تمرین رایگان رو کامل کن تا ۱ جان تازه بگیری',
        courseId: activeCourse.id,
        ttsLanguageTag: activeCourse.ttsLanguageTag,
        isHeartRecovery: true,
        exercises: picked,
        victoryPoseSeed: Random().nextInt(1000),
      ),
    );
  }

  void startMistakesReview() {
    final list = activeCourseMistakes;
    if (list.isEmpty) {
      showBanner('آفرین! هیچ اشتباه ثبت‌شده‌ای برای مرور نداری ✨');
      return;
    }
    final exercises = <Exercise>[];
    final pool = list.map((m) => m.correctAnswer).toSet().toList();
    for (var i = 0; i < list.length && i < 8; i++) {
      final m = list[i];
      final opts = <String>[m.correctAnswer];
      for (final alt in pool) {
        if (alt != m.correctAnswer && opts.length < 4) opts.add(alt);
      }
      if (m.userWrongAnswer.trim().isNotEmpty &&
          m.userWrongAnswer != m.correctAnswer &&
          !opts.contains(m.userWrongAnswer) &&
          opts.length < 4) {
        opts.add(m.userWrongAnswer);
      }
      while (opts.length < 4) {
        const defaults = ['سلام و خوش‌آمدگویی', 'ممنون از کمک شما', 'بله، حتماً', 'فعلاً خداحافظ'];
        final cand = defaults[(i + opts.length) % defaults.length];
        if (!opts.contains(cand)) opts.add(cand);
      }
      opts.shuffle(Random(i + 7));
      exercises.add(
        MultipleChoiceExercise(
          id: 'mistake_${m.mistakeKey}',
          promptFa: 'مرور اشتباه قبلی: پاسخ درست کدام است؟',
          targetText: m.targetText,
          options: opts,
          correctAnswer: m.correctAnswer,
          grammarTipFa: m.grammarTipFa,
          speakTarget: PersianPronunciationEngine.looksLikeForeignText(m.targetText, activeCourse.id),
        ),
      );
    }

    _startSession(
      ActiveLessonSession(
        titleFa: 'مرور اشتباهاتت 🧠',
        subtitleFa: 'هر کدوم رو درست جواب بدی، از لیست اشتباهاتت خط می‌خوره',
        courseId: activeCourse.id,
        ttsLanguageTag: activeCourse.ttsLanguageTag,
        isMistakeReview: true,
        exercises: exercises,
        victoryPoseSeed: Random().nextInt(1000),
      ),
    );
  }

  void startJumpHereCheckpoint(UnitItem targetUnit, {CourseLevel? level}) {
    if (targetUnit.lessons.isEmpty) return;
    List<Exercise> exercises;
    if (targetUnit.isDynamicVocab) {
      final targetLevel = level ?? _courseLevelFromCode(targetUnit.cefrLevelCode);
      final path = unifiedPathFor(activeCourse.id, targetLevel);
      if (path == null) {
        unawaited(ensureUnifiedLevelPath(targetLevel));
        return;
      }
      exercises = DynamicSessionEngine.buildTimedBossExercises(
        unitId: 'jump_${targetUnit.id}',
        unitEntries: path.entriesForUnit(targetUnit.id),
        levelPool: path.levelEntries,
        courseId: activeCourse.id,
      ).take(6).toList();
    } else {
      exercises = targetUnit.lessons
          .expand((l) => l.exercises.where((e) => e is! VocabIntroExercise).take(2))
          .take(6)
          .toList();
    }
    if (exercises.isEmpty) return;

    _startSession(
      ActiveLessonSession(
        titleFa: 'آزمون تعیین سطح یونیت ${targetUnit.number} 🚀',
        subtitleFa: targetUnit.titleFa,
        courseId: activeCourse.id,
        ttsLanguageTag: activeCourse.ttsLanguageTag,
        jumpTargetLessonId: targetUnit.lessons.first.id,
        exercises: exercises,
        victoryPoseSeed: Random().nextInt(1000),
      ),
    );
  }

  void startCustomPractice(String titleFa, List<Exercise> exercises) {
    if (exercises.isEmpty) return;
    _startSession(
      ActiveLessonSession(
        titleFa: titleFa,
        subtitleFa: 'تمرین هوشمند ساخته‌شده توسط مربی پاندا 🐼',
        courseId: activeCourse.id,
        ttsLanguageTag: activeCourse.ttsLanguageTag,
        exercises: exercises,
        victoryPoseSeed: Random().nextInt(1000),
      ),
    );
  }

  void _startSession(ActiveLessonSession session) {
    _countdownTimer?.cancel();
    activeSession = session;
    notifyListeners();
    _autoSpeakCurrentExercise();
  }

  void _startCountdownTimer() {
    _countdownTimer?.cancel();
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      final s = activeSession;
      if (s == null || s.finishOutcome != null || s.outOfHearts || s.timedOut) {
        timer.cancel();
        return;
      }
      final left = (s.timedSecondsLeft ?? 0) - 1;
      if (left <= 0) {
        timer.cancel();
        AudioFeedbackManager.instance.playWrong();
        activeSession = s.copyWith(timedSecondsLeft: 0, timedOut: true);
        notifyListeners();
      } else {
        if (left <= 10) {
          AudioFeedbackManager.instance.playTickWarning();
        }
        activeSession = s.copyWith(timedSecondsLeft: left);
        notifyListeners();
      }
    });
  }

  void _autoSpeakCurrentExercise() {
    final s = activeSession;
    final ex = s?.currentExercise;
    if (s == null || ex == null) return;

    String? toSpeak;
    switch (ex) {
      case VocabIntroExercise():
        toSpeak = ex.targetText;
      case MultipleChoiceExercise():
        if (ex.speakTarget && !ex.isReverseFaToEn) toSpeak = ex.targetText;
      case ListeningExercise():
        toSpeak = ex.targetText;
      case SpeakingExercise():
        toSpeak = ex.targetText;
      case WordBankExercise():
      case MatchingPairsExercise():
      case FillBlankExercise():
      case TypeTranslationExercise():
        toSpeak = null;
    }

    if (toSpeak != null && toSpeak.trim().isNotEmpty) {
      AudioFeedbackManager.instance.speak(
        toSpeak,
        languageTag: s.ttsLanguageTag,
        isAuto: true,
      );
    }
  }

  Future<void> submitAnswer(String userAnswer, {bool forceCorrect = false}) async {
    final s = activeSession;
    final ex = s?.currentExercise;
    if (s == null || ex == null || s.feedback != null) return;

    bool isCorrect;
    if (forceCorrect || ex is VocabIntroExercise || ex is MatchingPairsExercise) {
      isCorrect = true;
    } else if (ex is TypeTranslationExercise) {
      final normUser = normalizeAnswer(userAnswer);
      isCorrect = ex.acceptedAnswers.any((a) => normalizeAnswer(a) == normUser);
    } else if (ex is SpeakingExercise) {
      final normUser = normalizeAnswer(userAnswer);
      final normTarget = normalizeAnswer(ex.targetText);
      isCorrect = normUser == normTarget ||
          (normUser.length >= 3 && normTarget.contains(normUser)) ||
          _wordOverlapRatio(normUser, normTarget) >= 0.6;
    } else {
      isCorrect = normalizeAnswer(userAnswer) == normalizeAnswer(ex.correctAnswer);
    }

    if (ex is VocabIntroExercise) {
      // Flashcard intro immediately advances without banner
      AudioFeedbackManager.instance.playSoftTap();
      await advanceExercise(countAsCorrect: true);
      return;
    }

    if (isCorrect) {
      AudioFeedbackManager.instance.playCorrect();
      if (s.isMistakeReview && ex.id.startsWith('mistake_')) {
        final key = ex.id.substring('mistake_'.length);
        await _repo.removeMistake(key);
        await _reloadSnapshot();
      }
      activeSession = s.copyWith(
        correctCount: s.correctCount + 1,
        feedback: AnswerFeedback(
          isCorrect: true,
          correctAnswer: ex.correctAnswer,
          userAnswer: userAnswer,
          grammarTipFa: ex.grammarTipFa,
        ),
      );
      notifyListeners();
    } else {
      AudioFeedbackManager.instance.playWrong();
      if (!s.isHeartRecovery) {
        await _repo.consumeHeart();
        await _reloadSnapshot();
      }
      await _repo.recordMistake(
        courseId: s.courseId,
        exercise: ex,
        userWrongAnswer: userAnswer,
      );
      await _reloadSnapshot();

      final ranOut = !s.isHeartRecovery && profile.hearts <= 0;
      activeSession = s.copyWith(
        wrongCount: s.wrongCount + 1,
        outOfHearts: ranOut,
        feedback: AnswerFeedback(
          isCorrect: false,
          correctAnswer: ex.correctAnswer,
          userAnswer: userAnswer,
          grammarTipFa: ex.grammarTipFa,
        ),
      );
      notifyListeners();
    }
  }

  double _wordOverlapRatio(String a, String b) {
    final wa = a.split(' ').where((w) => w.isNotEmpty).toSet();
    final wb = b.split(' ').where((w) => w.isNotEmpty).toSet();
    if (wb.isEmpty) return 0;
    final hits = wa.intersection(wb).length;
    return hits / wb.length;
  }

  Future<void> askAiWhy() async {
    final s = activeSession;
    final ex = s?.currentExercise;
    final fb = s?.feedback;
    if (s == null || ex == null || fb == null || fb.isLoadingAi) return;

    activeSession = s.copyWith(feedback: fb.copyWith(isLoadingAi: true));
    notifyListeners();

    final reply = await _ai.explainMistake(
      targetLanguageNameFa: activeCourse.nameFa,
      question: '${ex.promptFa} (${ex.targetText})',
      userAnswer: fb.userAnswer,
      correctAnswer: fb.correctAnswer,
      fallbackTip: ex.grammarTipFa,
    );

    final latest = activeSession;
    if (latest != null && latest.feedback != null) {
      activeSession = latest.copyWith(
        feedback: latest.feedback!.copyWith(
          aiExplanation: reply.text,
          isLoadingAi: false,
        ),
      );
      notifyListeners();
    }
  }

  Future<void> advanceExercise({bool countAsCorrect = false}) async {
    final s = activeSession;
    if (s == null) return;
    final nextIdx = s.currentIndex + 1;
    final newCorrect = countAsCorrect ? s.correctCount + 1 : s.correctCount;

    if (nextIdx >= s.exercises.length) {
      _countdownTimer?.cancel();
      await AudioFeedbackManager.instance.stopSpeaking();

      if (s.jumpTargetLessonId != null) {
        await _repo.unlockJumpHere(
          courseId: s.courseId,
          targetLessonId: s.jumpTargetLessonId!,
        );
      }

      final baseXp = s.unitIdForTimedBoss != null
          ? 40
          : (s.isHeartRecovery ? 15 : 20 + (newCorrect * 2));
      final outcome = await _repo.completeLesson(
        courseId: s.courseId,
        lessonId: s.lessonId,
        unitIdForTimedBoss: s.unitIdForTimedBoss,
        baseXp: baseXp,
        correctCount: newCorrect,
        timedSecondsLeft: s.timedSecondsLeft ?? 0,
        isHeartRecovery: s.isHeartRecovery,
      );
      // Auto-enroll dynamic CEFR lesson words into the exponential spaced-repetition ladder
      if (s.dynamicVocabEntries.isNotEmpty && s.dynamicLevelCode != null) {
        await _repo.enrollVocabBatch(
          courseId: s.courseId,
          levelCode: s.dynamicLevelCode!,
          entries: s.dynamicVocabEntries,
          batchTitleFa: s.titleFa,
        );
      }
      await _reloadSnapshot();
      // Slide the rolling 3-lesson audio prefetch window forward
      if (s.lessonId != null && s.dynamicLevelCode != null) {
        prefetchWindowAroundLesson(
          level: _courseLevelFromCode(s.dynamicLevelCode),
          lessonId: s.lessonId!,
        );
      }
      unawaited(DynamicIconManager.applyStage(PandaIconStage.day1Sleep));

      if (outcome.justBecameGolden) {
        AudioFeedbackManager.instance.playGoldenCelebration();
        goldenCelebrationTitle = s.titleFa;
      } else {
        AudioFeedbackManager.instance.playGoldenCelebration();
      }

      activeSession = s.copyWith(
        currentIndex: nextIdx,
        correctCount: newCorrect,
        clearFeedback: true,
        finishOutcome: outcome,
      );
      notifyListeners();
    } else {
      activeSession = s.copyWith(
        currentIndex: nextIdx,
        correctCount: newCorrect,
        clearFeedback: true,
      );
      notifyListeners();
      _autoSpeakCurrentExercise();
    }
  }

  void exitSession() {
    _countdownTimer?.cancel();
    AudioFeedbackManager.instance.stopSpeaking();
    activeSession = null;
    notifyListeners();
  }

  void dismissGoldenCelebration() {
    goldenCelebrationTitle = null;
    notifyListeners();
  }

  // =========================================================================
  // QUESTS, SHOP, SOCIAL & SETTINGS
  // =========================================================================
  Future<void> claimQuest(String questId) async {
    final msg = await _repo.claimQuestReward(questId);
    await _reloadSnapshot();
    AudioFeedbackManager.instance.playCorrect();
    showBanner(msg);
  }

  Future<void> claimPathChest(String unitId) async {
    final msg = await _repo.claimPathChest(unitId);
    if (msg == null) return;
    await _reloadSnapshot();
    AudioFeedbackManager.instance.playGoldenCelebration();
    showBanner(msg);
  }

  Future<void> removeMistake(String mistakeKey) async {
    await _repo.removeMistake(mistakeKey);
    await _reloadSnapshot();
    notifyListeners();
  }

  /// Enrolls a batch of words from the CEFR vocabulary bank into the user's
  /// exponential review schedule (`Day 1 -> Day +2`).
  Future<int> enrollVocabEntries({
    required String courseId,
    required String levelCode,
    required List<CefrVocabEntry> entries,
    required String batchTitleFa,
  }) async {
    final added = await _repo.enrollVocabBatch(
      courseId: courseId,
      levelCode: levelCode,
      entries: entries,
      batchTitleFa: batchTitleFa,
    );
    await _reloadSnapshot();
    if (added > 0) {
      AudioFeedbackManager.instance.playCorrect();
      showBanner('$added واژه جدید به برنامه مرور ۲ روز دیگر اضافه شد ✨');
    } else {
      showBanner('این واژه‌ها قبلاً در برنامه مرور تو ثبت شده‌اند.');
    }
    return added;
  }

  /// Saves all updated schedules from Today's Unified Review Session and awards XP.
  Future<LessonFinishOutcome> completeTodayReviewSession({
    required String courseId,
    required List<ReviewWordScheduleEntity> updatedSchedules,
    required int uniqueCompletedCount,
    required int newlyGoldenCount,
  }) async {
    final outcome = await _repo.saveReviewSessionResults(
      courseId: courseId,
      updatedSchedules: updatedSchedules,
      uniqueCompletedCount: uniqueCompletedCount,
      newlyGoldenCount: newlyGoldenCount,
    );
    await _reloadSnapshot();
    AudioFeedbackManager.instance.playGoldenCelebration();
    notifyListeners();
    return outcome;
  }

  Future<void> buyOffer(ShopOffer offer) async {
    final msg = await _repo.buyShopOffer(offer);
    await _reloadSnapshot();
    AudioFeedbackManager.instance.playCorrect();
    showBanner(msg);
  }

  Future<void> addFriend(String code) async {
    final msg = await _repo.addFriendByCode(code);
    await _reloadSnapshot();
    showBanner(msg);
  }

  Future<void> nudgeFriend(SocialMemberEntity member) async {
    final msg = await _repo.nudgeFriend(member);
    await _reloadSnapshot();
    showBanner(msg);
  }

  Future<void> updateDisplayName(String newName) async {
    await _repo.updateDisplayName(newName);
    await _reloadSnapshot();
    showBanner('اسمت ذخیره شد ✨');
  }

  Future<void> setThemeMode(ThemeModeSetting mode) async {
    await AppPreferences.instance.setThemeMode(mode);
    await _reloadSnapshot();
    notifyListeners();
  }

  Future<void> setSoundEffects(bool enabled) async {
    await AppPreferences.instance.setSoundEffects(enabled);
    AudioFeedbackManager.instance.soundEffectsEnabled = enabled;
    await _reloadSnapshot();
    notifyListeners();
  }

  Future<void> setAutoSpeech(bool enabled) async {
    await AppPreferences.instance.setAutoSpeech(enabled);
    AudioFeedbackManager.instance.autoSpeechEnabled = enabled;
    await _reloadSnapshot();
    notifyListeners();
  }

  bool avatarBusy = false;

  Future<void> setAvatarPose(String poseId) async {
    await AppPreferences.instance.setAvatarPoseId(poseId);
    await _reloadSnapshot();
    notifyListeners();
  }

  Future<bool> setPresetAvatar(String presetId) async {
    avatarBusy = true;
    notifyListeners();
    try {
      final msg = await _repo.setPresetAvatar(presetId);
      await _reloadSnapshot();
      showBanner(msg);
      return true;
    } catch (e) {
      showBanner(e.toString().replaceFirst('Exception: ', ''));
      return false;
    } finally {
      avatarBusy = false;
      notifyListeners();
    }
  }

  Future<bool> uploadCustomAvatar(Uint8List bytes, String mimeType) async {
    avatarBusy = true;
    notifyListeners();
    try {
      final msg = await _repo.uploadCustomAvatar(bytes, mimeType);
      await _reloadSnapshot();
      showBanner(msg);
      return true;
    } catch (e) {
      showBanner(e.toString().replaceFirst('Exception: ', ''));
      return false;
    } finally {
      avatarBusy = false;
      notifyListeners();
    }
  }

  Future<bool> removeProfileAvatar() async {
    avatarBusy = true;
    notifyListeners();
    try {
      final res = await _repo.removeProfileAvatar();
      await _reloadSnapshot();
      showBanner(res.messageFa);
      return true;
    } catch (e) {
      showBanner(e.toString().replaceFirst('Exception: ', ''));
      return false;
    } finally {
      avatarBusy = false;
      notifyListeners();
    }
  }

  Future<void> setApiBaseUrl(String url) async {
    await AppPreferences.instance.setApiBaseUrl(url);
    await _reloadSnapshot();
    showBanner('آدرس سرور پولند ذخیره شد 🌐');
  }

  // =========================================================================
  // AUTH & CLOUD SYNC
  // =========================================================================
  Future<void> continueAsGuest() async {
    await AppPreferences.instance.setOnboardingDone(true);
    await _reloadSnapshot();
    notifyListeners();
    unawaited(ensureActiveLanguagePackReady());
  }

  Future<void> signInWithGoogle() async {
    authBusy = true;
    authError = null;
    notifyListeners();
    try {
      final payload = await GoogleSignInManager.instance.signIn();
      final msg = await _repo.signInWithGoogle(
        idToken: payload.idToken,
        nonce: payload.rawNonce,
      );
      await _reloadSnapshot();
      showBanner(msg);
      unawaited(ensureActiveLanguagePackReady());
    } catch (e) {
      authError = e.toString().replaceFirst('Exception: ', '');
    } finally {
      authBusy = false;
      notifyListeners();
    }
  }

  Future<void> registerWithPassword({
    required String username,
    String email = '',
    required String password,
    required String displayName,
  }) async {
    authBusy = true;
    authError = null;
    notifyListeners();
    try {
      final msg = await _repo.registerWithPassword(
        username: username,
        email: email,
        password: password,
        displayName: displayName,
      );
      await _reloadSnapshot();
      showBanner(msg);
      unawaited(ensureActiveLanguagePackReady());
    } catch (e) {
      authError = e.toString().replaceFirst('Exception: ', '');
    } finally {
      authBusy = false;
      notifyListeners();
    }
  }

  Future<void> loginWithPassword({
    required String username,
    required String password,
  }) async {
    authBusy = true;
    authError = null;
    notifyListeners();
    try {
      final msg = await _repo.loginWithPassword(
        username: username,
        password: password,
      );
      await _reloadSnapshot();
      showBanner(msg);
      unawaited(ensureActiveLanguagePackReady());
    } catch (e) {
      authError = e.toString().replaceFirst('Exception: ', '');
    } finally {
      authBusy = false;
      notifyListeners();
    }
  }

  Future<void> signInWithPhone({
    required String phone,
    required String password,
    required String displayName,
  }) async {
    authBusy = true;
    authError = null;
    notifyListeners();
    try {
      final msg = await _repo.signInWithPhone(
        phone: phone,
        password: password,
        displayName: displayName,
      );
      await _reloadSnapshot();
      showBanner(msg);
      unawaited(ensureActiveLanguagePackReady());
    } catch (e) {
      authError = e.toString().replaceFirst('Exception: ', '');
    } finally {
      authBusy = false;
      notifyListeners();
    }
  }

  Future<void> syncNow() async {
    syncBusy = true;
    notifyListeners();
    try {
      final msg = await _repo.syncNow();
      await _reloadSnapshot();
      showBanner(msg);
    } catch (e) {
      showBanner('خطا در همگام‌سازی: ${e.toString()}');
    } finally {
      syncBusy = false;
      notifyListeners();
    }
  }

  Future<void> signOut() async {
    await _repo.signOut();
    await _reloadSnapshot();
    showBanner('از حساب کاربری خارج شدی. داده‌های حساب قبلی به‌طور امن روی سرور محفوظ است.');
  }

  Future<void> deleteAccountPermanently() async {
    authBusy = true;
    notifyListeners();
    try {
      await _repo.deleteAccountPermanently();
      await _reloadSnapshot();
      selectedTab = 0;
      showBanner('حساب کاربری و داده‌ها برای همیشه حذف شدند.');
    } catch (e) {
      showBanner('خطا در حذف حساب: ${e.toString()}');
    } finally {
      authBusy = false;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _countdownTimer?.cancel();
    super.dispose();
  }
}
