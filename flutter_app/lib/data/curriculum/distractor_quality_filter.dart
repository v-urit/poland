import '../models/models.dart';

/// Universal distractor quality filter & semantic conflict guard across all 9 languages.
///
/// Prevents two classes of broken multiple-choice options:
/// 1. Leaked composite/serialized answers such as `MatchingPairsExercise.correctAnswer`
///    (`"Good morning=صبح بخیر | Good night=شب بخیر | ..."`), blanks (`"___"`), or
///    key-value summary strings.
/// 2. Ambiguous / synonymous / overlapping-meaning distractors in the same question,
///    such as showing `"ببخشید"`, `"ببخشید (جلب توجه)"`, and `"متأسفم"` together for
///    `"Sorry"` / `"Excuse me"` (or equivalent pairs in Spanish, German, French,
///    Turkish, Russian, Armenian, Chinese, and Arabic).
class DistractorQualityFilter {
  DistractorQualityFilter._();

  static final RegExp _arabicDiacritics = RegExp(r'[\u064B-\u065F\u0670\u0640]');
  static final RegExp _parenRegex = RegExp(r'\s*(?:\([^)]*\)|（[^）]*）)\s*');
  static final RegExp _extractParenRegex = RegExp(r'(?:\(([^)]*)\)|（([^）]*)）)');
  static final RegExp _kvPairRegex = RegExp(r'\S+\s*=\s*\S+');
  static final RegExp _outerPunct = RegExp(r'''^[\s؟?!.,،؛:«»"'()（）\[\]—–\-]+|[\s؟?!.,،؛:«»"'()（）\[\]—–\-]+$''');
  static final RegExp _innerPunct = RegExp(r'''[؟?!.,،؛:«»"'()（）\[\]—–\-]+''');
  static final RegExp _sentenceEndPunct = RegExp(r'[.؟?!]');
  static final RegExp _multiSpace = RegExp(r'\s+');
  static final RegExp _persianLetters = RegExp(r'[\u0600-\u06FF]');

  /// Concrete, semantically neutral Persian fallback options (never greetings/apologies/yes/no).
  static const List<String> neutralPersianFallbacks = <String>[
    'کتاب',
    'آب',
    'قطار',
    'سیب',
    'میز',
    'پنجره',
    'خورشید',
    'باران',
    'کفش',
    'دفتر',
    'درخت',
    'صندلی',
    'ساعت',
    'قهوه',
    'نان',
    'پرنده',
    'دریا',
    'کوه',
    'گل',
    'ماه',
    'مدرسه',
    'بیمارستان',
    'فرودگاه',
    'کلید',
  ];

  /// Concrete, semantically neutral target-language fallback options for all 9 courses.
  static List<String> neutralTargetFallbacks(String courseId) {
    switch (courseId.trim().toLowerCase()) {
      case 'es':
        return const [
          'libro', 'agua', 'tren', 'manzana', 'mesa', 'ventana',
          'sol', 'lluvia', 'café', 'pan', 'escuela', 'llave',
        ];
      case 'de':
        return const [
          'Buch', 'Wasser', 'Zug', 'Apfel', 'Tisch', 'Fenster',
          'Sonne', 'Regen', 'Kaffee', 'Brot', 'Schule', 'Schlüssel',
        ];
      case 'fr':
        return const [
          'livre', 'eau', 'train', 'pomme', 'table', 'fenêtre',
          'soleil', 'pluie', 'café', 'pain', 'école', 'clé',
        ];
      case 'tr':
        return const [
          'kitap', 'su', 'tren', 'elma', 'masa', 'pencere',
          'güneş', 'yağmur', 'kahve', 'ekmek', 'okul', 'anahtar',
        ];
      case 'ru':
        return const [
          'книга', 'вода', 'поезд', 'яблоко', 'стол', 'окно',
          'солнце', 'дождь', 'кофе', 'хлеб', 'школа', 'ключ',
        ];
      case 'hy':
        return const [
          'գիրք', 'ջուր', 'գնացք', 'խնձոր', 'սեղան', 'պատուհան',
          'արև', 'անձրև', 'սուրճ', 'հաց', 'դպրոց', 'բանալի',
        ];
      case 'zh':
        return const [
          '书', '水', '火车', '苹果', '桌子', '窗户',
          '太阳', '雨', '咖啡', '面包', '学校', '钥匙',
        ];
      case 'ar':
        return const [
          'كتاب', 'ماء', 'قطار', 'تفاحة', 'طاولة', 'نافذة',
          'شمس', 'مطر', 'قهوة', 'خبز', 'مدرسة', 'مفتاح',
        ];
      case 'en':
      default:
        return const [
          'book', 'water', 'train', 'apple', 'table', 'window',
          'sun', 'rain', 'coffee', 'bread', 'school', 'key',
        ];
    }
  }

