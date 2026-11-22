import 'dart:convert';
import 'package:flutter/services.dart' show rootBundle;

/// Vocalized Persian (با اِعراب کامل َ ِ ُ ّ) Pronunciation Engine for all 9 Poland languages.
/// Exact Dart port of PersianPronunciationEngine + EnglishPronunciation +
/// EuropeanPronunciation + ArabicChinesePronunciation + Turkish & Eastern Armenian.
class PersianPronunciationEngine {
  PersianPronunciationEngine._();

  static Map<String, String> _enLexicon = const {};
  static Map<String, String> _esLexicon = const {};
  static Map<String, String> _deLexicon = const {};
  static Map<String, String> _frLexicon = const {};
  static Map<String, String> _ruLexicon = const {};
  static Map<String, String> _arLexicon = const {};
  static Map<String, String> _trLexicon = const {};
  static Map<String, String> _hyLexicon = const {};
  static Map<String, String> _zhWords = const {};
  static Map<String, String> _zhChars = const {};
  static bool _loaded = false;

  static final Map<String, String> _cache = {};

  static bool get isLoaded => _loaded;

  static Future<void> ensureLoaded() async {
    if (_loaded) return;
    final raw = await rootBundle.loadString('assets/pronunciation/lexicons.json');
    loadFromJsonString(raw);
  }

  static void loadFromJsonString(String rawJson) {
    final map = jsonDecode(rawJson) as Map<String, dynamic>;
    Map<String, String> castMap(String key) {
      final raw = map[key] as Map<String, dynamic>? ?? const {};
      return raw.map((k, v) => MapEntry(k, v.toString()));
    }

    _enLexicon = castMap('en');
    _esLexicon = castMap('es');
    _deLexicon = castMap('de');
    _frLexicon = castMap('fr');
    _ruLexicon = castMap('ru');
    _arLexicon = castMap('ar');
    _trLexicon = castMap('tr');
    _hyLexicon = castMap('hy');
    _zhWords = castMap('zhWords');
    _zhChars = castMap('zhChars');
    _cache.clear();
    _loaded = true;
  }

  static String transcribe(String text, String courseId) {
    final cleaned = text.trim();
    if (cleaned.isEmpty) return '';
    final key = '${courseId.toLowerCase()}|$cleaned';
    final cached = _cache[key];
    if (cached != null) return cached;

    String result;
    switch (courseId.toLowerCase()) {
      case 'en':
        result = _transcribeEnglish(cleaned);
      case 'es':
        result = _transcribeSpanish(cleaned);
      case 'de':
        result = _transcribeGerman(cleaned);
      case 'fr':
        result = _transcribeFrench(cleaned);
      case 'ru':
        result = _transcribeRussian(cleaned);
      case 'ar':
        result = _transcribeArabic(cleaned);
      case 'zh':
        result = _transcribeChinese(cleaned);
      case 'tr':
        result = _transcribeTurkish(cleaned);
      case 'hy':
        result = _transcribeArmenian(cleaned);
      default:
        result = _transcribeEnglish(cleaned);
    }
    _cache[key] = result;
    return result;
  }

  static bool looksLikeForeignText(String text, String courseId) {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return false;
    switch (courseId.toLowerCase()) {
      case 'en':
      case 'es':
      case 'de':
      case 'fr':
      case 'tr':
        return RegExp(r'[A-Za-zÀ-ÿÇçĞğİıÖöŞşÜü]').hasMatch(trimmed);
      case 'ru':
        return RegExp(r'[\u0400-\u04FF]').hasMatch(trimmed);
      case 'hy':
        return RegExp(r'[\u0531-\u0587]').hasMatch(trimmed);
      case 'zh':
        return RegExp(r'[\u4E00-\u9FFF]').hasMatch(trimmed);
      case 'ar':
        return RegExp(r'[\u0621-\u064A]').hasMatch(trimmed) &&
            !RegExp(r'[پچژگ]').hasMatch(trimmed);
      default:
        return false;
    }
  }

  // =========================================================================
  // 1. ENGLISH
  // =========================================================================
  static String _transcribeEnglish(String text) {
    final tokens = text.split(RegExp(r'\s+')).where((t) => t.isNotEmpty);
    return tokens.map(_transcribeEnglishToken).join(' ');
  }

  static String _transcribeEnglishToken(String token) {
    if (token.contains('___')) return '...';
    final leadMatch = RegExp(r'^[^A-Za-zÀ-ÿ0-9]+').firstMatch(token);
    final lead = leadMatch?.group(0) ?? '';
    final trailMatch = RegExp(r'[^A-Za-zÀ-ÿ0-9]+$').firstMatch(token);
    final trail = trailMatch?.group(0) ?? '';
    if (lead.length + trail.length >= token.length) return _mapPunct(token);
    final core = token.substring(lead.length, token.length - trail.length);
    if (core.isEmpty) return _mapPunct(token);
    if (RegExp(r'^\d+$').hasMatch(core)) {
      return _mapPunct(lead) + core + _mapPunct(trail);
    }

    final lowerCore = core.toLowerCase().replaceAll('’', "'");
    final exactWhole = _enLexicon[lowerCore];
    final mapped = exactWhole ??
        (core.contains('-')
            ? core.split('-').where((s) => s.isNotEmpty).map(_transcribeEnglishWord).join(' ')
            : _transcribeEnglishWord(core));
    return _mapPunct(lead) + mapped + _mapPunct(trail);
  }

