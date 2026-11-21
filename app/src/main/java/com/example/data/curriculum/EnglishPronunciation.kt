package com.example.data.curriculum

/**
 * High-accuracy English -> Vocalized Persian (با اِعراب کامل) phonetic engine.
 * Combines an extensive curated lexicon of A1-C2 high-frequency & irregular English words
 * with morphological stem handling and an English grapheme-to-phoneme fallback engine.
 */
internal object EnglishPronunciation {

    private val exactLexicon: Map<String, String> = mapOf(
        // Greetings, basics & high-frequency A1
        "hi" to "های",
        "hello" to "هِلو",
        "hey" to "هِی",
        "bye" to "بای",
        "goodbye" to "گودبای",
        "yes" to "یِس",
        "yeah" to "یِه",
        "no" to "نُو",
        "not" to "نات",
        "please" to "پلیز",
        "thanks" to "ثَنکس",
        "thank" to "ثَنک",
        "sorry" to "ساری",
        "excuse" to "اِکسکیوز",
        "pardon" to "پاردِن",
        "welcome" to "وِلکام",
        "good" to "گود",
        "morning" to "مُرنینگ",
        "afternoon" to "اَفتِرنون",
        "evening" to "ایونینگ",
        "night" to "نایت",
        "day" to "دِی",
        "today" to "تودِی",
        "tomorrow" to "تومارُو",
        "yesterday" to "یِستِردِی",
        "now" to "ناو",
        "later" to "لِیتِر",
        "soon" to "سون",
        "fine" to "فاین",
        "ok" to "اُکِی",
        "okay" to "اُکِی",
        "great" to "گرِیت",
        "nice" to "نایس",
        "well" to "وِل",
        "very" to "وِری",
        "really" to "ریِلی",
        "so" to "سُو",
        "too" to "تو",
        "also" to "آلسُو",
        "and" to "اَند",
        "or" to "اُر",
        "but" to "بات",
        "because" to "بیکاز",
        "if" to "ایف",
        "when" to "وِن",
        "where" to "وِر",
        "what" to "وات",
        "who" to "هو",
        "whom" to "هوم",
        "whose" to "هوز",
        "why" to "وای",
        "how" to "هاو",
        "which" to "ویچ",
        "that" to "ذَت",
        "this" to "ذیس",
        "these" to "ذیز",
        "those" to "ذوز",
        "there" to "ذِر",
        "here" to "هیر",
        "the" to "ذِ",
        "a" to "اِ",
        "an" to "اَن",

        // Pronouns & contractions
        "i" to "آی",
        "me" to "می",
        "my" to "مای",
        "mine" to "ماین",
        "myself" to "مای‌سِلف",
        "you" to "یو",
        "your" to "یور",
        "yours" to "یورز",
        "yourself" to "یور‌سِلف",
        "he" to "هی",
        "him" to "هیم",
        "his" to "هیز",
        "himself" to "هیم‌سِلف",
        "she" to "شی",
        "her" to "هِر",
        "hers" to "هِرز",
        "herself" to "هِر‌سِلف",
        "it" to "ایت",
        "its" to "ایتس",
        "itself" to "ایت‌سِلف",
        "we" to "وی",
        "us" to "آس",
        "our" to "آوِر",
        "ours" to "آوِرز",
        "ourselves" to "آوِرسِلوْز",
        "they" to "ذِی",
        "them" to "ذِم",
        "their" to "ذِر",
        "theirs" to "ذِرز",
        "themselves" to "ذِمسِلوْز",
        "i'm" to "آیم",
        "im" to "آیم",
        "you're" to "یور",
        "he's" to "هیز",
        "she's" to "شیز",
        "it's" to "ایتس",
        "we're" to "ویر",
        "they're" to "ذِر",
        "i've" to "آیو",
        "you've" to "یوو",
        "we've" to "ویو",
        "they've" to "ذِیو",
        "i'll" to "آیل",
        "you'll" to "یول",
        "he'll" to "هیل",
        "she'll" to "شیل",
        "we'll" to "ویل",
        "they'll" to "ذِیل",
        "i'd" to "آید",
        "you'd" to "یود",
        "he'd" to "هید",
        "she'd" to "شید",
        "we'd" to "وید",
        "they'd" to "ذِید",
        "don't" to "دُنت",
        "doesn't" to "دازِنت",
        "didn't" to "دیدِنت",
        "isn't" to "ایزِنت",
        "aren't" to "آرِنت",
        "wasn't" to "وازِنت",
        "weren't" to "وِرِنت",
        "can't" to "کَنت",
        "cannot" to "کَنات",
        "won't" to "وُنت",
        "wouldn't" to "وودِنت",
        "couldn't" to "کودِنت",
        "shouldn't" to "شودِنت",
        "haven't" to "هَوِنت",
        "hasn't" to "هَزِنت",
        "hadn't" to "هَدِنت",
        "mustn't" to "ماسِنت",
        "let's" to "لِتس",
        "what's" to "واتس",
        "that's" to "ذَتس",
        "there's" to "ذِرز",
        "here's" to "هیرز",
        "who's" to "هوز",
        "where's" to "وِرز",

        // Core verbs & auxiliaries
        "am" to "اَم",
        "is" to "ایز",
        "are" to "آر",
        "was" to "واز",
        "were" to "وِر",
        "be" to "بی",
        "been" to "بین",
        "being" to "بی‌یینگ",
        "have" to "هَو",
        "has" to "هَز",
        "had" to "هَد",
        "having" to "هَوینگ",
        "do" to "دو",
        "does" to "داز",
        "did" to "دید",
        "done" to "دان",
        "doing" to "دویینگ",
        "can" to "کَن",
        "could" to "کود",
        "will" to "ویل",
        "would" to "وود",
        "shall" to "شَل",
        "should" to "شود",
        "may" to "مِی",
        "might" to "مایت",
        "must" to "ماست",
        "go" to "گُو",
        "goes" to "گُز",
        "went" to "وِنت",
        "gone" to "گان",
        "going" to "گُیینگ",
        "come" to "کام",
        "came" to "کِیم",
        "coming" to "کامینگ",
        "see" to "سی",
        "saw" to "سا",
        "seen" to "سین",
        "look" to "لوک",
        "watch" to "واچ",
        "know" to "نُو",
        "knew" to "نیو",
        "known" to "نُون",
        "think" to "ثینک",
        "thought" to "ثات",
        "want" to "وانت",
        "need" to "نید",
        "like" to "لایک",
        "love" to "لاو",
        "hate" to "هِیت",
        "make" to "مِیک",
        "made" to "مِید",
        "take" to "تِیک",
        "took" to "توک",
        "taken" to "تِیکِن",
        "give" to "گیو",
        "gave" to "گِیو",
        "given" to "گیوِن",
        "get" to "گِت",
        "got" to "گات",
        "gotten" to "گاتِن",
        "say" to "سِی",
        "says" to "سِز",
        "said" to "سِد",
        "tell" to "تِل",
        "told" to "تُلد",
        "speak" to "اسپیک",
        "spoke" to "اسپُک",
        "spoken" to "اسپُکِن",
        "talk" to "تاک",
        "ask" to "اَسک",
        "answer" to "اَنسِر",
        "listen" to "لیسِن",
        "hear" to "هیر",
        "heard" to "هِرد",
        "read" to "رید",
        "write" to "رایت",
        "wrote" to "رُت",
        "written" to "ریتِن",
        "learn" to "لِرن",
        "study" to "استادی",
        "teach" to "تیچ",
        "taught" to "تات",
        "understand" to "آندِرستَند",
        "understood" to "آندِرستود",
        "remember" to "ریمِمبِر",
        "forget" to "فُرگِت",
        "forgot" to "فُرگات",
        "work" to "وُرک",
        "live" to "لیو",
        "stay" to "استِی",
        "play" to "پلِی",
        "eat" to "ایت",
        "ate" to "اِیت",
        "eaten" to "ایتِن",
        "drink" to "درینک",
        "drank" to "درَنک",
        "sleep" to "اسلیپ",
        "slept" to "سلِپت",
        "wake" to "وِیک",
        "walk" to "واک",
        "run" to "ران",
        "ran" to "رَن",
        "drive" to "درایو",
        "drove" to "درُو",
        "fly" to "فلای",
        "flew" to "فلو",
        "buy" to "بای",
        "bought" to "بات",
        "pay" to "پِی",
        "paid" to "پِید",
        "sell" to "سِل",
        "sold" to "سُلد",
        "bring" to "برینگ",
        "brought" to "برات",
        "send" to "سِند",
        "sent" to "سِنت",
        "meet" to "میت",
        "met" to "مِت",
        "wait" to "وِیت",
        "help" to "هِلپ",
        "try" to "ترای",
        "use" to "یوز",
        "used" to "یوزد",
        "find" to "فایند",
        "found" to "فاوند",
        "keep" to "کیپ",
        "kept" to "کِپت",
        "leave" to "لیو",
        "left" to "لِفت",
        "feel" to "فیل",
        "felt" to "فِلت",
        "become" to "بیکام",
        "became" to "بیکِیم",
        "begin" to "بیگین",
        "began" to "بیگَن",
        "start" to "استارت",
        "stop" to "استاپ",
        "finish" to "فینیش",
        "open" to "اُپِن",
        "close" to "کلُز",
        "call" to "کال",
        "show" to "شُو",
        "turn" to "تِرن",
        "move" to "موو",
        "put" to "پوت",
        "set" to "سِت",
        "sit" to "سیت",
        "sat" to "سَت",
        "stand" to "استَند",
        "stood" to "استود",
        "hold" to "هُلد",
        "held" to "هِلد",
        "break" to "برِیک",
        "broke" to "برُک",
        "broken" to "برُکِن",
        "choose" to "چوز",
        "chose" to "چُز",
        "chosen" to "چُزِن",
        "build" to "بیلد",
        "built" to "بیلت",
        "spend" to "اسپِند",
        "spent" to "اسپِنت",
        "grow" to "گرُو",
        "grew" to "گرو",
        "win" to "وین",
        "won" to "وان",
        "lose" to "لوز",
        "lost" to "لاست",
        "wear" to "وِر",
        "wore" to "وُر",
        "cut" to "کات",
        "fall" to "فال",
        "fell" to "فِل",
        "catch" to "کَچ",
        "caught" to "کات",
        "laugh" to "لَف",
        "smile" to "اسمایل",
        "cry" to "کرای",
        "cook" to "کوک",
        "clean" to "کلین",
        "wash" to "واش",
        "travel" to "ترَوِل",
        "visit" to "ویزیت",
        "arrive" to "اَرایو",
        "depart" to "دیپارت",
        "book" to "بوک",
        "order" to "اُردِر",
        "check" to "چِک",
        "change" to "چِینج",
        "choose" to "چوز",
        "decide" to "دیساید",
        "agree" to "اَگری",
        "believe" to "بیلیو",
        "hope" to "هُپ",
        "wish" to "ویش",
        "mean" to "مین",
        "meant" to "مِنت",
        "seem" to "سیم",
        "follow" to "فالُو",
        "create" to "کری‌یِیت",
        "develop" to "دیوِلِپ",
        "improve" to "ایمپروو",
        "achieve" to "اَچیو",
        "explain" to "اِکسپلِین",
        "describe" to "دیسکرایب",
        "discuss" to "دیسکاس",
        "suggest" to "سَجِست",
        "recommend" to "رِکَمِند",
        "prepare" to "پریپِر",
        "practice" to "پرَکتیس",
        "continue" to "کَنتینیو",
        "include" to "اینکلود",
        "require" to "ریکوایِر",
        "provide" to "پرُواید",
        "support" to "سَپُرت",
        "manage" to "مَنیج",
        "solve" to "سالو",
        "reduce" to "ریدیوس",
        "increase" to "اینکریس",
        "compare" to "کَمپِر",
        "consider" to "کَنسیدِر",
        "analyze" to "اَنَلایز",
        "evaluate" to "ایوَلیوئِیت",
        "negotiate" to "نیگُشی‌یِیت",
        "implement" to "ایمپلِمِنت",
        "demonstrate" to "دِمِنسترِیت",
        "emphasize" to "اِمفِسایز",
        "acknowledge" to "اَکنالِج",
        "establish" to "اِستَبلیش",
        "maintain" to "مِینتِین",
        "ensure" to "اینشور",
        "pursue" to "پِرسو",

        // Prepositions, adverbs & connectors
        "in" to "این",
        "on" to "آن",
        "at" to "اَت",
        "to" to "تو",
        "for" to "فُر",
        "from" to "فرام",
        "with" to "ویذ",
        "without" to "ویذاوت",
        "by" to "بای",
        "of" to "آو",
        "off" to "آف",
        "out" to "آوت",
        "up" to "آپ",
        "down" to "داون",
        "into" to "اینتو",
        "onto" to "آنتو",
        "over" to "اُوِر",
        "under" to "آندِر",
        "about" to "اَباوت",
        "above" to "اَباو",
        "below" to "بیلُو",
        "between" to "بیتوین",
        "among" to "اَمانگ",
        "through" to "ثرو",
        "throughout" to "ثرواوت",
        "during" to "دیورینگ",
        "before" to "بیفُر",
        "after" to "اَفتِر",
        "since" to "سینس",
        "until" to "آنتیل",
        "while" to "وایل",
        "around" to "اَراوند",
        "near" to "نیر",
        "far" to "فار",
        "next" to "نِکست",
        "behind" to "بیهایند",
        "front" to "فرانت",
        "across" to "اَکراس",
        "along" to "اَلانگ",
        "against" to "اَگِنست",
        "towards" to "تُوُردز",
        "toward" to "تُوُرد",
        "though" to "ذو",
        "although" to "آلذو",
        "however" to "هاوِوِر",
        "therefore" to "ذِرفُر",
        "moreover" to "مُرُووِر",
        "furthermore" to "فِردِرمُر",
        "meanwhile" to "مینوایل",
        "otherwise" to "آذِروایز",
        "instead" to "اینستِد",
        "despite" to "دیسپایت",
        "unless" to "آنلِس",
        "whether" to "وِذِر",
        "already" to "آلرِدی",
        "always" to "آلوِیز",
        "often" to "آفِن",
        "usually" to "یوژوالی",
        "sometimes" to "سامتایمز",
        "never" to "نِوِر",
        "ever" to "اِوِر",
        "still" to "استیل",
        "yet" to "یِت",
        "just" to "جاست",
        "only" to "اُنلی",
        "even" to "ایوِن",
        "again" to "اَگِن",
        "almost" to "آلمُست",
        "enough" to "ایناف",
        "quite" to "کوایت",
        "rather" to "راذِر",
        "perhaps" to "پِرهَپس",
        "maybe" to "مِیبی",
        "probably" to "پرابِبلی",
        "certainly" to "سِرتِنلی",
        "definitely" to "دِفینیتلی",
        "actually" to "اَکچوالی",
        "especially" to "اِسپِشِلی",
        "together" to "توگِذِر",
        "alone" to "اَلُون",
        "away" to "اَوِی",
        "back" to "بَک",

        // Numbers & quantities
        "zero" to "زیرُو",
        "one" to "وان",
        "two" to "تو",
        "three" to "ثری",
        "four" to "فُر",
        "five" to "فایو",
        "six" to "سیکس",
        "seven" to "سِوِن",
        "eight" to "اِیت",
        "nine" to "ناین",
        "ten" to "تِن",
        "eleven" to "ایلِوِن",
        "twelve" to "توِلو",
        "thirteen" to "ثِرتین",
        "fourteen" to "فُرتین",
        "fifteen" to "فیفتین",
        "sixteen" to "سیکستین",
        "seventeen" to "سِوِنتین",
        "eighteen" to "اِیتین",
        "nineteen" to "ناینتین",
        "twenty" to "توِنتی",
        "thirty" to "ثِرتی",
        "forty" to "فُرتی",
        "fifty" to "فیفتی",
        "sixty" to "سیکستی",
        "seventy" to "سِوِنتی",
        "eighty" to "اِیتی",
        "ninety" to "ناینتی",
        "hundred" to "هاندْرِد",
        "thousand" to "ثاوزِند",
        "million" to "میلیِن",
        "first" to "فِرست",
        "second" to "سِکِند",
        "third" to "ثِرد",
        "all" to "آل",
        "some" to "سام",
        "any" to "اِنی",
        "many" to "مِنی",
        "much" to "ماچ",
        "more" to "مُر",
        "most" to "مُست",
        "few" to "فیو",
        "little" to "لیتِل",
        "less" to "لِس",
        "least" to "لیست",
        "every" to "اِوری",
        "each" to "ایچ",
        "both" to "بُث",
        "other" to "آذِر",
        "another" to "اَناذِر",
        "such" to "ساچ",
        "same" to "سِیم",
        "whole" to "هُل",
        "half" to "هَف",

        // Common nouns (A1-C2 curriculum)
        "water" to "واتِر",
        "coffee" to "کافی",
        "tea" to "تی",
        "milk" to "میلک",
        "juice" to "جوس",
        "bread" to "برِد",
        "food" to "فود",
        "rice" to "رایس",
        "meat" to "میت",
        "chicken" to "چیکِن",
        "fish" to "فیش",
        "fruit" to "فروت",
        "apple" to "اَپِل",
        "orange" to "آرِنج",
        "egg" to "اِگ",
        "cheese" to "چیز",
        "sugar" to "شوگِر",
        "salt" to "سالت",
        "breakfast" to "برِکفَست",
        "lunch" to "لانچ",
        "dinner" to "دینِر",
        "meal" to "میل",
        "restaurant" to "رِستُران",
        "cafe" to "کَفِه",
        "café" to "کَفِه",
        "menu" to "مِنیو",
        "bill" to "بیل",
        "check" to "چِک",
        "cup" to "کاپ",
        "glass" to "گلَس",
        "bottle" to "باتِل",
        "table" to "تِیبِل",
        "chair" to "چِر",
        "room" to "روم",
        "house" to "هاوس",
        "home" to "هُم",
        "apartment" to "اَپارتمِنت",
        "kitchen" to "کیچِن",
        "door" to "دُر",
        "window" to "ویندُو",
        "key" to "کی",
        "bed" to "بِد",
        "family" to "فَمیلی",
        "mother" to "ماذِر",
        "mom" to "مام",
        "father" to "فاذِر",
        "dad" to "دَد",
        "parents" to "پِرِنتس",
        "brother" to "براذِر",
        "sister" to "سیستِر",
        "son" to "سان",
        "daughter" to "داتِر",
        "child" to "چایلد",
        "children" to "چیلدرِن",
        "husband" to "هازبِند",
        "wife" to "وایف",
        "friend" to "فرِند",
        "people" to "پیپِل",
        "person" to "پِرسِن",
        "man" to "مَن",
        "men" to "مِن",
        "woman" to "وومِن",
        "women" to "ویمِن",
        "name" to "نِیم",
        "age" to "اِیج",
        "student" to "استیودِنت",
        "teacher" to "تیچِر",
        "doctor" to "داکتِر",
        "engineer" to "اِنجینیر",
        "manager" to "مَنیجِر",
        "colleague" to "کالیگ",
        "team" to "تیم",
        "company" to "کامپِنی",
        "office" to "آفیس",
        "job" to "جاب",
        "career" to "کَریر",
        "business" to "بیزنِس",
        "meeting" to "میتینگ",
        "project" to "پراجِکت",
        "report" to "ریپُرت",
        "schedule" to "اسکِجول",
        "deadline" to "دِدلاین",
        "salary" to "سَلِری",
        "interview" to "اینتِرویو",
        "experience" to "اِکسپیریِنس",
        "skill" to "اسکیل",
        "goal" to "گُل",
        "plan" to "پلَن",
        "success" to "سَکسِس",
        "problem" to "پرابلِم",
        "solution" to "سَلوشِن",
        "challenge" to "چَلِنج",
        "opportunity" to "آپِرتونیتی",
        "decision" to "دیسیژِن",
        "idea" to "آیدیا",
        "opinion" to "اُپینیِن",
        "question" to "کوئِسچِن",
        "reason" to "ریزِن",
        "result" to "ریزالت",
        "school" to "اسکول",
        "university" to "یونیوِرسیتی",
        "class" to "کلَس",
        "course" to "کُرس",
        "lesson" to "لِسِن",
        "exam" to "اِگزَم",
        "book" to "بوک",
        "library" to "لایبرِری",
        "language" to "لَنگویج",
        "english" to "اینگلیش",
        "persian" to "پِرژِن",
        "iran" to "ایران",
        "word" to "وُرد",
        "sentence" to "سِنتِنس",
        "grammar" to "گرَمِر",
        "pronunciation" to "پرُنانسی‌یِیشِن",
        "knowledge" to "نالِج",
        "research" to "ریسِرچ",
        "science" to "سایِنس",
        "technology" to "تِکنالِجی",
        "computer" to "کَمپیوتِر",
        "phone" to "فُن",
        "internet" to "اینتِرنِت",
        "email" to "ایمِیل",
        "message" to "مِسیج",
        "news" to "نیوز",
        "movie" to "مووی",
        "music" to "میوزیک",
        "culture" to "کالچِر",
        "history" to "هیستِری",
        "society" to "سَسایِتی",
        "economy" to "ایکانِمی",
        "environment" to "اینوایرِنمِنت",
        "health" to "هِلث",
        "hospital" to "هاسپیتِل",
        "medicine" to "مِدیسِن",
        "pharmacy" to "فارمِسی",
        "weather" to "وِذِر",
        "sun" to "سان",
        "rain" to "رِین",
        "snow" to "سنُو",
        "wind" to "ویند",
        "city" to "سیتی",
        "country" to "کانتری",
        "world" to "وُرلد",
        "street" to "استریت",
        "road" to "رُد",
        "airport" to "اِرپُرت",
        "flight" to "فلایت",
        "plane" to "پلِین",
        "airplane" to "اِرپلِین",
        "train" to "ترِین",
        "station" to "استِیشِن",
        "bus" to "باس",
        "taxi" to "تَکسی",
        "car" to "کار",
        "ticket" to "تیکِت",
        "passport" to "پَسپُرت",
        "luggage" to "لاگِج",
        "bag" to "بَگ",
        "hotel" to "هُتِل",
        "reservation" to "رِزِروِیشِن",
        "trip" to "تریپ",
        "journey" to "جِرنی",
        "vacation" to "وِیکِیشِن",
        "holiday" to "هالیدِی",
        "map" to "مَپ",
        "shop" to "شاپ",
        "store" to "استُر",
        "market" to "مارکِت",
        "price" to "پرایس",
        "money" to "مانی",
        "cash" to "کَش",
        "card" to "کارد",
        "receipt" to "ریسیت",
        "queue" to "کیو",
        "island" to "آیلَند",
        "clothes" to "کلُذز",
        "shirt" to "شِرت",
        "shoes" to "شوز",
        "time" to "تایم",
        "hour" to "آوِر",
        "minute" to "مینیت",
        "week" to "ویک",
        "weekend" to "ویک‌اِند",
        "month" to "مانث",
        "year" to "ییر",
        "monday" to "ماندِی",
        "tuesday" to "تیوزدِی",
        "wednesday" to "وِنزدِی",
        "thursday" to "ثِرزدِی",
        "friday" to "فرایدِی",
        "saturday" to "سَتِردِی",
        "sunday" to "ساندِی",
        "january" to "جَنیوئِری",
        "february" to "فِبریوئِری",
        "march" to "مارچ",
        "april" to "اِیپریل",
        "june" to "جون",
        "july" to "جولای",
        "august" to "آگِست",
        "september" to "سِپتِمبِر",
        "october" to "آکتُبِر",
        "november" to "نُوِمبِر",
        "december" to "دیسِمبِر",
        "life" to "لایف",
        "way" to "وِی",
        "place" to "پلِیس",
        "thing" to "ثینگ",
        "part" to "پارت",
        "case" to "کِیس",
        "point" to "پُینت",
        "fact" to "فَکت",
        "hand" to "هَند",
        "eye" to "آی",
        "eyes" to "آیز",
        "head" to "هِد",
        "heart" to "هارت",
        "body" to "بادی",
        "mind" to "مایند",
        "voice" to "وُیس",
        "truth" to "تروث",
        "peace" to "پیس",
        "freedom" to "فریدِم",
        "justice" to "جاستیس",
        "law" to "لا",
        "policy" to "پالیسی",
        "strategy" to "استرَتِجی",
        "evidence" to "اِویدِنس",
        "argument" to "آرگیومِنت",
        "perspective" to "پِرسپِکتیو",
        "paradigm" to "پَرِدایم",
        "nuance" to "نیوآنس",
        "consensus" to "کَنسِنسِس",
        "rhetoric" to "رِتُریک",
        "integrity" to "اینتِگریتی",
        "hypothesis" to "هایپاثِسیس",
        "phenomenon" to "فِنامِنِن",
        "criterion" to "کرای‌تیریِن",
        "criteria" to "کرای‌تیریا",
        "ambiguous" to "اَمبیگیوئِس",
        "subtle" to "ساتِل",
        "resilient" to "ریزیلیِنت",
        "pragmatic" to "پرَگمَتیک",
        "sustainable" to "سَستِینِبِل",
        "comprehensive" to "کامپریهِنسیو",
        "unprecedented" to "آنپرِسِدِنتِد",
        "inevitable" to "اینِویتِبِل",
        "ubiquitous" to "یوبیکویتِس",
        "eloquent" to "اِلُکوئِنت",
        "coherent" to "کُهیرِنت",
        "meticulous" to "مِتیکیولِس",
        "empirical" to "اِمپیرِکِل",
        "theoretical" to "ثیِرِتیکِل",

        // Common adjectives
        "new" to "نیو",
        "old" to "اُلد",
        "young" to "یانگ",
        "big" to "بیگ",
        "large" to "لارج",
        "small" to "اسمال",
        "short" to "شُرت",
        "long" to "لانگ",
        "tall" to "تال",
        "high" to "های",
        "low" to "لُو",
        "hot" to "هات",
        "warm" to "وُرم",
        "cold" to "کُلد",
        "cool" to "کول",
        "happy" to "هَپی",
        "sad" to "سَد",
        "tired" to "تایِرد",
        "busy" to "بیزی",
        "free" to "فری",
        "ready" to "رِدی",
        "easy" to "ایزی",
        "hard" to "هارد",
        "difficult" to "دیفیکالت",
        "simple" to "سیمپِل",
        "important" to "ایمپُرتِنت",
        "necessary" to "نِسِسِری",
        "possible" to "پاسیبِل",
        "impossible" to "ایمپاسیبِل",
        "different" to "دیفرِنت",
        "similar" to "سیمیلِر",
        "special" to "اسپِشِل",
        "common" to "کامِن",
        "popular" to "پاپیولِر",
        "famous" to "فِیمِس",
        "beautiful" to "بیوتیفول",
        "wonderful" to "واندِرفول",
        "amazing" to "اِمِیزینگ",
        "excellent" to "اِکسِلِنت",
        "delicious" to "دیلیشِس",
        "tasty" to "تِیستی",
        "fresh" to "فرِش",
        "cheap" to "چیپ",
        "expensive" to "اِکسپِنسیو",
        "fast" to "فَست",
        "quick" to "کویک",
        "slow" to "سلُو",
        "early" to "اِرلی",
        "late" to "لِیت",
        "right" to "رایت",
        "wrong" to "رانگ",
        "true" to "ترو",
        "false" to "فالس",
        "real" to "ریل",
        "clear" to "کلیر",
        "sure" to "شور",
        "safe" to "سِیف",
        "dangerous" to "دِینجِرِس",
        "healthy" to "هِلثی",
        "sick" to "سیک",
        "strong" to "استرانگ",
        "weak" to "ویک",
        "full" to "فول",
        "empty" to "اِمپتی",
        "quiet" to "کوایِت",
        "loud" to "لاود",
        "dark" to "دارک",
        "bright" to "برایت",
        "light" to "لایت",
        "heavy" to "هِوی",
        "soft" to "سافت",
        "sweet" to "سویت",
        "modern" to "مادِرن",
        "traditional" to "ترَدیشِنِل",
        "global" to "گلُبِل",
        "local" to "لُکِل",
        "public" to "پابلیک",
        "private" to "پرایوِت",
        "formal" to "فُرمِل",
        "polite" to "پُلایت",
        "kind" to "کایند",
        "friendly" to "فرِندلی",
        "smart" to "اسمارت",
        "clever" to "کلِوِر",
        "funny" to "فانی",
        "interesting" to "اینترِستینگ",
        "boring" to "بُرینگ",
        "excited" to "اِکسایتِد",
        "proud" to "پراود",
        "grateful" to "گرِیتفول",
        "better" to "بِتِر",
        "best" to "بِست",
        "worse" to "وُرس",
        "worst" to "وُرست",
        "white" to "وایت",
        "black" to "بلَک",
        "red" to "رِد",
        "blue" to "بلو",
        "green" to "گرین",
        "yellow" to "یِلُو"
    )

