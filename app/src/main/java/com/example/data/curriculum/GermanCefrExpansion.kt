package com.example.data.curriculum

import com.example.data.model.CourseLevel
import com.example.data.model.CourseSection
import com.example.data.model.UnitItem

/**
 * Rich expansion units (A1.4, A2.2, B1.2) + complete CEFR C2 Mastery section (Goethe C2 GDS) for German.
 */
internal object GermanCefrExpansion {

    private const val LANG_FA = "آلمانی"

    fun a1Unit4(): UnitItem = CefrUnitBlueprint(
        id = "de_a1_u3",
        number = 4,
        titleFa = "ساعت، روزهای هفته و برنامه روزانه",
        subtitleFa = "زمان‌گویی، افعال جداشدنی (aufstehen) و روزمره",
        grammarGuideFa = "در آلمانی برخی افعال پیشوند جداشدنی دارند (مثل aufstehen = بیدار شدن): پیشوند در جمله خبری به انتهای جمله می‌رود! «Ich stehe um sieben Uhr auf.» برای ساعت از حرف اضافه «um» استفاده می‌کنیم.",
        timedTitleFa = "چالش تایمی آلمانی A1 • یونیت ۴",
        languageNameFa = LANG_FA,
        lessonTitles = listOf(
            "زمان و روزها" to "ساعت و تقویم آلمانی",
            "افعال جداشدنی" to "aufstehen و anfangen",
            "شنیداری روزمره" to "برنامه صبح تا شب",
            "خانه و کار" to "واژگان و نوشتار",
            "یادآوری فعال" to "فارسی به آلمانی",
            "استادی یونیت ۴" to "تسلط کامل Goethe A1"
        ),
        vocabSetA = listOf(
            "Heute" to "امروز",
            "Morgen" to "فردا / صبح",
            "Uhr" to "ساعت",
            "Woche" to "هفته"
        ),
        vocabSetB = listOf(
            "Arbeit" to "کار",
            "Haus" to "خانه",
            "Früh" to "زود",
            "Abend" to "عصر / شب"
        ),
        grammarDrills = listOf(
            GrammarDrill("Wie spät ___ es?", "ساعت چند است؟", "ist", listOf("bin", "sind", "hat"), "Wie spät ist es? رایج‌ترین سوال برای پرسیدن ساعت در آلمانی است."),
            GrammarDrill("Ich stehe ___ sieben Uhr auf.", "ساعت هفت بیدار می‌شوم.", "um", listOf("in", "an", "auf"), "قبل از ساعت دقیق همیشه حرف اضافه um می‌آید."),
            GrammarDrill("Der Kurs fängt um neun Uhr ___.", "کلاس ساعت نه شروع می‌شود.", "an", listOf("auf", "mit", "zu"), "فعل anfangen جداشدنی است؛ پیشوند an به پایان جمله می‌رود."),
            GrammarDrill("Am ___ lerne ich gern Deutsch.", "عصرها دوست دارم آلمانی یاد بگیرم.", "Abend", listOf("Uhr", "Woche", "Früh"), "برای بخش‌های روز از am استفاده می‌کنیم: am Morgen / am Abend.")
        ),
        sentenceBuilds = listOf(
            SentenceBuild("ساعت هشت است", listOf("Es", "ist", "acht", "Uhr"), listOf("sind", "um"), "جمله استاندارد اعلام ساعت در آلمانی."),
            SentenceBuild("ساعت هفت بیدار می‌شوم", listOf("Ich", "stehe", "um", "sieben", "Uhr", "auf"), listOf("an", "in"), "پیشوند جداشدنی auf در انتهای جمله قرار می‌گیرد."),
            SentenceBuild("امروز زود به خانه می‌روم", listOf("Heute", "gehe", "ich", "früh", "nach", "Hause"), listOf("Morgen", "in"), "وقتی قید زمان اول جمله می‌آید، فعل (gehe) در جایگاه دوم می‌ماند!"),
            SentenceBuild("فردا کار من ساعت نه شروع می‌شود", listOf("Morgen", "fängt", "meine", "Arbeit", "um", "neun", "an"), listOf("auf", "mein"), "Arbeit مؤنث است بنابراین meine Arbeit می‌گیرد.")
        ),
        audioChoices = listOf(
            AudioChoice("Entschuldigung, wie spät ist es jetzt?", "ببخشید، الان ساعت چند است؟", listOf("ایستگاه کجاست؟", "امروز چندشنبه است؟", "قیمتش چقدر است؟"), "jetzt به معنی «الان» است."),
            AudioChoice("Ich arbeite von Montag bis Freitag.", "من از دوشنبه تا جمعه کار می‌کنم.", listOf("شنبه و یکشنبه کار می‌کنم.", "امروز تعطیل هستم.", "هر شب مطالعه می‌کنم."), "von ... bis ... = از ... تا ... ."),
            AudioChoice("Am Abend lese ich ein Buch zu Hause.", "عصرها در خانه کتاب می‌خوانم.", listOf("صبح زود به پارک می‌روم.", "فردا مهمان داریم.", "این کتاب خیلی سنگین است."), "zu Hause = در خانه (سکون) / nach Hause = به خانه (حرکت).")
        ),
        writingDrills = listOf(
            WritingDrill("ساعت چند است؟", "Wie spät ist es?", listOf("Wie spät ist es?", "Wie spat ist es?", "Wie spaet ist es?"), "Wie spät...", "عبارت کلیدی برای پرسش زمان."),
            WritingDrill("ساعت هفت بیدار می‌شوم", "Ich stehe um sieben Uhr auf", listOf("Ich stehe um sieben Uhr auf"), "Ich stehe um...", "تمرین عالی برای فعل جداشدنی aufstehen.")
        ),
        speakDrills = listOf(
            SpeakDrill("Ich stehe jeden Morgen um sieben Uhr auf", "هر صبح ساعت هفت بیدار می‌شوم", "صدای st در ابتدای stehe مانند «شت» تلفظ می‌شود: شتِی‌ئه."),
            SpeakDrill("Am Abend lerne ich zu Hause Deutsch", "عصرها در خانه آلمانی یاد می‌گیرم", "ریتم طبیعی جمله با فعل در جایگاه دوم.")
        )
    ).build()

