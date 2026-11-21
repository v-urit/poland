package com.example.data.curriculum

/**
 * Phonetic -> Vocalized Persian (با اِعراب کامل َ ِ ُ ّ) engines for Spanish, German, French, and Russian.
 * Uses language-authentic grapheme-to-phoneme rules + curated high-frequency exception lexicons.
 */
internal object EuropeanPronunciation {

    // =========================================================================
    // 1. SPANISH (es) — Highly phonemic Castellano / Neutral Latin American
    // =========================================================================
    private val esLexicon = mapOf(
        "hola" to "اُلا",
        "adiós" to "آدیُس",
        "sí" to "سی",
        "no" to "نُ",
        "por" to "پُر",
        "favor" to "فاوُر",
        "gracias" to "گراسیاس",
        "muchas" to "موچاس",
        "perdón" to "پِردُن",
        "disculpe" to "دیسکولپِه",
        "buenos" to "بوئِنُس",
        "buenas" to "بوئِناس",
        "días" to "دیاس",
        "tardes" to "تاردِس",
        "noches" to "نُچِس",
        "bienvenido" to "بیِنوِنیدُ",
        "bienvenida" to "بیِنوِنیدا",
        "cómo" to "کُمُ",
        "como" to "کُمُ",
        "estás" to "اِستاس",
        "está" to "اِستا",
        "estoy" to "اِستُی",
        "bien" to "بیِن",
        "muy" to "مویی",
        "qué" to "کِه",
        "que" to "کِه",
        "quién" to "کیِن",
        "y" to "ای",
        "tú" to "تو",
        "yo" to "یُ",
        "agua" to "آگوا",
        "café" to "کَفِه",
        "té" to "تِه",
        "pan" to "پان",
        "español" to "اِسپَنیُل",
        "mañana" to "مَنیانا",
        "hoy" to "اُی",
        "ayer" to "آیِر",
        "amigo" to "آمیگُ",
        "amiga" to "آمیگا",
        "familia" to "فَمیلیا",
        "ciudad" to "سیوداد",
        "tiempo" to "تیِمپُ",
        "aeropuerto" to "آئِرُپوئِرتُ",
        "ciudadanía" to "سیودادانیا"
    )

    fun transcribeSpanish(text: String): String =
        transcribeWordList(text) { word ->
            esLexicon[word] ?: transcribeSpanishWord(word)
        }

    private fun transcribeSpanishWord(w: String): String {
        val sb = StringBuilder()
        var i = 0
        val n = w.length
        while (i < n) {
            val rem = w.substring(i)
            val isStart = sb.isEmpty()
            when {
                rem.startsWith("ch") -> { sb.append("چ"); i += 2 }
                rem.startsWith("ll") -> { sb.append("ی"); i += 2 }
                rem.startsWith("rr") -> { sb.append("رّ"); i += 2 }
                rem.startsWith("qu") -> { sb.append("ک"); i += 2 }
                rem.startsWith("gü") -> { sb.append("گو"); i += 2 }
                rem.startsWith("gue") -> { sb.append("گِ"); i += 3 }
                rem.startsWith("gui") -> { sb.append("گی"); i += 3 }
                rem.startsWith("gué") -> { sb.append("گِ"); i += 3 }
                rem.startsWith("guí") -> { sb.append("گی"); i += 3 }
                rem.startsWith("ñ") -> { sb.append("نی"); i += 1 }
                else -> {
                    val ch = w[i]
                    val next = w.getOrNull(i + 1)
                    when (ch) {
                        'h' -> Unit // silent in Spanish
                        'a', 'á' -> sb.append(if (isStart) "آ" else "ا")
                        'e', 'é' -> sb.append(if (isStart) "اِ" else "ِ")
                        'i', 'í' -> sb.append(if (isStart) "ای" else "ی")
                        'o', 'ó' -> sb.append(if (isStart) "اُ" else "ُ")
                        'u', 'ú', 'ü' -> sb.append(if (isStart) "او" else "و")
                        'y' -> sb.append(if (n == 1) "ای" else "ی")
                        'b' -> sb.append("ب")
                        'v' -> sb.append("و")
                        'c' -> sb.append(if (next in listOf('e', 'é', 'i', 'í')) "س" else "ک")
                        'd' -> sb.append("د")
                        'f' -> sb.append("ف")
                        'g' -> sb.append(if (next in listOf('e', 'é', 'i', 'í')) "خ" else "گ")
                        'j' -> sb.append("خ")
                        'k' -> sb.append("ک")
                        'l' -> sb.append("ل")
                        'm' -> sb.append("م")
                        'n' -> sb.append("ن")
                        'p' -> sb.append("پ")
                        'r' -> sb.append("ر")
                        's' -> sb.append("س")
                        't' -> sb.append("ت")
                        'w' -> sb.append("و")
                        'x' -> sb.append("کس")
                        'z' -> sb.append("س")
                    }
                    i += 1
                }
            }
        }
        return finishPersianEndVowel(sb.toString())
    }

