import 'dart:async';
import 'dart:math';
import 'package:flutter/foundation.dart';
import '../data/curriculum/answer_grader.dart';
import '../data/curriculum/cefr_vocab_bank_repository.dart';
import '../data/curriculum/curriculum_progression.dart';
import '../data/curriculum/curriculum_repository.dart';
import '../data/curriculum/distractor_quality_filter.dart';
import '../data/curriculum/dynamic_session_engine.dart';
import '../data/curriculum/dynamic_vocab_path_builder.dart';
import '../data/curriculum/exponential_review_engine.dart';
import '../data/curriculum/lesson_round_engine.dart';
import '../data/curriculum/persian_pronunciation_engine.dart';
import '../data/local/app_preferences.dart';
import '../data/local/poland_entities.dart';
import '../data/models/coach_models.dart';
import '../data/models/models.dart';
import '../data/poland_repository.dart';
import '../data/remote/ai_repository.dart';
import '../data/remote/poland_api_dtos.dart';
import '../data/remote/poland_api_service.dart';
import '../system/audio_feedback_manager.dart';
import '../system/dynamic_icon_manager.dart';
import '../system/mestra_widget_service.dart';
import '../system/myket_review_service.dart';

class AnswerFeedback {
  final bool isCorrect;
  final bool isSoClose;
  final List<String> missingTokens;
  final String correctAnswer;
  final String userAnswer;
  final String grammarTipFa;
  final String? positiveNoteFa;
  final String? aiExplanation;
  final bool isLoadingAi;

  const AnswerFeedback({
    required this.isCorrect,
    this.isSoClose = false,
    this.missingTokens = const [],
    required this.correctAnswer,
    required this.userAnswer,
    required this.grammarTipFa,
    this.positiveNoteFa,
    this.aiExplanation,
    this.isLoadingAi = false,
  });

  AnswerFeedback copyWith({
    String? aiExplanation,
    bool? isLoadingAi,
  }) =>
      AnswerFeedback(
        isCorrect: isCorrect,
        isSoClose: isSoClose,
        missingTokens: missingTokens,
        correctAnswer: correctAnswer,
        userAnswer: userAnswer,
        grammarTipFa: grammarTipFa,
        positiveNoteFa: positiveNoteFa,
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
  final int soCloseRetriesForCurrent;
  final bool outOfHearts;
  final bool timedOut;
  final LessonFinishOutcome? finishOutcome;
  final int victoryPoseSeed;
  final String? dynamicLevelCode;
  final List<CefrVocabEntry> dynamicVocabEntries;
  final String? sessionLevelCode;
  final String? sessionUnitId;
  final int startedAtMillis;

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
    this.soCloseRetriesForCurrent = 0,
    this.outOfHearts = false,
    this.timedOut = false,
    this.finishOutcome,
    this.victoryPoseSeed = 0,
    this.dynamicLevelCode,
    this.dynamicVocabEntries = const [],
    this.sessionLevelCode,
    this.sessionUnitId,
    this.startedAtMillis = 0,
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
    int? soCloseRetriesForCurrent,
    bool? outOfHearts,
    bool? timedOut,
    LessonFinishOutcome? finishOutcome,
    int? victoryPoseSeed,
    int? startedAtMillis,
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
      timedTotalSeconds: timedTotalSeconds,
      feedback: clearFeedback ? null : (feedback ?? this.feedback),
      soCloseRetriesForCurrent:
          soCloseRetriesForCurrent ?? this.soCloseRetriesForCurrent,
      outOfHearts: outOfHearts ?? this.outOfHearts,
      timedOut: timedOut ?? this.timedOut,
      finishOutcome: finishOutcome ?? this.finishOutcome,
      victoryPoseSeed: victoryPoseSeed ?? this.victoryPoseSeed,
      dynamicLevelCode: dynamicLevelCode,
      dynamicVocabEntries: dynamicVocabEntries,
      sessionLevelCode: sessionLevelCode,
      sessionUnitId: sessionUnitId,
      startedAtMillis: startedAtMillis ?? this.startedAtMillis,
    );
  }
}

class PendingPathScrollTarget {
  final String courseId;
  final CourseLevel level;
  final String unitId;
  final String lessonId;

  const PendingPathScrollTarget({
    required this.courseId,
    required this.level,
    required this.unitId,
    required this.lessonId,
  });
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
  bool startupFailed = false;
  bool _initializing = false;
  int? otpRetryAfterSeconds;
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
  PendingPathScrollTarget? pendingPathScrollTarget;
  String? goldenCelebrationTitle;
  StreakCelebrationEvent? pendingStreakCelebration;
  LessonQuestUpdateEvent? pendingQuestProgress;
  bool showWidgetPromoOverlay = false;
  bool _pendingMyketReviewPrompt = false;
  String? snackbarMessage;
  String? downloadingLanguageCourseId;
  CourseLevel? downloadingLevel;
  bool isCourseSwitching = false;

  bool authBusy = false;
  String? authError;
  bool syncBusy = false;

  Timer? _countdownTimer;
  int? _lastCelebrationIdx;
  int? _lastDefeatIdx;
  final Random _celebrationRng = Random();
  final Map<String, UnifiedLevelPath> _unifiedPaths = {};
  final Map<String, Future<UnifiedLevelPath>> _inFlightUnifiedLoads = {};

  /// Picks a fresh random victory seed so consecutive lesson completions never
  /// repeat the exact same celebration animation twice in a row.
  int _nextCelebrationSeed() {
    const count = 7; // matches PandaMood.celebrationMoods.length
    var next = _celebrationRng.nextInt(count);
    if (_lastCelebrationIdx != null && next == _lastCelebrationIdx) {
      next = (next + 1 + _celebrationRng.nextInt(count - 1)) % count;
    }
    _lastCelebrationIdx = next;
    return next + _celebrationRng.nextInt(100) * count;
  }

