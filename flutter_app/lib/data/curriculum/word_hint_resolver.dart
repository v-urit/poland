import '../../utils/answer_normalizer.dart';
import '../models/models.dart';
import 'cefr_vocab_bank_repository.dart';
import 'curriculum_repository.dart';
import 'distractor_quality_filter.dart';

/// Resolves concise Persian word-by-word glosses (`1–3` meanings) across all 9 Mestra
/// languages for Duolingo-style dotted-underline tappable word hints inside exercises.
class WordHintResolver {
  WordHintResolver._();

  static final _courseTokenCache =
      <String, (List<CefrVocabEntry>, LanguageCourse?, Map<String, List<String>>)>{};
  static final _hanWord = RegExp(r'^[\u3400-\u9fff]+$');

  /// Curated high-frequency grammar words, pronouns, connectors, articles & café essentials
  /// across all 9 languages so common words in sentences (like "oder", "mit", "et", "я")
  /// ALWAYS display crisp dotted-underline hints even before larger shards load.
  static const Map<String, Map<String, List<String>>> _coreGlossaryByCourse = {
    'en': {
      'i': ['من'],
      'im': ['من هستم'],
      'you': ['تو / شما'],
      'he': ['او (مذکر)'],
      'she': ['او (مؤنث)'],
      'we': ['ما'],
      'they': ['آن‌ها'],
      'am': ['هستم'],
      'is': ['است'],
      'are': ['هستی / هستند'],
      'and': ['و'],
      'or': ['یا'],
      'with': ['با'],
      'without': ['بدون'],
      'please': ['لطفاً'],
      'thanks': ['ممنون'],
      'thank': ['تشکر کردن'],
      'hello': ['سلام'],
      'hi': ['سلام'],
      'bye': ['خداحافظ'],
      'goodbye': ['خداحافظ'],
      'yes': ['بله'],
      'no': ['نه / خیر'],
      'water': ['آب'],
      'tea': ['چای'],
      'coffee': ['قهوه'],
      'milk': ['شیر'],
      'sugar': ['شکر'],
      'bread': ['نان'],
      'cookie': ['بیسکویت'],
      'cookies': ['بیسکویت‌ها'],
      'a': ['یک'],
      'an': ['یک'],
      'the': ['آن (معرفه)'],
      'my': ['مال من'],
      'your': ['مال تو / شما'],
      'in': ['در'],
      'on': ['روی'],
      'to': ['به'],
      'for': ['برای'],
      'good': ['خوب'],
      'morning': ['صبح'],
      'night': ['شب'],
      'sorry': ['متأسفم'],
      'excuse': ['ببخشید'],
    },
    'de': {
      'ich': ['من'],
      'du': ['تو'],
      'sie': ['شما / او (مؤنث)'],
      'er': ['او (مذکر)'],
      'wir': ['ما'],
      'bin': ['هستم'],
      'bist': ['هستی'],
      'ist': ['است'],
      'sind': ['هستند / هستیم'],
      'und': ['و'],
      'oder': ['یا'],
      'mit': ['با'],
      'ohne': ['بدون'],
      'bitte': ['لطفاً', 'خواهش می‌کنم'],
      'danke': ['ممنون'],
      'hallo': ['سلام'],
      'tschuss': ['خداحافظ'],
      'tschüss': ['خداحافظ'],
      'ja': ['بله'],
      'nein': ['نه'],
      'tee': ['چای'],
      'kaffee': ['قهوه'],
      'wasser': ['آب'],
      'brot': ['نان'],
      'milch': ['شیر'],
      'zucker': ['شکر'],
      'keks': ['بیسکویت'],
      'kekse': ['بیسکویت‌ها'],
      'ein': ['یک'],
      'eine': ['یک'],
      'der': ['حرف تعریف مذکر'],
      'die': ['حرف تعریف مؤنث/جمع'],
      'das': ['حرف تعریف خنثی'],
      'guten': ['بخیر / خوب'],
      'morgen': ['صبح'],
      'tag': ['روز'],
      'abend': ['عصر'],
      'entschuldigung': ['ببخشید'],
    },
    'es': {
      'yo': ['من'],
      'tu': ['تو'],
      'tú': ['تو'],
      'el': ['او (مذکر)', 'حرف تعریف'],
      'él': ['او (مذکر)'],
      'ella': ['او (مؤنث)'],
      'soy': ['هستم'],
      'eres': ['هستی'],
      'es': ['است'],
      'y': ['و'],
      'o': ['یا'],
      'con': ['با'],
      'sin': ['بدون'],
      'por': ['برای'],
      'favor': ['لطف'],
      'gracias': ['ممنون'],
      'hola': ['سلام'],
      'adios': ['خداحافظ'],
      'adiós': ['خداحافظ'],
      'si': ['بله'],
      'sí': ['بله'],
      'no': ['نه'],
      'cafe': ['قهوه'],
      'café': ['قهوه'],
      'te': ['چای'],
      'té': ['چای'],
      'agua': ['آب'],
      'pan': ['نان'],
      'leche': ['شیر'],
      'azucar': ['شکر'],
      'azúcar': ['شکر'],
      'un': ['یک'],
      'una': ['یک'],
      'la': ['حرف تعریف مؤنث'],
      'buenos': ['بخیر'],
      'dias': ['روزها'],
      'días': ['روزها'],
    },
    'fr': {
      'je': ['من'],
      'tu': ['تو'],
      'vous': ['شما'],
      'il': ['او (مذکر)'],
      'elle': ['او (مؤنث)'],
      'suis': ['هستم'],
      'es': ['هستی'],
      'est': ['است'],
      'et': ['و'],
      'ou': ['یا'],
      'avec': ['با'],
      'sans': ['بدون'],
      'merci': ['ممنون'],
      'bonjour': ['سلام'],
      'salut': ['سلام / خداحافظ'],
      'oui': ['بله'],
      'non': ['نه'],
      'cafe': ['قهوه'],
      'café': ['قهوه'],
      'the': ['چای'],
      'thé': ['چای'],
      'eau': ['آب'],
      'pain': ['نان'],
      'croissant': ['کروسان'],
      'lait': ['شیر'],
      'sucre': ['شکر'],
      'un': ['یک'],
      'une': ['یک'],
      'le': ['حرف تعریف مذکر'],
      'la': ['حرف تعریف مؤنث'],
      'voudrais': ['می‌خواهم (محترمانه)'],
      'sil': ['اگر'],
      'plait': ['لطفاً'],
      'plaît': ['لطفاً'],
    },
    'tr': {
      'ben': ['من'],
      'sen': ['تو'],
      'o': ['او / آن'],
      'biz': ['ما'],
      'siz': ['شما'],
      've': ['و'],
      'veya': ['یا'],
      'ile': ['با'],
      'lutfen': ['لطفاً'],
      'lütfen': ['لطفاً'],
      'tesekkurler': ['ممنون'],
      'teşekkürler': ['ممنون'],
      'merhaba': ['سلام'],
      'selam': ['سلام'],
      'gunaydin': ['صبح بخیر'],
      'günaydın': ['صبح بخیر'],
      'evet': ['بله'],
      'hayir': ['نه'],
      'hayır': ['نه'],
      'cay': ['چای'],
      'çay': ['چای'],
      'kahve': ['قهوه'],
      'su': ['آب'],
      'ekmek': ['نان'],
      'sut': ['شیر'],
      'süt': ['شیر'],
      'seker': ['شکر'],
      'şeker': ['شکر'],
      'bir': ['یک'],
      'iyi': ['خوب'],
      'afedersiniz': ['ببخشید'],
    },
    'ar': {
      'أنا': ['من'],
      'انا': ['من'],
      'أنت': ['تو'],
      'انت': ['تو'],
      'هو': ['او (مذکر)'],
      'هي': ['او (مؤنث)'],
      'نحن': ['ما'],
      'و': ['و'],
      'أو': ['یا'],
      'او': ['یا'],
      'مع': ['با'],
      'بدون': ['بدون'],
      'مرحبا': ['سلام'],
      'مرحباً': ['سلام'],
      'شكرا': ['ممنون'],
      'شكراً': ['ممنون'],
      'نعم': ['بله'],
      'لا': ['نه'],
      'ماء': ['آب'],
      'شاي': ['چای'],
      'قهوة': ['قهوه'],
      'خبز': ['نان'],
      'حليب': ['شیر'],
      'سكر': ['شکر'],
      'من': ['از'],
      'فضلك': ['لطفاً'],
      'صباح': ['صبح'],
      'الخير': ['خیر / نیکی'],
    },
    'ru': {
      'я': ['من'],
      'ты': ['تو'],
      'вы': ['شما'],
      'он': ['او (مذکر)'],
      'она': ['او (مؤنث)'],
      'мы': ['ما'],
      'и': ['و'],
      'или': ['یا'],
      'с': ['با'],
      'без': ['بدون'],
      'пожалуйста': ['لطفاً', 'خواهش می‌کنم'],
      'спасибо': ['ممنون'],
      'привет': ['سلام (دوستانه)'],
      'здравствуйте': ['سلام (محترمانه)'],
      'пока': ['خداحافظ'],
      'да': ['بله'],
      'нет': ['نه'],
      'чай': ['چای'],
      'кофе': ['قهوه'],
      'вода': ['آب'],
      'воды': ['آب'],
      'хлеб': ['نان'],
      'молоко': ['شیر'],
      'молоком': ['شیر'],
      'сахар': ['شکر'],
      'инженер': ['مهندس'],
      'студент': ['دانشجو'],
      'врач': ['پزشک'],
    },
    'zh': {
      '我': ['من'],
      '你': ['تو'],
      '您': ['شما (محترمانه)'],
      '他': ['او (مرد)'],
      '她': ['او (زن)'],
      '我们': ['ما'],
      '是': ['هست / بودن'],
      '叫': ['نامیده شدن'],
      '和': ['و'],
      '还是': ['یا (در پرسش)'],
      '想': ['خواستن'],
      '喝': ['نوشیدن'],
      '吃': ['خوردن'],
      '请': ['لطفاً'],
      '谢谢': ['ممنون'],
      '你好': ['سلام'],
      '再见': ['خداحافظ'],
      '茶': ['چای'],
      '水': ['آب'],
      '咖啡': ['قهوه'],
      '牛奶': ['شیر'],
      '糖': ['شکر'],
      '面包': ['نان'],
      '米饭': ['برنج'],
      '吗': ['نشانه سؤال (آیا)'],
      '的': ['مالِ / صفت‌ساز'],
      '不': ['نه / منفی'],
    },
    'hy': {
      'ես': ['من'],
      'դու': ['تو'],
      'դուք': ['شما'],
      'նա': ['او'],
      'մենք': ['ما'],
      'եմ': ['هستم'],
      'ես_վերբ': ['هستی'],
      'է': ['است'],
      'և': ['و'],
      'ու': ['و'],
      'կամ': ['یا'],
      'հետ': ['با'],
      'առանց': ['بدون'],
      'բարև': ['سلام'],
      'շնորհակալություն': ['ممنون'],
      'խնդրում': ['خواهش می‌کنم / لطفاً'],
      'այո': ['بله'],
      'ոչ': ['نه'],
      'թեյ': ['چای'],
      'սուրճ': ['قهوه'],
      'ջուր': ['آب'],
      'հաց': ['نان'],
      'կաթ': ['شیر'],
      'շաքար': ['شکر'],
    },
  };