    // =========================================================================
    // 2. GERMAN (de) — Authentic Hochdeutsch phonetics
    // =========================================================================
    private val deLexicon = mapOf(
        "hallo" to "هالو",
        "tschüss" to "چوس",
        "auf" to "آوف",
        "wiedersehen" to "ویدِرزِهِن",
        "ja" to "یا",
        "nein" to "ناین",
        "bitte" to "بیتِّه",
        "danke" to "دانکِه",
        "entschuldigung" to "اِنتشولدیگونگ",
        "guten" to "گوتِن",
        "morgen" to "مُرگِن",
        "tag" to "تاگ",
        "abend" to "آبِند",
        "gute" to "گوتِه",
        "nacht" to "ناخت",
        "willkommen" to "ویلکُمِن",
        "wie" to "وی",
        "geht" to "گِت",
        "geht's" to "گِتس",
        "es" to "اِس",
        "dir" to "دیر",
        "ihnen" to "اینِن",
        "mir" to "میر",
        "gut" to "گوت",
        "sehr" to "زِر",
        "und" to "اوند",
        "ich" to "ایش",
        "du" to "دو",
        "er" to "اِر",
        "sie" to "زی",
        "wir" to "ویر",
        "ihr" to "ایر",
        "bin" to "بین",
        "bist" to "بیست",
        "ist" to "ایست",
        "sind" to "زیند",
        "habe" to "هابِه",
        "nicht" to "نیشت",
        "auch" to "آوخ",
        "wasser" to "واسِر",
        "kaffee" to "کافِه",
        "tee" to "تِه",
        "brot" to "برُت",
        "deutsch" to "دُیچ",
        "freund" to "فرُیند",
        "heute" to "هُیتِه",
        "gestern" to "گِستِرن",
        "rechnung" to "رِشنونگ",
        "flughafen" to "فلوگ‌هافِن",
        "bahnhof" to "بان‌هُف",
        "straße" to "شتراسِه",
        "universität" to "اونیوِرزیتِت",
        "vielleicht" to "فیلایشت",
        "natürlich" to "نَتورلیش",
        "verstehen" to "فِرشتِهِن",
        "sprechen" to "شپرِشِن",
        "möchte" to "مُشتِه"
    )

    fun transcribeGerman(text: String): String =
        transcribeWordList(text) { word ->
            deLexicon[word] ?: transcribeGermanWord(word)
        }

