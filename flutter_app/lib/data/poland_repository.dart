import 'dart:convert';
import 'dart:math';
import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'curriculum/cefr_vocab_bank_repository.dart';
import 'curriculum/curriculum_repository.dart';
import 'curriculum/distractor_quality_filter.dart';
import 'curriculum/exponential_review_engine.dart';
import 'curriculum/persian_pronunciation_engine.dart';
import 'local/app_preferences.dart';
import 'local/poland_database.dart';
import 'local/poland_entities.dart';
import 'models/coach_models.dart';
import 'models/models.dart';
import 'remote/poland_api_dtos.dart';
import 'remote/poland_api_service.dart';

extension _IterableFirstOrNull<T> on Iterable<T> {
  T? get firstOrNull => isEmpty ? null : first;
}

class PolandDataSnapshot {
  final UserProfileEntity profile;
  final Map<String, LessonProgressEntity> lessonProgress;
  final Map<String, UnitTimedChallengeEntity> timedChallenges;
  final List<MistakeEntity> mistakes;
  final List<DailyQuestEntity> dailyQuests;
  final List<SocialMemberEntity> socialMembers;
  final List<ReviewWordScheduleEntity> reviewSchedules;
  final AppSettingsSnapshot settings;

  const PolandDataSnapshot({
    required this.profile,
    required this.lessonProgress,
    required this.timedChallenges,
    required this.mistakes,
    required this.dailyQuests,
    required this.socialMembers,
    this.reviewSchedules = const [],
    required this.settings,
  });

  Map<String, int> get completionCounts =>
      lessonProgress.map((k, v) => MapEntry(k, v.completions));
}

class PolandRepository {
  PolandRepository({
    PolandDatabase? db,
    AppPreferences? prefs,
    PolandApiClient? api,
  })  : _db = db ?? PolandDatabase.instance,
        _prefs = prefs ?? AppPreferences.instance,
        _api = api ?? PolandApiClient();

  final PolandDatabase _db;
  final AppPreferences _prefs;
  final PolandApiClient _api;

  static String computeMistakeKey(String courseId, String targetText, String correctAnswer) {
    final raw =
        '${courseId.trim().toLowerCase()}|${targetText.trim().toLowerCase()}|${correctAnswer.trim().toLowerCase()}';
    final digest = sha256.convert(utf8.encode(raw)).toString();
    return digest.substring(0, 40);
  }

  static String computeReviewWordKey(String courseId, String targetText) {
    final raw = '${courseId.trim().toLowerCase()}|${targetText.trim().toLowerCase()}';
    final digest = sha256.convert(utf8.encode(raw)).toString();
    return '${courseId.trim().toLowerCase()}_${digest.substring(0, 24)}';
  }

  static String _generateFriendCode() {
    final rng = Random.secure();
    final num = 1000 + rng.nextInt(9000);
    return 'PLD-$num';
  }

  Future<PolandDataSnapshot> loadSnapshot() async {
    await ensureSeeded();
    final today = AppPreferences.currentEpochDay();
    final profile = (await _db.getProfile()) ?? UserProfileEntity(lastActiveEpochDay: today);
    final lessons = await _db.getAllLessonProgress();
    final timed = await _db.getAllTimedChallenges();
    final mistakes = await _db.getAllMistakes();
    final quests = await _db.getQuestsForDay(today);
    final social = await _db.getAllSocialMembers();
    final reviewSchedules = await _db.getAllReviewSchedules();
    final settings = await _prefs.load();

    return PolandDataSnapshot(
      profile: profile,
      lessonProgress: {for (final l in lessons) l.lessonId: l},
      timedChallenges: {for (final t in timed) t.unitId: t},
      mistakes: mistakes,
      dailyQuests: quests,
      socialMembers: social,
      reviewSchedules: reviewSchedules,
      settings: settings,
    );
  }

  Future<void> ensureSeeded() async {
    final today = AppPreferences.currentEpochDay();
    var profile = await _db.getProfile();
    if (profile == null) {
      profile = UserProfileEntity(
        id: 1,
        displayName: 'فراگیر مِسترا',
        friendCode: _generateFriendCode(),
        activeCourseId: 'en',
        totalXp: 0,
        weeklyXp: 0,
        leagueTier: LeagueTier.bronze.name.toUpperCase(),
        streakDays: 0,
        lastActiveEpochDay: 0,
        hearts: 5,
        maxHearts: 5,
        gems: 150,
        streakFreezes: 1,
      );
      await _db.upsertProfile(profile);
    }

    final existingQuests = await _db.getQuestsForDay(today);
    if (existingQuests.isEmpty) {
      final settings = await _prefs.load();
      await _db.upsertQuests(
        ProgressiveQuestGenerator.generateDailyQuests(
          todayEpochDay: today,
          activeDaysCount: settings.streakActiveEpochDays.length,
          streakDays: profile.streakDays,
          totalXp: profile.totalXp,
        ),
      );
    }

    final social = await _db.getAllSocialMembers();
    if (social.isEmpty) {
      await _db.replaceSocialMembers(_seedLeagueMembers(profile));
    }
  }

  List<SocialMemberEntity> _seedLeagueMembers(UserProfileEntity me) => [
        SocialMemberEntity(
          id: 'me',
          name: me.displayName,
          friendCode: me.friendCode,
          weeklyXp: me.weeklyXp,
          streakDays: me.streakDays,
          isFriend: false,
          isCurrentUser: true,
          avatarColorHex: 0xFF58CC02,
        ),
        const SocialMemberEntity(
          id: 'bot_sara',
          name: 'سارا محمدی',
          friendCode: 'PLD-7312',
          weeklyXp: 340,
          streakDays: 14,
          isFriend: false,
          avatarColorHex: 0xFF1CB0F6,
        ),
        const SocialMemberEntity(
          id: 'bot_ali',
          name: 'علی رضایی',
          friendCode: 'PLD-2948',
          weeklyXp: 285,
          streakDays: 9,
          isFriend: false,
          avatarColorHex: 0xFFFF9600,
        ),
        const SocialMemberEntity(
          id: 'bot_niloofar',
          name: 'نیلوفر کاظمی',
          friendCode: 'PLD-8841',
          weeklyXp: 240,
          streakDays: 11,
          isFriend: false,
          avatarColorHex: 0xFFCE82FF,
        ),
        const SocialMemberEntity(
          id: 'bot_parsa',
          name: 'پارسا احمدی',
          friendCode: 'PLD-5104',
          weeklyXp: 195,
          streakDays: 6,
          isFriend: false,
          avatarColorHex: 0xFF00CD9C,
        ),
        const SocialMemberEntity(
          id: 'bot_mina',
          name: 'مینا کریمی',
          friendCode: 'PLD-6429',
          weeklyXp: 150,
          streakDays: 5,
          isFriend: false,
          avatarColorHex: 0xFFFF4B4B,
        ),
        const SocialMemberEntity(
          id: 'bot_amir',
          name: 'امیرحسین نادری',
          friendCode: 'PLD-3790',
          weeklyXp: 115,
          streakDays: 4,
          isFriend: false,
          avatarColorHex: 0xFFFFC800,
        ),
        const SocialMemberEntity(
          id: 'bot_tara',
          name: 'تارا شریفی',
          friendCode: 'PLD-1985',
          weeklyXp: 80,
          streakDays: 3,
          isFriend: false,
          avatarColorHex: 0xFF1CB0F6,
        ),
      ];

