import '../../utils/answer_normalizer.dart';
import 'cefr_vocab_bank_repository.dart';
import 'distractor_quality_filter.dart';

/// Semantic synonym equivalence & explicit-disambiguation engine for answer grading
/// across all 9 Mestra languages.
///
/// Design rules:
/// 1. When a question asks for a general meaning (e.g. «سلام» -> `Hello`) WITHOUT
///    explicitly specifying a register, dialect, or word hint, ANY valid synonym
///    sharing the same meaning (`hi`, `hey`, `hello`, `greetings`) is accepted.
/// 2. When the prompt or source text explicitly clarifies WHICH specific word/form
///    is intended (e.g. `سلام (صمیمی)`, `سلام (رسمی)`, `ببخشید (جلب توجه)`,
///    `پاییز (آمریکایی)`, `شروع با حرف H`, `دقیقاً`), loose synonym substitution is
///    disabled so the learner's answer must match the specified word.
/// 3. Supports three complementary synonym layers:
///    - Curated multilingual synonym clusters (deep English + 8 other languages)
///    - Phrase-level token-by-token synonym matching (`Hello Ali` ↔ `Hi Ali`, `My mother` ↔ `My mom`)
///    - Dynamic lookup against loaded CEFR vocabulary shards in [CefrVocabBankRepository]
///      so any two words sharing the same core Persian meaning in the course match automatically.
class AnswerSynonymMatcher {
  AnswerSynonymMatcher._();

  static final RegExp _parenExtractRegex = RegExp(r'(?:\(([^)]*)\)|（([^）]*)）)');
  static final RegExp _multiSpace = RegExp(r'\s+');

  /// Parenthetical clarifiers indicating a specific register, dialect, nuance, or grammatical form.
  static const List<String> _explicitParenSpecifiers = <String>[
    // Register & tone
    'صمیمی',
    'خودمانی',
    'غیررسمی',
    'غیر رسمی',
    'دوستانه',
    'محاوره',
    'عامیانه',
    'رسمی',
    'اداری',
    'کتبی',
    'مودبانه',
    'محترمانه',
    // Nuance / context disambiguation
    'جلب توجه',
    'عذرخواهی',
    'تاسف',
    'پوزش',
    'پرسش',
    'سوال',
    // Dialect / region
    'امریکایی',
    'بریتانیایی',
    'امریکا',
    'بریتانیا',
    // Form / length
    'مخفف',
    'کوتاه',
    'کامل',
    'اختصار',
    // Grammar / gender / tense / part of speech
    'مذکر',
    'مونث',
    'اقا',
    'خانم',
    'پسر',
    'دختر',
    'جمع',
    'مفرد',
    'گذشته',
    'در حال',
    'اینده',
    'اسم',
    'فعل',
    'صفت',
    'قید',
    'پیاده',
    'وسیله نقلیه',
    'فاعل مشترک',
    'فاعل متفاوت',
  ];

  /// Prompt phrases explicitly telling the learner to write one exact specified word/form.
  static const List<String> _explicitPromptCues = <String>[
    'دقیقا',
    'به طور مشخص',
    'بطور مشخص',
    'مشخصا',
    'منظور کلمه',
    'منظور واژه',
    'فقط کلمه',
    'فقط واژه',
    'کلمه دقیق',
    'واژه دقیق',
    'شروع با',
    'با حرف',
    'حرف اول',
    'حالت رسمی',
    'حالت صمیمی',
    'حالت غیررسمی',
    'حالت غیر رسمی',
    'حالت خودمانی',
    'شکل رسمی',
    'شکل صمیمی',
    'شکل غیررسمی',
    'شکل خودمانی',
    'شکل مخفف',
    'شکل کامل',
    'به اختصار',
    'معادل رسمی',
    'معادل صمیمی',
    'معادل غیررسمی',
    'معادل خودمانی',
    'معادل امریکایی',
    'معادل بریتانیایی',
  ];