  static String _transcribeEnglishWord(String raw) {
    final w = raw.toLowerCase().replaceAll('’', "'");
    final exact = _enLexicon[w];
    if (exact != null) return exact;

    if (w.endsWith("'s") && w.length > 2) {
      final base = w.substring(0, w.length - 2);
      final basePron = _transcribeEnglishWord(base);
      final isSibilant = base.endsWith('s') ||
          base.endsWith('x') ||
          base.endsWith('z') ||
          base.endsWith('ch') ||
          base.endsWith('sh');
      return basePron + (isSibilant ? 'یز' : 'ز');
    }
    if (w.endsWith('ies') && w.length > 4) {
      final hit = _enLexicon['${w.substring(0, w.length - 3)}y'];
      if (hit != null) return '${hit}ز';
    }
    if (w.endsWith('es') && w.length > 3) {
      final hit = _enLexicon[w.substring(0, w.length - 2)];
      if (hit != null) return '${hit}یز';
    }
    if (w.endsWith('s') && !w.endsWith('ss') && w.length > 2) {
      final hit = _enLexicon[w.substring(0, w.length - 1)];
      if (hit != null) {
        final last = w[w.length - 2];
        return hit + ('ptkf'.contains(last) ? 'س' : 'ز');
      }
    }
    if (w.endsWith('ing') && w.length > 5) {
      final stem = w.substring(0, w.length - 3);
      if (_enLexicon.containsKey(stem)) return '${_enLexicon[stem]!}ینگ';
      if (_enLexicon.containsKey('${stem}e')) return '${_enLexicon['${stem}e']!}ینگ';
      if (stem.length > 2 && stem[stem.length - 1] == stem[stem.length - 2]) {
        final dbl = _enLexicon[stem.substring(0, stem.length - 1)];
        if (dbl != null) return '${dbl}ینگ';
      }
    }
    if (w.endsWith('ed') && w.length > 4) {
      final stem = w.substring(0, w.length - 2);
      final hit = _enLexicon[stem];
      if (hit != null) {
        final last = stem[stem.length - 1];
        if (last == 't' || last == 'd') return '${hit}ِد';
        if ('pkfsx'.contains(last)) return '${hit}ت';
        return '${hit}د';
      }
      final hitE = _enLexicon['${stem}e'];
      if (hitE != null) {
        final prev = stem[stem.length - 1];
        if (prev == 't' || prev == 'd') return '${hitE}ِد';
        if ('pkfsxc'.contains(prev)) return '${hitE}ت';
        return '${hitE}د';
      }
    }
    if (w.endsWith('ly') && w.length > 4) {
      final hit = _enLexicon[w.substring(0, w.length - 2)];
      if (hit != null) return '${hit}لی';
    }
    if (w.endsWith('er') && w.length > 4) {
      final h2 = _enLexicon[w.substring(0, w.length - 2)];
      if (h2 != null) return '${h2}ِر';
      final h1 = _enLexicon[w.substring(0, w.length - 1)];
      if (h1 != null) return '${h1}ر';
    }
    if (w.endsWith('est') && w.length > 5) {
      final hit = _enLexicon[w.substring(0, w.length - 3)];
      if (hit != null) return '${hit}ِست';
    }

    return _englishG2pFallback(w);
  }

  static String _englishG2pFallback(String word) {
    final clean = word.replaceAll(RegExp(r'[^a-z]'), '');
    if (clean.isEmpty) return '';
    final sb = StringBuffer();
    var i = 0;
    final n = clean.length;

    final silentFinalE = n >= 4 &&
        clean.endsWith('e') &&
        !clean.endsWith('ee') &&
        !clean.endsWith('le') &&
        !clean.endsWith('he') &&
        !'aeiouy'.contains(clean[n - 2]);
    final limit = silentFinalE ? n - 1 : n;

    if (clean.startsWith('kn')) {
      sb.write('ن');
      i = 2;
    } else if (clean.startsWith('wr')) {
      sb.write('ر');
      i = 2;
    } else if (clean.startsWith('ps')) {
      sb.write('س');
      i = 2;
    } else if (n >= 2 && clean[0] == 's' && 'ptckmlnw'.contains(clean[1])) {
      sb.write('اِس');
      i = 1;
    }

    while (i < limit) {
      final rem = clean.substring(i, limit);
      final isStart = sb.isEmpty;

      if (rem == 'tion' || rem == 'sion') {
        sb.write(rem.startsWith('s') && i > 0 && 'aeiou'.contains(clean[i - 1]) ? 'ژِن' : 'شِن');
        i += 4;
      } else if (rem == 'tions' || rem == 'sions') {
        sb.write(rem.startsWith('s') && i > 0 && 'aeiou'.contains(clean[i - 1]) ? 'ژِنز' : 'شِنز');
        i += 5;
      } else if (rem.startsWith('tious') || rem.startsWith('cious')) {
        sb.write('شِس');
        i += 5;
      } else if (rem.startsWith('ough')) {
        sb.write('آو');
        i += 4;
      } else if (rem.startsWith('igh')) {
        sb.write('آی');
        i += 3;
      } else if (rem.startsWith('tch')) {
        sb.write('چ');
        i += 3;
      } else if (rem.startsWith('dge')) {
        sb.write('ج');
        i += 3;
      } else if (const {'ble', 'ple', 'tle', 'dle', 'kle', 'gle'}.contains(rem)) {
        final c = switch (rem[0]) {
          'b' => 'ب',
          'p' => 'پ',
          't' => 'ت',
          'd' => 'د',
          'k' => 'ک',
          _ => 'گ',
        };
        sb.write('$cِل');
        i += 3;
      } else if (rem == 'ment') {
        sb.write('مِنت');
        i += 4;
      } else if (rem == 'ness') {
        sb.write('نِس');
        i += 4;
      } else if (rem == 'less') {
        sb.write('لِس');
        i += 4;
      } else if (rem == 'ful') {
        sb.write('فول');
        i += 3;
      } else if (rem == 'ous') {
        sb.write('ِس');
        i += 3;
      } else if (rem == 'ing') {
        sb.write('ینگ');
        i += 3;
      } else if (rem == 'ize' || rem == 'ise') {
        sb.write('ایز');
        i += 3;
      } else if (rem == 'ive') {
        sb.write('یو');
        i += 3;
      } else if (rem == 'ity') {
        sb.write('یتی');
        i += 3;
      } else if (rem == 'ary' || rem == 'ory') {
        sb.write('ِری');
        i += 3;
      } else if (rem.startsWith('sch')) {
        sb.write('سک');
        i += 3;
      } else if (rem.startsWith('ch')) {
        sb.write('چ');
        i += 2;
      } else if (rem.startsWith('sh')) {
        sb.write('ش');
        i += 2;
      } else if (rem.startsWith('th')) {
        sb.write('ث');
        i += 2;
      } else if (rem.startsWith('ph')) {
        sb.write('ف');
        i += 2;
      } else if (rem.startsWith('wh')) {
        sb.write('و');
        i += 2;
      } else if (rem.startsWith('ck')) {
        sb.write('ک');
        i += 2;
      } else if (rem.startsWith('ng')) {
        sb.write('نگ');
        i += 2;
      } else if (rem.startsWith('qu')) {
        sb.write('کو');
        i += 2;
      } else if (rem.startsWith('gh')) {
        if (isStart) sb.write('گ');
        i += 2;
      } else if (rem.startsWith('ee') || rem.startsWith('ea')) {
        sb.write(isStart ? 'ای' : 'ی');
        i += 2;
      } else if (rem.startsWith('oo')) {
        sb.write(isStart ? 'او' : 'و');
        i += 2;
      } else if (rem.startsWith('oa')) {
        sb.write(isStart ? 'اُو' : 'ُو');
        i += 2;
      } else if (rem.startsWith('ou') || rem.startsWith('ow')) {
        sb.write(isStart ? 'آو' : 'او');
        i += 2;
      } else if (rem.startsWith('ai') || rem.startsWith('ay') || rem.startsWith('ey')) {
        sb.write(isStart ? 'اِی' : 'ِی');
        i += 2;
      } else if (rem.startsWith('oi') || rem.startsWith('oy')) {
        sb.write(isStart ? 'اُی' : 'ُی');
        i += 2;
      } else if (rem.startsWith('au') || rem.startsWith('aw')) {
        sb.write(isStart ? 'آ' : 'ا');
        i += 2;
      } else if (rem.startsWith('ew') || rem.startsWith('ue') || rem.startsWith('ui')) {
        sb.write(isStart ? 'یو' : 'و');
        i += 2;
      } else if (rem.startsWith('ie')) {
        sb.write(isStart ? 'ای' : 'ی');
        i += 2;
      } else if (rem.startsWith('er') || rem.startsWith('ir') || rem.startsWith('ur')) {
        sb.write(isStart ? 'اِر' : 'ِر');
        i += 2;
      } else if (rem.startsWith('ar')) {
        sb.write(isStart ? 'آر' : 'ار');
        i += 2;
      } else if (rem.startsWith('or')) {
        sb.write(isStart ? 'اُر' : 'ُر');
        i += 2;
      } else if (rem.length >= 2 && rem[0] == rem[1] && !'aeiou'.contains(rem[0])) {
        sb.write(_enConsonant(rem[0], rem.length > 2 ? rem[2] : null));
        i += 2;
      } else {
        final ch = rem[0];
        final next = rem.length > 1 ? rem[1] : null;
        switch (ch) {
          case 'a':
            final longA = silentFinalE && i == limit - 2;
            sb.write(longA ? (isStart ? 'اِی' : 'ِی') : (isStart ? 'اَ' : 'َ'));
          case 'e':
            sb.write(isStart ? 'اِ' : 'ِ');
          case 'i':
            final longI = silentFinalE && i == limit - 2;
            sb.write(longI ? (isStart ? 'آی' : 'ای') : (isStart ? 'ای' : 'ی'));
          case 'o':
            final longO = silentFinalE && i == limit - 2;
            sb.write(longO ? (isStart ? 'اُ' : 'ُو') : (isStart ? 'اُ' : 'ُ'));
          case 'u':
            final longU = silentFinalE && i == limit - 2;
            sb.write(longU ? (isStart ? 'یو' : 'و') : (isStart ? 'آ' : 'ا'));
          case 'y':
            sb.write('ی');
          default:
            sb.write(_enConsonant(ch, next));
        }
        i += 1;
      }
    }
    return _finishPersianEndVowel(sb.toString());
  }

