import 'dart:convert';
import 'package:http/http.dart' as http;
import 'poland_api_dtos.dart';

class PolandApiException implements Exception {
  final int statusCode;
  final String message;
  final String? code;
  final int? retryAfterSeconds;
  final Map<String, dynamic>? quota;
  final bool modelUnavailable;
  final String? provider;
  final String? model;

  const PolandApiException(
    this.statusCode,
    this.message, {
    this.code,
    this.retryAfterSeconds,
    this.quota,
    this.modelUnavailable = false,
    this.provider,
    this.model,
  });

  @override
  String toString() => message;
}

/// Pure HTTP client for the Go Fiber + PostgreSQL backend (`/backend/`).
class PolandApiClient {
  PolandApiClient({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;
  static const Duration _defaultTimeout = Duration(seconds: 18);
  static const Duration _aiTimeout = Duration(seconds: 48);

  /// Normalizes a user/env configured server base URL cleanly (always ends with `/`).
  static String normalizeBaseUrl(String raw) {
    var trimmed = raw.trim();
    if (trimmed.isEmpty) return '';
    if (!trimmed.startsWith('http://') && !trimmed.startsWith('https://')) {
      trimmed = 'https://$trimmed';
    }
    while (trimmed.endsWith('/')) {
      trimmed = trimmed.substring(0, trimmed.length - 1);
    }
    return '$trimmed/';
  }

  Uri _uri(String baseUrl, String path) {
    final norm = normalizeBaseUrl(baseUrl);
    if (norm.isEmpty) {
      throw const PolandApiException(0, 'آدرس سرور مِسترا تنظیم نشده است.');
    }
    final cleanPath = path.startsWith('/') ? path.substring(1) : path;
    return Uri.parse('$norm$cleanPath');
  }

  Map<String, String> _headers({
    String? token,
    String? accountKey,
    String? idempotencyKey,
  }) =>
      {
        'Content-Type': 'application/json; charset=utf-8',
        'Accept': 'application/json',
        if (token != null && token.trim().isNotEmpty) 'Authorization': 'Bearer ${token.trim()}',
        if (accountKey != null && accountKey.trim().isNotEmpty) 'X-Coach-User': accountKey.trim(),
        if (idempotencyKey != null && idempotencyKey.trim().isNotEmpty) ...{
          'X-Idempotency-Key': idempotencyKey.trim(),
          'X-Request-Id': idempotencyKey.trim(),
        },
      };

  Map<String, dynamic> _parseResponse(http.Response res) {
    final bodyStr = utf8.decode(res.bodyBytes);
    Map<String, dynamic> decoded = {};
    if (bodyStr.trim().isNotEmpty) {
      try {
        final raw = jsonDecode(bodyStr);
        if (raw is Map<String, dynamic>) decoded = raw;
      } catch (_) {}
    }
    if (res.statusCode >= 200 && res.statusCode < 300) {
      return decoded;
    }
    final errMsg = (decoded['error'] as String?) ??
        (decoded['message'] as String?) ??
        'خطای سرور (کد ${res.statusCode})';
    final quotaRaw = decoded['quota'];
    throw PolandApiException(
      res.statusCode,
      errMsg,
      code: decoded['code'] as String?,
      retryAfterSeconds: (decoded['retryAfterSeconds'] as num?)?.toInt(),
      quota: quotaRaw is Map<String, dynamic> ? quotaRaw : null,
      modelUnavailable: decoded['modelUnavailable'] == true,
      provider: decoded['provider'] as String?,
      model: decoded['model'] as String?,
    );
  }

  Future<bool> checkHealth(String baseUrl) async {
    try {
      final res = await _client.get(_uri(baseUrl, 'health')).timeout(const Duration(seconds: 6));
      return res.statusCode >= 200 && res.statusCode < 300;
    } catch (_) {
      return false;
    }
  }

  Future<AuthResponseDto> authGoogle(
    String baseUrl, {
    required String idToken,
    required String nonce,
    String? activeCourseId,
    String? displayName,
  }) async {
    final res = await _client
        .post(
          _uri(baseUrl, 'api/v1/auth/google'),
          headers: _headers(),
          body: jsonEncode({
            'idToken': idToken,
            'nonce': nonce,
            if (activeCourseId != null) 'activeCourseId': activeCourseId,
            if (displayName != null) 'displayName': displayName,
          }),
        )
        .timeout(_defaultTimeout);
    return AuthResponseDto.fromJson(_parseResponse(res));
  }

  Future<AuthResponseDto> register(
    String baseUrl, {
    required String username,
    String email = '',
    required String password,
    required String displayName,
    required String activeCourseId,
  }) async {
    final res = await _client
        .post(
          _uri(baseUrl, 'api/v1/auth/register'),
          headers: _headers(),
          body: jsonEncode({
            'username': username,
            if (email.trim().isNotEmpty) 'email': email.trim(),
            'password': password,
            'displayName': displayName,
            'activeCourseId': activeCourseId,
          }),
        )
        .timeout(_defaultTimeout);
    return AuthResponseDto.fromJson(_parseResponse(res));
  }

  Future<AuthResponseDto> login(
    String baseUrl, {
    required String username,
    required String password,
  }) async {
    final res = await _client
        .post(
          _uri(baseUrl, 'api/v1/auth/login'),
          headers: _headers(),
          body: jsonEncode({
            'username': username,
            'password': password,
          }),
        )
        .timeout(_defaultTimeout);
    return AuthResponseDto.fromJson(_parseResponse(res));
  }

  Future<AuthResponseDto> authPhone(
    String baseUrl, {
    required String phone,
    required String password,
    required String displayName,
    required String activeCourseId,
  }) async {
    final res = await _client
        .post(
          _uri(baseUrl, 'api/v1/auth/phone'),
          headers: _headers(),
          body: jsonEncode({
            'phone': phone,
            'password': password,
            'displayName': displayName,
            'activeCourseId': activeCourseId,
          }),
        )
        .timeout(_defaultTimeout);
    return AuthResponseDto.fromJson(_parseResponse(res));
  }

  Future<OtpSendResponseDto> sendPhoneOtp(
    String baseUrl, {
    required String phone,
  }) async {
    final res = await _client
        .post(
          _uri(baseUrl, 'api/v1/auth/otp/send'),
          headers: _headers(),
          body: jsonEncode({'phone': phone}),
        )
        .timeout(_defaultTimeout);
    return OtpSendResponseDto.fromJson(_parseResponse(res));
  }

  Future<AuthResponseDto> verifyPhoneOtp(
    String baseUrl, {
    required String phone,
    required String code,
    required String displayName,
    required String activeCourseId,
  }) async {
    final res = await _client
        .post(
          _uri(baseUrl, 'api/v1/auth/otp/verify'),
          headers: _headers(),
          body: jsonEncode({
            'phone': phone,
            'code': code,
            'displayName': displayName,
            'activeCourseId': activeCourseId,
          }),
        )
        .timeout(_defaultTimeout);
    return AuthResponseDto.fromJson(_parseResponse(res));
  }

  Future<void> deleteAccount(String baseUrl, String token) async {
    final res = await _client
        .delete(_uri(baseUrl, 'api/v1/account'), headers: _headers(token: token))
        .timeout(_defaultTimeout);
    _parseResponse(res);
  }

  Future<RemoteProfileDto> getProfile(String baseUrl, String token) async {
    final res = await _client
        .get(_uri(baseUrl, 'api/v1/profile'), headers: _headers(token: token))
        .timeout(_defaultTimeout);
    final json = _parseResponse(res);
    final profileJson = (json['profile'] as Map<String, dynamic>?) ?? json;
    return RemoteProfileDto.fromJson(profileJson);
  }

  Future<RemoteProfileDto> syncProfile(
    String baseUrl,
    String token,
    Map<String, dynamic> payload,
  ) async {
    final res = await _client
        .put(
          _uri(baseUrl, 'api/v1/profile'),
          headers: _headers(token: token),
          body: jsonEncode(payload),
        )
        .timeout(_defaultTimeout);
    final json = _parseResponse(res);
    final profileJson = (json['profile'] as Map<String, dynamic>?) ?? json;
    return RemoteProfileDto.fromJson(profileJson);
  }

  Future<RemoteProfileDto> setPresetAvatar(
    String baseUrl,
    String token,
    String presetId,
  ) async {
    final res = await _client
        .post(
          _uri(baseUrl, 'api/v1/profile/avatar'),
          headers: _headers(token: token),
          body: jsonEncode({'presetId': presetId}),
        )
        .timeout(_defaultTimeout);
    final json = _parseResponse(res);
    final profileJson = (json['profile'] as Map<String, dynamic>?) ?? json;
    return RemoteProfileDto.fromJson(profileJson);
  }

  Future<RemoteProfileDto> uploadCustomAvatar(
    String baseUrl,
    String token,
    String imageBase64,
  ) async {
    final res = await _client
        .post(
          _uri(baseUrl, 'api/v1/profile/avatar'),
          headers: _headers(token: token),
          body: jsonEncode({'imageBase64': imageBase64}),
        )
        .timeout(_aiTimeout);
    final json = _parseResponse(res);
    final profileJson = (json['profile'] as Map<String, dynamic>?) ?? json;
    return RemoteProfileDto.fromJson(profileJson);
  }

  Future<AvatarRemoveResultDto> removeAvatar(
    String baseUrl,
    String token,
  ) async {
    final res = await _client
        .delete(
          _uri(baseUrl, 'api/v1/profile/avatar'),
          headers: _headers(token: token),
        )
        .timeout(_defaultTimeout);
    return AvatarRemoveResultDto.fromJson(_parseResponse(res));
  }

  Future<RemoteProfileDto?> completeLesson(
    String baseUrl,
    String token, {
    required String lessonId,
    required String courseId,
    required int earnedXp,
    required int earnedGems,
    bool isTimedBoss = false,
    String unitId = '',
    int secondsLeft = 0,
  }) async {
    final res = await _client
        .post(
          _uri(baseUrl, 'api/v1/progress/lesson'),
          headers: _headers(token: token),
          body: jsonEncode({
            'lessonId': lessonId,
            'courseId': courseId,
            'earnedXp': earnedXp,
            'earnedGems': earnedGems,
            'isTimedBoss': isTimedBoss,
            'unitId': unitId,
            'secondsLeft': secondsLeft,
          }),
        )
        .timeout(_defaultTimeout);
    final json = _parseResponse(res);
    final p = json['profile'];
    if (p is Map<String, dynamic>) return RemoteProfileDto.fromJson(p);
    return null;
  }

  Future<void> upsertMistake(String baseUrl, String token, RemoteMistakeDto dto) async {
    final res = await _client
        .post(
          _uri(baseUrl, 'api/v1/mistakes'),
          headers: _headers(token: token),
          body: jsonEncode(dto.toJson()),
        )
        .timeout(_defaultTimeout);
    _parseResponse(res);
  }

  Future<void> deleteMistake(String baseUrl, String token, String mistakeKey) async {
    final res = await _client
        .delete(
          _uri(baseUrl, 'api/v1/mistakes/${Uri.encodeComponent(mistakeKey)}'),
          headers: _headers(token: token),
        )
        .timeout(_defaultTimeout);
    _parseResponse(res);
  }

  Future<List<LeaderboardEntryDto>> getWeeklyLeaderboard(String baseUrl, String token) async {
    final res = await _client
        .get(_uri(baseUrl, 'api/v1/leaderboard/weekly'), headers: _headers(token: token))
        .timeout(_defaultTimeout);
    final json = _parseResponse(res);
    final entries = (json['entries'] as List<dynamic>?) ??
        (json['leaderboard'] as List<dynamic>?) ??
        const [];
    return entries.map((e) => LeaderboardEntryDto.fromJson(e as Map<String, dynamic>)).toList();
  }

  Future<List<LeaderboardEntryDto>> getFriends(String baseUrl, String token) async {
    final res = await _client
        .get(_uri(baseUrl, 'api/v1/friends'), headers: _headers(token: token))
        .timeout(_defaultTimeout);
    final json = _parseResponse(res);
    final entries = (json['friends'] as List<dynamic>?) ?? const [];
    return entries.map((e) => LeaderboardEntryDto.fromJson(e as Map<String, dynamic>)).toList();
  }

  Future<String> addFriend(String baseUrl, String token, String friendCode) async {
    final res = await _client
        .post(
          _uri(baseUrl, 'api/v1/friends/add'),
          headers: _headers(token: token),
          body: jsonEncode({'friendCode': friendCode}),
        )
        .timeout(_defaultTimeout);
    final json = _parseResponse(res);
    return (json['message'] as String?) ?? 'دوست جدید با موفقیت اضافه شد!';
  }

  Future<String> nudgeFriend(String baseUrl, String token, String friendUserId) async {
    final res = await _client
        .post(
          _uri(baseUrl, 'api/v1/friends/nudge'),
          headers: _headers(token: token),
          body: jsonEncode({'friendUserId': friendUserId}),
        )
        .timeout(_defaultTimeout);
    final json = _parseResponse(res);
    return (json['message'] as String?) ?? 'تلنگر انگیزشی ارسال شد!';
  }

  // --- AI & Neural TTS Endpoints ---
  Future<String> explainMistake(
    String baseUrl, {
    required String targetLanguage,
    required String question,
    required String userAnswer,
    required String correctAnswer,
  }) async {
    final res = await _client
        .post(
          _uri(baseUrl, 'api/v1/coach/explain'),
          headers: _headers(),
          body: jsonEncode({
            'targetLanguage': targetLanguage,
            'question': question,
            'userAnswer': userAnswer,
            'correctAnswer': correctAnswer,
          }),
        )
        .timeout(_aiTimeout);
    final json = _parseResponse(res);
    return (json['reply'] as String?) ?? '';
  }

  Future<String> roleplayChat(
    String baseUrl, {
    required String targetLanguage,
    required String scenario,
    required String history,
    required String message,
  }) async {
    final res = await _client
        .post(
          _uri(baseUrl, 'api/v1/coach/chat'),
          headers: _headers(),
          body: jsonEncode({
            'targetLanguage': targetLanguage,
            'scenario': scenario,
            'history': history,
            'message': message,
          }),
        )
        .timeout(_aiTimeout);
    final json = _parseResponse(res);
    return (json['reply'] as String?) ?? '';
  }

  Future<List<Map<String, dynamic>>> generatePractice(
    String baseUrl, {
    required String targetLanguage,
    required String topic,
    required String level,
  }) async {
    final res = await _client
        .post(
          _uri(baseUrl, 'api/v1/coach/practice'),
          headers: _headers(),
          body: jsonEncode({
            'targetLanguage': targetLanguage,
            'topic': topic,
            'level': level,
          }),
        )
        .timeout(_aiTimeout);
    final json = _parseResponse(res);
    final list = (json['questions'] as List<dynamic>?) ?? const [];
    return list.whereType<Map<String, dynamic>>().toList();
  }

  // --- Once-Per-Day Free Heart Recovery (DB-checked per account) ---
  Future<RemoteProfileDto> recoverFreeHeart(String baseUrl, String token) async {
    final res = await _client
        .post(
          _uri(baseUrl, 'api/v1/hearts/recover-free'),
          headers: _headers(token: token),
        )
        .timeout(_defaultTimeout);
    final json = _parseResponse(res);
    final profileJson = (json['profile'] as Map<String, dynamic>?) ?? json;
    return RemoteProfileDto.fromJson(profileJson);
  }

  // --- Managed Kaya AI (GLM 5.3 Flash) Coach Quota, Managed Chat & Saved Conversations ---
  Future<Map<String, dynamic>> getCoachQuota(
    String baseUrl, {
    String? token,
    String? accountKey,
  }) async {
    final res = await _client
        .get(
          _uri(baseUrl, 'api/v1/coach/quota'),
          headers: _headers(token: token, accountKey: accountKey),
        )
        .timeout(_defaultTimeout);
    return _parseResponse(res);
  }

  Future<Map<String, dynamic>> sendManagedCoachChat(
    String baseUrl, {
    String? token,
    String? accountKey,
    String? idempotencyKey,
    required Map<String, dynamic> payload,
  }) async {
    final res = await _client
        .post(
          _uri(baseUrl, 'api/v1/coach/managed-chat'),
          headers: _headers(
            token: token,
            accountKey: accountKey,
            idempotencyKey: idempotencyKey,
          ),
          body: jsonEncode(payload),
        )
        .timeout(_aiTimeout);
    return _parseResponse(res);
  }

  Future<List<Map<String, dynamic>>> listCoachConversations(
    String baseUrl,
    String token,
  ) async {
    final res = await _client
        .get(_uri(baseUrl, 'api/v1/coach/conversations'), headers: _headers(token: token))
        .timeout(_defaultTimeout);
    final json = _parseResponse(res);
    final raw = (json['conversations'] as List<dynamic>?) ?? const [];
    return raw.whereType<Map<String, dynamic>>().toList();
  }

  Future<Map<String, dynamic>> createCoachConversation(
    String baseUrl,
    String token,
    Map<String, dynamic> payload,
  ) async {
    final res = await _client
        .post(
          _uri(baseUrl, 'api/v1/coach/conversations'),
          headers: _headers(token: token),
          body: jsonEncode(payload),
        )
        .timeout(_defaultTimeout);
    return _parseResponse(res);
  }

  Future<Map<String, dynamic>> getCoachConversation(
    String baseUrl,
    String token,
    String conversationId,
  ) async {
    final res = await _client
        .get(
          _uri(baseUrl, 'api/v1/coach/conversations/${Uri.encodeComponent(conversationId)}'),
          headers: _headers(token: token),
        )
        .timeout(_defaultTimeout);
    return _parseResponse(res);
  }

  Future<Map<String, dynamic>> updateCoachConversation(
    String baseUrl,
    String token,
    String conversationId,
    Map<String, dynamic> payload,
  ) async {
    final res = await _client
        .patch(
          _uri(baseUrl, 'api/v1/coach/conversations/${Uri.encodeComponent(conversationId)}'),
          headers: _headers(token: token),
          body: jsonEncode(payload),
        )
        .timeout(_defaultTimeout);
    return _parseResponse(res);
  }

  Future<void> deleteCoachConversation(
    String baseUrl,
    String token,
    String conversationId,
  ) async {
    final res = await _client
        .delete(
          _uri(baseUrl, 'api/v1/coach/conversations/${Uri.encodeComponent(conversationId)}'),
          headers: _headers(token: token),
        )
        .timeout(_defaultTimeout);
    _parseResponse(res);
  }

  Future<Map<String, dynamic>> sendCoachMessage(
    String baseUrl,
    String token,
    String conversationId,
    Map<String, dynamic> payload, {
    String? idempotencyKey,
  }) async {
    final res = await _client
        .post(
          _uri(
            baseUrl,
            'api/v1/coach/conversations/${Uri.encodeComponent(conversationId)}/messages',
          ),
          headers: _headers(token: token, idempotencyKey: idempotencyKey),
          body: jsonEncode(payload),
        )
        .timeout(_aiTimeout);
    return _parseResponse(res);
  }
}
