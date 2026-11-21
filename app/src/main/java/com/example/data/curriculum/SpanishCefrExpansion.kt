package com.example.data.curriculum

import com.example.data.model.CourseLevel
import com.example.data.model.CourseSection
import com.example.data.model.UnitItem

/**
 * Rich expansion units (A1.4, A2.2, B1.2) + complete CEFR C2 Mastery section (DELE C2) for Spanish.
 */
internal object SpanishCefrExpansion {

    private const val LANG_FA = "اسپانیایی"

    fun a1Unit4(): UnitItem = CefrUnitBlueprint(
        id = "es_a1_u3",
        number = 4,
        titleFa = "اعداد، ساعت و برنامه روزانه",
        subtitleFa = "زمان‌سنجی، روزهای هفته و افعال روزمره",
        grammarGuideFa = "برای گفتن ساعت در اسپانیایی از «Son las ...» (برای ۲ به بعد) و «Es la una» (برای ساعت ۱) استفاده می‌کنیم. افعال باقاعده مختوم به -ar در اول شخص به -o ختم می‌شوند: estudio، trabajo.",
        timedTitleFa = "چالش تایمی اسپانیایی A1 • یونیت ۴",
        languageNameFa = LANG_FA,
        lessonTitles = listOf(
            "زمان و روزهای هفته" to "ساعت و تقویم",
            "افعال روزمره (-ar)" to "کار، مطالعه و استراحت",
            "شنیداری برنامه روزانه" to "گفتگو درباره زمان",
            "خانواده و خانه" to "واژگان و نوشتار",
            "یادآوری فعال" to "فارسی به اسپانیایی",
            "استادی یونیت ۴" to "تسلط کامل A1"
        ),
        vocabSetA = listOf(
            "Hoy" to "امروز",
            "Mañana" to "فردا / صبح",
            "Hora" to "ساعت",
            "Semana" to "هفته"
        ),
        vocabSetB = listOf(
            "Trabajo" to "کار",
            "Casa" to "خانه",
            "Temprano" to "زود",
            "Noche" to "شب"
        ),
        grammarDrills = listOf(
            GrammarDrill("¿Qué ___ es?", "ساعت چند است؟", "hora", listOf("semana", "casa", "noche"), "¿Qué hora es? استانداردترین پرسش برای ساعت است."),
            GrammarDrill("___ las ocho de la mañana.", "ساعت هشت صبح است.", "Son", listOf("Es", "Soy", "Está"), "برای ساعت ۲ تا ۱۲ همیشه از فعل جمع Son las استفاده می‌کنیم."),
            GrammarDrill("Yo ___ español todos los días.", "من هر روز اسپانیایی مطالعه می‌کنم.", "estudio", listOf("estudia", "estudias", "estudian"), "صرف فعل estudiar برای Yo برابر با estudio است."),
            GrammarDrill("Ella llega ___ a casa.", "او زود به خانه می‌رسد.", "temprano", listOf("semana", "hora", "hoy"), "temprano یعنی زود و tarde یعنی دیر.")
        ),
        sentenceBuilds = listOf(
            SentenceBuild("ساعت هشت صبح است", listOf("Son", "las", "ocho", "de", "la", "mañana"), listOf("Es", "noche"), "de la mañana = صبح."),
            SentenceBuild("من هر روز کار می‌کنم", listOf("Yo", "trabajo", "todos", "los", "días"), listOf("trabaja", "hoy"), "todos los días یعنی هر روز."),
            SentenceBuild("فردا زود به خانه می‌روم", listOf("Mañana", "voy", "temprano", "a", "casa"), listOf("ayer", "hora"), "voy اول شخص مفرد فعل ir (رفتن) است."),
            SentenceBuild("امروز هفته جدید شروع می‌شود", listOf("Hoy", "empieza", "una", "nueva", "semana"), listOf("un", "noche"), "semana مؤنث است و una nueva می‌گیرد.")
        ),
        audioChoices = listOf(
            AudioChoice("¿A qué hora empieza tu clase mañana?", "کلاست فردا ساعت چند شروع می‌شود؟", listOf("کلاس تو کجاست؟", "امروز هوا چطور است؟", "خانه تو نزدیک است؟"), "¿A qué hora...? = چه ساعتی؟"),
            AudioChoice("Estudio español por la mañana y trabajo por la tarde.", "صبح اسپانیایی می‌خوانم و بعدازظهر کار می‌کنم.", listOf("شب‌ها اصلاً استراحت نمی‌کنم.", "امروز تعطیل هستم.", "هفته آینده سفر می‌روم."), "por la mañana = صبح‌ها / por la tarde = بعدازظهرها."),
            AudioChoice("Son las nueve y media de la noche.", "ساعت نه و نیم شب است.", listOf("ساعت هشت صبح است.", "فردا صبح زود است.", "یک ساعت دیگر می‌رسیم."), "y media یعنی «و نیم».")
        ),
        writingDrills = listOf(
            WritingDrill("ساعت چند است؟", "¿Qué hora es?", listOf("¿Qué hora es?", "Que hora es?", "Que hora es"), "¿Qué hora...", "پرتکرارترین سوال روزمره برای زمان."),
            WritingDrill("من هر روز اسپانیایی می‌خوانم", "Estudio español todos los días", listOf("Estudio español todos los días", "Yo estudio español todos los días", "Estudio espanol todos los dias"), "Estudio...", "جمله‌ای کامل در زمان حال ساده.")
        ),
        speakDrills = listOf(
            SpeakDrill("Son las ocho de la mañana", "ساعت هشت صبح است", "حرف ñ در mañana صدای «نی» نرم می‌دهد: مانیانا."),
            SpeakDrill("Estudio español todos los días", "هر روز اسپانیایی مطالعه می‌کنم", "ریتم روان و شفاف حروف صدادار را حفظ کن.")
        )
    ).build()

