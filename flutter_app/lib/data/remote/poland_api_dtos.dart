/// Exact JSON DTOs matching /backend/internal/domain/dto.go & ai_handler.go

class RemoteMistakeDto {
  final String mistakeKey;
  final String courseId;
  final String promptFa;
  final String targetText;
  final String correctAnswer;
  final String userWrongAnswer;
  final String grammarTipFa;
  final int createdAtMs;

  const RemoteMistakeDto({
    required this.mistakeKey,
    required this.courseId,
    required this.promptFa,
    required this.targetText,
    required this.correctAnswer,
    required this.userWrongAnswer,
    required this.grammarTipFa,
    required this.createdAtMs,
  });

  factory RemoteMistakeDto.fromJson(Map<String, dynamic> j) => RemoteMistakeDto(
        mistakeKey: (j['mistakeKey'] as String?) ?? '',
        courseId: (j['courseId'] as String?) ?? 'en',
        promptFa: (j['promptFa'] as String?) ?? '',
        targetText: (j['targetText'] as String?) ?? '',
        correctAnswer: (j['correctAnswer'] as String?) ?? '',
        userWrongAnswer: (j['userWrongAnswer'] as String?) ?? '',
        grammarTipFa: (j['grammarTipFa'] as String?) ?? '',
        createdAtMs: (j['createdAtMs'] as num?)?.toInt() ?? 0,
      );

  Map<String, dynamic> toJson() => {
        'mistakeKey': mistakeKey,
        'courseId': courseId,
        'promptFa': promptFa,
        'targetText': targetText,
        'correctAnswer': correctAnswer,
        'userWrongAnswer': userWrongAnswer,
        'grammarTipFa': grammarTipFa,
        'createdAtMs': createdAtMs,
      };
}

class RemoteQuestDto {
  final String questId;
  final int dateKey;
  final String titleFa;
  final String subtitleFa;
  final int targetCount;
  final int currentCount;
  final int rewardGems;
  final bool claimed;

  const RemoteQuestDto({
    required this.questId,
    required this.dateKey,
    required this.titleFa,
    required this.subtitleFa,
    required this.targetCount,
    required this.currentCount,
    required this.rewardGems,
    required this.claimed,
  });

  factory RemoteQuestDto.fromJson(Map<String, dynamic> j) => RemoteQuestDto(
        questId: (j['questId'] as String?) ?? '',
        dateKey: (j['dateKey'] as num?)?.toInt() ?? 0,
        titleFa: (j['titleFa'] as String?) ?? '',
        subtitleFa: (j['subtitleFa'] as String?) ?? '',
        targetCount: (j['targetCount'] as num?)?.toInt() ?? 1,
        currentCount: (j['currentCount'] as num?)?.toInt() ?? 0,
        rewardGems: (j['rewardGems'] as num?)?.toInt() ?? 20,
        claimed: (j['claimed'] as bool?) ?? false,
      );

  Map<String, dynamic> toJson() => {
        'questId': questId,
        'dateKey': dateKey,
        'titleFa': titleFa,
        'subtitleFa': subtitleFa,
        'targetCount': targetCount,
        'currentCount': currentCount,
        'rewardGems': rewardGems,
        'claimed': claimed,
      };
}

class RemoteProfileDto {
  final String id;
  final String username;
  final String email;
  final String phone;
  final String avatarUrl;
  final String authProvider;
  final String displayName;
  final String friendCode;
  final String activeCourseId;
  final int totalXp;
  final int weeklyXp;
  final String leagueTier;
  final int streakDays;
  final int lastActiveDay;
  final int hearts;
  final int gems;
  final int streakFreezes;
  final int doubleXpUntilMs;
  final int lastFreeHeartRecoveryDay;
  final Map<String, int> lessonProgress;
  final Map<String, int> timedBestScores;
  final List<RemoteMistakeDto> mistakes;
  final List<RemoteQuestDto> dailyQuests;

  const RemoteProfileDto({
    required this.id,
    required this.username,
    this.email = '',
    this.phone = '',
    this.avatarUrl = '',
    this.authProvider = 'password',
    required this.displayName,
    required this.friendCode,
    required this.activeCourseId,
    required this.totalXp,
    required this.weeklyXp,
    required this.leagueTier,
    required this.streakDays,
    required this.lastActiveDay,
    required this.hearts,
    required this.gems,
    required this.streakFreezes,
    required this.doubleXpUntilMs,
    this.lastFreeHeartRecoveryDay = 0,
    this.lessonProgress = const {},
    this.timedBestScores = const {},
    this.mistakes = const [],
    this.dailyQuests = const [],
  });

