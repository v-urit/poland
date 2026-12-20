import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/models.dart';

class AppSettingsSnapshot {
  final ThemeModeSetting themeMode;
  final bool soundEffectsEnabled;
  final bool autoSpeechEnabled;
  final String apiBaseUrl;
  final String authToken;
  final String accountUsername;
  final String accountEmail;
  final String accountPhone;
  final String accountAvatarUrl;
  final String authProvider;
  final String remoteUserId;
  final bool onboardingDone;
  final int lastSyncedMillis;
  final int lastLessonEpochDay;
  final PandaIconStage currentPandaIconStage;
  final String avatarPoseId;
  /// Saved active unit ID per `"<courseId>_<levelCode>"` key (e.g. `"en_a1": "dv_en_a1_t5_p1"`).
  final Map<String, String> pathUnitAnchors;
  /// Saved active CEFR level badge (lowercase, e.g. `"a1"`) per courseId.
  final Map<String, String> pathLevelByCourse;
  /// Persisted one-time guard ensuring the Myket rating card is shown at most ONCE per user.
  final bool myketReviewPromptShown;
  /// Recent UTC epoch days on which the learner completed a lesson (for 7-day streak calendar strip).
  final Set<int> streakActiveEpochDays;
  /// Last UTC epoch day on which the Streak Celebration overlay was shown (max once per calendar day).
  final int lastStreakCelebrationEpochDay;
  /// Whether the Duolingo-style Home Screen Streak Widget promo modal has been shown once.
  final bool streakWidgetPromoShown;
  /// Current Persian month key (e.g. "j1405-09") for the Monthly Ora Challenge.
  final String monthlyQuestKey;
  /// Accumulated Quest Points (0..30) earned in the current Persian month.
  final int monthlyQuestPoints;
  /// Whether the Monthly Grand Gem Box (150 💎) has been claimed for [monthlyQuestKey].
  final bool monthlyGrandBoxClaimed;
  /// Set of claimed learning-path reward box IDs (prevents double-claiming path chests).
  final Set<String> claimedPathRewardBoxIds;

  const AppSettingsSnapshot({
    this.themeMode = ThemeModeSetting.system,
    this.soundEffectsEnabled = true,
    this.autoSpeechEnabled = true,
    this.apiBaseUrl = '',
    this.authToken = '',
    this.accountUsername = '',
    this.accountEmail = '',
    this.accountPhone = '',
    this.accountAvatarUrl = '',
    this.authProvider = 'guest',
    this.remoteUserId = '',
    this.onboardingDone = false,
    this.lastSyncedMillis = 0,
    this.lastLessonEpochDay = 0,
    this.currentPandaIconStage = PandaIconStage.day1Sleep,
    this.avatarPoseId = 'bamboo',
    this.pathUnitAnchors = const {},
    this.pathLevelByCourse = const {},
    this.myketReviewPromptShown = false,
    this.streakActiveEpochDays = const {},
    this.lastStreakCelebrationEpochDay = 0,
    this.streakWidgetPromoShown = false,
    this.monthlyQuestKey = '',
    this.monthlyQuestPoints = 0,
    this.monthlyGrandBoxClaimed = false,
    this.claimedPathRewardBoxIds = const {},
  });

  bool get hasActiveSession => AppPreferences.isSessionTokenActive(authToken);
  bool get isSignedIn => hasActiveSession;
  bool get isServerConfigured => apiBaseUrl.trim().isNotEmpty;

  /// Returns (connectionMethodLabelFa, identifierDisplay) for the Profile connected-account card.
  (String, String) get connectedAccountDisplay {
    if (!isSignedIn) {
      return ('حالت مهمان (متصل نیست)', '');
    }
    return (
      'متصل با شماره موبایل',
      accountPhone.trim().isNotEmpty ? accountPhone.trim() : accountUsername.trim(),
    );
  }

