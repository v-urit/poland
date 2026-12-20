class UserProfileEntity {
  final int id;
  final String displayName;
  final String friendCode;
  final String activeCourseId;
  final int totalXp;
  final int weeklyXp;
  final String leagueTier;
  final int streakDays;
  final int lastActiveEpochDay;
  final int hearts;
  final int maxHearts;
  final int gems;
  final int streakFreezes;
  final int doubleXpUntilMillis;
  final int lastFreeHeartRecoveryDay;

  const UserProfileEntity({
    this.id = 1,
    this.displayName = 'فراگیر مِسترا',
    this.friendCode = 'PLD-4821',
    this.activeCourseId = 'en',
    this.totalXp = 0,
    this.weeklyXp = 0,
    this.leagueTier = 'BRONZE',
    this.streakDays = 1,
    this.lastActiveEpochDay = 0,
    this.hearts = 5,
    this.maxHearts = 5,
    this.gems = 150,
    this.streakFreezes = 1,
    this.doubleXpUntilMillis = 0,
    this.lastFreeHeartRecoveryDay = 0,
  });

  UserProfileEntity copyWith({
    int? id,
    String? displayName,
    String? friendCode,
    String? activeCourseId,
    int? totalXp,
    int? weeklyXp,
    String? leagueTier,
    int? streakDays,
    int? lastActiveEpochDay,
    int? hearts,
    int? maxHearts,
    int? gems,
    int? streakFreezes,
    int? doubleXpUntilMillis,
    int? lastFreeHeartRecoveryDay,
  }) {
    return UserProfileEntity(
      id: id ?? this.id,
      displayName: displayName ?? this.displayName,
      friendCode: friendCode ?? this.friendCode,
      activeCourseId: activeCourseId ?? this.activeCourseId,
      totalXp: totalXp ?? this.totalXp,
      weeklyXp: weeklyXp ?? this.weeklyXp,
      leagueTier: leagueTier ?? this.leagueTier,
      streakDays: streakDays ?? this.streakDays,
      lastActiveEpochDay: lastActiveEpochDay ?? this.lastActiveEpochDay,
      hearts: hearts ?? this.hearts,
      maxHearts: maxHearts ?? this.maxHearts,
      gems: gems ?? this.gems,
      streakFreezes: streakFreezes ?? this.streakFreezes,
      doubleXpUntilMillis: doubleXpUntilMillis ?? this.doubleXpUntilMillis,
      lastFreeHeartRecoveryDay: lastFreeHeartRecoveryDay ?? this.lastFreeHeartRecoveryDay,
    );
  }

  Map<String, Object?> toMap() => {
        'id': id,
        'displayName': displayName,
        'friendCode': friendCode,
        'activeCourseId': activeCourseId,
        'totalXp': totalXp,
        'weeklyXp': weeklyXp,
        'leagueTier': leagueTier,
        'streakDays': streakDays,
        'lastActiveEpochDay': lastActiveEpochDay,
        'hearts': hearts,
        'maxHearts': maxHearts,
        'gems': gems,
        'streakFreezes': streakFreezes,
        'doubleXpUntilMillis': doubleXpUntilMillis,
        'lastFreeHeartRecoveryDay': lastFreeHeartRecoveryDay,
      };

  factory UserProfileEntity.fromMap(Map<String, Object?> m) => UserProfileEntity(
        id: (m['id'] as num?)?.toInt() ?? 1,
        displayName: (m['displayName'] as String?) ?? 'فراگیر مِسترا',
        friendCode: (m['friendCode'] as String?) ?? 'PLD-4821',
        activeCourseId: (m['activeCourseId'] as String?) ?? 'en',
        totalXp: (m['totalXp'] as num?)?.toInt() ?? 0,
        weeklyXp: (m['weeklyXp'] as num?)?.toInt() ?? 0,
        leagueTier: (m['leagueTier'] as String?) ?? 'BRONZE',
        streakDays: (m['streakDays'] as num?)?.toInt() ?? 1,
        lastActiveEpochDay: (m['lastActiveEpochDay'] as num?)?.toInt() ?? 0,
        hearts: (m['hearts'] as num?)?.toInt() ?? 5,
        maxHearts: (m['maxHearts'] as num?)?.toInt() ?? 5,
        gems: (m['gems'] as num?)?.toInt() ?? 150,
        streakFreezes: (m['streakFreezes'] as num?)?.toInt() ?? 1,
        doubleXpUntilMillis: (m['doubleXpUntilMillis'] as num?)?.toInt() ?? 0,
        lastFreeHeartRecoveryDay: (m['lastFreeHeartRecoveryDay'] as num?)?.toInt() ?? 0,
      );
}

