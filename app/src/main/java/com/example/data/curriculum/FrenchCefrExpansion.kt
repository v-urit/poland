package com.example.data.curriculum

import com.example.data.model.CourseLevel
import com.example.data.model.CourseSection
import com.example.data.model.UnitItem

/**
 * Rich expansion units (A1.4, A2.2, B1.2) + complete CEFR C2 Mastery section (DALF C2) for French.
 */
internal object FrenchCefrExpansion {

    private const val LANG_FA = "فرانسوی"

    fun a1Unit4(): UnitItem = CefrUnitBlueprint(
        id = "fr_a1_u3",
        number = 4,
        titleFa = "ساعت، روزهای هفته و روتین روزانه",
        subtitleFa = "پرسیدن ساعت، روزهای هفته و افعال انعکاسی (se lever)",
        grammarGuideFa = "در فرانسوی برای گفتن ساعت از «Il est ... heures» (مثلاً Il est huit heures = ساعت هشت است) استفاده می‌کنیم. بسیاری از افعال روتین روزانه انعکاسی هستند: je me lève (بیدار می‌شوم)، je me couche (می‌خوابم).",
        timedTitleFa = "چالش تایمی فرانسوی A1 • یونیت ۴",
        languageNameFa = LANG_FA,
        lessonTitles = listOf(
            "ساعت و روزهای هفته" to "L'heure et la semaine",
            "افعال انعکاسی روزانه" to "Je me lève / Je travaille",
            "شنیداری برنامه روزانه" to "از صبح تا شب",
            "خانه و استراحت" to "واژگان و نوشتار",
            "یادآوری فعال" to "فارسی به فرانسوی",
            "استادی یونیت ۴" to "تسلط کامل A1"
        ),
        vocabSetA = listOf(
            "Aujourd'hui" to "امروز",
            "Demain" to "فردا",
            "Heure" to "ساعت",
            "Semaine" to "هفته"
        ),
        vocabSetB = listOf(
            "Matin" to "صبح",
            "Soir" to "عصر / شب",
            "Maison" to "خانه",
            "Tôt" to "زود"
        ),
        grammarDrills = listOf(
            GrammarDrill("Quelle ___ est-il, s'il vous plaît ?", "ببخشید ساعت چند است؟", "heure", listOf("semaine", "maison", "matin"), "Quelle heure est-il ? استانداردترین پرسش برای ساعت در فرانسوی است."),
            GrammarDrill("Il ___ huit heures du matin.", "ساعت هشت صبح است.", "est", listOf("suis", "sont", "a"), "در فرانسوی برای تمام ساعات همیشه از «Il est» مفرد استفاده می‌شود!"),
            GrammarDrill("Je me ___ à sept heures chaque matin.", "هر روز صبح ساعت هفت بیدار می‌شوم.", "lève", listOf("lèves", "levons", "lèvent"), "فعل انعکاسی se lever برای je به صورت je me lève صرف می‌شود."),
            GrammarDrill("Elle rentre ___ à la maison.", "او زود به خانه برمی‌گردد.", "tôt", listOf("semaine", "heure", "demain"), "tôt یعنی زود و tard یعنی دیر.")
        ),
        sentenceBuilds = listOf(
            SentenceBuild("ساعت هشت صبح است", listOf("Il", "est", "huit", "heures", "du", "matin"), listOf("sont", "soir"), "du matin = صبح."),
            SentenceBuild("من هر روز فرانسوی مطالعه می‌کنم", listOf("J'étudie", "le", "français", "chaque", "jour"), listOf("étudies", "semaine"), "chaque jour = هر روز."),
            SentenceBuild("فردا زود به خانه برمی‌گردم", listOf("Demain,", "je", "rentre", "tôt", "à", "la", "maison"), listOf("hier", "heure"), "rentrer à la maison = به خانه برگشتن."),
            SentenceBuild("امروز هفته جدیدی شروع می‌شود", listOf("Aujourd'hui", "commence", "une", "nouvelle", "semaine"), listOf("un", "soir"), "semaine مؤنث است و une nouvelle می‌گیرد.")
        ),
        audioChoices = listOf(
            AudioChoice("Je me lève tôt le matin et je bois un café.", "صبح زود بیدار می‌شوم و یک قهوه می‌نوشم.", listOf("شب دیر می‌خوابم.", "امروز سر کار نمی‌روم.", "هفته آینده سفر دارم."), "le matin = صبح‌ها."),
            AudioChoice("Quelle heure est-il ? Il est neuf heures et demie.", "ساعت چند است؟ ساعت نه و نیم است.", listOf("ساعت هشت صبح است.", "فردا صبح زود است.", "امروز یکشنبه است."), "et demie یعنی «و نیم»."),
            AudioChoice("Je travaille le matin et j'étudie le français le soir.", "صبح کار می‌کنم و شب فرانسوی می‌خوانم.", listOf("در خانه کار می‌کنم.", "امروز تعطیل هستم.", "فردا به دانشگاه می‌روم."), "توصیف شفاف برنامه روزانه در DELF A1.")
        ),
        writingDrills = listOf(
            WritingDrill("ساعت چند است؟", "Quelle heure est-il ?", listOf("Quelle heure est-il ?", "Quelle heure est-il?", "Quelle heure est il"), "Quelle heure...", "پرتکرارترین پرسش برای زمان."),
            WritingDrill("هر روز فرانسوی می‌خوانم", "J'étudie le français chaque jour", listOf("J'étudie le français chaque jour", "Jetudie le francais chaque jour"), "J'étudie...", "جمله کامل در حال ساده.")
        ),
        speakDrills = listOf(
            SpeakDrill("Il est huit heures du matin", "ساعت هشت صبح است", "پیوند صوتی (Liaison) ملایم در huit_heures را تمرین کن."),
            SpeakDrill("Je me lève tôt et j'étudie chaque jour", "زود بیدار می‌شوم و هر روز مطالعه می‌کنم", "حرف t در پایان tôt بی‌صداست.")
        )
    ).build()