  AppSettingsSnapshot copyWith({
    ThemeModeSetting? themeMode,
    bool? soundEffectsEnabled,
    bool? autoSpeechEnabled,
    String? apiBaseUrl,
    String? authToken,
    String? accountUsername,
    String? accountEmail,
    String? accountPhone,
    String? accountAvatarUrl,
    String? authProvider,
    String? remoteUserId,
    bool? onboardingDone,
    int? lastSyncedMillis,
    int? lastLessonEpochDay,
    PandaIconStage? currentPandaIconStage,
    String? avatarPoseId,
    Map<String, String>? pathUnitAnchors,
    Map<String, String>? pathLevelByCourse,
    bool? myketReviewPromptShown,
    Set<int>? streakActiveEpochDays,
    int? lastStreakCelebrationEpochDay,
    bool? streakWidgetPromoShown,
    String? monthlyQuestKey,
    int? monthlyQuestPoints,
    bool? monthlyGrandBoxClaimed,
    Set<String>? claimedPathRewardBoxIds,
  }) {
    return AppSettingsSnapshot(
      themeMode: themeMode ?? this.themeMode,
      soundEffectsEnabled: soundEffectsEnabled ?? this.soundEffectsEnabled,
      autoSpeechEnabled: autoSpeechEnabled ?? this.autoSpeechEnabled,
      apiBaseUrl: apiBaseUrl ?? this.apiBaseUrl,
      authToken: authToken ?? this.authToken,
      accountUsername: accountUsername ?? this.accountUsername,
      accountEmail: accountEmail ?? this.accountEmail,
      accountPhone: accountPhone ?? this.accountPhone,
      accountAvatarUrl: accountAvatarUrl ?? this.accountAvatarUrl,
      authProvider: authProvider ?? this.authProvider,
      remoteUserId: remoteUserId ?? this.remoteUserId,
      onboardingDone: onboardingDone ?? this.onboardingDone,
      lastSyncedMillis: lastSyncedMillis ?? this.lastSyncedMillis,
      lastLessonEpochDay: lastLessonEpochDay ?? this.lastLessonEpochDay,
      currentPandaIconStage: currentPandaIconStage ?? this.currentPandaIconStage,
      avatarPoseId: avatarPoseId ?? this.avatarPoseId,
      pathUnitAnchors: pathUnitAnchors ?? this.pathUnitAnchors,
      pathLevelByCourse: pathLevelByCourse ?? this.pathLevelByCourse,
      myketReviewPromptShown: myketReviewPromptShown ?? this.myketReviewPromptShown,
      streakActiveEpochDays: streakActiveEpochDays ?? this.streakActiveEpochDays,
      lastStreakCelebrationEpochDay:
          lastStreakCelebrationEpochDay ?? this.lastStreakCelebrationEpochDay,
      streakWidgetPromoShown: streakWidgetPromoShown ?? this.streakWidgetPromoShown,
      monthlyQuestKey: monthlyQuestKey ?? this.monthlyQuestKey,
      monthlyQuestPoints: monthlyQuestPoints ?? this.monthlyQuestPoints,
      monthlyGrandBoxClaimed: monthlyGrandBoxClaimed ?? this.monthlyGrandBoxClaimed,
      claimedPathRewardBoxIds: claimedPathRewardBoxIds ?? this.claimedPathRewardBoxIds,
    );
  }
}

class AppPreferences {
  AppPreferences._();

  static const String _envApiBaseUrl =
      String.fromEnvironment('POLAND_API_BASE_URL', defaultValue: '');

  static String get defaultConfiguredApiBaseUrl => _envApiBaseUrl.trim();

  static int currentEpochDay() =>
      DateTime.now().toUtc().millisecondsSinceEpoch ~/ Duration.millisecondsPerDay;