    fun a2Unit2(): UnitItem = CefrUnitBlueprint(
        id = "es_a2_u2",
        number = 2,
        titleFa = "خرید، آدرس‌یابی و سلامتی",
        subtitleFa = "مغازه‌ها، جهت‌ها، آب‌وهوا و ویزیت پزشک",
        grammarGuideFa = "در اسپانیایی برای بیان درد یا احساس جسمی از فعل «doler» (مثل Me duele la cabeza = سرم درد می‌کند) و برای آب‌وهوا از «Hace calor / Hace frío» (هوا گرم/سرد است) استفاده می‌کنیم.",
        timedTitleFa = "چالش تایمی اسپانیایی A2 • یونیت ۲",
        languageNameFa = LANG_FA,
        lessonTitles = listOf(
            "خرید و پوشاک" to "مغازه و تخفیف",
            "جهت‌ها و سلامتی" to "آدرس و پزشک",
            "شنیداری در شهر" to "پرسیدن مسیر",
            "آب‌وهوا و فصل‌ها" to "واژگان و نوشتار",
            "یادآوری فعال" to "فارسی به اسپانیایی",
            "استادی A2" to "تسلط کامل زندگی روزمره"
        ),
        vocabSetA = listOf(
            "Tienda" to "مغازه",
            "Derecha" to "راست",
            "Izquierda" to "چپ",
            "Farmacia" to "داروخانه"
        ),
        vocabSetB = listOf(
            "Médico" to "پزشک",
            "Calor" to "گرما",
            "Lluvia" to "باران",
            "Barato" to "ارزان"
        ),
        grammarDrills = listOf(
            GrammarDrill("Gira a la ___ después del parque.", "بعد از پارک به چپ بپیچ.", "izquierda", listOf("calor", "médico", "lluvia"), "a la izquierda = به چپ، a la derecha = به راست."),
            GrammarDrill("Hoy ___ mucho calor en Madrid.", "امروز در مادرید هوا خیلی گرم است.", "hace", listOf("es", "está", "tiene"), "برای گرما و سرمای هوا همیشه از فعل hacer (hace calor / frío) استفاده می‌شود."),
            GrammarDrill("Me ___ la garganta desde ayer.", "از دیروز گلویم درد می‌کند.", "duele", listOf("duelen", "tengo", "soy"), "برای درد یک عضو مفرد از Me duele استفاده می‌کنیم."),
            GrammarDrill("¿Puedo pagar ___ tarjeta?", "آیا می‌توانم با کارت پرداخت کنم؟", "con", listOf("por", "sin", "de"), "pagar con tarjeta = پرداخت با کارت بانکی.")
        ),
        sentenceBuilds = listOf(
            SentenceBuild("داروخانه سمت راست است", listOf("La", "farmacia", "está", "a", "la", "derecha"), listOf("es", "izquierda"), "برای موقعیت مکانی ساختمان‌ها همیشه está می‌آید."),
            SentenceBuild("امروز خیلی گرم است", listOf("Hoy", "hace", "mucho", "calor"), listOf("está", "lluvia"), "mucho قبل از اسم calor می‌آید."),
            SentenceBuild("این مغازه خیلی ارزان است", listOf("Esta", "tienda", "es", "muy", "barata"), listOf("barato", "está"), "چون tienda مؤنث است، صفت barata می‌شود."),
            SentenceBuild("باید به پزشک مراجعه کنم", listOf("Necesito", "ir", "al", "médico"), listOf("a la", "soy"), "a + el همیشه به al ادغام می‌شود.")
        ),
        audioChoices = listOf(
            AudioChoice("Sigue todo recto y gira a la derecha en la esquina.", "مستقیم برو و سر نبش به راست بپیچ.", listOf("از اینجا خیلی دور است.", "مغازه امروز بسته است.", "لطفاً صورت‌حساب را بیاورید."), "todo recto = کاملاً مستقیم."),
            AudioChoice("Llueve mucho hoy, lleva un paraguas.", "امروز خیلی باران می‌آید، یک چتر همراه ببر.", listOf("هوا امروز آفتابی و گرم است.", "فردا برف می‌بارد.", "این لباس خیلی گران است."), "paraguas به معنی چتر است."),
            AudioChoice("¿Tiene esta camisa en una talla más grande?", "آیا این پیراهن را در سایز بزرگ‌تر دارید؟", listOf("قیمت این کفش چقدر است؟", "داروخانه ساعت چند باز می‌شود؟", "من با پول نقد پرداخت می‌کنم."), "talla به معنی سایز لباس است.")
        ),
        writingDrills = listOf(
            WritingDrill("داروخانه کجاست؟", "¿Dónde está la farmacia?", listOf("¿Dónde está la farmacia?", "Donde esta la farmacia?", "Donde esta la farmacia"), "¿Dónde está...", "سوالی حیاتی در سفرهای خارجی."),
            WritingDrill("امروز هوا خیلی گرم است", "Hoy hace mucho calor", listOf("Hoy hace mucho calor"), "Hoy hace...", "کاربرد صحیح فعل hacer برای آب‌وهوا.")
        ),
        speakDrills = listOf(
            SpeakDrill("Disculpe, ¿dónde está la farmacia más cercana?", "ببخشید، نزدیک‌ترین داروخانه کجاست؟", "cercana یعنی نزدیک (برای اسم مؤنث farmacia)."),
            SpeakDrill("¿Puedo pagar con tarjeta, por favor?", "آیا می‌توانم لطفاً با کارت پرداخت کنم؟", "حرف j در tarjeta صدای «خ» نرم اسپانیایی می‌دهد: تارختا.")
        )
    ).build()