class LessonProgressEntity {
  final String lessonId;
  final String courseId;
  final int completions;
  final bool isGolden;
  final int lastCompletedMillis;

  const LessonProgressEntity({
    required this.lessonId,
    required this.courseId,
    this.completions = 0,
    this.isGolden = false,
    this.lastCompletedMillis = 0,
  });

  Map<String, Object?> toMap() => {
        'lessonId': lessonId,
        'courseId': courseId,
        'completions': completions,
        'isGolden': isGolden ? 1 : 0,
        'lastCompletedMillis': lastCompletedMillis,
      };

  factory LessonProgressEntity.fromMap(Map<String, Object?> m) => LessonProgressEntity(
        lessonId: m['lessonId'] as String,
        courseId: m['courseId'] as String,
        completions: (m['completions'] as num?)?.toInt() ?? 0,
        isGolden: ((m['isGolden'] as num?)?.toInt() ?? 0) == 1,
        lastCompletedMillis: (m['lastCompletedMillis'] as num?)?.toInt() ?? 0,
      );
}

class UnitTimedChallengeEntity {
  final String unitId;
  final int bestSecondsLeft;
  final int completions;

  const UnitTimedChallengeEntity({
    required this.unitId,
    this.bestSecondsLeft = 0,
    this.completions = 0,
  });

  Map<String, Object?> toMap() => {
        'unitId': unitId,
        'bestSecondsLeft': bestSecondsLeft,
        'completions': completions,
      };

  factory UnitTimedChallengeEntity.fromMap(Map<String, Object?> m) => UnitTimedChallengeEntity(
        unitId: m['unitId'] as String,
        bestSecondsLeft: (m['bestSecondsLeft'] as num?)?.toInt() ?? 0,
        completions: (m['completions'] as num?)?.toInt() ?? 0,
      );
}

class MistakeEntity {
  final int id;
  final String mistakeKey;
  final String courseId;
  final String promptFa;
  final String targetText;
  final String correctAnswer;
  final String userWrongAnswer;
  final String grammarTipFa;
  final int createdAtMillis;

  const MistakeEntity({
    this.id = 0,
    required this.mistakeKey,
    required this.courseId,
    required this.promptFa,
    required this.targetText,
    required this.correctAnswer,
    required this.userWrongAnswer,
    required this.grammarTipFa,
    required this.createdAtMillis,
  });

  Map<String, Object?> toMap() => {
        if (id > 0) 'id': id,
        'mistakeKey': mistakeKey,
        'courseId': courseId,
        'promptFa': promptFa,
        'targetText': targetText,
        'correctAnswer': correctAnswer,
        'userWrongAnswer': userWrongAnswer,
        'grammarTipFa': grammarTipFa,
        'createdAtMillis': createdAtMillis,
      };

  factory MistakeEntity.fromMap(Map<String, Object?> m) => MistakeEntity(
        id: (m['id'] as num?)?.toInt() ?? 0,
        mistakeKey: (m['mistakeKey'] as String?) ?? '',
        courseId: (m['courseId'] as String?) ?? 'en',
        promptFa: (m['promptFa'] as String?) ?? '',
        targetText: (m['targetText'] as String?) ?? '',
        correctAnswer: (m['correctAnswer'] as String?) ?? '',
        userWrongAnswer: (m['userWrongAnswer'] as String?) ?? '',
        grammarTipFa: (m['grammarTipFa'] as String?) ?? '',
        createdAtMillis: (m['createdAtMillis'] as num?)?.toInt() ?? 0,
      );
}

class DailyQuestEntity {
  final String id;
  final String titleFa;
  final String subtitleFa;
  final int targetCount;
  final int currentCount;
  final int rewardGems;
  final bool claimed;
  final int dateEpochDay;