  static String _enConsonant(String ch, String? next) {
    switch (ch) {
      case 'b': return 'ب';
      case 'c': return (next != null && 'eiy'.contains(next)) ? 'س' : 'ک';
      case 'd': return 'د';
      case 'f': return 'ف';
      case 'g': return (next != null && 'eiy'.contains(next)) ? 'ج' : 'گ';
      case 'h': return 'ه';
      case 'j': return 'ج';
      case 'k': return 'ک';
      case 'l': return 'ل';
      case 'm': return 'م';
      case 'n': return 'ن';
      case 'p': return 'پ';
      case 'q': return 'ک';
      case 'r': return 'ر';
      case 's': return 'س';
      case 't': return 'ت';
      case 'v': return 'و';
      case 'w': return 'و';
      case 'x': return 'کس';
      case 'z': return 'ز';
      default: return '';
    }
  }

  // =========================================================================
  // 2. SPANISH
  // =========================================================================
  static String _transcribeSpanish(String text) =>
      _transcribeWordList(text, (w) => _esLexicon[w] ?? _transcribeSpanishWord(w), exactLexicon: _esLexicon);

  static String _transcribeSpanishWord(String w) {
    final sb = StringBuffer();
    var i = 0;
    final n = w.length;
    while (i < n) {
      final rem = w.substring(i);
      final isStart = sb.isEmpty;
      if (rem.startsWith('ch')) { sb.write('چ'); i += 2; }
      else if (rem.startsWith('ll')) { sb.write('ی'); i += 2; }
      else if (rem.startsWith('rr')) { sb.write('رّ'); i += 2; }
      else if (rem.startsWith('qu')) { sb.write('ک'); i += 2; }
      else if (rem.startsWith('gü')) { sb.write('گو'); i += 2; }
      else if (rem.startsWith('gue') || rem.startsWith('gué')) { sb.write('گِ'); i += 3; }
      else if (rem.startsWith('gui') || rem.startsWith('guí')) { sb.write('گی'); i += 3; }
      else if (rem.startsWith('ñ')) { sb.write('نی'); i += 1; }
      else {
        final ch = w[i];
        final next = (i + 1 < n) ? w[i + 1] : null;
        switch (ch) {
          case 'h': break;
          case 'a': case 'á': sb.write(isStart ? 'آ' : 'ا');
          case 'e': case 'é': sb.write(isStart ? 'اِ' : 'ِ');
          case 'i': case 'í': sb.write(isStart ? 'ای' : 'ی');
          case 'o': case 'ó': sb.write(isStart ? 'اُ' : 'ُ');
          case 'u': case 'ú': case 'ü': sb.write(isStart ? 'او' : 'و');
          case 'y': sb.write(n == 1 ? 'ای' : 'ی');
          case 'b': sb.write('ب');
          case 'v': sb.write('و');
          case 'c': sb.write((next != null && 'eéií'.contains(next)) ? 'س' : 'ک');
          case 'd': sb.write('د');
          case 'f': sb.write('ف');
          case 'g': sb.write((next != null && 'eéií'.contains(next)) ? 'خ' : 'گ');
          case 'j': sb.write('خ');
          case 'k': sb.write('ک');
          case 'l': sb.write('ل');
          case 'm': sb.write('م');
          case 'n': sb.write('ن');
          case 'p': sb.write('پ');
          case 'r': sb.write('ر');
          case 's': sb.write('س');
          case 't': sb.write('ت');
          case 'w': sb.write('و');
          case 'x': sb.write('کس');
          case 'z': sb.write('س');
        }
        i += 1;
      }
    }
    return _finishPersianEndVowel(sb.toString());
  }