  /// Curated Persian synonym clusters (normalized forms).
  /// Any two meanings falling into the same cluster must NEVER appear together as MC options.
  static const List<List<String>> _rawPersianSynonymClusters = <List<String>>[
    // 0. Apology / Excuse
    [
      'ببخشید', 'ببخش', 'ببخشین', 'متاسفم', 'متاسف', 'عذر میخواهم', 'عذر میخوام',
      'معذرت میخواهم', 'معذرت میخوام', 'معذرت', 'عذرخواهی', 'شرمنده',
      'پوزش', 'پوزش میخواهم', 'بخشش',
    ],
    // 1. Greeting
    [
      'سلام', 'درود', 'سلام علیکم', 'درود بر شما',
      'سلام و خوشامدگویی', 'سلام و احترام', 'سلام و احوالپرسی',
    ],
    // 2. Thanks
    [
      'ممنون', 'ممنونم', 'متشکرم', 'متشکر', 'سپاسگزارم', 'سپاس',
      'مرسی', 'تشکر', 'تشکر میکنم', 'ممنون از کمک شما',
      'خیلی ممنون', 'بسیار ممنون', 'متشکر از شما', 'سپاس فراوان',
    ],
    // 3. Farewell
    [
      'خداحافظ', 'خدانگهدار', 'بدرود', 'فعلا', 'فعلا خداحافظ',
      'خداحافظ تا بعد', 'به امید دیدار', 'میبینمت', 'بعدا میبینمت',
    ],
    // 4. Yes / Affirmative
    [
      'بله', 'اره', 'بلی', 'بله حتما', 'البته', 'حتما', 'دقیقا',
    ],
    // 5. No / Negative
    [
      'نه', 'خیر', 'نخیر', 'اصلا', 'ابدا',
    ],
    // 6. Please / You're welcome
    [
      'لطفا', 'خواهش میکنم', 'خواهش', 'بی زحمت', 'قابلی نداره', 'قابل ندارد',
    ],
    // 7. Good / Fine / Great
    [
      'خوب', 'خوبم', 'عالی', 'عالیه', 'خوب است', 'خوبه',
      'روبراه', 'رو به راه', 'فوق العاده', 'بسیار خوب', 'محشر',
    ],
    // 8. Bad / Awful
    [
      'بد', 'بدم', 'افتضاح', 'ناخوشایند', 'وحشتناک',
    ],
    // 9. Big / Large
    [
      'بزرگ', 'عظیم', 'کلان', 'گنده', 'وسیع', 'پهناور',
    ],
    // 10. Small / Little
    [
      'کوچک', 'کوچولو', 'ریز', 'خرد', 'اندک',
    ],
    // 11. Fast / Quick
    [
      'سریع', 'تند', 'فوری', 'شتابان', 'چابک',
    ],
    // 12. Slow
    [
      'اهسته', 'ارام', 'کند', 'یواش',
    ],
    // 13. Happy / Glad
    [
      'خوشحال', 'شاد', 'مسرور', 'خرسند', 'راضی', 'خشنود',
    ],
    // 14. Sad / Upset
    [
      'ناراحت', 'غمگین', 'اندوهگین', 'افسرده', 'دلگیر',
    ],
    // 15. House / Home
    [
      'خانه', 'منزل', 'خونه', 'مسکن',
    ],
    // 16. Friend / Buddy
    [
      'دوست', 'رفیق', 'یار', 'همراه',
    ],
    // 17. Start / Begin
    [
      'شروع', 'شروع کردن', 'اغاز', 'اغاز کردن',
    ],
    // 18. End / Finish
    [
      'پایان', 'تمام', 'تمام کردن', 'اتمام', 'خاتمه', 'پایان دادن',
    ],
    // 19. Look / See / Watch
    [
      'دیدن', 'نگاه کردن', 'تماشا کردن', 'مشاهده کردن',
    ],
    // 20. Speak / Talk
    [
      'صحبت کردن', 'حرف زدن', 'سخن گفتن', 'گفتگو کردن',
    ],
    // 21. Want / Wish
    [
      'خواستن', 'مایل بودن', 'ارزو کردن',
    ],
    // 22. Help / Assist
    [
      'کمک', 'کمک کردن', 'یاری', 'یاری کردن', 'مساعدت',
    ],
    // 23. Beautiful / Pretty
    [
      'زیبا', 'قشنگ', 'خوشگل', 'دلنشین',
    ],
    // 24. Smart / Clever
    [
      'باهوش', 'زرنگ', 'هوشمند', 'تیزهوش',
    ],
    // 25. Easy / Simple
    [
      'اسان', 'ساده', 'راحت',
    ],
    // 26. Hard / Difficult
    [
      'سخت', 'دشوار', 'مشکل', 'پیچیده',
    ],
    // 27. New / Modern
    [
      'جدید', 'نو', 'تازه', 'مدرن',
    ],
    // 28. Money / Cash
    [
      'پول', 'نقد', 'وجه', 'اسکناس',
    ],
    // 29. Food / Meal
    [
      'غذا', 'خوراک', 'خوراکی', 'وعده غذایی',
    ],
    // 30. Work / Job
    [
      'کار', 'شغل', 'حرفه', 'پیشه',
    ],
    // 31. Car / Vehicle
    [
      'ماشین', 'خودرو', 'اتومبیل',
    ],
    // 32. Child / Kid
    [
      'بچه', 'کودک', 'فرزند',
    ],
    // 33. Mother
    [
      'مادر', 'مامان', 'والده',
    ],
    // 34. Father
    [
      'پدر', 'بابا', 'والد',
    ],
    // 35. Road / Street / Way
    [
      'خیابان', 'جاده', 'راه', 'مسیر',
    ],
    // 36. Buy / Purchase
    [
      'خرید', 'خریدن', 'خریداری کردن',
    ],
    // 37. Cold
    [
      'سرد', 'خنک',
    ],
    // 38. Hot / Warm
    [
      'گرم', 'داغ',
    ],
    // 39. Correct / Right
    [
      'درست', 'صحیح', 'درست است',
    ],
    // 40. Wrong / False
    [
      'غلط', 'اشتباه', 'نادرست',
    ],
    // 41. Important / Essential
    [
      'مهم', 'ضروری', 'حیاتی', 'اساسی',
    ],
    // 42. Always
    [
      'همیشه', 'پیوسته', 'مدام', 'دائم',
    ],
    // 43. Sometimes
    [
      'گاهی', 'بعضی وقتها', 'گاهگاهی', 'احیانا',
    ],
    // 44. Now
    [
      'الان', 'اکنون', 'حالا', 'در حال حاضر',
    ],
    // 45. Wait
    [
      'صبر', 'صبر کردن', 'منتظر ماندن', 'انتظار کشیدن',
    ],
    // 46. Understand
    [
      'فهمیدن', 'درک کردن', 'متوجه شدن',
    ],
    // 47. Think
    [
      'فکر کردن', 'اندیشیدن', 'تصور کردن', 'گمان کردن',
    ],
  ];

