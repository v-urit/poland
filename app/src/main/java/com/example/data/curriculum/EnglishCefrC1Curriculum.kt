package com.example.data.curriculum

import com.example.data.model.CourseLevel
import com.example.data.model.CourseSection

/**
 * Complete CEFR Level C1 (Effective Operational Proficiency / Advanced):
 * 10 Full Units • 60 Lessons • 10 Timed Boss Challenges (240 Progressive 4-Stage Rounds).
 */
object EnglishCefrC1Curriculum {

    fun buildSectionC1(): CourseSection = CourseSection(
        id = "en_sec_c1",
        level = CourseLevel.ADVANCED,
        titleFa = "سطح C1: پیشرفته (Advanced)",
        subtitleFa = "۱۰ یونیت کامل (۶۰ درس) — وارونگی، جملات شکافته، نگارش آیلتس ۸، مذاکره اجرایی و استادی C1",
        cefrStandardNameFa = "استاندارد جهانی CEFR • سطح C1 (Advanced — کاربر ماهر)",
        startPointFa = "تسلط کاری و مکالمه روان سطح B2 (IELTS 6.0–6.5)",
        endGoalFa = "نگارش آکادمیک و آیلتس ۷.۵ تا ۸، وارونگی نحوی، بندهای وصفی، سخنرانی اجرایی، مذاکره استراتژیک و دیپلماسی کلامی",
        targetVocabFa = "۸۰۰۰+ واژه (Academic Word List + C1 Collocations)",
        examEquivalentFa = "معادل IELTS 7.0–8.0 | TOEFL 95–114 | Cambridge C1 Advanced (CAE)",
        canDoSkillsFa = listOf(
            "ساختارهای پیشرفته نمره ۸ آیلتس: Negative Inversion، Cleft Sentences و Participle Clauses",
            "نگارش علمی با پیونددهنده‌های سطح بالا، Hedging و تحلیل داده‌های پژوهشی",
            "وجه التزامی رسمی (Subjunctive)، دیپلماسی مدیریتی، مذاکره استراتژیک و مدیریت بحران"
        ),
        units = listOf(
            // UNIT 41
            CefrUnitBlueprint(
                id = "en_c1_u1", number = 41,
                titleFa = "وارونگی نحوی (Negative Inversion)",
                subtitleFa = "Not only did..., Never have I..., Rarely does..., Little did they know",
                grammarGuideFa = "وقتی برای تأکید و فصاحت بالا قید منفی یا محدودکننده را به ابتدای جمله می‌آوریم (Never, Rarely, Seldom, Not only, Little, Only after)، جای فعل کمکی و فاعل برعکس می‌شود — مثل جمله پرسشی!",
                timedTitleFa = "چالش تایمی یونیت ۴۱: استاد وارونگی",
                lessonTitles = listOf("Never و Rarely" to "وارونگی قیدهای تکرار", "Not only ... but also" to "جملات تأکیدی دوگانه", "Little و Seldom" to "روایت دراماتیک", "Only after / Not until" to "وارونگی در بند دوم!", "کاربرد در اسپیکینگ" to "یادآوری فعال", "آزمون استادی یونیت ۴۱" to "تسلط کامل وارونگی"),
                vocabSetA = listOf("Rarely" to "به‌ندرت", "Seldom" to "به‌ندرت (رسمی)", "Remarkable" to "شگفت‌انگیز / چشمگیر", "Dedication" to "تعهد و پشتکار"),
                vocabSetB = listOf("Witness" to "شاهد بودن", "Arise" to "پیش آمدن (فرصت/مسئله)", "Underestimate" to "دست‌کم گرفتن", "Magnitude" to "عظمت / مقیاس"),
                grammarDrills = listOf(
                    GrammarDrill("Never ___ I witnessed such extraordinary teamwork.", "هرگز شاهد چنین کار تیمی فوق‌العاده‌ای نبوده‌ام.", "have", listOf("did", "was", "am"), "Never + have + فاعل + شکل سوم فعل (witnessed)."),
                    GrammarDrill("Not only ___ she lead the project, but she also mentored newcomers.", "او نه تنها پروژه را رهبری کرد، بلکه تازه‌واردها را نیز آموزش داد.", "did", listOf("was", "does", "has"), "چون led در گذشته بود، با Not only فعل کمکی did می‌آید و lead ساده می‌شود."),
                    GrammarDrill("Rarely ___ such a breakthrough occur overnight.", "به‌ندرت چنین دستاورد بزرگی یک‌شبه رخ می‌دهد.", "does", listOf("is", "has", "do"), "such a breakthrough مفرد و فعل occur ساده است ← does."),
                    GrammarDrill("Little ___ they realize how transformative the discovery would be.", "اصلاً متوجه نشده بودند که آن کشف چقدر دگرگون‌کننده خواهد بود.", "did", listOf("were", "have", "are"), "Little + did + فاعل + realize.")
                ),
                sentenceBuilds = listOf(
                    SentenceBuild("به ندرت چنین فرصتی دو بار پیش می‌آید", listOf("Seldom", "does", "such", "an", "opportunity", "arise", "twice"), listOf("is", "arises"), "Seldom + does + فاعل + arise."),
                    SentenceBuild("او نه تنها برنده شد، بلکه رکورد را هم شکست", listOf("Not", "only", "did", "he", "win", "but", "he", "also", "broke", "the", "record"), listOf("won", "does"), "جمله استاندارد نمره ۸ آیلتس!"),
                    SentenceBuild("تحت هیچ شرایطی نباید رمز را فاش کنید", listOf("Under", "no", "circumstances", "should", "you", "disclose", "the", "code"), listOf("you should", "mustn't"), "Under no circumstances + فعل کمکی + فاعل."),
                    SentenceBuild("تنها پس از پایان جلسه متوجه اشتباه شدیم", listOf("Only", "after", "the", "meeting", "ended", "did", "we", "notice", "the", "error"), listOf("we did", "noticed"), "نکته طلایی C1: با Only after وارونگی در بند اصلی (بخش دوم) رخ می‌دهد!")
                ),
                audioChoices = listOf(
                    AudioChoice("Not until the final chapter does the author reveal the twist.", "تا فصل پایانی نویسنده پیچش داستانی را فاش نمی‌کند.", listOf("نویسنده در فصل اول همه چیز را گفت.", "کتاب پایانی ندارد.", "داستان پیچشی ندارد."), "Not until + ... + does + فاعل."),
                    AudioChoice("No way am I going to give up after coming this far!", "عمراً بعد از این همه مسیر آمدن تسلیم شوم!", listOf("الان تسلیم می‌شوم.", "هنوز شروع نکرده‌ام.", "راهی باقی نمانده."), "وارونگی در مکالمه محاوره‌ای پرانرژی هم به کار می‌رود!"),
                    AudioChoice("Rarely have policymakers faced a dilemma of this scale.", "سیاست‌گذاران به‌ندرت با دوراهی‌ای در این مقیاس روبه‌رو شده‌اند.", listOf("این مشکل ساده‌ای است.", "سیاست‌گذاران همیشه همین کار را می‌کنند.", "دوراهی حل شد."), "dilemma = دوراهی دشوار.")
                ),
                writingDrills = listOf(
                    WritingDrill("هرگز چنین منظره‌ای ندیده‌ام", "Never have I seen such a view", listOf("Never have I seen such a view", "Never have I seen such a sight", "Never have I seen a view like this"), "Never have I seen...", "وارونگی حال کامل."),
                    WritingDrill("او نه تنها سریع است، بلکه دقیق هم هست", "Not only is he fast, but he is also accurate", listOf("Not only is he fast, but he is also accurate", "Not only is she fast, but she is also accurate", "Not only is he fast but he is also accurate"), "Not only is he...", "فعل is قبل از فاعل می‌آید.")
                ),
                speakDrills = listOf(
                    SpeakDrill("Not only does regular reading expand vocabulary, it also sharpens critical thinking", "مطالعه منظم نه تنها واژگان را گسترش می‌دهد، تفکر انتقادی را هم صیقل می‌دهد", "جمله طلایی برای Speaking Part 3 آیلتس."),
                    SpeakDrill("Little did I know that one decision would shape my entire career", "هیچ نمی‌دانستم که یک تصمیم کل مسیر شغلی‌ام را شکل خواهد داد", "بیان داستانی بسیار تأثیرگذار.")
                )
            ).build(),

            // UNIT 42
            CefrUnitBlueprint(
                id = "en_c1_u2", number = 42,
                titleFa = "جملات شکافته تأکیدی (Cleft Sentences)",
                subtitleFa = "برجسته‌سازی دقیق پیام با It is... that و What... is / All I need is",
                grammarGuideFa = "جملات شکافته مانند نورافکن عمل می‌کنند و تمرکز مخاطب را روی بخش کلیدی پیام می‌برند: It-cleft (It was her clarity that won the room) و Wh-cleft (What matters most is consistency).",
                timedTitleFa = "چالش تایمی یونیت ۴۲: نورافکن تأکید",
                lessonTitles = listOf("ساختار It-cleft" to "It was X that...", "ساختار Wh-cleft" to "What I love is...", "All / The thing that" to "تأکید طبیعی در مکالمه", "تأکید بر علت و زمان" to "The reason why...", "اقناع با Cleft" to "مرور یونیت ۴۰"),
                vocabSetA = listOf("Clarity" to "شفافیت بیان", "Consistency" to "تداوم و استمرار", "Persistence" to "پشتکار", "Decisive" to "تعیین‌کننده / قاطع"),
                vocabSetB = listOf("Emphasize" to "تأکید کردن", "Highlight" to "برجسته کردن", "Catalyst" to "کاتالیزور / عامل شتاب", "Pivot" to "چرخش راهبردی"),
                grammarDrills = listOf(
                    GrammarDrill("___ impressed the jury most was his calm composure.", "چیزی که بیش از همه هیئت داوران را تحت تأثیر گذاشت، خونسردی او بود.", "What", listOf("That", "Which", "How"), "Wh-cleft با What شروع می‌شود."),
                    GrammarDrill("It was her persistence ___ ultimately turned the project around.", "این پشتکار او بود که سرانجام پروژه را به مسیر موفقیت برگرداند.", "that", listOf("what", "where", "whom"), "ساختار It was + عنصر تأکید + that."),
                    GrammarDrill("All I ___ is five minutes of quiet to review my notes.", "تمام چیزی که نیاز دارم پنج دقیقه سکوت برای مرور یادداشت‌هایم است.", "need", listOf("needing", "needed to", "am need"), "All I need is... = تنها چیزی که می‌خواهم..."),
                    GrammarDrill("The reason ___ the campaign succeeded was authentic storytelling.", "دلیل موفقیت کمپین، داستان‌گویی اصیل بود.", "why", listOf("because", "what", "which"), "نکته: بعد از The reason هرگز because نیاورید؛ The reason why ... is that.")
                ),
                sentenceBuilds = listOf(
                    SentenceBuild("این استمرار است که تفاوت را می‌سازد", listOf("It", "is", "consistency", "that", "makes", "the", "difference"), listOf("what", "make"), "It-cleft برای شعارها و استدلال قوی."),
                    SentenceBuild("چیزی که بیشتر از همه مهم است صداقت است", listOf("What", "matters", "most", "is", "honesty"), listOf("That", "matter"), "What matters most is..."),
                    SentenceBuild("کاری که باید الان بکنیم بازنگری در برنامه است", listOf("What", "we", "need", "to", "do", "now", "is", "revise", "the", "plan"), listOf("That", "revising"), "جمله بسیار پرکاربرد در مدیریت جلسات."),
                    SentenceBuild("این در سال ۲۰۲۲ بود که تیم را تأسیس کردیم", listOf("It", "was", "in", "2022", "that", "we", "founded", "the", "team"), listOf("when", "found"), "تأکید بر زمان با It was in [year] that...")
                ),
                audioChoices = listOf(
                    AudioChoice("What sets this product apart is its effortless user experience.", "چیزی که این محصول را متمایز می‌کند تجربه کاربری بی‌دردسر آن است.", listOf("محصول شبیه بقیه است.", "کار با محصول سخت است.", "محصول متوقف شد."), "set apart = متمایز کردن."),
                    AudioChoice("It wasn't the cost that worried us, it was the tight timeline.", "هزینه نبود که ما را نگران کرد، بلکه زمان‌بندی فشرده بود.", listOf("هزینه خیلی زیاد بود.", "زمان کافی داشتیم.", "اصلاً نگران نبودیم."), "اصلاح سوءتفاهم با It wasn't X, it was Y!"),
                    AudioChoice("The thing that surprised me most was how welcoming everyone was.", "چیزی که بیش از همه غافلگیرم کرد مهمان‌نوازی همه بود.", listOf("هیچکس خوشامد نگفت.", "همه‌چیز قابل پیش‌بینی بود.", "زود برگشتم."), "The thing that... بسیار طبیعی در اسپیکینگ C1.")
                ),
                writingDrills = listOf(
                    WritingDrill("آنچه اهمیت دارد کیفیت است", "What matters is quality", listOf("What matters is quality", "What is important is quality"), "What matters is...", "کوتاه و نافذ."),
                    WritingDrill("این تو بودی که الهام‌بخش من شدی", "It was you who inspired me", listOf("It was you who inspired me", "It was you that inspired me"), "It was you who/that...", "تأکید عاطفی قوی.")
                ),
                speakDrills = listOf(
                    SpeakDrill("What truly distinguishes great leaders is their ability to listen", "آنچه رهبران بزرگ را واقعاً متمایز می‌کند توانایی شنیدن آن‌هاست", "جمله فوق‌العاده فاخر برای سخنرانی."),
                    SpeakDrill("It is through consistent daily habits that lasting mastery is built", "از طریق عادت‌های روزانه پیوسته است که تسلط ماندگار ساخته می‌شود", "ترکیب Cleft + Passive.")
                )
            ).build(),

            // UNIT 43
            CefrUnitBlueprint(
                id = "en_c1_u3", number = 43,
                titleFa = "بندهای وصفی کوتاه‌شده (Participle Clauses)",
                subtitleFa = "خلاصه‌سازی شیک جملات بلند: Having finished..., Driven by..., Looking out...",
                grammarGuideFa = "در متون سطح C1 دو بند طولانی را با فعل-ing (معلوم)، شکل سوم فعل (مجهول) یا Having + P.P (تقدم زمانی) ادغام می‌کنیم. قانون حیاتی: فاعل جمله اصلی باید دقیقاً همان فاعل بند کوتاه باشد!",
                timedTitleFa = "چالش تایمی یونیت ۴۳: ایجاز حرفه‌ای",
                lessonTitles = listOf("بند معلوم (-ing)" to "Walking along the river...", "بند مجهول (P.P)" to "Built in 1890, the tower...", "تقدم زمانی (Having + P.P)" to "Having completed the task...", "پرهیز از Dangling Modifier" to "خطای پنهان آیلتس", "بازنویسی متون C1" to "مرور یونیت ۴۱"),
                vocabSetA = listOf("Inspired by" to "با الهام از", "Driven by" to "با انگیزه / هدایت‌شده توسط", "Faced with" to "در مواجهه با", "Equipped with" to "مجهز به"),
                vocabSetB = listOf("Streamline" to "ساده و کارآمد کردن", "Assumption" to "پیش‌فرض", "Overlook" to "نادیده گرفتن / مشرف بودن", "Compelling" to "قانع‌کننده و گیرا"),
                grammarDrills = listOf(
                    GrammarDrill("___ completed her doctorate, she founded a biotech startup.", "پس از اتمام دکترایش، یک استارتاپ زیست‌فناوری تأسیس کرد.", "Having", listOf("Have", "Had", "Being"), "Having + P.P نشان می‌دهد کار اول پیش از کار دوم تمام شده."),
                    GrammarDrill("___ by curiosity, the researcher questioned every prevailing assumption.", "پژوهشگر که کنجکاوی هدایتش می‌کرد، هر پیش‌فرض رایجی را به چالش کشید.", "Driven", listOf("Driving", "Drive", "Having drive"), "معنای مجهول (رانده‌شده توسط کنجکاوی) ← شکل سوم (Driven)."),
                    GrammarDrill("___ carefully, the dataset reveals a striking seasonal pattern.", "اگر با دقت تحلیل شود، مجموعه داده یک الگوی فصلی چشمگیر را آشکار می‌کند.", "Analyzed", listOf("Analyzing", "Analyze", "Having analyze"), "چون dataset مورد تحلیل قرار می‌گیرد، شکل سوم مجهول (Analyzed) می‌آید."),
                    GrammarDrill("Not ___ what to expect, we prepared for every scenario.", "از آنجا که نمی‌دانستیم چه انتظاری داشته باشیم، برای هر سناریویی آماده شدیم.", "knowing", listOf("known", "know", "knew"), "منفی بند وصفی معلوم: Not + verb-ing.")
                ),
                sentenceBuilds = listOf(
                    SentenceBuild("در مواجهه با بودجه محدود، تیم راه‌حلی خلاقانه یافت", listOf("Faced", "with", "a", "tight", "budget", "the", "team", "found", "a", "creative", "solution"), listOf("Facing", "Face"), "Faced with = در مواجهه با (بسیار پرکاربرد در C1)."),
                    SentenceBuild("با داشتن ده سال تجربه، او گزینه ایده‌آلی است", listOf("Having", "ten", "years", "of", "experience", "she", "is", "the", "ideal", "candidate"), listOf("Had", "Have"), "بند کوتاه برای بیان علت."),
                    SentenceBuild("این موزه که در سال ۱۹۲۰ ساخته شد، سالانه میلیون‌ها بازدیدکننده دارد", listOf("Built", "in", "1920", "the", "museum", "attracts", "millions", "annually"), listOf("Building", "Build"), "حذف which was برای فصاحت بالاتر."),
                    SentenceBuild("او با لبخند گرم به مهمانان خوشامد گفت", listOf("Smiling", "warmly", "she", "welcomed", "the", "guests"), listOf("Smiled", "Smile"), "دو عمل هم‌زمان با یک فاعل.")
                ),
                audioChoices = listOf(
                    AudioChoice("Equipped with modern sensors, the satellite maps ocean currents accurately.", "ماهواره که به حسگرهای مدرن مجهز است، جریان‌های اقیانوسی را دقیق نقشه‌برداری می‌کند.", listOf("ماهواره حسگر ندارد.", "نقشه‌برداری متوقف شد.", "ماهواره سقوط کرد."), "Equipped with = مجهز به."),
                    AudioChoice("Having reviewed all submissions, the panel selected three finalists.", "پس از بررسی همه آثار ارسالی، هیئت داوران سه فینالیست را برگزید.", listOf("هیئت داوران هنوز آثار را ندیده.", "فینالیستی انتخاب نشد.", "مسابقه لغو شد."), "تقدم زمانی شفاف با Having reviewed."),
                    AudioChoice("Looking at the big picture, the transition makes complete sense.", "با نگاه به تصویر کلان، این گذار کاملاً منطقی است.", listOf("تصویر تار است.", "گذار بی‌معنی است.", "جزئیات مهم‌ترند."), "the big picture = دید کلان و جامع.")
                ),
                writingDrills = listOf(
                    WritingDrill("پس از اتمام کار، به خانه رفتم", "Having finished my work, I went home", listOf("Having finished my work, I went home", "Having finished work, I went home", "Having finished my work I went home"), "Having finished...", "تقدم زمانی شیک C1."),
                    WritingDrill("با الهام از طبیعت، این پارک طراحی شد", "Inspired by nature, this park was designed", listOf("Inspired by nature, this park was designed", "Inspired by nature, the park was designed"), "Inspired by...", "بند مجهول.")
                ),
                speakDrills = listOf(
                    SpeakDrill("Faced with rapid technological shifts, lifelong learning has become indispensable", "در مواجهه با تحولات سریع فناوری، یادگیری مادام‌العمر ضروری شده است", "indispensable = ضروری و غیرقابل جایگزین."),
                    SpeakDrill("Having lived in three different cities, I adapt easily to new cultures", "با تجربه زندگی در سه شهر متفاوت، به‌آسانی با فرهنگ‌های جدید سازگار می‌شوم", "جمله درخشان در مصاحبه و آیلتس.")
                )
            ).build(),

            // UNIT 44
            CefrUnitBlueprint(
                id = "en_c1_u4", number = 44,
                titleFa = "پیونددهنده‌های آکادمیک و انسجام متن",
                subtitleFa = "Albeit, Notwithstanding, Whereas, Nevertheless, Consequently, In light of",
                grammarGuideFa = "تفاوت متن متوسط با متن آیلتس ۸ در پیونددهنده‌هاست! albeit (هرچند — قبل از صفت/قید بدون فعل)، whereas (در حالی که — تضاد)، notwithstanding (علی‌رغم — رسمی)، consequently (در نتیجه) و in light of (با توجه به شواهد).",
                timedTitleFa = "چالش تایمی یونیت ۴۴: معمار انسجام",
                lessonTitles = listOf("تضاد دقیق (Whereas/Albeit)" to "مقایسه و قید محدودیت", "نتیجه‌گیری (Consequently)" to "علت و معلول رسمی", "علی‌رغم (Notwithstanding)" to "زبان رسمی و حقوقی", "ارجاع (In light of)" to "پیوند پاراگراف‌ها", "ویرایش متن آکادمیک" to "مرور یونیت ۴۲"),
                vocabSetA = listOf("Albeit" to "هرچند / اگرچه (قبل از صفت)", "Whereas" to "در حالی که (تضاد)", "Nevertheless" to "با این وجود", "Consequently" to "در نتیجه / بالنتیجه"),
                vocabSetB = listOf("Notwithstanding" to "علی‌رغمِ", "In light of" to "با توجه به / در پرتوِ", "Furthermore" to "افزون بر این", "Conversely" to "برعکس / در نقطه مقابل"),
                grammarDrills = listOf(
                    GrammarDrill("The reform proved effective, ___ expensive to implement.", "اصلاحات مؤثر از آب درآمد، هرچند اجرای آن پرهزینه بود.", "albeit", listOf("despite", "although it", "however"), "albeit مستقیم قبل از صفت (expensive) می‌آید و فعل نمی‌خواهد!"),
                    GrammarDrill("Wind energy is renewable, ___ coal reserves are finite.", "انرژی باد تجدیدپذیر است، در حالی که ذخایر زغال‌سنگ محدودند.", "whereas", listOf("albeit", "therefore", "despite"), "whereas دو جمله متضاد را در یک ساختار مقایسه می‌کند."),
                    GrammarDrill("___ recent findings, the guidelines have been revised.", "با توجه به یافته‌های اخیر، دستورالعمل‌ها بازنگری شده‌اند.", "In light of", listOf("Whereas", "Albeit", "Conversely"), "In light of + اسم = در پرتو / با توجه به."),
                    GrammarDrill("The initial trials failed; ___, the team refused to abandon the concept.", "آزمایش‌های اولیه شکست خورد؛ با این وجود تیم حاضر نشد ایده را رها کند.", "nevertheless", listOf("consequently", "therefore", "moreover"), "nevertheless / nonetheless = با این وجود.")
                ),
                sentenceBuilds = listOf(
                    SentenceBuild("در نتیجه، هزینه‌های عملیاتی به شدت کاهش یافت", listOf("Consequently", "operational", "costs", "declined", "sharply"), listOf("However", "decline"), "Consequently برای نتیجه منطقی."),
                    SentenceBuild("علی‌رغم تردیدها، پروژه به موقع تحویل شد", listOf("Notwithstanding", "the", "doubts", "the", "project", "was", "delivered", "on", "time"), listOf("Whereas", "Albeit"), "معادل بسیار رسمی Despite."),
                    SentenceBuild("افزون بر این، این روش کاملاً پایدار است", listOf("Furthermore", "this", "method", "is", "entirely", "sustainable"), listOf("Conversely", "However"), "Furthermore برای افزودن استدلال هم‌سو."),
                    SentenceBuild("برعکس، مناطق روستایی جمعیت کمتری داشتند", listOf("Conversely", "rural", "areas", "experienced", "lower", "density"), listOf("Furthermore", "Therefore"), "Conversely = برعکسِ مورد قبلی.")
                ),
                audioChoices = listOf(
                    AudioChoice("Progress was steady, albeit slower than originally projected.", "پیشرفت پیوسته بود، هرچند کندتر از آنچه ابتدا پیش‌بینی شده بود.", listOf("هیچ پیشرفتی نبود.", "پیشرفت سریع‌تر از انتظار بود.", "پروژه متوقف شد."), "کاربرد کلاسیک و فوق‌العاده زیبا از albeit."),
                    AudioChoice("In light of shifting demographics, cities must rethink public transit.", "با توجه به تغییرات جمعیتی، شهرها باید در حمل‌ونقل عمومی بازنگری کنند.", listOf("جمعیت ثابت مانده.", "حمل‌ونقل عمومی لازم نیست.", "شهرها کوچک می‌شوند."), "rethink = بازاندیشی کردن."),
                    AudioChoice("The proposal has merit; nonetheless, several logistical hurdles remain.", "پیشنهاد ارزشمند است؛ با این حال چند مانع اجرایی باقی مانده است.", listOf("پیشنهاد بی‌ارزش است.", "هیچ مانعی وجود ندارد.", "پروژه دیروز تمام شد."), "has merit = دارای ارزش و منطق است.")
                ),
                writingDrills = listOf(
                    WritingDrill("با این وجود، ما ادامه دادیم", "Nevertheless, we continued", listOf("Nevertheless, we continued", "Nonetheless, we continued", "Nevertheless we continued"), "Nevertheless", "پیوند تضاد قوی."),
                    WritingDrill("در حالی که او سریع است، من دقیق هستم", "Whereas he is fast, I am precise", listOf("Whereas he is fast, I am precise", "Whereas she is fast, I am precise", "He is fast, whereas I am precise"), "whereas", "مقایسه دو ویژگی متضاد.")
                ),
                speakDrills = listOf(
                    SpeakDrill("The solution is elegant, albeit slightly resource-intensive", "راه‌حل بسیار شیک است، هرچند کمی پرمصرف از نظر منابع", "کاربرد طبیعی albeit در گفتار تخصصی."),
                    SpeakDrill("In light of all the evidence, a balanced approach seems wisest", "با توجه به همه شواهد، رویکردی متعادل عاقلانه‌ترین گزینه به نظر می‌رسد", "جمع‌بندی درخشان برای مقالات و ارائه‌ها.")
                )
            ).build(),

            // UNIT 45
            CefrUnitBlueprint(
                id = "en_c1_u5", number = 45,
                titleFa = "نگارش علمی، تعدیل ادعا (Hedging) و آیلتس",
                subtitleFa = "پرهیز از مطلق‌گویی: tends to, arguably, plausible, empirical evidence",
                grammarGuideFa = "در نوشتار آکادمیک و آیلتس ۷.۵+، ادعاهای مطلق و خام (X always proves Y) نمره کم می‌کنند! از زبان تعدیل‌شده (Hedging) استفاده کنید: tends to (تمایل دارد که)، appears to، arguably (به‌طور مستدل می‌توان گفت)، suggests that (حاکی از آن است).",
                timedTitleFa = "چالش تایمی یونیت ۴۵: پژوهشگر آکادمیک",
                lessonTitles = listOf("فلسفه Hedging" to "تفاوت ادعای خام و علمی", "قیدهای تعدیل" to "arguably, largely, seemingly", "افعال استناد علمی" to "suggest, indicate, imply", "صفت‌های سنجش" to "plausible, empirical, viable", "پاراگراف آیلتس ۸" to "مرور یونیت ۴۳"),
                vocabSetA = listOf("Arguably" to "به‌طور مستدل / شاید بتوان گفت", "Empirical" to "تجربی (مبتنی بر داده)", "Plausible" to "منطقی و پذیرفتنی", "Viable" to "عملیاتی و شدنی"),
                vocabSetB = listOf("Indicate" to "نشان دادن / حاکی بودن", "Tend to" to "تمایل داشتن به / معمولاً چنین بودن", "Substantial" to "چشمگیر / قابل توجه", "Nuanced" to "دارای ظرافت و جزئیات"),
                grammarDrills = listOf(
                    GrammarDrill("Empirical studies ___ that bilingualism delays cognitive decline.", "پژوهش‌های تجربی حاکی از آنند که دوزبانگی افت شناختی را به تأخیر می‌اندازد.", "suggest", listOf("prove 100%", "say always", "telling"), "suggest / indicate استاندارد طلایی نگارش علمی است."),
                    GrammarDrill("This is ___ the most influential invention of the 21st century.", "این به‌طور مستدل اثرگذارترین اختراع قرن بیست‌ویکم است.", "arguably", listOf("arguing", "argument", "argued"), "arguably از مطلق‌گویی پرهیز می‌کند و استدلال را حرفه‌ای می‌کند."),
                    GrammarDrill("Without proper planning, mega-projects ___ to exceed their budgets.", "بدون برنامه‌ریزی مناسب، ابرپروژه‌ها معمولاً از بودجه خود فراتر می‌روند.", "tend", listOf("always", "must", "forced"), "tend to + فعل ساده = غالباً چنین گرایشی داشتن."),
                    GrammarDrill("Solar desalination offers a ___ alternative for arid regions.", "شیرین‌سازی خورشیدی جایگزینی عملیاتی برای مناطق خشک ارائه می‌دهد.", "viable", listOf("impossible", "viably", "viability"), "viable alternative = جایگزین شدنی و پایدار.")
                ),
                sentenceBuilds = listOf(
                    SentenceBuild("شواهد نشان می‌دهد این رویکرد مؤثر است", listOf("The", "evidence", "indicates", "that", "this", "approach", "is", "effective"), listOf("indicate", "proves always"), "evidence مفرد است ← indicates."),
                    SentenceBuild("این توضیح کاملاً منطقی به نظر می‌رسد", listOf("This", "explanation", "appears", "entirely", "plausible"), listOf("plausibly", "appearing"), "appears + صفت."),
                    SentenceBuild("تأثیر آن عمدتاً به عوامل محلی بستگی دارد", listOf("Its", "impact", "largely", "depends", "on", "local", "factors"), listOf("depend", "in"), "largely = تا حد زیادی / عمدتاً."),
                    SentenceBuild("نیازمند ارزیابی دقیق‌تر و ظریف‌تری هستیم", listOf("We", "require", "a", "more", "nuanced", "assessment"), listOf("nuance", "most"), "nuanced assessment = ارزیابی چندبعدی و دقیق.")
                ),
                audioChoices = listOf(
                    AudioChoice("While promising, the therapy requires further longitudinal trials.", "هرچند امیدوارکننده است، این روش درمانی به آزمایش‌های بلندمدت بیشتری نیاز دارد.", listOf("درمان کاملاً تایید شد.", "درمان شکست خورد.", "آزمایشی لازم نیست."), "longitudinal = طولی / در بازه زمانی بلندمدت."),
                    AudioChoice("It would be premature to draw definitive conclusions from a small sample.", "نتیجه‌گیری قطعی از یک نمونه کوچک زودهنگام خواهد بود.", listOf("نمونه کوچک کافی است.", "نتایج کاملاً قطعی‌اند.", "آزمایش تمام شده."), "premature = پیش از موعد / عجولانه."),
                    AudioChoice("Higher education tends to correlate with broader career mobility.", "تحصیلات عالی معمولاً با تحرک شغلی گسترده‌تر همبستگی دارد.", listOf("تحصیلات بی‌تأثیر است.", "همبستگی وجود ندارد.", "همه شغل‌ها یکسانند."), "correlate with = همبستگی داشتن با.")
                ),
                writingDrills = listOf(
                    WritingDrill("داده‌ها حاکی از یک روند صعودی است", "The data suggests an upward trend", listOf("The data suggests an upward trend", "The data indicates an upward trend", "The data suggest an upward trend"), "suggests / indicates", "upward trend = روند صعودی."),
                    WritingDrill("این راه‌حلی عملیاتی است", "This is a viable solution", listOf("This is a viable solution", "It is a viable solution"), "viable", "واژه کلیدی C1.")
                ),
                speakDrills = listOf(
                    SpeakDrill("Arguably, the greatest challenge lies in balancing innovation with ethics", "به‌طور مستدل، بزرگ‌ترین چالش در تعادل میان نوآوری و اخلاق نهفته است", "lies in = نهفته در."),
                    SpeakDrill("A nuanced perspective avoids oversimplifying complex social issues", "دیدگاه ظریف از ساده‌انگاری مسائل پیچیده اجتماعی پرهیز می‌کند", "oversimplify = بیش از حد ساده کردن.")
                )
            ).build(),

            // UNIT 46
            CefrUnitBlueprint(
                id = "en_c1_u6", number = 46,
                titleFa = "تحلیل داده، علت و معلول و کالوکیشن پژوهشی",
                subtitleFa = "mitigate, exacerbate, surge, plateau, plummet و توصیف نمودارهای آیلتس",
                grammarGuideFa = "در تحلیل گزارش‌ها و Task 1 آیلتس به جای go up/go down از افعال دقیق استفاده کنید: surge / soar (جهش ناگهانی)، plummet (سقوط شدید)، fluctuate (نوسان کردن)، plateau (ثابت ماندن). و برای مسائل: mitigate (کاهش شدت خطر)، exacerbate (تشدید مشکل).",
                timedTitleFa = "چالش تایمی یونیت ۴۶: تحلیل‌گر داده",
                lessonTitles = listOf("تغییرات نمودار" to "surge, plummet, plateau", "تشدید و مهار" to "exacerbate vs mitigate", "علت و معلول C1" to "stem from / trigger / give rise to", "کالوکیشن‌های آماری" to "sharp decline / steady growth", "گزارش تحلیلی کامل" to "مرور یونیت ۴۴"),
                vocabSetA = listOf("Mitigate" to "کاهش دادن شدت آسیب/خطر", "Exacerbate" to "تشدید کردن مشکل", "Surge" to "جهش ناگهانی", "Plateau" to "ثابت ماندن روی یک سطح"),
                vocabSetB = listOf("Plummet" to "سقوط شدید کردن", "Fluctuate" to "نوسان داشتن", "Stem from" to "ناشی شدن از", "Trigger" to "جرقه زدن / باعث شروع شدن"),
                grammarDrills = listOf(
                    GrammarDrill("Urban forests help ___ the urban heat island effect.", "جنگل‌های شهری به کاهش اثر جزیره گرمایی شهر کمک می‌کنند.", "mitigate", listOf("exacerbate", "plummet", "escalate"), "mitigate همیشه با risk/impact/damage می‌آید."),
                    GrammarDrill("Ignoring supply bottlenecks will only ___ inflation.", "نادیده گرفتن گلوگاه‌های تأمین فقط تورم را تشدید خواهد کرد.", "exacerbate", listOf("mitigate", "alleviate", "plateau"), "exacerbate = بدتر کردن وضعیت نامطلوب."),
                    GrammarDrill("After rising sharply for three years, sales finally ___ in 2024.", "پس از سه سال رشد تند، فروش سرانجام در ۲۰۲۴ در یک سطح ثابت ماند.", "plateaued", listOf("plummeted", "surged", "triggered"), "plateau = به کفه/ثبات رسیدن پس از رشد."),
                    GrammarDrill("Many chronic misunderstandings ___ from poor communication.", "بسیاری از سوءتفاهم‌های مزمن ناشی از ارتباط ضعیف هستند.", "stem", listOf("trigger", "surge", "mitigate"), "stem from = ریشه گرفتن / ناشی شدن از.")
                ),
                sentenceBuilds = listOf(
                    SentenceBuild("تقاضا برای خودروهای برقی جهش ناگهانی کرد", listOf("Demand", "for", "electric", "vehicles", "surged", "dramatically"), listOf("plummeted", "plateau"), "surge dramatically = جهش چشمگیر."),
                    SentenceBuild("این سیاست باعث رشد پایدار اقتصادی شد", listOf("This", "policy", "gave", "rise", "to", "sustainable", "growth"), listOf("stemmed", "from"), "give rise to = موجب پیدایش چیزی شدن."),
                    SentenceBuild("قیمت‌ها در طول فصل به‌طور خفیفی نوسان داشتند", listOf("Prices", "fluctuated", "mildly", "throughout", "the", "season"), listOf("plateaued", "plummeted"), "fluctuate mildly = نوسان ملایم."),
                    SentenceBuild("تأخیرهای مداوم باعث افت شدید اعتماد شد", listOf("Repeated", "delays", "triggered", "a", "steep", "drop", "in", "trust"), listOf("stemmed", "mitigated"), "steep drop = افت تند.")
                ),
                audioChoices = listOf(
                    AudioChoice("Renewable adoption soared while coal consumption plummeted.", "به‌کارگیری انرژی تجدیدپذیر اوج گرفت در حالی که مصرف زغال‌سنگ سقوط کرد.", listOf("هر دو کاهش یافتند.", "مصرف زغال‌سنگ بیشتر شد.", "تغییری رخ نداد."), "تضاد فوق‌العاده دقیق: soar در برابر plummet."),
                    AudioChoice("Preventive maintenance significantly mitigates operational downtime.", "نگهداری پیشگیرانه به‌طور معناداری زمان ازکارافتادگی را کاهش می‌دهد.", listOf("نگهداری مشکل را بدتر می‌کند.", "هیچ تأثیری ندارد.", "زمان توقف دو برابر شد."), "downtime = زمان توقف سیستم."),
                    AudioChoice("The shortage stemmed largely from unexpected port closures.", "کمبود عمدتاً ناشی از تعطیلی غیرمنتظره بنادر بود.", listOf("بنادر باز بودند.", "کمبودی وجود نداشت.", "محصولات زیاد بودند."), "stem largely from = عمدتاً ناشی از.")
                ),
                writingDrills = listOf(
                    WritingDrill("این اقدام ریسک را کاهش می‌دهد", "This measure mitigates the risk", listOf("This measure mitigates the risk", "This action mitigates the risk", "This mitigates the risk"), "mitigates the risk", "کالوکیشن طلایی C1."),
                    WritingDrill("فروش به شدت سقوط کرد", "Sales plummeted sharply", listOf("Sales plummeted sharply", "Sales plummeted", "Sales dropped sharply"), "plummeted", "توصیف افت تند.")
                ),
                speakDrills = listOf(
                    SpeakDrill("After a period of volatility, the market appears to have plateaued", "پس از دوره‌ای از نوسان، به نظر می‌رسد بازار به ثبات رسیده است", "volatility = بی‌ثباتی و نوسان شدید."),
                    SpeakDrill("Targeted policies can both mitigate climate risk and spur innovation", "سیاست‌های هدفمند هم ریسک اقلیمی را کم می‌کنند و هم به نوآوری شتاب می‌دهند", "spur innovation = به نوآوری انگیزه و شتاب دادن.")
                )
            ).build(),

            // UNIT 47
            CefrUnitBlueprint(
                id = "en_c1_u7", number = 47,
                titleFa = "وجه التزامی رسمی (Subjunctive) و زبان حقوقی",
                subtitleFa = "insist that he be..., vital that she attend..., قراردادها و قوانین رسمی",
                grammarGuideFa = "در انگلیسی بسیار رسمی، حقوقی و آکادمیک پس از افعال و صفات الزام/توصیه (insist, demand, recommend, propose, vital, essential, imperative) فعلِ بندِ that بدون هیچ صرفی (بدون s و حتی be به جای is/are!) می‌آید.",
                timedTitleFa = "چالش تایمی یونیت ۴۷: مشاور حقوقی C1",
                lessonTitles = listOf("ساختار Subjunctive" to "insist that he be...", "صفات الزام (vital/essential)" to "It is crucial that...", "منفی در وجه التزامی" to "that he not miss...", "واژگان قرارداد و قانون" to "clause, binding, comply", "متون رسمی و اداری" to "مرور یونیت ۴۵"),
                vocabSetA = listOf("Imperative" to "حیاتی و الزامی", "Comply with" to "پایبند بودن / تبعیت کردن از", "Clause" to "بند (قرارداد)", "Binding" to "الزام‌آور (قانونی)"),
                vocabSetB = listOf("Amend" to "اصلاح / متمم زدن", "Stipulate" to "تصریح کردن در قرارداد", "Breach" to "نقض قرارداد", "Mandate" to "الزام قانونی کردن"),
                grammarDrills = listOf(
                    GrammarDrill("The committee insisted that the audit ___ completed without delay.", "کمیته اصرار داشت که حسابرسی بدون تأخیر انجام شود.", "be", listOf("is", "was", "were"), "در Subjunctive بعد از insist that همیشه شکل پایه (be) می‌آید!"),
                    GrammarDrill("It is imperative that every applicant ___ the form personally.", "الزامی است که هر متقاضی فرم را شخصاً امضا کند.", "sign", listOf("signs", "signed", "signing"), "در وجه التزامی حتی با فاعل مفرد هم -s اضافه نمی‌شود!"),
                    GrammarDrill("The lawyer recommended that the client ___ sign before review.", "وکیل توصیه کرد که موکل پیش از بررسی امضا نکند.", "not", listOf("doesn't", "don't", "didn't"), "نکته فوق‌العاده C1: منفی در Subjunctive فقط با not + فعل ساده (بدون don't/doesn't) ساخته می‌شود!"),
                    GrammarDrill("All vendors must ___ with international data privacy regulations.", "همه تأمین‌کنندگان باید از مقررات بین‌المللی حریم خصوصی پیروی کنند.", "comply", listOf("complying", "complied", "compliance"), "comply with = پایبندی به قوانین.")
                ),
                sentenceBuilds = listOf(
                    SentenceBuild("ضروری است که او در جلسه حضور یابد", listOf("It", "is", "vital", "that", "she", "attend", "the", "meeting"), listOf("attends", "attending"), "she attend (وجه التزامی رسمی)."),
                    SentenceBuild("قرارداد تصریح می‌کند که پرداخت ماهانه است", listOf("The", "contract", "stipulates", "that", "payment", "be", "monthly"), listOf("is", "was"), "stipulate that + subjunctive."),
                    SentenceBuild("پیشنهاد کردیم آن بند اصلاح شود", listOf("We", "proposed", "that", "the", "clause", "be", "amended"), listOf("is", "amending"), "مجهول در وجه التزامی: be + P.P."),
                    SentenceBuild("قاضی دستور داد مدارک محفوظ بمانند", listOf("The", "judge", "ordered", "that", "the", "records", "remain", "sealed"), listOf("remained", "remaining"), "remain sealed = مهروموم و محرمانه ماندن.")
                ),
                audioChoices = listOf(
                    AudioChoice("Any breach of confidentiality will result in immediate termination.", "هرگونه نقض محرمانگی منجر به فسخ فوری خواهد شد.", listOf("محرمانگی اختیاری است.", "قرارداد تمدید شد.", "هیچ جریمه‌ای وجود ندارد."), "breach of confidentiality = نقض رازداری."),
                    AudioChoice("The agreement becomes legally binding once both parties sign.", "توافق‌نامه به محض امضای هر دو طرف از نظر قانونی الزام‌آور می‌شود.", listOf("امضا لازم نیست.", "توافق باطل است.", "فقط یک طرف کافی است."), "legally binding = از نظر حقوقی لازم‌الاجرا."),
                    AudioChoice("It is crucial that transparency not be compromised.", "حیاتی است که شفافیت به خطر نیفتد.", listOf("شفافیت مهم نیست.", "شفافیت لغو شد.", "نیازی به گزارش نیست."), "not be compromised = مخدوش نشود.")
                ),
                writingDrills = listOf(
                    WritingDrill("لازم است که او اینجا باشد", "It is essential that he be here", listOf("It is essential that he be here", "It is essential that she be here", "It is vital that he be here"), "that he be...", "وجه التزامی."),
                    WritingDrill("باید از قوانین تبعیت کنیم", "We must comply with the regulations", listOf("We must comply with the regulations", "We must comply with the rules"), "comply with", "واژه رسمی.")
                ),
                speakDrills = listOf(
                    SpeakDrill("The board recommended that the policy be reviewed annually", "هیئت‌مدیره توصیه کرد که سیاست‌نامه سالانه بازبینی شود", "بیان بی‌نقص مدیریتی."),
                    SpeakDrill("Before signing, please ensure you fully understand every clause", "پیش از امضا، لطفاً مطمئن شوید هر بند را کامل درک کرده‌اید", "نصیحت حقوقی کاربردی.")
                )
            ).build(),

            // UNIT 48
            CefrUnitBlueprint(
                id = "en_c1_u8", number = 48,
                titleFa = "دیپلماسی کلامی و اصطلاحات اجرایی",
                subtitleFa = "نقد سازنده، زبان اقناع، مخالفت محترمانه و اصطلاحات جلسات مدیریتی",
                grammarGuideFa = "تسلط C1 در مکالمه یعنی توانایی مخالفت محترمانه بدون ایجاد تنش (I appreciate your perspective, yet...)، ارائه نقد سازنده و کاربرد روان اصطلاحات سطح بالا مثل on the same page، cut corners و play devil's advocate.",
                timedTitleFa = "چالش تایمی یونیت ۴۸: دیپلمات حرفه‌ای",
                timedSeconds = 95,
                lessonTitles = listOf("اصطلاحات مدیریتی" to "On the same page / Cut corners", "مخالفت دیپلماتیک" to "حفظ احترام در چالش", "نقد سازنده و اقناع" to "زبان جلسات اجرایی", "تفکر انتقادی" to "Devil's advocate / Elephant in the room", "کاربرد دیپلماتیک" to "مکالمه سطح بالا", "تسلط یونیت ۴۸" to "آزمون استادی یونیت ۴۸"),
                vocabSetA = listOf("On the same page" to "هم‌نظر و هماهنگ", "Cut corners" to "از کیفیت زدن برای سرعت/هزینه", "Play devil's advocate" to "طرح عمدی دیدگاه مخالف برای سنجش", "Consensus" to "اجماع و توافق جمعی"),
                vocabSetB = listOf("Tactful" to "باسیاست و سنجیده", "Reiterate" to "تکرار تأکیدی کردن", "Feasible" to "شدنی و منطقی", "Unanimous" to "به‌اتفاق آرا"),
                grammarDrills = listOf(
                    GrammarDrill("Let's not ___ corners on security just to beat the deadline.", "فقط برای رسیدن به ددلاین از کیفیت امنیت نزنیم.", "cut", listOf("break", "slice", "chop"), "اصطلاح ثابت: cut corners on X."),
                    GrammarDrill("To play devil's ___, what happens if user growth doubles overnight?", "صرفاً برای سنجش ایده از زاویه مخالف، اگر رشد کاربر یک‌شبه دو برابر شود چه؟", "advocate", listOf("lawyer", "friend", "judge"), "play devil's advocate = مطرح کردن نقد عمدی برای محک زدن ایده."),
                    GrammarDrill("I see where you're coming ___, yet our timeline remains tight.", "کاملاً می‌فهمم منظورتان از کجا می‌آید، اما زمان‌بندی‌مان همچنان فشرده است.", "from", listOf("to", "at", "with"), "see where someone is coming from = درک کردن منطق طرف مقابل."),
                    GrammarDrill("After lengthy debate, the committee reached a ___ decision.", "پس از بحث طولانی، کمیته به تصمیمی به‌اتفاق آرا رسید.", "unanimous", listOf("divided", "tactful", "feasible"), "unanimous = مورد موافقت ۱۰۰٪ اعضا.")
                ),
                sentenceBuilds = listOf(
                    SentenceBuild("بیایید مطمئن شویم همه هم‌نظر هستیم", listOf("Let's", "make", "sure", "we", "are", "all", "on", "the", "same", "page"), listOf("in", "book"), "on the same page = هماهنگی کامل."),
                    SentenceBuild("زمان پرداختن به موضوع واضح اما ناگفته است", listOf("It's", "time", "to", "address", "the", "elephant", "in", "the", "room"), listOf("lion", "ignore"), "the elephant in the room = مسئله بزرگی که همه از گفتنش طفره می‌روند."),
                    SentenceBuild("اجازه دهید نکته کلیدی خود را دوباره تأکید کنم", listOf("Allow", "me", "to", "reiterate", "my", "key", "point"), listOf("repeat again", "saying"), "نکته: هرگز نگویید reiterate again! خودش معنی تکرار دارد."),
                    SentenceBuild("باید قبل از گسترش، ببینیم آیا این طرح شدنی است", listOf("We", "must", "assess", "whether", "this", "plan", "is", "feasible"), listOf("feasibility", "unanimous"), "feasible = قابل اجرا.")
                ),
                audioChoices = listOf(
                    AudioChoice("With all due respect, the current forecast overlooks seasonal dips.", "با کمال احترام، پیش‌بینی فعلی افت‌های فصلی را نادیده می‌گیرد.", listOf("پیش‌بینی بی‌نقص است.", "بی‌احترامی می‌کنم.", "افت فصلی نداریم."), "With all due respect = با کمال احترام (مقدمه نقد حرفه‌ای)."),
                    AudioChoice("We need to build broad consensus before rolling out the reform.", "قبل از اجرای اصلاحات باید اجماع گسترده‌ای ایجاد کنیم.", listOf("بدون مشورت اجرا کنیم.", "اصلاحات لغو شد.", "توافق لازم نیست."), "roll out = اجرا و عرضه مرحله‌ای."),
                    AudioChoice("Tactful disagreement strengthens team decisions rather than dividing people.", "مخالفت باسیاست تصمیمات تیم را تقویت می‌کند نه اینکه تفرقه بیندازد.", listOf("مخالفت همیشه مخرب است.", "تیم تصمیم نمی‌گیرد.", "نقد ممنوع است."), "tactful = سنجیده و محترمانه.")
                ),
                writingDrills = listOf(
                    WritingDrill("همه ما هم‌نظر هستیم", "We are all on the same page", listOf("We are all on the same page", "We're all on the same page"), "on the same page", "اصطلاح مدیریتی."),
                    WritingDrill("باید به اجماع برسیم", "We need to reach a consensus", listOf("We need to reach a consensus", "We must reach a consensus", "We have to reach a consensus"), "reach a consensus", "کالوکیشن دقیق.")
                ),
                speakDrills = listOf(
                    SpeakDrill("While I fully appreciate the ambition, let's ensure the timeline is feasible", "در حالی که بلندپروازی طرح را تحسین می‌کنم، مطمئن شویم زمان‌بندی شدنی باشد", "تلفیق احترام، دیپلماسی و واقع‌بینی."),
                    SpeakDrill("Let's address the elephant in the room so we can move forward cleanly", "بیایید به موضوع ناگفته بپردازیم تا شفاف به جلو حرکت کنیم", "رهبری بالغانه در جلسات.")
                )
            ).build(),

            // UNIT 49
            CefrUnitBlueprint(
                id = "en_c1_u9", number = 49,
                titleFa = "مذاکره استراتژیک و مدیریت بحران",
                subtitleFa = "ارزیابی مصالحه‌ها (Trade-offs)، مدیریت تنش، هم‌راستاسازی ذی‌نفعان و اقناع",
                grammarGuideFa = "در مذاکرات سطح بالا باید بتوانید بدون ایجاد جبهه‌گیری درباره مصالحه‌ها (trade-offs)، محدودیت‌ها و منافع مشترک صحبت کنید: Provided that... (مشروط بر اینکه)، Given the constraints... (با توجه به محدودیت‌ها)، Strike a balance between... (ایجاد تعادل میان...).",
                timedTitleFa = "چالش تایمی یونیت ۴۹: مذاکره‌کننده استراتژیک",
                lessonTitles = listOf("اصول مصالحه و تعادل" to "Trade-offs & Compromise", "شرط‌های مذاکره" to "Provided that / On condition that", "مدیریت بحران با آرامش" to "De-escalation & Transparency", "هم‌راستایی ذی‌نفعان" to "Stakeholders & Leverage", "شبیه‌سازی مذاکره" to "کاربرد عملی C1", "تسلط یونیت ۴۹" to "آزمون استادی یونیت ۴۹"),
                vocabSetA = listOf("Trade-off" to "مصالحه / بده‌بستان بین دو گزینه", "Leverage" to "اهرم مذاکره / بهره‌برداری هوشمند", "Stakeholder" to "ذی‌نفع (پروژه یا سازمان)", "Concession" to "امتیاز متقابل در مذاکره"),
                vocabSetB = listOf("De-escalate" to "کاهش تنش و آرام کردن بحران", "Contingency" to "طرح اضطراری / پیش‌بینی احتیاطی", "Alignment" to "هم‌راستایی اهداف", "Accountability" to "پاسخ‌گویی و مسئولیت‌پذیری"),
                grammarDrills = listOf(
                    GrammarDrill("We can expedite delivery, ___ that the scope remains unchanged.", "می‌توانیم تحویل را تسریع کنیم، مشروط بر اینکه دامنه پروژه تغییر نکند.", "provided", listOf("despite", "unless", "whereas"), "provided that / providing that = مشروط بر اینکه (رسمی‌تر از if)."),
                    GrammarDrill("Strong leadership requires striking a delicate ___ between speed and safety.", "رهبری قوی مستلزم برقراری تعادلی ظریف میان سرعت و ایمنی است.", "balance", listOf("trade", "deal", "edge"), "کالوکیشن طلایی C1: strike a balance between X and Y."),
                    GrammarDrill("Transparent communication helped ___ the crisis within hours.", "ارتباط شفاف کمک کرد بحران ظرف چند ساعت آرام شود.", "de-escalate", listOf("exacerbate", "trigger", "escalate"), "de-escalate = کاهش تنش در شرایط بحرانی."),
                    GrammarDrill("Every key ___ must be consulted before the merger is finalized.", "پیش از نهایی شدن ادغام باید با هر ذی‌نفع کلیدی مشورت شود.", "stakeholder", listOf("bystander", "stranger", "obstacle"), "stakeholder = افراد یا نهادهای ذی‌نفع.")
                ),
                sentenceBuilds = listOf(
                    SentenceBuild("باید بین هزینه و کیفیت تعادل برقرار کنیم", listOf("We", "must", "strike", "a", "balance", "between", "cost", "and", "quality"), listOf("hit", "among"), "strike a balance between X and Y."),
                    SentenceBuild("با توجه به محدودیت‌ها، این بهترین مصالحه است", listOf("Given", "the", "constraints", "this", "is", "the", "best", "trade-off"), listOf("Giving", "trades"), "Given + اسم = با در نظر گرفتنِ..."),
                    SentenceBuild("شفافیت در بحران اعتماد را بازمی‌سازد", listOf("Transparency", "during", "a", "crisis", "rebuilds", "trust"), listOf("rebuild", "transparent"), "rebuilds trust = اعتماد را احیا می‌کند."),
                    SentenceBuild("آماده‌ایم در صورت تعهد بلندمدت امتیاز بدهیم", listOf("We", "are", "willing", "to", "make", "a", "concession", "for", "long-term", "commitment"), listOf("do", "concede"), "make a concession = امتیاز متقابل دادن.")
                ),
                audioChoices = listOf(
                    AudioChoice("Rather than pushing for a one-sided win, let's seek mutual value.", "به‌جای پافشاری بر برد یک‌طرفه، بیایید به دنبال ارزش متقابل باشیم.", listOf("فقط سود ما مهم است.", "مذاکره شکست خورد.", "ارزش متقابل ممکن نیست."), "mutual value = سود و ارزش دوطرفه."),
                    AudioChoice("Taking immediate accountability turns a setback into a trust-building moment.", "پذیرش فوری مسئولیت یک شکست را به لحظه‌ای برای اعتمادسازی تبدیل می‌کند.", listOf("تقصیر را گردن دیگران بینداز.", "شکست قابل جبران نیست.", "پاسخ‌گویی مهم نیست."), "take accountability = پذیرش مسئولیت."),
                    AudioChoice("Our contingency plan ensured zero disruption for end users.", "طرح اضطراری ما تضمین کرد هیچ اختلالی برای کاربران نهایی رخ ندهد.", listOf("کاربران دچار مشکل شدند.", "طرحی نداشتیم.", "سرویس قطع شد."), "zero disruption = بدون هیچ اختلال.")
                ),
                writingDrills = listOf(
                    WritingDrill("باید بین سرعت و دقت تعادل بسازیم", "We must strike a balance between speed and accuracy", listOf("We must strike a balance between speed and accuracy", "We need to strike a balance between speed and accuracy"), "strike a balance between...", "کالوکیشن اجرایی C1."),
                    WritingDrill("مشروط بر اینکه همه موافق باشند", "Provided that everyone agrees", listOf("Provided that everyone agrees", "Providing that everyone agrees"), "Provided that...", "ساختار شرطی رسمی.")
                ),
                speakDrills = listOf(
                    SpeakDrill("Given the tight constraints, transparent trade-offs build lasting alignment", "با توجه به محدودیت‌های فشرده، مصالحه‌های شفاف هم‌راستایی ماندگار می‌سازند", "بیان استراتژیک سطح C1."),
                    SpeakDrill("When a crisis hits, calm accountability de-escalates tension faster than excuses", "وقتی بحرانی رخ می‌دهد، پاسخ‌گویی آرام بسیار سریع‌تر از بهانه‌تراشی تنش را کم می‌کند", "رهبری در شرایط بحران.")
                )
            ).build(),

            // UNIT 50
            CefrUnitBlueprint(
                id = "en_c1_u10", number = 50,
                titleFa = "آزمون جامع استادی سطح C1 (IELTS 7.5–8.0)",
                subtitleFa = "پایان شکوهمند سطح پیشرفته C1: تلفیق وارونگی، Cleft، Hedging، Subjunctive و بلاغت",
                grammarGuideFa = "شما در آستانه تکمیل ۶۰ درس سطح پیشرفته C1 هستید! این یونیت پایانی تمام ابزارهای آیلتس ۷.۵ تا ۸ را یکجا محک می‌زند: Negative Inversion، Cleft Sentences، Participle Clauses، Hedging، Subjunctive و دیپلماسی اجرایی.",
                timedTitleFa = "آزمون استادی سطح C1: قهرمان انگلیسی پیشرفته",
                timedSeconds = 105,
                lessonTitles = listOf("تلفیق وارونگی و تأکید" to "Inversion + Cleft Mastery", "فصاحت آکادمیک" to "Hedging & Cohesion", "حقوقی و اجرایی" to "Subjunctive & Diplomacy", "شنیداری سطح آیلتس ۸" to "تحلیل گفتار پیچیده", "نگارش و گفتار مستقل" to "تولید متن پیشرفته", "آزمون استادی C1" to "جشن تسلط کامل C1"),
                vocabSetA = listOf("Coherent" to "منسجم و منطقی", "Nuance" to "ظرافت معنایی و لحن", "Synthesize" to "ترکیب و جمع‌بندی تحلیلی", "Eloquent" to "شیوا و نافذ"),
                vocabSetB = listOf("Discourse" to "گفتمان / سخن ساختارمند", "Rhetoric" to "هنر سخنوری و اقناع", "Rigorous" to "دقیق و سخت‌گیرانه (علمی)", "Command" to "تسلط کامل (بر یک زبان)"),
                grammarDrills = listOf(
                    GrammarDrill("Not only ___ the study rigorous, but its conclusions were also remarkably nuanced.", "پژوهش نه تنها دقیق و سخت‌گیرانه بود، بلکه نتیجه‌گیری‌هایش نیز به‌طرز چشمگیری ظریف بود.", "was", listOf("did", "is", "had"), "چون صفت rigorous آمده، فعل بودنی (was) قبل از فاعل قرار می‌گیرد."),
                    GrammarDrill("It is imperative that academic discourse ___ grounded in empirical evidence.", "الزامی است که گفتمان علمی بر شواهد تجربی استوار بماند.", "remain", listOf("remains", "remained", "remaining"), "وجه التزامی رسمی (Subjunctive): remain بدون -s!"),
                    GrammarDrill("___ synthesized insights from ten disciplines, the team proposed a coherent framework.", "تیم پس از ترکیب بینش‌های ده رشته، چارچوبی منسجم پیشنهاد داد.", "Having", listOf("Have", "Being", "Had"), "بند وصفی تقدم زمانی: Having + P.P."),
                    GrammarDrill("She demonstrates an extraordinary ___ of both spoken and written English.", "او تسلط فوق‌العاده‌ای هم بر انگلیسی گفتاری و هم نوشتاری نشان می‌دهد.", "command", listOf("order", "demand", "control to"), "command of a language = تسلط عمیق و حرفه‌ای بر یک زبان.")
                ),
                sentenceBuilds = listOf(
                    SentenceBuild("آنچه این مقاله را متمایز می‌کند استدلال منسجم آن است", listOf("What", "distinguishes", "this", "essay", "is", "its", "coherent", "argument"), listOf("That", "distinguish"), "Cleft Sentence + واژگان آکادمیک."),
                    SentenceBuild("به‌ندرت شاهد چنین سخنوری شیوایی بوده‌ام", listOf("Rarely", "have", "I", "witnessed", "such", "eloquent", "rhetoric"), listOf("did", "witness"), "وارونگی حال کامل (Rarely have I...)."),
                    SentenceBuild("نتایج آزمایش دقیق، دیدگاه جدیدی ارائه داد", listOf("The", "rigorous", "study", "offered", "a", "nuanced", "perspective"), listOf("rigorously", "nuance"), "کالوکیشن دقیق آکادمیک."),
                    SentenceBuild("تسلط بر یک زبان نیازمند استمرار و کنجکاوی است", listOf("True", "command", "of", "a", "language", "requires", "consistency", "and", "curiosity"), listOf("require", "commands"), "True command of a language.")
                ),
                audioChoices = listOf(
                    AudioChoice("At the C1 level, you can express nuanced ideas spontaneously without searching for words.", "در سطح C1 می‌توانی ایده‌های ظریف را به‌طور خودجوش و بدون جست‌وجوی مداوم برای کلمات بیان کنی.", listOf("در C1 فقط جملات کوتاه می‌گویی.", "نیاز به دیکشنری در هر جمله داری.", "مکالمه خودجوش ممکن نیست."), "تعریف رسمی شورای اروپا از تسلط C1."),
                    AudioChoice("Synthesizing opposing viewpoints into a coherent policy demands rigorous analysis.", "ترکیب دیدگاه‌های متضاد در یک سیاست منسجم مستلزم تحلیل دقیق است.", listOf("دیدگاه مخالف را نادیده بگیر.", "تحلیل لازم نیست.", "سیاست منسجم غیرممکن است."), "synthesize = تلفیق و یکپارچه‌سازی تحلیلی."),
                    AudioChoice("Outstanding achievement! You have conquered all 10 units of Advanced C1 English!", "دستاوردی شگفت‌انگیز! هر ۱۰ یونیت سطح پیشرفته C1 را با استادی فتح کردی!", listOf("هنوز به C1 نرسیده‌ای.", "مسیر متوقف شد.", "فقط یک یونیت خواندی."), "آفرین! اکنون به سطح معادل IELTS 7.5–8.0 رسیده‌ای و حتی قله C2 هم برایت باز است!")
                ),
                writingDrills = listOf(
                    WritingDrill("این استدلال کاملاً منسجم است", "This argument is entirely coherent", listOf("This argument is entirely coherent", "This argument is completely coherent", "The argument is entirely coherent"), "entirely coherent", "صفت کلیدی C1."),
                    WritingDrill("او تسلط فوق‌العاده‌ای بر انگلیسی دارد", "She has an impressive command of English", listOf("She has an impressive command of English", "He has an impressive command of English", "She has a great command of English"), "command of English", "تعبیر اصیل C1.")
                ),
                speakDrills = listOf(
                    SpeakDrill("Never have I felt more confident expressing complex ideas in English", "هرگز در بیان ایده‌های پیچیده به انگلیسی این‌قدر اعتمادبه‌نفس نداشته‌ام", "وارونگی + تبریک استادی ۶۰ درس سطح C1!"),
                    SpeakDrill("What turns advanced knowledge into lasting mastery is rigorous daily practice", "آنچه دانش پیشرفته را به استادی ماندگار تبدیل می‌کند تمرین دقیق روزانه است", "شعار درخشان فارغ‌التحصیلان C1 پولند!")
                )
            ).build()
        )
    )
}