  /// Validates that a stored session token is non-empty and, if it is a 3-segment
  /// JWT, has a valid JSON payload whose `exp` claim (if present) is still in the future.
  static bool isSessionTokenActive(String rawToken, {DateTime? now}) {
    final token = rawToken.trim();
    if (token.isEmpty) return false;
    final parts = token.split('.');
    if (parts.length != 3) {
      // Non-JWT opaque tokens (used in unit tests) remain valid as long as non-empty.
      return true;
    }
    try {
      final normalized = base64Url.normalize(parts[1]);
      final decoded = jsonDecode(utf8.decode(base64Url.decode(normalized)));
      if (decoded is! Map) return false;
      final exp = decoded['exp'];
      if (exp is num) {
        final nowMs = (now ?? DateTime.now()).toUtc().millisecondsSinceEpoch;
        return exp.toDouble() * 1000 > nowMs;
      }
      return true;
    } catch (_) {
      return false;
    }
  }

  static const _kThemeMode = 'theme_mode';
  static const _kSound = 'sound_effects';
  static const _kAutoSpeech = 'auto_speech';
  static const _kApiBaseUrl = 'api_base_url';
  static const _kAuthToken = 'auth_token';
  static const _kUsername = 'account_username';
  static const _kEmail = 'account_email';
  static const _kPhone = 'account_phone';
  static const _kAvatarUrl = 'account_avatar_url';
  static const _kAuthProvider = 'auth_provider';
  static const _kRemoteUserId = 'remote_user_id';
  static const _kOnboardingDone = 'onboarding_done';
  static const _kLastSynced = 'last_synced_millis';
  static const _kLastLessonDay = 'last_lesson_epoch_day';
  static const _kPandaStage = 'panda_icon_stage';
  static const _kAvatarPose = 'avatar_pose_id';
  static const _kPathUnitAnchors = 'path_unit_anchors_v1';
  static const _kPathLevelByCourse = 'path_level_by_course_v1';
  static const _kMyketReviewPromptShown = 'myket_review_prompt_shown_v1';
  static const _kStreakActiveDays = 'streak_active_epoch_days_v1';
  static const _kLastStreakCelebrationDay = 'last_streak_celebration_epoch_day_v1';
  static const _kStreakWidgetPromoShown = 'streak_widget_promo_shown_v1';
  static const _kMonthlyQuestKey = 'monthly_quest_key_v1';
  static const _kMonthlyQuestPoints = 'monthly_quest_points_v1';
  static const _kMonthlyGrandBoxClaimed = 'monthly_grand_box_claimed_v1';
  static const _kClaimedPathRewardBoxes = 'claimed_path_reward_boxes_v1';

  // Keep the theme, audio preferences and server address device-wide. The
  // learner's progress, rewards and one-time prompts follow the account.
  static const _learnerKeys = [
    _kLastLessonDay,
    _kPandaStage,
    _kAvatarPose,
    _kPathUnitAnchors,
    _kPathLevelByCourse,
    _kMyketReviewPromptShown,
    _kStreakActiveDays,
    _kLastStreakCelebrationDay,
    _kStreakWidgetPromoShown,
    _kMonthlyQuestKey,
    _kMonthlyQuestPoints,
    _kMonthlyGrandBoxClaimed,
    _kClaimedPathRewardBoxes,
  ];

  static String _key(SharedPreferences p, String key) {
    final owner = p.getString(_kRemoteUserId) ?? '';
    return owner.isEmpty ? key : 'learner.$owner.$key';
  }

  Future<SharedPreferences> _getPrefs() => SharedPreferences.getInstance();

  // An upgrade can attribute unscoped values only to an already signed-in
  // learner. Never transfer them to a new login after a legacy sign-out.
  Future<void> _migrateLearnerKeys(SharedPreferences p) async {
    if ((p.getString(_kRemoteUserId) ?? '').isEmpty) return;
    for (final key in _learnerKeys) {
      final value = p.get(key);
      if (value == null) continue;
      final dest = _key(p, key);
      final saved = p.containsKey(dest) || switch (value) {
        String v => await p.setString(dest, v),
        int v => await p.setInt(dest, v),
        bool v => await p.setBool(dest, v),
        _ => false,
      };
      if (saved) await p.remove(key);
    }
  }