    private fun transcribeGermanWord(w: String): String {
        val sb = StringBuilder()
        var i = 0
        val n = w.length
        while (i < n) {
            val rem = w.substring(i)
            val isStart = sb.isEmpty()
            val prev = if (i > 0) w[i - 1] else null

            when {
                rem.startsWith("tsch") -> { sb.append("چ"); i += 4 }
                rem.startsWith("sch") -> { sb.append("ش"); i += 3 }
                rem.startsWith("chs") -> { sb.append("کس"); i += 3 }
                rem.startsWith("ch") -> {
                    val backVowel = prev in listOf('a', 'o', 'u')
                    sb.append(if (backVowel) "خ" else "ش")
                    i += 2
                }
                isStart && rem.startsWith("sp") -> { sb.append("شپ"); i += 2 }
                isStart && rem.startsWith("st") -> { sb.append("شت"); i += 2 }
                rem.startsWith("ck") -> { sb.append("ک"); i += 2 }
                rem.startsWith("tz") -> { sb.append("تس"); i += 2 }
                rem.startsWith("pf") -> { sb.append("پف"); i += 2 }
                rem.startsWith("ph") -> { sb.append("ف"); i += 2 }
                rem.startsWith("qu") -> { sb.append("کو"); i += 2 }
                rem.startsWith("eu") || rem.startsWith("äu") -> {
                    sb.append(if (isStart) "اُی" else "ُی"); i += 2
                }
                rem.startsWith("ei") || rem.startsWith("ai") -> {
                    sb.append(if (isStart) "آی" else "ای"); i += 2
                }
                rem.startsWith("ie") -> {
                    sb.append(if (isStart) "ای" else "ی"); i += 2
                }
                rem.startsWith("au") -> {
                    sb.append(if (isStart) "آو" else "او"); i += 2
                }
                rem.startsWith("ee") -> {
                    sb.append(if (isStart) "اِ" else "ِ"); i += 2
                }
                rem.startsWith("aa") -> {
                    sb.append(if (isStart) "آ" else "ا"); i += 2
                }
                rem.startsWith("oo") -> {
                    sb.append(if (isStart) "اُ" else "ُ"); i += 2
                }
                rem.startsWith("tion") -> {
                    sb.append("تسیُن"); i += 4
                }
                rem.length >= 2 && rem[0] == rem[1] && rem[0] !in "aeiouäöü" -> {
                    sb.append(germanConsonant(rem[0], rem.getOrNull(2), prev))
                    i += 2
                }
                else -> {
                    val ch = w[i]
                    val next = w.getOrNull(i + 1)
                    when (ch) {
                        'a' -> sb.append(if (isStart) "آ" else "ا")
                        'ä' -> sb.append(if (isStart) "اِ" else "ِ")
                        'e' -> sb.append(if (isStart) "اِ" else "ِ")
                        'i' -> sb.append(if (isStart) "ای" else "ی")
                        'o', 'ö' -> sb.append(if (isStart) "اُ" else "ُ")
                        'u', 'ü' -> sb.append(if (isStart) "او" else "و")
                        'y' -> sb.append(if (isStart) "ای" else "ی")
                        'ß' -> sb.append("س")
                        'h' -> {
                            // h is silent lengthening after a vowel unless starting a root
                            if (isStart || prev !in listOf('a', 'e', 'i', 'o', 'u', 'ä', 'ö', 'ü')) {
                                sb.append("ه")
                            }
                        }
                        else -> sb.append(germanConsonant(ch, next, prev))
                    }
                    i += 1
                }
            }
        }
        return finishPersianEndVowel(sb.toString())
    }

    private fun germanConsonant(ch: Char, next: Char?, prev: Char?): String = when (ch) {
        'b' -> "ب"
        'c' -> if (next in listOf('e', 'i', 'ä', 'ö')) "تس" else "ک"
        'd' -> "د"
        'f' -> "ف"
        'g' -> "گ"
        'j' -> "ی"
        'k' -> "ک"
        'l' -> "ل"
        'm' -> "م"
        'n' -> "ن"
        'p' -> "پ"
        'q' -> "ک"
        'r' -> "ر"
        's' -> if (next in listOf('a', 'e', 'i', 'o', 'u', 'ä', 'ö', 'ü') && prev == null) "ز" else "س"
        't' -> "ت"
        'v' -> "ف"
        'w' -> "و"
        'x' -> "کس"
        'z' -> "تس"
        else -> ""
    }