  // =========================================================================
  // 3. GERMAN
  // =========================================================================
  static String _transcribeGerman(String text) =>
      _transcribeWordList(text, (w) => _deLexicon[w] ?? _transcribeGermanWord(w), exactLexicon: _deLexicon);

  static bool _isGermanStSpBoundary(String w, int i) {
    if (i == 0) return true;
    const prefixes = [
      'ver', 'be', 'ge', 'auf', 'ein', 'aus', 'an', 'ab',
      'zu', 'mit', 'vor', 'ent', 'bei', 'früh', 'haupt',
    ];
    for (final p in prefixes) {
      if (i == p.length && w.startsWith(p)) return true;
    }
    return false;
  }

  static String _transcribeGermanWord(String w) {
    final sb = StringBuffer();
    var i = 0;
    final n = w.length;
    while (i < n) {
      final rem = w.substring(i);
      final isStart = sb.isEmpty;
      final prev = i > 0 ? w[i - 1] : null;
      if (rem.startsWith('tsch')) { sb.write('چ'); i += 4; }
      else if (rem.startsWith('sch')) { sb.write('ش'); i += 3; }
      else if (rem.startsWith('chs')) { sb.write('کس'); i += 3; }
      else if (rem.startsWith('ch')) {
        final backVowel = prev != null && 'aou'.contains(prev);
        sb.write(backVowel ? 'خ' : 'ش');
        i += 2;
      } else if (_isGermanStSpBoundary(w, i) && rem.startsWith('sp')) { sb.write('شپ'); i += 2; }
      else if (_isGermanStSpBoundary(w, i) && rem.startsWith('st')) { sb.write('شت'); i += 2; }
      else if (rem == 'ig' && n >= 4) { sb.write('یش'); i += 2; }
      else if (rem.startsWith('ck')) { sb.write('ک'); i += 2; }
      else if (rem.startsWith('tz')) { sb.write('تس'); i += 2; }
      else if (rem.startsWith('pf')) { sb.write('پف'); i += 2; }
      else if (rem.startsWith('ph')) { sb.write('ف'); i += 2; }
      else if (rem.startsWith('qu')) { sb.write('کو'); i += 2; }
      else if (rem.startsWith('eu') || rem.startsWith('äu')) { sb.write(isStart ? 'اُی' : 'ُی'); i += 2; }
      else if (rem.startsWith('ei') || rem.startsWith('ai')) { sb.write(isStart ? 'آی' : 'ای'); i += 2; }
      else if (rem.startsWith('ie')) { sb.write(isStart ? 'ای' : 'ی'); i += 2; }
      else if (rem.startsWith('au')) { sb.write(isStart ? 'آو' : 'او'); i += 2; }
      else if (rem.startsWith('ee')) { sb.write(isStart ? 'اِ' : 'ِ'); i += 2; }
      else if (rem.startsWith('aa')) { sb.write(isStart ? 'آ' : 'ا'); i += 2; }
      else if (rem.startsWith('oo')) { sb.write(isStart ? 'اُ' : 'ُ'); i += 2; }
      else if (rem.startsWith('tion')) { sb.write('تسیُن'); i += 4; }
      else if (rem.length >= 2 && rem[0] == rem[1] && !'aeiouäöü'.contains(rem[0])) {
        sb.write(_deConsonant(rem[0], rem.length > 2 ? rem[2] : null, prev, doubled: true));
        i += 2;
      } else {
        final ch = w[i];
        final next = i + 1 < n ? w[i + 1] : null;
        switch (ch) {
          case 'a': sb.write(isStart ? 'آ' : 'ا');
          case 'ä': case 'e': sb.write(isStart ? 'اِ' : 'ِ');
          case 'i': sb.write(isStart ? 'ای' : 'ی');
          case 'o': case 'ö': sb.write(isStart ? 'اُ' : 'ُ');
          case 'u': case 'ü': sb.write(isStart ? 'او' : 'و');
          case 'y': sb.write(isStart ? 'ای' : 'ی');
          case 'ß': sb.write('س');
          case 'h':
            if (isStart || prev == null || !'aeiouäöü'.contains(prev)) sb.write('ه');
          default: sb.write(_deConsonant(ch, next, prev));
        }
        i += 1;
      }
    }
    return _finishPersianEndVowel(sb.toString());
  }

  static String _deConsonant(String ch, String? next, String? prev, {bool doubled = false}) {
    switch (ch) {
      case 'b': return 'ب';
      case 'c': return (next != null && 'eiäö'.contains(next)) ? 'تس' : 'ک';
      case 'd': return 'د';
      case 'f': return 'ف';
      case 'g': return 'گ';
      case 'j': return 'ی';
      case 'k': return 'ک';
      case 'l': return 'ل';
      case 'm': return 'م';
      case 'n': return 'ن';
      case 'p': return 'پ';
      case 'q': return 'ک';
      case 'r': return 'ر';
      case 's':
        if (doubled) return 'س';
        final nextVowel = next != null && 'aeiouäöü'.contains(next);
        final prevAllowsVoiced = prev == null || 'aeiouäöülnr'.contains(prev);
        return (nextVowel && prevAllowsVoiced) ? 'ز' : 'س';
      case 't': return 'ت';
      case 'v': return 'ف';
      case 'w': return 'و';
      case 'x': return 'کس';
      case 'z': return 'تس';
      default: return '';
    }
  }

