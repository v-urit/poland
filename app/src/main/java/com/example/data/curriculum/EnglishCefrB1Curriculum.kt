package com.example.data.curriculum

import com.example.data.model.CourseLevel
import com.example.data.model.CourseSection

/**
 * Complete CEFR Level B1 (Threshold / Intermediate):
 * 10 Full Units • 60 Lessons • 10 Timed Boss Challenges (240 Progressive 4-Stage Rounds).
 */
object EnglishCefrB1Curriculum {

    fun buildSectionB1(): CourseSection = CourseSection(
        id = "en_sec_b1",
        level = CourseLevel.INTERMEDIATE,
        titleFa = "سطح B1: متوسط (Threshold)",
        subtitleFa = "۱۰ یونیت کامل (۶۰ درس) — حال کامل، مدال‌ها، داستان‌گویی، شرطی‌ها و موصولی",
        cefrStandardNameFa = "استاندارد جهانی CEFR • سطح B1 (Threshold — کاربر مستقل)",
        startPointFa = "تسلط بر زمان‌های ساده حال، گذشته و آینده (پایان A2)",
        endGoalFa = "بیان تجربیات، مدیریت مستقل سفر و کار، استنتاج منطقی، داستان‌گویی و شرطی‌های ۱ و ۲",
        targetVocabFa = "۳۰۰۰+ واژه (تکمیل کامل Oxford 3000)",
        examEquivalentFa = "معادل IELTS 5.0–5.5 | TOEFL 42–71 | Cambridge B1 Preliminary (PET)",
        canDoSkillsFa = listOf(
            "تسلط بر حال کامل (Present Perfect)، حال کامل استمراری و تفاوت با گذشته ساده",
            "بیان اجبار، ممنوعیت و استنتاج با افعال مدال و داستان‌گویی با گذشته استمراری",
            "ساخت شرطی نوع ۱ و ۲، جملات موصولی و بیان نظر مستقل درباره فناوری و جامعه"
        ),
        units = listOf(
            // UNIT 21
            CefrUnitBlueprint(
                id = "en_b1_u1", number = 21,
                titleFa = "حال کامل (Present Perfect) و تجربیات",
                subtitleFa = "ساختار have/has + P.P با ever, never, just, already, yet",
                grammarGuideFa = "حال کامل (have/has + شکل سوم فعل) پل بین گذشته و اکنون است. برای تجربه‌های زندگی بدون زمان دقیق (Have you ever...?)، کارهای تازه تمام‌شده (just/already) و منفی/سوالی با yet به کار می‌رود.",
                timedTitleFa = "چالش تایمی یونیت ۲۱: جهانگرد تجربه‌ها",
                lessonTitles = listOf("تجربیات با ever/never" to "Have you ever...?", "just و already" to "کارهای تازه انجام‌شده", "منفی و سوالی با yet" to "هنوز انجام نشده", "شکل سوم افعال مهم" to "been, gone, written, seen", "تثبیت حال کامل" to "مرور یونیت ۲۱"),
                vocabSetA = listOf("Experience" to "تجربه", "Already" to "از قبل / قبلاً", "Yet" to "هنوز (در منفی/سوالی)", "Recently" to "اخیراً"),
                vocabSetB = listOf("Achievement" to "دستاورد", "Abroad" to "خارج از کشور", "Volunteer" to "داوطلب شدن", "Improve" to "بهبود بخشیدن"),
                grammarDrills = listOf(
                    GrammarDrill("Have you ever ___ Thai food?", "تا به حال غذای تایلندی امتحان کرده‌ای؟", "tried", listOf("try", "trying", "tries"), "در حال کامل همیشه شکل سوم فعل (Past Participle) می‌آید."),
                    GrammarDrill("I haven't finished my assignment ___.", "هنوز تکلیفم را تمام نکرده‌ام.", "yet", listOf("already", "ever", "just"), "yet در پایان جمله منفی و سوالی می‌آید."),
                    GrammarDrill("She has ___ written two novels.", "او تا الان دو رمان نوشته است.", "already", listOf("yet", "ever", "ago"), "already بین have/has و شکل سوم فعل قرار می‌گیرد."),
                    GrammarDrill("He has ___ to London twice this year.", "او امسال دو بار به لندن رفته (و برگشته) است.", "been", listOf("gone", "went", "go"), "been to یعنی رفته و برگشته؛ gone to یعنی هنوز آنجاست!")
                ),
                sentenceBuilds = listOf(
                    SentenceBuild("تا به حال به ژاپن رفته‌ای؟", listOf("Have", "you", "ever", "been", "to", "Japan?"), listOf("Did", "gone"), "سوال استاندارد تجربه سفر."),
                    SentenceBuild("همین الان ایمیل را فرستادم", listOf("I", "have", "just", "sent", "the", "email"), listOf("send", "yet"), "just = همین چند لحظه پیش."),
                    SentenceBuild("او هرگز اسب‌سواری نکرده است", listOf("She", "has", "never", "ridden", "a", "horse"), listOf("rode", "ever"), "ride → rode → ridden."),
                    SentenceBuild("آیا قبلاً این فیلم را دیده‌ای؟", listOf("Have", "you", "seen", "this", "movie", "before?"), listOf("saw", "Did"), "see → saw → seen.")
                ),
                audioChoices = listOf(
                    AudioChoice("I've already booked our flights for next month.", "پروازهایمان برای ماه آینده را از قبل رزرو کرده‌ام.", listOf("هنوز پرواز رزرو نکرده‌ام.", "پرواز ما لغو شد.", "ماه گذشته سفر رفتیم."), "I've = I have."),
                    AudioChoice("She has just won an international design award.", "او همین الان برنده جایزه بین‌المللی طراحی شد.", listOf("او سال‌ها پیش برنده شد.", "او در مسابقه شرکت نکرد.", "او قصد دارد شرکت کند."), "just خبرهای تازه را منتقل می‌کند."),
                    AudioChoice("Have they announced the exam results yet?", "آیا هنوز نتایج آزمون را اعلام کرده‌اند؟", listOf("نتایج پارسال اعلام شد.", "آزمون فردا برگزار می‌شود.", "هیچکس آزمون نداد."), "yet در سوال به معنی «هنوز / تا الان» است.")
                ),
                writingDrills = listOf(
                    WritingDrill("من هرگز به پاریس نرفته‌ام", "I have never been to Paris", listOf("I have never been to Paris", "I've never been to Paris"), "از been to استفاده کنید", "have never been."),
                    WritingDrill("او کارش را تمام کرده است", "He has finished his work", listOf("He has finished his work", "She has finished her work", "He's finished his work"), "has + finished", "حال کامل.")
                ),
                speakDrills = listOf(
                    SpeakDrill("Have you ever traveled alone to another country?", "آیا تا به حال تنها به کشور دیگری سفر کرده‌ای؟", "سوال عالی برای شروع گفتگوی عمیق."),
                    SpeakDrill("I have just started reading an inspiring biography", "همین الان خواندن یک زندگینامه الهام‌بخش را شروع کرده‌ام", "inspiring = الهام‌بخش.")
                )
            ).build(),

            // UNIT 22
            CefrUnitBlueprint(
                id = "en_b1_u2", number = 22,
                titleFa = "تفاوت since و for و حال کامل استمراری",
                subtitleFa = "مدت‌زمان در برابر نقطه شروع و ساختار have been + -ing",
                grammarGuideFa = "قانون بی‌خطا: for برای طول مدت (for 5 years, for two hours) و since برای نقطه شروع مشخص (since 2019, since Monday). حال کامل استمراری (have/has been + verb-ing) بر تداوم و تلاش یک کار از گذشته تا همین لحظه تأکید دارد.",
                timedTitleFa = "چالش تایمی یونیت ۲۲: خط زمان",
                lessonTitles = listOf("for (طول مدت)" to "دو ساعت، پنج سال", "since (نقطه شروع)" to "از سال ۲۰۲۰، از صبح", "پرسش با How long" to "چه مدت است؟", "حال کامل استمراری" to "have been doing", "کاربرد دقیق در مکالمه" to "مرور یونیت ۲۲"),
                vocabSetA = listOf("Since" to "از زمانِ (نقطه شروع)", "For" to "به مدتِ (طول زمان)", "Childhood" to "کودکی", "Decade" to "دهه (۱۰ سال)"),
                vocabSetB = listOf("Practice" to "تمرین کردن", "Wait" to "صبر کردن", "Focus" to "تمرکز کردن", "Progress" to "پیشرفت"),
                grammarDrills = listOf(
                    GrammarDrill("We have known each other ___ ten years.", "ده سال است که همدیگر را می‌شناسیم.", "for", listOf("since", "from", "during"), "ten years طول مدت است، پس for صحیح است."),
                    GrammarDrill("She has worked at this hospital ___ 2018.", "او از سال ۲۰۱۸ در این بیمارستان کار کرده است.", "since", listOf("for", "ago", "in"), "۲۰۱۸ نقطه شروع زمانی است، پس since می‌گیرد."),
                    GrammarDrill("I have been ___ for the bus for forty minutes!", "چهل دقیقه است که منتظر اتوبوس مانده‌ام!", "waiting", listOf("wait", "waited", "waits"), "have been + verb-ing برای تأکید بر تداوم انتظار."),
                    GrammarDrill("How ___ have you been learning English?", "چه مدتی است که داری انگلیسی یاد می‌گیری؟", "long", listOf("much", "many", "often"), "How long + Present Perfect (Continuous).")
                ),
                sentenceBuilds = listOf(
                    SentenceBuild("از سال ۲۰۲۰ اینجا زندگی می‌کنم", listOf("I", "have", "lived", "here", "since", "2020"), listOf("for", "am"), "lived here since 2020."),
                    SentenceBuild("سه ساعت است که دارد باران می‌بارد", listOf("It", "has", "been", "raining", "for", "three", "hours"), listOf("since", "is"), "It has been raining = از قبل شروع شده و هنوز می‌بارد."),
                    SentenceBuild("از کودکی پیانو می‌زنم", listOf("I", "have", "played", "the", "piano", "since", "childhood"), listOf("for", "play"), "childhood یک نقطه شروع است."),
                    SentenceBuild("کل صبح داشتم درس می‌خواندم", listOf("I", "have", "been", "studying", "all", "morning"), listOf("studied", "am"), "all morning با حال کامل استمراری عالی می‌نشیند.")
                ),
                audioChoices = listOf(
                    AudioChoice("They've been building that bridge since last autumn.", "از پاییز گذشته در حال ساختن آن پل هستند.", listOf("پل پاییز گذشته تمام شد.", "ساخت پل سال آینده شروع می‌شود.", "پل خراب شد."), "هنوز ساخت پل ادامه دارد."),
                    AudioChoice("How long have you had this laptop?", "چه مدتی است این لپ‌تاپ را داری؟", listOf("لپ‌تاپ را چند خریدی؟", "لپ‌تاپت کجاست؟", "آیا لپ‌تاپ جدید می‌خری؟"), "فعل have (مالکیت) استمراری نمی‌شود، پس have had می‌آید."),
                    AudioChoice("He looks tired because he's been working nonstop.", "خسته به نظر می‌رسد چون بی‌وقفه کار کرده است.", listOf("او اصلاً کار نکرده.", "او تازه از خواب بیدار شده.", "او فردا مرخصی دارد."), "نتیجه آشکار یک فعالیت طولانی در اکنون.")
                ),
                writingDrills = listOf(
                    WritingDrill("دو سال است اینجا کار می‌کنم", "I have worked here for two years", listOf("I have worked here for two years", "I've worked here for two years", "I have been working here for two years", "I've been working here for two years"), "for two years", "هر دو شکل ساده و استمراری پذیرفته است."),
                    WritingDrill("از دوشنبه او را ندیده‌ام", "I have not seen him since Monday", listOf("I have not seen him since Monday", "I haven't seen him since Monday", "I haven't seen her since Monday"), "since Monday", "نقطه شروع = since.")
                ),
                speakDrills = listOf(
                    SpeakDrill("I have been practicing English every single day since January", "از ژانویه هر روز بدون وقفه انگلیسی تمرین کرده‌ام", "every single day برای تأکید بر تداوم."),
                    SpeakDrill("How long have you known your closest friend?", "چه مدتی است صمیمی‌ترین دوستت را می‌شناسی؟", "فعل know حالتی است و به صورت have known می‌آید.")
                )
            ).build(),

            // UNIT 23
            CefrUnitBlueprint(
                id = "en_b1_u3", number = 23,
                titleFa = "حال کامل در برابر گذشته ساده",
                subtitleFa = "مرز طلایی B1: چه وقت گذشته تمام‌شده و چه وقت اثرش در حال باقی است؟",
                grammarGuideFa = "اگر زمان مشخص و تمام‌شده‌ای ذکر شد (yesterday, in 2015, last month, when I was a kid) حتماً گذشته ساده (Past Simple) به کار ببرید. اگر زمان نامشخص است یا اثر اتفاق همین الان زنده است، حال کامل (Present Perfect) صحیح است!",
                timedTitleFa = "چالش تایمی یونیت ۲۳: داور زمان‌ها",
                lessonTitles = listOf("زمان تمام‌شده (Past)" to "yesterday, last year, in 2020", "زمان ناتمام (Perfect)" to "today, this week, so far", "اثر در زمان حال" to "گم کردن کلید الان vs دیروز", "سوال با When vs How long" to "انتخاب زمان درست", "تست تشخیص زمان‌ها" to "مرور یونیت ۲۳"),
                vocabSetA = listOf("So far" to "تا این لحظه", "Lately" to "اخیراً", "In 2019" to "در سال ۲۰۱۹", "Last month" to "ماه گذشته"),
                vocabSetB = listOf("Graduate" to "فارغ‌التحصیل شدن", "Launch" to "راه‌اندازی / منتشر کردن", "Break" to "شکستن", "Repair" to "تعمیر کردن"),
                grammarDrills = listOf(
                    GrammarDrill("I ___ my wallet yesterday on the bus.", "دیروز کیف پولم را در اتوبوس گم کردم.", "lost", listOf("have lost", "has lost", "am losing"), "وجود کلمه yesterday (زمان تمام‌شده) گذشته ساده را الزامی می‌کند!"),
                    GrammarDrill("Oh no! I ___ my keys — I can't open the door!", "وای نه! کلیدهایم را گم کرده‌ام — نمی‌توانم در را باز کنم!", "have lost", listOf("lost", "lose", "was losing"), "اثر اتفاق دقیقاً الان زنده است (پشت در مانده‌ام)، پس حال کامل!"),
                    GrammarDrill("When ___ she graduate from university?", "او کی از دانشگاه فارغ‌التحصیل شد؟", "did", listOf("has", "have", "was"), "سوال با When دنبال زمان دقیق گذشته است، پس گذشته ساده می‌گیرد."),
                    GrammarDrill("We have sold over 500 tickets ___ far this week.", "تا این لحظه در این هفته بیش از ۵۰۰ بلیط فروخته‌ایم.", "so", listOf("too", "very", "ago"), "so far (تا الان) همیشه با حال کامل می‌آید.")
                ),
                sentenceBuilds = listOf(
                    SentenceBuild("پارسال به ترکیه سفر کردم", listOf("I", "traveled", "to", "Turkey", "last", "year"), listOf("have", "traveling"), "last year = زمان تمام‌شده ← گذشته ساده."),
                    SentenceBuild("امروز سه فنجان قهوه نوشیده‌ام", listOf("I", "have", "drunk", "three", "cups", "of", "coffee", "today"), listOf("drank", "drink"), "چون «امروز» هنوز تمام نشده، حال کامل طبیعی است."),
                    SentenceBuild("آیا این هفته با او صحبت کرده‌ای؟", listOf("Have", "you", "spoken", "to", "him", "this", "week?"), listOf("Did", "spoke"), "this week هنوز در جریان است."),
                    SentenceBuild("شرکت در سال ۲۰۱۰ افتتاح شد", listOf("The", "company", "opened", "in", "2010"), listOf("has", "opening"), "سال گذشته مشخص (in 2010) ← گذشته ساده.")
                ),
                audioChoices = listOf(
                    AudioChoice("I've visited Rome twice; the first time was in 2019.", "دو بار به رم رفته‌ام؛ بار اول در سال ۲۰۱۹ بود.", listOf("هرگز به رم نرفته‌ام.", "همین الان در رم هستم.", "سال آینده به رم می‌روم."), "شروع با حال کامل (تجربه کلی) و ادامه با گذشته ساده (جزئیات زمان مشخص)!"),
                    AudioChoice("Shakespeare wrote thirty-seven plays.", "شکسپیر سی‌وهفت نمایشنامه نوشت.", listOf("شکسپیر هنوز می‌نویسد.", "او نمایشنامه‌ای ننوشت.", "او دیروز کتابش را چاپ کرد."), "برای افراد درگذشته و تاریخ تمام‌شده همیشه گذشته ساده می‌آید."),
                    AudioChoice("Has the package arrived yet? Yes, it came ten minutes ago.", "آیا بسته رسیده؟ بله، ده دقیقه پیش آمد.", listOf("بسته هنوز نرسیده.", "بسته فردا می‌رسد.", "بسته گم شده."), "در پاسخ چون «ten minutes ago» آمد، زمان به گذشته ساده تغییر کرد!")
                ),
                writingDrills = listOf(
                    WritingDrill("دیروز یک گوشی جدید خریدم", "I bought a new phone yesterday", listOf("I bought a new phone yesterday", "Yesterday I bought a new phone"), "گذشته ساده buy می‌شود bought", "با yesterday هرگز have bought ننویسید."),
                    WritingDrill("امسال پیشرفت زیادی کرده‌ام", "I have made great progress this year", listOf("I have made great progress this year", "I've made great progress this year", "I have made a lot of progress this year"), "make progress = پیشرفت کردن", "this year هنوز تمام نشده.")
                ),
                speakDrills = listOf(
                    SpeakDrill("I've seen that film before; I actually watched it last Friday", "قبلاً آن فیلم را دیده‌ام؛ در واقع جمعه گذشته تماشایش کردم", "الگوی طلایی نیتیوها: ابتدا حال کامل، سپس جزئیات با گذشته ساده!"),
                    SpeakDrill("So far this month, I've completed twenty lessons", "تا اینجای این ماه، بیست درس را کامل کرده‌ام", "so far = تا این لحظه.")
                )
            ).build(),

            // UNIT 24
            CefrUnitBlueprint(
                id = "en_b1_u4", number = 24,
                titleFa = "مدال‌های الزام، اجازه و ممنوعیت",
                subtitleFa = "تفاوت حیاتی must, have to, don't have to, mustn't و be allowed to",
                grammarGuideFa = "مهم‌ترین نکته B1: در حالت مثبت must و have to هر دو یعنی «باید»، اما در حالت منفی کاملاً متفاوت‌اند! don't have to یعنی «نیازی نیست / اختیاری است»، ولی mustn't یعنی «ممنوع است!».",
                timedTitleFa = "چالش تایمی یونیت ۲۴: قوانین حرفه‌ای",
                lessonTitles = listOf("اجبار (must / have to)" to "الزام شخصی و قانونی", "اختیار (don't have to)" to "نیازی نیست", "ممنوعیت (mustn't)" to "قدغن است!", "اجازه (allowed to)" to "قوانین محیط کار و سفر", "تسلط مدال‌های قانون" to "مرور یونیت ۲۴"),
                vocabSetA = listOf("Regulation" to "قانون / مقررات", "Mandatory" to "اجباری", "Optional" to "اختیاری", "Forbidden" to "ممنوع"),
                vocabSetB = listOf("Permission" to "اجازه", "Safety" to "ایمنی", "Badge" to "کارت شناسایی", "Fine" to "جریمه"),
                grammarDrills = listOf(
                    GrammarDrill("Admission is free today, so you ___ pay.", "امروز ورودی رایگان است، پس نیازی به پرداخت نداری.", "don't have to", listOf("mustn't", "can't", "aren't"), "وقتی کاری اختیاری است از don't have to استفاده می‌کنیم."),
                    GrammarDrill("You ___ smoke inside the hospital.", "درون بیمارستان سیگار کشیدن ممنوع است.", "mustn't", listOf("don't have to", "needn't", "aren't"), "برای ممنوعیت جدی از mustn't استفاده می‌کنیم."),
                    GrammarDrill("Employees ___ wear their ID badges in the lab.", "کارمندان باید در آزمایشگاه کارت شناسایی خود را بزنند.", "have to", listOf("must to", "has to", "having to"), "برای قوانین بیرونی و اداری معمولاً have to طبیعی‌تر است."),
                    GrammarDrill("Are we ___ to take photos inside the gallery?", "آیا اجازه داریم داخل گالری عکس بگیریم؟", "allowed", listOf("allow", "allowing", "must"), "be allowed to = اجازه داشتن.")
                ),
                sentenceBuilds = listOf(
                    SentenceBuild("فردا نیازی نیست زود بیدار شوی", listOf("You", "don't", "have", "to", "wake", "up", "early", "tomorrow"), listOf("mustn't", "waking"), "عدم اجبار = don't have to."),
                    SentenceBuild("نباید رمزت را با کسی به اشتراک بگذاری", listOf("You", "mustn't", "share", "your", "password", "with", "anyone"), listOf("don't", "sharing"), "ممنوعیت امنیتی = mustn't."),
                    SentenceBuild("مجبور شدیم فرم دیگری پر کنیم", listOf("We", "had", "to", "fill", "out", "another", "form"), listOf("musted", "have"), "نکته: گذشته must وجود ندارد؛ برای اجبار در گذشته از had to استفاده می‌کنیم!"),
                    SentenceBuild("عکاسی با فلش اینجا مجاز نیست", listOf("Flash", "photography", "is", "not", "allowed", "here"), listOf("allow", "must"), "عبارت رسمی موزه‌ها و اماکن عمومی.")
                ),
                audioChoices = listOf(
                    AudioChoice("You don't have to wear a suit; the office is casual.", "نیازی نیست کت‌وشلوار بپوشی؛ پوشش شرکت غیررسمی است.", listOf("پوشیدن کت‌وشلوار ممنوع است.", "حتماً باید کت‌وشلوار بپوشی.", "شرکت تعطیل است."), "casual = راحت و غیررسمی."),
                    AudioChoice("All passengers must remain seated until the sign turns off.", "همه مسافران باید تا خاموش شدن چراغ، نشسته بمانند.", listOf("مسافران می‌توانند راه بروند.", "چراغ خراب است.", "هواپیما هنوز نپریده."), "اعلام رسمی ایمنی پرواز."),
                    AudioChoice("I had to cancel my trip due to an urgent meeting.", "به دلیل یک جلسه فوری مجبور شدم سفرم را لغو کنم.", listOf("سفرم عالی بود.", "نیازی به لغو نبود.", "جلسه لغو شد."), "had to = مجبور شدم.")
                ),
                writingDrills = listOf(
                    WritingDrill("باید الان برویم", "We have to go now", listOf("We have to go now", "We must go now", "We have to leave now", "We must leave now"), "have to / must", "فعل ساده."),
                    WritingDrill("نیازی نیست نگران باشی", "You don't have to worry", listOf("You don't have to worry", "You do not have to worry", "You needn't worry"), "don't have to", "worry = نگران بودن.")
                ),
                speakDrills = listOf(
                    SpeakDrill("You don't have to bring anything, just yourself", "نیازی نیست چیزی بیاوری، فقط خودت بیا", "عبارت صمیمی و بسیار رایج در دعوت به مهمانی."),
                    SpeakDrill("We had to adjust our plan at the last minute", "مجبور شدیم دقیقه نود برنامه‌مان را تغییر دهیم", "at the last minute = دقیقه نود.")
                )
            ).build(),

            // UNIT 25
            CefrUnitBlueprint(
                id = "en_b1_u5", number = 25,
                titleFa = "احتمال، استنتاج و گمانه‌زنی",
                subtitleFa = "must be (حتماً)، might/may/could (شاید) و can't be (غیرممکن است)",
                grammarGuideFa = "وقتی از روی شواهد نتیجه‌گیری می‌کنیم: اطمینان ۹۵٪ مثبت ← must be | احتمال نامطمئن ۵۰٪ ← might / may / could be | اطمینان ۹۵٪ منفی ← can't be (هرگز mustn't be نگویید!).",
                timedTitleFa = "چالش تایمی یونیت ۲۵: کارآگاه منطق",
                lessonTitles = listOf("اطمینان بالا (must be)" to "استنتاج از شواهد", "احتمال (might / may)" to "شاید این‌طور باشد", "ناممکن (can't be)" to "غیرممکن است!", "گمانه‌زنی درباره آینده" to "could happen", "حل معما با مدال‌ها" to "مرور یونیت ۲۵"),
                vocabSetA = listOf("Definitely" to "قطعاً", "Perhaps" to "شاید / احتمالاً", "Impossible" to "غیرممکن", "Clue" to "سرنخ"),
                vocabSetB = listOf("Exhausted" to "از پا افتاده / بسیار خسته", "Obvious" to "آشکار", "Assume" to "فرض کردن", "Uncertain" to "نامطمئن"),
                grammarDrills = listOf(
                    GrammarDrill("He hasn't eaten since morning; he ___ be starving.", "از صبح چیزی نخورده؛ حتماً خیلی گرسنه است.", "must", listOf("can't", "might not", "shouldn't"), "استنتاج قوی بر اساس شواهد ← must be."),
                    GrammarDrill("That ___ be Sara — she is in Germany this week!", "آن شخص نمی‌تواند سارا باشد — او این هفته در آلمان است!", "can't", listOf("mustn't", "may", "should"), "متضاد استنتاجی must be همیشه can't be است."),
                    GrammarDrill("Take a jacket; it ___ get chilly later tonight.", "یک ژاکت بردار؛ ممکن است امشب هوا خنک شود.", "might", listOf("must to", "can't", "is"), "might / may برای احتمال ۵۰-۵۰."),
                    GrammarDrill("She isn't answering; she ___ be in a meeting.", "جواب نمی‌دهد؛ شاید در جلسه باشد.", "could", listOf("mustn't", "has", "did"), "could نیز مثل might برای گمانه‌زنی محتمل به کار می‌رود.")
                ),
                sentenceBuilds = listOf(
                    SentenceBuild("آن خبر غیرممکن است درست باشد", listOf("That", "news", "can't", "be", "true"), listOf("mustn't", "is"), "can't be true = غیرممکن است راست باشد."),
                    SentenceBuild("شاید آخر هفته به شمال برویم", listOf("We", "might", "go", "north", "this", "weekend"), listOf("might to", "going"), "بعد از might فعل ساده می‌آید."),
                    SentenceBuild("حتماً از این همه کار خسته هستی", listOf("You", "must", "be", "tired", "from", "all", "that", "work"), listOf("can", "are"), "همدلی طبیعی با must be."),
                    SentenceBuild("ممکن است آن‌ها گم شده باشند", listOf("They", "may", "be", "lost"), listOf("may to", "are"), "may be lost = شاید گم شده باشند.")
                ),
                audioChoices = listOf(
                    AudioChoice("The lights are off and the door is locked; nobody can be inside.", "چراغ‌ها خاموش و در قفل است؛ امکان ندارد کسی داخل باشد.", listOf("حتماً مهمانی داخل است.", "چراغ‌ها روشن‌اند.", "در باز است."), "استنتاج منطقی منفی."),
                    AudioChoice("Don't rule it out; it could turn out to be a great idea.", "ردش نکن؛ ممکن است ایده فوق‌العاده‌ای از آب دربیاید.", listOf("ایده بدی است.", "امکان ندارد موفق شود.", "این ایده قدیمی است."), "turn out to be = از آب درآمدن."),
                    AudioChoice("She speaks five languages — she must have studied for years!", "پنج زبان بلد است — حتماً سال‌ها مطالعه کرده!", listOf("اصلاً زبان نخوانده.", "فقط یک زبان می‌داند.", "زبان یادگیری آسان نیست."), "must have + P.P برای استنتاج درباره گذشته.")
                ),
                writingDrills = listOf(
                    WritingDrill("شاید فردا برف ببارد", "It might snow tomorrow", listOf("It might snow tomorrow", "It may snow tomorrow", "It could snow tomorrow"), "might/may + snow", "احتمال."),
                    WritingDrill("او حتماً خیلی باهوش است", "She must be very smart", listOf("She must be very smart", "He must be very smart", "She must be very clever", "He must be very clever"), "must be", "استنتاج قوی.")
                ),
                speakDrills = listOf(
                    SpeakDrill("You must be thrilled about your acceptance letter!", "حتماً از نامه پذیرشت خیلی هیجان‌زده‌ای!", "thrilled = بسیار ذوق‌زده و خوشحال."),
                    SpeakDrill("I'm not sure yet, I might join the evening session", "هنوز مطمئن نیستم، شاید به جلسه عصر ملحق شوم", "بیان تردید مؤدبانه با might.")
                )
            ).build(),

            // UNIT 26
            CefrUnitBlueprint(
                id = "en_b1_u6", number = 26,
                titleFa = "گذشته استمراری، داستان‌گویی و used to",
                subtitleFa = "صحنه‌پردازی با was/were + -ing، پیوندهای when/while و عادت‌های گذشته",
                grammarGuideFa = "برای داستان‌گویی جذاب: کار در حال جریان پس‌زمینه ← گذشته استمراری (was walking) | اتفاق ناگهانی ← گذشته ساده (saw a deer). برای عادت‌هایی که در گذشته داشتید ولی الان ترک شده از used to + فعل ساده استفاده کنید.",
                timedTitleFa = "چالش تایمی یونیت ۲۶: داستان‌سرای B1",
                lessonTitles = listOf("پس‌زمینه داستان" to "was/were + verb-ing", "تلاقی when و while" to "اتفاق ناگهانی در داستان", "عادت گذشته (used to)" to "قبلاً این‌طور بودم", "واژگان روایت" to "suddenly, meanwhile, eventually", "روایت یک خاطره کامل" to "مرور یونیت ۲۶"),
                vocabSetA = listOf("Suddenly" to "ناگهان", "Meanwhile" to "در همین حین", "Eventually" to "سرانجام", "Fortunately" to "خوشبختانه"),
                vocabSetB = listOf("Used to" to "قبلاً عادت داشتم", "Memory" to "خاطره", "Notice" to "متوجه شدن", "Realize" to "دریافتن / پی بردن"),
                grammarDrills = listOf(
                    GrammarDrill("I ___ cooking dinner when the phone rang.", "داشتم شام می‌پختم که تلفن زنگ زد.", "was", listOf("were", "am", "did"), "فعل طولانی در حال انجام (was cooking) با زنگ تلفن (rang) قطع شد."),
                    GrammarDrill("While they ___ driving home, it started to snow.", "وقتی داشتند به خانه رانندگی می‌کردند، برف شروع شد.", "were", listOf("was", "are", "did"), "همراه با they گذشته استمراری were + -ing است."),
                    GrammarDrill("I ___ to live in a small village when I was a child.", "وقتی بچه بودم در یک روستای کوچک زندگی می‌کردم.", "used", listOf("use", "using", "was use"), "used to + فعل ساده برای وضعیت یا عادت قدیمی."),
                    GrammarDrill("Did you ___ to play video games after school?", "آیا قبلاً بعد از مدرسه بازی ویدیویی می‌کردی؟", "use", listOf("used", "using", "uses"), "در سوالی و منفی با did/didn't حرف d از انتهای used حذف می‌شود!")
                ),
                sentenceBuilds = listOf(
                    SentenceBuild("ساعت هشت دیشب داشتم کتاب می‌خواندم", listOf("I", "was", "reading", "a", "book", "at", "eight", "last", "night"), listOf("read", "am"), "ساعت دقیق در گذشته ← گذشته استمراری."),
                    SentenceBuild("وقتی قدم می‌زدم او را دیدم", listOf("While", "I", "was", "walking", "I", "saw", "him"), listOf("walked", "seen"), "while + استمراری، گذشته ساده."),
                    SentenceBuild("قبلاً خیلی خجالتی بودم", listOf("I", "used", "to", "be", "very", "shy"), listOf("use", "am"), "تغییر شخصیت از گذشته تا امروز با used to."),
                    SentenceBuild("ناگهان چراغ‌ها خاموش شدند", listOf("Suddenly", "the", "lights", "went", "out"), listOf("go", "going"), "go out = خاموش شدن برق/چراغ.")
                ),
                audioChoices = listOf(
                    AudioChoice("The sun was shining and birds were singing when we woke up.", "وقتی بیدار شدیم خورشید می‌درخشید و پرنده‌ها آواز می‌خواندند.", listOf("شب طوفانی بود.", "ما دیر خوابیدیم.", "پرنده‌ها پرواز کردند."), "دو عمل هم‌زمان برای فضاسازی آغاز داستان!"),
                    AudioChoice("I didn't use to like coffee, but now I love it.", "قبلاً قهوه دوست نداشتم، اما الان عاشقشم.", listOf("هنوز قهوه دوست ندارم.", "از بچگی قهوه می‌خورم.", "الان چای می‌نوشم."), "didn't use to = قبلاً این‌طور نبودم."),
                    AudioChoice("Meanwhile, my brother was trying to fix the flat tire.", "در همین حین، برادرم تلاش می‌کرد لاستیک پنچر را درست کند.", listOf("برادرم خواب بود.", "ماشین مشکلی نداشت.", "لاستیک جدید خریدیم."), "meanwhile دو رویداد هم‌زمان را در داستان پیوند می‌دهد.")
                ),
                writingDrills = listOf(
                    WritingDrill("قبلاً در تهران زندگی می‌کردم", "I used to live in Tehran", listOf("I used to live in Tehran"), "used to + live", "وضعیت گذشته که تغییر کرده."),
                    WritingDrill("باران می‌بارید وقتی رسیدیم", "It was raining when we arrived", listOf("It was raining when we arrived", "When we arrived it was raining"), "was raining + arrived", "ترکیب دو گذشته.")
                ),
                speakDrills = listOf(
                    SpeakDrill("When I was a kid, we used to spend every summer by the sea", "وقتی بچه بودم هر تابستان را کنار دریا می‌گذراندیم", "روایت گرم خاطرات کودکی."),
                    SpeakDrill("I was scrolling through my phone when I suddenly got the good news", "داشتم گوشی‌ام را می‌دیدم که ناگهان خبر خوب رسید", "scroll through = بالا و پایین کردن صفحه.")
                )
            ).build(),

            // UNIT 27
            CefrUnitBlueprint(
                id = "en_b1_u7", number = 27,
                titleFa = "شرطی نوع صفر و یک و unless",
                subtitleFa = "حقایق علمی، احتمالات واقعی آینده و جملات شرطی منفی با unless",
                grammarGuideFa = "شرطی نوع صفر (حقایق همیشگی): If + Present Simple, Present Simple. شرطی نوع یک (آینده واقعی): If + Present Simple, will + verb. یادتان باشد بعد از If و unless هرگز will نمی‌آوریم!",
                timedTitleFa = "چالش تایمی یونیت ۲۷: شرطی‌های واقعی",
                lessonTitles = listOf("شرطی نوع صفر" to "حقایق علمی و عادت", "شرطی نوع یک" to "نتایج واقعی آینده", "کاربرد unless" to "مگر اینکه (If not)", "as soon as / when" to "پیوندهای زمانی آینده", "تصمیم‌گیری شرطی" to "مرور یونیت ۲۷"),
                vocabSetA = listOf("Unless" to "مگر اینکه / اگر ... نه", "As soon as" to "به محض اینکه", "In case" to "برای احتیاطِ اینکه", "Consequence" to "پیامد / نتیجه"),
                vocabSetB = listOf("Freeze" to "یخ زدن", "Melt" to "ذوب شدن", "Miss" to "از دست دادن (قطار/فرصت)", "Succeed" to "موفق شدن"),
                grammarDrills = listOf(
                    GrammarDrill("If you heat ice, it ___.", "اگر یخ را گرم کنی، ذوب می‌شود.", "melts", listOf("will melt", "melted", "melting"), "حقیقت علمی (شرطی صفر): هر دو طرف حال ساده!"),
                    GrammarDrill("If you ___ hard, you will pass the IELTS exam.", "اگر سخت درس بخوانی، در آزمون آیلتس موفق می‌شوی.", "study", listOf("will study", "studied", "studying"), "بعد از If در شرطی نوع ۱ هرگز will نمی‌آید؛ فقط حال ساده!"),
                    GrammarDrill("We will miss the flight ___ we leave right now.", "پرواز را از دست می‌دهیم مگر اینکه همین الان راه بیفتیم.", "unless", listOf("if", "because", "although"), "unless = if ... not."),
                    GrammarDrill("Call me as soon as you ___ at the airport.", "به محض اینکه به فرودگاه رسیدی به من زنگ بزن.", "arrive", listOf("will arrive", "arrived", "arriving"), "بعد از as soon as نیز مثل If حال ساده می‌آید (نه will!).")
                ),
                sentenceBuilds = listOf(
                    SentenceBuild("اگر باران ببارد، در خانه می‌مانیم", listOf("If", "it", "rains", "we", "will", "stay", "home"), listOf("rained", "would"), "شرطی نوع یک: حال ساده + will."),
                    SentenceBuild("اگر عجله نکنی، دیر می‌رسیم", listOf("Unless", "you", "hurry", "we", "will", "be", "late"), listOf("don't", "hurried"), "چون unless خودش منفی است، دیگر don't نمی‌آوریم!"),
                    SentenceBuild("به محض اینکه تمام شود به تو می‌گویم", listOf("I", "will", "tell", "you", "as", "soon", "as", "it", "finishes"), listOf("will finish", "finished"), "as soon as + حال ساده."),
                    SentenceBuild("یک چتر بردار برای احتیاطِ باران", listOf("Take", "an", "umbrella", "in", "case", "it", "rains"), listOf("will rain", "rained"), "in case + حال ساده برای پیشگیری.")
                ),
                audioChoices = listOf(
                    AudioChoice("If we book early, we'll save at least thirty percent.", "اگر زود رزرو کنیم، حداقل سی درصد صرفه‌جویی می‌کنیم.", listOf("اگر دیر رزرو کنیم ارزان‌تر است.", "قبلاً رزرو کردیم.", "تخفیفی وجود ندارد."), "save money = صرفه‌جویی کردن."),
                    AudioChoice("You won't improve unless you practice speaking regularly.", "پیشرفت نمی‌کنی مگر اینکه منظم مکالمه تمرین کنی.", listOf("بدون تمرین هم پیشرفت می‌کنی.", "فقط خواندن کافی است.", "تمرین فایده‌ای ندارد."), "نکته واقعی و کلیدی یادگیری زبان!"),
                    AudioChoice("What will you do if the weather gets worse?", "اگر هوا بدتر شود چه کار خواهی کرد؟", listOf("هوا دیروز بد بود.", "هوا حتماً خوب است.", "چه کار کردی؟"), "سوالی کردن شرطی نوع یک.")
                ),
                writingDrills = listOf(
                    WritingDrill("اگر وقت داشته باشم، به تو کمک می‌کنم", "If I have time, I will help you", listOf("If I have time, I will help you", "If I have time I will help you", "If I have time, I'll help you"), "If I have time...", "سمت If حال ساده، سمت نتیجه will."),
                    WritingDrill("اگر تلاش کنی، موفق می‌شوی", "If you try, you will succeed", listOf("If you try, you will succeed", "If you try you will succeed", "If you try, you'll succeed"), "succeed = موفق شدن", "شرطی نوع ۱.")
                ),
                speakDrills = listOf(
                    SpeakDrill("Let me know as soon as you arrive safely", "به محض اینکه سالم رسیدی به من خبر بده", "Let me know = بهم خبر بده."),
                    SpeakDrill("Unless something unexpected happens, we'll launch on Monday", "مگر اینکه اتفاق غیرمنتظره‌ای بیفتد، دوشنبه منتشر می‌کنیم", "جمله فوق‌العاده حرفه‌ای با unless.")
                )
            ).build(),

            // UNIT 28
            CefrUnitBlueprint(
                id = "en_b1_u8", number = 28,
                titleFa = "شرطی نوع دو و آرزوهای زمان حال",
                subtitleFa = "بیان فرضیات، رویاها و توصیه: If + Past Simple, would + verb",
                grammarGuideFa = "برای تصور شرایط غیرواقعی یا فرضی در زمان حال از شرطی نوع دو استفاده می‌کنیم: If I had wings, I would fly. همچنین برای نصیحت دوستانه می‌گوییم: If I were you, I would... و برای آرزوی تغییر وضعیت اکنون: I wish I knew...",
                timedTitleFa = "چالش تایمی یونیت ۲۸: دنیای فرضیات",
                lessonTitles = listOf("ساختار شرطی دوم" to "If + Past, would + verb", "توصیه با If I were you" to "اگر جای تو بودم", "سوال‌های فرضی" to "What would you do if...?", "آرزوها با I wish" to "ای کاش الان...", "مقایسه شرطی ۱ و ۲" to "مرور یونیت ۲۸"),
                vocabSetA = listOf("Imagine" to "تصور کردن", "Wish" to "آرزو کردن", "Opportunity" to "فرصت", "Freedom" to "آزادی"),
                vocabSetB = listOf("Accept" to "پذیرفتن", "Refuse" to "رد کردن", "Invest" to "سرمایه‌گذاری کردن", "Explore" to "کاوش کردن"),
                grammarDrills = listOf(
                    GrammarDrill("If I ___ more free time, I would learn Italian too.", "اگر وقت آزاد بیشتری داشتم، ایتالیایی هم یاد می‌گرفتم.", "had", listOf("have", "will have", "would have"), "در بخش If شرطی دوم از گذشته ساده (had) استفاده می‌کنیم."),
                    GrammarDrill("If I ___ you, I would negotiate the salary.", "اگر جای تو بودم، سر حقوق مذاکره می‌کردم.", "were", listOf("am", "will be", "be"), "در انگلیسی استاندارد با If I were you برای نصیحت استفاده می‌شود."),
                    GrammarDrill("What ___ you do if you found a lost wallet?", "اگر یک کیف پول گمشده پیدا می‌کردی چه کار می‌کردی؟", "would", listOf("will", "did", "can"), "سوالی شرطی دوم با would."),
                    GrammarDrill("I wish I ___ closer to the mountains.", "ای کاش نزدیک‌تر به کوهستان زندگی می‌کردم.", "lived", listOf("live", "will live", "living"), "بعد از I wish برای آرزوی اکنون، فعل به گذشته ساده می‌رود.")
                ),
                sentenceBuilds = listOf(
                    SentenceBuild("اگر جای تو بودم آن پیشنهاد را می‌پذیرفتم", listOf("If", "I", "were", "you", "I", "would", "accept", "that", "offer"), listOf("am", "will"), "جمله طلایی مشاوره و همدلی."),
                    SentenceBuild("اگر پولدار بودم دور دنیا سفر می‌کردم", listOf("If", "I", "were", "rich", "I", "would", "travel", "the", "world"), listOf("am", "traveled"), "would + فعل ساده."),
                    SentenceBuild("ای کاش می‌توانستم فرانسوی روان حرف بزنم", listOf("I", "wish", "I", "could", "speak", "French", "fluently"), listOf("can", "speaking"), "گذشته can برابر با could است."),
                    SentenceBuild("اگر او شماره‌اش را می‌دانست زنگ می‌زد", listOf("If", "he", "knew", "her", "number", "he", "would", "call"), listOf("knows", "will"), "know → knew.")
                ),
                audioChoices = listOf(
                    AudioChoice("If we lived by the ocean, we would go swimming every morning.", "اگر کنار اقیانوس زندگی می‌کردیم، هر صبح شنا می‌رفتیم.", listOf("ما الان کنار دریا هستیم.", "فردا به دریا می‌رویم.", "ما شنا بلد نیستیم."), "یک موقعیت کاملاً خیالی در زمان حال."),
                    AudioChoice("I wish the weekend were three days long!", "ای کاش آخر هفته سه روز بود!", listOf("آخر هفته سه روز است.", "هفته آینده تعطیل است.", "از آخر هفته بدم می‌آید."), "I wish + were."),
                    AudioChoice("Would you move abroad if your dream company hired you?", "اگر شرکت رویایی‌ات استخدامت می‌کرد، به خارج مهاجرت می‌کردی؟", listOf("آیا قبلاً مهاجرت کردی؟", "شرکت تو کجاست؟", "آیا فردا مصاحبه داری؟"), "سوال جذاب شرطی دوم برای گفتگو.")
                ),
                writingDrills = listOf(
                    WritingDrill("اگر جای تو بودم، استراحت می‌کردم", "If I were you, I would rest", listOf("If I were you, I would rest", "If I were you I would rest", "If I were you, I'd rest"), "If I were you...", "I'd = I would."),
                    WritingDrill("ای کاش وقت بیشتری داشتم", "I wish I had more time", listOf("I wish I had more time"), "I wish + had", "آرزوی اکنون.")
                ),
                speakDrills = listOf(
                    SpeakDrill("If I could learn any skill overnight, I would master piano", "اگر می‌توانستم یک مهارت را یک‌شبه یاد بگیرم، استاد پیانو می‌شدم", "overnight = یک‌شبه."),
                    SpeakDrill("If I were in your shoes, I'd definitely go for it", "اگر جای تو بودم، حتماً سراغش می‌رفتم", "in your shoes = به جای تو.")
                )
            ).build(),

            // UNIT 29
            CefrUnitBlueprint(
                id = "en_b1_u9", number = 29,
                titleFa = "جملات موصولی (who, which, that, where, whose)",
                subtitleFa = "وصل کردن اطلاعات و توصیف دقیق افراد، اشیا و مکان‌ها",
                grammarGuideFa = "ضمایر موصولی دو جمله کوتاه را به یک جمله روان و حرفه‌ای تبدیل می‌کنند: who (انسان)، which (اشیا و حیوانات)، that (هم انسان هم اشیا در جملات تعریفی)، where (مکان) و whose (مالکیت: کسی که ... او).",
                timedTitleFa = "چالش تایمی یونیت ۲۹: استاد جملات ترکیبی",
                lessonTitles = listOf("انسان و اشیا (who/which)" to "توصیف افراد و چیزها", "مکان (where)" to "جایی که اتفاق افتاد", "مالکیت (whose)" to "کسی که ... او", "توضیح اضافه (Non-defining)" to "کاربرد ویرگول با which/who", "ساخت جملات حرفه‌ای" to "مرور یونیت ۲۹"),
                vocabSetA = listOf("Architect" to "معمار", "Inventor" to "مخترع", "Neighborhood" to "محله", "Masterpiece" to "شاهکار"),
                vocabSetB = listOf("Belong" to "تعلق داشتن", "Inspire" to "الهام بخشیدن", "Recommend" to "پیشنهاد/توصیه کردن", "Describe" to "توصیف کردن"),
                grammarDrills = listOf(
                    GrammarDrill("She is the engineer ___ built this smart bridge.", "او مهندسی است که این پل هوشمند را ساخت.", "who", listOf("which", "where", "what"), "برای انسان از who (یا that) استفاده می‌کنیم."),
                    GrammarDrill("The smartphone ___ I bought last week has an amazing camera.", "گوشی هوشمندی که هفته پیش خریدم دوربین فوق‌العاده‌ای دارد.", "which", listOf("who", "where", "whose"), "برای اشیا از which (یا that) استفاده می‌کنیم."),
                    GrammarDrill("That is the café ___ we first met five years ago.", "آن کافه‌ای است که پنج سال پیش اولین بار در آن آشنا شدیم.", "where", listOf("which", "who", "when"), "برای مکانی که اتفاقی در آن افتاده از where استفاده می‌کنیم."),
                    GrammarDrill("I met a writer ___ latest novel became a bestseller.", "با نویسنده‌ای آشنا شدم که آخرین رمانش پرفروش شد.", "whose", listOf("who", "which", "that"), "whose برای بیان مالکیت (که رمانِ او...) به کار می‌رود.")
                ),
                sentenceBuilds = listOf(
                    SentenceBuild("او معلمی است که همیشه به ما انگیزه می‌دهد", listOf("He", "is", "a", "teacher", "who", "always", "motivates", "us"), listOf("which", "where"), "who برای توصیف انسان."),
                    SentenceBuild("این همان شهری است که در آن بزرگ شدم", listOf("This", "is", "the", "city", "where", "I", "grew", "up"), listOf("which", "who"), "grow up → grew up (بزرگ شدن)."),
                    SentenceBuild("کتابی که پیشنهاد دادی فوق‌العاده بود", listOf("The", "book", "that", "you", "recommended", "was", "brilliant"), listOf("who", "where"), "that هم برای اشیا و هم انسان در جملات تعریفی کاربرد دارد."),
                    SentenceBuild("دختری که پدرش پزشک است هم‌کلاسی من است", listOf("The", "girl", "whose", "father", "is", "a", "doctor", "is", "my", "classmate"), listOf("who", "which"), "whose father = که پدر او.")
                ),
                audioChoices = listOf(
                    AudioChoice("Isfahan, which is famous for its bridges, attracts thousands of visitors.", "اصفهان که به پل‌هایش مشهور است، هزاران گردشگر جذب می‌کند.", listOf("اصفهان پل ندارد.", "گردشگران به اصفهان نمی‌روند.", "این پل جدید است."), "نکته B1: بین دو ویرگول (توضیح اضافه) هرگز از that استفاده نمی‌کنیم؛ فقط which یا who!"),
                    AudioChoice("Do you know anyone who speaks fluent Spanish?", "کسی را می‌شناسی که اسپانیایی روان صحبت کند؟", listOf("تو اسپانیایی بلدی؟", "اسپانیا کجاست؟", "آیا کتاب اسپانیایی داری؟"), "anyone who = هر کسی که."),
                    AudioChoice("I love restaurants where you can see the chefs cooking.", "عاشق رستوران‌هایی هستم که می‌توانی آشپزی سرآشپزها را ببینی.", listOf("از رستوران بدم می‌آید.", "سرآشپز آنجا نبود.", "غذا دیر آمد."), "restaurants where... = رستوران‌هایی که در آن‌ها...")
                ),
                writingDrills = listOf(
                    WritingDrill("دوستی که کمکم کرد خیلی مهربان است", "The friend who helped me is very kind", listOf("The friend who helped me is very kind", "The friend that helped me is very kind"), "who helped me", "جمله موصولی."),
                    WritingDrill("این جایی است که کار می‌کنم", "This is the place where I work", listOf("This is the place where I work", "This is where I work"), "where I work", "موصولی مکان.")
                ),
                speakDrills = listOf(
                    SpeakDrill("I admire people who never stop learning new things", "افرادی را تحسین می‌کنم که هرگز از یادگیری چیزهای تازه دست نمی‌کشند", "admire = تحسین کردن."),
                    SpeakDrill("This is the exact app that helped me improve my vocabulary", "این دقیقاً همان اپلیکیشنی است که به افزایش دایره لغتم کمک کرد", "exact = دقیقاً همان.")
                )
            ).build(),

            // UNIT 30
            CefrUnitBlueprint(
                id = "en_b1_u10", number = 30,
                titleFa = "فناوری، بیان نظر و جمع‌بندی B1",
                subtitleFa = "پایان B1: بحث درباره دنیای دیجیتال، موافقت/مخالفت و آمادگی ورود به B2",
                grammarGuideFa = "در پایان سطح B1 باید بتوانید دیدگاه خود را با ساختارهایی مثل In my opinion، From my perspective، On the other hand و However بیان کنید و درباره فناوری، حریم خصوصی و زندگی مدرن استدلال کنید.",
                timedTitleFa = "آزمون نهایی سطح B1: دروازه ورود به B2",
                timedSeconds = 95,
                lessonTitles = listOf("دنیای فناوری و اپ‌ها" to "واژگان دیجیتال", "بیان نظر و استدلال" to "In my opinion / However", "موافقت و مخالفت مودبانه" to "I agree / Not necessarily", "حریم خصوصی و امنیت" to "گفتگوی تحلیلی", "آزمون جامع B1" to "جشن پایان متوسط"),
                vocabSetA = listOf("Privacy" to "حریم خصوصی", "Reliable" to "قابل اعتماد", "Feature" to "قابلیت / ویژگی", "Device" to "دستگاه"),
                vocabSetB = listOf("Advantage" to "مزیت", "Drawback" to "نقطه ضعف / عیب", "Perspective" to "دیدگاه / زاویه دید", "However" to "با این حال"),
                grammarDrills = listOf(
                    GrammarDrill("In my ___, remote work increases productivity.", "به نظر من، دورکاری بهره‌وری را افزایش می‌دهد.", "opinion", listOf("thinking", "idea of", "mind"), "In my opinion = به نظر من (هرگز In my thinking نگویید!)."),
                    GrammarDrill("Social media connects people; ___, it can also be distracting.", "شبکه‌های اجتماعی افراد را متصل می‌کند؛ با این حال می‌تواند حواس‌پرت‌کن هم باشد.", "however", listOf("because", "so", "therefore"), "however برای بیان تضاد و سوی دیگر ماجرا."),
                    GrammarDrill("One major ___ of smartphones is constant notifications.", "یک عیب بزرگ گوشی‌های هوشمند، اعلان‌های مداوم است.", "drawback", listOf("benefit", "advantage", "strength"), "drawback / disadvantage = عیب / نقطه ضعف."),
                    GrammarDrill("I strongly ___ that AI will transform education.", "عمیقاً معتقدم که هوش مصنوعی آموزش را متحول خواهد کرد.", "believe", listOf("agreeing", "opinion", "thought"), "strongly believe = باور عمیق داشتن.")
                ),
                sentenceBuilds = listOf(
                    SentenceBuild("از دیدگاه من یادگیری زبان یک سرمایه‌گذاری است", listOf("From", "my", "perspective", "learning", "a", "language", "is", "an", "investment"), listOf("In", "the"), "From my perspective عبارتی فوق‌العاده برای IELTS."),
                    SentenceBuild("از سوی دیگر، امنیت داده بسیار حیاتی است", listOf("On", "the", "other", "hand", "data", "security", "is", "crucial"), listOf("another", "arm"), "On the other hand = از طرف دیگر."),
                    SentenceBuild("کاملاً با نظر شما موافقم", listOf("I", "completely", "agree", "with", "your", "point"), listOf("am agree", "to"), "نکته طلایی: هرگز نگویید I am agree! فقط I agree."),
                    SentenceBuild("با وجود مزایا، باید مراقب باشیم", listOf("Despite", "the", "benefits", "we", "must", "be", "careful"), listOf("Although", "of"), "بعد از Despite اسم می‌آید (بدون of!).")
                ),
                audioChoices = listOf(
                    AudioChoice("Technology is a useful servant but a dangerous master.", "فناوری خدمتگزار مفیدی است اما ارباب خطرناکی.", listOf("فناوری اصلاً مفید نیست.", "فناوری بی‌خطر است.", "نباید از گوشی استفاده کرد."), "نقل‌قول معروف برای تمرین درک عمیق B1."),
                    AudioChoice("Could you back up your files before installing the update?", "می‌شود قبل از نصب به‌روزرسانی از فایل‌هایت نسخه پشتیبان بگیری؟", listOf("فایل‌ها را پاک کن.", "آپدیت لازم نیست.", "گوشی خاموش شد."), "back up = نسخه پشتیبان گرفتن."),
                    AudioChoice("Congratulations! You've reached Independent B1 fluency!", "تبریک! به روانی کاربر مستقل B1 رسیدی!", listOf("هنوز در مبتدی هستی.", "سطح B1 شروع نشده.", "دوره تمام شد."), "اکنون با اعتمادبه‌نفس کامل وارد سطح B2 (فرامتوسط) می‌شوید!")
                ),
                writingDrills = listOf(
                    WritingDrill("به نظر من این ایده عالی است", "In my opinion, this is a great idea", listOf("In my opinion, this is a great idea", "In my opinion this is a great idea"), "In my opinion", "بیان دیدگاه."),
                    WritingDrill("با تو موافقم", "I agree with you", listOf("I agree with you", "I totally agree with you"), "بدون am!", "agree with someone.")
                ),
                speakDrills = listOf(
                    SpeakDrill("On the one hand it saves time, on the other hand it reduces face-to-face contact", "از یک سو در زمان صرفه‌جویی می‌کند، از سوی دیگر ارتباط چهره‌به‌چهره را کم می‌کند", "الگوی طلایی استدلال دوطرفه!"),
                    SpeakDrill("I see your point, although I view it slightly differently", "منظورت را می‌فهمم، هرچند کمی متفاوت به آن نگاه می‌کنم", "مخالفت بسیار محترمانه و حرفه‌ای.")
                )
            ).build()
        )
    )
}