    fun a2Unit2(): UnitItem = CefrUnitBlueprint(
        id = "fr_a2_u2",
        number = 2,
        titleFa = "خرید، آدرس‌یابی، سلامتی و آب‌وهوا",
        subtitleFa = "مغازه، جهت‌های مسیر، ویزیت پزشک و توصیف هوا",
        grammarGuideFa = "در فرانسوی برای بیان درد از «J'ai mal à + عضو» (مثلاً J'ai mal à la tête = سرم درد می‌کند) و برای آب‌وهوا از «Il fait chaud / froid / beau» استفاده می‌کنیم.",
        timedTitleFa = "چالش تایمی فرانسوی A2 • یونیت ۲",
        languageNameFa = LANG_FA,
        lessonTitles = listOf(
            "خرید و پوشاک" to "Magasin et prix",
            "جهت‌ها و سلامتی" to "À droite, à gauche et médecin",
            "شنیداری در شهر" to "پرسیدن مسیر",
            "آب‌وهوا و فصل‌ها" to "واژگان و نوشتار",
            "یادآوری فعال" to "فارسی به فرانسوی",
            "استادی A2" to "تسلط کامل زندگی روزمره"
        ),
        vocabSetA = listOf(
            "Magasin" to "فروشگاه",
            "À droite" to "به راست",
            "À gauche" to "به چپ",
            "Pharmacie" to "داروخانه"
        ),
        vocabSetB = listOf(
            "Médecin" to "پزشک",
            "Météo" to "آب‌وهوا",
            "Pluie" to "باران",
            "Bon marché" to "ارزان"
        ),
        grammarDrills = listOf(
            GrammarDrill("Tournez ___ après le parc.", "بعد از پارک به چپ بپیچید.", "à gauche", listOf("météo", "médecin", "pluie"), "à gauche = به چپ، à droite = به راست."),
            GrammarDrill("Aujourd'hui, il ___ très chaud à Marseille.", "امروز در مارسی هوا خیلی گرم است.", "fait", listOf("est", "a", "va"), "برای بیان گرما و سرمای هوا همیشه از فعل faire (Il fait chaud/froid) استفاده می‌کنیم."),
            GrammarDrill("J'ai ___ à la gorge depuis hier.", "از دیروز گلویم درد می‌کند.", "mal", listOf("chaud", "froid", "pluie"), "avoir mal à = درد داشتن در یک عضو بدن."),
            GrammarDrill("Est-ce que je peux payer ___ carte ?", "آیا می‌توانم با کارت پرداخت کنم؟", "par", listOf("avec", "dans", "sans"), "payer par carte = پرداخت با کارت بانکی.")
        ),
        sentenceBuilds = listOf(
            SentenceBuild("داروخانه سمت راست است", listOf("La", "pharmacie", "est", "à", "droite"), listOf("le", "gauche"), "pharmacie مؤنث است و la می‌گیرد."),
            SentenceBuild("امروز هوا خیلی گرم است", listOf("Aujourd'hui,", "il", "fait", "très", "chaud"), listOf("est", "pluie"), "Il fait très chaud = هوا خیلی گرم است."),
            SentenceBuild("این فروشگاه خیلی ارزان است", listOf("Ce", "magasin", "est", "très", "bon", "marché"), listOf("cette", "médecin"), "bon marché صفتی پرکاربرد به معنی ارزان و خوش‌قیمت است."),
            SentenceBuild("باید نزد پزشک بروم", listOf("Je", "dois", "aller", "chez", "le", "médecin"), listOf("à", "la"), "برای رفتن به مطب یا خانه اشخاص از حرف اضافه chez استفاده می‌کنیم!")
        ),
        audioChoices = listOf(
            AudioChoice("Allez tout droit puis tournez à droite au coin de la rue.", "مستقیم بروید و سپس سر نبش خیابان به راست بپیچید.", listOf("از اینجا خیلی دور است.", "داروخانه امروز بسته است.", "این پیراهن خیلی گران است."), "tout droit = کاملاً مستقیم."),
            AudioChoice("Il pleut beaucoup aujourd'hui, prenez un parapluie.", "امروز خیلی باران می‌آید، یک چتر همراه ببرید.", listOf("امروز هوا آفتابی و گرم است.", "فردا برف می‌بارد.", "این لباس سایز من نیست."), "parapluie = چتر."),
            AudioChoice("Avez-vous cette chemise dans une taille plus grande ?", "آیا این پیراهن را در سایز بزرگ‌تر دارید؟", listOf("قیمت این پیراهن چقدر است؟", "مغازه ساعت چند بسته می‌شود؟", "می‌خواهم نقدی پرداخت کنم."), "taille = سایز لباس.")
        ),
        writingDrills = listOf(
            WritingDrill("داروخانه کجاست؟", "Où est la pharmacie ?", listOf("Où est la pharmacie ?", "Ou est la pharmacie?", "Ou est la pharmacie"), "Où est...", "پرسشی ضروری در سفر به کشورهای فرانسوی‌زبان."),
            WritingDrill("امروز هوا خیلی گرم است", "Aujourd'hui il fait très chaud", listOf("Aujourd'hui il fait très chaud", "Aujourd'hui, il fait très chaud", "Aujourdhui il fait tres chaud"), "Aujourd'hui...", "کاربرد صحیح فعل faire برای آب‌وهوا.")
        ),
        speakDrills = listOf(
            SpeakDrill("Excusez-moi, où se trouve la pharmacie la plus proche ?", "ببخشید، نزدیک‌ترین داروخانه کجا قرار دارد؟", "se trouver = قرار داشتن (بسیار طبیعی و محترمانه)."),
            SpeakDrill("Est-ce que je peux payer par carte, s'il vous plaît ?", "آیا می‌توانم لطفاً با کارت پرداخت کنم؟", "جمله‌ای کامل و مودبانه در تمام فروشگاه‌های فرانسه.")
        )
    ).build()