    // =========================================================================
    // 3. FRENCH (fr) — Authentic Parisian French with silent finals & nasals
    // =========================================================================
    private val frLexicon = mapOf(
        "bonjour" to "بُنژور",
        "bonsoir" to "بُنسوآر",
        "bonne" to "بُن",
        "bon" to "بُن",
        "nuit" to "نویی",
        "salut" to "سَلو",
        "au" to "اُ",
        "aux" to "اُ",
        "revoir" to "رُووآر",
        "oui" to "وی",
        "non" to "نُن",
        "merci" to "مِرسی",
        "beaucoup" to "بُکو",
        "pardon" to "پَردُن",
        "désolé" to "دِزُلِه",
        "désolée" to "دِزُلِه",
        "excusez-moi" to "اِکسکوزِه موآ",
        "excusez" to "اِکسکوزِه",
        "s'il" to "سیل",
        "vous" to "وو",
        "plaît" to "پلِه",
        "plait" to "پلِه",
        "bienvenue" to "بیَنوِنو",
        "comment" to "کُمآن",
        "allez-vous" to "آلِه وو",
        "allez" to "آلِه",
        "ça" to "سا",
        "va" to "وا",
        "très" to "ترِه",
        "bien" to "بیَن",
        "et" to "اِ",
        "toi" to "توآ",
        "moi" to "موآ",
        "je" to "ژُ",
        "j'ai" to "ژِ",
        "tu" to "تو",
        "il" to "ایل",
        "elle" to "اِل",
        "on" to "اُن",
        "nous" to "نو",
        "ils" to "ایل",
        "elles" to "اِل",
        "suis" to "سویی",
        "es" to "اِ",
        "est" to "اِ",
        "sommes" to "سُم",
        "êtes" to "اِت",
        "sont" to "سُن",
        "ai" to "اِ",
        "as" to "آ",
        "a" to "آ",
        "avons" to "آوُن",
        "avez" to "آوِه",
        "ont" to "اُن",
        "un" to "اَن",
        "une" to "اون",
        "le" to "لُ",
        "la" to "لا",
        "les" to "لِ",
        "des" to "دِ",
        "du" to "دو",
        "de" to "دُ",
        "dans" to "دآن",
        "en" to "آن",
        "avec" to "آوِک",
        "pour" to "پور",
        "sans" to "سآن",
        "sur" to "سور",
        "sous" to "سو",
        "mais" to "مِه",
        "ou" to "او",
        "où" to "او",
        "qui" to "کی",
        "que" to "کُ",
        "quoi" to "کوآ",
        "pourquoi" to "پورکوآ",
        "quand" to "کآن",
        "combien" to "کُمبیَن",
        "pas" to "پا",
        "ne" to "نُ",
        "plus" to "پلو",
        "tout" to "تو",
        "tous" to "توس",
        "toute" to "توت",
        "eau" to "اُ",
        "l'eau" to "لُ",
        "café" to "کَفِه",
        "thé" to "تِه",
        "pain" to "پَن",
        "vin" to "وَن",
        "lait" to "لِه",
        "fromage" to "فرُماژ",
        "croissant" to "کروآسآن",
        "restaurant" to "رِستُرآن",
        "addition" to "آدیسیُن",
        "l'addition" to "لَدیسیُن",
        "monsieur" to "مُسیو",
        "madame" to "مَدام",
        "ami" to "آمی",
        "amie" to "آمی",
        "famille" to "فَمی",
        "maison" to "مِزُن",
        "ville" to "ویل",
        "pays" to "پِیی",
        "français" to "فرانسِه",
        "française" to "فرانسِز",
        "france" to "فرآنس",
        "paris" to "پَری",
        "aujourd'hui" to "اُژوردویی",
        "demain" to "دُمَن",
        "hier" to "ایِر",
        "maintenant" to "مَنتِنآن",
        "toujours" to "توژور",
        "jamais" to "ژَمِه",
        "beaucoup" to "بُکو",
        "peu" to "پُ",
        "voudrais" to "وودرِه",
        "veux" to "وُ",
        "peux" to "پُ",
        "faut" to "فُ",
        "temps" to "تآن",
        "travail" to "ترَوآی",
        "voyage" to "ووآیاژ",
        "billet" to "بی‌یِه",
        "passeport" to "پَسپُر",
        "aéroport" to "آئِرُپُر",
        "hôtel" to "اُتِل",
        "l'hôtel" to "لُتِل",
        "train" to "ترَن",
        "gare" to "گار",
        "rue" to "رو",
        "gauche" to "گُش",
        "droite" to "دروآت",
        "heure" to "اُر",
        "l'heure" to "لُر",
        "année" to "آنِه",
        "jour" to "ژور",
        "semaine" to "سُمِن",
        "mois" to "موآ",
        "c'est" to "سِه",
        "qu'est-ce" to "کِس",
        "d'accord" to "دَکُر",
        "s'il" to "سیل",
        "n'est" to "نِه",
        "l'ami" to "لَمی",
        "j'aime" to "ژِم",
        "j'habite" to "ژَبیت",
        "m'appelle" to "مَپِل"
    )

