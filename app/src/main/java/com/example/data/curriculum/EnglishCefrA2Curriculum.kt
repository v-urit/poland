package com.example.data.curriculum

import com.example.data.model.CourseLevel
import com.example.data.model.CourseSection

/**
 * Complete CEFR Level A2 (Waystage / Elementary):
 * 10 Full Units • 60 Lessons • 10 Timed Boss Challenges (240 Progressive 4-Stage Rounds).
 */
object EnglishCefrA2Curriculum {

    fun buildSectionA2(): CourseSection = CourseSection(
        id = "en_sec_a2",
        level = CourseLevel.ELEMENTARY,
        titleFa = "سطح A2: مقدماتی (Waystage)",
        subtitleFa = "۱۰ یونیت کامل (۶۰ درس) — حال استمراری، گذشته ساده، سفر، مقایسه و آینده",
        cefrStandardNameFa = "استاندارد جهانی CEFR • سطح A2 (Waystage)",
        startPointFa = "جملات ساده حال و واژگان پایه A1",
        endGoalFa = "روایت خاطرات گذشته، برنامه‌ریزی آینده، آدرس‌دهی، سفر با هواپیما، مقایسه و مسائل سلامت",
        targetVocabFa = "۱۵۰۰+ واژه کاربردی (Oxford 3000 — A2)",
        examEquivalentFa = "معادل IELTS 4.0–4.5 | Cambridge A2 Key (KET)",
        canDoSkillsFa = listOf(
            "تفکیک زمان حال استمراری (الان) از حال ساده (عادت)",
            "روایت گذشته با افعال باقاعده و بی‌قاعده و مدیریت سفر و فرودگاه",
            "مقایسه صفات، توصیه پزشکی با should و برنامه‌ریزی آینده با going to و will"
        ),
        units = listOf(
            // UNIT 11
            CefrUnitBlueprint(
                id = "en_a2_u1", number = 11,
                titleFa = "حال استمراری در برابر حال ساده",
                subtitleFa = "توصیف کارهای لحظه اکنون و وضعیت‌های موقتی",
                grammarGuideFa = "حال استمراری (am/is/are + verb-ing) برای کاری است که همین الان یا موقتاً این هفته در جریان است. حال ساده برای عادت همیشگی است: I usually drive, but today I'm taking the bus.",
                timedTitleFa = "چالش تایمی یونیت ۱۱: لحظه اکنون",
                lessonTitles = listOf("ساختار -ing" to "کارهای در حال انجام", "سوالی و منفی استمراری" to "پرسش درباره اکنون", "مقایسه با حال ساده" to "عادت یا لحظه؟", "افعال حالت (Stative)" to "know, want, like", "تسلط حال استمراری" to "مرور یونیت ۱۱"),
                vocabSetA = listOf("Right now" to "همین الان", "Currently" to "در حال حاضر", "Temporary" to "موقتی", "Wait" to "منتظر ماندن"),
                vocabSetB = listOf("Prepare" to "آماده کردن", "Chat" to "گپ زدن", "Wear" to "پوشیدن", "Rain" to "باران باریدن"),
                grammarDrills = listOf(
                    GrammarDrill("Look! It ___ outside right now.", "نگاه کن! همین الان بیرون باران می‌بارد.", "is raining", listOf("rains", "rained", "rain"), "Look! و right now نشانه حال استمراری‌اند."),
                    GrammarDrill("I ___ working from home this week.", "این هفته به صورت موقت از خانه کار می‌کنم.", "am", listOf("do", "is", "are"), "برای وضعیت موقتی (this week) از حال استمراری استفاده می‌کنیم."),
                    GrammarDrill("She ___ what you mean.", "او می‌فهمد منظورت چیست.", "understands", listOf("is understanding", "understanding", "understand"), "فعل understand حالتی (Stative) است و معمولاً -ing نمی‌گیرد!"),
                    GrammarDrill("Why ___ they running so fast?", "چرا آن‌ها این‌قدر سریع می‌دوند؟", "are", listOf("do", "is", "does"), "در سوال استمراری are قبل از they می‌آید.")
                ),
                sentenceBuilds = listOf(
                    SentenceBuild("الان چه کار می‌کنی؟", listOf("What", "are", "you", "doing", "now?"), listOf("do", "is"), "سوال استاندارد حال استمراری."),
                    SentenceBuild("من دارم شام می‌پزم", listOf("I", "am", "cooking", "dinner", "right", "now"), listOf("cook", "do"), "am + cooking."),
                    SentenceBuild("او امروز کت سبز پوشیده است", listOf("She", "is", "wearing", "a", "green", "coat", "today"), listOf("wears", "wear"), "برای توصیف لباسی که کسی همین الان تنش است از wearing استفاده می‌کنیم."),
                    SentenceBuild("آن‌ها الان گوش نمی‌دهند", listOf("They", "are", "not", "listening", "right", "now"), listOf("don't", "listen"), "منفی حال استمراری: are not + -ing.")
                ),
                audioChoices = listOf(
                    AudioChoice("Please be quiet, the baby is sleeping.", "لطفاً ساکت باشید، نوزاد خوابیده است.", listOf("نوزاد گرسنه است.", "نوزاد هر شب می‌خوابد.", "نوزاد بیدار شد."), "عمل خوابیدن دقیقاً همین لحظه در جریان است."),
                    AudioChoice("Normally I take the metro, but today I'm walking.", "معمولاً با مترو می‌روم، اما امروز پیاده می‌روم.", listOf("همیشه پیاده می‌روم.", "دیروز با مترو رفتم.", "مترو تعطیل است."), "ترکیب عالی حال ساده (عادت) و حال استمراری (امروز)."),
                    AudioChoice("Who are you waiting for?", "منتظر چه کسی هستی؟", listOf("کجا می‌روی؟", "کی آمدی؟", "با چه کسی حرف زدی؟"), "wait همیشه با حرف اضافه for می‌آید.")
                ),
                writingDrills = listOf(
                    WritingDrill("آن‌ها دارند انگلیسی یاد می‌گیرند", "They are learning English", listOf("They are learning English", "They're learning English"), "are + learning", "حال استمراری."),
                    WritingDrill("من الان دارم کتاب می‌خوانم", "I am reading a book now", listOf("I am reading a book now", "I'm reading a book now", "I am reading a book right now"), "am reading", "now / right now.")
                ),
                speakDrills = listOf(
                    SpeakDrill("I am currently learning English on my phone", "در حال حاضر دارم با گوشی انگلیسی یاد می‌گیرم", "currently یعنی در این بازه زمانی."),
                    SpeakDrill("What are you working on these days?", "این روزها روی چه چیزی کار می‌کنی؟", "سوال عالی برای شروع مکالمه دوستانه.")
                )
            ).build(),

            // UNIT 12
            CefrUnitBlueprint(
                id = "en_a2_u2", number = 12,
                titleFa = "شهر، مکان‌ها و آدرس‌دهی",
                subtitleFa = "مکان‌های عمومی، جهت‌یابی و جملات امری مسیر",
                grammarGuideFa = "برای آدرس دادن از افعال امری ساده استفاده می‌کنیم: Go straight (مستقیم برو)، Turn left/right (بپیچ به چپ/راست)، Cross the street (از خیابان رد شو). حروف اضافه: opposite (روبه‌رو)، between (بین)، on the corner (سر نبش).",
                timedTitleFa = "چالش تایمی یونیت ۱۲: راهنمای شهر",
                lessonTitles = listOf("مکان‌های شهری" to "بانک، داروخانه، موزه", "جهت‌یابی و پیچ‌ها" to "چپ، راست، مستقیم", "پرسیدن آدرس" to "How do I get to...?", "توصیف موقعیت" to "opposite و between", "مسیریابی کامل" to "مرور یونیت ۱۲"),
                vocabSetA = listOf("Pharmacy" to "داروخانه", "Bakery" to "نانوایی", "Museum" to "موزه", "Library" to "کتابخانه"),
                vocabSetB = listOf("Opposite" to "روبه‌رویِ", "Between" to "بینِ", "Corner" to "نبش / گوشه خیابان", "Traffic light" to "چراغ راهنمایی"),
                grammarDrills = listOf(
                    GrammarDrill("The pharmacy is ___ the bank and the cafe.", "داروخانه بین بانک و کافه است.", "between", listOf("opposite", "under", "on"), "between برای موقعیت میان دو مکان."),
                    GrammarDrill("Turn right ___ the second traffic light.", "سر دومین چراغ راهنمایی به راست بپیچ.", "at", listOf("in", "on", "to"), "برای نقاط مشخص مسیر (corner, traffic light) از at استفاده می‌کنیم."),
                    GrammarDrill("Excuse me, how do I ___ to the central square?", "ببخشید، چطور به میدان مرکزی بروم؟", "get", listOf("go to", "reach to", "arrive"), "How do I get to...? طبیعی‌ترین پرسش مسیر است."),
                    GrammarDrill("The museum is directly ___ the park.", "موزه دقیقاً روبه‌روی پارک است.", "opposite", listOf("between", "through", "into"), "opposite / across from = روبه‌رو.")
                ),
                sentenceBuilds = listOf(
                    SentenceBuild("مستقیم برو و به چپ بپیچ", listOf("Go", "straight", "and", "turn", "left"), listOf("going", "turned"), "فعل امری با شکل ساده فعل شروع می‌شود."),
                    SentenceBuild("آیا اینجا نزدیک یک بانک هست؟", listOf("Is", "there", "a", "bank", "near", "here?"), listOf("Are", "next"), "near here = همین اطراف."),
                    SentenceBuild("از پل عبور کن و مستقیم برو", listOf("Cross", "the", "bridge", "and", "keep", "going"), listOf("Crossing", "goes"), "keep going = به راهت ادامه بده."),
                    SentenceBuild("کتابخانه در سمت راست شماست", listOf("The", "library", "is", "on", "your", "right"), listOf("in", "at"), "on your left / on your right.")
                ),
                audioChoices = listOf(
                    AudioChoice("Go past the cinema and turn right at the corner.", "از سینما رد شو و سر نبش به راست بپیچ.", listOf("وارد سینما شو و بنشین.", "قبل از سینما به چپ بپیچ.", "سینما بسته است."), "go past = از کنار جایی رد شدن."),
                    AudioChoice("It's about a ten-minute walk from here.", "از اینجا حدود ده دقیقه پیاده‌روی دارد.", listOf("ده ساعت با ماشین راه است.", "ده دقیقه پیش رسیدیم.", "اینجا پیاده‌رو ندارد."), "ten-minute walk = ده دقیقه پیاده."),
                    AudioChoice("You can't miss it, it's a huge glass building.", "عمراً گمش کنی، یک ساختمان شیشه‌ای بزرگ است.", listOf("پیدا کردنش خیلی سخت است.", "ساختمان خیلی کوچک است.", "آن طرف شهر است."), "You can't miss it عبارتی فوق‌العاده رایج در آدرس دادن است.")
                ),
                writingDrills = listOf(
                    WritingDrill("مستقیم بروید", "Go straight", listOf("Go straight", "Go straight ahead"), "straight = مستقیم", "تلفظ gh در straight صامت است."),
                    WritingDrill("بانک کنار کافه است", "The bank is next to the cafe", listOf("The bank is next to the cafe", "The bank is beside the cafe"), "next to = کنار", "مکان مشخص با the.")
                ),
                speakDrills = listOf(
                    SpeakDrill("Excuse me, could you tell me how to get to the station?", "ببخشید، می‌شود بگویید چطور به ایستگاه بروم؟", "درخواست آدرس بسیار مودبانه."),
                    SpeakDrill("Go straight ahead for two blocks, then turn left", "دو چهارراه مستقیم بروید، بعد به چپ بپیچید", "block در شهرها به فاصله بین دو تقاطع گفته می‌شود.")
                )
            ).build(),

            // UNIT 13
            CefrUnitBlueprint(
                id = "en_a2_u3", number = 13,
                titleFa = "حمل‌ونقل، بلیط و درخواست مودبانه",
                subtitleFa = "مترو، قطار، تاکسی، حروف اضافه by/on و Could you...?",
                grammarGuideFa = "برای بیان وسیله حمل‌ونقل از by + وسیله بدون حرف تعریف استفاده می‌کنیم: by bus, by train, by subway, by plane. اما برای پیاده‌روی همیشه می‌گوییم on foot!",
                timedTitleFa = "چالش تایمی یونیت ۱۳: مسافر شهری",
                lessonTitles = listOf("وسایل نقلیه" to "قطار، مترو، اتوبوس", "خرید بلیط" to "یک‌طرفه و رفت‌وبرگشت", "درخواست با Could" to "ادب در سفر", "تأخیر و سکو" to "تابلوهای ایستگاه", "مکالمه ایستگاه" to "مرور یونیت ۱۳"),
                vocabSetA = listOf("Subway" to "مترو", "Platform" to "سکوی قطار", "Return ticket" to "بلیط رفت و برگشت", "Passenger" to "مسافر"),
                vocabSetB = listOf("Commute" to "رفت‌وآمد روزانه", "Traffic jam" to "ترافیک سنگین", "Schedule" to "برنامه زمانی", "Seat" to "صندلی"),
                grammarDrills = listOf(
                    GrammarDrill("I commute to work ___ subway every day.", "هر روز با مترو سر کار می‌روم.", "by", listOf("with", "in", "on"), "همراه وسایل نقلیه از by (بدون the/a) استفاده می‌کنیم."),
                    GrammarDrill("Could you ___ me where platform four is?", "ممکن است به من بگویید سکوی ۴ کجاست؟", "tell", listOf("telling", "told", "to tell"), "بعد از Could همیشه فعل ساده می‌آید."),
                    GrammarDrill("She prefers going to university ___ foot.", "او ترجیح می‌دهد پیاده به دانشگاه برود.", "on", listOf("by", "in", "at"), "استثنای طلایی: on foot (پیاده)."),
                    GrammarDrill("We need to get ___ at the next stop.", "باید در ایستگاه بعدی پیاده شویم.", "off", listOf("out", "down", "away"), "سوار شدن به اتوبوس/قطار get on و پیاده شدن get off است.")
                ),
                sentenceBuilds = listOf(
                    SentenceBuild("یک بلیط رفت و برگشت به لندن می‌خواهم", listOf("I", "would", "like", "a", "return", "ticket", "to", "London"), listOf("single", "for"), "single/one-way = یک‌طرفه، return/round-trip = رفت‌وبرگشت."),
                    SentenceBuild("قطار بعدی چه ساعتی حرکت می‌کند؟", listOf("What", "time", "does", "the", "next", "train", "leave?"), listOf("do", "leaves"), "برای برنامه‌های رسمی زمان‌بندی‌شده (قطار/پرواز) حال ساده می‌آید."),
                    SentenceBuild("می‌شود پنجره را باز کنید لطفاً؟", listOf("Could", "you", "open", "the", "window", "please?"), listOf("opening", "are"), "Could you + فعل ساده."),
                    SentenceBuild("ببخشید، آیا این صندلی خالی است؟", listOf("Excuse", "me,", "is", "this", "seat", "free?"), listOf("taken", "are"), "Is this seat free? = آیا این صندلی خالی است؟ (متضاد آن: Is this seat taken?)")
                ),
                audioChoices = listOf(
                    AudioChoice("The express train departs from platform six.", "قطار سریع‌السیر از سکوی شش حرکت می‌کند.", listOf("قطار لغو شد.", "سکوی شش بسته است.", "قطار شش ساعت تأخیر دارد."), "depart = حرکت کردن / عزیمت کردن."),
                    AudioChoice("Don't forget to validate your ticket before boarding.", "فراموش نکنید قبل از سوار شدن بلیط خود را ثبت/پانچ کنید.", listOf("بلیط لازم نیست.", "بلیطتان گم شده.", "قطار رفت."), "before boarding = پیش از سوار شدن."),
                    AudioChoice("We got stuck in a huge traffic jam.", "در یک ترافیک سنگین گیر افتادیم.", listOf("خیابان کاملاً خلوت بود.", "ماشین ما جدید است.", "زودتر رسیدیم."), "get stuck in traffic = در ترافیک گیر کردن.")
                ),
                writingDrills = listOf(
                    WritingDrill("من با اتوبوس می‌روم", "I go by bus", listOf("I go by bus", "I travel by bus"), "by + وسیله", "بدون a/the."),
                    WritingDrill("لطفاً اینجا توقف کنید", "Please stop here", listOf("Please stop here", "Stop here please", "Could you stop here please?"), "در تاکسی بسیار کاربردی", "stop here.")
                ),
                speakDrills = listOf(
                    SpeakDrill("One return ticket to the airport, please", "لطفاً یک بلیط رفت و برگشت به فرودگاه", "عبارت کوتاه و دقیق در گیشه بلیط."),
                    SpeakDrill("Does this bus go to the city center?", "آیا این اتوبوس به مرکز شهر می‌رود؟", "سوال ضروری هنگام سوار شدن به اتوبوس.")
                )
            ).build(),

            // UNIT 14
            CefrUnitBlueprint(
                id = "en_a2_u4", number = 14,
                titleFa = "گذشته ساده باقاعده و was / were",
                subtitleFa = "شروع روایت گذشته: پسوند -ed، منفی/سوالی با did و گذشته To Be",
                grammarGuideFa = "گذشته فعل To Be برابر با was (برای I/He/She/It) و were (برای You/We/They) است. افعال باقاعده در گذشته -ed می‌گیرند (worked, visited)، اما در جمله منفی و سوالی با did/didn't، پسوند -ed حذف می‌شود!",
                timedTitleFa = "چالش تایمی یونیت ۱۴: ماشین زمان گذشته",
                lessonTitles = listOf("گذشته بودن (was/were)" to "توصیف دیروز", "افعال باقاعده (-ed)" to "visited, worked, played", "سوال و منفی با did" to "Did you...? / didn't", "قیود زمان گذشته" to "yesterday, last, ago", "روایت آخر هفته" to "مرور یونیت ۱۴"),
                vocabSetA = listOf("Yesterday" to "دیروز", "Last week" to "هفته گذشته", "Ago" to "پیش / قبل", "Remember" to "به یاد آوردن"),
                vocabSetB = listOf("Visited" to "بازدید کرد", "Decided" to "تصمیم گرفت", "Finished" to "تمام کرد", "Enjoyed" to "لذت برد"),
                grammarDrills = listOf(
                    GrammarDrill("The concert ___ amazing last night.", "کنسرت دیشب فوق‌العاده بود.", "was", listOf("were", "is", "did"), "The concert مفرد است پس گذشته بودن was می‌آید."),
                    GrammarDrill("We ___ very happy with the service.", "ما از خدمات خیلی راضی بودیم.", "were", listOf("was", "did", "are"), "همراه با We گذشته بودن were است."),
                    GrammarDrill("Did you ___ the email yesterday?", "آیا دیروز ایمیل را چک کردی؟", "check", listOf("checked", "checking", "checks"), "بعد از Did فعل همیشه به شکل ساده (بدون ed) می‌آید!"),
                    GrammarDrill("They didn't ___ at the hotel for long.", "آن‌ها مدت زیادی در هتل نماندند.", "stay", listOf("stayed", "staying", "stays"), "بعد از didn't نیز فعل ساده می‌آید.")
                ),
                sentenceBuilds = listOf(
                    SentenceBuild("آیا دیروز در خانه بودی؟", listOf("Were", "you", "at", "home", "yesterday?"), listOf("Did", "Was"), "با was/were دیگر نیازی به did نداریم!"),
                    SentenceBuild("ما دو روز پیش رسیدیم", listOf("We", "arrived", "two", "days", "ago"), listOf("arrive", "before"), "ago همیشه بعد از مدت‌زمان قرار می‌گیرد."),
                    SentenceBuild("من دیشب فیلم را تماشا نکردم", listOf("I", "did", "not", "watch", "the", "movie", "last", "night"), listOf("watched", "was"), "did not watch = تماشا نکردم."),
                    SentenceBuild("او هفته پیش به ما کمک کرد", listOf("She", "helped", "us", "last", "week"), listOf("helps", "helping"), "help باقاعده است و helped می‌شود.")
                ),
                audioChoices = listOf(
                    AudioChoice("We visited three historical museums in Yazd.", "از سه موزه تاریخی در یزد بازدید کردیم.", listOf("فردا به یزد می‌رویم.", "موزه‌ها بسته بودند.", "در یزد زندگی می‌کنیم."), "visit بدون حرف اضافه to می‌آید (نه visited to!)."),
                    AudioChoice("Why were you late for the class?", "چرا دیر به کلاس رسیدی؟", listOf("کلاس کی شروع می‌شود؟", "آیا کلاس خوب بود؟", "چرا کلاس نیامدی؟"), "late for = دیر کردن برای چیزی."),
                    AudioChoice("I studied hard and passed the quiz.", "سخت درس خواندم و در آزمونک قبول شدم.", listOf("در آزمون رد شدم.", "اصلاً درس نخواندم.", "آزمون هفته آینده است."), "study در گذشته به studied تبدیل می‌شود (y به ied).")
                ),
                writingDrills = listOf(
                    WritingDrill("دیروز هوا سرد بود", "Yesterday the weather was cold", listOf("Yesterday the weather was cold", "The weather was cold yesterday", "It was cold yesterday"), "از was استفاده کنید", "cold = سرد."),
                    WritingDrill("من دیروز کار کردم", "I worked yesterday", listOf("I worked yesterday", "Yesterday I worked"), "worked", "گذشته باقاعده work.")
                ),
                speakDrills = listOf(
                    SpeakDrill("Did you enjoy your weekend?", "آیا از آخر هفته‌ات لذت بردی؟", "سوالی بسیار پرکاربرد برای صبح دوشنبه/شنبه."),
                    SpeakDrill("I finished all my tasks an hour ago", "یک ساعت پیش تمام کارهایم را تمام کردم", "تلفظ -ed در finished مانند صدای t است.")
                )
            ).build(),

            // UNIT 15
            CefrUnitBlueprint(
                id = "en_a2_u5", number = 15,
                titleFa = "افعال بی‌قاعده گذشته و خاطرات",
                subtitleFa = "تسلط بر افعال بی‌قاعده حیاتی (went, saw, bought, spoke, wrote)",
                grammarGuideFa = "پرتکرارترین افعال انگلیسی در گذشته ساده بی‌قاعده‌اند: go → went، see → saw، buy → bought، eat → ate، take → took، give → gave، come → came. یادگیری آن‌ها کلید داستان‌گویی است!",
                timedTitleFa = "چالش تایمی یونیت ۱۵: شکارچی افعال بی‌قاعده",
                lessonTitles = listOf("افعال حرکت و سفر" to "went, came, flew, drove", "افعال روزمره بی‌قاعده" to "ate, drank, slept, woke", "گفتگو و خرید گذشته" to "said, told, bought, gave", "داستان یک روز خاص" to "روایت منسجم", "آزمون افعال بی‌قاعده" to "مرور یونیت ۱۵"),
                vocabSetA = listOf("Went" to "رفت (گذشته go)", "Saw" to "دید (گذشته see)", "Bought" to "خرید (گذشته buy)", "Took" to "گرفت / برد (گذشته take)"),
                vocabSetB = listOf("Wrote" to "نوشت (گذشته write)", "Spoke" to "صحبت کرد (گذشته speak)", "Met" to "ملاقات کرد (گذشته meet)", "Found" to "پیدا کرد (گذشته find)"),
                grammarDrills = listOf(
                    GrammarDrill("Last summer we ___ to the north coast.", "تابستان گذشته به ساحل شمال رفتیم.", "went", listOf("goed", "gone", "go"), "گذشته فعل go برابر با went است."),
                    GrammarDrill("She ___ a lovely gift for her mother.", "او هدیه زیبایی برای مادرش خرید.", "bought", listOf("buyed", "buy", "buys"), "buy → bought."),
                    GrammarDrill("I ___ my old friend at the café.", "دوست قدیمی‌ام را در کافه دیدم/ملاقات کردم.", "met", listOf("meet", "meeted", "meeting"), "meet → met."),
                    GrammarDrill("He ___ me the truth immediately.", "او فوراً حقیقت را به من گفت.", "told", listOf("telled", "tell", "say"), "tell → told (همراه مفعول me).")
                ),
                sentenceBuilds = listOf(
                    SentenceBuild("دیروز یک کتاب عالی خریدم", listOf("I", "bought", "a", "great", "book", "yesterday"), listOf("buy", "buyed"), "bought گذشته buy است."),
                    SentenceBuild("او نامه‌ای طولانی نوشت", listOf("She", "wrote", "a", "long", "letter"), listOf("write", "written"), "write → wrote."),
                    SentenceBuild("ما در رستوران پیتزا خوردیم", listOf("We", "ate", "pizza", "at", "the", "restaurant"), listOf("eat", "eated"), "eat → ate."),
                    SentenceBuild("کلیدهایم را روی مبل پیدا کردم", listOf("I", "found", "my", "keys", "on", "the", "sofa"), listOf("find", "founded"), "find → found.")
                ),
                audioChoices = listOf(
                    AudioChoice("We took dozens of photos in the mountains.", "ده‌ها عکس در کوهستان گرفتیم.", listOf("دوربینمان را جا گذاشتیم.", "به دریا رفتیم.", "فقط یک عکس گرفتیم."), "take photos → took photos."),
                    AudioChoice("He forgot his umbrella on the train.", "چترش را در قطار جا گذاشت/فراموش کرد.", listOf("چتر جدیدی خرید.", "باران نیامد.", "قطار را از دست داد."), "forget → forgot."),
                    AudioChoice("I woke up early and made fresh coffee.", "زود بیدار شدم و قهوه تازه درست کردم.", listOf("دیر بیدار شدم.", "قهوه خریدم.", "چای نوشیدم."), "wake → woke، make → made.")
                ),
                writingDrills = listOf(
                    WritingDrill("دیروز او را دیدم", "I saw him yesterday", listOf("I saw him yesterday", "I saw her yesterday", "Yesterday I saw him", "Yesterday I saw her"), "گذشته see می‌شود saw", "him/her."),
                    WritingDrill("او به خانه رفت", "He went home", listOf("He went home", "She went home"), "قبل از home حرف اضافه to نمی‌آید!", "go home → went home.")
                ),
                speakDrills = listOf(
                    SpeakDrill("Last weekend I met my friends and we had dinner together", "آخر هفته گذشته دوستانم را دیدم و با هم شام خوردیم", "have dinner → had dinner."),
                    SpeakDrill("I bought this sweater on sale yesterday", "دیروز این پلیور را در حراج خریدم", "on sale = در حراج / با تخفیف.")
                )
            ).build(),

            // UNIT 16
            CefrUnitBlueprint(
                id = "en_a2_u6", number = 16,
                titleFa = "فرودگاه، پرواز و رزرو هتل",
                subtitleFa = "مکالمات ضروری سفر بین‌المللی، چک‌این، چمدان و اقامت",
                grammarGuideFa = "در سفرهای بین‌المللی عبارات پرکاربردی مانند check in (پذیرش)، boarding pass (کارت پرواز)، baggage claim (تحویل بار) و I have a reservation (رزرو دارم) کلید عبور بدون استرس هستند.",
                timedTitleFa = "چالش تایمی یونیت ۱۶: سفر بدون استرس",
                lessonTitles = listOf("چک‌این و پاسپورت" to "گیشه فرودگاه", "گیت و پرواز" to "تأخیر و صندلی", "ورود به هتل" to "رزرو و کلید اتاق", "مشکلات سفر" to "بار گمشده و کمک", "شبیه‌سازی سفر" to "مرور یونیت ۱۶"),
                vocabSetA = listOf("Boarding pass" to "کارت پرواز", "Luggage" to "چمدان و بار", "Customs" to "گمرک", "Delayed" to "دارای تأخیر"),
                vocabSetB = listOf("Reservation" to "رزرو", "Check-in" to "پذیرش / ثبت ورود", "Reception" to "پذیرش هتل", "Window seat" to "صندلی کنار پنجره"),
                grammarDrills = listOf(
                    GrammarDrill("Yesterday I ___ from Tehran to Istanbul.", "دیروز از تهران به استانبول پرواز کردم.", "flew", listOf("fly", "flied", "flown"), "گذشته بی‌قاعده fly برابر با flew است."),
                    GrammarDrill("I have a reservation ___ three nights.", "برای سه شب رزرو دارم.", "for", listOf("in", "at", "since"), "برای مدت اقامت از حرف اضافه for استفاده می‌کنیم."),
                    GrammarDrill("Could I have a ___ seat, please?", "ممکن است صندلی کنار پنجره بدهید لطفاً؟", "window", listOf("door", "floor", "gate"), "window seat (پنجره) در برابر aisle seat (کنار راهرو)."),
                    GrammarDrill("My suitcase didn't arrive at baggage ___.", "چمدانم به قسمت تحویل بار نرسید.", "claim", listOf("gate", "ticket", "pass"), "baggage claim = سالن تحویل چمدان.")
                ),
                sentenceBuilds = listOf(
                    SentenceBuild("گیت سوار شدن کجاست؟", listOf("Where", "is", "the", "boarding", "gate?"), listOf("are", "pass"), "سوال حیاتی در فرودگاه."),
                    SentenceBuild("پرواز من یک ساعت تأخیر دارد", listOf("My", "flight", "is", "delayed", "by", "one", "hour"), listOf("are", "cancelled"), "delayed by = به مدت ... تأخیر داشتن."),
                    SentenceBuild("آیا صبحانه شامل رزرو هست؟", listOf("Is", "breakfast", "included", "in", "the", "price?"), listOf("include", "are"), "included = شامل شده."),
                    SentenceBuild("ساعت تحویل اتاق کی است؟", listOf("What", "time", "is", "check-out?"), listOf("check-in", "are"), "check-out = تحویل دادن اتاق و خروج از هتل.")
                ),
                audioChoices = listOf(
                    AudioChoice("Please fasten your seatbelt during takeoff.", "لطفاً هنگام برخاستن هواپیما کمربند ایمنی را ببندید.", listOf("لطفاً چمدانتان را باز کنید.", "هواپیما فرود آمد.", "گیت تغییر کرد."), "takeoff = برخاستن، landing = فرود آمدن."),
                    AudioChoice("May I see your passport and boarding pass?", "ممکن است پاسپورت و کارت پروازتان را ببینم؟", listOf("پاسپورت شما کجاست؟", "چمدان اضافه دارید؟", "از کجا آمدید؟"), "May I...? بسیار رسمی و مؤدبانه است."),
                    AudioChoice("The Wi-Fi password is written on your key card.", "رمز وای‌فای روی کارت کلید اتاق شما نوشته شده است.", listOf("هتل اینترنت ندارد.", "کلید اتاقتان گم شده.", "صبحانه ساعت هفت است."), "key card = کارت الکترونیکی در اتاق.")
                ),
                writingDrills = listOf(
                    WritingDrill("پاسپورت من کجاست؟", "Where is my passport?", listOf("Where is my passport?", "Where is my passport", "Where's my passport?"), "Where is...", "passport."),
                    WritingDrill("من برای دو شب رزرو دارم", "I have a reservation for two nights", listOf("I have a reservation for two nights", "I've got a reservation for two nights"), "for two nights", "reservation.")
                ),
                speakDrills = listOf(
                    SpeakDrill("Good evening, I would like to check in under the name Karimi", "عصر بخیر، می‌خواهم به نام کریمی پذیرش شوم", "under the name = به نامِ."),
                    SpeakDrill("Which terminal does my flight depart from?", "پرواز من از کدام ترمینال حرکت می‌کند؟", "جمله ضروری برای فرودگاه‌های بزرگ.")
                )
            ).build(),

            // UNIT 17
            CefrUnitBlueprint(
                id = "en_a2_u7", number = 17,
                titleFa = "مقایسه صفات (تفضیلی و عالی)",
                subtitleFa = "Comparatives (-er / more) و Superlatives (the -est / the most)",
                grammarGuideFa = "صفات کوتاه: fast → faster than (سریع‌تر از) → the fastest (سریع‌ترین). صفات بلند: expensive → more expensive than → the most expensive. بی‌قاعده‌ها: good → better → best | bad → worse → worst.",
                timedTitleFa = "چالش تایمی یونیت ۱۷: داور مقایسه‌ها",
                lessonTitles = listOf("صفات کوتاه (-er)" to "بزرگ‌تر، ارزان‌تر", "صفات بلند (more)" to "گران‌تر، جالب‌تر", "صفات عالی (the -est)" to "بهترین و بزرگ‌ترین", "بی‌قاعده‌ها و as...as" to "better, worse, as fast as", "مقایسه محصولات" to "مرور یونیت ۱۷"),
                vocabSetA = listOf("Cheaper" to "ارزان‌تر", "Faster" to "سریع‌تر", "Quieter" to "آرام‌تر", "Heavier" to "سنگین‌تر"),
                vocabSetB = listOf("The best" to "بهترین", "The worst" to "بدترین", "Further" to "دورتر", "Similar" to "مشابه"),
                grammarDrills = listOf(
                    GrammarDrill("This laptop is ___ than my old one.", "این لپ‌تاپ از لپ‌تاپ قبلی من سبک‌تر است.", "lighter", listOf("more light", "lightest", "light"), "light تک‌هجایی است پس lighter than می‌گیرد."),
                    GrammarDrill("Is a train ___ comfortable than a bus?", "آیا قطار از اتوبوس راحت‌تر است؟", "more", listOf("most", "much", "er"), "comfortable چندهجایی است پس با more مقایسه می‌شود."),
                    GrammarDrill("This is the ___ coffee in the entire city.", "این بهترین قهوه در کل شهر است.", "best", listOf("better", "most good", "goodest"), "good → better → the best."),
                    GrammarDrill("Today's traffic is ___ than yesterday.", "ترافیک امروز از دیروز بدتر است.", "worse", listOf("badder", "worst", "more bad"), "bad → worse → the worst.")
                ),
                sentenceBuilds = listOf(
                    SentenceBuild("تاکسی از اتوبوس گران‌تر است", listOf("A", "taxi", "is", "more", "expensive", "than", "a", "bus"), listOf("most", "expensiver"), "more + صفت بلند + than."),
                    SentenceBuild("او بلندقدترین فرد در تیم ماست", listOf("He", "is", "the", "tallest", "person", "in", "our", "team"), listOf("taller", "most"), "قبل از صفت عالی همیشه the می‌آید."),
                    SentenceBuild("این گوشی به خوبی آن یکی است", listOf("This", "phone", "is", "as", "good", "as", "that", "one"), listOf("better", "than"), "ساختار برابری: as + صفت ساده + as."),
                    SentenceBuild("کدام زبان برای تو آسان‌تر است؟", listOf("Which", "language", "is", "easier", "for", "you?"), listOf("easy", "easiest"), "easy در مقایسه به easier تبدیل می‌شود.")
                ),
                audioChoices = listOf(
                    AudioChoice("Living in a small town is much quieter than the capital.", "زندگی در شهر کوچک بسیار آرام‌تر از پایتخت است.", listOf("پایتخت آرام‌تر است.", "شهر کوچک شلوغ‌تر است.", "هیچ فرقی ندارند."), "much قبل از صفت تفضیلی به معنی «بسیار» است."),
                    AudioChoice("This is the most interesting documentary I've seen.", "این جالب‌ترین مستندی است که دیده‌ام.", listOf("این مستند خسته‌کننده است.", "مستند قبلی بهتر بود.", "من مستند نمی‌بینم."), "the most + صفت بلند."),
                    AudioChoice("My new apartment isn't as big as my old one.", "آپارتمان جدیدم به بزرگی قبلی نیست.", listOf("آپارتمان جدیدم بزرگ‌تر است.", "هر دو هم‌اندازه‌اند.", "من آپارتمان ندارم."), "not as ... as = به اندازه ... نبودن.")
                ),
                writingDrills = listOf(
                    WritingDrill("تابستان از بهار گرم‌تر است", "Summer is hotter than spring", listOf("Summer is hotter than spring", "Summer is warmer than spring"), "hotter با دو t", "hot → hotter."),
                    WritingDrill("او بهترین دوست من است", "She is my best friend", listOf("She is my best friend", "He is my best friend", "She's my best friend", "He's my best friend"), "my best friend", "با صفت ملکی my دیگر the نمی‌آید.")
                ),
                speakDrills = listOf(
                    SpeakDrill("Learning a little every day is better than cramming once a week", "کمی یادگیری هرروزه بهتر از شب‌امتحانی خواندن است", "پند عالی زبان‌آموزی با مقایسه!"),
                    SpeakDrill("Which model has the longest battery life?", "کدام مدل بیشترین عمر باتری را دارد؟", "سوال حرفه‌ای هنگام خرید دیجیتال.")
                )
            ).build(),

            // UNIT 18
            CefrUnitBlueprint(
                id = "en_a2_u8", number = 18,
                titleFa = "آب‌وهوا، فصل‌ها و طبیعت",
                subtitleFa = "پیش‌بینی هوا، پوشش مناسب و توصیف مناظر طبیعی",
                grammarGuideFa = "در انگلیسی برای توصیف هوا از فاعل It استفاده می‌کنیم: It is sunny / windy / freezing. برای تبدیل اسم به صفت هوا اغلب -y اضافه می‌شود: sun → sunny، cloud → cloudy، wind → windy.",
                timedTitleFa = "چالش تایمی یونیت ۱۸: هواشناس خبره",
                lessonTitles = listOf("توصیف آب‌وهوا" to "آفتابی، بارانی، ابری", "چهار فصل سال" to "بهار تا زمستان", "طبیعت و گردش" to "کوه، جنگل، دریا", "پیش‌بینی و پوشش" to "چتر، کاپشن، درجه دما", "گزارش آب‌وهوا" to "مرور یونیت ۱۸"),
                vocabSetA = listOf("Sunny" to "آفتابی", "Cloudy" to "ابری", "Windy" to "بادی", "Foggy" to "مه‌آلود"),
                vocabSetB = listOf("Spring" to "بهار", "Autumn" to "پاییز", "Forecast" to "پیش‌بینی هوا", "Temperature" to "دما"),
                grammarDrills = listOf(
                    GrammarDrill("Take an umbrella; it looks very ___ today.", "چتر بردار؛ امروز هوا خیلی ابری به نظر می‌رسد.", "cloudy", listOf("cloud", "clouds", "clouding"), "بعد از look (به نظر رسیدن) صفت (cloudy) می‌آید."),
                    GrammarDrill("It ___ heavily in winter in the mountains.", "در زمستان در کوهستان برف سنگینی می‌بارد.", "snows", listOf("snow", "snowy", "is snow"), "snow هم اسم است و هم فعل (snows)."),
                    GrammarDrill("What is the weather ___ in Tabriz right now?", "الان هوای تبریز چطور است؟", "like", listOf("look", "same", "as"), "سوال استاندارد هواشناسی: What's the weather like?"),
                    GrammarDrill("It is ___ degrees Celsius outside.", "بیرون دما ۲۰ درجه سانتی‌گراد است.", "twenty", listOf("twice", "twentieth", "second"), "برای بیان دما از اعداد اصلی + degrees استفاده می‌کنیم.")
                ),
                sentenceBuilds = listOf(
                    SentenceBuild("امروز هوا چطور است؟", listOf("What", "is", "the", "weather", "like", "today?"), listOf("How", "looking"), "یا می‌توانید بگویید How is the weather today?"),
                    SentenceBuild("بهار فصل مورد علاقه من است", listOf("Spring", "is", "my", "favorite", "season"), listOf("a", "weather"), "بدون the قبل از نام فصل."),
                    SentenceBuild("بیرون خیلی سرد و یخبندان است", listOf("It", "is", "freezing", "cold", "outside"), listOf("freeze", "hot"), "freezing = به‌شدت سرد / یخبندان."),
                    SentenceBuild("در پاییز برگ‌ها رنگ عوض می‌کنند", listOf("In", "autumn", "the", "leaves", "change", "color"), listOf("leaf", "changes"), "جمع leaf می‌شود leaves.")
                ),
                audioChoices = listOf(
                    AudioChoice("The weather forecast predicts thunderstorms tonight.", "پیش‌بینی هوا امشب رعدوبرق را خبر می‌دهد.", listOf("امشب آسمان صاف است.", "فردا هوا گرم می‌شود.", "دیروز طوفان شد."), "thunderstorm = طوفان همراه رعدوبرق."),
                    AudioChoice("I love walking by the sea at sunset.", "عاشق قدم زدن کنار دریا هنگام غروب هستم.", listOf("هنگام طلوع می‌خوابم.", "از دریا می‌ترسم.", "غروب دیر است."), "at sunset / at sunrise."),
                    AudioChoice("Put on a warm scarf, it's quite chilly!", "شال‌گردن گرم بپوش، هوا حسابی خنک/سرد است!", listOf("هوا خیلی داغ است!", "باران بند آمد.", "پنجره را باز کن."), "chilly = خنک و کمی سرد.")
                ),
                writingDrills = listOf(
                    WritingDrill("امروز هوا آفتابی است", "It is sunny today", listOf("It is sunny today", "It's sunny today", "Today it is sunny"), "از It is استفاده کنید", "sunny."),
                    WritingDrill("پاییز هوا خنک است", "It is cool in autumn", listOf("It is cool in autumn", "It's cool in autumn", "It is cool in fall", "The weather is cool in autumn"), "autumn یا fall", "cool = خنک.")
                ),
                speakDrills = listOf(
                    SpeakDrill("What's the weather like in your city this week?", "این هفته هوای شهر شما چطور است؟", "بهترین موضوع برای شروع گفتگوی روزمره (Small talk)."),
                    SpeakDrill("I prefer mild spring weather over extreme summer heat", "هوای معتدل بهار را به گرمای شدید تابستان ترجیح می‌دهم", "mild = معتدل و دلپذیر.")
                )
            ).build(),

            // UNIT 19
            CefrUnitBlueprint(
                id = "en_a2_u9", number = 19,
                titleFa = "بدن، سلامت، پزشک و توصیه (should)",
                subtitleFa = "علائم بیماری، نوبت پزشک، داروخانه و نصیحت با should/shouldn't",
                grammarGuideFa = "برای بیان درد از پسوند -ache (headache, toothache, backache) یا sore throat (گلودرد) استفاده می‌کنیم. برای توصیه و نصیحت از should و shouldn't + شکل ساده فعل (بدون to) بهره می‌بریم.",
                timedTitleFa = "چالش تایمی یونیت ۱۹: پزشک همراه",
                lessonTitles = listOf("اعضای بدن و درد" to "سردرد، تب، گلودرد", "توصیه با should" to "باید و نبایدهای سلامتی", "در مطب پزشک" to "معاینه و نسخه", "سبک زندگی سالم" to "ورزش، خواب و تغذیه", "مکالمه سلامت" to "مرور یونیت ۱۹"),
                vocabSetA = listOf("Headache" to "سردرد", "Fever" to "تب", "Sore throat" to "گلودرد", "Cough" to "سرفه"),
                vocabSetB = listOf("Prescription" to "نسخه پزشک", "Appointment" to "نوبت / وقت ویزیت", "Symptom" to "علامت بیماری", "Recover" to "بهبود یافتن"),
                grammarDrills = listOf(
                    GrammarDrill("You have a high fever. You ___ see a doctor.", "تب بالایی داری. باید به پزشک مراجعه کنی.", "should", listOf("should to", "are", "have"), "بعد از should مستقیم فعل ساده (see) می‌آید."),
                    GrammarDrill("You ___ skip breakfast every morning.", "نباید هر صبح صبحانه را حذف کنی.", "shouldn't", listOf("don't should", "not should", "haven't"), "منفی should برابر با shouldn't است."),
                    GrammarDrill("I need to ___ an appointment with the dentist.", "باید از دندان‌پزشک نوبت بگیرم.", "make", listOf("do", "take", "say"), "کالوکیشن دقیق: make an appointment."),
                    GrammarDrill("Take this medicine twice ___ day after meals.", "این دارو را روزی دو بار بعد از غذا مصرف کن.", "a", listOf("in", "per the", "the"), "twice a day = روزی دو بار.")
                ),
                sentenceBuilds = listOf(
                    SentenceBuild("امروز حالم زیاد خوب نیست", listOf("I", "do", "not", "feel", "well", "today"), listOf("am", "feeling good"), "I don't feel well / I feel under the weather."),
                    SentenceBuild("باید آب فراوان بنوشی", listOf("You", "should", "drink", "plenty", "of", "water"), listOf("to", "drinking"), "plenty of = مقدار فراوان."),
                    SentenceBuild("از دیروز گلودرد دارم", listOf("I", "have", "had", "a", "sore", "throat", "since", "yesterday"), listOf("pain", "for"), "sore throat = گلودرد."),
                    SentenceBuild("امیدوارم خیلی زود خوب شوی", listOf("I", "hope", "you", "get", "well", "soon"), listOf("getting", "good"), "Get well soon! = زود خوب شو / بلا به دور!")
                ),
                audioChoices = listOf(
                    AudioChoice("How long have you had these symptoms?", "چه مدت است این علائم را دارید؟", listOf("این دارو چه قیمتی دارد؟", "مطب کی باز می‌شود؟", "کدام داروخانه نزدیک‌تر است؟"), "سوال استاندارد پزشک هنگام معاینه."),
                    AudioChoice("Get plenty of rest and avoid cold drinks.", "به اندازه کافی استراحت کن و از نوشیدنی سرد پرهیز کن.", listOf("هر روز بدو و آب یخ بخور.", "نیازی به استراحت نیست.", "بیماری تمام شده."), "avoid = پرهیز کردن."),
                    AudioChoice("Regular sleep is essential for your immune system.", "خواب منظم برای سیستم ایمنی بدن ضروری است.", listOf("کم‌خوابی مفید است.", "فقط دارو مهم است.", "ورزش ضروری نیست."), "immune system = سیستم ایمنی.")
                ),
                writingDrills = listOf(
                    WritingDrill("باید بیشتر استراحت کنی", "You should rest more", listOf("You should rest more", "You should get more rest"), "should + rest", "بدون to."),
                    WritingDrill("سردرد بدی دارم", "I have a bad headache", listOf("I have a bad headache", "I've got a bad headache"), "a headache", "headache با a می‌آید.")
                ),
                speakDrills = listOf(
                    SpeakDrill("I'd like to make an appointment for tomorrow morning", "می‌خواهم برای فردا صبح نوبت بگیرم", "تلفن زدن به کلینیک یا مطب."),
                    SpeakDrill("Take care of yourself and get well soon", "مراقب خودت باش و زود خوب شو", "جمله صمیمی برای عیادت.")
                )
            ).build(),

            // UNIT 20
            CefrUnitBlueprint(
                id = "en_a2_u10", number = 20,
                titleFa = "آینده (going to / will) و جمع‌بندی A2",
                subtitleFa = "پایان سطح A2: برنامه‌ریزی آینده، پیش‌بینی، وعده و ورود به سطح متوسط B1",
                grammarGuideFa = "تفاوت کلیدی آینده در A2: از be going to برای برنامه‌ها و قصدهای از پیش تصمیم‌گرفته (I'm going to study abroad) و از will برای تصمیم‌های ناگهانی همین لحظه، قول دادن و پیش‌بینی (I'll help you!) استفاده می‌کنیم.",
                timedTitleFa = "آزمون نهایی سطح A2: دروازه ورود به B1",
                timedSeconds = 95,
                lessonTitles = listOf("برنامه با going to" to "قصد و برنامه‌ریزی", "قول و پیش‌بینی با will" to "تصمیم لحظه‌ای", "مقایسه will و going to" to "انتخاب دقیق آینده", "دعوت و قرارهای آینده" to "مکالمه برنامه‌ریزی", "جمع‌بندی جامع A2" to "جشن پایان مقدماتی"),
                vocabSetA = listOf("Plan" to "برنامه", "Promise" to "قول دادن", "Probably" to "احتمالاً", "Definitely" to "قطعاً"),
                vocabSetB = listOf("Goal" to "هدف", "Invite" to "دعوت کردن", "Celebrate" to "جشن گرفتن", "Succeed" to "موفق شدن"),
                grammarDrills = listOf(
                    GrammarDrill("We ___ going to move to a bigger office next month.", "ماه آینده قصد داریم به دفتر بزرگ‌تری نقل مکان کنیم.", "are", listOf("will", "do", "is"), "ساختار be going to برای برنامه قطعی."),
                    GrammarDrill("That bag looks heavy. I ___ carry it for you!", "آن کیف سنگین به نظر می‌رسد. الان برایت می‌برمش!", "will", listOf("am going", "going to", "did"), "برای کمک ناگهانی و تصمیم همان لحظه همیشه will ('ll) می‌آوریم."),
                    GrammarDrill("I think it ___ be a great year.", "فکر می‌کنم سال فوق‌العاده‌ای خواهد بود.", "will", listOf("is going", "does", "was"), "بعد از I think / I hope برای پیش‌بینی معمولاً will می‌آید."),
                    GrammarDrill("She ___ going to start learning German too.", "او قرار است آلمانی را هم شروع کند.", "is", listOf("will", "are", "does"), "She is going to + فعل ساده.")
                ),
                sentenceBuilds = listOf(
                    SentenceBuild("تابستان آینده چه کار خواهی کرد؟", listOf("What", "are", "you", "going", "to", "do", "next", "summer?"), listOf("will", "doing"), "پرسش درباره برنامه‌های آینده."),
                    SentenceBuild("قول می‌دهم به موقع برسم", listOf("I", "promise", "I", "will", "arrive", "on", "time"), listOf("arriving", "am"), "برای قول دادن از will استفاده می‌کنیم."),
                    SentenceBuild("فردا احتمالاً باران خواهد بارید", listOf("It", "will", "probably", "rain", "tomorrow"), listOf("raining", "rains"), "قید probably بعد از will قرار می‌گیرد."),
                    SentenceBuild("او دیگر دیر نخواهد کرد", listOf("He", "won't", "be", "late", "again"), listOf("willn't", "isn't"), "مخفف will not برابر با won't است.")
                ),
                audioChoices = listOf(
                    AudioChoice("Are you going to join us for dinner tonight?", "آیا امشب برای شام به ما ملحق می‌شوی؟", listOf("دیشب شام چه خوردی؟", "رستوران کجاست؟", "شام آماده نیست."), "join us = به ما پیوستن."),
                    AudioChoice("Don't worry, I'll send you the notes right away.", "نگران نباش، همین الان جزوه‌ها را برایت می‌فرستم.", listOf("جزوه را دیروز فرستادم.", "نمی‌توانم بفرستم.", "جزوه‌ای ندارم."), "right away = بلافاصله."),
                    AudioChoice("You've mastered A2! Ready for independent B1?", "سطح A2 را فتح کردی! آماده سطح مستقل B1 هستی؟", listOf("باید دوباره A1 را بخوانی.", "درس تمام نشده.", "آزمون لغو شد."), "با پایان یونیت ۲۰، گام بزرگ ورود به سطح متوسط B1 را برداشتید!")
                ),
                writingDrills = listOf(
                    WritingDrill("فردا به تو زنگ می‌زنم", "I will call you tomorrow", listOf("I will call you tomorrow", "I'll call you tomorrow"), "will / 'll + call", "وعده در آینده."),
                    WritingDrill("قصد دارم هر روز تمرین کنم", "I am going to practice every day", listOf("I am going to practice every day", "I'm going to practice every day", "I am going to practise every day"), "am going to + فعل ساده", "برنامه قطعی شخصی.")
                ),
                speakDrills = listOf(
                    SpeakDrill("Next year I am going to speak English fluently", "سال آینده قرار است روان انگلیسی صحبت کنم", "بیان هدف انگیزشی با going to."),
                    SpeakDrill("I'll definitely keep my daily streak alive", "قطعاً استریک روزانه‌ام را زنده نگه می‌دارم", "definitely = قطعاً و بی‌تردید.")
                )
            ).build()
        )
    )
}
