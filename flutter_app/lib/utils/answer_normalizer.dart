/// Exact multi-script answer normalization matching Poland's 9 supported languages:
/// English, Spanish, German, Mandarin Chinese, Arabic, Russian, French, Turkish, Armenian.
String normalizeAnswer(String input) {
  // Handle Turkish dotted capital İ before toLowerCase() to avoid stray combining dots
  final pre = input.trim().replaceAll('İ', 'i').replaceAll('I', 'i');
  final lower = pre
      .toLowerCase()
      .replaceAll('ß', 'ss')
      .replaceAll('ё', 'е')
      .replaceAll('և', 'եւ');

  // Strip Arabic harakat, tatweel & Persian ZWNJ + unify Alef/Yeh/Kaf/Waw/Teh Marbuta variants
  var s = lower
      .replaceAll(RegExp(r'[\u064B-\u065F\u0670\u0640\u200C]'), '')
      .replaceAll('أ', 'ا')
      .replaceAll('إ', 'ا')
      .replaceAll('آ', 'ا')
      .replaceAll('ى', 'ي')
      .replaceAll('ی', 'ي')
      .replaceAll('ئ', 'ي')
      .replaceAll('ؤ', 'و')
      .replaceAll('ک', 'ك')
      .replaceAll('ة', 'ه')
      .replaceAll('مي ', 'مي');

  // Strip Latin & Turkish diacritics (equivalent to NFD + remove combining marks \u0300-\u036F)
  s = _stripLatinDiacritics(s);

  // Remove punctuation across Latin, Arabic, Persian, Armenian (։՜՞՝֊), and CJK scripts
  s = s.replaceAll(RegExp(r"""[.,!?;:'"’¿¡،؟。！？、։՜՞՝֊\-\(\)«»]"""), '');

  // Collapse whitespace
  s = s.replaceAll(RegExp(r'\s+'), ' ').trim();

  // Strip spaces for CJK (Chinese)
  if (RegExp(r'[\u4E00-\u9FFF]').hasMatch(s)) {
    s = s.replaceAll(' ', '');
  }
  return s;
}

String _stripLatinDiacritics(String input) {
  const map = {
    'á': 'a', 'à': 'a', 'â': 'a', 'ä': 'a', 'ã': 'a', 'å': 'a',
    'é': 'e', 'è': 'e', 'ê': 'e', 'ë': 'e',
    'í': 'i', 'ì': 'i', 'î': 'i', 'ï': 'i', 'ı': 'i',
    'ó': 'o', 'ò': 'o', 'ô': 'o', 'ö': 'o', 'õ': 'o',
    'ú': 'u', 'ù': 'u', 'û': 'u', 'ü': 'u',
    'ñ': 'n', 'ç': 'c', 'ý': 'y', 'ÿ': 'y',
    'ğ': 'g', 'ş': 's',
    'œ': 'oe', 'æ': 'ae',
  };
  final sb = StringBuffer();
  for (final rune in input.runes) {
    final ch = String.fromCharCode(rune);
    // Skip Unicode combining diacritical marks
    if (rune >= 0x0300 && rune <= 0x036F) continue;
    sb.write(map[ch] ?? ch);
  }
  return sb.toString();
}