    fun transcribeFrench(text: String): String =
        transcribeWordList(text) { word ->
            val norm = word.replace('’', '\'')
            frLexicon[norm] ?: run {
                // Handle elided prefixes like l', d', j', m', t', s', n', c', qu'
                val apo = norm.indexOf('\'')
                if (apo in 1..2 && apo < norm.length - 1) {
                    val pfx = norm.substring(0, apo)
                    val rest = norm.substring(apo + 1)
                    val pfxFa = when (pfx) {
                        "l" -> "ل"; "d" -> "د"; "j" -> "ژ"; "m" -> "م"
                        "t" -> "ت"; "s" -> "س"; "n" -> "ن"; "c" -> "س"; "qu" -> "ک"
                        else -> ""
                    }
                    val restFa = frLexicon[rest] ?: transcribeFrenchWord(rest)
                    val cleanRest = restFa.removePrefix("آ").removePrefix("ا")
                    val joined = if (restFa.startsWith("آ")) pfxFa + "ا" + cleanRest
                    else if (restFa.startsWith("اِ")) pfxFa + "ِ" + restFa.drop(2)
                    else if (restFa.startsWith("اُ")) pfxFa + "ُ" + restFa.drop(2)
                    else if (restFa.startsWith("ای")) pfxFa + "ی" + restFa.drop(2)
                    else if (restFa.startsWith("او")) pfxFa + "و" + restFa.drop(2)
                    else pfxFa + restFa
                    joined
                } else {
                    transcribeFrenchWord(norm)
                }
            }
        }