  /// Universal target-language synonym clusters across all 9 courses as an extra safety net
  /// for Reverse MC when a target word isn't present in `targetToFaMap`.
  static const List<List<String>> _rawTargetSynonymClusters = <List<String>>[
    // English
    ['sorry', 'excuse me', 'pardon', 'pardon me', 'i am sorry', "i'm sorry", 'apologies'],
    ['hello', 'hi', 'hey'],
    ['thanks', 'thank you', 'many thanks', 'thank you very much'],
    ['goodbye', 'bye', 'bye-bye', 'see you'],
    ['fine', 'good', 'great', 'okay', 'ok'],
    // Spanish
    ['lo siento', 'perdón', 'perdon', 'disculpe', 'disculpa', 'perdona'],
    ['hola', 'buenas'],
    ['gracias', 'muchas gracias'],
    ['adiós', 'adios', 'chao', 'hasta luego'],
    // German
    ['tut mir leid', 'entschuldigung', 'verzeihung', 'entschuldige'],
    ['hallo', 'hi', 'guten tag'],
    ['danke', 'vielen dank', 'danke schön', 'dankeschön'],
    ['tschüss', 'tschuss', 'auf wiedersehen', 'bis bald'],
    // French
    ['désolé', 'desole', 'désolée', 'excusez-moi', 'excuse-moi', 'pardon'],
    ['bonjour', 'salut', 'bonsoir'],
    ['merci', 'merci beaucoup'],
    ['au revoir', 'salut', 'à bientôt'],
    // Turkish
    ['özür dilerim', 'afedersiniz', 'affedersiniz', 'pardon', 'kusura bakmayın'],
    ['merhaba', 'selam'],
    ['teşekkürler', 'teşekkür ederim', 'sağ ol', 'sağ olun'],
    ['hoşça kal', 'güle güle', 'görüşürüz'],
    // Russian
    ['простите', 'извините', 'извини', 'прости'],
    ['привет', 'здравствуйте', 'здравствуй'],
    ['спасибо', 'большое спасибо', 'благодарю'],
    ['пока', 'до свидания'],
    // Armenian
    ['ներեցեք', 'կներեք', 'ներողություն'],
    ['բարև', 'բարև ձեզ', 'ողջույն'],
    ['շնորհակալություն', 'շնորհակալ եմ', 'մերսի'],
    ['ցտեսություն', 'հաջողություն'],
    // Chinese
    ['对不起', '请问', '不好意思', '抱歉'],
    ['你好', '您好', '嗨'],
    ['谢谢', '多谢', '感谢'],
    ['再见', '拜拜'],
    // Arabic
    ['آسف', 'اسف', 'آسفة', 'عفواً', 'عفوا', 'معذرة', 'لو سمحت', 'عذراً', 'عذرا'],
    ['مرحباً', 'مرحبا', 'أهلاً', 'اهلا', 'السلام عليكم'],
    ['شكراً', 'شكرا', 'شكراً جزيلاً', 'اشكرك'],
    ['مع السلامة', 'إلى اللقاء', 'وداعاً'],
  ];

  static final Map<String, Set<int>> _faVariantToClusters = _buildFaClusterIndex();
  static final Map<String, Set<int>> _targetToClusters = _buildTargetClusterIndex();

  static const Set<String> _persianStopwords = <String>{
    'در', 'به', 'از', 'با', 'و', 'یا', 'را', 'که', 'این', 'آن',
    'من', 'تو', 'او', 'ما', 'شما', 'آنها', 'است', 'هست', 'یک', 'برای', 'تا',
  };