  // =========================================================================
  // 4. FRENCH
  // =========================================================================
  static String _transcribeFrench(String text) => _transcribeWordList(text, (word) {
        final norm = word.replaceAll('’', "'");
        final hit = _frLexicon[norm];
        if (hit != null) return hit;

        final apo = norm.indexOf("'");
        if (apo >= 1 && apo <= 2 && apo < norm.length - 1) {
          final pfx = norm.substring(0, apo);
          final rest = norm.substring(apo + 1);
          const pfxMap = {
            'l': 'ل', 'd': 'د', 'j': 'ژ', 'm': 'م',
            't': 'ت', 's': 'س', 'n': 'ن', 'c': 'س', 'qu': 'ک',
          };
          final pfxFa = pfxMap[pfx] ?? '';
          final restFa = _frLexicon[rest] ?? _transcribeFrenchWord(rest);
          if (restFa.startsWith('آ')) return '${pfxFa}ا${restFa.substring(1)}';
          if (restFa.startsWith('اِ')) return '${pfxFa}ِ${restFa.substring(2)}';
          if (restFa.startsWith('اُ')) return '${pfxFa}ُ${restFa.substring(2)}';
          if (restFa.startsWith('ای')) return '${pfxFa}ی${restFa.substring(2)}';
          if (restFa.startsWith('او')) return '${pfxFa}و${restFa.substring(2)}';
          return '$pfxFa$restFa';
        }
        return _transcribeFrenchWord(norm);
      }, exactLexicon: _frLexicon);

  static String _transcribeFrenchWord(String raw) {
    final w = raw.replaceAll(RegExp(r'[^a-zàâäéèêëîïôöùûüÿçœæ]'), '');
    if (w.isEmpty) return '';
    final sb = StringBuffer();
    int endLimit = w.length;
    if (w.length >= 3 && w.endsWith('es') && !w.endsWith('les') && !w.endsWith('des')) {
      endLimit = w.length - 2;
    } else if (w.length >= 3 && w.endsWith('e')) {
      endLimit = w.length - 1;
    } else if (w.length >= 3 && 'stdpxz'.contains(w[w.length - 1]) && !w.endsWith('st')) {
      endLimit = w.length - 1;
    }

    var i = 0;
    while (i < endLimit) {
      final rem = w.substring(i, endLimit);
      final isStart = sb.isEmpty;
      String? nextAfter(int len) => (i + len < w.length) ? w[i + len] : null;
      bool notFollowedByVowelOrNasal(int len) {
        final na = nextAfter(len);
        return na == null || !'aeiouéènm'.contains(na);
      }

      if (rem.startsWith('eau')) { sb.write(isStart ? 'اُ' : 'ُ'); i += 3; }
      else if (rem.startsWith('tion')) { sb.write('سیُن'); i += 4; }
      else if (rem.startsWith('sion')) { sb.write('زیُن'); i += 4; }
      else if (rem.startsWith('ille')) { sb.write('ی'); i += 4; }
      else if (rem.startsWith('ill') && i > 0) { sb.write('ی'); i += 3; }
      else if (rem.startsWith('ch')) { sb.write('ش'); i += 2; }
      else if (rem.startsWith('ph')) { sb.write('ف'); i += 2; }
      else if (rem.startsWith('gn')) { sb.write('نی'); i += 2; }
      else if (rem.startsWith('qu')) { sb.write('ک'); i += 2; }
      else if (rem.startsWith('gu') && nextAfter(2) != null && 'eiéè'.contains(nextAfter(2)!)) {
        sb.write('گ'); i += 2;
      } else if (rem.startsWith('ou') || rem.startsWith('où')) { sb.write(isStart ? 'او' : 'و'); i += 2; }
      else if (rem.startsWith('oi')) { sb.write('وآ'); i += 2; }
      else if (rem.startsWith('au') || rem.startsWith('eu') || rem.startsWith('œu')) {
        sb.write(isStart ? 'اُ' : 'ُ'); i += 2;
      } else if (rem.startsWith('ai') || rem.startsWith('ei')) {
        sb.write(isStart ? 'اِ' : 'ِ'); i += 2;
      } else if (rem == 'er' && i > 0) { sb.write('ِه'); i += 2; }
      else if ((rem.startsWith('an') || rem.startsWith('am') || rem.startsWith('en') || rem.startsWith('em')) &&
          notFollowedByVowelOrNasal(2)) {
        sb.write(isStart ? 'آن' : 'ان'); i += 2;
      } else if ((rem.startsWith('on') || rem.startsWith('om')) && notFollowedByVowelOrNasal(2)) {
        sb.write(isStart ? 'اُن' : 'ُن'); i += 2;
      } else if ((rem.startsWith('in') || rem.startsWith('im') || rem.startsWith('yn') || rem.startsWith('un')) &&
          notFollowedByVowelOrNasal(2)) {
        sb.write(isStart ? 'اَن' : 'َن'); i += 2;
      } else if (rem.length >= 2 && rem[0] == rem[1] && !'aeiouéèê'.contains(rem[0])) {
        sb.write(_frConsonant(rem[0], rem.length > 2 ? rem[2] : null, i > 0 ? w[i - 1] : null));
        i += 2;
      } else {
        final ch = w[i];
        final next = i + 1 < w.length ? w[i + 1] : null;
        final prev = i > 0 ? w[i - 1] : null;
        switch (ch) {
          case 'h': break;
          case 'a': case 'à': case 'â': sb.write(isStart ? 'آ' : 'ا');
          case 'é': case 'è': case 'ê': case 'ë': sb.write(isStart ? 'اِ' : 'ِ');
          case 'e': sb.write(isStart ? 'اِ' : 'ِ');
          case 'i': case 'î': case 'ï': case 'y': sb.write(isStart ? 'ای' : 'ی');
          case 'o': case 'ô': case 'œ': sb.write(isStart ? 'اُ' : 'ُ');
          case 'u': case 'ù': case 'û': sb.write(isStart ? 'او' : 'و');
          case 'ç': sb.write('س');
          default: sb.write(_frConsonant(ch, next, prev));
        }
        i += 1;
      }
    }
    return _finishPersianEndVowel(sb.toString());
  }

  static String _frConsonant(String ch, String? next, String? prev) {
    switch (ch) {
      case 'b': return 'ب';
      case 'c': return (next != null && 'eiyéèê'.contains(next)) ? 'س' : 'ک';
      case 'd': return 'د';
      case 'f': return 'ف';
      case 'g': return (next != null && 'eiyéèê'.contains(next)) ? 'ژ' : 'گ';
      case 'j': return 'ژ';
      case 'k': return 'ک';
      case 'l': return 'ل';
      case 'm': return 'م';
      case 'n': return 'ن';
      case 'p': return 'پ';
      case 'q': return 'ک';
      case 'r': return 'ر';
      case 's':
        const vowels = 'aeiouyéèêàôù';
        return (prev != null && next != null && vowels.contains(prev) && vowels.contains(next))
            ? 'ز'
            : 'س';
      case 't': return 'ت';
      case 'v': case 'w': return 'و';
      case 'x': return 'کس';
      case 'z': return 'ز';
      default: return '';
    }
  }