  Future<void> switchCourse(String courseId) async {
    final p = await _db.getProfile();
    if (p == null) return;
    await _db.upsertProfile(p.copyWith(activeCourseId: courseId));
    _syncInBackground();
  }

  Future<void> updateDisplayName(String newName) async {
    final trimmed = newName.trim();
    if (trimmed.isEmpty) return;
    final p = await _db.getProfile();
    if (p == null) return;
    final updated = p.copyWith(displayName: trimmed);
    await _db.upsertProfile(updated);
    await _syncCurrentUserInSocial(updated);
    _syncInBackground();
  }

  Future<void> consumeHeart() async {
    final p = await _db.getProfile();
    if (p == null || p.hearts <= 0) return;
    await _db.upsertProfile(p.copyWith(hearts: (p.hearts - 1).clamp(0, p.maxHearts)));
  }

  Future<void> recoverHeart({int amount = 1}) async {
    final p = await _db.getProfile();
    if (p == null) return;
    await _db.upsertProfile(p.copyWith(hearts: (p.hearts + amount).clamp(0, p.maxHearts)));
  }

  /// Checks whether the active account can still use today's once-per-day free heart recovery.
  bool canUseFreeHeartRecoveryToday(UserProfileEntity profile) {
    final today = AppPreferences.currentEpochDay();
    return profile.lastFreeHeartRecoveryDay < today;
  }

  /// Claims today's free heart recovery, verified against PostgreSQL when signed in
  /// and persisted in the local DB immediately.
  Future<String> claimDailyFreeHeartRecovery() async {
    final today = AppPreferences.currentEpochDay();
    final profile = (await _db.getProfile()) ?? UserProfileEntity(lastActiveEpochDay: today);
    if (profile.lastFreeHeartRecoveryDay >= today) {
      throw const PolandApiException(
        409,
        'امروز قبلاً بازیابی رایگان جان را برای این حساب انجام داده‌ای. فردا دوباره می‌تونی استفاده کنی ❤️',
      );
    }

    final s = await _prefs.load();
    if (s.isSignedIn && s.isServerConfigured) {
      final remote = await _api.recoverFreeHeart(s.apiBaseUrl, s.authToken);
      await _applyRemoteProfileAuthoritatively(remote);
      return '۱ جان رایگان امروز از سرور بازیابی شد ❤️';
    }

    final updated = profile.copyWith(
      hearts: (profile.hearts + 1).clamp(0, profile.maxHearts),
      lastFreeHeartRecoveryDay: today,
    );
    await _db.upsertProfile(updated);
    return '۱ جان رایگان امروز بازیابی شد ❤️';
  }

  Future<void> recordMistake({
    required String courseId,
    required Exercise exercise,
    required String userWrongAnswer,
  }) async {
    if (exercise is MatchingPairsExercise ||
        exercise is VocabIntroExercise ||
        exercise is ImageSelectExercise ||
        exercise is ChatCompleteExercise) {
      return;
    }
    if (!DistractorQualityFilter.isCleanOptionText(exercise.targetText) ||
        !DistractorQualityFilter.isCleanOptionText(exercise.correctAnswer)) {
      return;
    }
    final key = computeMistakeKey(courseId, exercise.targetText, exercise.correctAnswer);
    final entity = MistakeEntity(
      mistakeKey: key,
      courseId: courseId,
      promptFa: exercise.promptFa,
      targetText: exercise.targetText,
      correctAnswer: exercise.correctAnswer,
      userWrongAnswer: userWrongAnswer,
      grammarTipFa: exercise.grammarTipFa,
      createdAtMillis: DateTime.now().millisecondsSinceEpoch,
    );
    await _db.upsertMistake(entity);

    final s = await _prefs.load();
    if (s.isSignedIn && s.isServerConfigured) {
      try {
        await _api.upsertMistake(
          s.apiBaseUrl,
          s.authToken,
          RemoteMistakeDto(
            mistakeKey: key,
            courseId: courseId,
            promptFa: entity.promptFa,
            targetText: entity.targetText,
            correctAnswer: entity.correctAnswer,
            userWrongAnswer: entity.userWrongAnswer,
            grammarTipFa: entity.grammarTipFa,
            createdAtMs: entity.createdAtMillis,
          ),
        );
      } catch (_) {}
    }
  }

  /// Auto-saves mistakes detected during Smart Coach ("Ora") conversations into the
  /// learner's Mistake Bank (deduplicated per course, bumping recency so recurring mistakes
  /// stay at the top of the 3-line Coach learner summary and Mistake Review).
  Future<int> recordCoachMistakes({
    required String courseId,
    required List<CoachDetectedMistake> detected,
  }) async {
    if (detected.isEmpty) return 0;
    final normCourse = courseId.trim().toLowerCase();
    if (normCourse.isEmpty) return 0;

    final s = await _prefs.load();
    final baseNow = DateTime.now().millisecondsSinceEpoch;
    var savedCount = 0;

    for (var i = 0; i < detected.length && i < CoachMistakeExtractor.maxMistakesPerTurn; i++) {
      final item = detected[i];
      final wrong = item.wrong.trim();
      final correct = item.correct.trim();
      if (wrong.isEmpty || correct.isEmpty) continue;
      if (wrong.toLowerCase() == correct.toLowerCase()) continue;
      if (!DistractorQualityFilter.isCleanOptionText(wrong) ||
          !DistractorQualityFilter.isCleanOptionText(correct)) {
        continue;
      }

      final key = computeMistakeKey(normCourse, wrong, correct);
      final tipFa = item.tipFa.trim().isNotEmpty
          ? item.tipFa.trim()
          : 'شکل درست: «$correct» (به‌جای «$wrong»)';
      final entity = MistakeEntity(
        mistakeKey: key,
        courseId: normCourse,
        promptFa: 'اصلاح خطای گفتگو با مربی اُرا',
        targetText: wrong,
        correctAnswer: correct,
        userWrongAnswer: wrong,
        grammarTipFa: tipFa,
        createdAtMillis: baseNow + i,
      );
      await _db.upsertMistake(entity);
      savedCount++;

      if (s.isSignedIn && s.isServerConfigured) {
        try {
          await _api.upsertMistake(
            s.apiBaseUrl,
            s.authToken,
            RemoteMistakeDto(
              mistakeKey: key,
              courseId: normCourse,
              promptFa: entity.promptFa,
              targetText: entity.targetText,
              correctAnswer: entity.correctAnswer,
              userWrongAnswer: entity.userWrongAnswer,
              grammarTipFa: entity.grammarTipFa,
              createdAtMs: entity.createdAtMillis,
            ),
          );
        } catch (_) {}
      }
    }
    return savedCount;
  }

  Future<void> removeMistake(String mistakeKey) async {
    await _db.deleteMistakeByKey(mistakeKey);
    final s = await _prefs.load();
    if (s.isSignedIn && s.isServerConfigured) {
      try {
        await _api.deleteMistake(s.apiBaseUrl, s.authToken, mistakeKey);
      } catch (_) {}
    }
  }