  /// Returns `true` when [promptFa] or [sourceText] explicitly specifies WHICH
  /// particular word, register, dialect, or grammatical form is expected —
  /// e.g. `سلام (صمیمی)`, `سلام (رسمی)`, `ببخشید (جلب توجه)`, `شروع با حرف H`.
  static bool hasExplicitWordConstraint({
    String promptFa = '',
    String sourceText = '',
  }) {
    final combinedRaw = '$promptFa $sourceText'.trim();
    if (combinedRaw.isEmpty) return false;

    // 1. Check parenthetical clarifiers inside promptFa or sourceText
    for (final match in _parenExtractRegex.allMatches(combinedRaw)) {
      final inner = (match.group(1) ?? match.group(2) ?? '').trim();
      if (inner.isEmpty) continue;
      final normInner = DistractorQualityFilter.normalizePersianCore(inner);
      for (final spec in _explicitParenSpecifiers) {
        if (normInner.contains(spec)) {
          return true;
        }
      }
      // Also detect explicit single-letter starting hints like `(H...)` or `(h)`
      if (RegExp(r'^[A-Za-z]\s*(?:\.{2,}|_+)?$').hasMatch(inner)) {
        return true;
      }
    }

    // 2. Check explicit restriction cues in promptFa or sourceText
    final normCombined = DistractorQualityFilter.normalizePersianCore(combinedRaw);
    for (final cue in _explicitPromptCues) {
      if (normCombined.contains(cue)) {
        return true;
      }
    }

    return false;
  }