  static Map<String, Set<int>> _buildFaClusterIndex() {
    final map = <String, Set<int>>{};
    for (var i = 0; i < _rawPersianSynonymClusters.length; i++) {
      for (final term in _rawPersianSynonymClusters[i]) {
        final norm = normalizePersianCore(term);
        if (norm.isNotEmpty) {
          map.putIfAbsent(norm, () => <int>{}).add(i);
        }
      }
    }
    return map;
  }

  static Map<String, Set<int>> _buildTargetClusterIndex() {
    final map = <String, Set<int>>{};
    for (var i = 0; i < _rawTargetSynonymClusters.length; i++) {
      for (final term in _rawTargetSynonymClusters[i]) {
        final norm = normalizeTargetCore(term);
        if (norm.isNotEmpty) {
          map.putIfAbsent(norm, () => <int>{}).add(i);
        }
      }
    }
    return map;
  }

  /// Returns `true` only if [text] is a clean, displayable quiz option — NEVER a
  /// serialized matching-pairs string (`A=B | C=D`), blank placeholder (`___`),
  /// multi-line dump, or absurdly long summary compared to [referenceCorrect].
  static bool isCleanOptionText(String text, {String? referenceCorrect}) {
    final t = text.trim();
    if (t.isEmpty) return false;
    if (t.contains('=') ||
        t.contains('|') ||
        t.contains('___') ||
        t.contains('->') ||
        t.contains('→') ||
        t.contains('←') ||
        t.contains('\n') ||
        t.contains('\r') ||
        t.contains('\t')) {
      return false;
    }
    if (_kvPairRegex.hasMatch(t)) return false;

    if (referenceCorrect != null) {
      final ref = referenceCorrect.trim();
      if (ref.isNotEmpty && ref.length <= 32 && t.length > 96) {
        return false;
      }
    }
    return true;
  }

  /// Normalizes Persian text for semantic comparison:
  /// unifies Arabic/Persian letters, removes diacritics/ZWNJ/punctuation, collapses spaces.
  static String normalizePersianCore(String raw) {
    var s = raw
        .replaceAll('ي', 'ی')
        .replaceAll('ى', 'ی')
        .replaceAll('ئ', 'ی')
        .replaceAll('ك', 'ک')
        .replaceAll('ة', 'ه')
        .replaceAll('أ', 'ا')
        .replaceAll('إ', 'ا')
        .replaceAll('آ', 'ا')
        .replaceAll('ؤ', 'و')
        .replaceAll(_arabicDiacritics, '')
        .replaceAll('\u200C', '') // collapse ZWNJ so می‌خواهم == میخواهم
        .replaceAll(_innerPunct, ' ')
        .replaceAll(_multiSpace, ' ')
        .trim()
        .toLowerCase();
    // Unify detached Persian continuous prefix "می " -> "می"
    s = s.replaceAll('می ', 'می');
    return s;
  }

  /// Normalizes target-language text for comparison (case/punctuation/whitespace-insensitive).
  static String normalizeTargetCore(String raw) {
    return raw
        .trim()
        .toLowerCase()
        .replaceAll(_arabicDiacritics, '')
        .replaceAll('ي', 'ی')
        .replaceAll('ك', 'ک')
        .replaceAll('أ', 'ا')
        .replaceAll('إ', 'ا')
        .replaceAll('آ', 'ا')
        .replaceAll(_outerPunct, '')
        .replaceAll(_multiSpace, ' ')
        .trim();
  }

  /// Strips parenthetical clarifiers such as `(جلب توجه)` or `(برای پرسش)`.
  static String stripParentheticals(String raw) {
    return raw.replaceAll(_parenRegex, ' ').replaceAll(_multiSpace, ' ').trim();
  }

  static String? _extractParenthetical(String raw) {
    final m = _extractParenRegex.firstMatch(raw);
    if (m == null) return null;
    final inner = (m.group(1) ?? m.group(2) ?? '').trim();
    return inner.isEmpty ? null : normalizePersianCore(inner);
  }

  /// Allows intentional grammatical contrasts where BOTH options carry opposite
  /// grammatical markers (e.g. `او (آقا)` vs `او (خانم)`, `رفته (پیاده)` vs `رفته (با وسیله نقلیه)`,
  /// `اگر ... نبود (در حال)` vs `اگر ... نبود (در گذشته)`).
  static bool _isIntentionalGrammaticalContrast(String a, String b) {
    final pa = _extractParenthetical(a);
    final pb = _extractParenthetical(b);
    if (pa == null || pb == null || pa == pb) return false;

    const contrastGroups = <List<List<String>>>[
      // Masculine vs Feminine
      [
        ['اقا', 'پسر', 'مذکر', 'مرد'],
        ['خانم', 'دختر', 'مونث', 'زن'],
      ],
      // On foot vs By vehicle (German gegangen vs gefahren)
      [
        ['پیاده'],
        ['با وسیله نقلیه', 'وسیله نقلیه', 'ماشین'],
      ],
      // Present vs Past vs Future
      [
        ['در حال', 'حال'],
        ['در گذشته', 'گذشته'],
        ['اینده', 'در اینده'],
      ],
      // Singular vs Plural
      [
        ['مفرد'],
        ['جمع'],
      ],
      // Same subject vs Different subject (German damit vs um...zu)
      [
        ['فاعل مشترک'],
        ['فاعل متفاوت'],
      ],
    ];

    for (final group in contrastGroups) {
      var bucketA = -1;
      var bucketB = -1;
      for (var i = 0; i < group.length; i++) {
        if (group[i].any((kw) => pa.contains(kw))) bucketA = i;
        if (group[i].any((kw) => pb.contains(kw))) bucketB = i;
      }
      if (bucketA != -1 && bucketB != -1 && bucketA != bucketB) {
        return true;
      }
    }
    return false;
  }