  /// Picks a fresh random defeat seed so consecutive setbacks never repeat
  /// the exact same empathetic reaction twice in a row.
  int _nextDefeatSeed() {
    const count = 5; // matches PandaMood.defeatMoods.length
    var next = _celebrationRng.nextInt(count);
    if (_lastDefeatIdx != null && next == _lastDefeatIdx) {
      next = (next + 1 + _celebrationRng.nextInt(count - 1)) % count;
    }
    _lastDefeatIdx = next;
    return next + _celebrationRng.nextInt(100) * count;
  }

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
      _inFlightUnifiedLoads.containsKey(_unifiedKey(courseId, level));

  /// Saved active CEFR level for [courseId] (e.g. when the user jumped into a level/unit).
  CourseLevel? focusedLevelFor(String courseId) {
    final code = settings.pathLevelByCourse[courseId.trim().toLowerCase()];
    if (code == null || code.trim().isEmpty) return null;
    return _courseLevelFromCode(code);
  }

  /// Saved active unit ID for `(courseId, level)` so jumping to Unit 28 keeps Unit 28
  /// unlocked and anchored as the starting point across lessons, tab switches, and reloads.
  String? focusedUnitIdFor(String courseId, CourseLevel level) {
    final key = _unifiedKey(courseId, level);
    final id = settings.pathUnitAnchors[key];
    return (id != null && id.trim().isNotEmpty) ? id.trim() : null;
  }

  /// Updates and persists the user's active path anchor (`courseId`, `level`, optional `unitId`).
  Future<void> setPathAnchor({
    required String courseId,
    required CourseLevel level,
    String? unitId,
  }) async {
    final cid = courseId.trim().toLowerCase();
    final lvl = level.badge.toLowerCase();
    final nextLevels = Map<String, String>.from(settings.pathLevelByCourse);
    nextLevels[cid] = lvl;

    final nextUnits = Map<String, String>.from(settings.pathUnitAnchors);
    if (unitId != null && unitId.trim().isNotEmpty) {
      nextUnits['${cid}_$lvl'] = unitId.trim();
    }

    settings = settings.copyWith(
      pathLevelByCourse: nextLevels,
      pathUnitAnchors: nextUnits,
    );
    notifyListeners();

    await _repo.savePathAnchor(
      courseId: cid,
      levelCode: lvl,
      unitId: unitId,
    );
  }

  Map<String, int> get completionCounts =>
      lessonProgress.map((k, v) => MapEntry(k, v.completions));

  List<MistakeEntity> get activeCourseMistakes =>
      mistakesForCourse(profile.activeCourseId);

  List<MistakeEntity> mistakesForCourse(String courseId) =>
      mistakes.where((m) => m.courseId == courseId).toList();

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

  bool guestMode = false;
  String _paidAccount = '';
  bool get unlimitedHearts => settings.isSignedIn && _paidAccount == activeAccountKey;
  bool get shouldShowAuthOnboarding => !settings.isSignedIn && !guestMode;

  void syncPaidAccount(String key) {
    if (_paidAccount == key) return;
    _paidAccount = key;
    notifyListeners();
  }

  void enterGuest() {
    if (authBusy || settings.isSignedIn) return;
    guestMode = true;
    selectedTab = 0;
    authError = null;
    notifyListeners();
  }

  void leaveGuest() {
    guestMode = false;
    selectedTab = 0;
    notifyListeners();
  }

  bool get canUseFreeHeartRecoveryToday => _repo.canUseFreeHeartRecoveryToday(profile);

  QuestDifficultyTier get currentQuestDifficulty =>
      ProgressiveQuestGenerator.resolveDifficulty(
        activeDaysCount: settings.streakActiveEpochDays.length,
        streakDays: profile.streakDays,
        totalXp: profile.totalXp,
      );

  MonthlyChallengeSnapshot get monthlyChallenge {
    final info = PersianMonthInfo.fromDateTime(DateTime.now());
    final sameMonth = settings.monthlyQuestKey == info.monthKey;
    return MonthlyChallengeSnapshot(
      monthKey: info.monthKey,
      monthNameFa: info.monthNameFa,
      titleFa: info.challengeTitleFa,
      daysRemaining: info.daysRemaining,
      pointsEarned: sameMonth ? settings.monthlyQuestPoints : 0,
      targetPoints: MonthlyChallengeSnapshot.defaultTargetPoints,
      grandBoxClaimed: sameMonth && settings.monthlyGrandBoxClaimed,
    );
  }

  String get activeAccountKey =>
      settings.isSignedIn && settings.remoteUserId.isNotEmpty ? settings.remoteUserId : 'guest';

  Future<void> init() async {
    if (_initializing) return;
    _initializing = true;
    if (startupFailed) {
      startupFailed = false;
      notifyListeners();
    }
    try {
      await _initialize();
    } catch (error, stack) {
      startupFailed = true;
      if (kDebugMode) debugPrint('Startup failed (${error.runtimeType})\n$stack');
      notifyListeners();
    } finally {
      _initializing = false;
    }
  }