  Future<LessonFinishOutcome> completeLesson({
    required String courseId,
    String? lessonId,
    String? unitIdForTimedBoss,
    required int baseXp,
    required int correctCount,
    int wrongCount = 0,
    int elapsedSeconds = 60,
    int timedSecondsLeft = 0,
    bool isHeartRecovery = false,
    List<String> precedingLessonIdsToAutoComplete = const [],
  }) async {
    final nowMs = DateTime.now().millisecondsSinceEpoch;
    final today = AppPreferences.currentEpochDay();
    var profile = (await _db.getProfile()) ?? UserProfileEntity(lastActiveEpochDay: today);
    final accuracyPercent = LessonPerformanceFormatter.computeAccuracyPercent(
      correctCount: correctCount,
      wrongCount: wrongCount,
    );
    final clampedElapsedSeconds = elapsedSeconds.clamp(1, 5999);

    // Double XP boost check
    final hasDoubleXp = profile.doubleXpUntilMillis > nowMs;
    final earnedXp = hasDoubleXp ? baseXp * 2 : baseXp;
    const earnedGems = 0;

    // Streak calculation + rich Day 1 / Comeback / Freeze / Milestone transition event
    final currentSettings = await _prefs.load();
    final streakTransition = StreakTransitionCalculator.compute(
      previousStreak: profile.streakDays,
      previousLastActiveEpochDay: profile.lastActiveEpochDay,
      todayEpochDay: today,
      previousStreakFreezes: profile.streakFreezes,
      alreadyCelebratedToday: currentSettings.lastStreakCelebrationEpochDay >= today,
      existingActiveEpochDays: currentSettings.streakActiveEpochDays,
    );
    final newStreak = streakTransition.newStreak;
    if (streakTransition.newStreakFreezes != profile.streakFreezes) {
      profile = profile.copyWith(streakFreezes: streakTransition.newStreakFreezes);
    }

    var newCompletions = 0;
    var justBecameGolden = false;
    var isTimedNewRecord = false;

    if (lessonId != null && lessonId.isNotEmpty) {
      final existing = await _db.getLessonProgress(lessonId);
      final prev = existing?.completions ?? 0;
      newCompletions = prev + 1;
      final isNowGolden = newCompletions >= 4;
      justBecameGolden = prev < 4 && isNowGolden;
      await _db.upsertLessonProgress(
        LessonProgressEntity(
          lessonId: lessonId,
          courseId: courseId,
          completions: newCompletions,
          isGolden: isNowGolden,
          lastCompletedMillis: nowMs,
        ),
      );
      if (precedingLessonIdsToAutoComplete.isNotEmpty) {
        await _db.markLessonsCompletedStageOneIfUntouched(
          courseId: courseId,
          lessonIds: precedingLessonIdsToAutoComplete,
          nowMillis: nowMs,
        );
      }
      await _enrollLessonWordsIntoReview(
        courseId: courseId,
        lessonId: lessonId,
        todayEpochDay: today,
      );
    }

    if (unitIdForTimedBoss != null && unitIdForTimedBoss.isNotEmpty) {
      final existing = await _db.getTimedChallenge(unitIdForTimedBoss);
      final prevBest = existing?.bestSecondsLeft ?? 0;
      isTimedNewRecord = timedSecondsLeft > prevBest;
      await _db.upsertTimedChallenge(
        UnitTimedChallengeEntity(
          unitId: unitIdForTimedBoss,
          bestSecondsLeft: max(prevBest, timedSecondsLeft),
          completions: (existing?.completions ?? 0) + 1,
        ),
      );
    }

    final newWeeklyXp = profile.weeklyXp + earnedXp;
    final newTotalXp = profile.totalXp + earnedXp;
    final newTier = LeagueTier.fromWeeklyXp(newWeeklyXp).name.toUpperCase();
    var newHearts = profile.hearts;
    var newFreeHeartDay = profile.lastFreeHeartRecoveryDay;

    if (isHeartRecovery) {
      if (profile.lastFreeHeartRecoveryDay < today) {
        final s = await _prefs.load();
        if (s.isSignedIn && s.isServerConfigured) {
          try {
            final remote = await _api.recoverFreeHeart(s.apiBaseUrl, s.authToken);
            newHearts = remote.hearts.clamp(0, profile.maxHearts);
            newFreeHeartDay = max(today, remote.lastFreeHeartRecoveryDay);
          } on PolandApiException catch (e) {
            if (e.statusCode == 409) {
              newFreeHeartDay = today;
            } else {
              newHearts = (profile.hearts + 1).clamp(0, profile.maxHearts);
              newFreeHeartDay = today;
            }
          } catch (_) {
            newHearts = (profile.hearts + 1).clamp(0, profile.maxHearts);
            newFreeHeartDay = today;
          }
        } else {
          newHearts = (profile.hearts + 1).clamp(0, profile.maxHearts);
          newFreeHeartDay = today;
        }
      }
    }

    final updatedProfile = profile.copyWith(
      totalXp: newTotalXp,
      weeklyXp: newWeeklyXp,
      leagueTier: newTier,
      streakDays: newStreak,
      lastActiveEpochDay: today,
      hearts: newHearts,
      gems: profile.gems,
      lastFreeHeartRecoveryDay: newFreeHeartDay,
    );
    await _db.upsertProfile(updatedProfile);
    await _syncCurrentUserInSocial(updatedProfile);
    final questUpdate = await _incrementDailyQuests(
      today,
      xpDelta: earnedXp,
      lessonsDelta: 1,
      correctDelta: correctCount,
      accuracyPercent: accuracyPercent,
    );
    await _prefs.recordLessonActivityToday();
    if (streakTransition.celebration != null) {
      await _prefs.markStreakCelebratedToday(today);
    }

    // Push to Go backend if signed in
    final s = await _prefs.load();
    if (s.isSignedIn && s.isServerConfigured) {
      try {
        await _api.completeLesson(
          s.apiBaseUrl,
          s.authToken,
          lessonId: lessonId ?? (unitIdForTimedBoss ?? 'practice'),
          courseId: courseId,
          earnedXp: earnedXp,
          isTimedBoss: unitIdForTimedBoss != null,
          unitId: unitIdForTimedBoss ?? '',
          secondsLeft: timedSecondsLeft,
        );
        await _prefs.markSyncedNow();
      } catch (_) {}
    }

    return LessonFinishOutcome(
      xpEarned: earnedXp,
      gemsEarned: earnedGems,
      newCompletionCount: newCompletions,
      justBecameGolden: justBecameGolden,
      streakDays: newStreak,
      isTimedNewRecord: isTimedNewRecord,
      accuracyPercent: accuracyPercent,
      elapsedSeconds: clampedElapsedSeconds,
      streakCelebration: streakTransition.celebration,
      questUpdate: questUpdate,
    );
  }