    fun a2Unit2(): UnitItem = CefrUnitBlueprint(
        id = "de_a2_u2",
        number = 2,
        titleFa = "خرید، آدرس‌یابی و سلامتی",
        subtitleFa = "مغازه‌ها، جهت‌ها، حالت Dativ و پزشک",
        grammarGuideFa = "در آلمانی برای بیان مکان ثابت و جهت با حروف اضافه مانند «mit» و «bei» و «zu» از حالت Dativ استفاده می‌کنیم: der/das → dem و die → der (مثلاً zum Arzt = به مطب پزشک، in der Apotheke = در داروخانه).",
        timedTitleFa = "چالش تایمی آلمانی A2 • یونیت ۲",
        languageNameFa = LANG_FA,
        lessonTitles = listOf(
            "خرید و شهر" to "مغازه و داروخانه",
            "آدرس و Dativ" to "چپ، راست و پزشک",
            "شنیداری در شهر" to "مسیریابی واقعی",
            "آب‌وهوا و سلامتی" to "واژگان و نوشتار",
            "یادآوری فعال" to "فارسی به آلمانی",
            "استادی A2" to "تسلط بر زندگی روزمره"
        ),
        vocabSetA = listOf(
            "Apotheke" to "داروخانه",
            "Links" to "چپ",
            "Rechts" to "راست",
            "Arzt" to "پزشک"
        ),
        vocabSetB = listOf(
            "Wetter" to "آب‌وهوا",
            "Regen" to "باران",
            "Günstig" to "به‌صرفه / ارزان",
            "Termin" to "وقت ملاقات / نوبت"
        ),
        grammarDrills = listOf(
            GrammarDrill("Gehen Sie geradeaus und dann nach ___.", "مستقیم بروید و سپس به راست بپیچید.", "rechts", listOf("Wetter", "Arzt", "Regen"), "nach rechts = به سمت راست / nach links = به سمت چپ."),
            GrammarDrill("Ich brauche einen ___ beim Arzt.", "نیاز به یک نوبت نزد پزشک دارم.", "Termin", listOf("Regen", "Links", "Wetter"), "Termin (مذکر) در حالت مفعولی Akkusativ می‌شود einen Termin."),
            GrammarDrill("Die Apotheke ist neben ___ Bank.", "داروخانه کنار بانک است.", "der", listOf("die", "das", "den"), "Bank مؤنث است و در حالت Dativ (مکان ثابت) die تبدیل به der می‌شود."),
            GrammarDrill("Das Wetter ist heute sehr ___.", "آب‌وهوا امروز خیلی آفتابی است.", "sonnig", listOf("links", "Termin", "Apotheke"), "sonnig = آفتابی، regnerisch = بارانی.")
        ),
        sentenceBuilds = listOf(
            SentenceBuild("مستقیم بروید و بعد به چپ بپیچید", listOf("Gehen", "Sie", "geradeaus", "und", "dann", "links"), listOf("Arzt", "Regen"), "فرمان محترمانه در آلمانی با فعل + Sie ساخته می‌شود."),
            SentenceBuild("من یک نوبت پزشک دارم", listOf("Ich", "habe", "einen", "Termin", "beim", "Arzt"), listOf("ein", "Wetter"), "bei + dem به beim ادغام می‌شود."),
            SentenceBuild("این کت خیلی به‌صرفه است", listOf("Dieser", "Mantel", "ist", "sehr", "günstig"), listOf("Diese", "Regen"), "günstig مودبانه‌تر و مثبت‌تر از billig است."),
            SentenceBuild("داروخانه نزدیک ایستگاه است", listOf("Die", "Apotheke", "ist", "in", "der", "Nähe"), listOf("das", "links"), "in der Nähe = در همین نزدیکی.")
        ),
        audioChoices = listOf(
            AudioChoice("Entschuldigung, wo finde ich hier eine Apotheke?", "ببخشید، اینجا کجا می‌توانم داروخانه پیدا کنم؟", listOf("داروخانه ساعت چند بسته می‌شود؟", "قیمت این دارو چقدر است؟", "حالم خیلی خوب است."), "wo finde ich...? عبارتی بسیار بومی برای پرسیدن آدرس است."),
            AudioChoice("Kann ich hier mit Karte bezahlen?", "آیا می‌توانم اینجا با کارت پرداخت کنم؟", listOf("آیا تخفیف دارید؟", "این مغازه کجاست؟", "لطفاً رسید بدهید."), "mit Karte bezahlen = پرداخت با کارت بانکی."),
            AudioChoice("Heute regnet es stark, nimm bitte einen Regenschirm mit.", "امروز باران شدیدی می‌بارد، لطفاً یک چتر همراه ببر.", listOf("امروز هوا کاملاً آفتابی است.", "فردا خیلی گرم می‌شود.", "قطار تاخیر دارد."), "mitnehmen فعل جداشدنی به معنی همراه بردن است.")
        ),
        writingDrills = listOf(
            WritingDrill("آیا می‌توانم با کارت پرداخت کنم؟", "Kann ich mit Karte bezahlen?", listOf("Kann ich mit Karte bezahlen?", "Kann ich mit Karte bezahlen"), "Kann ich mit...", "در آلمان پرسش بسیار مهمی در فروشگاه‌هاست!"),
            WritingDrill("من یک نوبت دارم", "Ich habe einen Termin", listOf("Ich habe einen Termin"), "Ich habe einen...", "حالت مفعولی مذکر: einen Termin.")
        ),
        speakDrills = listOf(
            SpeakDrill("Entschuldigung, wie komme ich zur Apotheke?", "ببخشید، چطور می‌توانم به داروخانه بروم؟", "zu + der (مؤنث Dativ) همیشه می‌شود zur."),
            SpeakDrill("Ich möchte bitte einen Termin beim Arzt vereinbaren", "مایلم لطفاً یک نوبت نزد پزشک رزرو کنم", "vereinbaren = تنظیم و هماهنگ کردن نوبت.")
        )
    ).build()

