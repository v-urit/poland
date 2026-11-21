package com.example.data.curriculum

import com.example.data.model.CourseLevel
import com.example.data.model.CourseSection

/**
 * Complete CEFR Level C2 (Mastery / Proficient):
 * 6 Full Units • 36 Lessons • 6 Timed Boss Challenges (144 Progressive 4-Stage Rounds).
 */
object EnglishCefrC2Curriculum {

    fun buildSectionC2(): CourseSection = CourseSection(
        id = "en_sec_c2",
        level = CourseLevel.MASTERY,
        titleFa = "سطح C2: تسلط کامل (Mastery)",
        subtitleFa = "۶ یونیت کامل (۳۶ درس) — بلاغت، بار معنایی، کنایه، ادبیات و دقت نیتیو",
        cefrStandardNameFa = "استاندارد جهانی CEFR • سطح C2 (Mastery — تسلط در حد بومی)",
        startPointFa = "تسلط آکادمیک و اجرایی سطح C1 (IELTS 7.0–8.0)",
        endGoalFa = "درک بی‌نقص متون ادبی، فلسفی، طنز و کنایه؛ تولید زبان بلیغ، دقیق و منعطف در حد گویشور تحصیل‌کرده بومی",
        targetVocabFa = "۱۵,۰۰۰+ واژه (ظرایف معنایی، استعاره‌های کلاسیک و سبک‌شناسی)",
        examEquivalentFa = "معادل IELTS 8.5–9.0 | TOEFL 115–120 | Cambridge C2 Proficiency (CPE)",
        canDoSkillsFa = listOf(
            "تشخیص دقیق بار معنایی (Connotation) میان مترادف‌های ظاهراً یکسان",
            "شرطی‌های ادبی بدون If، کنایه، کم‌گویی بلیغ (Understatement) و استعاره‌های کلاسیک",
            "تغییر آگاهانه لحن (Register Shifting)، ایجاز (Ellipsis) و واژگان ناب C2"
        ),
        units = listOf(
            // UNIT 51
            CefrUnitBlueprint(
                id = "en_c2_u1", number = 51,
                titleFa = "بار معنایی ظریف مترادف‌ها (Connotation)",
                subtitleFa = "تفاوت میان frugal/stingy، meticulous/pedantic، assertive/aggressive",
                grammarGuideFa = "در سطح C2 معنی لغت‌نامه‌ای (Denotation) کافی نیست؛ باید بار عاطفی و قضاوتی کلمه (Connotation) را حس کنید! مثلاً frugal (صرفه‌جو — تحسین) در برابر stingy (خسیس — نکوهش)، و candid (صریح و صادق — مثبت) در برابر blunt (رک و تند — منفی).",
                timedTitleFa = "چالش تایمی یونیت ۵۱: جراح واژگان",
                lessonTitles = listOf("مثبت در برابر منفی" to "frugal vs stingy", "شخصیت و رفتار" to "assertive vs aggressive", "دقت در برابر وسواس" to "meticulous vs pedantic", "صراحت و بلاغت" to "candid, eloquent, sycophantic", "انتخاب واژه نیتیو" to "مرور یونیت ۴۷"),
                vocabSetA = listOf("Meticulous" to "دقیق و باظرافت (مثبت)", "Pedantic" to "وسواسی و ایرادگیر (منفی)", "Frugal" to "مقتصد و صرفه‌جو (مثبت)", "Stingy" to "خسیس (منفی)"),
                vocabSetB = listOf("Candid" to "روراست و صادق (مثبت)", "Assertive" to "قاطع و بااعتمادبه‌نفس (مثبت)", "Eloquent" to "سخنور و بلیغ", "Sycophantic" to "چاپلوس و متملق (منفی)"),
                grammarDrills = listOf(
                    GrammarDrill("Her ___ attention to detail turned the restoration into a triumph.", "توجه دقیق و ظریف او به جزئیات، مرمت را به پیروزی تبدیل کرد.", "meticulous", listOf("pedantic", "nitpicky", "stingy"), "meticulous بار تحسین‌آمیز دارد، برخلاف pedantic."),
                    GrammarDrill("Living a ___ lifestyle allowed them to retire early without debt.", "سبک زندگی مقتصدانه به آن‌ها اجازه داد بدون بدهی زودتر بازنشسته شوند.", "frugal", listOf("stingy", "miserly", "greedy"), "frugal = صرفه‌جوی هوشمند (مثبت)."),
                    GrammarDrill("Effective leaders are ___ without ever becoming aggressive.", "رهبران مؤثر قاطع هستند بی‌آنکه هرگز پرخاشگر شوند.", "assertive", listOf("timid", "sycophantic", "pedantic"), "assertive = بیان محترمانه و قاطع حقوق خود."),
                    GrammarDrill("I appreciated his ___ feedback, even though it was tough to hear.", "از بازخورد روراست و صادقانه‌اش قدردانی کردم، هرچند شنیدنش سخت بود.", "candid", listOf("sycophantic", "evasive", "deceptive"), "candid = صادق و بی‌پرده (مثبت).")
                ),
                sentenceBuilds = listOf(
                    SentenceBuild("سخنرانی بلیغ او کل سالن را مجذوب کرد", listOf("Her", "eloquent", "speech", "captivated", "the", "entire", "hall"), listOf("sycophantic", "captivating"), "captivate = مجذوب و مسحور کردن."),
                    SentenceBuild("مرز باریکی میان اعتمادبه‌نفس و غرور وجود دارد", listOf("There", "is", "a", "fine", "line", "between", "confidence", "and", "arrogance"), listOf("thinly", "among"), "a fine line between X and Y = مرز ظریف میان دو مفهوم."),
                    SentenceBuild("او همیشه صمیمی است و هرگز چاپلوسی نمی‌کند", listOf("He", "is", "always", "genuine", "and", "never", "sycophantic"), listOf("candidly", "pedantic"), "genuine = اصیل و بی‌ریا."),
                    SentenceBuild("اصرار وسواسی او روی فونت‌ها جلسه را کند کرد", listOf("His", "pedantic", "insistence", "on", "fonts", "slowed", "the", "meeting"), listOf("meticulous", "eloquent"), "در اینجا بار منفی مدنظر است ← pedantic.")
                ),
                audioChoices = listOf(
                    AudioChoice("Calling someone inquisitive sounds warmer than calling them nosy.", "خطاب کردن کسی با صفت کنجکاو (inquisitive) بسیار گرم‌تر از فضول (nosy) است.", listOf("هر دو صفت توهین‌آمیزند.", "فضول صفت مثبتی است.", "هیچ تفاوتی ندارند."), "نمونه کلاسیک Connotation در انگلیسی."),
                    AudioChoice("She is resolute in her principles, not stubborn.", "او در اصولش استوار و مصمم است، نه لجباز.", listOf("او لجباز است.", "او بی‌اصول است.", "او سریع نظرش را عوض می‌کند."), "resolute (مثبت) در برابر stubborn (منفی)."),
                    AudioChoice("An understated design often feels far more refined than a flashy one.", "طراحی ساده و متین اغلب بسیار فاخرتر از طراحی پرزرق‌وبرق به نظر می‌رسد.", listOf("طراحی شلوغ بهتر است.", "سادگی بی‌ارزش است.", "هر دو یکسانند."), "understated / refined = متین و اصیل.")
                ),
                writingDrills = listOf(
                    WritingDrill("او طراحی دقیق و باظرافت است", "She is a meticulous designer", listOf("She is a meticulous designer", "He is a meticulous designer", "She's a meticulous designer"), "meticulous", "بار معنایی مثبت."),
                    WritingDrill("از پاسخ صادقانه‌ات ممنونم", "Thank you for your candid response", listOf("Thank you for your candid response", "Thank you for your candid reply", "Thanks for your candid response"), "candid", "صراحت محترمانه.")
                ),
                speakDrills = listOf(
                    SpeakDrill("Precision in word choice reveals precision in thought", "دقت در انتخاب واژه، دقت در اندیشه را آشکار می‌کند", "شعار طلایی سطح C2."),
                    SpeakDrill("Being frugal means valuing resources; being stingy means fearing generosity", "صرفه‌جو بودن یعنی ارج نهادن به منابع؛ خسیس بودن یعنی ترس از بخشش", "تبیین عمیق تفاوت معنایی.")
                )
            ).build(),

            // UNIT 52
            CefrUnitBlueprint(
                id = "en_c2_u2", number = 52,
                titleFa = "شرطی‌های ادبی بدون If و ساختارهای فاخر",
                subtitleFa = "Were it not for..., Had it not been for..., Should you require..., Be that as it may",
                grammarGuideFa = "در نثر فاخر و سطح C2 می‌توان If را حذف و شرطی را وارونه کرد: Should you need help (= If you need help) | Were I to choose (= If I chose) | Had they known (= If they had known). همچنین عبارات بلاغی مثل Be that as it may و Suffice it to say به سخن وقار کم‌نظیری می‌دهند.",
                timedTitleFa = "چالش تایمی یونیت ۵۲: نثر فاخر C2",
                lessonTitles = listOf("شرطی ۱ وارونه (Should)" to "Should you require...", "شرطی ۲ وارونه (Were)" to "Were it not for...", "شرطی ۳ وارونه (Had)" to "Had it not been for...", "عبارات گذار ادبی" to "Be that as it may / Suffice it to say", "استاد ساختارهای نادر" to "مرور یونیت ۴۸"),
                vocabSetA = listOf("Were it not for" to "اگر ... نبود (در حال)", "Had it not been for" to "اگر ... نبود (در گذشته)", "Be that as it may" to "هرچه باشد / با قبول این نکته", "Suffice it to say" to "همین بس که بگویم"),
                vocabSetB = listOf("Intervention" to "مداخله (به‌موقع)", "Collapse" to "فروپاشی", "Prevail" to "غالب آمدن / پیروز شدن", "Unforeseen" to "پیش‌بینی‌نشده"),
                grammarDrills = listOf(
                    GrammarDrill("___ it not for her timely intervention, the talks would have collapsed.", "اگر مداخله به‌موقع او نبود، مذاکرات فرو می‌پاشید.", "Were", listOf("Was", "If", "Should"), "Were it not for = If it weren't for (در سطح C2)."),
                    GrammarDrill("___ I known the full context, I would have phrased it differently.", "اگر کل بافت ماجرا را می‌دانستم، آن را متفاوت بیان می‌کردم.", "Had", listOf("Have", "Were", "Should"), "شرطی ۳ وارونه بدون If با Had در ابتدا."),
                    GrammarDrill("___ you encounter any unforeseen issues, contact our desk immediately.", "در صورتی که با هر مشکل پیش‌بینی‌نشده‌ای برخوردید، فوراً تماس بگیرید.", "Should", listOf("Would", "Were", "Had"), "شرطی ۱ رسمی بدون If با Should در ابتدا."),
                    GrammarDrill("Be that as it ___, we cannot compromise on integrity.", "هرچه که باشد، نمی‌توانیم بر سر صداقت و درستی معامله کنیم.", "may", listOf("might", "will", "can"), "عبارت ثابت بلاغی: Be that as it may.")
                ),
                sentenceBuilds = listOf(
                    SentenceBuild("همین بس که نتیجه فراتر از انتظار بود", listOf("Suffice", "it", "to", "say", "the", "result", "exceeded", "expectations"), listOf("Sufficient", "exceed"), "Suffice it to say = خلاصه و همین بس که..."),
                    SentenceBuild("اگر حمایت تو نبود، هرگز موفق نمی‌شدم", listOf("Had", "it", "not", "been", "for", "your", "support", "I", "would", "never", "have", "succeeded"), listOf("Were", "If"), "عمیق‌ترین شکل سپاسگزاری ادبی."),
                    SentenceBuild("اگر قرار بود دوباره انتخاب کنم، همین مسیر را می‌رفتم", listOf("Were", "I", "to", "choose", "again", "I", "would", "take", "the", "same", "path"), listOf("Was", "choosing"), "Were + فاعل + to + فعل ساده."),
                    SentenceBuild("هرچه پیش آید، حقیقت سرانجام پیروز می‌شود", listOf("Come", "what", "may", "truth", "will", "eventually", "prevail"), listOf("Comes", "might"), "Come what may = هرچه بادا باد / تحت هر شرایطی.")
                ),
                audioChoices = listOf(
                    AudioChoice("Far be it from me to criticize, yet the methodology seems flawed.", "دور از من باد که انتقاد کنم، اما روش‌شناسی ایراددار به نظر می‌رسد.", listOf("من عاشق روش‌شناسی هستم.", "هیچ ایرادی وجود ندارد.", "تندترین انتقاد را کردم."), "Far be it from me to... = جسارت نباشد اما..."),
                    AudioChoice("Were the proposal to be rejected, we have a contingency plan ready.", "در صورت رد شدن پیشنهاد، یک طرح جایگزین اضطراری آماده داریم.", listOf("هیچ طرح دیگری نداریم.", "پیشنهاد تأیید شد.", "کار متوقف شد."), "contingency plan = برنامه جایگزین برای شرایط بحرانی."),
                    AudioChoice("Had they heeded the early warnings, the losses would have been minimal.", "اگر به هشدارهای اولیه گوش داده بودند، خسارت‌ها ناچیز می‌بود.", listOf("به هشدارها گوش دادند.", "خسارتی رخ نداد.", "هشداری وجود نداشت."), "heed a warning = به هشدار توجه و عمل کردن.")
                ),
                writingDrills = listOf(
                    WritingDrill("در صورت نیاز به کمک، تماس بگیرید", "Should you need assistance, please call", listOf("Should you need assistance, please call", "Should you need help, please call", "Should you require assistance, please call"), "Should you need...", "شرطی ۱ رسمی."),
                    WritingDrill("هرچه بادا باد، ادامه می‌دهیم", "Come what may, we will continue", listOf("Come what may, we will continue", "Come what may, we will carry on"), "Come what may", "عبارت کلاسیک.")
                ),
                speakDrills = listOf(
                    SpeakDrill("Be that as it may, the long-term vision remains entirely sound", "با قبول همه این‌ها، چشم‌انداز بلندمدت کاملاً استوار باقی می‌ماند", "sound (صفت) = منطقی، سالم و استوار."),
                    SpeakDrill("Were it not for curiosity, human progress would grind to a halt", "اگر کنجکاوی نبود، پیشرفت بشر از حرکت بازمی‌ایستاد", "grind to a halt = به‌تدریج متوقف شدن.")
                )
            ).build(),

            // UNIT 53
            CefrUnitBlueprint(
                id = "en_c2_u3", number = 53,
                titleFa = "کنایه، طنز زیرپوستی و کم‌گویی بلیغ",
                subtitleFa = "Understatement، Irony، Euphemism و درک لایه پنهان گفتار بومی",
                grammarGuideFa = "درک زبان در حد نیتیو یعنی خواندن «بین سطرها»! در فرهنگ انگلیسی (به‌ویژه بریتانیایی)، Understatement (کم‌گویی کنایه‌آمیز مثل گفتن Not bad برای یک شاهکار) و Euphemism (حسن تعبیر مثل let someone go به جای fire) نقشی بنیادین دارند.",
                timedTitleFa = "چالش تایمی یونیت ۵۳: خواندن بین سطرها",
                lessonTitles = listOf("کم‌گویی بلیغ" to "Understatement & Wit", "کنایه و طنز (Irony)" to "تفاوت لفظ و مقصود", "حسن تعبیر (Euphemism)" to "بیان لطیف واقعیت‌های تلخ", "بیان غیرمستقیم" to "Reading between the lines", "آزمون درک ظرایف" to "مرور یونیت ۴۹"),
                vocabSetA = listOf("Understatement" to "کم‌گویی کنایه‌آمیز", "Irony" to "کنایه / طنز موقعیتی", "Euphemism" to "حسن تعبیر (بیان ملایم)", "Subtle" to "ظریف و نامحسوس"),
                vocabSetB = listOf("Sarcasm" to "طعنه / ریشخند", "Imply" to "تلویحاً رساندن", "Infer" to "استنباط کردن", "Witty" to "نکته‌سنج و شوخ‌طبع"),
                grammarDrills = listOf(
                    GrammarDrill("Calling a hurricane 'a bit breezy' is a classic example of ___.", "طوفان سهمگین را «کمی نسیم» خواندن نمونه کلاسیک کم‌گویی کنایه‌آمیز است.", "understatement", listOf("hyperbole", "literalism", "metaphor"), "Understatement نقطه مقابل Hyperbole (اغراق) است."),
                    GrammarDrill("The writer ___ that the policy failed, and readers easily inferred it.", "نویسنده تلویحاً رساند که سیاست شکست خورده و خوانندگان راحت استنباط کردند.", "implied", listOf("inferred", "stated literally", "ignored"), "تفاوت طلایی C2: گوینده imply می‌کند، شنونده infer می‌کند!"),
                    GrammarDrill("Saying a company is 'downsizing' is often a ___ for layoffs.", "گفتن «کوچک‌سازی شرکت» اغلب حسن تعبیری برای تعدیل نیرو است.", "euphemism", listOf("synonym", "proverb", "acronym"), "Euphemism واژه‌های سخت را نرم‌تر بیان می‌کند."),
                    GrammarDrill("There was a ___ hint of amusement in her otherwise serious tone.", "رگه‌ای ظریف از شوخ‌طبعی در لحن به‌ظاهر جدی او بود.", "subtle", listOf("blunt", "obvious", "loud"), "حرف b در subtle تلفظ نمی‌شود (ساتِل).")
                ),
                sentenceBuilds = listOf(
                    SentenceBuild("باید یاد بگیری بین سطرها را بخوانی", listOf("You", "must", "learn", "to", "read", "between", "the", "lines"), listOf("under", "pages"), "read between the lines = درک منظور پنهان."),
                    SentenceBuild("این پروژه بدون چالش نبوده است", listOf("This", "project", "has", "not", "been", "without", "its", "challenges"), listOf("with", "challenge"), "نفی در نفی (Litotes) برای بیان دیپلماتیک دشواری‌ها!"),
                    SentenceBuild("او طنزی بسیار هوشمندانه و ظریف دارد", listOf("She", "possesses", "a", "razor-sharp", "and", "witty", "sense", "of", "humor"), listOf("dull", "blunt"), "razor-sharp = فوق‌العاده تیزهوش و دقیق."),
                    SentenceBuild("سخنانش طعنه‌ای پنهان در خود داشت", listOf("His", "remarks", "carried", "a", "subtle", "undertone", "of", "irony"), listOf("overtone", "obvious"), "undertone = ته‌مایه و لایه زیرین لحن.")
                ),
                audioChoices = listOf(
                    AudioChoice("Saying 'That's an interesting idea' with a pause can politely mean 'I disagree'.", "گفتن «ایده جالبی است» همراه با مکث می‌تواند محترمانه به معنای «مخالفم» باشد.", listOf("همیشه به معنای تأیید فوری است.", "به معنای هیجان زیاد است.", "بی‌ادبانه است."), "درک لایه فرهنگی (Pragmatics) در گفتگوی انگلیسی."),
                    AudioChoice("To put it mildly, the launch did not go according to plan.", "اگر بخواهم خیلی ملایم بگویم، رونمایی طبق برنامه پیش نرفت.", listOf("رونمایی بی‌نقص بود.", "هیچ مشکلی نبود.", "برنامه‌ای نداشتیم."), "To put it mildly = به زبان ملایم (مقدمه کلاسیک Understatement)."),
                    AudioChoice("The irony was lost on no one when the fire station caught fire.", "وقتی ایستگاه آتش‌نشانی آتش گرفت، طنز تلخ ماجرا از چشم هیچکس پنهان نماند.", listOf("هیچکس متوجه طنز ماجرا نشد.", "آتش‌سوزی رخ نداد.", "ایستگاه نوساز بود."), "lost on no one = برای همه کاملاً آشکار بود.")
                ),
                writingDrills = listOf(
                    WritingDrill("به زبان ملایم، آسان نبود", "To put it mildly, it was not easy", listOf("To put it mildly, it was not easy", "To put it mildly, it wasn't easy", "To put it mildly it was not easy"), "To put it mildly", "عبارت ناب C2."),
                    WritingDrill("باید بین سطرها را بخوانی", "You need to read between the lines", listOf("You need to read between the lines", "You have to read between the lines", "You must read between the lines"), "read between the lines", "درک لایه پنهان.")
                ),
                speakDrills = listOf(
                    SpeakDrill("To say she is talented would be a massive understatement", "اگر بگویم بااستعداد است، کم‌گویی بزرگی کرده‌ام", "تحسین فوق‌العاده فاخر با understatement."),
                    SpeakDrill("Subtle humor often speaks louder than blunt criticism", "طنز ظریف اغلب رساتر از نقد تند سخن می‌گوید", "نکته طلایی ارتباطات پیشرفته.")
                )
            ).build(),

            // UNIT 54
            CefrUnitBlueprint(
                id = "en_c2_u4", number = 54,
                titleFa = "استعاره‌های کلاسیک، ضرب‌المثل و ادبیات",
                subtitleFa = "Pyrrhic victory، Double-edged sword، Watershed moment و تعابیر ریشه‌دار",
                grammarGuideFa = "متون سطح بالا (اکونومیست، ادبیات، سخنرانی‌های تاریخی) سرشار از استعاره‌های ریشه‌دارند: Pyrrhic victory (پیروزی با هزینه ویرانگر)، Achilles' heel (پاشنه آشیل / نقطه ضعف کشنده)، Silver lining (بارقه امید)، Watershed moment (نقطه عطف).",
                timedTitleFa = "چالش تایمی یونیت ۵۴: ادیب استعاره‌ها",
                lessonTitles = listOf("استعاره‌های تاریخی" to "Pyrrhic victory / Achilles' heel", "تضاد و امید" to "Double-edged sword / Silver lining", "نقاط عطف و تحول" to "Watershed / Turning point", "ضرب‌المثل‌های اصیل" to "حکمت در زبان انگلیسی", "تحلیل نثر ادبی" to "مرور یونیت ۵۰"),
                vocabSetA = listOf("Pyrrhic victory" to "پیروزی با هزینه ویرانگر", "Double-edged sword" to "شمشیر دولبه (هم سود هم زیان)", "Silver lining" to "بارقه امید در دل دشواری", "Watershed moment" to "نقطه عطف تاریخی"),
                vocabSetB = listOf("Achilles' heel" to "پاشنه آشیل (نقطه ضعف مرگبار)", "Red herring" to "موضوع انحرافی برای پرت کردن حواس", "Status quo" to "وضعیت موجود", "Zeitgeist" to "روح زمانه"),
                grammarDrills = listOf(
                    GrammarDrill("Hyper-connectivity is a ___; it accelerates work yet erodes quiet focus.", "اتصال همیشگی شمشیر دولبه‌ای است؛ کار را سریع می‌کند اما تمرکز آرام را می‌فرساید.", "double-edged sword", listOf("silver lining", "red herring", "blank slate"), "پدیده‌ای که هم‌زمان سود و زیان بزرگ دارد ← double-edged sword."),
                    GrammarDrill("Winning the price war at the cost of bankruptcy was a ___.", "بردن جنگ قیمتی به بهای ورشکستگی، پیروزی پرهزینه و ویرانگری بود.", "Pyrrhic victory", listOf("watershed moment", "silver lining", "status quo"), "برگرفته از پادشاه پیروس که با تلفات سنگین پیروز شد!"),
                    GrammarDrill("Every cloud has a ___ — the setback taught us an invaluable lesson.", "در دل هر ابری بارقه امیدی است — آن شکست درسی بی‌بها به ما آموخت.", "silver lining", listOf("red herring", "dead end", "blind spot"), "ضرب‌المثل معروف: Every cloud has a silver lining."),
                    GrammarDrill("Overconfidence ultimately proved to be the empire's ___.", "اعتمادبه‌نفس کاذب سرانجام پاشنه آشیل امپراتوری از آب درآمد.", "Achilles' heel", listOf("status quo", "watershed", "silver lining"), "Achilles' heel = تنها نقطه ضعف کشنده.")
                ),
                sentenceBuilds = listOf(
                    SentenceBuild("این کشف یک نقطه عطف در علم پزشکی بود", listOf("This", "discovery", "marked", "a", "watershed", "moment", "in", "medicine"), listOf("red", "herring"), "mark a watershed moment = رقم زدن یک نقطه عطف."),
                    SentenceBuild("آن شایعه صرفاً یک موضوع انحرافی بود", listOf("That", "rumor", "was", "merely", "a", "red", "herring"), listOf("silver", "sword"), "red herring = سرنخ یا بحث انحرافی."),
                    SentenceBuild("نوآوران واقعی جرئت به چالش کشیدن وضع موجود را دارند", listOf("True", "innovators", "dare", "to", "challenge", "the", "status", "quo"), listOf("zeitgeist", "heel"), "challenge the status quo = به چالش کشیدن وضعیت موجود."),
                    SentenceBuild("این رمان روح زمانه آن دوران را به تصویر می‌کشد", listOf("The", "novel", "captures", "the", "zeitgeist", "of", "that", "era"), listOf("sword", "lining"), "zeitgeist = روح و فضای فکری یک عصر.")
                ),
                audioChoices = listOf(
                    AudioChoice("When one door closes, resilience helps us recognize the silver lining.", "وقتی دری بسته می‌شود، تاب‌آوری کمک می‌کند بارقه امید را ببینیم.", listOf("هیچ امیدی وجود ندارد.", "همه درها بازند.", "تاب‌آوری بی‌فایده است."), "resilience = تاب‌آوری."),
                    AudioChoice("The printing press was arguably history's greatest watershed moment.", "دستگاه چاپ به‌طور مستدل بزرگ‌ترین نقطه عطف تاریخ بود.", listOf("چاپ تغییری ایجاد نکرد.", "تاریخ اهمیتی ندارد.", "چاپ موضوعی انحرافی بود."), "تلفیق Hedging + Metaphor."),
                    AudioChoice("Beware of red herrings that distract from the root cause.", "مراقب موضوعات انحرافی باشید که حواس را از ریشه اصلی پرت می‌کنند.", listOf("ریشه اصلی مهم نیست.", "موضوع انحرافی راه حل است.", "همه نکات یکسانند."), "root cause = علت ریشه‌ای.")
                ),
                writingDrills = listOf(
                    WritingDrill("فناوری یک شمشیر دولبه است", "Technology is a double-edged sword", listOf("Technology is a double-edged sword"), "double-edged sword", "استعاره کلاسیک برای مقالات."),
                    WritingDrill("ما باید وضع موجود را به چالش بکشیم", "We must challenge the status quo", listOf("We must challenge the status quo", "We need to challenge the status quo"), "status quo", "عبارت لاتین پرکاربرد در انگلیسی.")
                ),
                speakDrills = listOf(
                    SpeakDrill("Even in adversity, an optimist searches for the silver lining", "حتی در سختی‌ها، فرد خوش‌بین به دنبال بارقه امید می‌گردد", "adversity = دشواری و ناملایمات."),
                    SpeakDrill("Short-term gains at the expense of trust are merely a Pyrrhic victory", "سود کوتاه‌مدت به بهای از دست دادن اعتماد صرفاً پیروزی ویرانگر است", "جمله درخشان برای سخنرانی‌های مدیریتی.")
                )
            ).build(),

            // UNIT 55
            CefrUnitBlueprint(
                id = "en_c2_u5", number = 55,
                titleFa = "تغییر لحن (Register Shifting) و ایجاز نحوی",
                subtitleFa = "جابه‌جایی روان میان محاوره، رسمی و ادبی؛ Ellipsis و No sooner ... than",
                grammarGuideFa = "یک گویشور C2 همان ایده را بسته به مخاطب در سه لحن بیان می‌کند: محاوره (put up with / find out) ← رسمی (tolerate / ascertain) ← ادبی (endure / discern). و جفت‌های دقیق نحوی مثل «No sooner ... than» و «Hardly ... when» را بی‌خطا به کار می‌برد.",
                timedTitleFa = "چالش تایمی یونیت ۵۵: استاد لحن‌ها",
                lessonTitles = listOf("محاوره ↔ رسمی" to "Phrasal vs Latinate Verbs", "دقت No sooner / Hardly" to "جفت‌های ثابت زمانی", "ایجاز و حذف هوشمند" to "Ellipsis & Substitution", "بازنویسی نثر فاخر" to "حذف حشو و اطناب", "آزمون تغییر لحن" to "مرور یونیت ۵۱"),
                vocabSetA = listOf("Ascertain" to "با اطمینان کشف کردن (رسمی find out)", "Tolerate" to "تحمل کردن (رسمی put up with)", "Eliminate" to "برطرف/حذف کردن (رسمی get rid of)", "Discern" to "تشخیص ظریف دادن"),
                vocabSetB = listOf("Ambiguity" to "ابهام", "Concise" to "موجز و کوتاه", "Redundant" to "زائد و تکراری", "Articulate" to "شیوا و رسا"),
                grammarDrills = listOf(
                    GrammarDrill("No sooner had the keynote ended ___ lively debate erupted.", "همین که سخنرانی اصلی تمام شد، بلافاصله بحث پرشوری درگرفت.", "than", listOf("when", "then", "that"), "جفت ثابت C2: No sooner ... than! (هرگز when نگذارید)."),
                    GrammarDrill("Hardly had we stepped outside ___ the downpour began.", "هنوز پا بیرون نگذاشته بودیم که رگبار شروع شد.", "when", listOf("than", "then", "that"), "جفت ثابت C2: Hardly / Scarcely ... when!"),
                    GrammarDrill("Investigators worked overnight to ___ the exact cause of the outage.", "بازرسان شبانه‌روز کار کردند تا علت دقیق قطعی را با اطمینان کشف کنند.", "ascertain", listOf("hang out", "put up", "run into"), "ascertain معادل فاخر و رسمی find out است."),
                    GrammarDrill("She wanted to attend the symposium, and so ___ I.", "او می‌خواست در همایش شرکت کند، و من هم همین‌طور.", "did", listOf("do", "was", "have"), "ایجاز و جایگزینی (Ellipsis): چون wanted گذشته است، so did I می‌آید.")
                ),
                sentenceBuilds = listOf(
                    SentenceBuild("باید هرگونه ابهام باقی‌مانده را برطرف کنیم", listOf("We", "must", "eliminate", "any", "lingering", "ambiguity"), listOf("get", "rid"), "lingering ambiguity = ابهام دیرپا."),
                    SentenceBuild("نوشتار موجز از متن پرحشو قدرتمندتر است", listOf("Concise", "writing", "is", "more", "powerful", "than", "redundant", "prose"), listOf("redundantly", "prosing"), "concise = کوتاه و پرمغز."),
                    SentenceBuild("قادر به تشخیص تفاوت ظریف لحن او بودم", listOf("I", "could", "discern", "a", "subtle", "shift", "in", "his", "tone"), listOf("discerning", "blunt"), "discern = درک کردن تفاوت باریک."),
                    SentenceBuild("در صورت لزوم، سند را اصلاح می‌کنیم", listOf("If", "necessary", "we", "shall", "amend", "the", "document"), listOf("necessity", "amending"), "If necessary شکل موجز (Ellipsis) برای If it is necessary است.")
                ),
                audioChoices = listOf(
                    AudioChoice("Switching smoothly from casual banter to formal diplomacy is a hallmark of mastery.", "جابه‌جایی نرم از شوخی خودمانی به دیپلماسی رسمی نشانه تسلط کامل است.", listOf("همیشه باید یک لحن داشت.", "شوخی ممنوع است.", "زبان رسمی کاربرد ندارد."), "hallmark = نشانه اصیل و شاخص."),
                    AudioChoice("Please omit redundant adjectives so your argument reads crisply.", "لطفاً صفات زائد را حذف کن تا استدلالت شفاف و تیز خوانده شود.", listOf("صفات بیشتری اضافه کن.", "متن را طولانی‌تر کن.", "استدلال را پاک کن."), "omit = حذف کردن، crisply = شفاف و دقیق."),
                    AudioChoice("The speaker was remarkably articulate even under intense questioning.", "سخنران حتی زیر پرسش‌های شدید به‌طرز چشمگیری شیوا و مسلط بود.", listOf("سخنران تپق زد.", "سوالی پرسیده نشد.", "سخنران سالن را ترک کرد."), "articulate = توانا در بیان روشن و شیوا.")
                ),
                writingDrills = listOf(
                    WritingDrill("باید ابهام را برطرف کنیم", "We must eliminate ambiguity", listOf("We must eliminate ambiguity", "We must eliminate the ambiguity", "We need to eliminate ambiguity"), "eliminate ambiguity", "لحن رسمی C2."),
                    WritingDrill("در صورت امکان، زودتر بیایید", "If possible, please arrive early", listOf("If possible, please arrive early", "If possible please arrive early", "Please arrive early if possible"), "If possible", "حذف هوشمندانه it is.")
                ),
                speakDrills = listOf(
                    SpeakDrill("No sooner had we resolved one challenge than a bolder opportunity emerged", "همین که یک چالش را حل کردیم، فرصتی جسورانه‌تر پدیدار شد", "جمله باشکوه با No sooner ... than."),
                    SpeakDrill("True eloquence lies in saying the exact right thing with zero wasted words", "فصاحت واقعی در گفتن دقیقاً حرف درست بدون حتی یک کلمه اضافه است", "تعریف ناب بلاغت در C2.")
                )
            ).build(),

            // UNIT 56
            CefrUnitBlueprint(
                id = "en_c2_u6", number = 56,
                titleFa = "قله نهایی: واژگان کمیاب و آزمون قهرمانان C2",
                subtitleFa = "پایان سفر A1 تا C2: ubiquitous, ephemeral, pragmatic, quintessential و تسلط بومی",
                grammarGuideFa = "تبریک بزرگ! شما به یونیت ۵۶ — قله نهایی استاندارد جهانی CEFR — رسیده‌اید. در اینجا واژگان ناب و دقیق سطح C2، ساختارهای دوگانه تفضیلی (The more..., the more...) و گفتمان انتقادی را تثبیت می‌کنید تا زبانتان در سطح IELTS 9 بدرخشد.",
                timedTitleFa = "چالش نهایی قهرمانان CEFR (تسلط C2)",
                timedSeconds = 100,
                lessonTitles = listOf("واژگان طلایی C2" to "ubiquitous, ephemeral, pragmatic", "تفضیلی دوگانه و تعادل" to "The more..., the wiser...", "تفکر انتقادی پیشرفته" to "Correlation vs Causation", "بیان فلسفی و جهانی" to "Not merely X, but Y", "کاربرد نیتیو" to "تسلط گفتاری C2", "جشن قهرمانی A1 تا C2" to "آزمون نهایی تسلط کامل"),
                vocabSetA = listOf("Ubiquitous" to "همه‌جاحاضر و فراگیر", "Ephemeral" to "گذرا و زودگذر", "Pragmatic" to "عمل‌گرا و واقع‌بین", "Quintessential" to "نمونه کامل و تمام‌عیار"),
                vocabSetB = listOf("Resilient" to "تاب‌آور و مقاوم", "Paradigm" to "الگوواره / چارچوب فکری", "Catalyst" to "عامل تحول و شتاب", "Indispensable" to "حیاتی و غیرقابل حذف"),
                grammarDrills = listOf(
                    GrammarDrill("Smartphones have become ___ in contemporary urban life.", "گوشی‌های هوشمند در زندگی شهری معاصر همه‌جاحاضر و فراگیر شده‌اند.", "ubiquitous", listOf("ephemeral", "obsolete", "scarce"), "ubiquitous = حاضر در همه‌جا."),
                    GrammarDrill("Viral fame on social platforms is notoriously ___.", "شهرت وایرال در شبکه‌های اجتماعی به‌طرز مشهوری زودگذر است.", "ephemeral", listOf("perpetual", "ubiquitous", "permanent"), "ephemeral = کوتاه‌عمر و گذرا."),
                    GrammarDrill("A ___ approach balances bold vision with practical constraints.", "رویکردی عمل‌گرایانه بین چشم‌انداز جسورانه و محدودیت‌های عملی تعادل می‌سازد.", "pragmatic", listOf("impractical", "ephemeral", "pedantic"), "pragmatic = واقع‌گرا و عمل‌گرا."),
                    GrammarDrill("The harder you train, the ___ fluent you inevitably become.", "هرچه بیشتر تمرین کنی، به‌طور اجتناب‌ناپذیر روان‌تر می‌شوی.", "more", listOf("most", "much", "very"), "تفضیلی دوگانه: The + comparative ..., the + comparative ...")
                ),
                sentenceBuilds = listOf(
                    SentenceBuild("همبستگی لزوماً به معنای رابطه علت و معلولی نیست", listOf("Correlation", "does", "not", "necessarily", "imply", "causation"), listOf("implying", "causes"), "گزاره کلیدی تفکر علمی در سطح جهانی."),
                    SentenceBuild("او نمونه کامل یک رهبر الهام‌بخش است", listOf("She", "is", "the", "quintessential", "example", "of", "an", "inspiring", "leader"), listOf("ephemeral", "a"), "quintessential = ناب‌ترین و کامل‌ترین نمونه."),
                    SentenceBuild("تسلط صرفاً حفظ قواعد نیست بلکه پذیرش دیدگاهی تازه است", listOf("Mastery", "is", "not", "merely", "memorizing", "rules", "but", "embracing", "a", "new", "lens"), listOf("only to", "embrace"), "ساختار باشکوه: not merely X, but Y."),
                    SentenceBuild("این پژوهش چارچوب فکری تازه‌ای پدید آورد", listOf("This", "research", "ushered", "in", "a", "new", "paradigm"), listOf("ephemeral", "out"), "usher in = نویدبخش و آغازگر دورانی تازه بودن.")
                ),
                audioChoices = listOf(
                    AudioChoice("True fluency empowers you to think, dream, and create effortlessly in a new tongue.", "روانی واقعی به تو قدرت می‌دهد بی‌تکلف در زبانی تازه بیندیشی، رؤیا ببینی و خلق کنی.", listOf("زبان فقط حفظ لغت است.", "تفکر در زبان دوم ممکن نیست.", "یادگیری تمام شده."), "in a new tongue = به زبانی تازه (تعبیر ادبی)."),
                    AudioChoice("A pragmatic strategy yields sustainable dividends over ephemeral hype.", "راهبرد عمل‌گرایانه در برابر هیاهوی زودگذر، ثمرات پایداری به بار می‌آورد.", listOf("هیاهو از عمل مهم‌تر است.", "راهبرد شکست خورد.", "ثمرات کوتاه‌مدت بهترند."), "yield dividends = ثمر و سود ارزشمند دادن."),
                    AudioChoice("Champion! You have completed all 56 units from CEFR A1 to C2 Mastery!", "قهرمان! هر ۵۶ یونیت استاندارد جهانی CEFR از A1 تا تسلط کامل C2 را فتح کردی!", listOf("هنوز شروع نکرده‌ای.", "فقط یک درس خواندی.", "دوره بسته است."), "بهت افتخار می‌کنیم! پاندا پولند برایت کف می‌زند!")
                ),
                writingDrills = listOf(
                    WritingDrill("هرچه بیشتر تمرین کنی، روان‌تر می‌شوی", "The more you practice, the more fluent you become", listOf("The more you practice, the more fluent you become", "The more you practice the more fluent you become", "The more you practise, the more fluent you become"), "The more..., the more...", "ساختار تفضیلی دوگانه."),
                    WritingDrill("رویکرد عمل‌گرایانه نتایج پایدار می‌آورد", "A pragmatic approach yields sustainable results", listOf("A pragmatic approach yields sustainable results", "A pragmatic approach brings sustainable results"), "pragmatic + sustainable", "جمله درخشان C2.")
                ),
                speakDrills = listOf(
                    SpeakDrill("Mastering English is not merely acquiring a skill, but unlocking the entire world", "تسلط بر انگلیسی صرفاً کسب یک مهارت نیست، بلکه گشودن دروازه تمام جهان است", "بیانیه قهرمانی پایان سفر CEFR!"),
                    SpeakDrill("Consistency turns ephemeral motivation into quintessential lifelong mastery", "استمرار، انگیزه زودگذر را به تسلط ناب و ماندگار یک عمر تبدیل می‌کند", "جمع‌بندی شکوهمند ۵۶ یونیت پولند!")
                )
            ).build()
        )
    )
}