  // =========================================================================
  // 5. RUSSIAN
  // =========================================================================
  static String _transcribeRussian(String text) =>
      _transcribeWordList(text, (w) => _ruLexicon[w] ?? _transcribeRussianWord(w), exactLexicon: _ruLexicon);

  static String _transcribeRussianWord(String w) {
    final sb = StringBuffer();
    final n = w.length;
    const voiceless = 'пфктшсхцчщ';
    for (var i = 0; i < n; i++) {
      final ch = w[i];
      final isStart = sb.isEmpty;
      final prev = i > 0 ? w[i - 1] : null;
      final next = i + 1 < n ? w[i + 1] : null;
      final afterVowelOrSign = prev == null || 'аеёиоуыэюяьъ'.contains(prev);

      if (i == n - 3 && (w.endsWith('ого') || w.endsWith('его'))) {
        sb.write(ch == 'о' ? 'ُوو' : 'ِوو');
        break;
      }
      if (i == n - 3 && w.endsWith('тся')) {
        sb.write('تسا');
        break;
      }
      if (i == n - 4 && w.endsWith('ться')) {
        sb.write('تسا');
        break;
      }

      switch (ch) {
        case 'а': sb.write(isStart ? 'آ' : 'ا');
        case 'б': sb.write('ب');
        case 'в': sb.write((next != null && voiceless.contains(next)) ? 'ف' : 'و');
        case 'г': sb.write('گ');
        case 'д': sb.write('د');
        case 'е': sb.write(afterVowelOrSign ? 'یِ' : 'ِ');
        case 'ё': sb.write('یُ');
        case 'ж': sb.write('ژ');
        case 'з': sb.write('ز');
        case 'и': case 'ы': sb.write(isStart ? 'ای' : 'ی');
        case 'й': sb.write('ی');
        case 'к': sb.write('ک');
        case 'л': sb.write('ل');
        case 'м': sb.write('م');
        case 'н': sb.write('ن');
        case 'о': sb.write(isStart ? 'اُ' : 'ُ');
        case 'п': sb.write('پ');
        case 'р': sb.write('ر');
        case 'с': sb.write('س');
        case 'т': sb.write('ت');
        case 'у': sb.write(isStart ? 'او' : 'و');
        case 'ф': sb.write('ف');
        case 'х': sb.write('خ');
        case 'ц': sb.write('تس');
        case 'ч': sb.write('چ');
        case 'ш': sb.write('ش');
        case 'щ': sb.write('شچ');
        case 'э': sb.write(isStart ? 'اِ' : 'ِ');
        case 'ю': sb.write('یو');
        case 'я': sb.write('یا');
        case 'ь': case 'ъ': break;
      }
    }
    return _finishPersianEndVowel(sb.toString());
  }

  // =========================================================================
  // 6. ARABIC
  // =========================================================================
  static String _transcribeArabic(String text) {
    final tokens = text.split(RegExp(r'\s+')).where((t) => t.isNotEmpty);
    return tokens.map((token) {
      if (token.contains('___')) return '...';
      var start = 0;
      while (start < token.length && !_isArabicLetterOrDigit(token.codeUnitAt(start))) {
        start++;
      }
      var end = token.length;
      while (end > start && !_isArabicLetterOrDigit(token.codeUnitAt(end - 1))) {
        end--;
      }
      if (start >= end) {
        return token.replaceAll('?', '؟').replaceAll(',', '،');
      }
      final lead = token.substring(0, start);
      final core = token.substring(start, end);
      final trail = token.substring(end);
      return lead.replaceAll(',', '،') +
          _vocalizeArabicWord(core) +
          trail.replaceAll('?', '؟').replaceAll(',', '،');
    }).join(' ');
  }

  static String _vocalizeArabicWord(String raw) {
    final key = _stripArabicKey(raw);
    final exact = _arLexicon[key];
    if (exact != null) return exact;

    if (key.length >= 4 && const {'و', 'ب', 'ل', 'ف'}.contains(key[0])) {
      final pfx = switch (key[0]) {
        'و' => 'وَ',
        'ب' => 'بِ',
        'ل' => 'لِ',
        _ => 'فَ',
      };
      final base = _arLexicon[key.substring(1)];
      if (base != null) {
        final cleanBase = base.startsWith('اَ') ? base.substring(2) : base;
        return pfx + cleanBase;
      }
    }
    if (key.startsWith('ال') && key.length >= 4) {
      final base = _arLexicon[key.substring(2)];
      if (base != null) return 'اَل$base';
    }

    final cleaned = raw.replaceAll('ك', 'ک').replaceAll('ي', 'ی');
    if (RegExp(r'[\u064B-\u0652]').hasMatch(cleaned)) return cleaned;

    final sb = StringBuffer();
    for (var i = 0; i < cleaned.length; i++) {
      final ch = cleaned[i];
      final next = i + 1 < cleaned.length ? cleaned[i + 1] : null;
      sb.write(ch);
      if (i == 0 && 'أإآا'.contains(ch) && next == 'ل') {
        sb.write('َ');
      } else if (i < cleaned.length - 1 &&
          !'اویىءةآأإ'.contains(ch) &&
          next != null &&
          !'اویىءةآ'.contains(next)) {
        if (i == 0 || i == cleaned.length - 3) {
          sb.write('َ');
        }
      }
    }
    return sb.toString();
  }

  static String _stripArabicKey(String s) => s
      .replaceAll(RegExp(r'[\u064B-\u065F\u0670\u0640]'), '')
      .replaceAll('أ', 'ا')
      .replaceAll('إ', 'ا')
      .replaceAll('آ', 'ا')
      .replaceAll('ؤ', 'و')
      .replaceAll('ئ', 'ي')
      .replaceAll('ک', 'ك')
      .replaceAll('ی', 'ي');

  static bool _isArabicLetterOrDigit(int code) =>
      (code >= 0x0621 && code <= 0x065F) ||
      (code >= 0x0670 && code <= 0x06D3) ||
      (code >= 0x30 && code <= 0x39);