  const DailyQuestEntity({
    required this.id,
    required this.titleFa,
    required this.subtitleFa,
    required this.targetCount,
    this.currentCount = 0,
    required this.rewardGems,
    this.claimed = false,
    required this.dateEpochDay,
  });

  DailyQuestEntity copyWith({
    int? currentCount,
    int? rewardGems,
    bool? claimed,
  }) =>
      DailyQuestEntity(
        id: id,
        titleFa: titleFa,
        subtitleFa: subtitleFa,
        targetCount: targetCount,
        currentCount: currentCount ?? this.currentCount,
        rewardGems: rewardGems ?? this.rewardGems,
        claimed: claimed ?? this.claimed,
        dateEpochDay: dateEpochDay,
      );

  Map<String, Object?> toMap() => {
        'id': id,
        'titleFa': titleFa,
        'subtitleFa': subtitleFa,
        'targetCount': targetCount,
        'currentCount': currentCount,
        'rewardGems': rewardGems,
        'claimed': claimed ? 1 : 0,
        'dateEpochDay': dateEpochDay,
      };

  factory DailyQuestEntity.fromMap(Map<String, Object?> m) => DailyQuestEntity(
        id: m['id'] as String,
        titleFa: (m['titleFa'] as String?) ?? '',
        subtitleFa: (m['subtitleFa'] as String?) ?? '',
        targetCount: (m['targetCount'] as num?)?.toInt() ?? 1,
        currentCount: (m['currentCount'] as num?)?.toInt() ?? 0,
        rewardGems: (m['rewardGems'] as num?)?.toInt() ?? 20,
        claimed: ((m['claimed'] as num?)?.toInt() ?? 0) == 1,
        dateEpochDay: (m['dateEpochDay'] as num?)?.toInt() ?? 0,
      );
}

class SocialMemberEntity {
  final String id;
  final String name;
  final String friendCode;
  final int weeklyXp;
  final int streakDays;
  final bool isFriend;
  final bool isCurrentUser;
  final int avatarColorHex;
  final int lastNudgedEpochDay;

  const SocialMemberEntity({
    required this.id,
    required this.name,
    required this.friendCode,
    required this.weeklyXp,
    required this.streakDays,
    this.isFriend = false,
    this.isCurrentUser = false,
    this.avatarColorHex = 0xFF58CC02,
    this.lastNudgedEpochDay = 0,
  });

  Map<String, Object?> toMap() => {
        'id': id,
        'name': name,
        'friendCode': friendCode,
        'weeklyXp': weeklyXp,
        'streakDays': streakDays,
        'isFriend': isFriend ? 1 : 0,
        'isCurrentUser': isCurrentUser ? 1 : 0,
        'avatarColorHex': avatarColorHex,
        'lastNudgedEpochDay': lastNudgedEpochDay,
      };

  factory SocialMemberEntity.fromMap(Map<String, Object?> m) => SocialMemberEntity(
        id: m['id'] as String,
        name: (m['name'] as String?) ?? '',
        friendCode: (m['friendCode'] as String?) ?? '',
        weeklyXp: (m['weeklyXp'] as num?)?.toInt() ?? 0,
        streakDays: (m['streakDays'] as num?)?.toInt() ?? 0,
        isFriend: ((m['isFriend'] as num?)?.toInt() ?? 0) == 1,
        isCurrentUser: ((m['isCurrentUser'] as num?)?.toInt() ?? 0) == 1,
        avatarColorHex: (m['avatarColorHex'] as num?)?.toInt() ?? 0xFF58CC02,
        lastNudgedEpochDay: (m['lastNudgedEpochDay'] as num?)?.toInt() ?? 0,
      );
}

class ReviewWordScheduleEntity {
  final String wordKey;
  final String courseId;
  final String cefrLevel;
  final String targetText;
  final String meaningFa;
  final String pronunciationFa;
  final String grammarTipFa;
  final String sourceLessonId;
  final String sourceLessonTitleFa;
  final int intervalDays;
  final int learnedEpochDay;
  final int lastReviewedEpochDay;
  final int dueDateEpochDay;
  final bool isGolden;
  final int reviewCount;
  final int mistakeCount;