    fun b1Unit2(): UnitItem = CefrUnitBlueprint(
        id = "de_b1_u2",
        number = 2,
        titleFa = "رسانه، فناوری و روایت‌گری (Präteritum)",
        subtitleFa = "اخبار، زندگی دیجیتال و گذشته مکتوب Präteritum",
        grammarGuideFa = "در آلمانی، افعال «sein» (war)، «haben» (hatte) و افعال کمکی وجهی (konnte، musste، wollte) حتی در گفتار روزمره به جای Perfekt در زمان گذشته ساده (Präteritum) به کار می‌روند.",
        timedTitleFa = "چالش تایمی آلمانی B1 • یونیت ۲",
        languageNameFa = LANG_FA,
        lessonTitles = listOf(
            "دنیای دیجیتال" to "رسانه و اپلیکیشن",
            "گذشته Präteritum" to "war، hatte و konnte",
            "شنیداری گزارش خبری" to "درک اخبار و فرهنگ",
            "فرهنگ و کتاب" to "واژگان و نوشتار",
            "یادآوری فعال" to "فارسی به آلمانی",
            "استادی B1" to "تسلط بر روایت و رسانه"
        ),
        vocabSetA = listOf(
            "Nachrichten" to "اخبار",
            "Bildschirm" to "صفحه‌نمایش",
            "Kultur" to "فرهنگ",
            "Werkzeug" to "ابزار"
        ),
        vocabSetB = listOf(
            "Erfahrung" to "تجربه",
            "Erinnerung" to "خاطره",
            "Vorteil" to "مزیت",
            "Alltag" to "زندگی روزمره"
        ),
        grammarDrills = listOf(
            GrammarDrill("Gestern ___ ich leider keine Zeit für das Kino.", "دیروز متأسفانه وقت رفتن به سینما نداشتم.", "hatte", listOf("habe", "war", "bin"), "گذشته ساده فعل haben برای ich برابر با hatte است."),
            GrammarDrill("Als Kind ___ ich jeden Tag spannende Geschichten lesen.", "در کودکی می‌توانستم هر روز داستان‌های هیجان‌انگیز بخوانم.", "konnte", listOf("kann", "hatte", "war"), "گذشته ساده فعل können برای ich برابر با konnte است."),
            GrammarDrill("Obwohl das Wetter schlecht ___, besuchten wir das Museum.", "اگرچه هوا بد بود، از موزه بازدید کردیم.", "war", listOf("ist", "bin", "hatte"), "در جمله پیرو با obwohl فعل صرف‌شده (war) به آخر جمله می‌رود."),
            GrammarDrill("Digitale Medien bieten viele ___ im Alltag.", "رسانه‌های دیجیتال مزایای زیادی در زندگی روزمره ارائه می‌دهند.", "Vorteile", listOf("Nachrichten", "Kultur", "Bildschirm"), "جمع Vorteil می‌شود Vorteile.")
        ),
        sentenceBuilds = listOf(
            SentenceBuild("دیروز وقت زیادی نداشتم", listOf("Gestern", "hatte", "ich", "nicht", "viel", "Zeit"), listOf("habe", "war"), "با آمدن Gestern در ابتدا، فعل hatte در جایگاه دوم قرار می‌گیرد."),
            SentenceBuild("رسانه‌ها زندگی روزمره را تغییر می‌دهند", listOf("Medien", "verändern", "unseren", "Alltag"), listOf("Alltags", "war"), "Alltag مذکر است و در حالت Akkusativ می‌شود unseren Alltag."),
            SentenceBuild("این یک تجربه فراموش‌نشدنی بود", listOf("Das", "war", "eine", "unvergessliche", "Erfahrung"), listOf("ein", "hatte"), "Erfahrung با پسوند -ung مؤنث است."),
            SentenceBuild("با وجود باران از موزه دیدن کردیم", listOf("Trotz", "des", "Regens", "besuchten", "wir", "das", "Museum"), listOf("der", "den"), "حرف اضافه trotz حالت اضافی (Genitiv) می‌طلبد: des Regens.")
        ),
        audioChoices = listOf(
            AudioChoice("Früher lasen viele Menschen morgens eine gedruckte Zeitung.", "قبلاً بسیاری از مردم صبح‌ها روزنامه چاپی می‌خواندند.", listOf("امروزه هیچ‌کس خبر نمی‌خواند.", "این روزنامه خیلی ارزان است.", "من هر شب اخبار تلویزیون را می‌بینم."), "lasen گذشته Präteritum فعل lesen است."),
            AudioChoice("Obwohl die Technologie hilfreich ist, sollten wir Pausen machen.", "اگرچه فناوری کمک‌کننده است، باید استراحت هم بکنیم.", listOf("فناوری اصلاً مفید نیست.", "ما هرگز نباید استراحت کنیم.", "این برنامه رایگان است."), "جمله‌ای نمونه برای آزمون Goethe B1."),
            AudioChoice("Diese Reise bleibt mir immer in schöner Erinnerung.", "این سفر همیشه در خاطره خوش من خواهد ماند.", listOf("سفر خیلی خسته‌کننده بود.", "ما پرواز را از دست دادیم.", "هفته آینده دوباره می‌رویم."), "in Erinnerung bleiben = در خاطر ماندن.")
        ),
        writingDrills = listOf(
            WritingDrill("دیروز وقت نداشتم", "Gestern hatte ich keine Zeit", listOf("Gestern hatte ich keine Zeit", "Ich hatte gestern keine Zeit"), "Gestern hatte...", "استفاده طبیعی از Präteritum فعل haben."),
            WritingDrill("این یک مزیت بزرگ است", "Das ist ein großer Vorteil", listOf("Das ist ein großer Vorteil", "Das ist ein grosser Vorteil"), "Das ist ein...", "حرف ß در großer مانند «س» تیز است.")
        ),
        speakDrills = listOf(
            SpeakDrill("Obwohl ich wenig Zeit hatte, habe ich jeden Tag geübt", "اگرچه وقت کمی داشتم، هر روز تمرین کردم", "ترکیب بی‌نقص جمله پیرو obwohl با زمان گذشته."),
            SpeakDrill("Digitale Werkzeuge bieten große Vorteile im Alltag", "ابزارهای دیجیتال مزایای بزرگی در زندگی روزمره دارند", "تلفظ واضح و شمرده حروف ترکیبی آلمانی.")
        )
    ).build()

