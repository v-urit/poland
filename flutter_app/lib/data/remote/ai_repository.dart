import 'package:flutter/foundation.dart' show kIsWeb;
import '../local/app_preferences.dart';
import '../curriculum/distractor_quality_filter.dart';
import '../models/models.dart';
import 'poland_api_service.dart';

class AiReply {
  final String text;
  final bool fromLiveServer;

  const AiReply({required this.text, required this.fromLiveServer});
}

/// Calls Go VPS `/api/v1/coach/*` endpoints with rich offline Persian fallbacks
/// for all 9 languages when offline or when server is unreachable.
class AiRepository {
  AiRepository({PolandApiClient? apiClient}) : _api = apiClient ?? PolandApiClient();

  final PolandApiClient _api;

  String _resolveBaseUrl(AppSettingsSnapshot settings) {
    if (!settings.isSignedIn) return '';
    if (settings.isServerConfigured) {
      return PolandApiClient.normalizeBaseUrl(settings.apiBaseUrl);
    }
    return kIsWeb ? Uri.base.origin : '';
  }

  Future<AiReply> explainMistake({
    required String targetLanguageNameFa,
    required String question,
    required String userAnswer,
    required String correctAnswer,
    String fallbackTip = '',
  }) async {
    final settings = await AppPreferences.instance.load();
    final baseUrl = _resolveBaseUrl(settings);
    if (baseUrl.isNotEmpty) {
      try {
        final reply = await _api.explainMistake(
          baseUrl,
          token: settings.authToken,
          targetLanguage: targetLanguageNameFa,
          question: question,
          userAnswer: userAnswer,
          correctAnswer: correctAnswer,
        );
        if (reply.trim().isNotEmpty) {
          return AiReply(text: reply.trim(), fromLiveServer: true);
        }
      } catch (_) {}
    }

    final tipLine = fallbackTip.isNotEmpty ? '\n\nنکته گرامری: $fallbackTip' : '';
    return AiReply(
      text: 'اُرا کمکت می‌کنه! ✨\n'
          'پاسخ درست در زبان $targetLanguageNameFa عبارت «$correctAnswer» هست '
          '(شما «$userAnswer» رو انتخاب کردی).$tipLine\n'
          'توصیه اُرا: دو بار با صدای بلند «$correctAnswer» رو تکرار کن تا تو حافظه‌ات تثبیت بشه!',
      fromLiveServer: false,
    );
  }

  Future<AiReply> roleplayChat({
    required String courseId,
    required String targetLanguageNameFa,
    required CoachScenario scenario,
    required List<CoachMessage> history,
    required String userMessage,
  }) async {
    final settings = await AppPreferences.instance.load();
    final baseUrl = _resolveBaseUrl(settings);
    if (baseUrl.isNotEmpty) {
      try {
        final recent = history.length > 6 ? history.sublist(history.length - 6) : history;
        final historyText = recent
            .map((m) => '${m.fromUser ? 'Learner' : 'OraCoach'}: ${m.text}')
            .join('\n');
        final reply = await _api.roleplayChat(
          baseUrl,
          token: settings.authToken,
          targetLanguage: targetLanguageNameFa,
          scenario: '${scenario.titleFa} (${scenario.subtitleFa})',
          history: historyText,
          message: userMessage,
        );
        if (reply.trim().isNotEmpty) {
          return AiReply(text: reply.trim(), fromLiveServer: true);
        }
      } catch (_) {}
    }

    final offline = _offlineRoleplayReply(courseId, scenario.id);
    return AiReply(text: offline, fromLiveServer: false);
  }