  const ReviewWordScheduleEntity({
    required this.wordKey,
    required this.courseId,
    this.cefrLevel = 'a1',
    required this.targetText,
    required this.meaningFa,
    this.pronunciationFa = '',
    this.grammarTipFa = '',
    this.sourceLessonId = '',
    this.sourceLessonTitleFa = '',
    this.intervalDays = 2,
    required this.learnedEpochDay,
    required this.lastReviewedEpochDay,
    required this.dueDateEpochDay,
    this.isGolden = false,
    this.reviewCount = 0,
    this.mistakeCount = 0,
  });

  ReviewWordScheduleEntity copyWith({
    int? intervalDays,
    int? lastReviewedEpochDay,
    int? dueDateEpochDay,
    bool? isGolden,
    int? reviewCount,
    int? mistakeCount,
    String? pronunciationFa,
    String? grammarTipFa,
  }) {
    return ReviewWordScheduleEntity(
      wordKey: wordKey,
      courseId: courseId,
      cefrLevel: cefrLevel,
      targetText: targetText,
      meaningFa: meaningFa,
      pronunciationFa: pronunciationFa ?? this.pronunciationFa,
      grammarTipFa: grammarTipFa ?? this.grammarTipFa,
      sourceLessonId: sourceLessonId,
      sourceLessonTitleFa: sourceLessonTitleFa,
      intervalDays: intervalDays ?? this.intervalDays,
      learnedEpochDay: learnedEpochDay,
      lastReviewedEpochDay: lastReviewedEpochDay ?? this.lastReviewedEpochDay,
      dueDateEpochDay: dueDateEpochDay ?? this.dueDateEpochDay,
      isGolden: isGolden ?? this.isGolden,
      reviewCount: reviewCount ?? this.reviewCount,
      mistakeCount: mistakeCount ?? this.mistakeCount,
    );
  }

  Map<String, Object?> toMap() => {
        'wordKey': wordKey,
        'courseId': courseId,
        'cefrLevel': cefrLevel,
        'targetText': targetText,
        'meaningFa': meaningFa,
        'pronunciationFa': pronunciationFa,
        'grammarTipFa': grammarTipFa,
        'sourceLessonId': sourceLessonId,
        'sourceLessonTitleFa': sourceLessonTitleFa,
        'intervalDays': intervalDays,
        'learnedEpochDay': learnedEpochDay,
        'lastReviewedEpochDay': lastReviewedEpochDay,
        'dueDateEpochDay': dueDateEpochDay,
        'isGolden': isGolden ? 1 : 0,
        'reviewCount': reviewCount,
        'mistakeCount': mistakeCount,
      };

  factory ReviewWordScheduleEntity.fromMap(Map<String, Object?> m) => ReviewWordScheduleEntity(
        wordKey: (m['wordKey'] as String?) ?? '',
        courseId: (m['courseId'] as String?) ?? 'en',
        cefrLevel: (m['cefrLevel'] as String?) ?? 'a1',
        targetText: (m['targetText'] as String?) ?? '',
        meaningFa: (m['meaningFa'] as String?) ?? '',
        pronunciationFa: (m['pronunciationFa'] as String?) ?? '',
        grammarTipFa: (m['grammarTipFa'] as String?) ?? '',
        sourceLessonId: (m['sourceLessonId'] as String?) ?? '',
        sourceLessonTitleFa: (m['sourceLessonTitleFa'] as String?) ?? '',
        intervalDays: (m['intervalDays'] as num?)?.toInt() ?? 2,
        learnedEpochDay: (m['learnedEpochDay'] as num?)?.toInt() ?? 0,
        lastReviewedEpochDay: (m['lastReviewedEpochDay'] as num?)?.toInt() ?? 0,
        dueDateEpochDay: (m['dueDateEpochDay'] as num?)?.toInt() ?? 0,
        isGolden: ((m['isGolden'] as num?)?.toInt() ?? 0) == 1,
        reviewCount: (m['reviewCount'] as num?)?.toInt() ?? 0,
        mistakeCount: (m['mistakeCount'] as num?)?.toInt() ?? 0,
      );
}