  /// Comprehensive curated target-language synonym clusters across all 9 languages.
  /// Every entry in a cluster shares the same core lexical meaning in general prompts.
  static const List<List<String>> _rawTargetClusters = <List<String>>[
    // ======================= ENGLISH: Greetings & Politeness =======================
    ['hello', 'hi', 'hey', 'greeting', 'greetings', 'hi there', 'hello there', 'howdy'],
    ['goodbye', 'bye', 'bye bye', 'bye-bye', 'see you', 'see ya', 'farewell', 'take care'],
    ['good night', 'goodnight', 'night'],
    ['good morning', 'morning'],
    ['see you later', 'see you soon', 'later', 'catch you later'],
    ['how are you', 'how are you doing', 'how is it going', 'how are things'],
    ['thanks', 'thank you', 'thank u', 'many thanks', 'thanks a lot', 'thank you very much', 'thx', 'cheers'],
    ['sorry', 'i am sorry', 'im sorry', 'excuse me', 'pardon', 'pardon me', 'apologies', 'my apologies', 'forgive me'],
    ['you are welcome', 'youre welcome', 'welcome', 'no problem', 'dont mention it', 'my pleasure', 'anytime'],
    ['yes', 'yeah', 'yep', 'yup', 'sure', 'of course', 'certainly', 'definitely'],
    ['no', 'nope', 'nah'],
    ['ok', 'okay', 'alright', 'all right'],
    ['please', 'pls', 'plz'],

    // ======================= ENGLISH: Family & People =======================
    ['mother', 'mom', 'mum', 'mama', 'mummy', 'mommy'],
    ['father', 'dad', 'daddy', 'papa'],
    ['grandmother', 'grandma', 'granny', 'nana'],
    ['grandfather', 'grandpa', 'granddad'],
    ['child', 'kid'],
    ['children', 'kids'],
    ['friend', 'pal', 'buddy', 'mate', 'companion'],
    ['person', 'individual', 'human'],
    ['people', 'folks'],
    ['doctor', 'physician', 'doc'],
    ['teacher', 'instructor', 'educator', 'tutor'],
    ['student', 'pupil', 'learner'],
    ['boss', 'manager', 'supervisor'],
    ['police', 'police officer', 'cop'],
    ['woman', 'lady', 'female'],
    ['man', 'gentleman', 'guy', 'male'],
    ['baby', 'infant'],

    // ======================= ENGLISH: Common Nouns & US/UK =======================
    ['house', 'home', 'residence'],
    ['car', 'auto', 'automobile', 'vehicle'],
    ['movie', 'film', 'motion picture'],
    ['shop', 'store', 'market'],
    ['job', 'work', 'occupation', 'profession', 'career'],
    ['gift', 'present'],
    ['road', 'street', 'way', 'avenue'],
    ['trip', 'journey', 'travel', 'voyage'],
    ['photo', 'photograph', 'picture', 'image', 'pic'],
    ['phone', 'telephone', 'mobile', 'mobile phone', 'cellphone', 'cell phone', 'smartphone'],
    ['sofa', 'couch'],
    ['apartment', 'flat'],
    ['bathroom', 'restroom', 'toilet', 'washroom', 'wc', 'loo'],
    ['elevator', 'lift'],
    ['vacation', 'holiday', 'holidays'],
    ['autumn', 'fall'],
    ['garbage', 'trash', 'rubbish', 'waste'],
    ['candy', 'sweets', 'sweet'],
    ['cookie', 'biscuit'],
    ['pants', 'trousers'],
    ['sneakers', 'trainers'],
    ['sweater', 'jumper', 'pullover'],
    ['taxi', 'cab'],
    ['subway', 'underground', 'metro'],
    ['truck', 'lorry'],
    ['gas', 'petrol', 'gasoline', 'fuel'],
    ['soccer', 'football'],
    ['money', 'cash', 'currency'],
    ['idea', 'thought', 'notion', 'concept'],
    ['problem', 'issue', 'trouble', 'difficulty'],
    ['error', 'mistake', 'fault', 'blunder'],
    ['answer', 'reply', 'response'],
    ['question', 'inquiry', 'query'],
    ['center', 'centre', 'middle'],
    ['bag', 'backpack', 'sack', 'purse', 'handbag'],
    ['city', 'town'],
    ['forest', 'woods', 'jungle'],
    ['sea', 'ocean'],
    ['food', 'meal', 'dish'],
    ['beverage', 'drink'],
    ['cloth', 'fabric'],
    ['clothes', 'clothing', 'garments', 'apparel'],
    ['chance', 'opportunity'],
    ['goal', 'aim', 'target', 'objective', 'purpose'],
    ['result', 'outcome', 'consequence'],
    ['reason', 'cause'],
    ['start', 'beginning'],
    ['end', 'finish', 'conclusion'],
    ['cost', 'price'],
    ['illness', 'sickness', 'disease'],
    ['medicine', 'medication', 'drug'],
    ['mail', 'post'],
    ['queue', 'line'],
    ['bill', 'check', 'cheque', 'invoice'],
    ['cinema', 'movie theater', 'movie theatre'],
    ['theater', 'theatre'],
    ['color', 'colour'],
    ['favorite', 'favourite'],
    ['neighbor', 'neighbour'],
    ['flavor', 'flavour'],
    ['honor', 'honour'],
    ['humor', 'humour'],
    ['labor', 'labour'],
    ['program', 'programme'],
    ['gray', 'grey'],
    ['airplane', 'aeroplane', 'plane'],
    ['bicycle', 'bike'],
    ['fridge', 'refrigerator'],
    ['tv', 'television'],
    ['math', 'maths', 'mathematics'],
    ['exam', 'examination', 'test'],
    ['lab', 'laboratory'],
    ['gym', 'gymnasium'],
    ['info', 'information'],
    ['ad', 'advert', 'advertisement'],
    ['app', 'application'],
    ['laptop', 'notebook'],
    ['cafe', 'coffee shop'],

    // ======================= ENGLISH: Common Adjectives =======================
    ['big', 'large', 'huge', 'enormous', 'massive'],
    ['small', 'little', 'tiny', 'mini'],
    ['fast', 'quick', 'rapid', 'swift', 'speedy'],
    ['slow', 'unhurried', 'sluggish'],
    ['happy', 'glad', 'joyful', 'cheerful', 'delighted', 'pleased'],
    ['sad', 'unhappy', 'upset', 'sorrowful', 'miserable'],
    ['good', 'great', 'nice', 'fine', 'wonderful', 'excellent', 'awesome'],
    ['bad', 'terrible', 'awful', 'horrible', 'poor'],
    ['smart', 'clever', 'intelligent', 'bright', 'brilliant'],
    ['stupid', 'dumb', 'foolish', 'silly'],
    ['beautiful', 'pretty', 'lovely', 'gorgeous', 'attractive', 'cute'],
    ['handsome', 'good looking', 'good-looking'],
    ['ugly', 'unattractive'],
    ['hard', 'difficult', 'tough', 'challenging', 'complicated'],
    ['easy', 'simple', 'effortless'],
    ['tired', 'exhausted', 'sleepy', 'weary'],
    ['angry', 'mad', 'furious', 'annoyed'],
    ['scared', 'afraid', 'frightened', 'terrified'],
    ['sick', 'ill', 'unwell'],
    ['healthy', 'well', 'fit'],
    ['rich', 'wealthy', 'affluent'],
    ['cheap', 'inexpensive', 'affordable'],
    ['expensive', 'costly', 'pricey'],
    ['near', 'close', 'nearby'],
    ['far', 'distant', 'remote'],
    ['quiet', 'silent', 'calm', 'peaceful'],
    ['loud', 'noisy'],
    ['clean', 'tidy', 'neat', 'spotless'],
    ['dirty', 'messy', 'filthy'],
    ['old', 'elderly', 'ancient', 'aged'],
    ['new', 'modern', 'fresh', 'recent'],
    ['hot', 'warm', 'boiling'],
    ['cold', 'cool', 'chilly', 'freezing'],
    ['right', 'correct', 'true', 'accurate'],
    ['wrong', 'incorrect', 'false', 'inaccurate'],
    ['important', 'essential', 'vital', 'crucial', 'significant'],
    ['funny', 'hilarious', 'amusing', 'humorous'],
    ['strange', 'weird', 'unusual', 'odd'],
    ['famous', 'well known', 'well-known', 'popular'],
    ['brave', 'courageous', 'fearless'],
    ['kind', 'friendly', 'gentle', 'polite'],
    ['rude', 'impolite'],
    ['strong', 'powerful', 'mighty'],
    ['weak', 'fragile', 'feeble'],
    ['thin', 'slim', 'skinny', 'slender'],
    ['fat', 'chubby', 'overweight'],
    ['tall', 'high'],
    ['short', 'brief'],
    ['safe', 'secure'],
    ['dangerous', 'risky', 'unsafe', 'hazardous'],
    ['hungry', 'starving'],
    ['delicious', 'tasty', 'yummy'],
    ['boring', 'dull'],
    ['interesting', 'fascinating', 'exciting'],
    ['ready', 'prepared'],
    ['sure', 'certain', 'confident'],
    ['different', 'various', 'diverse'],
    ['same', 'identical', 'equal'],
    ['real', 'genuine', 'authentic'],
    ['fake', 'artificial'],
    ['full', 'filled', 'packed'],
    ['empty', 'vacant', 'blank'],
    ['amazing', 'wonderful', 'fantastic', 'incredible', 'awesome', 'fabulous'],

    // ======================= ENGLISH: Common Verbs =======================
    ['start', 'begin', 'commence', 'initiate'],
    ['finish', 'end', 'complete', 'conclude'],
    ['buy', 'purchase'],
    ['speak', 'talk', 'chat', 'converse'],
    ['close', 'shut'],
    ['repair', 'fix', 'mend'],
    ['help', 'assist', 'aid', 'support'],
    ['answer', 'reply', 'respond'],
    ['choose', 'select', 'pick'],
    ['want', 'wish', 'desire', 'would like'],
    ['like', 'enjoy'],
    ['love', 'adore'],
    ['hate', 'dislike', 'detest'],
    ['look', 'see', 'watch', 'observe', 'view'],
    ['listen', 'hear'],
    ['go', 'leave', 'depart'],
    ['come', 'arrive', 'reach'],
    ['understand', 'comprehend', 'grasp'],
    ['learn', 'study'],
    ['make', 'create', 'build', 'produce'],
    ['use', 'utilize', 'employ'],
    ['find', 'discover', 'locate'],
    ['ask', 'inquire', 'question'],
    ['tell', 'say', 'inform'],
    ['allow', 'let', 'permit'],
    ['need', 'require'],
    ['keep', 'hold', 'retain'],
    ['try', 'attempt'],
    ['hurry', 'rush'],
    ['wait', 'hold on'],
    ['stop', 'halt', 'cease', 'quit'],
    ['give', 'offer', 'provide'],
    ['get', 'receive', 'obtain', 'gain'],
    ['take', 'grab'],
    ['put', 'place'],
    ['show', 'display', 'demonstrate'],
    ['hide', 'conceal'],
    ['think', 'believe', 'suppose', 'guess', 'consider'],
    ['know', 'realize', 'recognize'],
    ['remember', 'recall'],
    ['change', 'alter', 'modify', 'switch'],
    ['grow', 'increase', 'expand', 'rise'],
    ['decrease', 'reduce', 'drop', 'decline', 'lower'],
    ['walk', 'stroll'],
    ['run', 'jog', 'sprint'],
    ['jump', 'leap', 'hop'],
    ['sleep', 'nap', 'slumber'],
    ['wake', 'wake up', 'get up'],
    ['eat', 'dine'],
    ['cry', 'weep', 'sob'],
    ['laugh', 'chuckle', 'giggle'],
    ['smile', 'grin'],
    ['shout', 'yell', 'scream'],
    ['whisper', 'murmur'],
    ['clean', 'wash', 'tidy'],
    ['send', 'deliver', 'mail', 'ship'],
    ['call', 'phone', 'ring'],
    ['stay', 'remain'],
    ['live', 'reside', 'dwell'],
    ['win', 'succeed', 'triumph'],
    ['practice', 'practise', 'train', 'exercise'],
    ['realize', 'realise'],
    ['organize', 'organise'],
    ['traveling', 'travelling'],
    ['canceled', 'cancelled'],

    // ======================= ENGLISH: Adverbs, Modals & Connectors =======================
    ['maybe', 'perhaps', 'possibly'],
    ['always', 'forever', 'constantly'],
    ['often', 'frequently', 'regularly'],
    ['sometimes', 'occasionally'],
    ['now', 'right now', 'currently', 'immediately', 'at once'],
    ['soon', 'shortly'],
    ['later', 'afterwards', 'afterward'],
    ['very', 'really', 'so', 'extremely', 'quite'],
    ['almost', 'nearly'],
    ['also', 'too', 'as well'],
    ['a lot', 'lots', 'lots of', 'much', 'many', 'plenty'],
    ['a little', 'a bit', 'slightly', 'somewhat'],
    ['next to', 'beside', 'near'],
    ['under', 'below', 'beneath'],
    ['over', 'above'],
    ['must', 'have to', 'need to'],
    ['should', 'ought to'],
    ['might', 'may', 'could'],
    ['because', 'since'],
    ['but', 'however', 'yet'],
    ['therefore', 'thus'],
    ['everybody', 'everyone'],
    ['somebody', 'someone'],
    ['nobody', 'no one'],
    ['anybody', 'anyone'],

    // ======================= SPANISH =======================
    ['hola', 'buenas', 'que tal', 'qué tal', 'saludos'],
    ['adios', 'adiós', 'chao', 'chau', 'hasta luego', 'nos vemos'],
    ['gracias', 'muchas gracias', 'mil gracias'],
    ['lo siento', 'perdon', 'perdón', 'disculpe', 'disculpa', 'perdona'],
    ['si', 'sí', 'claro', 'por supuesto'],
    ['mama', 'mamá', 'madre'],
    ['papa', 'papá', 'padre'],
    ['casa', 'hogar'],
    ['coche', 'auto', 'carro', 'automovil', 'automóvil'],
    ['grande', 'enorme'],
    ['pequeno', 'pequeño', 'chico'],
    ['rapido', 'rápido', 'veloz'],
    ['feliz', 'contento', 'alegre'],
    ['empezar', 'comenzar', 'iniciar'],
    ['terminar', 'acabar', 'finalizar'],

    // ======================= GERMAN =======================
    ['hallo', 'hi', 'hey', 'guten tag', 'servus', 'moin', 'grüß gott'],
    ['tschuss', 'tschüss', 'auf wiedersehen', 'bis bald', 'ciao', 'machs gut'],
    ['danke', 'vielen dank', 'danke schon', 'danke schön', 'dankeschön'],
    ['tut mir leid', 'entschuldigung', 'verzeihung', 'entschuldige'],
    ['ja', 'klar', 'naturlich', 'natürlich'],
    ['mama', 'mutter', 'mutti'],
    ['papa', 'vater', 'vati'],
    ['schnell', 'rasch', 'flink'],
    ['beginnen', 'anfangen', 'starten'],
    ['beenden', 'aufhoren', 'aufhören', 'fertigstellen'],
    ['glucklich', 'glücklich', 'froh', 'frohlich', 'fröhlich'],
    ['schon', 'schön', 'hubsch', 'hübsch'],

    // ======================= FRENCH =======================
    ['bonjour', 'salut', 'coucou', 'bonsoir'],
    ['au revoir', 'salut', 'a bientot', 'à bientôt', 'adieu', 'ciao'],
    ['merci', 'merci beaucoup', 'mille mercis'],
    ['desole', 'désolé', 'desolee', 'désolée', 'excusez moi', 'excusez-moi', 'excuse moi', 'excuse-moi', 'pardon'],
    ['oui', 'ouais', 'bien sur', 'bien sûr'],
    ['maman', 'mere', 'mère'],
    ['papa', 'pere', 'père'],
    ['rapide', 'vite'],
    ['content', 'heureux', 'joyeux'],
    ['commencer', 'debuter', 'débuter'],
    ['finir', 'terminer', 'achever'],

    // ======================= TURKISH =======================
    ['merhaba', 'selam', 'selamlar', 'gunaydin', 'günaydın'],
    ['hosca kal', 'hoşça kal', 'gule gule', 'güle güle', 'gorusuruz', 'görüşürüz', 'bay bay'],
    ['tesekkurler', 'teşekkürler', 'tesekkur ederim', 'teşekkür ederim', 'sag ol', 'sağ ol', 'sag olun', 'sağ olun', 'mersi'],
    ['ozur dilerim', 'özür dilerim', 'afedersiniz', 'affedersiniz', 'pardon', 'kusura bakmayin', 'kusura bakmayın'],
    ['evet', 'tabii', 'elbette', 'peki', 'tamam'],
    ['hayir', 'hayır', 'yok'],
    ['anne', 'ana'],
    ['buyuk', 'büyük', 'kocaman'],
    ['kucuk', 'küçük', 'ufak'],
    ['hizli', 'hızlı', 'cabuk', 'çabuk'],

    // ======================= RUSSIAN =======================
    ['привет', 'здравствуйте', 'здравствуй', 'приветик'],
    ['пока', 'до свидания', 'прощай', 'увидимся'],
    ['спасибо', 'большое спасибо', 'благодарю'],
    ['простите', 'извините', 'извини', 'прости'],
    ['да', 'конечно', 'ага'],
    ['мама', 'мать'],
    ['папа', 'отец'],
    ['большой', 'огромный', 'крупный'],
    ['маленький', 'мелкий', 'небольшой'],
    ['быстрый', 'скорый'],

    // ======================= ARMENIAN =======================
    ['բարև', 'բարև ձեզ', 'բարեւ', 'բարեւ ձեզ', 'ողջույն'],
    ['ցտեսություն', 'հաջողություն', 'առայժմ'],
    ['շնորհակալություն', 'շնորհակալ եմ', 'մերսի'],
    ['ներեցեք', 'կներեք', 'ներողություն'],
    ['այո', 'հա'],

    // ======================= CHINESE =======================
    ['你好', '您好', '嗨', '哈喽'],
    ['再见', '拜拜', '回见'],
    ['谢谢', '多谢', '感谢', '谢谢你'],
    ['对不起', '请问', '不好意思', '抱歉'],
    ['是的', '对', '好', '好的'],

    // ======================= ARABIC =======================
    ['مرحبا', 'مرحباً', 'اهلا', 'أهلاً', 'أهلا وسهلا', 'السلام عليكم', 'سلام'],
    ['مع السلامة', 'الى اللقاء', 'إلى اللقاء', 'وداعا', 'وداعاً'],
    ['شكرا', 'شكراً', 'شكرا جزيلا', 'شكراً جزيلاً', 'اشكرك', 'أشكرك'],
    ['اسف', 'آسف', 'اسفة', 'آسفة', 'عفوا', 'عفواً', 'معذرة', 'لو سمحت', 'عذرا', 'عذراً'],
    ['نعم', 'اجل', 'أجل', 'بالتأكيد', 'طبعا', 'طبعاً'],
  ];