    fun b1Unit2(): UnitItem = CefrUnitBlueprint(
        id = "fr_b1_u2",
        number = 2,
        titleFa = "رسانه، فرهنگ و تفاوت Imparfait با Passé Composé",
        subtitleFa = "داستان‌گویی، خاطرات کودکی، سینما و دنیای دیجیتال",
        grammarGuideFa = "در سطح DELF B1، قلب داستان‌گویی تفاوت دو زمان گذشته است: «Imparfait» برای پس‌زمینه، توصیف و عادت‌های گذشته (Quand j'étais enfant, je lisais beaucoup) و «Passé Composé» برای رویداد ناگهانی و تمام‌شده (Tout à coup, le téléphone a sonné).",
        timedTitleFa = "چالش تایمی فرانسوی B1 • یونیت ۲",
        languageNameFa = LANG_FA,
        lessonTitles = listOf(
            "رسانه و دنیای دیجیتال" to "Médias et technologie",
            "گذشته Imparfait" to "عادت و توصیف پس‌زمینه",
            "شنیداری داستان‌گویی" to "خاطرات و فرهنگ",
            "سینما و ادبیات" to "واژگان و نوشتار",
            "یادآوری فعال" to "فارسی به فرانسوی",
            "استادی B1" to "تسلط کامل بر روایت‌گری"
        ),
        vocabSetA = listOf(
            "Actualité" to "اخبار روز",
            "Film" to "فیلم",
            "Écran" to "صفحه‌نمایش",
            "Culture" to "فرهنگ"
        ),
        vocabSetB = listOf(
            "Habitude" to "عادت",
            "Outil" to "ابزار",
            "Souvenir" to "خاطره",
            "Partager" to "به‌اشتراک گذاشتن"
        ),
        grammarDrills = listOf(
            GrammarDrill("Quand j'étais enfant, je ___ chaque été à la campagne.", "وقتی کودک بودم هر تابستان را در روستا می‌گذراندم.", "passais", listOf("ai passé", "passe", "passerai"), "برای عادت‌های تکرارشونده در گذشته از Imparfait (شناسه -ais) استفاده می‌کنیم."),
            GrammarDrill("Pendant que je ___ un livre, mon ami a appelé.", "در حالی که کتاب می‌خواندم، دوستم زنگ زد.", "lisais", listOf("ai lu", "lis", "lirai"), "پس‌زمینه در حال انجام با Imparfait (lisais) و اتفاق ناگهانی با Passé Composé (a appelé)."),
            GrammarDrill("Cette application est un ___ précieux pour apprendre.", "این اپلیکیشن ابزاری ارزشمند برای یادگیری است.", "outil", listOf("écran", "souvenir", "habitude"), "outil مذکر است و حرف l در پایان آن تلفظ نمی‌شود: اوتی."),
            GrammarDrill("J'aime beaucoup ___ mes expériences culturelles.", "خیلی دوست دارم تجربه‌های فرهنگی‌ام را به اشتراک بگذارم.", "partager", listOf("partage", "partagé", "partageais"), "بعد از J'aime فعل به صورت مصدر (partager) می‌آید.")
        ),
        sentenceBuilds = listOf(
            SentenceBuild("وقتی کودک بودم زیاد مطالعه می‌کردم", listOf("Quand", "j'étais", "enfant,", "je", "lisais", "beaucoup"), listOf("ai lu", "demain"), "ترکیب کلاسیک دو فعل در زمان Imparfait."),
            SentenceBuild("این فیلم فرهنگی غنی را نشان می‌دهد", listOf("Ce", "film", "montre", "une", "culture", "riche"), listOf("cette", "un"), "montrer = نشان دادن."),
            SentenceBuild("اخبار مهم را با همکارم به اشتراک گذاشتم", listOf("J'ai", "partagé", "les", "nouvelles", "importantes"), listOf("partageais", "le"), "les nouvelles مؤنث جمع است."),
            SentenceBuild("فناوری شیوه آموزش را متحول کرده است", listOf("La", "technologie", "a", "transformé", "l'apprentissage"), listOf("transformait", "film"), "Passé Composé (a transformé) اثر تغییر تا امروز را بیان می‌کند.")
        ),
        audioChoices = listOf(
            AudioChoice("Pendant que nous nous promenions dans le quartier historique, il a commencé à pleuvoir.", "در حالی که در محله تاریخی قدم می‌زدیم، باران شروع به باریدن کرد.", listOf("دیروز هوا کاملاً آفتابی بود.", "ما با قطار برگشتیم.", "محله تاریخی خیلی شلوغ بود."), "الگوی طلایی Imparfait + Passé Composé."),
            AudioChoice("Autrefois, les gens lisaient davantage de journaux papier.", "در گذشته مردم روزنامه‌های کاغذی بیشتری می‌خواندند.", listOf("امروزه همه فقط کتاب کاغذی می‌خوانند.", "این روزنامه رایگان است.", "من اخبار ورزشی را دنبال می‌کنم."), "Autrefois (در قدیم) + Imparfait."),
            AudioChoice("Ce film a laissé un souvenir inoubliable dans l'esprit du public.", "این فیلم خاطره‌ای فراموش‌نشدنی در ذهن مخاطبان بر جای گذاشت.", listOf("تماشاگران سالن را زود ترک کردند.", "فیلم هفته آینده اکران می‌شود.", "بازیگر اصلی جایزه نگرفت."), "inoubliable = فراموش‌نشدنی.")
        ),
        writingDrills = listOf(
            WritingDrill("وقتی کودک بودم زیاد می‌خواندم", "Quand j'étais enfant, je lisais beaucoup", listOf("Quand j'étais enfant, je lisais beaucoup", "Quand jetais enfant je lisais beaucoup"), "Quand j'étais...", "تمرین دقیق زمان Imparfait."),
            WritingDrill("این ابزار خیلی مفید است", "Cet outil est très utile", listOf("Cet outil est très utile", "Cet outil est tres utile"), "Cet outil...", "قبل از اسم مذکر با حرف صدادار، ce به cet تبدیل می‌شود.")
        ),
        speakDrills = listOf(
            SpeakDrill("Pendant que j'étudiais, j'ai reçu une excellente nouvelle", "در حالی که درس می‌خواندم، خبر بسیار عالی دریافت کردم", "تضاد روان ریتم Imparfait و Passé Composé."),
            SpeakDrill("La langue et la culture vont toujours de pair", "زبان و فرهنگ همیشه هم‌پای هم پیش می‌روند", "aller de pair اصطلاحی اصیل و بسیار شیک در فرانسوی است.")
        )
    ).build()