  Future<void> clearLearnerPreferences() async {
    final p = await _getPrefs();
    for (final key in _learnerKeys) {
      await p.remove(_key(p, key));
    }
  }

  Set<int> _decodeIntSet(String? raw) {
    if (raw == null || raw.trim().isEmpty) return const {};
    try {
      final decoded = jsonDecode(raw);
      if (decoded is List) {
        return {
          for (final item in decoded)
            if (item is num) item.toInt(),
        };
      }
    } catch (_) {}
    return const {};
  }

  Set<String> _decodeStringSet(String? raw) {
    if (raw == null || raw.trim().isEmpty) return const {};
    try {
      final decoded = jsonDecode(raw);
      if (decoded is List) {
        return {
          for (final item in decoded)
            if (item != null && item.toString().trim().isNotEmpty) item.toString().trim(),
        };
      }
    } catch (_) {}
    return const {};
  }

  Map<String, String> _decodeStringMap(String? raw) {
    if (raw == null || raw.trim().isEmpty) return const {};
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map) {
        return {
          for (final e in decoded.entries)
            if (e.key != null && e.value != null && e.value.toString().trim().isNotEmpty)
              e.key.toString(): e.value.toString(),
        };
      }
    } catch (_) {}
    return const {};
  }

  Future<AppSettingsSnapshot> load() async {
    final p = await _getPrefs();
    await _migrateLearnerKeys(p);
    final savedUrl = p.getString(_kApiBaseUrl);
    final effectiveUrl =
        (savedUrl != null && savedUrl.trim().isNotEmpty) ? savedUrl.trim() : defaultConfiguredApiBaseUrl;
    return AppSettingsSnapshot(
      themeMode: ThemeModeSetting.fromName(p.getString(_kThemeMode)),
      soundEffectsEnabled: p.getBool(_kSound) ?? true,
      autoSpeechEnabled: p.getBool(_kAutoSpeech) ?? true,
      apiBaseUrl: effectiveUrl,
      authToken: p.getString(_kAuthToken) ?? '',
      accountUsername: p.getString(_kUsername) ?? '',
      accountEmail: p.getString(_kEmail) ?? '',
      accountPhone: p.getString(_kPhone) ?? '',
      accountAvatarUrl: p.getString(_kAvatarUrl) ?? '',
      authProvider: p.getString(_kAuthProvider) ?? 'guest',
      remoteUserId: p.getString(_kRemoteUserId) ?? '',
      onboardingDone: p.getBool(_kOnboardingDone) ?? false,
      lastSyncedMillis: p.getInt(_kLastSynced) ?? 0,
      lastLessonEpochDay: p.getInt(_key(p, _kLastLessonDay)) ?? currentEpochDay(),
      currentPandaIconStage: PandaIconStage.fromStageNumber(p.getInt(_key(p, _kPandaStage)) ?? 1),
      avatarPoseId: p.getString(_key(p, _kAvatarPose)) ?? 'bamboo',
      pathUnitAnchors: _decodeStringMap(p.getString(_key(p, _kPathUnitAnchors))),
      pathLevelByCourse: _decodeStringMap(p.getString(_key(p, _kPathLevelByCourse))),
      myketReviewPromptShown: p.getBool(_key(p, _kMyketReviewPromptShown)) ?? false,
      streakActiveEpochDays: _decodeIntSet(p.getString(_key(p, _kStreakActiveDays))),
      lastStreakCelebrationEpochDay: p.getInt(_key(p, _kLastStreakCelebrationDay)) ?? 0,
      streakWidgetPromoShown: p.getBool(_key(p, _kStreakWidgetPromoShown)) ?? false,
      monthlyQuestKey: p.getString(_key(p, _kMonthlyQuestKey)) ?? '',
      monthlyQuestPoints: p.getInt(_key(p, _kMonthlyQuestPoints)) ?? 0,
      monthlyGrandBoxClaimed: p.getBool(_key(p, _kMonthlyGrandBoxClaimed)) ?? false,
      claimedPathRewardBoxIds: _decodeStringSet(p.getString(_key(p, _kClaimedPathRewardBoxes))),
    );
  }

  Future<void> savePathAnchor({
    required String courseId,
    required String levelCode,
    String? unitId,
  }) async {
    final p = await _getPrefs();
    final cid = courseId.trim().toLowerCase();
    final lvl = levelCode.trim().toLowerCase();
    if (cid.isEmpty || lvl.isEmpty) return;

    final levels = Map<String, String>.from(_decodeStringMap(p.getString(_key(p, _kPathLevelByCourse))));
    levels[cid] = lvl;
    await p.setString(_key(p, _kPathLevelByCourse), jsonEncode(levels));

    if (unitId != null && unitId.trim().isNotEmpty) {
      final units = Map<String, String>.from(_decodeStringMap(p.getString(_key(p, _kPathUnitAnchors))));
      units['${cid}_$lvl'] = unitId.trim();
      await p.setString(_key(p, _kPathUnitAnchors), jsonEncode(units));
    }
  }

  Future<void> clearPathAnchors() async {
    final p = await _getPrefs();
    await p.remove(_key(p, _kPathUnitAnchors));
    await p.remove(_key(p, _kPathLevelByCourse));
  }

  Future<void> setThemeMode(ThemeModeSetting mode) async {
    final p = await _getPrefs();
    await p.setString(_kThemeMode, mode.name.toUpperCase());
  }

  Future<void> setSoundEffects(bool enabled) async {
    final p = await _getPrefs();
    await p.setBool(_kSound, enabled);
  }

  Future<void> setAutoSpeech(bool enabled) async {
    final p = await _getPrefs();
    await p.setBool(_kAutoSpeech, enabled);
  }

  Future<void> setApiBaseUrl(String url) async {
    final p = await _getPrefs();
    await p.setString(_kApiBaseUrl, url.trim());
  }

  Future<void> setAvatarPoseId(String poseId) async {
    final p = await _getPrefs();
    await p.setString(_key(p, _kAvatarPose), poseId);
  }

  Future<void> setOnboardingDone(bool done) async {
    final p = await _getPrefs();
    await p.setBool(_kOnboardingDone, done);
  }

  Future<void> setAccountAvatarUrl(String url) async {
    final p = await _getPrefs();
    await p.setString(_kAvatarUrl, url.trim());
  }

  Future<void> saveAuthSession({
    required String token,
    required String username,
    required String userId,
    String email = '',
    String phone = '',
    String avatarUrl = '',
    String authProvider = 'password',
  }) async {
    final p = await _getPrefs();
    if ((p.getString(_kRemoteUserId) ?? '').isEmpty) {
      for (final key in _learnerKeys) {
        if (p.containsKey(key)) await p.remove(key);
      }
    } else {
      await _migrateLearnerKeys(p);
    }
    await p.remove(_kAuthToken);
    await p.setString(_kUsername, username);
    await p.setString(_kRemoteUserId, userId);
    await p.setString(_kEmail, email);
    await p.setString(_kPhone, phone);
    await p.setString(_kAvatarUrl, avatarUrl);
    await p.setString(_kAuthProvider, authProvider);
    await p.setString(_kAuthToken, token);
    await p.setBool(_kOnboardingDone, true);
    await p.setInt(_kLastSynced, DateTime.now().millisecondsSinceEpoch);
  }

  Future<void> clearAuthSession({bool resetOnboarding = false}) async {
    final p = await _getPrefs();
    await _migrateLearnerKeys(p);
    await p.remove(_kAuthToken);
    await p.remove(_kUsername);
    await p.remove(_kEmail);
    await p.remove(_kPhone);
    await p.remove(_kAvatarUrl);
    await p.remove(_kRemoteUserId);
    await p.setString(_kAuthProvider, 'guest');
    await p.setInt(_kLastSynced, 0);
    if (resetOnboarding) {
      await p.setBool(_kOnboardingDone, false);
    }
  }

  Future<void> markSyncedNow() async {
    final p = await _getPrefs();
    await p.setInt(_kLastSynced, DateTime.now().millisecondsSinceEpoch);
  }

  Future<void> recordLessonActivityToday() async {
    final p = await _getPrefs();
    final today = currentEpochDay();
    await p.setInt(_key(p, _kLastLessonDay), today);
    await p.setInt(_key(p, _kPandaStage), PandaIconStage.day1Sleep.stageNumber);
    final days = Set<int>.from(_decodeIntSet(p.getString(_key(p, _kStreakActiveDays))))..add(today);
    // Keep only the most recent 21 days to keep preferences tiny
    final trimmed = days.where((d) => today - d <= 21).toList()..sort();
    await p.setString(_key(p, _kStreakActiveDays), jsonEncode(trimmed));
  }

  Future<void> markStreakCelebratedToday([int? epochDay]) async {
    final p = await _getPrefs();
    await p.setInt(_key(p, _kLastStreakCelebrationDay), epochDay ?? currentEpochDay());
  }

  Future<void> markStreakWidgetPromoShown() async {
    final p = await _getPrefs();
    await p.setBool(_key(p, _kStreakWidgetPromoShown), true);
  }

  /// Adds quest points toward the active Persian month's 30-point challenge.
  /// Automatically resets to 0 when a new Persian month starts.
  Future<int> addMonthlyQuestPoints({
    required String monthKey,
    required int deltaPoints,
  }) async {
    final p = await _getPrefs();
    final savedKey = p.getString(_key(p, _kMonthlyQuestKey)) ?? '';
    var currentPoints = savedKey == monthKey ? (p.getInt(_key(p, _kMonthlyQuestPoints)) ?? 0) : 0;
    if (savedKey != monthKey) {
      await p.setString(_key(p, _kMonthlyQuestKey), monthKey);
      await p.setBool(_key(p, _kMonthlyGrandBoxClaimed), false);
    }
    if (deltaPoints > 0) {
      currentPoints = (currentPoints + deltaPoints)
          .clamp(0, MonthlyChallengeSnapshot.defaultTargetPoints);
      await p.setInt(_key(p, _kMonthlyQuestPoints), currentPoints);
    }
    return currentPoints;
  }

  Future<void> markMonthlyGrandBoxClaimed(String monthKey) async {
    final p = await _getPrefs();
    await p.setString(_key(p, _kMonthlyQuestKey), monthKey);
    await p.setBool(_key(p, _kMonthlyGrandBoxClaimed), true);
  }

  Future<void> markPathRewardBoxClaimed(String boxId) async {
    final clean = boxId.trim();
    if (clean.isEmpty) return;
    final p = await _getPrefs();
    final ids = Set<String>.from(_decodeStringSet(p.getString(_key(p, _kClaimedPathRewardBoxes))))
      ..add(clean);
    await p.setString(_key(p, _kClaimedPathRewardBoxes), jsonEncode(ids.toList()..sort()));
  }

  Future<void> setPandaIconStage(PandaIconStage stage) async {
    final p = await _getPrefs();
    await p.setInt(_key(p, _kPandaStage), stage.stageNumber);
  }

  /// Permanently marks that the one-time Myket rating prompt has already been shown.
  Future<void> markMyketReviewPromptShown() async {
    final p = await _getPrefs();
    await p.setBool(_key(p, _kMyketReviewPromptShown), true);
  }

  static final AppPreferences instance = AppPreferences._();
}
