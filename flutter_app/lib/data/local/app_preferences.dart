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
  final Set<String> claimedPathChests;
  /// Saved active unit ID per `"<courseId>_<levelCode>"` key (e.g. `"en_a1": "dv_en_a1_t5_p1"`).
  final Map<String, String> pathUnitAnchors;
  /// Saved active CEFR level badge (lowercase, e.g. `"a1"`) per courseId.
  final Map<String, String> pathLevelByCourse;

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
    this.claimedPathChests = const {},
    this.pathUnitAnchors = const {},
    this.pathLevelByCourse = const {},
  });

  bool get isSignedIn => authToken.trim().isNotEmpty;
  bool get isServerConfigured => apiBaseUrl.trim().isNotEmpty;

  /// Returns (connectionMethodLabelFa, identifierDisplay) for the Profile connected-account card.
  /// - Google → user's email
  /// - Email & Password → user's email (falls back to username if legacy account had no email)
  /// - Phone Number → user's phone number
  /// - Guest → empty identifier
  (String, String) get connectedAccountDisplay {
    if (!isSignedIn) {
      return ('حالت مهمان (متصل نیست)', '');
    }
    switch (authProvider.trim().toLowerCase()) {
      case 'google':
        return ('متصل به حساب گوگل', accountEmail.trim().isNotEmpty ? accountEmail.trim() : accountUsername.trim());
      case 'phone':
        return ('متصل با شماره تلفن', accountPhone.trim().isNotEmpty ? accountPhone.trim() : accountUsername.trim());
      case 'password':
      default:
        return (
          'متصل با ایمیل و رمز عبور',
          accountEmail.trim().isNotEmpty ? accountEmail.trim() : accountUsername.trim(),
        );
    }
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
    Set<String>? claimedPathChests,
    Map<String, String>? pathUnitAnchors,
    Map<String, String>? pathLevelByCourse,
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
      claimedPathChests: claimedPathChests ?? this.claimedPathChests,
      pathUnitAnchors: pathUnitAnchors ?? this.pathUnitAnchors,
      pathLevelByCourse: pathLevelByCourse ?? this.pathLevelByCourse,
    );
  }
}

class AppPreferences {
  AppPreferences._();

  static const String _envApiBaseUrl =
      String.fromEnvironment('POLAND_API_BASE_URL', defaultValue: '');
  static const String _envGoogleWebClientId =
      String.fromEnvironment('GOOGLE_WEB_CLIENT_ID', defaultValue: '');

  static String get defaultConfiguredApiBaseUrl => _envApiBaseUrl.trim();
  static String get googleWebClientId => _envGoogleWebClientId.trim();

  static int currentEpochDay() =>
      DateTime.now().toUtc().millisecondsSinceEpoch ~/ Duration.millisecondsPerDay;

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
  static const _kClaimedPathChests = 'claimed_path_chests';
  static const _kPathUnitAnchors = 'path_unit_anchors_v1';
  static const _kPathLevelByCourse = 'path_level_by_course_v1';

  SharedPreferences? _prefs;

  Future<SharedPreferences> _getPrefs() async {
    _prefs ??= await SharedPreferences.getInstance();
    return _prefs!;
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
      lastLessonEpochDay: p.getInt(_kLastLessonDay) ?? currentEpochDay(),
      currentPandaIconStage: PandaIconStage.fromStageNumber(p.getInt(_kPandaStage) ?? 1),
      avatarPoseId: p.getString(_kAvatarPose) ?? 'bamboo',
      claimedPathChests: (p.getStringList(_kClaimedPathChests) ?? const []).toSet(),
      pathUnitAnchors: _decodeStringMap(p.getString(_kPathUnitAnchors)),
      pathLevelByCourse: _decodeStringMap(p.getString(_kPathLevelByCourse)),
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

    final levels = Map<String, String>.from(_decodeStringMap(p.getString(_kPathLevelByCourse)));
    levels[cid] = lvl;
    await p.setString(_kPathLevelByCourse, jsonEncode(levels));

    if (unitId != null && unitId.trim().isNotEmpty) {
      final units = Map<String, String>.from(_decodeStringMap(p.getString(_kPathUnitAnchors)));
      units['${cid}_$lvl'] = unitId.trim();
      await p.setString(_kPathUnitAnchors, jsonEncode(units));
    }
  }

  Future<void> clearPathAnchors() async {
    final p = await _getPrefs();
    await p.remove(_kPathUnitAnchors);
    await p.remove(_kPathLevelByCourse);
  }

  Future<bool> markPathChestClaimed(String unitId) async {
    final p = await _getPrefs();
    final current = (p.getStringList(_kClaimedPathChests) ?? const []).toSet();
    if (!current.add(unitId)) return false;
    await p.setStringList(_kClaimedPathChests, current.toList());
    return true;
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
    await p.setString(_kAvatarPose, poseId);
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
    await p.setString(_kAuthToken, token);
    await p.setString(_kUsername, username);
    await p.setString(_kRemoteUserId, userId);
    await p.setString(_kEmail, email);
    await p.setString(_kPhone, phone);
    await p.setString(_kAvatarUrl, avatarUrl);
    await p.setString(_kAuthProvider, authProvider);
    await p.setBool(_kOnboardingDone, true);
    await p.setInt(_kLastSynced, DateTime.now().millisecondsSinceEpoch);
  }

  Future<void> clearAuthSession({bool resetOnboarding = false}) async {
    final p = await _getPrefs();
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
    await p.setInt(_kLastLessonDay, currentEpochDay());
    await p.setInt(_kPandaStage, PandaIconStage.day1Sleep.stageNumber);
  }

  Future<void> setPandaIconStage(PandaIconStage stage) async {
    final p = await _getPrefs();
    await p.setInt(_kPandaStage, stage.stageNumber);
  }

  static final AppPreferences instance = AppPreferences._();
}