  /// Jump-Here checkpoint unlock: marks the target unit's first lesson as unlocked
  /// and auto-marks untouched lessons in preceding units at Stage 1 (non-golden).
  Future<void> unlockJumpHere({
    required String courseId,
    required String targetLessonId,
    List<String> precedingLessonIdsToAutoComplete = const [],
  }) async {
    final nowMs = DateTime.now().millisecondsSinceEpoch;
    if (precedingLessonIdsToAutoComplete.isNotEmpty) {
      await _db.markLessonsCompletedStageOneIfUntouched(
        courseId: courseId,
        lessonIds: precedingLessonIdsToAutoComplete,
        nowMillis: nowMs,
      );
    }
    final existing = await _db.getLessonProgress(targetLessonId);
    if ((existing?.completions ?? 0) < 1) {
      await _db.upsertLessonProgress(
        LessonProgressEntity(
          lessonId: targetLessonId,
          courseId: courseId,
          completions: 1,
          isGolden: false,
          lastCompletedMillis: nowMs,
        ),
      );
    }
    _syncInBackground();
  }

  Future<void> savePathAnchor({
    required String courseId,
    required String levelCode,
    String? unitId,
  }) async {
    await _prefs.savePathAnchor(
      courseId: courseId,
      levelCode: levelCode,
      unitId: unitId,
    );
  }

  /// Automatically extracts words/phrases taught in a completed lesson and
  /// enrolls any new ones into the exponential review ladder (`Day 1 -> Day +2`).
  Future<int> _enrollLessonWordsIntoReview({
    required String courseId,
    required String lessonId,
    required int todayEpochDay,
  }) async {
    final course = CurriculumRepository.getCourse(courseId);
    LessonItem? matchedLesson;
    String cefrLevel = 'a1';
    for (final sec in course.sections) {
      for (final unit in sec.units) {
        for (final lesson in unit.lessons) {
          if (lesson.id == lessonId) {
            matchedLesson = lesson;
            cefrLevel = sec.level.badge.toLowerCase();
            break;
          }
        }
        if (matchedLesson != null) break;
      }
      if (matchedLesson != null) break;
    }
    if (matchedLesson == null) return 0;

    final extracted = ExponentialReviewEngine.extractWordsFromLesson(matchedLesson);
    if (extracted.isEmpty) return 0;

    final toInsert = <ReviewWordScheduleEntity>[];
    for (final w in extracted) {
      final key = computeReviewWordKey(courseId, w.targetText);
      final pron = PersianPronunciationEngine.transcribe(w.targetText, courseId);
      toInsert.add(
        ExponentialReviewEngine.createInitialSchedule(
          wordKey: key,
          courseId: courseId,
          cefrLevel: cefrLevel,
          targetText: w.targetText,
          meaningFa: w.meaningFa,
          pronunciationFa: pron,
          grammarTipFa: w.grammarTipFa,
          sourceLessonId: matchedLesson.id,
          sourceLessonTitleFa: matchedLesson.titleFa,
          todayEpochDay: todayEpochDay,
        ),
      );
    }
    return _db.insertReviewSchedulesIfAbsent(toInsert);
  }

  /// Enrolls a batch of CEFR vocabulary bank words into the exponential review
  /// ladder starting at Day 1 -> Day +2 (preserving any already-enrolled words).
  Future<int> enrollVocabBatch({
    required String courseId,
    required String levelCode,
    required List<CefrVocabEntry> entries,
    required String batchTitleFa,
    int? overrideTodayEpochDay,
  }) async {
    if (entries.isEmpty) return 0;
    final today = overrideTodayEpochDay ?? AppPreferences.currentEpochDay();
    final batchId = 'vocab_${courseId}_${levelCode}_d$today';
    final schedules = <ReviewWordScheduleEntity>[];
    for (final e in entries) {
      final pron = e.pronunciationFa.trim().isNotEmpty
          ? e.pronunciationFa.trim()
          : PersianPronunciationEngine.transcribe(e.word, courseId);
      final tip = e.exampleTarget.trim().isNotEmpty
          ? '${e.exampleTarget.trim()} — ${e.exampleFa.trim()}'
          : e.topicFa;
      schedules.add(
        ExponentialReviewEngine.createInitialSchedule(
          wordKey: computeReviewWordKey(courseId, e.word),
          courseId: courseId,
          cefrLevel: levelCode.toLowerCase(),
          targetText: e.word,
          meaningFa: e.meaningFa,
          pronunciationFa: pron,
          grammarTipFa: tip,
          sourceLessonId: batchId,
          sourceLessonTitleFa: batchTitleFa,
          todayEpochDay: today,
        ),
      );
    }
    return _db.insertReviewSchedulesIfAbsent(schedules);
  }

  /// Persists the updated exponential schedules after finishing Today's Review
  /// Session and rewards XP, gems, streak, and daily quests.
  Future<LessonFinishOutcome> saveReviewSessionResults({
    required String courseId,
    required List<ReviewWordScheduleEntity> updatedSchedules,
    required int uniqueCompletedCount,
    required int newlyGoldenCount,
  }) async {
    await _db.upsertReviewSchedules(updatedSchedules);
    final baseXp = 15 + (uniqueCompletedCount * 3) + (newlyGoldenCount * 10);
    return completeLesson(
      courseId: courseId,
      baseXp: baseXp,
      correctCount: uniqueCompletedCount,
    );
  }

  Future<LessonQuestUpdateEvent?> _incrementDailyQuests(
    int today, {
    required int xpDelta,
    required int lessonsDelta,
    required int correctDelta,
    required int accuracyPercent,
  }) async {
    var quests = await _db.getQuestsForDay(today);
    if (quests.isEmpty) {
      await ensureSeeded();
      quests = await _db.getQuestsForDay(today);
    }
    if (quests.isEmpty) return null;

    final monthInfo = PersianMonthInfo.fromDateTime(DateTime.now());
    final settings = await _prefs.load();
    final monthlyBefore = settings.monthlyQuestKey == monthInfo.monthKey
        ? settings.monthlyQuestPoints
        : 0;

    final eval = ProgressiveQuestGenerator.evaluateLessonProgress(
      currentQuests: quests,
      xpDelta: xpDelta,
      lessonsDelta: lessonsDelta,
      correctDelta: correctDelta,
      accuracyPercent: accuracyPercent,
      monthlyPointsBefore: monthlyBefore,
      monthInfo: monthInfo,
    );

    await _db.upsertQuests(eval.updatedQuests);
    if (eval.pointsEarnedThisLesson > 0) {
      await _prefs.addMonthlyQuestPoints(
        monthKey: monthInfo.monthKey,
        deltaPoints: eval.pointsEarnedThisLesson,
      );
    }
    return eval.overlayEvent;
  }

  Future<({bool claimed, int rewardGems, QuestBoxTier tier, String messageFa})>
      claimQuestRewardWithDetails(String questId) async {
    final today = AppPreferences.currentEpochDay();
    final quests = await _db.getQuestsForDay(today);
    final target = quests.where((q) => q.id == questId).firstOrNull;
    if (target == null) {
      return (
        claimed: false,
        rewardGems: 0,
        tier: QuestBoxTier.sapphire,
        messageFa: 'ماموریت پیدا نشد.',
      );
    }
    final tier = QuestBoxTier.fromQuest(target);
    if (target.claimed) {
      return (
        claimed: false,
        rewardGems: 0,
        tier: tier,
        messageFa: 'پاداش این ماموریت قبلاً دریافت شده است.',
      );
    }
    if (target.currentCount < target.targetCount) {
      return (
        claimed: false,
        rewardGems: 0,
        tier: tier,
        messageFa: 'ابتدا هدف ماموریت را کامل کن!',
      );
    }
    if (!await _db.claimDailyBox(target)) {
      return (claimed: false, rewardGems: 0, tier: tier,
          messageFa: 'این صندوق قبلاً باز شده است.');
    }
    _syncInBackground();
    return (
      claimed: true,
      rewardGems: target.rewardGems,
      tier: tier,
      messageFa: '+${target.rewardGems} الماس از ${tier.titleFa} دریافت شد! 💎',
    );
  }