    private fun transcribeFrenchWord(raw: String): String {
        val w = raw.filter { it.isLetter() }
        if (w.isEmpty()) return ""
        val sb = StringBuilder()

        // Strip common silent French endings when word length >= 3
        val endLimit = when {
            w.length >= 4 && w.endsWith("ent") -> w.length - 3
            w.length >= 3 && w.endsWith("es") && !w.endsWith("les") && !w.endsWith("des") -> w.length - 2
            w.length >= 3 && w.endsWith("e") -> w.length - 1
            w.length >= 3 && w.last() in listOf('s', 't', 'd', 'p', 'x', 'z') && !w.endsWith("st") -> w.length - 1
            else -> w.length
        }

        var i = 0
        while (i < endLimit) {
            val rem = w.substring(i, endLimit)
            val isStart = sb.isEmpty()
            val nextAfter = { len: Int -> w.getOrNull(i + len) }

            when {
                rem.startsWith("eau") -> { sb.append(if (isStart) "اُ" else "ُ"); i += 3 }
                rem.startsWith("tion") -> { sb.append("سیُن"); i += 4 }
                rem.startsWith("sion") -> { sb.append("زیُن"); i += 4 }
                rem.startsWith("ille") -> { sb.append("ی"); i += 4 }
                rem.startsWith("ill") && i > 0 -> { sb.append("ی"); i += 3 }
                rem.startsWith("ch") -> { sb.append("ش"); i += 2 }
                rem.startsWith("ph") -> { sb.append("ف"); i += 2 }
                rem.startsWith("gn") -> { sb.append("نی"); i += 2 }
                rem.startsWith("qu") -> { sb.append("ک"); i += 2 }
                rem.startsWith("gu") && nextAfter(2) in listOf('e', 'i', 'é', 'è') -> { sb.append("گ"); i += 2 }
                rem.startsWith("ou") || rem.startsWith("où") -> { sb.append(if (isStart) "او" else "و"); i += 2 }
                rem.startsWith("oi") -> { sb.append("وآ"); i += 2 }
                rem.startsWith("au") -> { sb.append(if (isStart) "اُ" else "ُ"); i += 2 }
                rem.startsWith("eu") || rem.startsWith("œu") -> { sb.append(if (isStart) "اُ" else "ُ"); i += 2 }
                rem.startsWith("ai") || rem.startsWith("ei") -> { sb.append(if (isStart) "اِ" else "ِ"); i += 2 }
                rem == "er" && i > 0 -> { sb.append("ِه"); i += 2 }
                // Nasal vowels (when NOT followed by vowel or same nasal)
                (rem.startsWith("an") || rem.startsWith("am") || rem.startsWith("en") || rem.startsWith("em")) &&
                    nextAfter(2) !in listOf('a', 'e', 'i', 'o', 'u', 'é', 'è', 'n', 'm') -> {
                    sb.append(if (isStart) "آن" else "ان"); i += 2
                }
                (rem.startsWith("on") || rem.startsWith("om")) &&
                    nextAfter(2) !in listOf('a', 'e', 'i', 'o', 'u', 'é', 'è', 'n', 'm') -> {
                    sb.append(if (isStart) "اُن" else "ُن"); i += 2
                }
                (rem.startsWith("in") || rem.startsWith("im") || rem.startsWith("yn") || rem.startsWith("un")) &&
                    nextAfter(2) !in listOf('a', 'e', 'i', 'o', 'u', 'é', 'è', 'n', 'm') -> {
                    sb.append(if (isStart) "اَن" else "َن"); i += 2
                }
                rem.length >= 2 && rem[0] == rem[1] && rem[0] !in "aeiouéèê" -> {
                    sb.append(frenchConsonant(rem[0], rem.getOrNull(2), if (i > 0) w[i - 1] else null))
                    i += 2
                }
                else -> {
                    val ch = w[i]
                    val next = w.getOrNull(i + 1)
                    val prev = if (i > 0) w[i - 1] else null
                    when (ch) {
                        'h' -> Unit // silent in French
                        'a', 'à', 'â' -> sb.append(if (isStart) "آ" else "ا")
                        'é', 'è', 'ê', 'ë' -> sb.append(if (isStart) "اِ" else "ِ")
                        'e' -> sb.append(if (isStart) "اِ" else "ُ")
                        'i', 'î', 'ï', 'y' -> sb.append(if (isStart) "ای" else "ی")
                        'o', 'ô' -> sb.append(if (isStart) "اُ" else "ُ")
                        'u', 'ù', 'û' -> sb.append(if (isStart) "او" else "و")
                        'œ' -> sb.append(if (isStart) "اُ" else "ُ")
                        'ç' -> sb.append("س")
                        else -> sb.append(frenchConsonant(ch, next, prev))
                    }
                    i += 1
                }
            }
        }
        return finishPersianEndVowel(sb.toString())
    }