  factory RemoteProfileDto.fromJson(Map<String, dynamic> j) {
    Map<String, int> intMap(dynamic raw) {
      if (raw is! Map) return const {};
      return raw.map((k, v) => MapEntry(k.toString(), (v as num?)?.toInt() ?? 0));
    }

    return RemoteProfileDto(
      id: (j['id'] as String?) ?? '',
      username: (j['username'] as String?) ?? '',
      email: (j['email'] as String?) ?? '',
      phone: (j['phone'] as String?) ?? '',
      avatarUrl: (j['avatarUrl'] as String?) ?? '',
      authProvider: (j['authProvider'] as String?) ?? 'password',
      displayName: (j['displayName'] as String?) ?? 'فراگیر مِسترا',
      friendCode: (j['friendCode'] as String?) ?? 'PLD-0000',
      activeCourseId: (j['activeCourseId'] as String?) ?? 'en',
      totalXp: (j['totalXp'] as num?)?.toInt() ?? 0,
      weeklyXp: (j['weeklyXp'] as num?)?.toInt() ?? 0,
      leagueTier: (j['leagueTier'] as String?) ?? 'BRONZE',
      streakDays: (j['streakDays'] as num?)?.toInt() ?? 1,
      lastActiveDay: (j['lastActiveDay'] as num?)?.toInt() ?? 0,
      hearts: (j['hearts'] as num?)?.toInt() ?? 5,
      gems: (j['gems'] as num?)?.toInt() ?? 150,
      streakFreezes: (j['streakFreezes'] as num?)?.toInt() ?? 1,
      doubleXpUntilMs: (j['doubleXpUntilMs'] as num?)?.toInt() ?? 0,
      lastFreeHeartRecoveryDay: (j['lastFreeHeartRecoveryDay'] as num?)?.toInt() ?? 0,
      lessonProgress: intMap(j['lessonProgress']),
      timedBestScores: intMap(j['timedBestScores']),
      mistakes: ((j['mistakes'] as List<dynamic>?) ?? const [])
          .map((e) => RemoteMistakeDto.fromJson(e as Map<String, dynamic>))
          .toList(),
      dailyQuests: ((j['dailyQuests'] as List<dynamic>?) ?? const [])
          .map((e) => RemoteQuestDto.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }
}

class AuthResponseDto {
  final String token;
  final RemoteProfileDto profile;
  final bool isNewUser;

  const AuthResponseDto({
    required this.token,
    required this.profile,
    required this.isNewUser,
  });

  factory AuthResponseDto.fromJson(Map<String, dynamic> j) => AuthResponseDto(
        token: (j['token'] as String?) ?? '',
        profile: RemoteProfileDto.fromJson(j['profile'] as Map<String, dynamic>),
        isNewUser: (j['isNewUser'] as bool?) ?? false,
      );
}

class OtpSendResponseDto {
  final bool sent;
  final String phone;
  final String maskedPhone;
  final int expiresInSeconds;
  final int resendAfterSeconds;
  final int codeLength;
  final String provider;

  const OtpSendResponseDto({
    required this.sent,
    required this.phone,
    required this.maskedPhone,
    required this.expiresInSeconds,
    required this.resendAfterSeconds,
    this.codeLength = 6,
    this.provider = 'melipayamak',
  });

  factory OtpSendResponseDto.fromJson(Map<String, dynamic> j) => OtpSendResponseDto(
        sent: (j['sent'] as bool?) ?? true,
        phone: (j['phone'] as String?) ?? '',
        maskedPhone: (j['maskedPhone'] as String?) ?? '',
        expiresInSeconds: (j['expiresInSeconds'] as num?)?.toInt() ?? 120,
        resendAfterSeconds: (j['resendAfterSeconds'] as num?)?.toInt() ?? 60,
        codeLength: (j['codeLength'] as num?)?.toInt() ?? 6,
        provider: (j['provider'] as String?) ?? 'melipayamak',
      );
}

class LeaderboardEntryDto {
  final String userId;
  final String displayName;
  final String friendCode;
  final int weeklyXp;
  final int totalXp;
  final int streakDays;
  final String leagueTier;
  final String activeCourseId;
  final bool isFriend;
  final bool isCurrentUser;

  const LeaderboardEntryDto({
    required this.userId,
    required this.displayName,
    required this.friendCode,
    required this.weeklyXp,
    required this.totalXp,
    required this.streakDays,
    required this.leagueTier,
    required this.activeCourseId,
    required this.isFriend,
    required this.isCurrentUser,
  });

  factory LeaderboardEntryDto.fromJson(Map<String, dynamic> j) => LeaderboardEntryDto(
        userId: (j['userId'] as String?) ?? '',
        displayName: (j['displayName'] as String?) ?? '',
        friendCode: (j['friendCode'] as String?) ?? '',
        weeklyXp: (j['weeklyXp'] as num?)?.toInt() ?? 0,
        totalXp: (j['totalXp'] as num?)?.toInt() ?? 0,
        streakDays: (j['streakDays'] as num?)?.toInt() ?? 0,
        leagueTier: (j['leagueTier'] as String?) ?? 'BRONZE',
        activeCourseId: (j['activeCourseId'] as String?) ?? 'en',
        isFriend: (j['isFriend'] as bool?) ?? false,
        isCurrentUser: (j['isCurrentUser'] as bool?) ?? false,
      );
}

class AvatarRemoveResultDto {
  final bool deletedFromServer;
  final String avatarUrl;
  final RemoteProfileDto? profile;

  const AvatarRemoveResultDto({
    required this.deletedFromServer,
    required this.avatarUrl,
    this.profile,
  });

  factory AvatarRemoveResultDto.fromJson(Map<String, dynamic> j) => AvatarRemoveResultDto(
        deletedFromServer: (j['deletedFromServer'] as bool?) ?? false,
        avatarUrl: (j['avatarUrl'] as String?) ?? '',
        profile: j['profile'] is Map<String, dynamic>
            ? RemoteProfileDto.fromJson(j['profile'] as Map<String, dynamic>)
            : null,
      );
}