  Future<String> claimQuestReward(String questId) async {
    final res = await claimQuestRewardWithDetails(questId);
    return res.messageFa;
  }

  Future<({bool claimed, int rewardGems, String messageFa})>
      claimMonthlyChallengeGrandBox() async {
    final monthInfo = PersianMonthInfo.fromDateTime(DateTime.now());
    final settings = await _prefs.load();
    final earned = settings.monthlyQuestKey == monthInfo.monthKey
        ? settings.monthlyQuestPoints
        : 0;
    final alreadyClaimed = settings.monthlyQuestKey == monthInfo.monthKey &&
        settings.monthlyGrandBoxClaimed;
    if (alreadyClaimed) {
      return (
        claimed: false,
        rewardGems: 0,
        messageFa: 'جعبه بزرگ این ماه قبلاً باز شده است.',
      );
    }
    if (earned < MonthlyChallengeSnapshot.defaultTargetPoints) {
      return (
        claimed: false,
        rewardGems: 0,
        messageFa: 'برای باز کردن جعبه بزرگ ماهانه باید به ۳۰ امتیاز مأموریت برسی!',
      );
    }
    final reward = QuestBoxTier.monthlyGrand.rewardGems;
    await _prefs.markMonthlyGrandBoxClaimed(monthInfo.monthKey);
    final p = await _db.getProfile();
    if (p != null) {
      await _db.upsertProfile(p.copyWith(gems: p.gems + reward));
    }
    _syncInBackground();
    return (
      claimed: true,
      rewardGems: reward,
      messageFa: '+$reward الماس از جعبه بزرگ ماهانه اُرا دریافت شد! 💎',
    );
  }

  /// Claims a tiered reward chest along the winding learning path (once per chest ID).
  Future<({bool claimed, int rewardGems, String messageFa})> claimPathRewardBox(
    PathRewardChestSpec chest,
  ) async {
    final settings = await _prefs.load();
    if (settings.claimedPathRewardBoxIds.contains(chest.id)) {
      return (
        claimed: false,
        rewardGems: 0,
        messageFa: 'این جعبه قبلاً باز شده است.',
      );
    }
    await _prefs.markPathRewardBoxClaimed(chest.id);
    final p = await _db.getProfile();
    if (p != null) {
      await _db.upsertProfile(p.copyWith(gems: p.gems + chest.rewardGems));
    }
    _syncInBackground();
    return (
      claimed: true,
      rewardGems: chest.rewardGems,
      messageFa: '+${chest.rewardGems} الماس از ${chest.tier.titleFa} دریافت شد! 💎',
    );
  }

  static const int heartRefillCostGems = 150;

  Future<String> buyShopOffer(ShopOffer offer) async {
    final p = await _db.getProfile();
    if (p == null) return 'پروفایل یافت نشد.';
    final isHeartRefill = offer.id.contains('heart') || offer.id.contains('refill');
    final effectiveCost = isHeartRefill ? heartRefillCostGems : offer.costGems;
    if (p.gems < effectiveCost) {
      return 'الماس کافی نداری! با تکمیل ماموریت‌های روزانه الماس بیشتری بگیر.';
    }
    UserProfileEntity updated = p.copyWith(gems: p.gems - effectiveCost);
    String msg;
    if (isHeartRefill) {
      if (p.hearts >= p.maxHearts) {
        return 'همه جان‌هات همین الان پرن ❤️';
      }
      updated = updated.copyWith(hearts: p.maxHearts);
      msg = 'هر ۵ جانت پر شد! ❤️';
    } else if (offer.id.contains('freeze')) {
      updated = updated.copyWith(streakFreezes: p.streakFreezes + 1);
      msg = 'یک محافظ استریک اضافه شد! ❄️';
    } else {
      final until = DateTime.now().millisecondsSinceEpoch + const Duration(minutes: 15).inMilliseconds;
      updated = updated.copyWith(doubleXpUntilMillis: until);
      msg = 'امتیاز ۲ برابر برای ۱۵ دقیقه فعال شد! ⚡';
    }
    await _db.upsertProfile(updated);
    _syncInBackground();
    return msg;
  }

  Future<String> addFriendByCode(String rawCode) async {
    final code = rawCode.trim().toUpperCase();
    if (code.length < 4) return 'کد دوستی نامعتبر است.';
    final s = await _prefs.load();
    if (s.isSignedIn && s.isServerConfigured) {
      try {
        final msg = await _api.addFriend(s.apiBaseUrl, s.authToken, code);
        await refreshLeaderboardFromServer();
        return msg;
      } catch (e) {
        return e.toString();
      }
    }

    // Local friend addition
    final members = await _db.getAllSocialMembers();
    final existing = members.where((m) => m.friendCode.toUpperCase() == code).firstOrNull;
    if (existing != null) {
      if (existing.id.startsWith('bot_')) return 'این حساب تمرینی است.';
      if (existing.isCurrentUser) return 'این کد دوستی خودت هست! ✨';
      await _db.upsertSocialMember(
        SocialMemberEntity(
          id: existing.id,
          name: existing.name,
          friendCode: existing.friendCode,
          weeklyXp: existing.weeklyXp,
          streakDays: existing.streakDays,
          isFriend: true,
          isCurrentUser: false,
          avatarColorHex: existing.avatarColorHex,
          lastNudgedEpochDay: existing.lastNudgedEpochDay,
        ),
      );
      return '${existing.name} به لیست دوستانت اضافه شد!';
    }
    await _db.upsertSocialMember(
      SocialMemberEntity(
        id: 'friend_$code',
        name: 'دوست مِسترا ($code)',
        friendCode: code,
        weeklyXp: 140,
        streakDays: 3,
        isFriend: true,
        avatarColorHex: 0xFF1CB0F6,
      ),
    );
    return 'دوست جدید با کد $code اضافه شد! 🤝';
  }