  static final Map<String, Set<int>> _targetClusterIndex = _buildIndex();

  static Map<String, Set<int>> _buildIndex() {
    final map = <String, Set<int>>{};
    for (var i = 0; i < _rawTargetClusters.length; i++) {
      for (final term in _rawTargetClusters[i]) {
        final norm = normalizeAnswer(term);
        if (norm.isNotEmpty) {
          map.putIfAbsent(norm, () => <int>{}).add(i);
        }
      }
    }
    return map;
  }

  /// Returns `true` if two normalized single words or short phrases belong to
  /// the exact same curated target-language synonym cluster.
  static bool areTargetClusterSynonyms(String rawA, String rawB) {
    final a = normalizeAnswer(rawA);
    final b = normalizeAnswer(rawB);
    if (a.isEmpty || b.isEmpty) return false;
    if (a == b) return true;
    final ca = _targetClusterIndex[a];
    final cb = _targetClusterIndex[b];
    if (ca != null && cb != null && ca.any(cb.contains)) {
      return true;
    }
    return false;
  }

  /// Checks whether [userAnswer] and [acceptedAnswer] are semantically equivalent
  /// target-language answers via:
  /// 1. Curated target-language synonym clusters (whole phrase)
  /// 2. Phrase-level token-by-token synonym substitution (`Hello Ali` ↔ `Hi Ali`, `My mother` ↔ `My mom`)
  /// 3. Dynamic lookup in [CefrVocabBankRepository] cached entries for [courseId]
  ///    matching the same core Persian meaning as [sourceMeaningFa]
  static bool areTargetAnswersEquivalent({
    required String userAnswer,
    required String acceptedAnswer,
    required String courseId,
    String sourceMeaningFa = '',
  }) {
    final normUser = normalizeAnswer(userAnswer);
    final normAccepted = normalizeAnswer(acceptedAnswer);
    if (normUser.isEmpty || normAccepted.isEmpty) return false;
    if (normUser == normAccepted) return true;

    // 1. Direct whole-string curated cluster match
    if (areTargetClusterSynonyms(normUser, normAccepted)) {
      return true;
    }

    // 2. Fallback to DistractorQualityFilter target clusters
    if (DistractorQualityFilter.areTargetOptionsConflicting(
      userAnswer,
      acceptedAnswer,
    )) {
      return true;
    }

    // 3. Phrase-level token-by-token synonym substitution (e.g. "Hello Ali" <-> "Hi Ali",
    //    "My mother" <-> "My mom", "A big house" <-> "A large home")
    if (_arePhrasesTokenSynonyms(normUser, normAccepted)) {
      return true;
    }

    // 4. Dynamic CEFR vocab bank same-meaning match for this course
    if (sourceMeaningFa.trim().isNotEmpty &&
        _matchesCourseVocabMeaning(
          normUser: normUser,
          normAccepted: normAccepted,
          courseId: courseId,
          sourceMeaningFa: sourceMeaningFa,
        )) {
      return true;
    }

    return false;
  }