  /// Returns `1–3` concise Persian meanings for a single clicked target-language token,
  /// or an empty list when no hint applies (e.g., punctuation or unknown proper nouns).
  static List<String> hintsForToken(
    String rawToken, {
    required String courseId,
    Map<String, List<String>>? localOverrides,
  }) {
    final cleaned = _cleanToken(rawToken);
    if (cleaned.isEmpty) return const [];

    if (localOverrides != null) {
      final local = localOverrides[cleaned] ?? localOverrides[rawToken.trim().toLowerCase()];
      if (local != null && local.isNotEmpty) return local.take(3).toList(growable: false);
    }

    final index = _indexForCourse(courseId);
    final hit = index[cleaned];
    if (hit != null && hit.isNotEmpty) {
      return hit.take(3).toList(growable: false);
    }

    // Try simple plural/inflection fallback for Latin/Cyrillic (e.g. cookies -> cookie)
    if (cleaned.length >= 4) {
      if (cleaned.endsWith('s') && index.containsKey(cleaned.substring(0, cleaned.length - 1))) {
        return index[cleaned.substring(0, cleaned.length - 1)]!.take(3).toList(growable: false);
      }
      if (cleaned.endsWith('es') && index.containsKey(cleaned.substring(0, cleaned.length - 2))) {
        return index[cleaned.substring(0, cleaned.length - 2)]!.take(3).toList(growable: false);
      }
    }

    return const [];
  }