  Future<String> nudgeFriend(SocialMemberEntity member) async {
    final today = AppPreferences.currentEpochDay();
    if (member.lastNudgedEpochDay == today) {
      return 'امروز قبلاً به ${member.name} تلنگر فرستادی!';
    }
    final s = await _prefs.load();
    if (s.isSignedIn && s.isServerConfigured) {
      try {
        final msg = await _api.nudgeFriend(s.apiBaseUrl, s.authToken, member.id);
        await _db.upsertSocialMember(
          SocialMemberEntity(
            id: member.id,
            name: member.name,
            friendCode: member.friendCode,
            weeklyXp: member.weeklyXp,
            streakDays: member.streakDays,
            isFriend: member.isFriend,
            isCurrentUser: member.isCurrentUser,
            avatarColorHex: member.avatarColorHex,
            lastNudgedEpochDay: today,
          ),
        );
        return msg;
      } catch (e) {
        return e.toString();
      }
    }
    await _db.upsertSocialMember(
      SocialMemberEntity(
        id: member.id,
        name: member.name,
        friendCode: member.friendCode,
        weeklyXp: member.weeklyXp,
        streakDays: member.streakDays,
        isFriend: member.isFriend,
        isCurrentUser: member.isCurrentUser,
        avatarColorHex: member.avatarColorHex,
        lastNudgedEpochDay: today,
      ),
    );
    return 'تلنگر انگیزشی به ${member.name} ارسال شد! ✨🔥';
  }

  // =========================================================================
  // AUTH (PHONE OTP VIA MELIPAYAMAK) & CLOUD SYNC WITH GO BACKEND
  // =========================================================================

  String _resolveAuthBaseUrl(AppSettingsSnapshot s) {
    final configured = PolandApiClient.normalizeBaseUrl(s.apiBaseUrl);
    if (configured.isNotEmpty) return configured;
    if (kIsWeb) {
      final origin = Uri.base.origin;
      if (origin.startsWith('http://') || origin.startsWith('https://')) {
        return PolandApiClient.normalizeBaseUrl(origin);
      }
    }
    return '';
  }

  Future<OtpSendResponseDto> sendPhoneOtp({required String phone}) async {
    final s = await _prefs.load();
    final baseUrl = _resolveAuthBaseUrl(s);
    if (baseUrl.isEmpty) {
      throw const PolandApiException(0, 'آدرس سرور مِسترا تنظیم نشده است.');
    }
    return _api.sendPhoneOtp(baseUrl, phone: phone.trim());
  }

  Future<String> verifyPhoneOtp({
    required String phone,
    required String code,
    required String displayName,
  }) async {
    final s = await _prefs.load();
    final baseUrl = _resolveAuthBaseUrl(s);
    if (baseUrl.isEmpty) {
      throw const PolandApiException(0, 'آدرس سرور مِسترا تنظیم نشده است.');
    }
    final localProfile = await _db.getProfile();
    final res = await _api.verifyPhoneOtp(
      baseUrl,
      phone: phone.trim(),
      code: code.trim(),
      displayName: displayName.trim().isNotEmpty
          ? displayName.trim()
          : (localProfile?.displayName ?? 'فراگیر مِسترا'),
      activeCourseId: localProfile?.activeCourseId ?? 'en',
    );
    if (res.profile.id.trim().isEmpty || !AppPreferences.isSessionTokenActive(res.token)) {
      throw const PolandApiException(0, 'ورود کامل نشد. دوباره کد تأیید بگیر.');
    }
    await CurriculumRepository.ensureCourseLoaded(res.profile.activeCourseId);
    await _applyAuthResult(res);
    try {
      await syncNow();
    } catch (_) {
      // Auth session is already persisted; ignore non-fatal initial sync hiccup
    }
    return res.isNewUser
        ? 'خوش آمدی ${res.profile.displayName}! حساب مِسترا با شماره موبایل تو ساخته شد ✨'
        : 'خوش برگشتی ${res.profile.displayName}! پیشرفتت همگام شد ✨';
  }

  // =========================================================================
  // PROFILE AVATAR MANAGEMENT (40 Built-In Presets + Custom Uploads)
  // =========================================================================
  static final RegExp _presetIdPattern = RegExp(r'^preset:(0[1-9]|[1-3][0-9]|40)$');

  static bool isBuiltInPresetAvatar(String avatarUrl) =>
      _presetIdPattern.hasMatch(avatarUrl.trim());

  Future<String> setPresetAvatar(String presetId) async {
    final cleanId = presetId.trim();
    if (!isBuiltInPresetAvatar(cleanId)) {
      throw const PolandApiException(400, 'تصویر پیش‌فرض انتخاب‌شده معتبر نیست.');
    }
    final s = await _prefs.load();
    if (s.accountAvatarUrl.trim().isNotEmpty) {
      throw const PolandApiException(
        409,
        'برای تغییر عکس پروفایل، ابتدا روی دکمه «حذف عکس پروفایل» بزنید.',
      );
    }

    if (s.isSignedIn && s.isServerConfigured) {
      final remote = await _api.setPresetAvatar(s.apiBaseUrl, s.authToken, cleanId);
      await _prefs.setAccountAvatarUrl(remote.avatarUrl.isNotEmpty ? remote.avatarUrl : cleanId);
    } else {
      await _prefs.setAccountAvatarUrl(cleanId);
    }
    return 'تصویر پروفایل پیش‌فرض با موفقیت انتخاب شد ✨';
  }

  Future<String> uploadCustomAvatar(Uint8List bytes, String mimeType) async {
    final s = await _prefs.load();
    if (s.accountAvatarUrl.trim().isNotEmpty) {
      throw const PolandApiException(
        409,
        'برای تغییر عکس پروفایل، ابتدا روی دکمه «حذف عکس پروفایل» بزنید.',
      );
    }
    final dataUri = 'data:$mimeType;base64,${base64Encode(bytes)}';

    if (s.isSignedIn && s.isServerConfigured) {
      final remote = await _api.uploadCustomAvatar(s.apiBaseUrl, s.authToken, dataUri);
      await _prefs.setAccountAvatarUrl(remote.avatarUrl.isNotEmpty ? remote.avatarUrl : dataUri);
    } else {
      await _prefs.setAccountAvatarUrl(dataUri);
    }
    return 'عکس پروفایل اختصاصی شما با موفقیت ذخیره شد ✨';
  }

  /// Removes the current profile picture.
  /// - Custom user photo: deleted BOTH from the user's profile AND from the server.
  /// - One of the 40 built-in presets: NEVER deleted from the server, only detached from profile.
  Future<({bool deletedFromServer, String messageFa})> removeProfileAvatar() async {
    final s = await _prefs.load();
    final current = s.accountAvatarUrl.trim();
    if (current.isEmpty) {
      return (deletedFromServer: false, messageFa: 'هیچ عکس پروفایلی تنظیم نشده است.');
    }

    final wasBuiltInPreset = isBuiltInPresetAvatar(current);
    var deletedFromServer = !wasBuiltInPreset;

    if (s.isSignedIn && s.isServerConfigured) {
      final res = await _api.removeAvatar(s.apiBaseUrl, s.authToken);
      deletedFromServer = res.deletedFromServer;
    }

    await _prefs.setAccountAvatarUrl('');
    if (wasBuiltInPreset || !deletedFromServer) {
      return (
        deletedFromServer: false,
        messageFa: 'تصویر پیش‌فرض از پروفایل شما برداشته شد (فایل‌های پیش‌فرض روی سرور محفوظ می‌مانند).',
      );
    }
    return (
      deletedFromServer: true,
      messageFa: 'عکس پروفایل اختصاصی شما هم از پروفایل و هم از سرور حذف شد.',
    );
  }