  /// Extracts individual normalized meaning variants from a Persian option.
  /// Splits on `/` and `؛` always, and on `،` / `,` for short vocabulary glosses.
  static List<String> _extractPersianVariants(String raw) {
    final stripped = stripParentheticals(raw);
    final variants = <String>{};

    final fullNorm = normalizePersianCore(stripped);
    if (fullNorm.isNotEmpty) variants.add(fullNorm);

    // Split on / and ؛ unconditionally
    final slashParts = stripped.split(RegExp(r'\s*[/؛]\s*'));
    final isShortGloss = !_sentenceEndPunct.hasMatch(stripped) &&
        stripped.split(_multiSpace).where((w) => w.isNotEmpty).length <= 5;

    for (final part in slashParts) {
      final subParts = isShortGloss ? part.split(RegExp(r'\s*[،,]\s*')) : <String>[part];
      for (final sub in subParts) {
        final norm = normalizePersianCore(sub);
        if (norm.isNotEmpty) variants.add(norm);
      }
    }
    return variants.toList(growable: false);
  }

  /// Returns `true` if two Persian options have overlapping, duplicate, or synonymous
  /// meanings and must NOT appear together in the same multiple-choice question.
  static bool arePersianOptionsConflicting(String a, String b) {
    final trimA = a.trim();
    final trimB = b.trim();
    if (trimA.isEmpty || trimB.isEmpty) return true;
    if (trimA.toLowerCase() == trimB.toLowerCase()) return true;

    // Allow deliberate grammatical contrast pairs like `او (آقا)` vs `او (خانم)`
    if (_isIntentionalGrammaticalContrast(trimA, trimB)) {
      return false;
    }

    final normFullA = normalizePersianCore(stripParentheticals(trimA));
    final normFullB = normalizePersianCore(stripParentheticals(trimB));
    if (normFullA.isEmpty || normFullB.isEmpty) return true;
    if (normFullA == normFullB) return true;

    final variantsA = _extractPersianVariants(trimA);
    final variantsB = _extractPersianVariants(trimB);

    for (final va in variantsA) {
      for (final vb in variantsB) {
        if (va == vb) return true;

        // Check curated synonym clusters
        final ca = _faVariantToClusters[va];
        final cb = _faVariantToClusters[vb];
        if (ca != null && cb != null && ca.any(cb.contains)) {
          return true;
        }

        // Whole-word containment check for short glosses (e.g., `سلام` vs `سلام و خوشامدگویی`,
        // `خداحافظ` vs `فعلا خداحافظ`, `ببخشید` vs `ببخشید اقا`)
        if (_shortPhraseContainsWord(va, vb) || _shortPhraseContainsWord(vb, va)) {
          return true;
        }
      }
    }
    return false;
  }

  static bool _shortPhraseContainsWord(String shortCandidate, String longerCandidate) {
    final shortWords = shortCandidate.split(' ').where((w) => w.isNotEmpty).toList();
    final longWords = longerCandidate.split(' ').where((w) => w.isNotEmpty).toList();
    if (shortWords.length != 1) return false;
    if (longWords.length < 2 || longWords.length > 4) return false;
    final word = shortWords.first;
    if (word.length < 3 || _persianStopwords.contains(word)) return false;
    return longWords.contains(word);
  }

  /// Returns `true` if two target-language options conflict (identical, same target
  /// synonym cluster, or mapped to conflicting Persian meanings via [targetToFaMap]).
  static bool areTargetOptionsConflicting(
    String a,
    String b, {
    Map<String, String>? targetToFaMap,
  }) {
    final normA = normalizeTargetCore(a);
    final normB = normalizeTargetCore(b);
    if (normA.isEmpty || normB.isEmpty) return true;
    if (normA == normB) return true;

    // Built-in target synonym cluster check
    final ca = _targetToClusters[normA];
    final cb = _targetToClusters[normB];
    if (ca != null && cb != null && ca.any(cb.contains)) {
      return true;
    }

    // Cross-language semantic check via Persian meaning map (works for ALL 9 languages!)
    if (targetToFaMap != null && targetToFaMap.isNotEmpty) {
      final faA = targetToFaMap[normA] ?? targetToFaMap[a.trim().toLowerCase()];
      final faB = targetToFaMap[normB] ?? targetToFaMap[b.trim().toLowerCase()];
      if (faA != null && faB != null && arePersianOptionsConflicting(faA, faB)) {
        return true;
      }
    }

    return false;
  }

  /// Returns `true` if [a] and [b] conflict in the given option language mode.
  static bool areOptionsConflicting(
    String a,
    String b, {
    required bool isPersianOptions,
    Map<String, String>? targetToFaMap,
  }) {
    return isPersianOptions
        ? arePersianOptionsConflicting(a, b)
        : areTargetOptionsConflicting(a, b, targetToFaMap: targetToFaMap);
  }