    fun buildSectionC2(): CourseSection = CourseSection(
        id = "de_sec_c2",
        level = CourseLevel.MASTERY,
        titleFa = "بخش ۶: تسلط نیتیو آلمانی (C2 • Goethe GDS)",
        subtitleFa = "Konjunktiv I، سبک آکادمیک، فلسفه، حقوق و اصطلاحات نیتیو",
        cefrStandardNameFa = "سطح استادی کامل (CEFR C2 • Goethe-Zertifikat C2)",
        startPointFa = "نگارش و سخنرانی دانشگاهی (C1)",
        endGoalFa = "درک و تولید بی‌نقص متون فلسفی، خبری (Konjunktiv I)، حقوقی و کنایه‌های بومی",
        targetVocabFa = "۱۰٬۰۰۰+ واژه، اصطلاح و ساختار بلاغی GDS C2",
        examEquivalentFa = "Goethe-Zertifikat C2 (Großes Deutsches Sprachdiplom)",
        canDoSkillsFa = listOf(
            "کاربرد دقیق وجه نقل‌قول غیرمستقیم (Konjunktiv I) در گزارش‌های خبری و علمی",
            "به‌کارگیری سبک اسمی (Nominalstil)، اصطلاحات بومی و استدلال فلسفی و حقوقی"
        ),
        units = listOf(
            CefrUnitBlueprint(
                id = "de_c2_u1",
                number = 1,
                titleFa = "نقل‌قول خبری (Konjunktiv I) و کنایه‌های بومی",
                subtitleFa = "گزارش بی‌طرفانه مطبوعاتی و اصطلاحات اصیل آلمانی",
                grammarGuideFa = "در روزنامه‌نگاری و متون آکادمیک آلمانی (مثل FAZ و Die Zeit)، برای نقل بی‌طرفانه گفته دیگران از «Konjunktiv I» استفاده می‌شود: er sei (او هست)، sie habe (او دارد)، es gebe (وجود دارد).",
                timedTitleFa = "چالش تایمی آلمانی C2 • یونیت ۱",
                languageNameFa = LANG_FA,
                lessonTitles = listOf(
                    "ظرافت‌ها و اصطلاحات" to "Redewendungen سطح C2",
                    "وجه Konjunktiv I" to "نقل‌قول خبری بی‌طرف",
                    "شنیداری مطبوعاتی" to "گزارش رادیویی آلمان",
                    "تحلیل و کنایه" to "واژگان و نوشتار C2",
                    "یادآوری فعال" to "فارسی به آلمانی",
                    "استادی مطبوعات C2" to "تسلط بر نقل‌قول و کنایه"
                ),
                vocabSetA = listOf(
                    "Nuance" to "ظرافت معنایی",
                    "Ausdruckskraft" to "قدرت بیان",
                    "Stichhaltig" to "مستدل و محکم",
                    "Zweifellos" to "بی‌تردید"
                ),
                vocabSetB = listOf(
                    "Widerspruch" to "تناقض / اعتراض",
                    "Weitreichend" to "گسترده و دوربرد",
                    "Unumgänglich" to "اجتناب‌ناپذیر",
                    "Kernpunkt" to "نکته محوری"
                ),
                grammarDrills = listOf(
                    GrammarDrill("Die Expertin betonte, diese Reform ___ langfristig unumgänglich.", "کارشناس تأکید کرد که این اصلاحات در بلندمدت اجتناب‌ناپذیر است.", "sei", listOf("ist", "war", "bist"), "در نقل‌قول غیرمستقیم رسمی، شکل Konjunktiv I فعل sein برابر با sei است."),
                    GrammarDrill("Dem Bericht zufolge ___ das Projekt weitreichende Folgen.", "بر اساس گزارش، این پروژه پیامدهای گسترده‌ای دارد.", "habe", listOf("hat", "hatte", "habt"), "Konjunktiv I فعل haben برای سوم شخص مفرد برابر با habe است."),
                    GrammarDrill("Mit diesem Argument haben Sie den Nagel auf den ___ getroffen.", "با این استدلال دقیقاً به خال زدید (دقیقاً درست گفتید).", "Kopf", listOf("Tisch", "Punkt", "Kern"), "«Den Nagel auf den Kopf treffen» اصطلاح نیتیو بسیار مشهور آلمانی است."),
                    GrammarDrill("Ihre Begründung ist ausgesprochen ___ und überzeugend.", "استدلال شما به‌طرز چشمگیری محکم و متقاعدکننده است.", "stichhaltig", listOf("weit", "klein", "kalt"), "ein stichhaltiges Argument = استدلالی استوار و بی‌خدشه.")
                ),
                sentenceBuilds = listOf(
                    SentenceBuild("او گفت که این راه‌حل اجتناب‌ناپذیر است", listOf("Sie", "sagte,", "diese", "Lösung", "sei", "unumgänglich"), listOf("ist", "war"), "کاربرد شفاف و خبری Konjunktiv I."),
                    SentenceBuild("بی‌تردید این نکته محوری بحث است", listOf("Zweifellos", "ist", "dies", "der", "Kernpunkt", "der", "Debatte"), listOf("die", "das"), "Kernpunkt در آلمانی مذکر است: der Kernpunkt."),
                    SentenceBuild("این تصمیم پیامدهای گسترده‌ای دارد", listOf("Diese", "Entscheidung", "hat", "weitreichende", "Folgen"), listOf("Dieser", "Folge"), "weitreichende Folgen = پیامدهای دوربرد."),
                    SentenceBuild("هر ظرافتی در ترجمه اهمیت دارد", listOf("Jede", "Nuance", "spielt", "beim", "Übersetzen", "eine", "Rolle"), listOf("Jeder", "Rollen"), "eine Rolle spielen = نقش ایفا کردن.")
                ),
                audioChoices = listOf(
                    AudioChoice("Der Minister erklärte, es gebe derzeit keinen Anlass zur Sorge, dennoch bleibe Wachsamkeit geboten.", "وزیر اظهار داشت که در حال حاضر جای نگرانی نیست، با این حال هوشیاری همچنان ضروری است.", listOf("وزیر از سمت خود استعفا داد.", "وضعیت به طور کامل اضطراری اعلام شد.", "گزارش نهایی هنوز منتشر نشده است."), "سه فعل Konjunktiv I در یک جمله خبری اصیل: gebe و bleibe!"),
                    AudioChoice("Trotz gewisser Widersprüche erwies sich der Entwurf als bemerkenswert stichhaltig.", "با وجود برخی تناقض‌ها، پیش‌نویس به‌طرز قابل توجهی مستدل از آب درآمد.", listOf("پیش‌نویس به طور کامل رد شد.", "هیچ‌کس متن را مطالعه نکرد.", "جلسه به ماه آینده موکول شد."), "sich erweisen als = معلوم شدن / از آب درآمدن."),
                    AudioChoice("Mit dieser klaren Analyse haben Sie den Nagel auf den Kopf getroffen.", "با این تحلیل روشن دقیقاً به هدف زدید.", listOf("تحلیل شما کاملاً اشتباه است.", "لطفاً موضوع را عوض کنید.", "این گزارش هنوز ناقص است."), "اصطلاحی کاملاً نیتیو و پرکاربرد در محیط حرفه‌ای آلمان.")
                ),
                writingDrills = listOf(
                    WritingDrill("بی‌تردید این نکته محوری است", "Zweifellos ist das der Kernpunkt", listOf("Zweifellos ist das der Kernpunkt", "Zweifellos ist dies der Kernpunkt"), "Zweifellos...", "شروعی مقتدرانه برای مقاله C2."),
                    WritingDrill("او تأکید کرد که این اصلاحات ضروری است", "Er betonte, diese Reform sei notwendig", listOf("Er betonte, diese Reform sei notwendig", "Er betonte, diese Reform sei unumgänglich"), "Er betonte...", "استفاده بی‌نقص از Konjunktiv I.")
                ),
                speakDrills = listOf(
                    SpeakDrill("Zweifellos erfordert eine fundierte Debatte jede sprachliche Nuance", "بی‌تردید یک مناظره عمیق نیازمند هر ظرافت زبانی است", "تلفظ واضح و رسمی در سطح Goethe C2."),
                    SpeakDrill("Die Forscherin erklärte, dieser Ansatz sei langfristig unumgänglich", "پژوهشگر توضیح داد که این رویکرد در بلندمدت اجتناب‌ناپذیر است", "تاکید آرام روی sei برای القای لحن بی‌طرف خبری.")
                )
            ).build(),
            CefrUnitBlueprint(
                id = "de_c2_u2",
                number = 2,
                titleFa = "فلسفه، حقوق و تاج استادی GDS C2",
                subtitleFa = "سبک اسمی (Nominalstil)، حقوق مدنی و اندیشه انتقادی",
                grammarGuideFa = "در متون حقوقی و فلسفی آلمانی، سبک اسمی (Nominalstil) با حروف اضافه Genitiv مانند «Angesichts» (با توجه به)، «Infolge» (در پیِ) و «Ungeachtet» (صرف‌نظر از) فشردگی و دقت بالایی می‌سازد.",
                timedTitleFa = "چالش تایمی نهایی آلمانی C2 🏆",
                languageNameFa = LANG_FA,
                lessonTitles = listOf(
                    "واژگان فلسفه و حقوق" to "مفاهیم بنیادین C2",
                    "حروف اضافه Genitiv" to "Angesichts و Ungeachtet",
                    "شنیداری همایش علمی" to "سخنرانی دانشگاهی",
                    "نگارش سبک اسمی" to "Nominalstil و دقت",
                    "یادآوری فعال" to "فارسی به آلمانی",
                    "تاج استادی Goethe C2" to "آزمون جامع نهایی"
                ),
                vocabSetA = listOf(
                    "Rechtsstaat" to "حکومت قانون",
                    "Erkenntnis" to "شناخت / یافته علمی",
                    "Maßstab" to "معیار / مقیاس",
                    "Prämisse" to "پیش‌فرض منطقی"
                ),
                vocabSetB = listOf(
                    "Objektivität" to "عینیت / بی‌طرفی",
                    "Vorurteil" to "پیش‌داوری",
                    "Konsens" to "اجماع",
                    "Verantwortungsbewusstsein" to "حس مسئولیت‌پذیری"
                ),
                grammarDrills = listOf(
                    GrammarDrill("___ der jüngsten Erkenntnisse müssen wir die Prämisse überdenken.", "با توجه به یافته‌های اخیر باید پیش‌فرض را بازنگری کنیم.", "Angesichts", listOf("Mit", "Von", "Durch"), "Angesichts + Genitiv = با توجه به / در برابرِ."),
                    GrammarDrill("___ aller Bedenken wurde schließlich ein tragfähiger Konsens erzielt.", "صرف‌نظر از همه نگرانی‌ها، سرانجام اجماعی پایدار حاصل شد.", "Ungeachtet", listOf("Weil", "Obwohl", "Damit"), "Ungeachtet + Genitiv = صرف‌نظر از / بدون اعتنا به."),
                    GrammarDrill("Wissenschaftliche ___ verlangt den konsequenten Abbau von Vorurteilen.", "عینیت علمی مستلزم کنار گذاشتن پیوسته پیش‌داوری‌هاست.", "Objektivität", listOf("Rechtsstaat", "Maßstab", "Konsens"), "Objektivität = بی‌طرفی و عینیت علمی."),
                    GrammarDrill("Jede Norm muss sich am ___ der Gerechtigkeit messen lassen.", "هر هنجاری باید با معیار عدالت سنجیده شود.", "Maßstab", listOf("Vorurteil", "Prämisse", "Erkenntnis"), "sich messen lassen an = سنجیده شدن بر اساسِ.")
                ),
                sentenceBuilds = listOf(
                    SentenceBuild("با توجه به یافته‌های جدید رویکرد را اصلاح می‌کنیم", listOf("Angesichts", "neuer", "Erkenntnisse", "passen", "wir", "den", "Ansatz", "an"), listOf("auf", "der"), "anpassen فعل جداشدنی به معنی تطبیق دادن است."),
                    SentenceBuild("اجماع پایدار بر بی‌طرفی استوار است", listOf("Ein", "tragfähiger", "Konsens", "beruht", "auf", "Objektivität"), listOf("Eine", "in"), "beruhen auf = استوار بودن بر."),
                    SentenceBuild("باید بر پیش‌داوری‌ها غلبه کنیم", listOf("Wir", "müssen", "Vorurteile", "konsequent", "überwinden"), listOf("überwand", "Konsens"), "überwinden = غلبه کردن بر."),
                    SentenceBuild("حس مسئولیت‌پذیری ستون جامعه است", listOf("Verantwortungsbewusstsein", "bildet", "das", "Fundament", "der", "Gesellschaft"), listOf("die", "ein"), "کلمات مرکب طولانی زیبایی ساختار زبان آلمانی هستند!")
                ),
                audioChoices = listOf(
                    AudioChoice("Angesichts des raschen technologischen Wandels gewinnt ethisches Verantwortungsbewusstsein enorm an Bedeutung.", "با توجه به تحول سریع فناوری، حس مسئولیت‌پذیری اخلاقی اهمیتی فوق‌العاده می‌یابد.", listOf("فناوری هیچ تأثیری بر اخلاق ندارد.", "تغییرات فناوری بسیار کند شده است.", "این پژوهش فقط به اقتصاد می‌پردازد."), "ساختار اصیل و غنی مقالات دانشگاهی آلمان."),
                    AudioChoice("Ungeachtet anfänglicher Skepsis führte der offene Dialog zu einem breiten gesellschaftlichen Konsens.", "صرف‌نظر از تردیدهای اولیه، گفتگوی باز به اجماع گسترده اجتماعی انجامید.", listOf("گفتگو به دلیل اختلافات متوقف شد.", "همه از ابتدا موافق بودند.", "گزارش نهایی منتشر نخواهد شد."), "anfängliche Skepsis = تردیدهای اولیه."),
                    AudioChoice("Wahre Erkenntnis beginnt dort, wo man eigene Prämissen kritisch hinterfragt.", "شناخت حقیقی از جایی آغاز می‌شود که انسان پیش‌فرض‌های خود را نقادانه به پرسش بکشد.", listOf("هیچ نیازی به پرسشگری نیست.", "پیش‌فرض‌ها هرگز تغییر نمی‌کنند.", "این جمله مربوط به آزمایشگاه است."), "hinterfragen = نقادانه به چالش کشیدن و پرسشگری کردن.")
                ),
                writingDrills = listOf(
                    WritingDrill("باید بر پیش‌داوری‌ها غلبه کنیم", "Wir müssen Vorurteile überwinden", listOf("Wir müssen Vorurteile überwinden", "Wir mussen Vorurteile uberwinden"), "Wir müssen...", "جمله‌ای استوار در سطح C2."),
                    WritingDrill("با توجه به یافته‌های جدید", "Angesichts neuer Erkenntnisse", listOf("Angesichts neuer Erkenntnisse"), "Angesichts...", "ساختار کلیدی سبک اسمی Genitiv.")
                ),
                speakDrills = listOf(
                    SpeakDrill("Angesichts neuer Erkenntnisse sollten wir unsere Prämissen stets hinterfragen", "با توجه به یافته‌های جدید باید همواره پیش‌فرض‌هایمان را نقادانه بسنجیم", "تبریک! به سطح استادی کامل آلمانی Goethe C2 رسیدی."),
                    SpeakDrill("Ein starker Rechtsstaat beruht auf Objektivität und Verantwortungsbewusstsein", "یک حکومت قانون نیرومند بر عینیت و مسئولیت‌پذیری استوار است", "تلفظ روان واژگان مرکب آلمانی با استرس دقیق.")
                )
            ).build()
        )
    )
}