  Future<void> _initialize() async {
    // Duolingo-style lightweight startup:
    // 1. Load tiny 7 KB manifest + pronunciation rules + local user snapshot first.
    await Future.wait([
      CurriculumRepository.ensureManifestLoaded(),
      PersianPronunciationEngine.ensureLoaded(),
      _reloadSnapshot(),
    ]);
    // If a stale or locally expired token was stored on disk, clear it immediately so
    // the app stays strictly on the phone-number login screen.
    if (settings.authToken.trim().isNotEmpty && !settings.hasActiveSession) {
      await _repo.signOut();
      await _reloadSnapshot();
    }
    unawaited(_syncHomeScreenWidget());
    // 2. Load ONLY the active language shard (~1 MB instead of all 9 languages).
    await CurriculumRepository.ensureCourseLoaded(profile.activeCourseId);

    AudioFeedbackManager.instance.soundEffectsEnabled = settings.soundEffectsEnabled;
    AudioFeedbackManager.instance.autoSpeechEnabled = settings.autoSpeechEnabled;
    unawaited(AudioFeedbackManager.instance.refreshGlobalCacheStat());
    unawaited(DynamicIconManager.syncIconForInactivity());
    isReady = true;
    notifyListeners();
    if (settings.isSignedIn) {
      unawaited(ensureActiveLanguagePackReady());
      unawaited(_verifySessionInBackground());
    }
  }

  Future<void> _verifySessionInBackground() async {
    final stillValid = await _repo.verifyActiveSessionWithServer();
    if (!stillValid) {
      await _resetSignedOutState();
      showBanner('نشست کاربری شما منقضی شده است؛ لطفاً دوباره با شماره موبایل وارد شوید.');
    }
  }