  Future<void> _applyAuthResult(AuthResponseDto res) async {
    final prevSettings = await _prefs.load();
    final switchingFromOtherAccount =
        prevSettings.remoteUserId.isNotEmpty && prevSettings.remoteUserId != res.profile.id;

    // For existing accounts OR switching between accounts, wipe local learning tables first
    // so zero progress, mistakes, or heart limits ever leak between accounts!
    if (!res.isNewUser || switchingFromOtherAccount) {
      await _db.clearActiveAccountLearningData();
    }

    await _prefs.saveAuthSession(
      token: res.token,
      username: res.profile.username,
      userId: res.profile.id,
      email: res.profile.email,
      phone: res.profile.phone,
      avatarUrl: res.profile.avatarUrl,
      authProvider: res.profile.authProvider,
    );

    if (!res.isNewUser || switchingFromOtherAccount) {
      await _applyRemoteProfileAuthoritatively(res.profile);
    } else {
      await _mergeRemoteProfileIntoLocal(res.profile);
    }
  }

  /// Hydrates the local DB strictly from the authenticated user's remote record
  /// (used on login / reinstall / account switch so the account restores exact state).
  Future<void> _applyRemoteProfileAuthoritatively(RemoteProfileDto remote) async {
    final authoritative = UserProfileEntity(
      id: 1,
      displayName: remote.displayName.isNotEmpty ? remote.displayName : 'فراگیر مِسترا',
      friendCode: remote.friendCode.isNotEmpty ? remote.friendCode : _generateFriendCode(),
      activeCourseId: remote.activeCourseId.isNotEmpty ? remote.activeCourseId : 'en',
      totalXp: remote.totalXp,
      weeklyXp: remote.weeklyXp,
      leagueTier: LeagueTier.fromWeeklyXp(remote.weeklyXp).name.toUpperCase(),
      streakDays: remote.streakDays >= 0 ? remote.streakDays : 0,
      lastActiveEpochDay: remote.lastActiveDay > 0 ? remote.lastActiveDay : 0,
      hearts: remote.hearts.clamp(0, 5),
      maxHearts: 5,
      gems: remote.gems,
      streakFreezes: remote.streakFreezes,
      doubleXpUntilMillis: remote.doubleXpUntilMs,
      lastFreeHeartRecoveryDay: remote.lastFreeHeartRecoveryDay,
    );
    await _db.upsertProfile(authoritative);

    for (final entry in remote.lessonProgress.entries) {
      final courseId = _inferCourseIdFromLessonId(entry.key, authoritative.activeCourseId);
      await _db.upsertLessonProgress(
        LessonProgressEntity(
          lessonId: entry.key,
          courseId: courseId,
          completions: entry.value,
          isGolden: entry.value >= 4,
          lastCompletedMillis: DateTime.now().millisecondsSinceEpoch,
        ),
      );
    }

    for (final entry in remote.timedBestScores.entries) {
      await _db.upsertTimedChallenge(
        UnitTimedChallengeEntity(
          unitId: entry.key,
          bestSecondsLeft: entry.value,
          completions: 1,
        ),
      );
    }

    for (final m in remote.mistakes) {
      await _db.upsertMistake(
        MistakeEntity(
          mistakeKey: m.mistakeKey,
          courseId: m.courseId,
          promptFa: m.promptFa,
          targetText: m.targetText,
          correctAnswer: m.correctAnswer,
          userWrongAnswer: m.userWrongAnswer,
          grammarTipFa: m.grammarTipFa,
          createdAtMillis: m.createdAtMs,
        ),
      );
    }

    if (remote.dailyQuests.isNotEmpty) {
      await _db.upsertQuests(
        remote.dailyQuests
            .map((q) => DailyQuestEntity(
                  id: q.questId,
                  titleFa: q.titleFa,
                  subtitleFa: q.subtitleFa,
                  targetCount: q.targetCount,
                  currentCount: q.currentCount,
                  rewardGems: q.rewardGems,
                  claimed: q.claimed,
                  dateEpochDay: q.dateKey,
                ))
            .toList(),
      );
    }

    await ensureSeeded();
    await _syncCurrentUserInSocial(authoritative);
  }

  Future<void> _mergeRemoteProfileIntoLocal(RemoteProfileDto remote) async {
    final local = await _db.getProfile();
    final merged = UserProfileEntity(
      id: 1,
      displayName: remote.displayName.isNotEmpty
          ? remote.displayName
          : (local?.displayName ?? 'فراگیر مِسترا'),
      friendCode: remote.friendCode.isNotEmpty
          ? remote.friendCode
          : (local?.friendCode ?? _generateFriendCode()),
      activeCourseId: remote.activeCourseId.isNotEmpty
          ? remote.activeCourseId
          : (local?.activeCourseId ?? 'en'),
      totalXp: max(remote.totalXp, local?.totalXp ?? 0),
      weeklyXp: max(remote.weeklyXp, local?.weeklyXp ?? 0),
      leagueTier: LeagueTier.fromWeeklyXp(max(remote.weeklyXp, local?.weeklyXp ?? 0))
          .name
          .toUpperCase(),
      streakDays: max(remote.streakDays, local?.streakDays ?? 0),
      lastActiveEpochDay: max(remote.lastActiveDay, local?.lastActiveEpochDay ?? 0),
      hearts: remote.hearts.clamp(0, 5),
      maxHearts: 5,
      gems: max(remote.gems, local?.gems ?? 0),
      streakFreezes: max(remote.streakFreezes, local?.streakFreezes ?? 0),
      doubleXpUntilMillis: max(remote.doubleXpUntilMs, local?.doubleXpUntilMillis ?? 0),
      lastFreeHeartRecoveryDay: max(
        remote.lastFreeHeartRecoveryDay,
        local?.lastFreeHeartRecoveryDay ?? 0,
      ),
    );
    await _db.upsertProfile(merged);
    await _syncCurrentUserInSocial(merged);

    for (final entry in remote.lessonProgress.entries) {
      final existing = await _db.getLessonProgress(entry.key);
      final best = max(existing?.completions ?? 0, entry.value);
      final courseId = _inferCourseIdFromLessonId(entry.key, merged.activeCourseId);
      await _db.upsertLessonProgress(
        LessonProgressEntity(
          lessonId: entry.key,
          courseId: courseId,
          completions: best,
          isGolden: best >= 4,
          lastCompletedMillis: existing?.lastCompletedMillis ?? DateTime.now().millisecondsSinceEpoch,
        ),
      );
    }

    for (final entry in remote.timedBestScores.entries) {
      final existing = await _db.getTimedChallenge(entry.key);
      await _db.upsertTimedChallenge(
        UnitTimedChallengeEntity(
          unitId: entry.key,
          bestSecondsLeft: max(existing?.bestSecondsLeft ?? 0, entry.value),
          completions: max(existing?.completions ?? 0, 1),
        ),
      );
    }

    for (final m in remote.mistakes) {
      await _db.upsertMistake(
        MistakeEntity(
          mistakeKey: m.mistakeKey,
          courseId: m.courseId,
          promptFa: m.promptFa,
          targetText: m.targetText,
          correctAnswer: m.correctAnswer,
          userWrongAnswer: m.userWrongAnswer,
          grammarTipFa: m.grammarTipFa,
          createdAtMillis: m.createdAtMs,
        ),
      );
    }
  }