  Future<List<Exercise>> generateCustomPractice({
    required String courseId,
    required String targetLanguageNameFa,
    required String topic,
    required String level,
  }) async {
    final settings = await AppPreferences.instance.load();
    final baseUrl = _resolveBaseUrl(settings);
    if (baseUrl.isNotEmpty) {
      try {
        final rows = await _api.generatePractice(
          baseUrl,
          token: settings.authToken,
          targetLanguage: targetLanguageNameFa,
          topic: topic,
          level: level,
        );
        final parsed = <Exercise>[];
        for (var i = 0; i < rows.length; i++) {
          final r = rows[i];
          final target = (r['targetText'] as String?)?.trim() ?? '';
          final correct = (r['correctAnswer'] as String?)?.trim() ?? '';
          final opts = ((r['options'] as List<dynamic>?) ?? const [])
              .map((e) => e.toString().trim())
              .where((e) => e.isNotEmpty)
              .toList();
          if (target.isNotEmpty &&
              correct.isNotEmpty &&
              DistractorQualityFilter.isCleanOptionText(target) &&
              DistractorQualityFilter.isCleanOptionText(correct) &&
              opts.length >= 2) {
            final cleanOpts = DistractorQualityFilter.pickCleanOptions(
              correct: correct,
              candidates: opts,
              seed: target.hashCode ^ i,
              isPersianOptions:
                  DistractorQualityFilter.looksLikePersianOption(correct, courseId),
              courseId: courseId,
            );
            parsed.add(
              MultipleChoiceExercise(
                id: 'ai_custom_${DateTime.now().millisecondsSinceEpoch}_$i',
                promptFa: (r['promptFa'] as String?) ?? 'معنی دقیق این عبارت در موضوع «$topic» چیست؟',
                targetText: target,
                options: cleanOpts,
                correctAnswer: correct,
                grammarTipFa: (r['grammarTipFa'] as String?) ?? 'تمرین اختصاصی ساخته‌شده توسط مربی اُرا.',
                speakTarget: true,
              ),
            );
          }
        }
        if (parsed.isNotEmpty) return parsed;
      } catch (_) {}
    }

    return _offlineCustomPractice(courseId, topic);
  }

  String _offlineRoleplayReply(String courseId, String scenarioId) {
    switch (courseId) {
      case 'es':
        return '¡Muy bien! ¿Qué te gustaría pedir hoy?\n\n'
            'ترجمه: خیلی عالی! امروز چی دوست داری سفارش بدی؟\n'
            '💡 نکته اُرا: می‌تونی با «Quisiera un café, por favor» جواب بدی.';
      case 'de':
        return 'Sehr gut gemacht! Was möchtest du heute machen?\n\n'
            'ترجمه: خیلی خوب گفتی! امروز می‌خوای چیکار کنی؟\n'
            '💡 نکته اُرا: برای پاسخ مؤدبانه از «Ich möchte...» استفاده کن.';
      case 'fr':
        return 'Très bien ! Qu’est-ce que vous souhaitez aujourd’hui ?\n\n'
            'ترجمه: بسیار عالی! امروز چه چیزی میل دارید؟\n'
            '💡 نکته اُرا: می‌تونی بگی «Je voudrais un café, s’il vous plaît».';
      case 'zh':
        return '非常好！请问您今天想喝点什么？\n\n'
            'ترجمه: خیلی عالی! ببخشید امروز چی میل دارید بنوشید؟\n'
            '💡 نکته اُرا: می‌تونی جواب بدی «我要一杯茶» (وُ یائو ای بِی چا).';
      case 'ar':
        return 'أحسنتَ! كيف يمكنني مساعدتك اليوم؟\n\n'
            'ترجمه: آفرین! چطور می‌تونم امروز کمکت کنم؟\n'
            '💡 نکته اُرا: می‌تونی بگی «أريد قهوة من فضلك».';
      case 'ru':
        return 'Отлично! Что вы хотите заказать сегодня?\n\n'
            'ترجمه: عالیه! امروز چی می‌خواین سفارش بدین؟\n'
            '💡 نکته اُرا: می‌تونی بگی «Я хочу кофе, пожалуйста».';
      case 'tr':
        return 'Harika! Bugün ne sipariş etmek istersiniz?\n\n'
            'ترجمه: فوق‌العاده! امروز چه چیزی می‌خواهید سفارش دهید؟\n'
            '💡 نکته اُرا: می‌تونی بگی «Bir Türk kahvesi alabilir miyim, lütfen?».';
      case 'hy':
        return 'Հրաշալի է։ Այսօր ի՞նչ կցանկանաք պատվիրել։\n\n'
            'ترجمه: فوق‌العاده است! امروز چه چیزی می‌خواهید سفارش دهید؟\n'
            '💡 نکته اُرا: می‌تونی بگی «Խնդրում եմ մեկ սուրճ» (خِندروم اِم مِک سورچ).';
      default:
        return 'Great job! How would you respond next in this situation?\n\n'
            'ترجمه: عالی بود! در ادامه این موقعیت چطور پاسخ می‌دی؟\n'
            '💡 نکته اُرا: سعی کن با یک جمله کامل انگلیسی جواب بدی (مثلاً: Could I have..., please?).';
    }
  }