    private fun frenchConsonant(ch: Char, next: Char?, prev: Char?): String = when (ch) {
        'b' -> "ب"
        'c' -> if (next in listOf('e', 'i', 'y', 'é', 'è', 'ê')) "س" else "ک"
        'd' -> "د"
        'f' -> "ف"
        'g' -> if (next in listOf('e', 'i', 'y', 'é', 'è', 'ê')) "ژ" else "گ"
        'j' -> "ژ"
        'k' -> "ک"
        'l' -> "ل"
        'm' -> "م"
        'n' -> "ن"
        'p' -> "پ"
        'q' -> "ک"
        'r' -> "ر"
        's' -> {
            val vowels = "aeiouyéèêàôù"
            if (prev != null && next != null && prev in vowels && next in vowels) "ز" else "س"
        }
        't' -> "ت"
        'v' -> "و"
        'w' -> "و"
        'x' -> "کس"
        'z' -> "ز"
        else -> ""
    }

    // =========================================================================
    // 4. RUSSIAN (ru) — Authentic Cyrillic phonetics with vowel reduction
    // =========================================================================
    private val ruLexicon = mapOf(
        "привет" to "پریویِت",
        "здравствуйте" to "زدراستوویتِه",
        "пока" to "پَکا",
        "до" to "دَ",
        "свидания" to "اسویدانیا",
        "да" to "دا",
        "нет" to "نیِت",
        "пожалуйста" to "پاژالویستا",
        "спасибо" to "اسپاسیبُ",
        "большое" to "بَلشُیِه",
        "извините" to "ایزوینیتِه",
        "простите" to "پرَستیتِه",
        "доброе" to "دُبرُیِه",
        "утро" to "اوترُ",
        "добрый" to "دُبری",
        "день" to "دِن",
        "вечер" to "وِچِر",
        "спокойной" to "اسپَکُینُی",
        "ночи" to "نُچی",
        "добро" to "دَبرُ",
        "пожаловать" to "پَژالُوات",
        "как" to "کاک",
        "дела" to "دِلا",
        "хорошо" to "خَراشُ",
        "отлично" to "اَتلیچنُ",
        "меня" to "مِنیا",
        "зовут" to "زاووت",
        "я" to "یا",
        "ты" to "تی",
        "он" to "اُن",
        "она" to "آنا",
        "мы" to "می",
        "вы" to "وی",
        "они" to "آنی",
        "что" to "شتُ",
        "кто" to "کتُ",
        "где" to "گدِه",
        "когда" to "کَگدا",
        "почему" to "پَچِمو",
        "сколько" to "اسکُلکُ",
        "его" to "یِوُ",
        "её" to "یِیُ",
        "сегодня" to "سِوُدنیا",
        "завтра" to "زافترا",
        "вчера" to "وچِرا",
        "сейчас" to "سِیچاس",
        "конечно" to "کانِشنُ",
        "вода" to "وادا",
        "кофе" to "کُفِه",
        "чай" to "چای",
        "хлеб" to "خلِب",
        "друг" to "دروگ",
        "семья" to "سِمیا",
        "студент" to "استودِنت",
        "россия" to "رَسییا",
        "москва" to "مَسکوا",
        "иран" to "ایران",
        "русский" to "روسکی",
        "язык" to "یَزیک",
        "понимаю" to "پَنیمایو",
        "говорю" to "گَوَریو",
        "хочу" to "خَچو",
        "можно" to "مُژنُ",
        "счёт" to "شچُت",
        "вкусный" to "فکوسنی",
        "вкусно" to "فکوسنُ",
        "очень" to "اُچِن",
        "аэропорт" to "آئِرَپُرت",
        "вокзал" to "وَکزال",
        "билет" to "بیلِت",
        "паспорт" to "پاسپُرت",
        "гостиница" to "گَستینیتسا",
        "отель" to "اَتِل",
        "работа" to "رَبُتا",
        "время" to "ورِمیا"
    )

    fun transcribeRussian(text: String): String =
        transcribeWordList(text) { word ->
            ruLexicon[word] ?: transcribeRussianWord(word)
        }

