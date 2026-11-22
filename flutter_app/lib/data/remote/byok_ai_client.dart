import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/coach_models.dart';

class ModelUnavailableException implements Exception {
  final AiProviderType provider;
  final String modelId;
  final String message;

  const ModelUnavailableException({
    required this.provider,
    required this.modelId,
    required this.message,
  });

  @override
  String toString() => message;
}

class ByokChatResult {
  final String content;
  final String thinkingContent;

  const ByokChatResult({
    required this.content,
    this.thinkingContent = '',
  });
}

/// Direct multi-provider BYOK client for Google AI Studio, OpenRouter, OpenCode,
/// Claude (Anthropic), and OpenAI. Used when the user supplies their own API key
/// locally (offline/guest mode or direct connection).
///
/// Design rules:
/// - `analyzeAvailableModels` is invoked ONLY once when the user adds/analyzes a key.
/// - `sendChat` NEVER re-polls `/models` before sending; ONLY if the upstream API
///   returns a model-unavailability error does it throw `ModelUnavailableException`.
class ByokAiClient {
  ByokAiClient({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;
  static const _timeout = Duration(seconds: 45);

  static String maskKeyHint(String key) {
    final k = key.trim();
    if (k.length <= 8) return '••••';
    return '${k.substring(0, 4)}••••${k.substring(k.length - 4)}';
  }

  static bool looksLikeModelUnavailable(int statusCode, String body) {
    if (statusCode == 404 || statusCode == 410) return true;
    if (statusCode == 400 || statusCode == 403) {
      final lower = body.toLowerCase();
      const markers = [
        'model_not_found',
        'model not found',
        'is not found',
        'does not exist',
        'not supported for generatecontent',
        'model is deprecated',
        'deprecated',
        'no access to model',
        'not available for this',
        'model unavailable',
      ];
      for (final m in markers) {
        if (lower.contains(m)) return true;
      }
    }
    return false;
  }

  /// One-time discovery of available chat models for a given provider + API key.
  Future<List<CoachModelOption>> analyzeAvailableModels({
    required AiProviderType provider,
    required String apiKey,
  }) async {
    final key = apiKey.trim();
    if (key.isEmpty) {
      throw Exception('ابتدا کلید API خود را وارد کنید.');
    }

    switch (provider) {
      case AiProviderType.googleAiStudio:
        final uri = Uri.parse(
          'https://generativelanguage.googleapis.com/v1beta/models?pageSize=100&key=${Uri.encodeQueryComponent(key)}',
        );
        final res = await _client.get(uri).timeout(_timeout);
        if (res.statusCode == 400 || res.statusCode == 401 || res.statusCode == 403) {
          throw Exception('کلید Google AI Studio نامعتبر است یا دسترسی لازم را ندارد.');
        }
        if (res.statusCode < 200 || res.statusCode >= 300) {
          throw Exception('خطا در آنالیز مدل‌های Google AI Studio (کد ${res.statusCode}).');
        }
        final json = jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
        final rawModels = (json['models'] as List<dynamic>?) ?? const [];
        final out = <CoachModelOption>[];
        for (final item in rawModels.whereType<Map<String, dynamic>>()) {
          final methods = ((item['supportedGenerationMethods'] as List<dynamic>?) ?? const [])
              .map((e) => e.toString())
              .toList();
          if (!methods.contains('generateContent')) continue;
          final rawName = (item['name'] as String?) ?? '';
          final id = rawName.startsWith('models/') ? rawName.substring(7) : rawName;
          final lower = id.toLowerCase();
          if (id.isEmpty ||
              lower.contains('embedding') ||
              lower.contains('aqa') ||
              lower.contains('imagen') ||
              lower.contains('tts') ||
              lower.contains('veo')) {
            continue;
          }
          final label = ((item['displayName'] as String?) ?? '').trim();
          out.add(CoachModelOption(id: id, displayName: label.isNotEmpty ? label : id));
        }
        out.sort((a, b) => b.id.compareTo(a.id));
        if (out.isEmpty) {
          throw Exception('هیچ مدل متنی در دسترس برای این کلید Google AI Studio یافت نشد.');
        }
        return out;

      case AiProviderType.openRouter:
        final authRes = await _client
            .get(
              Uri.parse('https://openrouter.ai/api/v1/auth/key'),
              headers: {'Authorization': 'Bearer $key'},
            )
            .timeout(_timeout);
        if (authRes.statusCode == 401 || authRes.statusCode == 403) {
          throw Exception('کلید OpenRouter نامعتبر است.');
        }
        final res = await _client
            .get(
              Uri.parse('https://openrouter.ai/api/v1/models'),
              headers: {'Authorization': 'Bearer $key'},
            )
            .timeout(_timeout);
        if (res.statusCode < 200 || res.statusCode >= 300) {
          throw Exception('خطا در دریافت مدل‌های OpenRouter (کد ${res.statusCode}).');
        }
        final json = jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
        final data = (json['data'] as List<dynamic>?) ?? const [];
        final out = <CoachModelOption>[];
        for (final item in data.whereType<Map<String, dynamic>>()) {
          final id = (item['id'] as String?) ?? '';
          if (id.isEmpty) continue;
          final name = ((item['name'] as String?) ?? '').trim();
          out.add(CoachModelOption(id: id, displayName: name.isNotEmpty ? name : id));
          if (out.length >= 120) break;
        }
        if (out.isEmpty) {
          throw Exception('مدلی در OpenRouter یافت نشد.');
        }
        return out;

      case AiProviderType.openCode:
        final res = await _client
            .get(
              Uri.parse('https://opencode.ai/zen/v1/models'),
              headers: {'Authorization': 'Bearer $key'},
            )
            .timeout(_timeout);
        if (res.statusCode == 401 || res.statusCode == 403) {
          throw Exception('کلید OpenCode نامعتبر است.');
        }
        if (res.statusCode < 200 || res.statusCode >= 300) {
          throw Exception('خطا در دریافت مدل‌های OpenCode (کد ${res.statusCode}).');
        }
        final json = jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
        final data = (json['data'] as List<dynamic>?) ?? const [];
        final out = data
            .whereType<Map<String, dynamic>>()
            .map((m) => (m['id'] as String?) ?? '')
            .where((id) => id.isNotEmpty)
            .map((id) => CoachModelOption(id: id, displayName: id))
            .toList();
        if (out.isEmpty) {
          throw Exception('مدلی برای این کلید OpenCode در دسترس نیست.');
        }
        return out;

      case AiProviderType.claude:
        final res = await _client
            .get(
              Uri.parse('https://api.anthropic.com/v1/models'),
              headers: {
                'x-api-key': key,
                'anthropic-version': '2023-06-01',
                'anthropic-dangerous-direct-browser-access': 'true',
              },
            )
            .timeout(_timeout);
        if (res.statusCode == 401 || res.statusCode == 403) {
          throw Exception('کلید Claude (Anthropic) نامعتبر است.');
        }
        if (res.statusCode < 200 || res.statusCode >= 300) {
          throw Exception('خطا در دریافت مدل‌های Claude (کد ${res.statusCode}).');
        }
        final json = jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
        final data = (json['data'] as List<dynamic>?) ?? const [];
        final out = <CoachModelOption>[];
        for (final item in data.whereType<Map<String, dynamic>>()) {
          final id = (item['id'] as String?) ?? '';
          if (id.isEmpty) continue;
          final name = ((item['display_name'] as String?) ?? '').trim();
          out.add(CoachModelOption(id: id, displayName: name.isNotEmpty ? name : id));
        }
        if (out.isEmpty) {
          throw Exception('هیچ مدلی برای این کلید Claude یافت نشد.');
        }
        return out;

      case AiProviderType.openAi:
        final res = await _client
            .get(
              Uri.parse('https://api.openai.com/v1/models'),
              headers: {'Authorization': 'Bearer $key'},
            )
            .timeout(_timeout);
        if (res.statusCode == 401 || res.statusCode == 403) {
          throw Exception('کلید OpenAI نامعتبر است.');
        }
        if (res.statusCode < 200 || res.statusCode >= 300) {
          throw Exception('خطا در دریافت مدل‌های OpenAI (کد ${res.statusCode}).');
        }
        final json = jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
        final data = (json['data'] as List<dynamic>?) ?? const [];
        final out = <CoachModelOption>[];
        for (final item in data.whereType<Map<String, dynamic>>()) {
          final id = (item['id'] as String?) ?? '';
          final lower = id.toLowerCase();
          if (!(lower.startsWith('gpt-') ||
              lower.startsWith('o1') ||
              lower.startsWith('o3') ||
              lower.startsWith('o4') ||
              lower.startsWith('chatgpt'))) {
            continue;
          }
          if (lower.contains('audio') ||
              lower.contains('realtime') ||
              lower.contains('transcribe') ||
              lower.contains('tts') ||
              lower.contains('image') ||
              lower.contains('embedding')) {
            continue;
          }
          out.add(CoachModelOption(id: id, displayName: id));
        }
        out.sort((a, b) => b.id.compareTo(a.id));
        if (out.isEmpty) {
          throw Exception('هیچ مدل متنی در دسترس برای این کلید OpenAI یافت نشد.');
        }
        return out;

      case AiProviderType.polandDefault:
        return const [];
    }
  }

  /// Sends a chat turn directly to the selected provider + model without re-checking `/models`.
  Future<ByokChatResult> sendChat({
    required AiProviderType provider,
    required String apiKey,
    required String modelId,
    required String systemPrompt,
    required List<CoachChatMessage> turns,
    required bool thinkingEnabled,
  }) async {
    final key = apiKey.trim();
    if (key.isEmpty) {
      throw Exception('کلید API برای ${provider.labelFa} ثبت نشده است.');
    }
    if (modelId.trim().isEmpty) {
      throw Exception('لطفاً ابتدا یک مدل از تنظیمات مربی انتخاب کنید.');
    }

    switch (provider) {
      case AiProviderType.googleAiStudio:
        return _callGemini(
          apiKey: key,
          modelId: modelId,
          systemPrompt: systemPrompt,
          turns: turns,
          thinkingEnabled: thinkingEnabled,
        );
      case AiProviderType.claude:
        return _callClaude(
          apiKey: key,
          modelId: modelId,
          systemPrompt: systemPrompt,
          turns: turns,
          thinkingEnabled: thinkingEnabled,
        );
      case AiProviderType.openRouter:
        return _callOpenAiCompat(
          provider: provider,
          endpoint: 'https://openrouter.ai/api/v1/chat/completions',
          apiKey: key,
          modelId: modelId,
          systemPrompt: systemPrompt,
          turns: turns,
          thinkingEnabled: thinkingEnabled,
        );
      case AiProviderType.openCode:
        return _callOpenAiCompat(
          provider: provider,
          endpoint: 'https://opencode.ai/zen/v1/chat/completions',
          apiKey: key,
          modelId: modelId,
          systemPrompt: systemPrompt,
          turns: turns,
          thinkingEnabled: thinkingEnabled,
        );
      case AiProviderType.openAi:
        return _callOpenAiCompat(
          provider: provider,
          endpoint: 'https://api.openai.com/v1/chat/completions',
          apiKey: key,
          modelId: modelId,
          systemPrompt: systemPrompt,
          turns: turns,
          thinkingEnabled: thinkingEnabled,
        );
      case AiProviderType.polandDefault:
        throw Exception('سرویس پیش‌فرض نیازمند اتصال به سرور پولند است.');
    }
  }

  Future<ByokChatResult> _callGemini({
    required String apiKey,
    required String modelId,
    required String systemPrompt,
    required List<CoachChatMessage> turns,
    required bool thinkingEnabled,
  }) async {
    final contents = turns
        .map(
          (t) => {
            'role': t.fromUser ? 'user' : 'model',
            'parts': [
              {'text': t.content}
            ],
          },
        )
        .toList();

    final genCfg = <String, dynamic>{'temperature': 0.7};
    final lower = modelId.toLowerCase();
    final isGemini25 = lower.startsWith('gemini-2.5');
    final isGemini3Or4 = lower.startsWith('gemini-3') || lower.startsWith('gemini-4');

    if (thinkingEnabled) {
      if (isGemini25) {
        genCfg['thinkingConfig'] = {'thinkingBudget': 4096, 'includeThoughts': true};
      } else if (isGemini3Or4) {
        genCfg['thinkingConfig'] = {'thinkingLevel': 'HIGH', 'includeThoughts': true};
      }
    } else {
      if (isGemini25) {
        genCfg['thinkingConfig'] = {'thinkingBudget': 0};
      } else if (isGemini3Or4) {
        genCfg['thinkingConfig'] = {'thinkingLevel': 'LOW'};
      }
    }

    final uri = Uri.parse(
      'https://generativelanguage.googleapis.com/v1beta/models/${Uri.encodeComponent(modelId)}:generateContent',
    );
    final res = await _client
        .post(
          uri,
          headers: {
            'Content-Type': 'application/json',
            'x-goog-api-key': apiKey,
          },
          body: jsonEncode({
            'systemInstruction': {
              'parts': [
                {'text': systemPrompt}
              ],
            },
            'contents': contents,
            'generationConfig': genCfg,
          }),
        )
        .timeout(_timeout);

    final bodyStr = utf8.decode(res.bodyBytes);
    if (res.statusCode < 200 || res.statusCode >= 300) {
      if (looksLikeModelUnavailable(res.statusCode, bodyStr)) {
        throw ModelUnavailableException(
          provider: AiProviderType.googleAiStudio,
          modelId: modelId,
          message:
              'این مدل ($modelId) دیگر برای این کلید API در دسترس نیست. لطفاً از تنظیمات مربی مدل دیگری انتخاب کنید.',
        );
      }
      throw Exception('خطای Google AI Studio (کد ${res.statusCode}).');
    }

    final json = jsonDecode(bodyStr) as Map<String, dynamic>;
    final candidates = (json['candidates'] as List<dynamic>?) ?? const [];
    if (candidates.isEmpty) {
      throw Exception('پاسخ خالی از Google AI Studio دریافت شد.');
    }
    final contentMap = (candidates.first as Map<String, dynamic>)['content'] as Map<String, dynamic>?;
    final parts = (contentMap?['parts'] as List<dynamic>?) ?? const [];
    final answers = <String>[];
    final thoughts = <String>[];
    for (final p in parts.whereType<Map<String, dynamic>>()) {
      final text = ((p['text'] as String?) ?? '').trim();
      if (text.isEmpty) continue;
      if (p['thought'] == true) {
        thoughts.add(text);
      } else {
        answers.add(text);
      }
    }
    return ByokChatResult(
      content: answers.join('\n').trim(),
      thinkingContent: thoughts.join('\n').trim(),
    );
  }

  Future<ByokChatResult> _callClaude({
    required String apiKey,
    required String modelId,
    required String systemPrompt,
    required List<CoachChatMessage> turns,
    required bool thinkingEnabled,
  }) async {
    final payload = <String, dynamic>{
      'model': modelId,
      'max_tokens': 4096,
      'system': systemPrompt,
      'messages': turns.map((t) => {'role': t.role, 'content': t.content}).toList(),
    };
    if (thinkingEnabled) {
      payload['thinking'] = {'type': 'enabled', 'budget_tokens': 2048};
    }

    final res = await _client
        .post(
          Uri.parse('https://api.anthropic.com/v1/messages'),
          headers: {
            'Content-Type': 'application/json',
            'x-api-key': apiKey,
            'anthropic-version': '2023-06-01',
            'anthropic-dangerous-direct-browser-access': 'true',
          },
          body: jsonEncode(payload),
        )
        .timeout(_timeout);

    final bodyStr = utf8.decode(res.bodyBytes);
    if (res.statusCode < 200 || res.statusCode >= 300) {
      if (looksLikeModelUnavailable(res.statusCode, bodyStr)) {
        throw ModelUnavailableException(
          provider: AiProviderType.claude,
          modelId: modelId,
          message:
              'این مدل ($modelId) دیگر برای این کلید API در دسترس نیست. لطفاً از تنظیمات مربی مدل دیگری انتخاب کنید.',
        );
      }
      throw Exception('خطای Claude (کد ${res.statusCode}).');
    }

    final json = jsonDecode(bodyStr) as Map<String, dynamic>;
    final blocks = (json['content'] as List<dynamic>?) ?? const [];
    final answers = <String>[];
    final thoughts = <String>[];
    for (final b in blocks.whereType<Map<String, dynamic>>()) {
      if (b['type'] == 'thinking') {
        final t = ((b['thinking'] as String?) ?? '').trim();
        if (t.isNotEmpty) thoughts.add(t);
      } else if (b['type'] == 'text') {
        final t = ((b['text'] as String?) ?? '').trim();
        if (t.isNotEmpty) answers.add(t);
      }
    }
    return ByokChatResult(
      content: answers.join('\n').trim(),
      thinkingContent: thoughts.join('\n').trim(),
    );
  }

  Future<ByokChatResult> _callOpenAiCompat({
    required AiProviderType provider,
    required String endpoint,
    required String apiKey,
    required String modelId,
    required String systemPrompt,
    required List<CoachChatMessage> turns,
    required bool thinkingEnabled,
  }) async {
    final msgs = <Map<String, dynamic>>[
      {'role': 'system', 'content': systemPrompt},
      for (final t in turns) {'role': t.role, 'content': t.content},
    ];
    final payload = <String, dynamic>{
      'model': modelId,
      'messages': msgs,
    };
    final lower = modelId.toLowerCase();
    if (provider == AiProviderType.openRouter) {
      payload['reasoning'] = {'effort': thinkingEnabled ? 'high' : 'none'};
    } else if (provider == AiProviderType.openCode) {
      if (thinkingEnabled) payload['reasoning_effort'] = 'high';
    } else if (provider == AiProviderType.openAi) {
      if (thinkingEnabled &&
          (lower.startsWith('o1') ||
              lower.startsWith('o3') ||
              lower.startsWith('o4') ||
              lower.startsWith('gpt-5'))) {
        payload['reasoning_effort'] = 'medium';
      }
    }

    final res = await _client
        .post(
          Uri.parse(endpoint),
          headers: {
            'Content-Type': 'application/json',
            'Authorization': 'Bearer $apiKey',
            if (provider == AiProviderType.openRouter) ...{
              'HTTP-Referer': 'https://poland.app',
              'X-Title': 'Poland Language App',
            },
          },
          body: jsonEncode(payload),
        )
        .timeout(_timeout);

    final bodyStr = utf8.decode(res.bodyBytes);
    if (res.statusCode < 200 || res.statusCode >= 300) {
      if (looksLikeModelUnavailable(res.statusCode, bodyStr)) {
        throw ModelUnavailableException(
          provider: provider,
          modelId: modelId,
          message:
              'این مدل ($modelId) دیگر برای این کلید API در دسترس نیست. لطفاً از تنظیمات مربی مدل دیگری انتخاب کنید.',
        );
      }
      throw Exception('خطای ${provider.labelFa} (کد ${res.statusCode}).');
    }

    final json = jsonDecode(bodyStr) as Map<String, dynamic>;
    final choices = (json['choices'] as List<dynamic>?) ?? const [];
    if (choices.isEmpty) {
      throw Exception('پاسخ خالی از مدل دریافت شد.');
    }
    final msg = (choices.first as Map<String, dynamic>)['message'] as Map<String, dynamic>? ?? const {};
    final content = ((msg['content'] as String?) ?? '').trim();
    final thought = ((msg['reasoning_content'] as String?) ?? (msg['reasoning'] as String?) ?? '').trim();
    return ByokChatResult(content: content, thinkingContent: thought);
  }
}
