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

  SharedPreferences? _prefs;

  Future<SharedPreferences> _getPrefs() async {
    _prefs ??= await SharedPreferences.getInstance();
    return _prefs!;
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
    );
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