    fun b1Unit2(): UnitItem = CefrUnitBlueprint(
        id = "es_b1_u2",
        number = 2,
        titleFa = "فناوری، فرهنگ و روایت‌گری",
        subtitleFa = "تفاوت Pretérito و Imperfecto، رسانه و داستان‌گویی",
        grammarGuideFa = "در سطح B1 اسپانیایی، تفاوت دو گذشته کلیدی است: «Imperfecto» برای توصیف پس‌زمینه و عادت‌های گذشته (Cuando era niño, leía mucho) و «Indefinido» برای رویداد ناگهانی و تمام‌شده (De repente sonó el teléfono).",
        timedTitleFa = "چالش تایمی اسپانیایی B1 • یونیت ۲",
        languageNameFa = LANG_FA,
        lessonTitles = listOf(
            "رسانه و فناوری" to "واژگان دنیای دیجیتال",
            "گذشته استمراری (Imperfecto)" to "توصیف و عادت گذشته",
            "شنیداری داستان‌گویی" to "خاطرات و فرهنگ",
            "سینما و کتاب" to "واژگان و نوشتار",
            "یادآوری فعال" to "فارسی به اسپانیایی",
            "استادی B1" to "تسلط بر روایت‌گری"
        ),
        vocabSetA = listOf(
            "Noticia" to "خبر",
            "Película" to "فیلم",
            "Pantalla" to "صفحه‌نمایش",
            "Cultura" to "فرهنگ"
        ),
        vocabSetB = listOf(
            "Costumbre" to "رسم / عادت",
            "Herramienta" to "ابزار",
            "Recuerdo" to "خاطره",
            "Compartir" to "به‌اشتراک گذاشتن"
        ),
        grammarDrills = listOf(
            GrammarDrill("Cuando era niño, ___ todos los veranos en el pueblo.", "وقتی بچه بودم، هر تابستان در روستا می‌گذراندم.", "pasaba", listOf("pasé", "paso", "pasaré"), "برای عادت‌های تکرارشونده در گذشته از Imperfecto (pasaba) استفاده می‌کنیم."),
            GrammarDrill("Mientras ___ el libro, sonó el teléfono.", "در حالی که کتاب می‌خواندم، تلفن زنگ زد.", "leía", listOf("leí", "leo", "leeré"), "پس‌زمینه در حال انجام با Imperfecto (leía) و اتفاق ناگهانی با Indefinido (sonó) می‌آید."),
            GrammarDrill("Esta aplicación es una ___ muy útil para estudiar.", "این اپلیکیشن ابزاری بسیار مفید برای مطالعه است.", "herramienta", listOf("película", "pantalla", "costumbre"), "herramienta یعنی ابزار (چه فیزیکی چه دیجیتال)."),
            GrammarDrill("Me encanta ___ mis experiencias de viaje.", "عاشق به‌اشتراک گذاشتن تجربه‌های سفرم هستم.", "compartir", listOf("comparto", "compartí", "compartía"), "بعد از Me encanta فعل به صورت مصدر می‌آید.")
        ),
        sentenceBuilds = listOf(
            SentenceBuild("وقتی بچه بودم زیاد کتاب می‌خواندم", listOf("Cuando", "era", "niño,", "leía", "mucho"), listOf("fui", "leí"), "era و leía هر دو Imperfecto برای توصیف دوران کودکی هستند."),
            SentenceBuild("این فیلم فرهنگ غنی را نشان می‌دهد", listOf("Esta", "película", "muestra", "una", "cultura", "rica"), listOf("este", "un"), "mostrar به معنی نشان دادن است."),
            SentenceBuild("خبرهای مهم را با همکارم به اشتراک گذاشتم", listOf("Compartí", "las", "noticias", "importantes"), listOf("Compartía", "los"), "خبر در اسپانیایی مؤنث است: las noticias."),
            SentenceBuild("فناوری روش یادگیری را تغییر داده است", listOf("La", "tecnología", "ha", "cambiado", "el", "aprendizaje"), listOf("han", "cambió"), "Pretérito Perfecto (ha cambiado) برای اثر تا امروز.")
        ),
        audioChoices = listOf(
            AudioChoice("Mientras caminábamos por el centro, empezó a llover.", "در حالی که در مرکز شهر قدم می‌زدیم، باران شروع شد.", listOf("دیروز هوا کاملاً آفتابی بود.", "ما با قطار به شهر رفتیم.", "مرکز شهر خیلی شلوغ بود."), "ترکیب کلاسیک Imperfecto + Indefinido در روایت."),
            AudioChoice("Antes la gente leía más periódicos en papel.", "قبلاً مردم روزنامه‌های کاغذی بیشتری می‌خواندند.", listOf("امروزه همه فقط تلویزیون می‌بینند.", "این روزنامه رایگان است.", "من اخبار ورزشی را دنبال می‌کنم."), "antes + Imperfecto برای مقایسه گذشته با امروز."),
            AudioChoice("Esa película dejó un recuerdo inolvidable en el público.", "آن فیلم خاطره‌ای فراموش‌نشدنی در ذهن مخاطبان بر جای گذاشت.", listOf("تماشاگران سالن را زود ترک کردند.", "فیلم هفته آینده اکران می‌شود.", "بازیگر اصلی جایزه نگرفت."), "inolvidable = فراموش‌نشدنی.")
        ),
        writingDrills = listOf(
            WritingDrill("وقتی بچه بودم زیاد می‌خواندم", "Cuando era niño, leía mucho", listOf("Cuando era niño, leía mucho", "Cuando era nino leia mucho", "Cuando era niña, leía mucho"), "Cuando era...", "استفاده دقیق از Imperfecto."),
            WritingDrill("این ابزار خیلی مفید است", "Esta herramienta es muy útil", listOf("Esta herramienta es muy útil", "Esta herramienta es muy util"), "Esta herramienta...", "حرف h در herramienta بی‌صداست.")
        ),
        speakDrills = listOf(
            SpeakDrill("Mientras estudiaba, recibí una buena noticia", "در حالی که درس می‌خواندم، خبر خوبی دریافت کردم", "تمایز روشن بین ریتم Imperfecto و ضربه Indefinido."),
            SpeakDrill("La cultura y el idioma siempre van de la mano", "فرهنگ و زبان همیشه دست در دست هم پیش می‌روند", "ir de la mano اصطلاحی طبیعی در اسپانیایی B1 است.")
        )
    ).build()