  List<Exercise> _offlineCustomPractice(String courseId, String topic) {
    switch (courseId) {
      case 'es':
        return [
          MultipleChoiceExercise(
            id: 'off_es_1',
            promptFa: 'تمرین موضوع «$topic»: معنی این جمله چیست؟',
            targetText: 'Necesito ayuda, por favor',
            options: ['لطفاً به کمک نیاز دارم', 'فردا می‌بینمت', 'اسم من سارا است', 'هوا عالی است'],
            correctAnswer: 'لطفاً به کمک نیاز دارم',
            grammarTipFa: 'Necesito یعنی «نیاز دارم».',
          ),
          MultipleChoiceExercise(
            id: 'off_es_2',
            promptFa: 'تمرین موضوع «$topic»: بهترین پاسخ کدام است؟',
            targetText: 'Muchas gracias por tu tiempo',
            options: ['ممنون بابت وقتت', 'ببخشید دیر کردم', 'اینجا کجاست؟', 'صورت‌حساب لطفاً'],
            correctAnswer: 'ممنون بابت وقتت',
            grammarTipFa: 'por tu tiempo = بابت وقتت.',
          ),
        ];
      case 'de':
        return [
          MultipleChoiceExercise(
            id: 'off_de_1',
            promptFa: 'تمرین موضوع «$topic»: معنی این جمله چیست؟',
            targetText: 'Können Sie mir bitte helfen?',
            options: ['ممکن است لطفاً به من کمک کنید؟', 'من دانشجو هستم', 'قطار کی حرکت می‌کند؟', 'بسیار خوشمزه بود'],
            correctAnswer: 'ممکن است لطفاً به من کمک کنید؟',
            grammarTipFa: 'Können Sie... ساختار بسیار محترمانه در آلمانی است.',
          ),
        ];
      case 'fr':
        return [
          MultipleChoiceExercise(
            id: 'off_fr_1',
            promptFa: 'تمرین موضوع «$topic»: معنی این جمله چیست؟',
            targetText: 'Pouvez-vous m’aider, s’il vous plaît ?',
            options: ['ممکن است لطفاً کمکم کنید؟', 'من در پاریس زندگی می‌کنم', 'فردا هوا آفتابی است', 'از آشنایی خوشبختم'],
            correctAnswer: 'ممکن است لطفاً کمکم کنید؟',
            grammarTipFa: 'Pouvez-vous حالت محترمانه «آیا می‌توانید» است.',
          ),
        ];
      case 'zh':
        return [
          MultipleChoiceExercise(
            id: 'off_zh_1',
            promptFa: 'تمرین موضوع «$topic»: معنی این جمله چیست؟',
            targetText: '请问，你可以帮我吗？',
            options: ['ببخشید، می‌توانید کمکم کنید؟', 'من چای دوست دارم', 'امروز هوا گرم است', 'خیلی خوشحالم'],
            correctAnswer: 'ببخشید، می‌توانید کمکم کنید؟',
            grammarTipFa: '请问 (چینگ وِن) برای شروع مؤدبانه سوال در چینی است.',
          ),
        ];
      case 'ar':
        return [
          MultipleChoiceExercise(
            id: 'off_ar_1',
            promptFa: 'تمرین موضوع «$topic»: معنی این جمله چیست؟',
            targetText: 'هل يمكنك مساعدتي من فضلك؟',
            options: ['آیا می‌توانید لطفاً کمکم کنید؟', 'من از ایران هستم', 'قهوه بسیار خوشمزه است', 'صبح بخیر'],
            correctAnswer: 'آیا می‌توانید لطفاً کمکم کنید؟',
            grammarTipFa: 'هل يمكنك = آیا می‌توانی.',
          ),
        ];
      case 'ru':
        return [
          MultipleChoiceExercise(
            id: 'off_ru_1',
            promptFa: 'تمرین موضوع «$topic»: معنی این جمله چیست؟',
            targetText: 'Вы можете мне помочь?',
            options: ['می‌توانید به من کمک کنید؟', 'من روسی یاد می‌گیرم', 'امروز روز خوبی است', 'خیلی ممنونم'],
            correctAnswer: 'می‌توانید به من کمک کنید؟',
            grammarTipFa: 'помочь = کمک کردن.',
          ),
        ];
      case 'tr':
        return [
          MultipleChoiceExercise(
            id: 'off_tr_1',
            promptFa: 'تمرین موضوع «$topic»: معنی این جمله چیست؟',
            targetText: 'Bana yardım edebilir misiniz, lütfen?',
            options: ['ممکن است لطفاً به من کمک کنید؟', 'من هر روز ترکی می‌خوانم', 'صورت‌حساب لطفاً', 'از آشنایی خوشبختم'],
            correctAnswer: 'ممکن است لطفاً به من کمک کنید؟',
            grammarTipFa: 'yardım etmek = کمک کردن؛ edebilir misiniz = آیا می‌توانید.',
          ),
        ];
      case 'hy':
        return [
          MultipleChoiceExercise(
            id: 'off_hy_1',
            promptFa: 'تمرین موضوع «$topic»: معنی این جمله چیست؟',
            targetText: 'Կարո՞ղ եք ինձ օգնել, խնդրում եմ։',
            options: ['می‌توانید لطفاً به من کمک کنید؟', 'من در ایروان هستم', 'این غذا خیلی خوشمزه است', 'صبح بخیر'],
            correctAnswer: 'می‌توانید لطفاً به من کمک کنید؟',
            grammarTipFa: 'Կարո՞ղ եք = آیا می‌توانید، օգնել = کمک کردن.',
          ),
        ];
      default:
        return [
          MultipleChoiceExercise(
            id: 'off_en_1',
            promptFa: 'تمرین موضوع «$topic»: معنی دقیق این جمله چیست؟',
            targetText: 'Could you please explain that again?',
            options: [
              'ممکن است لطفاً آن را دوباره توضیح دهید؟',
              'کی به فرودگاه می‌رسیم؟',
              'من هر روز تمرین می‌کنم',
              'این غذا بسیار خوشمزه است',
            ],
            correctAnswer: 'ممکن است لطفاً آن را دوباره توضیح دهید؟',
            grammarTipFa: 'Could you please...? مؤدبانه‌ترین روش درخواست در انگلیسی است.',
          ),
          MultipleChoiceExercise(
            id: 'off_en_2',
            promptFa: 'تمرین موضوع «$topic»: معنی این عبارت چیست؟',
            targetText: 'That sounds like a great idea!',
            options: [
              'به نظر ایده فوق‌العاده‌ای می‌آید!',
              'متأسفم الان وقت ندارم',
              'لطفاً آهسته‌تر صحبت کنید',
              'هزینه این چقدر می‌شود؟',
            ],
            correctAnswer: 'به نظر ایده فوق‌العاده‌ای می‌آید!',
            grammarTipFa: 'That sounds like... یعنی «به نظر می‌رسد که...».',
          ),
        ];
    }
  }
}