    private fun transcribeRussianWord(w: String): String {
        val sb = StringBuilder()
        var i = 0
        val n = w.length
        while (i < n) {
            val ch = w[i]
            val isStart = sb.isEmpty()
            val prev = if (i > 0) w[i - 1] else null
            val afterVowelOrSign = prev == null || prev in "аеёиоуыэюяьъ"

            // Common Russian genitive ending -ого / -его pronounced -ово / -ево
            if (i == n - 3 && (w.endsWith("ого") || w.endsWith("его"))) {
                sb.append(if (ch == 'о') "ُوُ" else "ِوُ")
                break
            }

            when (ch) {
                'а' -> sb.append(if (isStart) "آ" else "ا")
                'б' -> sb.append("ب")
                'в' -> sb.append("و")
                'г' -> sb.append("گ")
                'д' -> sb.append("د")
                'е' -> sb.append(if (afterVowelOrSign) "یِ" else "ِ")
                'ё' -> sb.append(if (afterVowelOrSign) "یُ" else "یُ")
                'ж' -> sb.append("ژ")
                'з' -> sb.append("ز")
                'и' -> sb.append(if (isStart) "ای" else "ی")
                'й' -> sb.append("ی")
                'к' -> sb.append("ک")
                'л' -> sb.append("ل")
                'м' -> sb.append("م")
                'н' -> sb.append("ن")
                'о' -> sb.append(if (isStart) "اُ" else "ُ")
                'п' -> sb.append("پ")
                'р' -> sb.append("ر")
                'с' -> sb.append("س")
                'т' -> sb.append("ت")
                'у' -> sb.append(if (isStart) "او" else "و")
                'ф' -> sb.append("ف")
                'х' -> sb.append("خ")
                'ц' -> sb.append("تس")
                'ч' -> sb.append("چ")
                'ш' -> sb.append("ش")
                'щ' -> sb.append("شچ")
                'ы' -> sb.append(if (isStart) "ای" else "ی")
                'э' -> sb.append(if (isStart) "اِ" else "ِ")
                'ю' -> sb.append("یو")
                'я' -> sb.append("یا")
                'ь', 'ъ' -> Unit // Soft/hard sign handled via afterVowelOrSign for next vowel
            }
            i += 1
        }
        return finishPersianEndVowel(sb.toString())
    }

    // =========================================================================
    // Shared Helpers
    // =========================================================================
    private fun transcribeWordList(text: String, wordMapper: (String) -> String): String {
        val tokens = text.split(Regex("\\s+")).filter { it.isNotBlank() }
        return tokens.joinToString(" ") { token ->
            if (token.contains("___")) return@joinToString "..."
            val lead = token.takeWhile { !it.isLetterOrDigit() && it != '\'' && it != '’' }
            val trail = token.takeLastWhile { !it.isLetterOrDigit() && it != '\'' && it != '’' }
            val core = token.removePrefix(lead).removeSuffix(trail)
            if (core.isEmpty()) return@joinToString mapPunct(token)
            if (core.all { it.isDigit() }) return@joinToString mapPunct(lead) + core + mapPunct(trail)

            val mappedCore = if (core.contains('-')) {
                val whole = wordMapper(core.lowercase())
                if (whole.isNotBlank() && !whole.any { it in 'a'..'z' || it in 'а'..'я' }) {
                    whole
                } else {
                    core.split('-').filter { it.isNotEmpty() }.joinToString(" ") { wordMapper(it.lowercase()) }
                }
            } else {
                wordMapper(core.lowercase())
            }
            mapPunct(lead) + mappedCore + mapPunct(trail)
        }
    }

    private fun finishPersianEndVowel(s: String): String = when {
        s.endsWith("ِ") -> s + "ه"
        s.endsWith("َ") -> s + "ه"
        else -> s
    }

    private fun mapPunct(p: String): String = p
        .replace('?', '؟')
        .replace(',', '،')
        .replace("¿", "")
        .replace("¡", "")
}