  /// Returns `true` if an existing list of options is completely valid:
  /// - Contains [correct]
  /// - Every option passes [isCleanOptionText]
  /// - No two options conflict pairwise
  static bool hasValidOptions({
    required String correct,
    required List<String> options,
    required bool isPersianOptions,
    Map<String, String>? targetToFaMap,
  }) {
    if (options.length < 2) return false;
    final cleanCorrect = correct.trim();
    if (!isCleanOptionText(cleanCorrect)) return false;

    var containsCorrect = false;
    for (var i = 0; i < options.length; i++) {
      final oi = options[i].trim();
      if (!isCleanOptionText(oi, referenceCorrect: cleanCorrect)) return false;
      if (oi.toLowerCase() == cleanCorrect.toLowerCase()) {
        containsCorrect = true;
      }
      for (var j = i + 1; j < options.length; j++) {
        if (areOptionsConflicting(
          oi,
          options[j].trim(),
          isPersianOptions: isPersianOptions,
          targetToFaMap: targetToFaMap,
        )) {
          return false;
        }
      }
    }
    return containsCorrect;
  }

  /// Selects up to [targetCount] (default 4) crystal-clear, pairwise conflict-free
  /// multiple-choice options containing [correct], deterministically ordered by [seed].
  static List<String> pickCleanOptions({
    required String correct,
    required Iterable<String> candidates,
    required int seed,
    required bool isPersianOptions,
    String courseId = 'en',
    Iterable<String>? fallbackPool,
    Map<String, String>? targetToFaMap,
    int targetCount = 4,
  }) {
    final cleanCorrect = correct.trim();
    final chosen = <String>[cleanCorrect];

    void tryAddFrom(Iterable<String> source, {required bool rotate}) {
      if (chosen.length >= targetCount) return;
      final cleanList = <String>[];
      final seenLocal = <String>{};
      for (final raw in source) {
        final item = raw.trim();
        if (item.isEmpty) continue;
        if (!isCleanOptionText(item, referenceCorrect: cleanCorrect)) continue;
        if (seenLocal.add(item.toLowerCase())) {
          cleanList.add(item);
        }
      }
      if (cleanList.isEmpty) return;

      final start = rotate ? (seed.abs() % cleanList.length) : 0;
      for (var i = 0; i < cleanList.length && chosen.length < targetCount; i++) {
        final cand = cleanList[(start + i) % cleanList.length];
        var conflicts = false;
        for (final existing in chosen) {
          if (areOptionsConflicting(
            existing,
            cand,
            isPersianOptions: isPersianOptions,
            targetToFaMap: targetToFaMap,
          )) {
            conflicts = true;
            break;
          }
        }
        if (!conflicts) {
          chosen.add(cand);
        }
      }
    }

    // 1. Primary candidates (lesson/unit/level pool)
    tryAddFrom(candidates, rotate: true);

    // 2. Caller-provided secondary fallback pool (e.g. course pool)
    if (fallbackPool != null) {
      tryAddFrom(fallbackPool, rotate: true);
    }

    // 3. Guaranteed semantically neutral fallbacks (never conflict with greetings/apologies)
    final neutral = isPersianOptions
        ? neutralPersianFallbacks
        : neutralTargetFallbacks(courseId);
    tryAddFrom(neutral, rotate: true);

    // Deterministic rotation/shuffle so correct answer position varies cleanly
    if (chosen.length > 1) {
      final rot = seed.abs() % chosen.length;
      return <String>[...chosen.sublist(rot), ...chosen.sublist(0, rot)];
    }
    return chosen;
  }

  /// Determines whether an option list is primarily Persian (vs target language).
  static bool looksLikePersianOption(String text, String courseId) {
    final t = text.trim();
    if (t.isEmpty) return false;
    if (courseId == 'ar') {
      // Arabic course shares script; check for Persian-specific chars or Persian-heavy cues
      if (RegExp(r'[پچژگکی]').hasMatch(t)) return true;
      // If it contains Latin or non-Arabic letters, definitely not Persian
      if (RegExp(r'[A-Za-z]').hasMatch(t)) return false;
      return true;
    }
    return _persianLetters.hasMatch(t);
  }