  /// Lazily loads the CEFR vocabulary shard for `(course, level)` and builds
  /// the unified learning path (Core Grammar + Auto-Generated CEFR Vocab units).
  /// Audio is downloaded at the full CEFR level granularity — never per-lesson.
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
      return cached;
    }

    final inFlight = _inFlightUnifiedLoads[key];
    if (inFlight != null) {
      return inFlight;
    }

    final future = _loadUnifiedLevelPathInternal(
      courseId: cid,
      course: course,
      section: section,
      key: key,
    );
    _inFlightUnifiedLoads[key] = future;
    notifyListeners();
    return future;
  }

  Future<UnifiedLevelPath> _loadUnifiedLevelPathInternal({
    required String courseId,
    required LanguageCourse course,
    required CourseSection section,
    required String key,
  }) async {
    try {
      List<CefrVocabEntry> entries = const [];
      try {
        entries = await CefrVocabBankRepository.loadLevelVocab(courseId, section.level);
      } catch (_) {
        entries = const [];
      }
      final built = DynamicVocabPathBuilder.build(
        courseId: courseId,
        section: section,
        levelEntries: entries,
      );
      _unifiedPaths[key] = built;
      return built;
    } finally {
      _inFlightUnifiedLoads.remove(key);
      notifyListeners();
    }
  }

  /// No-op: per-lesson rolling audio prefetch has been retired in favor of
  /// full resumable CEFR level packs (`ensureLevelAudioPackReady`).
  void prefetchWindowAroundLesson({
    required CourseLevel level,
    required String lessonId,
  }) {}

  /// Prepares the active CEFR level path AND downloads/resumes its complete
  /// offline audio pack (all core, extra, and vocab `.polpack` bundles for that level).
  /// If already cached locally, finishes immediately with 0 network requests.
  Future<void> ensureActiveLanguagePackReady({CourseLevel? level}) async {
    final course = activeCourse;
    final targetLevel = level ?? _defaultActiveLevelFor(course);
    await ensureUnifiedLevelPath(targetLevel);
    await ensureLevelAudioPackReady(targetLevel);
  }

  /// Starts or resumes downloading the complete CEFR level audio pack for the active course.
  Future<void> ensureLevelAudioPackReady(CourseLevel level) async {
    if (AudioFeedbackManager.disableNativeAudioForTest) return;
    final course = activeCourse;
    await AudioFeedbackManager.instance.downloadLevelPack(
      course,
      level,
      cancelOtherLevels: true,
    );
  }

  /// Pauses the active download for [level] cleanly without discarding saved bytes.
  void pauseLevelAudioDownload(CourseLevel level) {
    AudioFeedbackManager.instance.pauseLevelPackDownload(activeCourse.id, level);
  }

  /// Resumes a paused or interrupted full-level audio pack download from exact saved byte.
  Future<void> resumeLevelAudioDownload(CourseLevel level) async {
    await ensureLevelAudioPackReady(level);
  }

  CourseLevel _defaultActiveLevelFor(LanguageCourse course) {
    final saved = focusedLevelFor(course.id);
    if (saved != null && course.sections.any((s) => s.level == saved)) {
      return saved;
    }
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

  Future<void> clearLanguageAudioCache(String courseId) async {
    await AudioFeedbackManager.instance.clearLanguageCache(courseId);
    showBanner(courseId == 'art' ? 'تصاویر مشترک پاک شدند' : 'صداهای این زبان پاک شدند');
    notifyListeners();
  }

  Future<void> clearAudioCache() async {
    await AudioFeedbackManager.instance.clearAllAudioCache();
    showBanner('صداها و تصاویر دانلودشده پاک شدند');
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
  CourseLevel _inferLevelForLesson(LessonItem lesson, CourseLevel? explicit) {
    if (explicit != null) return explicit;
    if (lesson.cefrLevelCode.trim().isNotEmpty) {
      return _courseLevelFromCode(lesson.cefrLevelCode);
    }
    for (final sec in activeCourse.sections) {
      for (final u in sec.units) {
        if (u.id == lesson.unitId || u.lessons.any((l) => l.id == lesson.id)) {
          return sec.level;
        }
      }
    }
    return _defaultActiveLevelFor(activeCourse);
  }

  void startLesson(LessonItem lesson, {CourseLevel? level}) {
    if (!unlimitedHearts && profile.hearts <= 0) {
      showBanner('جانت تموم شده! از تمرین رایگان یا فروشگاه الماس جان بگیر ❤️');
      return;
    }
    final completions = lessonProgress[lesson.id]?.completions ?? 0;
    final targetLevel = _inferLevelForLesson(lesson, level);

    if (lesson.isDynamicVocab) {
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
      unawaited(
        setPathAnchor(
          courseId: activeCourse.id,
          level: targetLevel,
          unitId: lesson.unitId,
        ),
      );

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
          sessionLevelCode: targetLevel.badge.toLowerCase(),
          sessionUnitId: lesson.unitId,
        ),
      );
      return;
    }

    // Core curated lesson + Duolingo-style weak-word interleaving (up to 2 review cards)
    var baseExercises = LessonRoundEngine.buildExercisesForRound(
      lesson: lesson,
      completionCount: completions,
      courseId: activeCourse.id,
    );
    final coreTargets = {
      for (final ex in baseExercises) ex.targetText.trim().toLowerCase(),
    };
    // Revisit a previously taught expression from this unit, spaced across lessons.
    for (final unit in activeCourse.units) {
      if (unit.id != lesson.unitId) continue;
      final index = unit.lessons.indexWhere((item) => item.id == lesson.id);
      if (index <= 0) break;
      final previous = unit.lessons.take(index).where(
        (item) => (lessonProgress[item.id]?.completions ?? 0) > 0,
      ).toList();
      if (previous.isEmpty) break;
      final source = previous[(index + completions).isEven ? 0 : previous.length - 1];
      final pairs = LessonRoundEngine.extractVerifiedPairs(source, courseId: activeCourse.id)
          .take(4).where((p) => !coreTargets.contains(p.$1.trim().toLowerCase())).toList();
      if (pairs.isEmpty) break;
      final pair = pairs[(index + completions) % pairs.length];
      coreTargets.add(pair.$1.trim().toLowerCase());
      baseExercises = [
        ...baseExercises,
        SpeakingExercise(
          id: '${lesson.id}_unit_recall_${source.id}',
          promptFa: 'مرور همین یونیت · عبارت را با صدای بلند بگو',
          targetText: pair.$1,
          meaningFa: pair.$2,
          grammarTipFa: 'از درس «${source.titleFa}»',
        ),
      ];
      break;
    }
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
    unawaited(
      setPathAnchor(
        courseId: activeCourse.id,
        level: targetLevel,
        unitId: lesson.unitId,
      ),
    );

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
        sessionLevelCode: targetLevel.badge.toLowerCase(),
        sessionUnitId: lesson.unitId,
      ),
    );
  }

  void startTimedBoss(UnitItem unit, {CourseLevel? level}) {
    if (!unlimitedHearts && profile.hearts <= 0) {
      showBanner('برای ورود به چالش زمان‌دار حداقل ۱ جان نیاز داری ❤️');
      return;
    }
    final targetLevel = level ??
        (unit.cefrLevelCode.trim().isNotEmpty
            ? _courseLevelFromCode(unit.cefrLevelCode)
            : _defaultActiveLevelFor(activeCourse));
    List<Exercise> exercises;
    if (unit.isDynamicVocab) {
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

    unawaited(
      setPathAnchor(
        courseId: activeCourse.id,
        level: targetLevel,
        unitId: unit.id,
      ),
    );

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
        sessionLevelCode: targetLevel.badge.toLowerCase(),
        sessionUnitId: unit.id,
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

  void startMistakesReview({String? courseId}) {
    final targetCourseId = (courseId ?? profile.activeCourseId).trim().toLowerCase();
    final list = mistakesForCourse(targetCourseId);
    if (list.isEmpty) {
      showBanner('آفرین! هیچ اشتباه ثبت‌شده‌ای برای مرور نداری ✨');
      return;
    }
    final cleanList = list
        .where((m) =>
            DistractorQualityFilter.isCleanOptionText(m.targetText) &&
            DistractorQualityFilter.isCleanOptionText(m.correctAnswer))
        .toList();
    if (cleanList.isEmpty) {
      showBanner('آفرین! هیچ اشتباه ثبت‌شده‌ای برای مرور نداری ✨');
      return;
    }
    final exercises = <Exercise>[];
    final pool = cleanList.map((m) => m.correctAnswer).toSet().toList();
    for (var i = 0; i < cleanList.length && i < 8; i++) {
      final m = cleanList[i];
      final isPersianOptions =
          DistractorQualityFilter.looksLikePersianOption(m.correctAnswer, targetCourseId);
      final candidates = <String>[
        ...pool,
        if (DistractorQualityFilter.isCleanOptionText(
          m.userWrongAnswer,
          referenceCorrect: m.correctAnswer,
        ))
          m.userWrongAnswer,
      ];
      final opts = DistractorQualityFilter.pickCleanOptions(
        correct: m.correctAnswer,
        candidates: candidates,
        seed: m.mistakeKey.hashCode ^ (i + 7),
        isPersianOptions: isPersianOptions,
        courseId: targetCourseId,
      );
      final isChatCorrection = m.promptFa.startsWith('اصلاح');
      exercises.add(
        MultipleChoiceExercise(
          id: 'mistake_${m.mistakeKey}',
          promptFa: isChatCorrection
              ? 'اصلاح خطای گفتگو: شکل درست کدام است؟'
              : 'مرور اشتباه قبلی: پاسخ درست کدام است؟',
          targetText: m.targetText,
          options: opts,
          correctAnswer: m.correctAnswer,
          grammarTipFa: m.grammarTipFa,
          speakTarget: !isChatCorrection &&
              PersianPronunciationEngine.looksLikeForeignText(m.targetText, targetCourseId),
          isReverseFaToEn: !isPersianOptions,
          isPreviousMistake: true,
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
    final targetLevel = level ??
        (targetUnit.cefrLevelCode.trim().isNotEmpty
            ? _courseLevelFromCode(targetUnit.cefrLevelCode)
            : _defaultActiveLevelFor(activeCourse));
    List<Exercise> exercises;
    if (targetUnit.isDynamicVocab) {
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

    unawaited(
      setPathAnchor(
        courseId: activeCourse.id,
        level: targetLevel,
        unitId: targetUnit.id,
      ),
    );

    _startSession(
      ActiveLessonSession(
        titleFa: 'آزمون تعیین سطح یونیت ${targetUnit.number} 🚀',
        subtitleFa: targetUnit.titleFa,
        courseId: activeCourse.id,
        ttsLanguageTag: activeCourse.ttsLanguageTag,
        jumpTargetLessonId: targetUnit.lessons.first.id,
        exercises: exercises,
        victoryPoseSeed: Random().nextInt(1000),
        sessionLevelCode: targetLevel.badge.toLowerCase(),
        sessionUnitId: targetUnit.id,
      ),
    );
  }

  void startCustomPractice(String titleFa, List<Exercise> exercises) {
    if (exercises.isEmpty) return;
    _startSession(
      ActiveLessonSession(
        titleFa: titleFa,
        subtitleFa: 'تمرین هوشمند ساخته‌شده توسط مربی اُرا ✨',
        courseId: activeCourse.id,
        ttsLanguageTag: activeCourse.ttsLanguageTag,
        exercises: exercises,
        victoryPoseSeed: Random().nextInt(1000),
      ),
    );
  }

  void _startSession(ActiveLessonSession session) {
    _countdownTimer?.cancel();
    activeSession = session.startedAtMillis > 0
        ? session
        : session.copyWith(startedAtMillis: DateTime.now().millisecondsSinceEpoch);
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
        activeSession = s.copyWith(
          timedSecondsLeft: 0,
          timedOut: true,
          victoryPoseSeed: _nextDefeatSeed(),
        );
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
      case ImageSelectExercise():
        toSpeak = ex.targetText;
      case ChatCompleteExercise():
        toSpeak = ex.speakerLineTarget;
      case WordBankExercise():
        toSpeak = ex.isListeningWordBank ? ex.correctAnswer : null;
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

  void retryCurrentExercise() {
    final s = activeSession;
    if (s == null) return;
    AudioFeedbackManager.instance.playSoftTap();
    activeSession = s.copyWith(clearFeedback: true);
    notifyListeners();
  }

  // Recognition errors are ambiguous. Keep the exercise open without a heart
  // penalty or a mistake record. Typed answers still go through normal grading.
  String? speechRetryHint(String transcript) {
    final session = activeSession;
    final exercise = session?.currentExercise;
    if (session == null || exercise is! SpeakingExercise) return 'دوباره تلاش کن.';
    if (!LessonRoundEngine.isTargetLanguageText(transcript, session.courseId) &&
        LessonRoundEngine.isTargetLanguageText(exercise.targetText, session.courseId)) {
      return 'زبان صدا درست تشخیص داده نشد. زبان میکروفون را بررسی کن.';
    }
    final result = AnswerGrader.grade(exercise: exercise, userAnswer: transcript, courseId: session.courseId);
    if (result.isCorrect) return null;
    return result.positiveNoteFa ?? 'صدا واضح نبود. دوباره تلاش کن.';
  }

  bool _grading = false;

  Future<void> submitAnswer(String userAnswer, {bool forceCorrect = false}) async {
    if (_grading) return;
    _grading = true;
    try {
      await _gradeAnswer(userAnswer, forceCorrect: forceCorrect);
    } finally {
      _grading = false;
    }
  }

  Future<void> _gradeAnswer(String userAnswer, {required bool forceCorrect}) async {
    final s = activeSession;
    final ex = s?.currentExercise;
    if (s == null || ex == null || s.feedback != null) return;

    final verdict = AnswerGrader.grade(
      exercise: ex,
      userAnswer: userAnswer,
      courseId: s.courseId,
      forceCorrect: forceCorrect,
    );
    final isCorrect = verdict.isCorrect;

    String displayAnswer(String answer) {
      if (ex is ImageSelectExercise) {
        for (final option in ex.options) {
          if (option.conceptKey == answer && option.labelFa.isNotEmpty) return option.labelFa;
        }
      }
      return answer;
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
      if (activeSession?.currentExercise != ex) return;
      activeSession = s.copyWith(
        correctCount: s.correctCount + 1,
        feedback: AnswerFeedback(
          isCorrect: true,
          correctAnswer: displayAnswer(ex.correctAnswer),
          userAnswer: displayAnswer(userAnswer),
          grammarTipFa: ex.grammarTipFa,
          positiveNoteFa: verdict.positiveNoteFa,
        ),
      );
      notifyListeners();
    } else if (verdict.isSoClose && s.soCloseRetriesForCurrent < 2) {
      // Duolingo-style orange "So close!" partial answer prompt: 0 heart penalty, immediate retry!
      AudioFeedbackManager.instance.playSoftTap();
      if (activeSession?.currentExercise != ex) return;
      activeSession = s.copyWith(
        soCloseRetriesForCurrent: s.soCloseRetriesForCurrent + 1,
        feedback: AnswerFeedback(
          isCorrect: false,
          isSoClose: true,
          missingTokens: verdict.missingTokens,
          correctAnswer: displayAnswer(ex.correctAnswer),
          userAnswer: displayAnswer(userAnswer),
          grammarTipFa: ex.grammarTipFa,
          positiveNoteFa: verdict.positiveNoteFa,
        ),
      );
      notifyListeners();
    } else {
      AudioFeedbackManager.instance.playWrong();
      if (!s.isHeartRecovery && !unlimitedHearts) {
        await _repo.consumeHeart();
        await _reloadSnapshot();
      }
      await _repo.recordMistake(
        courseId: s.courseId,
        exercise: ex,
        userWrongAnswer: userAnswer,
      );
      await _reloadSnapshot();

      final ranOut = !s.isHeartRecovery && !unlimitedHearts && profile.hearts <= 0;
      if (activeSession?.currentExercise != ex) return;
      activeSession = s.copyWith(
        wrongCount: s.wrongCount + 1,
        outOfHearts: ranOut,
        victoryPoseSeed: ranOut ? _nextDefeatSeed() : s.victoryPoseSeed,
        feedback: AnswerFeedback(
          isCorrect: false,
          correctAnswer: displayAnswer(ex.correctAnswer),
          userAnswer: displayAnswer(userAnswer),
          grammarTipFa: ex.grammarTipFa,
        ),
      );
      notifyListeners();
    }
  }

  /// Persists mistakes automatically detected in Smart Coach chat into the Mistake Bank
  /// and reloads the in-memory mistakes list so the next chat turn's 3-line summary reflects them.
  Future<int> recordCoachChatMistakes({
    required String courseId,
    required List<CoachDetectedMistake> detectedMistakes,
  }) async {
    if (detectedMistakes.isEmpty) return 0;
    final saved = await _repo.recordCoachMistakes(
      courseId: courseId,
      detected: detectedMistakes,
    );
    if (saved > 0) {
      await _reloadSnapshot();
      notifyListeners();
    }
    return saved;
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
    if (latest != null && latest.currentExercise == ex && latest.feedback?.isLoadingAi == true) {
      activeSession = latest.copyWith(
        feedback: latest.feedback!.copyWith(
          aiExplanation: reply.text,
          isLoadingAi: false,
        ),
      );
      notifyListeners();
    }
  }

  bool _advancing = false;

  Future<void> advanceExercise({bool countAsCorrect = false}) async {
    if (_advancing || activeSession?.feedback?.isSoClose == true) return;
    _advancing = true;
    try {
      await _advanceExercise(countAsCorrect: countAsCorrect);
    } finally {
      _advancing = false;
    }
  }

  Future<void> _advanceExercise({required bool countAsCorrect}) async {
    final s = activeSession;
    if (s == null) return;
    final nextIdx = s.currentIndex + 1;
    final newCorrect = countAsCorrect ? s.correctCount + 1 : s.correctCount;

    if (nextIdx >= s.exercises.length) {
      _countdownTimer?.cancel();
      await AudioFeedbackManager.instance.stopSpeaking();

      // Compute untouched lessons in preceding units so finishing any lesson in a
      // jumped-to unit (e.g. Unit 28 Lesson 1) auto-completes Units 1..27 at Stage 1
      // (non-golden) without touching or downgrading already-completed/golden lessons.
      final sessionLevel = _courseLevelFromCode(
        s.sessionLevelCode ?? s.dynamicLevelCode,
      );
      final courseForSession = CurriculumRepository.getCourse(s.courseId);
      final unified = unifiedPathFor(s.courseId, sessionLevel);
      final allUnitsForLevel = unified?.allUnits ??
          courseForSession.sections
              .firstWhere(
                (sec) => sec.level == sessionLevel,
                orElse: () => courseForSession.sections.first,
              )
              .units;

      final targetLessonForPreceding = s.lessonId ?? s.jumpTargetLessonId;
      final precedingToAutoComplete = (targetLessonForPreceding != null &&
              targetLessonForPreceding.isNotEmpty)
          ? CurriculumProgression.precedingLessonIdsToMarkStageOne(
              allUnits: allUnitsForLevel,
              completedLessonId: targetLessonForPreceding,
              existingCompletions: completionCounts,
            )
          : const <String>[];

      final prevLessonCompletions =
          s.lessonId != null ? (completionCounts[s.lessonId!] ?? 0) : 0;
      final prevBossCompletions = s.unitIdForTimedBoss != null
          ? (timedChallenges[s.unitIdForTimedBoss!]?.completions ?? 0)
          : 0;
      final isFirstLessonCompletion =
          s.lessonId != null && prevLessonCompletions == 0;
      final isFirstBossCompletion =
          s.unitIdForTimedBoss != null && prevBossCompletions == 0;

      if (s.jumpTargetLessonId != null) {
        await _repo.unlockJumpHere(
          courseId: s.courseId,
          targetLessonId: s.jumpTargetLessonId!,
          precedingLessonIdsToAutoComplete: precedingToAutoComplete,
        );
      }

      final baseXp = s.unitIdForTimedBoss != null
          ? 40
          : (s.isHeartRecovery ? 15 : 20 + (newCorrect * 2));
      final elapsedSec = s.startedAtMillis > 0
          ? ((DateTime.now().millisecondsSinceEpoch - s.startedAtMillis) ~/ 1000)
              .clamp(5, 5999)
          : max(25, s.exercises.length * 14);
      final outcome = await _repo.completeLesson(
        courseId: s.courseId,
        lessonId: s.lessonId,
        unitIdForTimedBoss: s.unitIdForTimedBoss,
        baseXp: baseXp,
        correctCount: newCorrect,
        wrongCount: s.wrongCount,
        elapsedSeconds: elapsedSec,
        timedSecondsLeft: s.timedSecondsLeft ?? 0,
        isHeartRecovery: s.isHeartRecovery,
        precedingLessonIdsToAutoComplete:
            s.jumpTargetLessonId == null ? precedingToAutoComplete : const [],
      );

      // Determine the newly unlocked next lesson to smoothly scroll to when returning
      // to LearnPathScreen after a first-time completion (or jump checkpoint).
      final completedUnitId = s.sessionUnitId ??
          (targetLessonForPreceding != null
              ? CurriculumProgression.unitIdContainingLesson(
                  allUnitsForLevel,
                  targetLessonForPreceding,
                )
              : null);

      ({String unitId, String lessonId})? nextUnlocked;
      if (s.jumpTargetLessonId != null && completedUnitId != null) {
        nextUnlocked = (unitId: completedUnitId, lessonId: s.jumpTargetLessonId!);
      } else if (isFirstLessonCompletion || isFirstBossCompletion) {
        nextUnlocked = CurriculumProgression.nextUnlockedLessonAfterFirstCompletion(
          allUnits: allUnitsForLevel,
          completedLessonId: isFirstLessonCompletion ? s.lessonId : null,
          completedBossUnitId: isFirstBossCompletion ? s.unitIdForTimedBoss : null,
        );
      }

      if (nextUnlocked != null) {
        pendingPathScrollTarget = PendingPathScrollTarget(
          courseId: s.courseId,
          level: sessionLevel,
          unitId: nextUnlocked.unitId,
          lessonId: nextUnlocked.lessonId,
        );
      }

      // Keep the path anchor pinned to the newly unlocked unit (or completed unit)
      // so exiting the lesson never jumps back to Unit 1.
      final anchorUnitId = nextUnlocked?.unitId ?? completedUnitId;
      if (anchorUnitId != null && anchorUnitId.isNotEmpty) {
        await _repo.savePathAnchor(
          courseId: s.courseId,
          levelCode: sessionLevel.badge.toLowerCase(),
          unitId: anchorUnitId,
        );
      }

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
      unawaited(DynamicIconManager.applyStage(PandaIconStage.day1Sleep));
      unawaited(
        _syncHomeScreenWidget(
          isComeback: outcome.streakCelebration?.kind ==
              StreakCelebrationKind.comebackAfterBreak,
        ),
      );

      if (outcome.streakCelebration != null) {
        pendingStreakCelebration = outcome.streakCelebration;
      }
      if (outcome.questUpdate != null && outcome.questUpdate!.hasNewlyCompletedQuest) {
        pendingQuestProgress = outcome.questUpdate;
      }

      if (outcome.justBecameGolden) {
        AudioFeedbackManager.instance.playGoldenCelebration();
        goldenCelebrationTitle = s.titleFa;
      } else {
        AudioFeedbackManager.instance.playLessonCompleteFanfare();
      }

      if (MyketReviewPolicy.shouldTriggerAfterLesson(
        alreadyShown: settings.myketReviewPromptShown,
        hasFinishOutcome: true,
        isHeartRecovery: s.isHeartRecovery,
      )) {
        await AppPreferences.instance.markMyketReviewPromptShown();
        settings = settings.copyWith(myketReviewPromptShown: true);
        _pendingMyketReviewPrompt = true;
      }

      activeSession = s.copyWith(
        currentIndex: nextIdx,
        correctCount: newCorrect,
        clearFeedback: true,
        soCloseRetriesForCurrent: 0,
        finishOutcome: outcome,
        victoryPoseSeed: _nextCelebrationSeed(),
      );
      notifyListeners();
    } else {
      activeSession = s.copyWith(
        currentIndex: nextIdx,
        correctCount: newCorrect,
        clearFeedback: true,
        soCloseRetriesForCurrent: 0,
      );
      notifyListeners();
      _autoSpeakCurrentExercise();
    }
  }

  /// Atomically consumes the one-time Myket rating prompt trigger so the card
  /// is guaranteed to appear at most once per user across all languages/lessons.
  bool takePendingMyketReviewPrompt() {
    if (!_pendingMyketReviewPrompt) return false;
    _pendingMyketReviewPrompt = false;
    return true;
  }

  void exitSession() {
    _countdownTimer?.cancel();
    AudioFeedbackManager.instance.stopSpeaking();
    activeSession = null;
    goldenCelebrationTitle = null;
    notifyListeners();
  }

  void clearPendingPathScrollTarget() {
    pendingPathScrollTarget = null;
  }

  void dismissGoldenCelebration() {
    goldenCelebrationTitle = null;
    notifyListeners();
  }

  Future<void> _syncHomeScreenWidget({bool isComeback = false}) async {
    final today = AppPreferences.currentEpochDay();
    final completedToday = settings.streakActiveEpochDays.contains(today) ||
        (profile.lastActiveEpochDay >= today && profile.streakDays > 0);
    await MestraWidgetService.syncStreakWidget(
      streakDays: settings.isSignedIn ? profile.streakDays : 0,
      completedToday: settings.isSignedIn && completedToday,
      streakFreezes: settings.isSignedIn ? profile.streakFreezes : 0,
      isComeback: isComeback,
    );
  }

  void dismissStreakCelebration({bool offerWidgetIfEligible = true}) {
    final wasEvent = pendingStreakCelebration;
    pendingStreakCelebration = null;
    if (offerWidgetIfEligible &&
        wasEvent != null &&
        !settings.streakWidgetPromoShown &&
        profile.streakDays >= 1) {
      showWidgetPromoOverlay = true;
      settings = settings.copyWith(streakWidgetPromoShown: true);
      unawaited(AppPreferences.instance.markStreakWidgetPromoShown());
    }
    notifyListeners();
  }

  void openStreakWidgetPromo() {
    pendingStreakCelebration = null;
    showWidgetPromoOverlay = true;
    if (!settings.streakWidgetPromoShown) {
      settings = settings.copyWith(streakWidgetPromoShown: true);
      unawaited(AppPreferences.instance.markStreakWidgetPromoShown());
    }
    notifyListeners();
  }

  void dismissStreakWidgetPromo() {
    showWidgetPromoOverlay = false;
    notifyListeners();
  }

  /// Opens the interactive streak flame ignition animation (e.g. from the Streak sheet)
  /// so learners can replay the Day 1 or Freeze comeback ignition anytime.
  void openStreakCelebrationPreview({StreakCelebrationKind? kind}) {
    final today = todayEpochDay;
    final effectiveStreak = profile.streakDays > 0 ? profile.streakDays : 1;
    final resolvedKind = kind ?? StreakCelebrationKind.dayOneStart;
    final isFreeze = resolvedKind == StreakCelebrationKind.freezeSaved;
    pendingStreakCelebration = StreakCelebrationEvent(
      kind: resolvedKind,
      previousStreak: isFreeze ? (effectiveStreak - 1).clamp(0, 99999) : 0,
      newStreak: isFreeze ? effectiveStreak : 1,
      daysAway: resolvedKind == StreakCelebrationKind.comebackAfterBreak
          ? 3
          : (isFreeze ? 1 : 0),
      usedStreakFreeze: isFreeze,
      activeEpochDays: {...settings.streakActiveEpochDays, today},
      todayEpochDay: today,
    );
    notifyListeners();
  }

  void dismissQuestProgressOverlay() {
    pendingQuestProgress = null;
    notifyListeners();
  }

  // =========================================================================
  // QUESTS, SHOP, SOCIAL & SETTINGS
  // =========================================================================
  Future<int> claimQuest(String questId, {bool showSnackbar = true}) async {
    final res = await _repo.claimQuestRewardWithDetails(questId);
    await _reloadSnapshot();
    if (res.claimed) {
      if (pendingQuestProgress != null) {
        pendingQuestProgress = pendingQuestProgress!.markQuestClaimed(questId);
      }
      AudioFeedbackManager.instance.playSoftTap();
      notifyListeners();
    }
    if (showSnackbar) {
      showBanner(res.messageFa);
    }
    return res.claimed ? res.rewardGems : 0;
  }

  Future<int> claimMonthlyGrandBox({bool showSnackbar = true}) async {
    final res = await _repo.claimMonthlyChallengeGrandBox();
    await _reloadSnapshot();
    if (res.claimed) {
      AudioFeedbackManager.instance.playSoftTap();
      notifyListeners();
    }
    if (showSnackbar) {
      showBanner(res.messageFa);
    }
    return res.claimed ? res.rewardGems : 0;
  }

  Future<int> claimPathRewardBox(
    PathRewardChestSpec chest, {
    bool showSnackbar = false,
  }) async {
    final res = await _repo.claimPathRewardBox(chest);
    await _reloadSnapshot();
    if (res.claimed) {
      AudioFeedbackManager.instance.playSoftTap();
      notifyListeners();
    }
    if (showSnackbar) {
      showBanner(res.messageFa);
    }
    return res.claimed ? res.rewardGems : 0;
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
      if (entries.length == 1 && added == 1) {
        showBanner('واژه «${entries.first.word}» به مرور اضافه شد ✨');
      } else {
        showBanner('$added واژه جدید به برنامه مرور ۲ روز دیگر اضافه شد ✨');
      }
    } else {
      showBanner(
        entries.length == 1
            ? 'این واژه قبلاً در مرور تو ثبت شده است.'
            : 'این واژه‌ها قبلاً در برنامه مرور تو ثبت شده‌اند.',
      );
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
    AudioFeedbackManager.instance.playLessonCompleteFanfare();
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
    showBanner('آدرس سرور مِسترا ذخیره شد 🌐');
  }

  // =========================================================================
  // AUTH & CLOUD SYNC
  // =========================================================================
  void clearAuthError() {
    if (authError == null) return;
    authError = null;
    notifyListeners();
  }

  Future<OtpSendResponseDto?> sendPhoneOtp({required String phone}) async {
    if (authBusy) return null;
    otpRetryAfterSeconds = null;
    authBusy = true;
    authError = null;
    notifyListeners();
    try {
      final res = await _repo.sendPhoneOtp(phone: phone);
      if (!res.sent) {
        authError = 'پیامک ارسال نشد. دوباره تلاش کن.';
        return null;
      }
      return res;
    } on PolandApiException catch (e) {
      otpRetryAfterSeconds = e.retryAfterSeconds;
      authError = e.message;
      return null;
    } catch (_) {
      authError = 'ارسال پیامک ممکن نشد. اتصال اینترنت را بررسی کن و دوباره تلاش کن.';
      return null;
    } finally {
      authBusy = false;
      notifyListeners();
    }
  }

  Future<bool> verifyPhoneOtp({
    required String phone,
    required String code,
    String? displayName,
  }) async {
    if (authBusy) return false;
    authBusy = true;
    authError = null;
    notifyListeners();
    try {
      final msg = await _repo.verifyPhoneOtp(
        phone: phone,
        code: code,
        displayName: displayName ?? profile.displayName,
      );
      await _reloadSnapshot();
      guestMode = false;
      unawaited(_syncHomeScreenWidget());
      showBanner(msg);
      unawaited(ensureActiveLanguagePackReady());
      return true;
    } catch (e) {
      authError = e is PolandApiException ? e.message : 'ورود کامل نشد. اتصال اینترنت را بررسی کن و دوباره تلاش کن.';
      return false;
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

  Future<void> _resetSignedOutState() async {
    guestMode = false;
    _paidAccount = '';
    _countdownTimer?.cancel();
    AudioFeedbackManager.instance.stopSpeaking();
    activeSession = null;
    selectedTab = 0;
    pendingPathScrollTarget = null;
    goldenCelebrationTitle = null;
    pendingStreakCelebration = null;
    pendingQuestProgress = null;
    showWidgetPromoOverlay = false;
    _pendingMyketReviewPrompt = false;
    authError = null;
    await _reloadSnapshot();
    unawaited(_syncHomeScreenWidget());
  }

  Future<void> signOut() async {
    await _repo.signOut();
    await _resetSignedOutState();
    showBanner('از حساب کاربری خارج شدی. برای ادامه دوباره با شماره موبایل وارد شو.');
  }

  Future<void> deleteAccountPermanently() async {
    authBusy = true;
    notifyListeners();
    try {
      await _repo.deleteAccountPermanently();
      await _resetSignedOutState();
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