  String _inferCourseIdFromLessonId(String lessonId, String fallback) {
    final lower = lessonId.toLowerCase();
    for (final s in CurriculumRepository.courseSummaries) {
      if (lower.startsWith('${s.id}_') || lower.startsWith('dv_${s.id}_')) {
        return s.id;
      }
    }
    for (final c in CurriculumRepository.allCourses) {
      if (lower.startsWith('${c.id}_') || lower.startsWith('dv_${c.id}_')) {
        return c.id;
      }
    }
    return fallback;
  }

  Future<bool> _stillSignedInAs(AppSettingsSnapshot expected) async {
    final current = await _prefs.load();
    return current.hasActiveSession &&
        current.authToken == expected.authToken &&
        current.remoteUserId == expected.remoteUserId &&
        current.apiBaseUrl == expected.apiBaseUrl;
  }

  Future<String> syncNow() async {
    final s = await _prefs.load();
    final baseUrl = _resolveAuthBaseUrl(s);
    if (!s.isSignedIn || baseUrl.isEmpty) {
      return 'حالت آفلاین فعال است (برای همگام‌سازی ابری وارد حساب شوید).';
    }
    final snap = await loadSnapshot();
    if (snap.settings.authToken != s.authToken) return 'حساب تغییر کرد.';
    final payload = {
      'displayName': snap.profile.displayName,
      'activeCourseId': snap.profile.activeCourseId,
      'totalXp': snap.profile.totalXp,
      'weeklyXp': snap.profile.weeklyXp,
      'streakDays': snap.profile.streakDays,
      'lastActiveDay': snap.profile.lastActiveEpochDay,
      'hearts': snap.profile.hearts,
      'gems': snap.profile.gems,
      'streakFreezes': snap.profile.streakFreezes,
      'doubleXpUntilMs': snap.profile.doubleXpUntilMillis,
      'lastFreeHeartRecoveryDay': snap.profile.lastFreeHeartRecoveryDay,
      'lessonProgress': snap.lessonProgress.map((k, v) => MapEntry(k, v.completions)),
      'timedBestScores': snap.timedChallenges.map((k, v) => MapEntry(k, v.bestSecondsLeft)),
      'mistakes': snap.mistakes
          .map((m) => RemoteMistakeDto(
                mistakeKey: m.mistakeKey,
                courseId: m.courseId,
                promptFa: m.promptFa,
                targetText: m.targetText,
                correctAnswer: m.correctAnswer,
                userWrongAnswer: m.userWrongAnswer,
                grammarTipFa: m.grammarTipFa,
                createdAtMs: m.createdAtMillis,
              ).toJson())
          .toList(),
      'dailyQuests': snap.dailyQuests
          .map((q) => RemoteQuestDto(
                questId: q.id,
                dateKey: q.dateEpochDay,
                titleFa: q.titleFa,
                subtitleFa: q.subtitleFa,
                targetCount: q.targetCount,
                currentCount: q.currentCount,
                rewardGems: q.rewardGems,
                claimed: q.claimed,
              ).toJson())
          .toList(),
    };

    final remote = await _api.syncProfile(baseUrl, s.authToken, payload);
    if (!await _stillSignedInAs(s)) return 'حساب تغییر کرد.';
    await _mergeRemoteProfileIntoLocal(remote);
    await refreshLeaderboardFromServer();
    if (!await _stillSignedInAs(s)) return 'حساب تغییر کرد.';
    await _prefs.markSyncedNow();
    return 'همگام‌سازی با سرور مِسترا با موفقیت انجام شد ☁️✨';
  }

  Future<void> refreshLeaderboardFromServer() async {
    final s = await _prefs.load();
    if (!s.isSignedIn || !s.isServerConfigured) return;
    try {
      final entries = await _api.getWeeklyLeaderboard(s.apiBaseUrl, s.authToken);
      if (entries.isEmpty || !await _stillSignedInAs(s)) return;
      const palette = [
        0xFF58CC02, 0xFF1CB0F6, 0xFFFF9600, 0xFFCE82FF, 0xFF00CD9C, 0xFFFF4B4B, 0xFFFFC800
      ];
      final mapped = <SocialMemberEntity>[];
      for (var i = 0; i < entries.length; i++) {
        final e = entries[i];
        mapped.add(
          SocialMemberEntity(
            id: e.userId,
            name: e.displayName,
            friendCode: e.friendCode,
            weeklyXp: e.weeklyXp,
            streakDays: e.streakDays,
            isFriend: e.isFriend,
            isCurrentUser: e.isCurrentUser,
            avatarColorHex: palette[i % palette.length],
          ),
        );
      }
      await _db.replaceSocialMembers(mapped);
    } catch (_) {}
  }

  /// Checks whether the active session is still accepted by the server.
  /// Returns `false` ONLY when the server explicitly rejects the session with HTTP 401
  /// (expired/revoked token or deleted account), or when no local active token exists.
  /// Offline / transient network errors keep the valid local session active (`true`).
  Future<bool> verifyActiveSessionWithServer() async {
    final s = await _prefs.load();
    if (!s.hasActiveSession) return false;
    final baseUrl = _resolveAuthBaseUrl(s);
    if (baseUrl.isEmpty) return true;
    try {
      final remote = await _api.getProfile(baseUrl, s.authToken);
      if (!await _stillSignedInAs(s)) return true;
      await _mergeRemoteProfileIntoLocal(remote);
      return true;
    } on PolandApiException catch (e) {
      if (e.statusCode == 401 && await _stillSignedInAs(s)) {
        await signOut();
        return false;
      }
      return true;
    } catch (_) {
      return true;
    }
  }

  /// Signs out cleanly and clears active-account learning tables from the local device
  /// so no private progress or data remains exposed to a subsequent user on this device.
  Future<void> signOut() async {
    await _prefs.clearAuthSession(resetOnboarding: true);
    await _db.clearActiveAccountLearningData();
    await ensureSeeded();
  }

  Future<void> deleteAccountPermanently() async {
    final s = await _prefs.load();
    final accountKey = s.remoteUserId.isNotEmpty ? s.remoteUserId : 'guest';
    if (s.isSignedIn && s.isServerConfigured) {
      await _api.deleteAccount(s.apiBaseUrl, s.authToken);
    }
    await _prefs.clearLearnerPreferences();
    await _db.clearCoachDataForAccount(accountKey);
    await _db.clearActiveAccountLearningData();
    await _prefs.clearAuthSession(resetOnboarding: true);
    await ensureSeeded();
  }

  Future<void> _syncCurrentUserInSocial(UserProfileEntity profile) async {
    final members = await _db.getAllSocialMembers();
    final me = members.where((m) => m.isCurrentUser).firstOrNull;
    await _db.upsertSocialMember(
      SocialMemberEntity(
        id: me?.id ?? 'me',
        name: profile.displayName,
        friendCode: profile.friendCode,
        weeklyXp: profile.weeklyXp,
        streakDays: profile.streakDays,
        isFriend: false,
        isCurrentUser: true,
        avatarColorHex: 0xFF58CC02,
      ),
    );
  }

  void _syncInBackground() {
    syncNow().catchError((_) => '');
  }
}