    fun transcribe(text: String): String {
        val tokens = text.split(Regex("\\s+")).filter { it.isNotBlank() }
        return tokens.joinToString(" ") { transcribeToken(it) }
    }

    private fun transcribeToken(token: String): String {
        if (token.contains("___")) return "..."
        // Keep trailing/leading punctuation cleanly
        val lead = token.takeWhile { !it.isLetterOrDigit() && it != '\'' }
        val trail = token.takeLastWhile { !it.isLetterOrDigit() && it != '\'' }
        val core = token.removePrefix(lead).removeSuffix(trail)
        if (core.isEmpty()) return mapPunctuation(token)
        if (core.all { it.isDigit() }) return mapPunctuation(lead) + core + mapPunctuation(trail)

        // Handle hyphenated compounds like "well-known"
        val transcribedCore = if (core.contains('-')) {
            core.split('-').filter { it.isNotEmpty() }.joinToString(" ") { transcribeWord(it) }
        } else {
            transcribeWord(core)
        }
        return mapPunctuation(lead) + transcribedCore + mapPunctuation(trail)
    }

    private fun transcribeWord(raw: String): String {
        val w = raw.lowercase().replace('’', '\'')
        exactLexicon[w]?.let { return it }

        // Possessive 's
        if (w.endsWith("'s") && w.length > 2) {
            val base = w.dropLast(2)
            val basePron = transcribeWord(base)
            return basePron + if (base.endsWith("s") || base.endsWith("x") || base.endsWith("z") || base.endsWith("ch") || base.endsWith("sh")) "یز" else "ز"
        }

        // Inflected forms of curated words
        if (w.endsWith("ies") && w.length > 4) {
            exactLexicon[w.dropLast(3) + "y"]?.let { return it + "ز" }
        }
        if (w.endsWith("es") && w.length > 3) {
            exactLexicon[w.dropLast(2)]?.let { return it + "یز" }
        }
        if (w.endsWith("s") && !w.endsWith("ss") && w.length > 2) {
            exactLexicon[w.dropLast(1)]?.let {
                val last = w[w.length - 2]
                val sfx = if (last in "ptkf") "س" else "ز"
                return it + sfx
            }
        }
        if (w.endsWith("ing") && w.length > 5) {
            val stem = w.dropLast(3)
            exactLexicon[stem]?.let { return it + "ینگ" }
            exactLexicon[stem + "e"]?.let { return it + "ینگ" }
            if (stem.length > 2 && stem.last() == stem[stem.length - 2]) {
                exactLexicon[stem.dropLast(1)]?.let { return it + "ینگ" }
            }
        }
        if (w.endsWith("ed") && w.length > 4) {
            val stem = w.dropLast(2)
            exactLexicon[stem]?.let {
                val last = stem.last()
                return it + when (last) {
                    't', 'd' -> "ِد"
                    'p', 'k', 'f', 's', 'x' -> "ت"
                    else -> "د"
                }
            }
            exactLexicon[stem + "e"]?.let {
                val prev = stem.last()
                return it + if (prev == 't' || prev == 'd') "ِد" else "د"
            }
        }
        if (w.endsWith("ly") && w.length > 4) {
            exactLexicon[w.dropLast(2)]?.let { return it + "لی" }
        }
        if (w.endsWith("er") && w.length > 4) {
            exactLexicon[w.dropLast(2)]?.let { return it + "ِر" }
            exactLexicon[w.dropLast(1)]?.let { return it + "ر" }
        }
        if (w.endsWith("est") && w.length > 5) {
            exactLexicon[w.dropLast(3)]?.let { return it + "ِست" }
        }

        return g2pFallback(w)
    }