  /// Splits [sentence] into display tokens preserving spacing and punctuation so each
  /// tappable word keeps its exact punctuation rendered smoothly.
  static List<WordTokenPiece> tokenize(
    String sentence, {
    required String courseId,
    Map<String, List<String>>? localOverrides,
  }) {
    if (sentence.isEmpty) return const [];

    if (courseId.trim().toLowerCase() == 'zh') {
      return _tokenizeChinese(sentence, courseId: courseId, localOverrides: localOverrides);
    }

    final matches = RegExp(r'\S+|\s+').allMatches(sentence);
    final out = <WordTokenPiece>[];
    for (final m in matches) {
      final chunk = m.group(0)!;
      if (chunk.trim().isEmpty) {
        out.add(WordTokenPiece(display: chunk, hints: const []));
        continue;
      }
      final hints = hintsForToken(
        chunk,
        courseId: courseId,
        localOverrides: localOverrides,
      );
      out.add(WordTokenPiece(display: chunk, hints: hints));
    }
    return out;
  }

  static List<WordTokenPiece> _tokenizeChinese(
    String sentence, {
    required String courseId,
    Map<String, List<String>>? localOverrides,
  }) {
    final index = _indexForCourse(courseId);
    final out = <WordTokenPiece>[];
    var i = 0;
    while (i < sentence.length) {
      final code = sentence.codeUnitAt(i);
      final isPair = code >= 0xd800 && code <= 0xdbff && i + 1 < sentence.length &&
          sentence.codeUnitAt(i + 1) >= 0xdc00 && sentence.codeUnitAt(i + 1) <= 0xdfff;
      final ch = isPair ? sentence.substring(i, i + 2) : sentence[i];
      if (!_hanWord.hasMatch(ch)) {
        out.add(WordTokenPiece(display: ch, hints: const []));
        i += ch.length;
        continue;
      }
      // Greedy 2-char / 3-char Hanzi word match first so compounds stay united
      String? matchedWord;
      for (var len = 3; len >= 1; len--) {
        if (i + len > sentence.length) continue;
        final slice = sentence.substring(i, i + len);
        // Normalization strips punctuation. Check the original slice first so
        // a question mark or space never becomes part of a clickable word.
        if (!_hanWord.hasMatch(slice)) continue;
        final local = localOverrides?[slice];
        if ((local != null && local.isNotEmpty) || index.containsKey(slice)) {
          matchedWord = slice;
          break;
        }
      }
      final tok = matchedWord ?? ch;
      final hints = hintsForToken(tok, courseId: courseId, localOverrides: localOverrides);
      out.add(WordTokenPiece(display: tok, hints: hints));
      i += tok.length;
    }
    return out;
  }