  static bool _arePhrasesTokenSynonyms(String normA, String normB) {
    final tokensA = normA.split(_multiSpace).where((w) => w.isNotEmpty).toList();
    final tokensB = normB.split(_multiSpace).where((w) => w.isNotEmpty).toList();
    if (tokensA.length < 2 || tokensA.length != tokensB.length) {
      return false;
    }
    var diffCount = 0;
    for (var i = 0; i < tokensA.length; i++) {
      final ta = tokensA[i];
      final tb = tokensB[i];
      if (ta == tb) continue;
      if (!areTargetClusterSynonyms(ta, tb)) {
        return false;
      }
      diffCount++;
    }
    return diffCount > 0;
  }

  /// Checks if [normUser] exists in the loaded CEFR vocab bank for [courseId]
  /// with a Persian meaning that matches [sourceMeaningFa] (either directly or
  /// via the same core Persian meaning / curated Persian synonym cluster).
  static bool _matchesCourseVocabMeaning({
    required String normUser,
    required String normAccepted,
    required String courseId,
    required String sourceMeaningFa,
  }) {
    final entries = CefrVocabBankRepository.cachedEntriesForCourse(courseId);
    if (entries.isEmpty) return false;

    final cleanSourceFa = DistractorQualityFilter.stripParentheticals(sourceMeaningFa);
    final normSourceFa = DistractorQualityFilter.normalizePersianCore(cleanSourceFa);
    if (normSourceFa.isEmpty) return false;

    // Avoid false positives on full multi-word sentences (> 4 Persian words)
    final sourceWordCount = normSourceFa.split(' ').where((w) => w.isNotEmpty).length;
    if (sourceWordCount > 4) return false;

    // Also look up accepted entry's Persian meaning if available
    String? acceptedMeaningFa;
    final userMatchedEntries = <CefrVocabEntry>[];

    for (final entry in entries) {
      final nw = normalizeAnswer(entry.word);
      if (nw == normUser) {
        userMatchedEntries.add(entry);
      } else if (acceptedMeaningFa == null && nw == normAccepted) {
        acceptedMeaningFa = entry.meaningFa;
      }
    }

    if (userMatchedEntries.isEmpty) return false;

    for (final userEntry in userMatchedEntries) {
      final userCoreFa = DistractorQualityFilter.normalizePersianCore(
        DistractorQualityFilter.stripParentheticals(userEntry.meaningFa),
      );
      if (userCoreFa.isEmpty) continue;

      // Exact core Persian meaning match (e.g., `hi` -> `سلام (صمیمی)` -> core `سلام` == `سلام`)
      if (userCoreFa == normSourceFa) {
        return true;
      }

      // Check individual slash/comma-separated Persian glosses of both sides
      if (_shareExactPersianGloss(userEntry.meaningFa, sourceMeaningFa)) {
        return true;
      }

      // Check curated Persian synonym cluster match between short single-concept glosses
      if (DistractorQualityFilter.arePersianOptionsConflicting(
        userCoreFa,
        normSourceFa,
      )) {
        return true;
      }

      // Or matches accepted word's own vocab entry meaning
      if (acceptedMeaningFa != null &&
          _shareExactPersianGloss(userEntry.meaningFa, acceptedMeaningFa)) {
        return true;
      }
    }

    return false;
  }

  static bool _shareExactPersianGloss(String faA, String faB) {
    final partsA = _splitPersianGlosses(faA);
    final partsB = _splitPersianGlosses(faB);
    if (partsA.isEmpty || partsB.isEmpty) return false;
    return partsA.any(partsB.contains);
  }

  static Set<String> _splitPersianGlosses(String raw) {
    final stripped = DistractorQualityFilter.stripParentheticals(raw);
    final out = <String>{};
    final full = DistractorQualityFilter.normalizePersianCore(stripped);
    if (full.isNotEmpty) out.add(full);
    for (final piece in stripped.split(RegExp(r'\s*[/؛،,]\s*'))) {
      final norm = DistractorQualityFilter.normalizePersianCore(piece);
      if (norm.isNotEmpty) out.add(norm);
    }
    return out;
  }
}