  // =========================================================================
  // 7. MANDARIN CHINESE
  // =========================================================================
  static String _transcribeChinese(String text) {
    final sb = StringBuffer();
    var i = 0;
    final n = text.length;
    bool needsSpace() {
      if (sb.isEmpty) return false;
      final str = sb.toString();
      final last = str[str.length - 1];
      return !' ،؟!.'.contains(last);
    }

    while (i < n) {
      if (text.startsWith('___', i)) {
        if (needsSpace()) sb.write(' ');
        sb.write('...');
        while (i < n && text[i] == '_') {
          i++;
        }
        continue;
      }
      var matched = false;
      for (var len = 4; len >= 2; len--) {
        if (i + len <= n) {
          final sub = text.substring(i, i + len);
          final mapped = _zhWords[sub];
          if (mapped != null) {
            if (needsSpace()) sb.write(' ');
            sb.write(mapped);
            i += len;
            matched = true;
            break;
          }
        }
      }
      if (matched) continue;

      final ch = text[i];
      final single = _zhChars[ch];
      if (single != null) {
        if (needsSpace()) sb.write(' ');
        sb.write(single);
      } else if (ch == '，' || ch == ',' || ch == '、') {
        sb.write('، ');
      } else if (ch == '？' || ch == '?') {
        sb.write('؟');
      } else if (ch == '！' || ch == '!') {
        sb.write('!');
      } else if (ch == '。' || ch == '.') {
        sb.write('.');
      } else if (ch.trim().isEmpty) {
        if (needsSpace()) sb.write(' ');
      } else if (RegExp(r'[0-9]').hasMatch(ch)) {
        sb.write(ch);
      } else if (RegExp(r'[A-Za-z]').hasMatch(ch)) {
        final start = i;
        while (i < n && RegExp(r'[A-Za-z]').hasMatch(text[i])) {
          i++;
        }
        final word = text.substring(start, i);
        if (needsSpace()) sb.write(' ');
        sb.write(_transcribeSpanish(word));
        continue;
      }
      i += 1;
    }

    return sb
        .toString()
        .replaceAll(RegExp(r'\s+'), ' ')
        .replaceAll(' ،', '،')
        .replaceAll(' ؟', '؟')
        .trim();
  }

  // =========================================================================
  // 8. TURKISH (Türkçe)
  // =========================================================================
  static String _toTurkishLower(String s) {
    final sb = StringBuffer();
    for (final rune in s.runes) {
      final ch = String.fromCharCode(rune);
      if (ch == 'İ') {
        sb.write('i');
      } else if (ch == 'I') {
        sb.write('ı');
      } else if (ch == 'Ç') {
        sb.write('ç');
      } else if (ch == 'Ğ') {
        sb.write('ğ');
      } else if (ch == 'Ö') {
        sb.write('ö');
      } else if (ch == 'Ş') {
        sb.write('ş');
      } else if (ch == 'Ü') {
        sb.write('ü');
      } else {
        sb.write(ch.toLowerCase());
      }
    }
    return sb.toString();
  }

  static String _transcribeTurkish(String text) {
    final tokens = text.split(RegExp(r'\s+')).where((t) => t.isNotEmpty);
    return tokens.map((token) {
      if (token.contains('___')) return '...';
      var start = 0;
      while (start < token.length && !_isEuroCoreChar(token[start])) {
        start++;
      }
      var end = token.length;
      while (end > start && !_isEuroCoreChar(token[end - 1])) {
        end--;
      }
      if (start >= end) return _mapPunct(token);
      final lead = token.substring(0, start);
      final core = token.substring(start, end);
      final trail = token.substring(end);
      if (RegExp(r'^\d+$').hasMatch(core)) {
        return _mapPunct(lead) + core + _mapPunct(trail);
      }
      final low = _toTurkishLower(core);
      final mapped = low.contains('-')
          ? low.split('-').where((s) => s.isNotEmpty).map(_transcribeTurkishWord).join(' ')
          : _transcribeTurkishWord(low);
      return _mapPunct(lead) + mapped + _mapPunct(trail);
    }).join(' ');
  }

  static String _transcribeTurkishWord(String raw) {
    final clean = raw.replaceAll("'", '').replaceAll('’', '');
    final exact = _trLexicon[clean];
    if (exact != null) return exact;

    final sb = StringBuffer();
    for (var i = 0; i < clean.length; i++) {
      final ch = clean[i];
      final atStart = i == 0;
      final atEnd = i == clean.length - 1;
      switch (ch) {
        case 'a' || 'â':
          sb.write(atStart ? 'آ' : 'ا');
        case 'e':
          sb.write(atStart ? 'اِ' : (atEnd ? 'ِه' : 'ِ'));
        case 'ı':
          sb.write(atStart ? 'ای' : (atEnd ? 'ی' : 'ِ'));
        case 'i' || 'î':
          sb.write(atStart ? 'ای' : 'ی');
        case 'o' || 'ö':
          sb.write(atStart ? 'اُ' : (atEnd ? 'ُو' : 'ُ'));
        case 'u' || 'ü' || 'û':
          sb.write(atStart ? 'او' : 'و');
        case 'b':
          sb.write('ب');
        case 'c':
          sb.write('ج');
        case 'ç':
          sb.write('چ');
        case 'd':
          sb.write('د');
        case 'f':
          sb.write('ف');
        case 'g':
          sb.write('گ');
        case 'ğ':
          // Soft-g lengthens back vowels silently; glides gently as 'ی' after front vowels before a vowel
          final prevTr = i > 0 ? clean[i - 1] : '';
          final nextTr = i + 1 < clean.length ? clean[i + 1] : '';
          if ('eiöü'.contains(prevTr) && 'aeıioöuü'.contains(nextTr) && nextTr.isNotEmpty) {
            sb.write('ی');
          } else if (prevTr == 'o' || prevTr == 'ö') {
            sb.write('و');
          }
        case 'h':
          sb.write('ه');
        case 'j':
          sb.write('ژ');
        case 'k':
          sb.write('ک');
        case 'l':
          sb.write('ل');
        case 'm':
          sb.write('م');
        case 'n':
          sb.write('ن');
        case 'p':
          sb.write('پ');
        case 'r':
          sb.write('ر');
        case 's':
          sb.write('س');
        case 'ş':
          sb.write('ش');
        case 't':
          sb.write('ت');
        case 'v':
          sb.write('و');
        case 'y':
          sb.write('ی');
        case 'z':
          sb.write('ز');
        default:
          break;
      }
    }
    return _finishPersianEndVowel(sb.toString());
  }