    fun buildSectionC2(): CourseSection = CourseSection(
        id = "es_sec_c2",
        level = CourseLevel.MASTERY,
        titleFa = "بخش ۶: تسلط نیتیو اسپانیایی (C2 • DELE C2)",
        subtitleFa = "ظرافت‌های ادبی، اصطلاحات اصیل، فلسفه و گفتمان مطبوعاتی",
        cefrStandardNameFa = "سطح استادی کامل (CEFR C2 • DELE C2)",
        startPointFa = "توانایی استدلال و سخنرانی پیشرفته (C1)",
        endGoalFa = "درک و تولید بی‌نقص متون ادبی، حقوقی، کنایه‌ها و ضرب‌المثل‌های نیتیو",
        targetVocabFa = "۱۰٬۰۰۰+ واژه، اصطلاح و ساختار بلاغی DELE C2",
        examEquivalentFa = "DELE C2 (Maestría)",
        canDoSkillsFa = listOf(
            "به‌کارگیری طبیعی اصطلاحات بومی، کنایه‌ها و وجه Subjuntivo Imperfecto/Pluscuamperfecto",
            "تحلیل انتقادی مقالات روزنامه El País، متون حقوقی و فلسفی بدون هیچ‌گونه مکث"
        ),
        units = listOf(
            CefrUnitBlueprint(
                id = "es_c2_u1",
                number = 1,
                titleFa = "ظرافت‌های نیتیو و اصطلاحات اصیل",
                subtitleFa = "شرطی‌های پیشرفته، کنایه‌ها و ضرب‌المثل‌های اسپانیایی",
                grammarGuideFa = "در سطح C2، از شرطی نوع سوم با Pluscuamperfecto de Subjuntivo (Si hubiéramos previsto... habríamos evitado) و اصطلاحات غنی مانند «dar en el clavo» (دقیقاً به هدف زدن) با تسلط کامل استفاده می‌شود.",
                timedTitleFa = "چالش تایمی اسپانیایی C2 • یونیت ۱",
                languageNameFa = LANG_FA,
                lessonTitles = listOf(
                    "اصطلاحات نیتیو" to "کنایه‌های پرکاربرد",
                    "شرطی‌های C2" to "Pluscuamperfecto Subjuntivo",
                    "شنیداری ادبی" to "تفسیر ظرافت معنایی",
                    "ضرب‌المثل و بلاغت" to "واژگان و نوشتار C2",
                    "یادآوری فعال" to "فارسی به اسپانیایی",
                    "استادی بلاغت C2" to "تسلط بر ظرافت‌ها"
                ),
                vocabSetA = listOf(
                    "Matiz" to "ظرافت معنایی",
                    "Elocuencia" to "فصاحت و شیوایی",
                    "Acertar" to "دقیق به هدف زدن",
                    "Sutil" to "ظریف و نامحسوس"
                ),
                vocabSetB = listOf(
                    "Desenlace" to "فرجام / گره‌گشایی",
                    "Paradoja" to "پارادوکس / تناقض‌نما",
                    "Indudable" to "بی‌تردید",
                    "Imprescindible" to "حیاتی و ضروری"
                ),
                grammarDrills = listOf(
                    GrammarDrill("Si ___ previsto aquel contratiempo, habríamos actuado antes.", "اگر آن مانع را پیش‌بینی کرده بودیم، زودتر اقدام می‌کردیم.", "hubiéramos", listOf("hayamos", "hemos", "habíamos"), "شرطی غیرواقعی در گذشته همیشه با Si + Pluscuamperfecto de Subjuntivo ساخته می‌شود."),
                    GrammarDrill("Con ese comentario diste en el ___.", "با آن اظهارنظر دقیقاً به هدف زدی.", "clavo", listOf("claro", "cielo", "campo"), "«Dar en el clavo» (به میخ کوبیدن) اصطلاح نیتیو به معنی دقیقاً درست تشخیص دادن است."),
                    GrammarDrill("Por muy complejo que ___ el problema, hallaremos una salida.", "هرچقدر هم که مسئله پیچیده باشد، راه برون‌رفتی خواهیم یافت.", "sea", listOf("es", "fue", "será"), "ساختار Por muy + صفت + que همیشه وجه Subjuntivo می‌طلبد."),
                    GrammarDrill("No es que ___ imposible, sino que exige rigor.", "نه اینکه غیرممکن باشد، بلکه دقت علمی می‌طلبد.", "resulte", listOf("resulta", "resultó", "resultará"), "پس از No es que همیشه وجه التزامی (Subjuntivo) می‌آید.")
                ),
                sentenceBuilds = listOf(
                    SentenceBuild("با آن تحلیل دقیقاً به هدف زدی", listOf("Con", "ese", "análisis", "diste", "en", "el", "clavo"), listOf("esto", "la"), "diste گذشته دوم شخص فعل dar است."),
                    SentenceBuild("این ظرافت معنایی در ترجمه حیاتی است", listOf("Este", "matiz", "es", "imprescindible", "en", "la", "traducción"), listOf("esta", "sutiles"), "matiz در اسپانیایی مذکر است: este matiz."),
                    SentenceBuild("اگرچه فرجام داستان غافلگیرکننده بود", listOf("Si", "bien", "el", "desenlace", "resultó", "inesperado"), listOf("aunque", "la"), "Si bien حرف ربط ادبی و بسیار شیک برای بیان تقابل است."),
                    SentenceBuild("این پارادوکس نیازمند تاملی عمیق است", listOf("Esta", "paradoja", "exige", "una", "reflexión", "profunda"), listOf("este", "un"), "exigir = مستلزم بودن / طلبیدن.")
                ),
                audioChoices = listOf(
                    AudioChoice("Si hubiéramos contemplado esa paradoja a tiempo, el desenlace habría sido distinto.", "اگر به موقع به آن تناقض‌نما توجه کرده بودیم، فرجام کار متفاوت می‌شد.", listOf("همه‌چیز دقیقاً طبق برنامه پیش رفت.", "هیچ تناقضی در گزارش وجود نداشت.", "فردا درباره نتیجه تصمیم می‌گیریم."), "نمونه کامل ساختار شرطی سطح DELE C2."),
                    AudioChoice("Su elocuencia y el dominio sutil de la ironía cautivaron al jurado.", "فصاحت و تسلط ظریف او بر طنز و کنایه هیئت داوران را مجذوب کرد.", listOf("هیئت داوران سخنرانی را ناتمام گذاشت.", "سخنران به دلیل استرس نتوانست ادامه دهد.", "متن بیش از حد ساده و کوتاه بود."), "cautivar = مجذوب و شیفته کردن."),
                    AudioChoice("No cabe la menor duda de que la constancia marca la diferencia.", "کوچک‌ترین تردیدی نیست که استمرار تفاوت رقم می‌زند.", listOf("تلاش مداوم همیشه کافی نیست.", "نتایج هنوز قابل ارزیابی نیستند.", "بهتر است روش دیگری امتحان کنیم."), "No cabe la menor duda = کوچک‌ترین شکی وجود ندارد.")
                ),
                writingDrills = listOf(
                    WritingDrill("کوچک‌ترین تردیدی وجود ندارد", "No cabe la menor duda", listOf("No cabe la menor duda"), "No cabe...", "عبارت طلایی و نیتیو در گفتمان C2."),
                    WritingDrill("این ظرافت بسیار کلیدی است", "Este matiz es imprescindible", listOf("Este matiz es imprescindible"), "Este matiz...", "واژگان سطح بالا برای نگارش دقیق.")
                ),
                speakDrills = listOf(
                    SpeakDrill("No cabe la menor duda de que cada matiz cuenta", "کوچک‌ترین تردیدی نیست که هر ظرافتی اهمیت دارد", "با لحن مطمئن و شمرده در سطح نیتیو بخوان."),
                    SpeakDrill("Por muy complejo que sea el desafío, daremos en el clavo", "هرچقدر هم که چالش پیچیده باشد، دقیق به هدف خواهیم زد", "تلفظ روان Subjuntivo در عبارت امتیازآور C2.")
                )
            ).build(),
            CefrUnitBlueprint(
                id = "es_c2_u2",
                number = 2,
                titleFa = "فلسفه، حقوق، رسانه و استادی C2",
                subtitleFa = "مناظره حقوقی، تحلیل ژورنالیستی و تسلط کامل DELE C2",
                grammarGuideFa = "در متون رسمی و حقوقی اسپانیایی، از ربط‌دهنده‌هایی مانند «En virtud de» (به موجبِ)، «No obstante» (با این همه) و زمان نادرتر یا ادبی مانند «cuyo/cuya» (که ... آن) برای انسجام متنی بی‌نقص استفاده می‌شود.",
                timedTitleFa = "چالش تایمی نهایی اسپانیایی C2 🏆",
                languageNameFa = LANG_FA,
                lessonTitles = listOf(
                    "گفتمان حقوقی و فلسفی" to "مفاهیم بنیادین C2",
                    "انسجام متنی پیشرفته" to "Cuyo و En virtud de",
                    "شنیداری تحلیل خبری" to "گزارش ژورنالیستی",
                    "سنتز و نقد علمی" to "واژگان و نوشتار C2",
                    "یادآوری فعال" to "فارسی به اسپانیایی",
                    "تاج استادی DELE C2" to "آزمون جامع نهایی"
                ),
                vocabSetA = listOf(
                    "Jurisprudencia" to "رویه قضایی",
                    "Legitimidad" to "مشروعیت",
                    "Criterio" to "معیار / ملاک",
                    "Premisa" to "پیش‌فرض / مقدمه منطقی"
                ),
                vocabSetB = listOf(
                    "Veracidad" to "راستی و صحت",
                    "Sesgo" to "سوگیری",
                    "Soberanía" to "حاکمیت / استقلال",
                    "Consenso" to "اجماع"
                ),
                grammarDrills = listOf(
                    GrammarDrill("El informe, ___ veracidad fue confirmada, generó un intenso debate.", "گزارشی که صحت آن تأیید شد، بحثی داغ برانگیخت.", "cuya", listOf("cuyo", "que", "quien"), "ضمیر موصولی مالکیت cuyo/cuya از نظر جنس و عدد با اسم بعد از خود (veracidad مؤنث) مطابقت می‌کند."),
                    GrammarDrill("___ virtud de lo acordado, ambas partes asumirán compromisos claros.", "به موجب توافق انجام‌شده، هر دو طرف تعهدات روشنی خواهند پذیرفت.", "En", listOf("Por", "Con", "De"), "En virtud de = به موجبِ / بر اساسِ."),
                    GrammarDrill("Es imperativo evitar cualquier ___ informativo en el periodismo.", "اجتناب از هرگونه سوگیری خبری در روزنامه‌نگاری امری حیاتی است.", "sesgo", listOf("consenso", "premisa", "criterio"), "sesgo informativo = سوگیری خبری."),
                    GrammarDrill("La argumentación parte de una ___ sumamente rigurosa.", "استدلال از پیش‌فرضی بسیار دقیق و سخت‌گیرانه آغاز می‌شود.", "premisa", listOf("veracidad", "sesgo", "soberanía"), "partir de una premisa = از یک پیش‌فرض منطقی حرکت کردن.")
                ),
                sentenceBuilds = listOf(
                    SentenceBuild("اجماع بر پایه معیارهای شفاف شکل گرفت", listOf("El", "consenso", "se", "forjó", "sobre", "criterios", "transparentes"), listOf("la", "sesgo"), "forjar un consenso = شکل دادن به اجماع."),
                    SentenceBuild("صحت این پژوهش بی‌چون‌وچراست", listOf("La", "veracidad", "de", "esta", "investigación", "es", "incuestionable"), listOf("el", "este"), "incuestionable = بی‌چون‌وچرا."),
                    SentenceBuild("باید سوگیری‌های پنهان را شناسایی کنیم", listOf("Debemos", "identificar", "los", "sesgos", "implícitos"), listOf("las", "consenso"), "sesgos implícitos = سوگیری‌های ضمنی/پنهان."),
                    SentenceBuild("این رویه مشروعیت نهادها را تقویت می‌کند", listOf("Esta", "práctica", "fortalece", "la", "legitimidad", "institucional"), listOf("este", "el"), "fortalecer = تقویت کردن و استحکام بخشیدن.")
                ),
                audioChoices = listOf(
                    AudioChoice("El periodismo de rigor exige contrastar las fuentes para garantizar la veracidad y neutralizar todo sesgo.", "روزنامه‌نگاری دقیق مستلزم راستی‌آزمایی منابع برای تضمین صحت و خنثی‌سازی هرگونه سوگیری است.", listOf("خبرنگاران نیازی به بررسی منابع ندارند.", "سرعت انتشار از دقت خبر مهم‌تر است.", "مطبوعات دیگر خواننده‌ای ندارند."), "سبک دقیق سرمقاله در آزمون DELE C2."),
                    AudioChoice("En virtud del consenso alcanzado, se estableció un marco jurídico cuya aplicación será inmediata.", "به موجب اجماع حاصل‌شده، چارچوبی حقوقی وضع شد که اجرای آن فوری خواهد بود.", listOf("مذاکرات بدون نتیجه به پایان رسید.", "قانون جدید سال آینده بررسی می‌شود.", "اختلاف‌نظرها همچنان حل‌نشده باقی ماندند."), "ساختار رسمی حقوقی-دیپلماتیک C2."),
                    AudioChoice("Toda premisa filosófica debe someterse al escrutinio crítico de la razón.", "هر پیش‌فرض فلسفی باید در معرض ارزیابی انتقادی عقل قرار گیرد.", listOf("فلسفه ارتباطی با منطق ندارد.", "نتیجه‌گیری پیش از بحث کامل شده بود.", "این کتاب صرفاً تاریخی است."), "escrutinio crítico = واکاوی و بررسی موشکافانه.")
                ),
                writingDrills = listOf(
                    WritingDrill("اجماع بر معیارهای شفاف استوار است", "El consenso se basa en criterios transparentes", listOf("El consenso se basa en criterios transparentes"), "El consenso...", "جمله‌ای فصیح و استوار در سطح C2."),
                    WritingDrill("باید صحت منابع را تضمین کنیم", "Debemos garantizar la veracidad de las fuentes", listOf("Debemos garantizar la veracidad de las fuentes"), "Debemos garantizar...", "مناسب مقالات تحلیلی و ژورنالیستی.")
                ),
                speakDrills = listOf(
                    SpeakDrill("En virtud del consenso alcanzado, avanzamos con rigor y transparencia", "به موجب اجماع حاصل‌شده، با دقت و شفافیت پیش می‌رویم", "تبریک! به اوج فصاحت و تسلط اسپانیایی DELE C2 رسیدی."),
                    SpeakDrill("La veracidad y el pensamiento crítico son pilares de toda sociedad libre", "راستی و تفکر انتقادی ستون‌های هر جامعه آزادند", "خوانش مسلط و طبیعی به سبک سخنرانان نیتیو.")
                )
            ).build()
        )
    )
}