  /// Clears memoized course index (helpful after loading additional CEFR shards or in tests).
  static void invalidateCourseCache([String? courseId]) {
    if (courseId == null) {
      _courseTokenCache.clear();
    } else {
      _courseTokenCache.remove(courseId.trim().toLowerCase());
    }
  }

  static Map<String, List<String>> _indexForCourse(String courseId) {
    final cid = courseId.trim().toLowerCase();
    final cached = _courseTokenCache[cid];
    // Refresh dynamically if CEFR cache grew after initial build
    final entries = CefrVocabBankRepository.cachedEntriesForCourse(cid);
    final course = CurriculumRepository.getCourseIfLoaded(cid);
    if (cached != null && identical(cached.$1, entries) && identical(cached.$2, course)) {
      return cached.$3;
    }

    final map = <String, List<String>>{};
    void addGloss(String rawTarget, String rawFa) {
      final normTarget = _cleanToken(rawTarget);
      if (normTarget.isEmpty) return;
      final cleanFa = DistractorQualityFilter.stripParentheticals(rawFa).trim();
      if (cleanFa.isEmpty) return;

      final parts = cleanFa
          .split(RegExp(r'\s*[/؛،,]\s*'))
          .map((s) => s.trim())
          .where((s) => s.isNotEmpty)
          .toList();
      final bucket = map.putIfAbsent(normTarget, () => <String>[]);
      for (final p in parts) {
        if (!bucket.contains(p) && bucket.length < 3) {
          bucket.add(p);
        }
      }
    }

    // 1. Curated core function & starter vocabulary
    final core = _coreGlossaryByCourse[cid] ?? const <String, List<String>>{};
    core.forEach((k, glosses) {
      final norm = _cleanToken(k);
      if (norm.isEmpty) return;
      final bucket = map.putIfAbsent(norm, () => <String>[]);
      for (final g in glosses) {
        if (!bucket.contains(g) && bucket.length < 3) bucket.add(g);
      }
    });

    // 2. Loaded CEFR vocab shards
    for (final e in entries) {
      // Whole entry if single-word or 2-word phrase (for 2-char Chinese etc.)
      addGloss(e.word, e.meaningFa);
      final singleWord = _stripLeadingArticle(e.word);
      if (singleWord.isNotEmpty && !singleWord.contains(' ')) {
        addGloss(singleWord, e.meaningFa);
      }
    }

    // 3. Loaded curated course exercises
    if (course != null) {
      for (final sec in course.sections) {
        for (final unit in sec.units) {
          for (final lesson in unit.lessons) {
            for (final ex in lesson.exercises) {
              switch (ex) {
                case VocabIntroExercise():
                  addGloss(ex.targetText, ex.meaningFa);
                  final stripped = _stripLeadingArticle(ex.targetText);
                  if (!stripped.contains(' ')) addGloss(stripped, ex.meaningFa);
                case MatchingPairsExercise():
                  for (final p in ex.pairs) {
                    addGloss(p.$1, p.$2);
                    final s = _stripLeadingArticle(p.$1);
                    if (!s.contains(' ')) addGloss(s, p.$2);
                  }
                case MultipleChoiceExercise():
                  final tgt = ex.isReverseFaToEn ? ex.correctAnswer : ex.targetText;
                  final fa = ex.isReverseFaToEn ? ex.targetText : ex.correctAnswer;
                  if (!tgt.contains(' ')) addGloss(tgt, fa);
                case ListeningExercise():
                  if (!ex.targetText.contains(' ')) addGloss(ex.targetText, ex.correctAnswer);
                case SpeakingExercise():
                  if (!ex.targetText.contains(' ')) addGloss(ex.targetText, ex.meaningFa);
                case WordBankExercise():
                case FillBlankExercise():
                case TypeTranslationExercise():
                case ImageSelectExercise():
                case ChatCompleteExercise():
                  break;
              }
            }
          }
        }
      }
    }

    _courseTokenCache[cid] = (entries, course, map);
    return map;
  }

  static String _cleanToken(String raw) {
    final trimmed = raw.trim().replaceAll(
      RegExp(r"""^[.,!?;:'"’¿¡،؟。！？、։՜՞՝֊\-\(\)«»\[\]]+|[.,!?;:'"’¿¡،؟。！？、։՜՞՝֊\-\(\)«»\[\]]+$"""),
      '',
    );
    return normalizeAnswer(trimmed);
  }

  static String _stripLeadingArticle(String raw) {
    return raw
        .trim()
        .replaceFirst(
          RegExp(r'^(?:a|an|the|der|die|das|ein|eine|el|la|los|las|un|una|le|les)\s+', caseSensitive: false),
          '',
        )
        .trim();
  }
}

class WordTokenPiece {
  final String display;
  final List<String> hints;

  const WordTokenPiece({required this.display, required this.hints});

  bool get hasHint => hints.isNotEmpty;
}