  /// Sanitizes a full [LanguageCourse] upon load so even static exercises used directly
  /// in timed challenges, jump checkpoints, heart recovery, or raw lesson fallbacks
  /// NEVER contain `=`/`|` leaks or ambiguous synonym distractors across all 9 languages.
  static LanguageCourse sanitizeCourse(LanguageCourse course) {
    final courseFaPool = <String>[];
    final courseTargetPool = <String>[];
    final targetToFaMap = <String, String>{};
    final seenFa = <String>{};
    final seenTarget = <String>{};

    void recordPair(String target, String fa) {
      final t = target.trim();
      final f = fa.trim();
      if (!isCleanOptionText(t) || !isCleanOptionText(f)) return;
      if (seenFa.add(f.toLowerCase())) courseFaPool.add(f);
      if (seenTarget.add(t.toLowerCase())) courseTargetPool.add(t);
      targetToFaMap.putIfAbsent(normalizeTargetCore(t), () => f);
      targetToFaMap.putIfAbsent(t.toLowerCase(), () => f);
    }

    void harvestExercises(List<Exercise> exercises) {
      for (final ex in exercises) {
        switch (ex) {
          case VocabIntroExercise():
            recordPair(ex.targetText, ex.meaningFa);
          case MultipleChoiceExercise():
            if (ex.isReverseFaToEn) {
              recordPair(ex.correctAnswer, ex.targetText);
            } else {
              recordPair(ex.targetText, ex.correctAnswer);
            }
          case MatchingPairsExercise():
            for (final p in ex.pairs) {
              recordPair(p.$1, p.$2);
            }
          case ListeningExercise():
            if (looksLikePersianOption(ex.correctAnswer, course.id) &&
                ex.targetText.trim().toLowerCase() != ex.correctAnswer.trim().toLowerCase()) {
              recordPair(ex.targetText, ex.correctAnswer);
            }
          case SpeakingExercise():
            recordPair(ex.targetText, ex.meaningFa);
          case WordBankExercise():
          case FillBlankExercise():
          case TypeTranslationExercise():
          case ImageSelectExercise():
          case ChatCompleteExercise():
            break;
        }
      }
    }

    for (final sec in course.sections) {
      for (final unit in sec.units) {
        harvestExercises(unit.timedExercises);
        for (final lesson in unit.lessons) {
          harvestExercises(lesson.exercises);
        }
      }
    }

    List<Exercise> sanitizeList(List<Exercise> exercises, List<String> unitFa, List<String> unitTarget) {
      var changed = false;
      final out = <Exercise>[];
      for (var i = 0; i < exercises.length; i++) {
        final ex = exercises[i];
        final fixed = sanitizeExercise(
          ex,
          courseId: course.id,
          faPool: unitFa,
          targetPool: unitTarget,
          fallbackFaPool: courseFaPool,
          fallbackTargetPool: courseTargetPool,
          targetToFaMap: targetToFaMap,
          seed: ex.id.hashCode ^ (i * 31),
        );
        if (!identical(fixed, ex)) changed = true;
        out.add(fixed);
      }
      return changed ? out : exercises;
    }

    final newSections = <CourseSection>[];
    for (final sec in course.sections) {
      final newUnits = <UnitItem>[];
      for (final unit in sec.units) {
        final unitFa = <String>[];
        final unitTarget = <String>[];
        final uSeenFa = <String>{};
        final uSeenTarget = <String>{};
        for (final lesson in unit.lessons) {
          for (final ex in lesson.exercises) {
            if (ex is VocabIntroExercise) {
              if (isCleanOptionText(ex.meaningFa) && uSeenFa.add(ex.meaningFa.toLowerCase())) {
                unitFa.add(ex.meaningFa.trim());
              }
              if (isCleanOptionText(ex.targetText) && uSeenTarget.add(ex.targetText.toLowerCase())) {
                unitTarget.add(ex.targetText.trim());
              }
            } else if (ex is MatchingPairsExercise) {
              for (final p in ex.pairs) {
                if (isCleanOptionText(p.$2) && uSeenFa.add(p.$2.toLowerCase())) {
                  unitFa.add(p.$2.trim());
                }
                if (isCleanOptionText(p.$1) && uSeenTarget.add(p.$1.toLowerCase())) {
                  unitTarget.add(p.$1.trim());
                }
              }
            } else if (ex is MultipleChoiceExercise) {
              final fa = ex.isReverseFaToEn ? ex.targetText : ex.correctAnswer;
              final tgt = ex.isReverseFaToEn ? ex.correctAnswer : ex.targetText;
              if (isCleanOptionText(fa) && uSeenFa.add(fa.toLowerCase())) unitFa.add(fa.trim());
              if (isCleanOptionText(tgt) && uSeenTarget.add(tgt.toLowerCase())) unitTarget.add(tgt.trim());
            }
          }
        }

        final sanitizedTimed = sanitizeList(unit.timedExercises, unitFa, unitTarget);
        final newLessons = unit.lessons.map((lesson) {
          final sanitizedEx = sanitizeList(lesson.exercises, unitFa, unitTarget);
          if (identical(sanitizedEx, lesson.exercises)) return lesson;
          return LessonItem(
            id: lesson.id,
            unitId: lesson.unitId,
            orderIndex: lesson.orderIndex,
            titleFa: lesson.titleFa,
            topicFa: lesson.topicFa,
            iconType: lesson.iconType,
            exercises: sanitizedEx,
            isDynamicVocab: lesson.isDynamicVocab,
            cefrLevelCode: lesson.cefrLevelCode,
            vocabStartIndex: lesson.vocabStartIndex,
            vocabEndIndex: lesson.vocabEndIndex,
            isUnitMasteryReview: lesson.isUnitMasteryReview,
          );
        }).toList(growable: false);

        newUnits.add(
          UnitItem(
            id: unit.id,
            number: unit.number,
            titleFa: unit.titleFa,
            subtitleFa: unit.subtitleFa,
            grammarGuideFa: unit.grammarGuideFa,
            lessons: newLessons,
            timedChallengeTitleFa: unit.timedChallengeTitleFa,
            timedChallengeSeconds: unit.timedChallengeSeconds,
            timedExercises: sanitizedTimed,
            sourceKind: unit.sourceKind,
            topicFa: unit.topicFa,
            cefrLevelCode: unit.cefrLevelCode,
            vocabWordCount: unit.vocabWordCount,
          ),
        );
      }

      newSections.add(
        CourseSection(
          id: sec.id,
          level: sec.level,
          titleFa: sec.titleFa,
          subtitleFa: sec.subtitleFa,
          units: newUnits,
          cefrStandardNameFa: sec.cefrStandardNameFa,
          startPointFa: sec.startPointFa,
          endGoalFa: sec.endGoalFa,
          targetVocabFa: sec.targetVocabFa,
          examEquivalentFa: sec.examEquivalentFa,
          canDoSkillsFa: sec.canDoSkillsFa,
        ),
      );
    }

    return LanguageCourse(
      id: course.id,
      nameFa: course.nameFa,
      nativeName: course.nativeName,
      flagEmoji: course.flagEmoji,
      ttsLanguageTag: course.ttsLanguageTag,
      sections: newSections,
    );
  }