    /**
     * Rule-based English phonetic transliterator into vocalized Persian (با َ ِ ُ)
     * so even rare B2/C1/C2 words have clean, readable Persian pronunciation with ZERO Latin leftovers.
     */
    private fun g2pFallback(word: String): String {
        val clean = word.filter { it in 'a'..'z' }
        if (clean.isEmpty()) return ""

        val sb = StringBuilder()
        var i = 0
        val n = clean.length

        // Magic-e detection for short/medium words ending in consonant + e
        val silentFinalE = n >= 4 && clean.endsWith('e') &&
            !clean.endsWith("ee") && !clean.endsWith("le") && !clean.endsWith("he") &&
            clean[n - 2] !in "aeiouy"

        val limit = if (silentFinalE) n - 1 else n

        // Initial silent-k / silent-w / sc / sp / st clusters
        if (clean.startsWith("kn")) {
            sb.append("ن")
            i = 2
        } else if (clean.startsWith("wr")) {
            sb.append("ر")
            i = 2
        } else if (clean.startsWith("ps")) {
            sb.append("س")
            i = 2
        } else if (n >= 2 && clean[0] == 's' && clean[1] in "ptckmlnw") {
            sb.append("اِس")
            i = 1
        }

        while (i < limit) {
            val rem = clean.substring(i, limit)
            val isStart = sb.isEmpty()

            when {
                // Multi-letter suffixes / clusters
                rem == "tion" || rem == "sion" -> {
                    sb.append(if (rem.startsWith("s") && i > 0 && clean[i - 1] in "aeiou") "ژِن" else "شِن")
                    i += 4
                }
                rem == "tions" || rem == "sions" -> {
                    sb.append(if (rem.startsWith("s") && i > 0 && clean[i - 1] in "aeiou") "ژِنز" else "شِنز")
                    i += 5
                }
                rem.startsWith("tious") || rem.startsWith("cious") -> {
                    sb.append("شِس"); i += 5
                }
                rem.startsWith("ough") -> {
                    sb.append("آو"); i += 4
                }
                rem.startsWith("igh") -> {
                    sb.append("آی"); i += 3
                }
                rem.startsWith("tch") -> {
                    sb.append("چ"); i += 3
                }
                rem.startsWith("dge") -> {
                    sb.append("ج"); i += 3
                }
                rem == "ble" || rem == "ple" || rem == "tle" || rem == "dle" || rem == "kle" || rem == "gle" -> {
                    val cons = when (rem[0]) {
                        'b' -> "ب"; 'p' -> "پ"; 't' -> "ت"; 'd' -> "د"; 'k' -> "ک"; else -> "گ"
                    }
                    sb.append(cons).append("ِل")
                    i += 3
                }
                rem == "ment" -> { sb.append("مِنت"); i += 4 }
                rem == "ness" -> { sb.append("نِس"); i += 4 }
                rem == "less" -> { sb.append("لِس"); i += 4 }
                rem == "ful" -> { sb.append("فول"); i += 3 }
                rem == "ous" -> { sb.append("ِس"); i += 3 }
                rem == "ing" -> { sb.append("ینگ"); i += 3 }
                rem == "ize" || rem == "ise" -> { sb.append("ایز"); i += 3 }
                rem == "ive" -> { sb.append("یو"); i += 3 }
                rem == "ity" -> { sb.append("یتی"); i += 3 }
                rem == "ary" || rem == "ory" -> { sb.append("ِری"); i += 3 }
                rem.startsWith("sch") -> { sb.append("سک"); i += 3 }

                // Digraphs
                rem.startsWith("ch") -> { sb.append("چ"); i += 2 }
                rem.startsWith("sh") -> { sb.append("ش"); i += 2 }
                rem.startsWith("th") -> { sb.append("ث"); i += 2 }
                rem.startsWith("ph") -> { sb.append("ف"); i += 2 }
                rem.startsWith("wh") -> { sb.append("و"); i += 2 }
                rem.startsWith("ck") -> { sb.append("ک"); i += 2 }
                rem.startsWith("ng") -> { sb.append("نگ"); i += 2 }
                rem.startsWith("qu") -> { sb.append("کو"); i += 2 }
                rem.startsWith("gh") -> {
                    if (isStart) sb.append("گ")
                    i += 2
                }
                rem.startsWith("ee") || rem.startsWith("ea") -> {
                    sb.append(if (isStart) "ای" else "ی"); i += 2
                }
                rem.startsWith("oo") -> {
                    sb.append(if (isStart) "او" else "و"); i += 2
                }
                rem.startsWith("ou") || rem.startsWith("ow") -> {
                    sb.append(if (isStart) "آو" else "او"); i += 2
                }
                rem.startsWith("ai") || rem.startsWith("ay") || rem.startsWith("ey") -> {
                    sb.append(if (isStart) "اِی" else "ِی"); i += 2
                }
                rem.startsWith("oi") || rem.startsWith("oy") -> {
                    sb.append(if (isStart) "اُی" else "ُی"); i += 2
                }
                rem.startsWith("au") || rem.startsWith("aw") -> {
                    sb.append(if (isStart) "آ" else "ا"); i += 2
                }
                rem.startsWith("ew") || rem.startsWith("ue") || rem.startsWith("ui") -> {
                    sb.append(if (isStart) "یو" else "و"); i += 2
                }
                rem.startsWith("ie") -> {
                    sb.append(if (isStart) "ای" else "ی"); i += 2
                }
                rem.startsWith("er") || rem.startsWith("ir") || rem.startsWith("ur") -> {
                    sb.append(if (isStart) "اِر" else "ِر"); i += 2
                }
                rem.startsWith("ar") -> {
                    sb.append(if (isStart) "آر" else "ار"); i += 2
                }
                rem.startsWith("or") -> {
                    sb.append(if (isStart) "اُر" else "ُر"); i += 2
                }

                // Double consonants -> single crisp consonant
                rem.length >= 2 && rem[0] == rem[1] && rem[0] !in "aeiou" -> {
                    sb.append(singleConsonant(rem[0], rem.getOrNull(2)))
                    i += 2
                }

                else -> {
                    val ch = rem[0]
                    val next = rem.getOrNull(1)
                    when (ch) {
                        'a' -> {
                            val longA = silentFinalE && i == limit - 2
                            sb.append(
                                when {
                                    longA && isStart -> "اِی"
                                    longA -> "ِی"
                                    isStart -> "اَ"
                                    else -> "َ"
                                }
                            )
                        }
                        'e' -> {
                            sb.append(if (isStart) "اِ" else "ِ")
                        }
                        'i' -> {
                            val longI = silentFinalE && i == limit - 2
                            sb.append(
                                when {
                                    longI && isStart -> "آی"
                                    longI -> "ای"
                                    isStart -> "ای"
                                    else -> "ی"
                                }
                            )
                        }
                        'o' -> {
                            val longO = silentFinalE && i == limit - 2
                            sb.append(
                                when {
                                    longO && isStart -> "اُ"
                                    longO -> "ُو"
                                    isStart -> "اُ"
                                    else -> "ُ"
                                }
                            )
                        }
                        'u' -> {
                            val longU = silentFinalE && i == limit - 2
                            sb.append(
                                when {
                                    longU && isStart -> "یو"
                                    longU -> "و"
                                    isStart -> "آ"
                                    else -> "ا"
                                }
                            )
                        }
                        'y' -> {
                            sb.append(
                                when {
                                    isStart -> "ی"
                                    i == limit - 1 -> "ی"
                                    else -> "ی"
                                }
                            )
                        }
                        else -> sb.append(singleConsonant(ch, next))
                    }
                    i += 1
                }
            }
        }

        // Clean trailing lone short vowel into readable Persian ه
        val out = sb.toString()
        return when {
            out.endsWith("ِ") -> out + "ه"
            out.endsWith("َ") -> out + "ه"
            else -> out
        }
    }

    private fun singleConsonant(ch: Char, next: Char?): String = when (ch) {
        'b' -> "ب"
        'c' -> if (next in listOf('e', 'i', 'y')) "س" else "ک"
        'd' -> "د"
        'f' -> "ف"
        'g' -> if (next in listOf('e', 'i', 'y')) "ج" else "گ"
        'h' -> "ه"
        'j' -> "ج"
        'k' -> "ک"
        'l' -> "ل"
        'm' -> "م"
        'n' -> "ن"
        'p' -> "پ"
        'q' -> "ک"
        'r' -> "ر"
        's' -> "س"
        't' -> "ت"
        'v' -> "و"
        'w' -> "و"
        'x' -> "کس"
        'z' -> "ز"
        else -> ""
    }

    private fun mapPunctuation(p: String): String = p
        .replace('?', '؟')
        .replace(',', '،')
        .replace("¿", "")
        .replace("¡", "")
}