  // =========================================================================
  // 9. EASTERN ARMENIAN (Հայերեն)
  // =========================================================================
  static String _transcribeArmenian(String text) {
    final tokens = text.split(RegExp(r'\s+')).where((t) => t.isNotEmpty);
    return tokens.map((token) {
      if (token.contains('___')) return '...';
      var start = 0;
      while (start < token.length && !_isEuroCoreChar(token[start])) {
        start++;
      }
      var end = token.length;
      while (end > start && !_isEuroCoreChar(token[end - 1])) {
        end--;
      }
      if (start >= end) return _mapPunct(token);
      final lead = token.substring(0, start);
      final core = token.substring(start, end);
      final trail = token.substring(end);
      if (RegExp(r'^\d+$').hasMatch(core)) {
        return _mapPunct(lead) + core + _mapPunct(trail);
      }
      final low = core.toLowerCase();
      final mapped = low.contains('-')
          ? low.split('-').where((s) => s.isNotEmpty).map(_transcribeArmenianWord).join(' ')
          : _transcribeArmenianWord(low);
      return _mapPunct(lead) + mapped + _mapPunct(trail);
    }).join(' ');
  }

  static String _transcribeArmenianWord(String raw) {
    // Strip inline Armenian punctuation (question mark ՞, exclamation ՜, stress ՛) before lookup
    final clean = raw.replaceAll(RegExp(r'[՞՜՛՝։֊]'), '');
    final exact = _hyLexicon[clean];
    if (exact != null) return exact;
    if (clean == 'ով') return 'اُو';
    if (clean == 'եմ') return 'اِم';
    if (clean == 'ենք') return 'اِنک';
    if (clean == 'եք') return 'اِک';
    if (clean == 'են') return 'اِن';

    final sb = StringBuffer();
    var i = 0;
    while (i < clean.length) {
      final atStart = i == 0;
      final atEnd = i == clean.length - 1;
      // Digraph ու -> "u" (او / و)
      if (i + 1 < clean.length && clean[i] == 'ո' && clean[i + 1] == 'ւ') {
        sb.write(atStart ? 'او' : 'و');
        i += 2;
        continue;
      }
      final ch = clean[i];
      switch (ch) {
        case 'ա':
          sb.write(atStart ? 'آ' : 'ا');
        case 'բ':
          sb.write('ب');
        case 'գ':
          sb.write('گ');
        case 'դ':
          sb.write('د');
        case 'ե':
          sb.write(atStart ? 'یِ' : (atEnd ? 'ِه' : 'ِ'));
        case 'զ':
          sb.write('ز');
        case 'է':
          sb.write(atStart ? 'اِ' : (atEnd ? 'ِه' : 'ِ'));
        case 'ը':
          sb.write(atStart ? 'اِ' : (atEnd ? 'ِه' : 'ِ'));
        case 'թ' || 'տ':
          sb.write('ت');
        case 'ժ':
          sb.write('ژ');
        case 'ի':
          sb.write(atStart ? 'ای' : 'ی');
        case 'լ':
          sb.write('ل');
        case 'խ':
          sb.write('خ');
        case 'ծ' || 'ց':
          sb.write('تس');
        case 'կ' || 'ք':
          sb.write('ک');
        case 'հ':
          sb.write('ه');
        case 'ձ':
          sb.write('دز');
        case 'ղ':
          sb.write('غ');
        case 'ճ' || 'չ':
          sb.write('چ');
        case 'մ':
          sb.write('م');
        case 'յ':
          sb.write('ی');
        case 'ն':
          sb.write('ن');
        case 'շ':
          sb.write('ش');
        case 'ո':
          sb.write(atStart ? 'وُ' : 'ُ');
        case 'պ' || 'փ':
          sb.write('پ');
        case 'ջ':
          sb.write('ج');
        case 'ռ' || 'ր':
          sb.write('ر');
        case 'ս':
          sb.write('س');
        case 'վ' || 'ւ':
          sb.write('و');
        case 'և':
          sb.write(atStart ? 'یِو' : 'ِو');
        case 'օ':
          sb.write(atStart ? 'اُ' : 'ُ');
        case 'ֆ':
          sb.write('ف');
        default:
          break;
      }
      i += 1;
    }
    return _finishPersianEndVowel(sb.toString());
  }

  // =========================================================================
  // SHARED HELPERS
  // =========================================================================
  static String _transcribeWordList(
    String text,
    String Function(String) wordMapper, {
    Map<String, String>? exactLexicon,
  }) {
    final tokens = text.split(RegExp(r'\s+')).where((t) => t.isNotEmpty);
    return tokens.map((token) {
      if (token.contains('___')) return '...';
      var start = 0;
      while (start < token.length && !_isEuroCoreChar(token[start])) {
        start++;
      }
      var end = token.length;
      while (end > start && !_isEuroCoreChar(token[end - 1])) {
        end--;
      }
      if (start >= end) return _mapPunct(token);
      final lead = token.substring(0, start);
      final core = token.substring(start, end);
      final trail = token.substring(end);
      if (RegExp(r'^\d+$').hasMatch(core)) {
        return _mapPunct(lead) + core + _mapPunct(trail);
      }

      String mappedCore;
      if (core.contains('-')) {
        final lowerCore = core.toLowerCase().replaceAll('’', "'");
        final exactHit = exactLexicon?[lowerCore];
        if (exactHit != null) {
          mappedCore = exactHit;
        } else {
          mappedCore = core
              .split('-')
              .where((s) => s.isNotEmpty)
              .map((s) => wordMapper(s.toLowerCase()))
              .join(' ');
        }
      } else {
        mappedCore = wordMapper(core.toLowerCase());
      }
      return _mapPunct(lead) + mappedCore + _mapPunct(trail);
    }).join(' ');
  }

  static bool _isEuroCoreChar(String ch) =>
      RegExp(r"[A-Za-z0-9À-ÿœŒæÆÇçĞğİıÖöŞşÜüа-яА-ЯёЁ\u0531-\u0587՞՜՛'’\-]").hasMatch(ch);

  static String _finishPersianEndVowel(String s) {
    if (s.endsWith('ِ') || s.endsWith('َ')) return '${s}ه';
    if (s.endsWith('ُ')) return '${s}و';
    return s;
  }

  static String _mapPunct(String p) => p
      .replaceAll('?', '؟')
      .replaceAll('՞', '؟')
      .replaceAll('։', '.')
      .replaceAll('՜', '!')
      .replaceAll(',', '،')
      .replaceAll('¿', '')
      .replaceAll('¡', '');
}