  /// Sanitizes a single [Exercise] if its options contain dirty strings (`=` / `|`)
  /// or conflicting/synonymous distractors. Preserves non-conflicting curated distractors
  /// first before pulling replacements from [faPool]/[targetPool] or fallbacks.
  static Exercise sanitizeExercise(
    Exercise ex, {
    required String courseId,
    Iterable<String> faPool = const [],
    Iterable<String> targetPool = const [],
    Iterable<String> fallbackFaPool = const [],
    Iterable<String> fallbackTargetPool = const [],
    Map<String, String>? targetToFaMap,
    int seed = 17,
  }) {
    if (ex is MultipleChoiceExercise) {
      final isPersianOptions = !ex.isReverseFaToEn;
      if (hasValidOptions(
        correct: ex.correctAnswer,
        options: ex.options,
        isPersianOptions: isPersianOptions,
        targetToFaMap: targetToFaMap,
      )) {
        return ex;
      }

      // Preserve existing clean, non-conflicting distractors first!
      final orderedCandidates = <String>[
        ...ex.options,
        ...(isPersianOptions ? faPool : targetPool),
      ];
      final fixedOptions = pickCleanOptions(
        correct: ex.correctAnswer,
        candidates: orderedCandidates,
        fallbackPool: isPersianOptions ? fallbackFaPool : fallbackTargetPool,
        seed: seed,
        isPersianOptions: isPersianOptions,
        courseId: courseId,
        targetToFaMap: targetToFaMap,
      );
      return MultipleChoiceExercise(
        id: ex.id,
        promptFa: ex.promptFa,
        targetText: ex.targetText,
        options: fixedOptions,
        correctAnswer: ex.correctAnswer,
        grammarTipFa: ex.grammarTipFa,
        speakTarget: ex.speakTarget,
        isReverseFaToEn: ex.isReverseFaToEn,
      );
    }

    if (ex is ListeningExercise) {
      final isPersianOptions =
          ex.correctAnswer.trim().toLowerCase() != ex.targetText.trim().toLowerCase() &&
          looksLikePersianOption(ex.correctAnswer, courseId);
      if (hasValidOptions(
        correct: ex.correctAnswer,
        options: ex.options,
        isPersianOptions: isPersianOptions,
        targetToFaMap: targetToFaMap,
      )) {
        return ex;
      }

      final orderedCandidates = <String>[
        ...ex.options,
        ...(isPersianOptions ? faPool : targetPool),
      ];
      final fixedOptions = pickCleanOptions(
        correct: ex.correctAnswer,
        candidates: orderedCandidates,
        fallbackPool: isPersianOptions ? fallbackFaPool : fallbackTargetPool,
        seed: seed,
        isPersianOptions: isPersianOptions,
        courseId: courseId,
        targetToFaMap: targetToFaMap,
      );
      return ListeningExercise(
        id: ex.id,
        promptFa: ex.promptFa,
        targetText: ex.targetText,
        options: fixedOptions,
        correctAnswer: ex.correctAnswer,
        grammarTipFa: ex.grammarTipFa,
      );
    }

    if (ex is FillBlankExercise) {
      final allClean = ex.options.length >= 2 &&
          ex.options.every((o) => isCleanOptionText(o, referenceCorrect: ex.correctAnswer));
      if (allClean) return ex;
      final fixedOptions = pickCleanOptions(
        correct: ex.correctAnswer,
        candidates: [...ex.options, ...targetPool],
        fallbackPool: fallbackTargetPool,
        seed: seed,
        isPersianOptions: false,
        courseId: courseId,
        targetToFaMap: targetToFaMap,
      );
      return FillBlankExercise(
        id: ex.id,
        promptFa: ex.promptFa,
        sentenceWithBlank: ex.sentenceWithBlank,
        translationFa: ex.translationFa,
        options: fixedOptions,
        correctAnswer: ex.correctAnswer,
        grammarTipFa: ex.grammarTipFa,
      );
    }

    return ex;
  }
}