    fun buildSectionC2(): CourseSection = CourseSection(
        id = "fr_sec_c2",
        level = CourseLevel.MASTERY,
        titleFa = "بخش ۶: تسلط نیتیو فرانسوی (C2 • DALF C2)",
        subtitleFa = "ظرافت‌های اصطلاحی، سبک فاخر، فلسفه، حقوق و مطبوعات",
        cefrStandardNameFa = "سطح استادی کامل (CEFR C2 • DALF C2)",
        startPointFa = "توانایی سخنرانی، سنتز و نگارش آکادمیک (C1)",
        endGoalFa = "درک و تولید بی‌نقص متون ادبی، فلسفی، حقوقی، کنایه‌ها و مطبوعات Le Monde",
        targetVocabFa = "۱۰٬۰۰۰+ واژه، اصطلاح اصیل و ساختار بلاغی DALF C2",
        examEquivalentFa = "DALF C2 (Maîtrise)",
        canDoSkillsFa = listOf(
            "به‌کارگیری مسلط شرطی نوع ۳ (Plus-que-parfait + Conditionnel Passé)، Subjonctif Passé و اصطلاحات نیتیو",
            "نقد و نگارش مقالات تحلیلی، متون حقوقی و فلسفی بدون کوچک‌ترین مکث"
        ),
        units = listOf(
            CefrUnitBlueprint(
                id = "fr_c2_u1",
                number = 1,
                titleFa = "ظرافت‌های نیتیو، اصطلاحات و شرطی‌های C2",
                subtitleFa = "Plus-que-parfait، کنایه‌ها و سبک فاخر (Registre soutenu)",
                grammarGuideFa = "در سطح DALF C2، شرطی غیرواقعی در گذشته با «Si + Plus-que-parfait, Conditionnel Passé» (Si nous avions anticipé... nous aurions évité) و اصطلاحاتی مانند «mettre dans le mille» (دقیقاً به هدف زدن) و «Il ne fait aucun doute que» کلید تسلط نیتیو هستند.",
                timedTitleFa = "چالش تایمی فرانسوی C2 • یونیت ۱",
                languageNameFa = LANG_FA,
                lessonTitles = listOf(
                    "اصطلاحات نیتیو" to "کنایه‌های فاخر فرانسوی",
                    "شرطی‌های C2" to "Plus-que-parfait & Conditionnel",
                    "شنیداری ادبی" to "تفسیر طنز و ظرافت",
                    "بلاغت و نثر" to "واژگان و نوشتار C2",
                    "یادآوری فعال" to "فارسی به فرانسوی",
                    "استادی بلاغت C2" to "تسلط بر ظرافت‌ها"
                ),
                vocabSetA = listOf(
                    "Subtilité" to "ظرافت موشکافانه",
                    "Éloquence" to "فصاحت و سخنوری",
                    "Paradoxe" to "پارادوکس / تناقض‌نما",
                    "Aigu" to "تیزبین / دقیق"
                ),
                vocabSetB = listOf(
                    "Dénouement" to "فرجام / گره‌گشایی",
                    "Indubitable" to "بی‌چون‌وچرا",
                    "Indispensable" to "حیاتی و ضروری",
                    "Quoique" to "هرچند / اگرچه"
                ),
                grammarDrills = listOf(
                    GrammarDrill("Si nous ___ anticipé cet obstacle, nous aurions agi plus tôt.", "اگر این مانع را پیش‌بینی کرده بودیم، زودتر اقدام می‌کردیم.", "avions", listOf("avons", "aurions", "ayons"), "در بخش شرطی غیرواقعی گذشته پس از Si همیشه Plus-que-parfait (avions anticipé) می‌آید."),
                    GrammarDrill("Avec cette remarque précise, vous avez mis dans le ___.", "با این نکته دقیق، مستقیم به هدف زدید.", "mille", listOf("cent", "pluie", "matin"), "«Mettre dans le mille» اصطلاح نیتیو به معنی دقیقاً به خال زدن است."),
                    GrammarDrill("___ ce problème soit complexe, nous trouverons une issue.", "اگرچه این مسئله پیچیده است، راه برون‌رفتی خواهیم یافت.", "Quoique", listOf("Parce que", "Donc", "Puisque"), "Quoique معادل ادبی Bien que است و همیشه Subjonctif (soit) می‌طلبد."),
                    GrammarDrill("Il ne fait aucun ___ que la persévérance forge l'excellence.", "کوچک‌ترین تردیدی نیست که پشتکار، برتری می‌آفریند.", "doute", listOf("outil", "film", "dénouement"), "Il ne fait aucun doute que = هیچ شکی نیست که.")
                ),
                sentenceBuilds = listOf(
                    SentenceBuild("با آن تحلیل دقیقاً به هدف زدید", listOf("Avec", "cette", "analyse,", "vous", "avez", "mis", "dans", "le", "mille"), listOf("ce", "cent"), "عبارتی کاملاً بومی و درخشان در فرانسوی."),
                    SentenceBuild("این ظرافت در ترجمه حیاتی است", listOf("Cette", "subtilité", "est", "indispensable", "en", "traduction"), listOf("ce", "bon"), "subtilité مؤنث است و cette می‌گیرد."),
                    SentenceBuild("اگرچه فرجام داستان غافلگیرکننده بود", listOf("Quoique", "le", "dénouement", "ait", "été", "inattendu"), listOf("a", "la"), "Subjonctif Passé (ait été) در سبک ادبی بسیار فاخر است."),
                    SentenceBuild("این پارادوکس نیازمند تاملی عمیق است", listOf("Ce", "paradoxe", "exige", "une", "réflexion", "approfondie"), listOf("cette", "un"), "réflexion approfondie = تامل عمیق و همه‌جانبه.")
                ),
                audioChoices = listOf(
                    AudioChoice("Si nous avions pris en compte ce paradoxe à temps, le dénouement aurait été tout autre.", "اگر به موقع این تناقض‌نما را در نظر گرفته بودیم، فرجام کار کاملاً متفاوت می‌شد.", listOf("همه‌چیز دقیقاً طبق برنامه پیش رفت.", "هیچ تناقضی در متن نبود.", "فردا درباره نتیجه تصمیم می‌گیریم."), "ساختار کامل شرطی گذشته سطح DALF C2."),
                    AudioChoice("Son éloquence et sa maîtrise subtile de l'ironie ont conquis l'auditoire.", "فصاحت و تسلط ظریف او بر طنز، مخاطبان را شیفته کرد.", listOf("مخاطبان سالن را زود ترک کردند.", "سخنرانی بسیار ساده و کوتاه بود.", "سخنران دچار تردید شد."), "conquérir l'auditoire = مخاطبان را مجذوب کردن."),
                    AudioChoice("Il ne fait aucun doute que la constance finit toujours par porter ses fruits.", "کوچک‌ترین تردیدی نیست که استمرار همیشه سرانجام به ثمر می‌نشیند.", listOf("استمرار نقشی در موفقیت ندارد.", "نتایج هنوز قابل بررسی نیستند.", "بهتر است روش دیگری امتحان کنیم."), "porter ses fruits = به ثمر نشستن.")
                ),
                writingDrills = listOf(
                    WritingDrill("کوچک‌ترین تردیدی وجود ندارد", "Il ne fait aucun doute", listOf("Il ne fait aucun doute"), "Il ne fait...", "عبارت طلایی و نیتیو در مقالات DALF C2."),
                    WritingDrill("این ظرافت بسیار کلیدی است", "Cette subtilité est indispensable", listOf("Cette subtilité est indispensable", "Cette subtilite est indispensable"), "Cette subtilité...", "دقت واژگانی در سطح C2.")
                ),
                speakDrills = listOf(
                    SpeakDrill("Il ne fait aucun doute que chaque subtilité compte", "کوچک‌ترین تردیدی نیست که هر ظرافتی اهمیت دارد", "با لحن مطمئن، پیوندهای صوتی دقیق و ریتم فاخر پاریسی بخوان."),
                    SpeakDrill("Quoique le défi soit complexe, nous mettrons dans le mille", "هرچند چالش پیچیده باشد، دقیقاً به هدف خواهیم زد", "تلفظ شفاف Subjonctif در گفتمان سطح C2.")
                )
            ).build(),
            CefrUnitBlueprint(
                id = "fr_c2_u2",
                number = 2,
                titleFa = "فلسفه، حقوق، مطبوعات و استادی DALF C2",
                subtitleFa = "متون حقوقی، تحلیل ژورنالیستی و آزمون جامع C2",
                grammarGuideFa = "در نگارش حقوقی و سرمقاله‌های فرانسوی، ربط‌دهنده‌هایی مانند «En vertu de» (به موجبِ)، «Toutefois» (با این همه) و ضمیر موصولی دقیق «dont» (که ... آن) ستون‌های انسجام متن در آزمون DALF C2 هستند.",
                timedTitleFa = "چالش تایمی نهایی فرانسوی C2 🏆",
                languageNameFa = LANG_FA,
                lessonTitles = listOf(
                    "گفتمان حقوقی و فلسفی" to "مفاهیم بنیادین C2",
                    "انسجام متنی پیشرفته" to "En vertu de و dont",
                    "شنیداری سرمقاله" to "تحلیل مطبوعاتی",
                    "نقد و سنتز علمی" to "واژگان و نوشتار C2",
                    "یادآوری فعال" to "فارسی به فرانسوی",
                    "تاج استادی DALF C2" to "آزمون جامع نهایی"
                ),
                vocabSetA = listOf(
                    "Légitimité" to "مشروعیت",
                    "Critère" to "معیار / ملاک",
                    "Prémisse" to "پیش‌فرض منطقی",
                    "En vertu de" to "به موجبِ"
                ),
                vocabSetB = listOf(
                    "Véracité" to "راستی و صحت",
                    "Biais" to "سوگیری",
                    "Souveraineté" to "حاکمیت",
                    "Consensus" to "اجماع"
                ),
                grammarDrills = listOf(
                    GrammarDrill("Le rapport, ___ la véracité a été établie, a suscité un vif débat.", "گزارشی که صحت آن اثبات شد، بحثی پرشور برانگیخت.", "dont", listOf("que", "qui", "où"), "ضمیر موصولی dont جایگزین ساختار با «de» (la véracité du rapport) می‌شود."),
                    GrammarDrill("___ vertu de l'accord conclu, chaque partie s'engage à la transparence.", "به موجب توافق منعقدشده، هر طرف به شفافیت متعهد می‌شود.", "En", listOf("Pour", "Sans", "Chez"), "En vertu de = به موجبِ (اصطلاح استاندارد حقوقی و دیپلماتیک)."),
                    GrammarDrill("Le journalisme rigoureux vise à neutraliser tout ___ cognitif.", "روزنامه‌نگاری دقیق می‌کوشد هرگونه سوگیری شناختی را خنثی کند.", "biais", listOf("consensus", "critère", "matin"), "biais cognitif = سوگیری شناختی (حرف s در پایان biais بی‌صداست)."),
                    GrammarDrill("Ce raisonnement repose sur une ___ particulièrement rigoureuse.", "این استدلال بر پیش‌فرضی بسیار دقیق و سخت‌گیرانه استوار است.", "prémisse", listOf("pluie", "pharmacie", "semaine"), "reposer sur une prémisse = بر پیش‌فرضی استوار بودن.")
                ),
                sentenceBuilds = listOf(
                    SentenceBuild("اجماع بر پایه معیارهای شفاف شکل گرفت", listOf("Le", "consensus", "s'est", "forgé", "sur", "des", "critères", "transparents"), listOf("la", "biais"), "se forger = شکل گرفتن و قوام یافتن."),
                    SentenceBuild("صحت این پژوهش بی‌چون‌وچراست", listOf("La", "véracité", "de", "cette", "étude", "est", "incontestable"), listOf("le", "ce"), "incontestable = بی‌چون‌وچرا و انکارناپذیر."),
                    SentenceBuild("باید سوگیری‌های پنهان را شناسایی کنیم", listOf("Nous", "devons", "déceler", "les", "biais", "implicites"), listOf("consensus", "matin"), "déceler = کشف و ردیابی کردن."),
                    SentenceBuild("این رویه مشروعیت نهادها را تقویت می‌کند", listOf("Cette", "pratique", "renforce", "la", "légitimité", "institutionnelle"), listOf("ce", "le"), "renforcer = تقویت و تحکیم کردن.")
                ),
                audioChoices = listOf(
                    AudioChoice("Un journalisme exigeant impose de recouper les sources afin de garantir la véracité et d'écarter tout biais.", "روزنامه‌نگاری سخت‌گیرانه مستلزم راستی‌آزمایی منابع برای تضمین صحت و کنار زدن هرگونه سوگیری است.", listOf("خبرنگاران نیازی به بررسی منابع ندارند.", "سرعت انتشار از دقت خبر مهم‌تر است.", "مطبوعات دیگر خواننده‌ای ندارند."), "recouper les sources = راستی‌آزمایی متقابل منابع."),
                    AudioChoice("En vertu du consensus obtenu, un cadre juridique d'application immédiate a été adopté.", "به موجب اجماع حاصل‌شده، چارچوبی حقوقی با اجرای فوری به تصویب رسید.", listOf("مذاکرات بدون نتیجه پایان یافت.", "قانون جدید سال آینده بررسی می‌شود.", "اختلاف‌نظرها همچنان باقی ماند."), "سبک رسمی حقوقی و دیپلماتیک در تراز DALF C2."),
                    AudioChoice("Toute prémisse philosophique doit se soumettre à l'examen critique de la raison.", "هر پیش‌فرض فلسفی باید در معرض ارزیابی انتقادی عقل قرار گیرد.", listOf("فلسفه ارتباطی با منطق ندارد.", "نتیجه‌گیری پیش از بحث کامل شد.", "این کتاب صرفاً تاریخی است."), "l'examen critique = ارزیابی و واکاوی انتقادی.")
                ),
                writingDrills = listOf(
                    WritingDrill("اجماع بر معیارهای شفاف استوار است", "Le consensus repose sur des critères transparents", listOf("Le consensus repose sur des critères transparents", "Le consensus repose sur des criteres transparents"), "Le consensus...", "جمله‌ای استوار در سطح DALF C2."),
                    WritingDrill("باید صحت منابع را تضمین کنیم", "Nous devons garantir la véracité des sources", listOf("Nous devons garantir la véracité des sources", "Nous devons garantir la veracite des sources"), "Nous devons garantir...", "مناسب مقالات تحلیلی و سرمقاله.")
                ),
                speakDrills = listOf(
                    SpeakDrill("En vertu du consensus obtenu, nous avançons avec rigueur et clarté", "به موجب اجماع حاصل‌شده، با دقت و شفافیت پیش می‌رویم", "تبریک! به اوج فصاحت و تسلط فرانسوی DALF C2 رسیدی."),
                    SpeakDrill("La véracité et l'esprit critique sont les piliers d'une société libre", "راستی و تفکر انتقادی ستون‌های یک جامعه آزادند", "خوانش مسلط و طبیعی در تراز گویندگان ارشد پاریسی.")
                )
            ).build()
        )
    )
}
