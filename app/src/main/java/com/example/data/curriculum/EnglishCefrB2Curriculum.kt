package com.example.data.curriculum

import com.example.data.model.CourseLevel
import com.example.data.model.CourseSection

/**
 * Complete CEFR Level B2 (Vantage / Upper-Intermediate):
 * 10 Full Units • 60 Lessons • 10 Timed Boss Challenges (240 Progressive 4-Stage Rounds).
 */
object EnglishCefrB2Curriculum {

    fun buildSectionB2(): CourseSection = CourseSection(
        id = "en_sec_b2",
        level = CourseLevel.UPPER_INTERMEDIATE,
        titleFa = "سطح B2: فرامتوسط (Vantage)",
        subtitleFa = "۱۰ یونیت کامل (۶۰ درس) — مجهول، گذشته کامل، نقل‌قول، انگلیسی کاری، پادکست و استادی B2",
        cefrStandardNameFa = "استاندارد جهانی CEFR • سطح B2 (Vantage — تسلط عملی)",
        startPointFa = "مکالمه مستقل و گرامر کامل سطح B1",
        endGoalFa = "درک اخبار و مقالات، ایمیل و مصاحبه کاری، مجهول، گذشته کامل، شرطی ۳ و افعال عبارتی",
        targetVocabFa = "۵۰۰۰+ واژه (تکمیل Oxford 5000)",
        examEquivalentFa = "معادل IELTS 6.0–6.5 | TOEFL 72–94 | Cambridge B2 First (FCE)",
        canDoSkillsFa = listOf(
            "ساختارهای مجهول (Passive) و گذشته کامل (Past Perfect) در اخبار و گزارش",
            "نقل‌قول غیرمستقیم، ایمیل رسمی، مصاحبه شغلی و مذاکره کاری",
            "شرطی نوع سوم، شرطی ترکیبی و تسلط بر Phrasal Verbs و اصطلاحات نیتیو"
        ),
        units = listOf(
            // UNIT 31
            CefrUnitBlueprint(
                id = "en_b2_u1", number = 31,
                titleFa = "ساختار مجهول (Passive Voice) در همه زمان‌ها",
                subtitleFa = "تمرکز بر رویداد: حال، گذشته، آینده، حال کامل و مدال مجهول",
                grammarGuideFa = "فرمول طلایی مجهول در همه زمان‌ها: فعل be در زمان موردنظر + شکل سوم فعل (P.P). مثال: is made (حال) | was built (گذشته) | has been launched (حال کامل) | will be announced (آینده) | must be done (مدال).",
                timedTitleFa = "چالش تایمی یونیت ۳۱: استاد مجهول",
                lessonTitles = listOf("مجهول حال و گذشته" to "is made / was built", "مجهول حال کامل و آینده" to "has been / will be", "مجهول با مدال‌ها" to "can be / should be", "کاربرد مجهول در اخبار" to "گزارش علمی و خبری", "تبدیل معلوم به مجهول" to "مرور یونیت ۳۱"),
                vocabSetA = listOf("Manufactured" to "تولید/ساخته‌شده", "Published" to "منتشرشده", "Approved" to "تأییدشده", "Renovated" to "بازسازی‌شده"),
                vocabSetB = listOf("Discover" to "کشف کردن", "Release" to "عرضه / منتشر کردن", "Inspect" to "بازرسی کردن", "Preserve" to "حفظ و نگهداری کردن"),
                grammarDrills = listOf(
                    GrammarDrill("This historic bridge ___ built over 400 years ago.", "این پل تاریخی بیش از ۴۰۰ سال پیش ساخته شد.", "was", listOf("is", "has", "were"), "مجهول گذشته ساده مفرد: was + built."),
                    GrammarDrill("A major software update has ___ released today.", "امروز یک به‌روزرسانی بزرگ نرم‌افزاری منتشر شده است.", "been", listOf("be", "was", "being"), "در مجهول حال کامل حتماً been می‌آید."),
                    GrammarDrill("All applications must ___ submitted before Friday.", "همه درخواست‌ها باید قبل از جمعه ارسال شوند.", "be", listOf("been", "are", "is"), "مجهول با مدال: must be + P.P."),
                    GrammarDrill("The stadium is currently ___ renovated for the finals.", "ورزشگاه در حال حاضر برای فینال در دست بازسازی است.", "being", listOf("been", "be", "was"), "مجهول حال استمراری: is being + P.P.")
                ),
                sentenceBuilds = listOf(
                    SentenceBuild("انگلیسی در سراسر جهان صحبت می‌شود", listOf("English", "is", "spoken", "all", "over", "the", "world"), listOf("speaks", "spoke"), "مجهول حال ساده."),
                    SentenceBuild("نتایج فردا اعلام خواهند شد", listOf("The", "results", "will", "be", "announced", "tomorrow"), listOf("been", "announce"), "مجهول آینده ساده."),
                    SentenceBuild("این ساختمان توسط یک معمار ایرانی طراحی شد", listOf("This", "building", "was", "designed", "by", "an", "Iranian", "architect"), listOf("from", "design"), "برای ذکر انجام‌دهنده در جمله مجهول از by استفاده می‌کنیم."),
                    SentenceBuild("این مشکل باید فوراً حل شود", listOf("This", "issue", "should", "be", "resolved", "immediately"), listOf("been", "resolve"), "should be resolved.")
                ),
                audioChoices = listOf(
                    AudioChoice("The ancient manuscript is being preserved under strict climate control.", "نسخه خطی باستانی تحت کنترل دقیق دما نگهداری می‌شود.", listOf("نسخه خطی فروخته شد.", "نسخه خطی گم شده.", "دما مهم نیست."), "is being preserved = در حال نگهداری است."),
                    AudioChoice("Millions of tons of plastic are recycled every year.", "میلیون‌ها تن پلاستیک هر سال بازیافت می‌شود.", listOf("پلاستیک بازیافت نمی‌شود.", "امسال پلاستیک تولید نشد.", "فقط یک تن بازیافت شد."), "recycle = بازیافت کردن."),
                    AudioChoice("It is widely believed that sleep improves memory.", "به‌طور گسترده باور بر این است که خواب حافظه را تقویت می‌کند.", listOf("کسی به این باور ندارد.", "خواب حافظه را ضعیف می‌کند.", "این خبر تکذیب شد."), "مجهول غیرشخصی (It is believed that...) بسیار آکادمیک و عالی برای رایتینگ B2 است!")
                ),
                writingDrills = listOf(
                    WritingDrill("این کتاب به ده زبان ترجمه شده است", "This book has been translated into ten languages", listOf("This book has been translated into ten languages", "This book has been translated into 10 languages"), "has been translated into...", "حرف اضافه translate برابر با into است."),
                    WritingDrill("قوانین باید رعایت شوند", "The rules must be followed", listOf("The rules must be followed", "Rules must be followed"), "must be followed", "مجهول با مدال.")
                ),
                speakDrills = listOf(
                    SpeakDrill("The final decision will be communicated by the end of the week", "تصمیم نهایی تا پایان هفته اطلاع‌رسانی خواهد شد", "لحن بسیار رسمی و اداری با مجهول."),
                    SpeakDrill("This monument was constructed centuries ago and remains intact", "این بنا قرن‌ها پیش ساخته شد و همچنان سالم مانده است", "intact = دست‌نخورده و سالم.")
                )
            ).build(),

            // UNIT 32
            CefrUnitBlueprint(
                id = "en_b2_u2", number = 32,
                titleFa = "گذشته کامل (Past Perfect) و روایت چندلایه",
                subtitleFa = "تقدم زمانی در گذشته با had + P.P و گذشته کامل استمراری",
                grammarGuideFa = "وقتی دو اتفاق در گذشته رخ داده، اتفاقی که «زودتر» افتاده با گذشته کامل (had + P.P) و اتفاق بعدی با گذشته ساده بیان می‌شود: When I arrived, the train had already left. ساختار had been + -ing مدت‌زمان پیش از یک نقطه گذشته را نشان می‌دهد.",
                timedTitleFa = "چالش تایمی یونیت ۳۲: ترتیب زمان‌ها",
                lessonTitles = listOf("گذشته در گذشته" to "had + Past Participle", "عبارت By the time" to "تا زمانی که...", "گذشته کامل استمراری" to "had been working", "روایت معمایی" to "چینش رویدادها", "تثبیت گذشته کامل" to "مرور یونیت ۳۲"),
                vocabSetA = listOf("By the time" to "تا زمانی که", "Prior to" to "پیش ازِ", "Previously" to "پیش‌تر / قبلاً", "Already" to "از پیش"),
                vocabSetB = listOf("Realize" to "متوجه شدن", "Vanish" to "ناپدید شدن", "Attempt" to "تلاش کردن", "Exhausted" to "کاملاً خسته"),
                grammarDrills = listOf(
                    GrammarDrill("When we reached the theater, the play had already ___.", "وقتی به تئاتر رسیدیم، نمایش از قبل شروع شده بود.", "begun", listOf("began", "begin", "beginning"), "begin → began → begun (شکل سوم)."),
                    GrammarDrill("By the time he arrived, everyone ___ gone home.", "تا زمانی که او رسید، همه به خانه رفته بودند.", "had", listOf("has", "was", "have"), "By the time + گذشته ساده ← گذشته کامل (had gone)."),
                    GrammarDrill("She was exhausted because she had been ___ for ten hours.", "از پا افتاده بود چون ده ساعت متوالی کار کرده بود.", "working", listOf("worked", "work", "works"), "had been + -ing دلیل خستگی در گذشته را بیان می‌کند."),
                    GrammarDrill("I realized I had ___ my passport at the hotel.", "متوجه شدم پاسپورتم را در هتل جا گذاشته بودم.", "left", listOf("leave", "leaving", "leaves"), "leave → left → left.")
                ),
                sentenceBuilds = listOf(
                    SentenceBuild("قبل از آن سفر هرگز برف ندیده بودم", listOf("I", "had", "never", "seen", "snow", "before", "that", "trip"), listOf("have", "saw"), "تجربه پیش از یک زمان گذشته."),
                    SentenceBuild("تا زمانی که پلیس رسید، دزد فرار کرده بود", listOf("By", "the", "time", "the", "police", "arrived", "the", "thief", "had", "escaped"), listOf("has", "escape"), "اتفاق زودتر: had escaped."),
                    SentenceBuild("چون از قبل مطالعه کرده بود، امتحان را راحت داد", listOf("Because", "she", "had", "prepared", "well", "she", "aced", "the", "exam"), listOf("has", "preparing"), "ace an exam = امتحان را عالی پاس کردن."),
                    SentenceBuild("دو ساعت منتظر بودیم که سرانجام قطار آمد", listOf("We", "had", "been", "waiting", "for", "two", "hours", "when", "the", "train", "finally", "came"), listOf("have", "wait"), "گذشته کامل استمراری + گذشته ساده.")
                ),
                audioChoices = listOf(
                    AudioChoice("She recognized him immediately even though they hadn't met for a decade.", "بلافاصله او را شناخت با وجود اینکه یک دهه همدیگر را ندیده بودند.", listOf("او را اصلاً نشناخت.", "دیروز همدیگر را دیده بودند.", "او برادرش بود."), "even though = با وجود اینکه."),
                    AudioChoice("Before moving to Berlin, he had already mastered German.", "قبل از نقل مکان به برلین، از قبل بر آلمانی مسلط شده بود.", listOf("در برلین آلمانی یاد گرفت.", "آلمانی بلد نیست.", "هنوز به برلین نرفته."), "master = به تسلط کامل رسیدن."),
                    AudioChoice("The streets were wet because it had been raining all night.", "خیابان‌ها خیس بودند چون تمام شب باران باریده بود.", listOf("الان باران می‌بارد.", "خیابان‌ها خشک بودند.", "برف باریده بود."), "نتیجه یک عمل ممتد در گذشته.")
                ),
                writingDrills = listOf(
                    WritingDrill("وقتی رسیدم قطار رفته بود", "When I arrived, the train had left", listOf("When I arrived, the train had left", "When I arrived the train had left", "When I arrived, the train had already left"), "had left", "گذشته کامل."),
                    WritingDrill("او قبلاً هرگز پرواز نکرده بود", "He had never flown before", listOf("He had never flown before", "She had never flown before"), "fly → flew → flown", "had never flown.")
                ),
                speakDrills = listOf(
                    SpeakDrill("By the time I noticed the typo, I had already sent the email", "تا متوجه غلط املایی شدم، ایمیل را از قبل فرستاده بودم", "typo = غلط تایپی."),
                    SpeakDrill("We had been searching for hours before we finally found the hidden trail", "ساعت‌ها گشته بودیم تا بالاخره مسیر مخفی را پیدا کردیم", "روایت جذاب و حرفه‌ای B2.")
                )
            ).build(),

            // UNIT 33
            CefrUnitBlueprint(
                id = "en_b2_u3", number = 33,
                titleFa = "نقل‌قول غیرمستقیم (Reported Speech)",
                subtitleFa = "بازگویی گفتار، پرسش‌ها و توصیه‌ها با تغییر زمان و افعال نقلی",
                grammarGuideFa = "در نقل‌قول غیرمستقیم زمان فعل یک گام به گذشته برمی‌گردد (is → was, will → would, have → had). نکته طلایی: say مستقیم نقل‌قول می‌گیرد اما tell حتماً مفعول می‌خواهد (She told me that...). در نقل سوال، ترتیب جمله به حالت خبری برمی‌گردد!",
                timedTitleFa = "چالش تایمی یونیت ۳۳: گزارشگر دقیق",
                lessonTitles = listOf("تغییر زمان‌ها (Backshift)" to "will → would / can → could", "تفاوت say و tell" to "ساختار صحیح مفعول", "نقل‌قول پرسش‌ها" to "asked if / asked where", "افعال نقلی حرفه‌ای" to "advised, promised, warned", "گزارش یک گفتگو" to "مرور یونیت ۳۳"),
                vocabSetA = listOf("Claim" to "ادعا کردن", "Admit" to "اعتراف کردن", "Warn" to "هشدار دادن", "Remind" to "یادآوری کردن"),
                vocabSetB = listOf("Insist" to "اصرار کردن", "Deny" to "انکار کردن", "Explain" to "توضیح دادن", "Mention" to "اشاره کردن"),
                grammarDrills = listOf(
                    GrammarDrill("He said that he ___ call me the following morning.", "او گفت که صبح روز بعد با من تماس خواهد گرفت.", "would", listOf("will", "can", "shall"), "در نقل‌قول، will به would و tomorrow به the following day تبدیل می‌شود."),
                    GrammarDrill("The manager ___ us that the budget was approved.", "مدیر به ما گفت که بودجه تصویب شده است.", "told", listOf("said", "spoke", "talked"), "وقتی مفعول شخص (us) بلافاصله می‌آید حتماً از told استفاده می‌کنیم."),
                    GrammarDrill("She asked me ___ I had finished the presentation.", "از من پرسید آیا ارائه را تمام کرده بودم.", "whether", listOf("did", "what", "that"), "برای نقل سوال بله/خیر از if یا whether استفاده می‌کنیم."),
                    GrammarDrill("The doctor advised him ___ more water.", "پزشک به او توصیه کرد آب بیشتری بنوشد.", "to drink", listOf("drinking", "drink", "drank"), "advise / tell / ask + شخص + to + فعل ساده.")
                ),
                sentenceBuilds = listOf(
                    SentenceBuild("او پرسید ایستگاه کجاست", listOf("He", "asked", "where", "the", "station", "was"), listOf("was the", "is"), "دقت کنید: where the station was (نه where was the station!)."),
                    SentenceBuild("او به من یادآوری کرد که در را قفل کنم", listOf("She", "reminded", "me", "to", "lock", "the", "door"), listOf("locking", "that"), "remind someone to do something."),
                    SentenceBuild("آن‌ها اعتراف کردند که اشتباه کرده‌اند", listOf("They", "admitted", "that", "they", "had", "made", "a", "mistake"), listOf("make", "admitting"), "admit + that clause (یا admit making)."),
                    SentenceBuild("او قول داد به موقع برسد", listOf("He", "promised", "to", "arrive", "on", "time"), listOf("arriving", "arrived"), "promise + to + فعل ساده.")
                ),
                audioChoices = listOf(
                    AudioChoice("She warned us not to click on suspicious links.", "او به ما هشدار داد روی لینک‌های مشکوک کلیک نکنیم.", listOf("او گفت روی لینک‌ها کلیک کنیم.", "لینک‌ها امن هستند.", "او پیامی نفرستاد."), "warn someone not to do something."),
                    AudioChoice("He denied having leaked any confidential information.", "او افشا کردن هرگونه اطلاعات محرمانه را انکار کرد.", listOf("او اطلاعات را تایید کرد.", "اطلاعات عمومی بود.", "او اعتراف کرد."), "deny + verb-ing (ساختار بسیار شیک B2)."),
                    AudioChoice("My colleague mentioned that the client might visit next week.", "همکارم اشاره کرد که مشتری ممکن است هفته آینده سر بزند.", listOf("مشتری امروز آمد.", "مشتری قرارداد را لغو کرد.", "همکارم مرخصی است."), "might در نقل‌قول بدون تغییر باقی می‌ماند.")
                ),
                writingDrills = listOf(
                    WritingDrill("او به من گفت نگران نباشم", "She told me not to worry", listOf("She told me not to worry", "He told me not to worry"), "told me not to...", "نقل‌قول دستوری منفی."),
                    WritingDrill("او گفت که خسته است", "He said that he was tired", listOf("He said that he was tired", "He said he was tired", "She said that she was tired", "She said she was tired"), "is → was", "تغییر زمان در نقل‌قول.")
                ),
                speakDrills = listOf(
                    SpeakDrill("The interviewer asked me why I was interested in the role", "مصاحبه‌کننده از من پرسید چرا به این نقش علاقه‌مند هستم", "ترتیب خبری: why I was (نه why was I)."),
                    SpeakDrill("They assured us that the issue would be fixed within an hour", "به ما اطمینان دادند که مشکل ظرف یک ساعت برطرف خواهد شد", "assure = اطمینان خاطر دادن.")
                )
            ).build(),

            // UNIT 34
            CefrUnitBlueprint(
                id = "en_b2_u4", number = 34,
                titleFa = "انگلیسی کسب‌وکار و ایمیل رسمی",
                subtitleFa = "مکاتبات حرفه‌ای، درخواست جلسه، پیگیری و لحن مودبانه اداری",
                grammarGuideFa = "در ایمیل رسمی از عبارات استاندارد استفاده کنید: I am writing regarding... (در خصوص...)، Please find attached... (پیوست را ملاحظه فرمایید)، I look forward to hearing from you (نکته: بعد از look forward to همیشه verb-ing می‌آید!).",
                timedTitleFa = "چالش تایمی یونیت ۳۴: مکاتبات بین‌المللی",
                lessonTitles = listOf("شروع و پایان ایمیل" to "Dear / Sincerely / Regards", "پیوست و پیگیری" to "Attached / Follow up", "تغییر زمان جلسه" to "Reschedule & Availability", "گزارش وضعیت پروژه" to "Progress & Deadlines", "نگارش ایمیل کامل" to "مرور یونیت ۳۴"),
                vocabSetA = listOf("Regarding" to "در خصوصِ / درباره", "Attached" to "پیوست‌شده", "Deadline" to "مهلت نهایی", "Feedback" to "بازخورد"),
                vocabSetB = listOf("Reschedule" to "تغییر زمان دادن", "Clarify" to "شفاف‌سازی کردن", "Inquire" to "استعلام / پرس‌وجو کردن", "Appreciate" to "قدردانی کردن"),
                grammarDrills = listOf(
                    GrammarDrill("I look forward to ___ from you soon.", "مشتاقانه منتظر شنیدن پاسخ شما هستم.", "hearing", listOf("hear", "heard", "be hear"), "نکته طلایی آزمون‌ها: to در look forward to حرف اضافه است پس بعدش verb-ing می‌آید!"),
                    GrammarDrill("Please find ___ the updated proposal for your review.", "لطفاً پروپوزال به‌روزرسانی‌شده را به پیوست جهت بررسی ملاحظه فرمایید.", "attached", listOf("attaching", "attach", "attachment"), "Please find attached... استاندارد بین‌المللی ایمیل کاری."),
                    GrammarDrill("I am writing to ___ about the status of my application.", "برای استعلام وضعیت درخواستم ایمیل می‌زنم.", "inquire", listOf("ask to", "tell", "say"), "inquire about = استعلام رسمی گرفتن."),
                    GrammarDrill("Would it be possible to ___ our call to Thursday?", "آیا امکان دارد تماسمان را به پنجشنبه موکول کنیم؟", "reschedule", listOf("cancel", "rescheduling", "delaying"), "Would it be possible to...? بسیار مؤدب و حرفه‌ای است.")
                ),
                sentenceBuilds = listOf(
                    SentenceBuild("از پاسخ سریع شما سپاسگزارم", listOf("I", "appreciate", "your", "prompt", "response"), listOf("appreciating", "fastly"), "prompt response = پاسخ سریع و به‌موقع."),
                    SentenceBuild("در صورت نیاز به توضیح بیشتر در خدمتم", listOf("Please", "let", "me", "know", "if", "you", "need", "further", "clarification"), listOf("farther", "to know"), "جمله پایانی بی‌نقص برای هر ایمیل رسمی."),
                    SentenceBuild("برای پیگیری ایمیل قبلی پیام می‌دهم", listOf("I", "am", "writing", "to", "follow", "up", "on", "my", "previous", "email"), listOf("following", "about"), "follow up on = پیگیری کردن."),
                    SentenceBuild("بابت تأخیر در پاسخ عذرخواهی می‌کنم", listOf("I", "apologize", "for", "the", "delayed", "reply"), listOf("sorry", "about"), "apologize for = عذرخواهی رسمی بابت چیزی.")
                ),
                audioChoices = listOf(
                    AudioChoice("Could you confirm your availability for a brief sync tomorrow?", "می‌توانید در دسترس بودن خود را برای یک هماهنگی کوتاه فردا تأیید کنید؟", listOf("جلسه فردا لغو شد.", "فردا تعطیل است.", "ایمیل را نخواندم."), "brief sync = جلسه کوتاه هماهنگی."),
                    AudioChoice("We've met all the key milestones ahead of schedule.", "همه نقاط عطف کلیدی را زودتر از برنامه زمانی محقق کرده‌ایم.", listOf("از برنامه عقب هستیم.", "پروژه متوقف شد.", "زمان کافی نداریم."), "ahead of schedule = جلوتر از برنامه."),
                    AudioChoice("Best regards, and thank you for your continued collaboration.", "با احترام، و سپاس از همکاری مستمر شما.", listOf("دیگر همکاری نمی‌کنیم.", "قرارداد تمام شد.", "لطفا فوری تماس بگیرید."), "collaboration = همکاری مشترک.")
                ),
                writingDrills = listOf(
                    WritingDrill("مشتاق دیدار شما هستم", "I look forward to meeting you", listOf("I look forward to meeting you", "I am looking forward to meeting you"), "to + meeting", "verb-ing را فراموش نکنید."),
                    WritingDrill("فایل در پیوست است", "The file is attached", listOf("The file is attached", "Please find the file attached", "I have attached the file"), "attached", "فایل پیوست‌شده.")
                ),
                speakDrills = listOf(
                    SpeakDrill("Thank you for taking the time to review our proposal", "ممنون که برای بررسی پیشنهاد ما وقت گذاشتید", "آغاز بسیار حرفه‌ای برای جلسات."),
                    SpeakDrill("Just to clarify, are we aiming for a Friday release?", "صرفاً برای شفاف‌سازی، آیا هدفمان انتشار در روز جمعه است؟", "Just to clarify = صرفاً جهت اطمینان و شفاف‌سازی.")
                )
            ).build(),

            // UNIT 35
            CefrUnitBlueprint(
                id = "en_b2_u5", number = 35,
                titleFa = "مصاحبه شغلی، رزومه و مذاکره",
                subtitleFa = "معرفی مهارت‌ها، پاسخ به سوالات چالشی مصاحبه و روش STAR",
                grammarGuideFa = "در مصاحبه کاری بین‌المللی به جای جملات کلی از افعال عمل‌گرا (spearheaded, streamlined, collaborated, resolved) و ساختار STAR (موقعیت، وظیفه، اقدام، نتیجه) برای بیان دستاوردهای عددی استفاده کنید.",
                timedTitleFa = "چالش تایمی یونیت ۳۵: موفقیت در مصاحبه",
                lessonTitles = listOf("معرفی حرفه‌ای خود" to "Tell me about yourself", "نقاط قوت و دستاوردها" to "Strengths & Impact", "کار تیمی و حل بحران" to "روش STAR در مصاحبه", "مذاکره حقوق و مزایا" to "Compensation & Growth", "شبیه‌سازی مصاحبه" to "مرور یونیت ۳۵"),
                vocabSetA = listOf("Strengths" to "نقاط قوت", "Qualification" to "صلاحیت / مدرک", "Collaborate" to "همکاری تیمی کردن", "Initiative" to "ابتکار عمل"),
                vocabSetB = listOf("Negotiate" to "مذاکره کردن", "Salary" to "حقوق ماهانه", "Leadership" to "رهبری تیم", "Adaptable" to "انعطاف‌پذیر / سازگار"),
                grammarDrills = listOf(
                    GrammarDrill("I ___ in fast-paced, collaborative environments.", "من در محیط‌های پویا و تیمی شکوفا می‌شوم.", "thrive", listOf("thriving", "am thrive", "thrived to"), "thrive = رشد و درخشش در یک محیط."),
                    GrammarDrill("In my previous role, I was responsible ___ leading a team of six.", "در نقش قبلی‌ام، مسئول هدایت یک تیم شش‌نفره بودم.", "for", listOf("of", "to", "about"), "responsible for + verb-ing (حرف اضافه ثابت!)."),
                    GrammarDrill("We managed to ___ onboarding time by thirty percent.", "توانستیم زمان آشناسازی را سی درصد کاهش دهیم.", "reduce", listOf("reducing", "reduced", "reduction"), "manage to + فعل ساده = موفق شدن به انجام کار دشوار."),
                    GrammarDrill("What ___ you to apply for this specific position?", "چه چیزی انگیزه داد برای این موقعیت خاص اقدام کنید؟", "motivated", listOf("motivating", "motivate", "did motivated"), "پرسش مستقیم فاعل بدون did.")
                ),
                sentenceBuilds = listOf(
                    SentenceBuild("بزرگ‌ترین نقطه قوت من حل مسئله است", listOf("My", "greatest", "strength", "is", "problem", "solving"), listOf("strong", "are"), "پاسخ استاندارد سوال نقاط قوت."),
                    SentenceBuild("عاشق یادگیری فناوری‌های جدید هستم", listOf("I", "am", "passionate", "about", "learning", "new", "technologies"), listOf("for", "learn"), "passionate about + verb-ing."),
                    SentenceBuild("پنج سال سابقه در توسعه نرم‌افزار دارم", listOf("I", "have", "five", "years", "of", "experience", "in", "software", "development"), listOf("experiences", "at"), "experience به معنی سابقه کار غیرقابل‌شمارش است!"),
                    SentenceBuild("آیا فرصت رشد شغلی در این تیم هست؟", listOf("Are", "there", "opportunities", "for", "career", "growth", "in", "this", "team?"), listOf("Is", "growing"), "سوال هوشمندانه برای پرسیدن از مصاحبه‌کننده.")
                ),
                audioChoices = listOf(
                    AudioChoice("Could you walk me through a challenging project you delivered?", "می‌توانید مرا با یک پروژه چالشی که به سرانجام رساندید همراه کنید؟", listOf("چرا از شرکت قبلی رفتید؟", "ساعت کاری شما چیست؟", "رزومه ندارید؟"), "walk someone through = گام‌به‌گام توضیح دادن."),
                    AudioChoice("Based on my experience, I am looking for a competitive package.", "بر اساس سابقه‌ام، به دنبال بسته حقوقی رقابتی هستم.", listOf("حقوق برایم مهم نیست.", "کار تمام‌وقت نمی‌خواهم.", "پیشنهاد را رد کردم."), "competitive package = حقوق و مزایای منصفانه و در سطح بازار."),
                    AudioChoice("I take full ownership of my deliverables from start to finish.", "مسئولیت کامل خروجی‌های کارم را از آغاز تا پایان می‌پذیرم.", listOf("کار را به دیگران می‌سپارم.", "پروژه را نیمه‌کاره می‌گذارم.", "با تیم کار نمی‌کنم."), "take ownership = مسئولیت‌پذیری کامل.")
                ),
                writingDrills = listOf(
                    WritingDrill("من مسئول طراحی محصول بودم", "I was responsible for product design", listOf("I was responsible for product design", "I was responsible for designing the product"), "responsible for", "سابقه کاری."),
                    WritingDrill("من سریع یاد می‌گیرم", "I am a fast learner", listOf("I am a fast learner", "I'm a fast learner", "I am a quick learner", "I'm a quick learner"), "fast/quick learner", "توصیف مثبت در مصاحبه.")
                ),
                speakDrills = listOf(
                    SpeakDrill("What excites me most about this company is its impact on global learners", "چیزی که بیش از همه درباره این شرکت هیجان‌زده‌ام می‌کند، تأثیرش بر یادگیرندگان جهان است", "پاسخ درخشان به سوال «چرا ما؟»."),
                    SpeakDrill("I always welcome constructive feedback to keep growing", "همیشه از بازخورد سازنده برای ادامه رشد استقبال می‌کنم", "constructive feedback = بازخورد سازنده.")
                )
            ).build(),

            // UNIT 36
            CefrUnitBlueprint(
                id = "en_b2_u6", number = 36,
                titleFa = "شرطی نوع ۳، شرطی ترکیبی و حسرت‌ها",
                subtitleFa = "بازنگری گذشته: If + had + P.P, would have + P.P و ساختارهای If only / I wish",
                grammarGuideFa = "شرطی نوع سوم فقط درباره گذشته غیرقابل تغییر است: If I had known, I would have helped. شرطی ترکیبی (Mixed) علت گذشته را به نتیجه امروز وصل می‌کند: If I had slept earlier, I wouldn't be tired NOW! برای حسرت گذشته: I wish / If only + had + P.P.",
                timedTitleFa = "چالش تایمی یونیت ۳۶: کاش‌های گذشته",
                lessonTitles = listOf("شرطی نوع سوم" to "If + had + P.P, would have + P.P", "حسرت گذشته (I wish)" to "I wish I had...", "شرطی ترکیبی (Mixed)" to "علت گذشته ← نتیجه الان", "would have / could have" to "تفاوت مدال‌های گذشته", "آزمون کامل شرطی‌ها" to "مرور یونیت ۳۶"),
                vocabSetA = listOf("Regret" to "پشیمانی / افسوس", "If only" to "ای کاش (تأکیدی)", "Oversleep" to "خواب ماندن", "Hindsight" to "آگاهی پس از وقوع"),
                vocabSetB = listOf("Prevent" to "جلوگیری کردن", "Avoid" to "پرهیز کردن", "Outcome" to "نتیجه / سرانجام", "Alternative" to "جایگزین"),
                grammarDrills = listOf(
                    GrammarDrill("If I had studied harder, I would ___ passed with distinction.", "اگر سخت‌تر درس خوانده بودم، با نمره عالی قبول می‌شدم.", "have", listOf("had", "has", "be"), "ساختار ثابت شرطی ۳: would have + P.P."),
                    GrammarDrill("If she ___ left five minutes earlier, she wouldn't have missed the bus.", "اگر پنج دقیقه زودتر راه افتاده بود، اتوبوس را از دست نمی‌داد.", "had", listOf("has", "would", "did"), "بخش شرط در شرطی ۳ همیشه had + P.P می‌گیرد."),
                    GrammarDrill("I wish I ___ taken that scholarship opportunity last year.", "ای کاش سال گذشته آن فرصت بورسیه را گرفته بودم.", "had", listOf("have", "would", "did"), "برای پشیمانی از گذشته: I wish + had + P.P."),
                    GrammarDrill("If we had invested in 2015, we would ___ wealthy today!", "اگر در ۲۰۱۵ سرمایه‌گذاری کرده بودیم، امروز ثروتمند بودیم!", "be", listOf("have been", "were", "are"), "شرطی ترکیبی! چون قید today (امروز) آمده، would be می‌آید.")
                ),
                sentenceBuilds = listOf(
                    SentenceBuild("اگر به من گفته بودی، کمکت می‌کردم", listOf("If", "you", "had", "told", "me", "I", "would", "have", "helped", "you"), listOf("tell", "will"), "شرطی نوع ۳ کامل."),
                    SentenceBuild("ای کاش به نصیحتش گوش داده بودم", listOf("If", "only", "I", "had", "listened", "to", "his", "advice"), listOf("listen", "have"), "If only لحن عاطفی قوی‌تری از I wish دارد."),
                    SentenceBuild("اگر نقشه را چک کرده بودیم گم نمی‌شدیم", listOf("If", "we", "had", "checked", "the", "map", "we", "wouldn't", "have", "gotten", "lost"), listOf("check", "didn't"), "منفی شرطی ۳: wouldn't have + P.P."),
                    SentenceBuild("نباید آن‌قدر دیر می‌خوابیدی", listOf("You", "shouldn't", "have", "stayed", "up", "so", "late"), listOf("mustn't", "stay"), "shouldn't have + P.P برای انتقاد/حسرت از کار گذشته.")
                ),
                audioChoices = listOf(
                    AudioChoice("We could have won the match if we hadn't made that final error.", "اگر آن اشتباه آخر را نکرده بودیم، می‌توانستیم بازی را ببریم.", listOf("ما بازی را بردیم.", "هیچ اشتباهی نکردیم.", "بازی هنوز شروع نشده."), "could have + P.P = امکان داشت در گذشته اتفاق بیفتد."),
                    AudioChoice("In hindsight, I should have backed up my laptop before the trip.", "الان که برمی‌گردم نگاه می‌کنم، باید قبل از سفر از لپ‌تاپم بکاپ می‌گرفتم.", listOf("قبل از سفر بکاپ گرفتم.", "لپ‌تاپم سالم است.", "سفری نرفتم."), "in hindsight = با نگاهی به گذشته."),
                    AudioChoice("If he hadn't moved to Toronto, he wouldn't be working there now.", "اگر به تورنتو نرفته بود، الان آنجا کار نمی‌کرد.", listOf("او الان در تورنتو نیست.", "او سال آینده می‌رود.", "او کارش را ترک کرد."), "شرطی ترکیبی (گذشته ← حال).")
                ),
                writingDrills = listOf(
                    WritingDrill("اگر می‌دانستم، می‌آمدم", "If I had known, I would have come", listOf("If I had known, I would have come", "If I had known I would have come", "If I'd known, I would have come"), "had known + would have come", "شکل سوم come همان come است."),
                    WritingDrill("ای کاش بیشتر تمرین کرده بودم", "I wish I had practiced more", listOf("I wish I had practiced more", "I wish I had practised more", "If only I had practiced more"), "I wish I had...", "حسرت گذشته.")
                ),
                speakDrills = listOf(
                    SpeakDrill("If I hadn't taken that leap of faith, I wouldn't be where I am today", "اگر آن گام جسورانه را برنداشته بودم، امروز اینجا نبودم", "leap of faith = تصمیم شجاعانه با اعتماد به مسیر."),
                    SpeakDrill("I wish I had started learning English years earlier", "ای کاش سال‌ها زودتر یادگیری انگلیسی را شروع کرده بودم", "حسرت رایج زبان‌آموزان!")
                )
            ).build(),

            // UNIT 37
            CefrUnitBlueprint(
                id = "en_b2_u7", number = 37,
                titleFa = "افعال عبارتی حیاتی (Phrasal Verbs)",
                subtitleFa = "راز طبیعی صحبت کردن مثل نیتیوها: figure out, put off, come up with, carry on",
                grammarGuideFa = "در انگلیسی واقعی، بومی‌ها به جای افعال کتابی اغلب از افعال عبارتی (فعل + حرف اضافه) استفاده می‌کنند: figure out (کشف/حل کردن)، put off (به تعویق انداختن)، come up with (ایده ساختن)، run out of (تمام کردن موجودی)، turn down (رد کردن پیشنهاد).",
                timedTitleFa = "چالش تایمی یونیت ۳۷: نیتیو واقعی",
                lessonTitles = listOf("کار و حل مسئله" to "figure out / come up with", "زمان و تعویق" to "put off / catch up", "تصمیم و روابط" to "turn down / get along", "موجودی و تداوم" to "run out of / carry on", "کاربرد نیتیو در مکالمه" to "مرور یونیت ۳۷"),
                vocabSetA = listOf("Figure out" to "حل کردن / سردرآوردن", "Put off" to "به تعویق انداختن", "Come up with" to "ایده پردازی کردن", "Run out of" to "تمام کردن موجودی"),
                vocabSetB = listOf("Turn down" to "رد کردن (پیشنهاد)", "Get along with" to "کنار آمدن / صمیمی بودن", "Carry on" to "ادامه دادن", "Look into" to "بررسی و تحقیق کردن"),
                grammarDrills = listOf(
                    GrammarDrill("We need to ___ a creative solution before the deadline.", "باید قبل از ددلاین یک راه‌حل خلاقانه پیدا/طراحی کنیم.", "come up with", listOf("run out of", "put off", "turn down"), "come up with = ایده یا راه‌حل تازه ارائه دادن."),
                    GrammarDrill("Never ___ until tomorrow what you can accomplish today.", "هرگز کاری را که امروز می‌توانی انجام دهی به فردا نینداز.", "put off", listOf("carry on", "figure out", "look up"), "put off = postpone (به تعویق انداختن)."),
                    GrammarDrill("She ___ the job offer because it required too much travel.", "او پیشنهاد شغلی را رد کرد چون سفر کاری زیادی داشت.", "turned down", listOf("turned up", "carried on", "ran out of"), "turn down = رد کردن محترمانه پیشنهاد."),
                    GrammarDrill("Our support team will ___ the issue immediately.", "تیم پشتیبانی ما فوراً موضوع را بررسی خواهد کرد.", "look into", listOf("look after", "put off", "give away"), "look into = investigate (بررسی دقیق کردن).")
                ),
                sentenceBuilds = listOf(
                    SentenceBuild("بالاخره از مشکل سر درآوردیم", listOf("We", "finally", "figured", "out", "the", "problem"), listOf("figuring", "up"), "figure out = کشف راه‌حل."),
                    SentenceBuild("قهوه‌مان تمام شده است", listOf("We", "have", "run", "out", "of", "coffee"), listOf("ran", "off"), "شکل سوم run همان run است: have run out of."),
                    SentenceBuild("با همه همکارانم خیلی خوب کنار می‌آیم", listOf("I", "get", "along", "really", "well", "with", "all", "my", "colleagues"), listOf("on", "to"), "get along with = رابطه خوب داشتن با."),
                    SentenceBuild("تسلیم نشو و به تلاش ادامه بده", listOf("Don't", "give", "up", "and", "carry", "on", "trying"), listOf("out", "off"), "give up (تسلیم شدن) vs carry on (ادامه دادن).")
                ),
                audioChoices = listOf(
                    AudioChoice("Let's grab lunch next week to catch up!", "هفته آینده ناهار بخوریم و از احوال هم باخبر شویم!", listOf("مسابقه دو بگذاریم.", "کارها را لغو کنیم.", "ناهار نمی‌خوریم."), "catch up = گپ زدن بعد از مدت‌ها بی‌خبری."),
                    AudioChoice("I came across an intriguing article while researching.", "هنگام تحقیق به‌طور اتفاقی به یک مقاله جذاب برخوردم.", listOf("مقاله را نوشتم.", "مقاله را پاک کردم.", "مقاله‌ای پیدا نکردم."), "come across = تصادفی برخوردن به چیزی."),
                    AudioChoice("Please bring up that point during tomorrow's briefing.", "لطفاً آن نکته را در جلسه توجیهی فردا مطرح کن.", listOf("آن نکته را فراموش کن.", "جلسه لغو شد.", "بسته را بیاور."), "bring up = مطرح کردن یک موضوع در بحث.")
                ),
                writingDrills = listOf(
                    WritingDrill("هرگز تسلیم نشو", "Never give up", listOf("Never give up", "Don't ever give up", "Do not give up"), "give up", "فعل عبارتی انگیزشی."),
                    WritingDrill("باید آن را حل کنیم", "We need to figure it out", listOf("We need to figure it out", "We have to figure it out", "We must figure it out"), "ضمیر it بین figure و out می‌آید!", "figure it out (نه figure out it!).")
                ),
                speakDrills = listOf(
                    SpeakDrill("Don't worry, we'll figure it out together step by step", "نگران نباش، گام‌به‌گام با هم حلش می‌کنیم", "جمله آرامش‌بخش و فوق‌العاده طبیعی."),
                    SpeakDrill("I'm trying to cut down on sugar and drink more water", "تلاش می‌کنم مصرف شکر را کم کنم و آب بیشتری بنوشم", "cut down on = کم کردن مصرف چیزی.")
                )
            ).build(),

            // UNIT 38
            CefrUnitBlueprint(
                id = "en_b2_u8", number = 38,
                titleFa = "رسانه، مناظره، اصطلاحات و جمع‌بندی B2",
                subtitleFa = "پایان سطح B2: تحلیل خبر، تفکر انتقادی، اصطلاحات رایج و ورود به C1",
                grammarGuideFa = "در پایان B2 باید بتوانید مقالات تحلیلی و اخبار را با نگاه نقادانه (media bias, credible source) بخوانید، استدلال خود را با پیوندهای دقیق (although, despite, in addition) بسازید و اصطلاحات نیتیو را طبیعی به کار ببرید.",
                timedTitleFa = "آزمون نهایی سطح B2: ورود به سطح پیشرفته C1",
                timedSeconds = 95,
                lessonTitles = listOf("رسانه و سواد خبری" to "Fact vs Opinion / Bias", "پیوندهای تضاد" to "Although vs Despite", "اصطلاحات طلایی B2" to "Break the ice / Hit the nail", "مناظره و دفاع از نظر" to "ساختار استدلال", "جمع‌بندی جامع B2" to "جشن پایان فرامتوسط"),
                vocabSetA = listOf("Credible" to "معتبر / موثق", "Bias" to "سوگیری / جانبداری", "Controversial" to "جنجالی / بحث‌برانگیز", "Headline" to "تیتر خبر"),
                vocabSetB = listOf("Break the ice" to "سر صحبت را باز کردن", "Hit the nail on the head" to "دقیقاً به هدف زدن", "Once in a blue moon" to "به‌ندرت / سالی یک بار", "Bite the bullet" to "دل به دریا زدن در کار سخت"),
                grammarDrills = listOf(
                    GrammarDrill("___ the heavy rain, the outdoor festival continued.", "با وجود باران شدید، جشنواره فضای باز ادامه یافت.", "Despite", listOf("Although", "Even though", "However"), "بعد از Despite اسم (the heavy rain) می‌آید، نه جمله کامل!"),
                    GrammarDrill("___ the article went viral, its source was not verified.", "اگرچه مقاله وایرال شد، منبع آن تأیید نشده بود.", "Although", listOf("Despite", "In spite of", "Because of"), "بعد از Although همیشه جمله کامل (فاعل + فعل) می‌آید."),
                    GrammarDrill("Always double-check whether a news outlet is ___.", "همیشه دوباره بررسی کن آیا یک رسانه خبری معتبر است یا نه.", "credible", listOf("credibly", "credit", "create"), "credible / reliable = معتبر و قابل استناد."),
                    GrammarDrill("You really hit the ___ on the head with that observation.", "با آن مشاهده دقیقاً زدی به هدف!", "nail", listOf("hammer", "pin", "wall"), "اصطلاح ثابت: hit the nail on the head.")
                ),
                sentenceBuilds = listOf(
                    SentenceBuild("بیایید با یک بازی کوتاه یخ جمع را آب کنیم", listOf("Let's", "play", "a", "quick", "game", "to", "break", "the", "ice"), listOf("melt", "cold"), "break the ice = شکستن فضای سرد اولیه."),
                    SentenceBuild("او به‌ندرت فست‌فود می‌خورد", listOf("He", "eats", "fast", "food", "once", "in", "a", "blue", "moon"), listOf("red", "sun"), "once in a blue moon = به‌ندرتِ بسیار."),
                    SentenceBuild("با وجود چالش‌ها، تیم موفق شد", listOf("In", "spite", "of", "the", "challenges", "the", "team", "succeeded"), listOf("Although", "Despite of"), "In spite of = Despite (هرگز Despite of نگویید!)."),
                    SentenceBuild("شواهد به‌وضوح از این نظریه حمایت می‌کند", listOf("The", "evidence", "clearly", "supports", "this", "theory"), listOf("evidences", "support"), "evidence غیرقابل‌شمارش و مفرد است!")
                ),
                audioChoices = listOf(
                    AudioChoice("Readers should distinguish between objective reporting and personal commentary.", "خوانندگان باید میان گزارش بی‌طرفانه و تفسیر شخصی تمایز قائل شوند.", listOf("همه اخبار شخصی هستند.", "گزارش خبری لازم نیست.", "تفسیر مهم‌تر از واقعیت است."), "objective = بی‌طرفانه و مبتنی بر واقعیت."),
                    AudioChoice("I had to bite the bullet and finally tackle my taxes.", "مجبور شدم دل به دریا بزنم و بالاخره سراغ کارهای مالیاتی بروم.", listOf("مالیات را لغو کردم.", "کار آسانی بود.", "کار را به تعویق انداختم."), "bite the bullet = انجام دادن کار سخت و ناگزیر با شجاعت."),
                    AudioChoice("Outstanding! You've conquered Upper-Intermediate B2!", "فوق‌العاده! سطح فرامتوسط B2 را فتح کردی!", listOf("باید از A1 شروع کنی.", "هنوز به B2 نرسیدی.", "آزمون لغو شد."), "شما اکنون به سطح معادل آیلتس ۶.۵ رسیده‌اید و آماده ورود به C1 هستید!")
                ),
                writingDrills = listOf(
                    WritingDrill("با وجود خستگی، ادامه دادم", "Despite being tired, I kept going", listOf("Despite being tired, I kept going", "Despite my tiredness, I kept going", "Although I was tired, I kept going"), "Despite + verb-ing یا اسم", "ساختار دقیق B2."),
                    WritingDrill("دقیقاً به هدف زدی", "You hit the nail on the head", listOf("You hit the nail on the head", "You really hit the nail on the head"), "اصطلاح نیتیو", "hit the nail on the head.")
                ),
                speakDrills = listOf(
                    SpeakDrill("Although the debate is controversial, both sides raise valid points", "اگرچه بحث جنجالی است، هر دو طرف نکات معتبری مطرح می‌کنند", "valid points = استدلال‌های منطقی و معتبر."),
                    SpeakDrill("Readers should always verify claims from multiple credible sources", "خوانندگان باید همیشه ادعاها را از چند منبع معتبر راستی‌آزمایی کنند", "تفکر نقادانه در تحلیل خبر.")
                )
            ).build(),

            // UNIT 39
            CefrUnitBlueprint(
                id = "en_b2_u9", number = 39,
                titleFa = "پادکست، سخنرانی و خلاصه‌نویسی (Discourse & Cohesion)",
                subtitleFa = "درک گفتار طولانی، نشانگرهای گفتمان، جمع‌بندی و بیان ساختارمند دیدگاه",
                grammarGuideFa = "در شنیدن پادکست‌ها، سخنرانی‌های TED و جلسات بین‌المللی، نشانگرهای گفتمان (Discourse Markers) مثل Meanwhile، Furthermore، To sum up و On the other hand مثل تابلوهای راهنما مسیر استدلال گوینده را نشان می‌دهند.",
                timedTitleFa = "چالش تایمی یونیت ۳۹: شنونده حرفه‌ای",
                lessonTitles = listOf("نشانگرهای گفتمان" to "Meanwhile / Moreover / Ultimately", "خلاصه‌سازی پیام اصلی" to "Takeaways & Key Points", "ساختار سخنرانی کوتاه" to "مقدمه، بدنه، نتیجه‌گیری", "پاسخ به پرسش مخاطب" to "Clarifying & Elaborating", "کاربرد در پادکست" to "درک شنیداری پیوسته", "تسلط یونیت ۳۹" to "آزمون استادی یونیت ۳۹"),
                vocabSetA = listOf("Takeaway" to "نکته کلیدی / برداشت اصلی", "Elaborate" to "با جزئیات بیشتر توضیح دادن", "Summarize" to "خلاصه کردن", "Perspective" to "زاویه دید"),
                vocabSetB = listOf("Meanwhile" to "در این میان / هم‌زمان", "Moreover" to "علاوه بر این", "Ultimately" to "در نهایت / سرانجام", "Insight" to "بینش و درک عمیق"),
                grammarDrills = listOf(
                    GrammarDrill("Could you ___ a bit more on how the new workflow operates?", "می‌توانید کمی بیشتر درباره نحوه کارکرد فرآیند جدید توضیح دهید؟", "elaborate", listOf("summarize", "interrupt", "skip"), "elaborate on = با جزئیات بیشتر شرح دادن."),
                    GrammarDrill("The proposal cuts costs; ___, it improves delivery speed.", "این پیشنهاد هزینه‌ها را کم می‌کند؛ علاوه بر این، سرعت تحویل را بالا می‌برد.", "moreover", listOf("however", "instead", "otherwise"), "moreover دو نکته هم‌جهت و تقویتی را به هم وصل می‌کند."),
                    GrammarDrill("___, the success of any habit comes down to daily consistency.", "در نهایت، موفقیت هر عادتی به تداوم روزانه بستگی دارد.", "Ultimately", listOf("Suddenly", "Hardly", "Rarely"), "Ultimately = در تحلیل نهایی / سرانجام."),
                    GrammarDrill("Let me briefly ___ the three main takeaways from today's talk.", "اجازه دهید سه نکته کلیدی سخنرانی امروز را کوتاه خلاصه کنم.", "summarize", listOf("elaborating", "summary", "summarized"), "after let me + فعل ساده (summarize).")
                ),
                sentenceBuilds = listOf(
                    SentenceBuild("نکته کلیدی این پادکست بسیار کاربردی بود", listOf("The", "main", "takeaway", "from", "this", "podcast", "was", "very", "practical"), listOf("takes", "were"), "main takeaway = مهم‌ترین برداشت عملی."),
                    SentenceBuild("از سوی دیگر، باید بودجه را هم در نظر بگیریم", listOf("On", "the", "other", "hand", "we", "must", "consider", "the", "budget"), listOf("another", "considering"), "On the other hand برای آوردن دیدگاه مقابل."),
                    SentenceBuild("در این میان، تیم طراحی نسخه جدید را آماده کرد", listOf("Meanwhile", "the", "design", "team", "prepared", "the", "new", "version"), listOf("Moreover", "prepares"), "Meanwhile = در همین حین."),
                    SentenceBuild("سخنرانی او بینش ارزشمندی به ما داد", listOf("Her", "talk", "gave", "us", "valuable", "insight"), listOf("insights to", "giving"), "valuable insight = بینش و نگاه عمیق و ارزشمند.")
                ),
                audioChoices = listOf(
                    AudioChoice("To wrap up, small daily improvements compound into remarkable results.", "برای جمع‌بندی، پیشرفت‌های کوچک روزانه در طول زمان به نتایج شگفت‌انگیزی تبدیل می‌شوند.", listOf("پیشرفت روزانه بی‌فایده است.", "سخنرانی هنوز شروع نشده.", "نتایج سریع از بین می‌روند."), "To wrap up = برای جمع‌بندی نهایی."),
                    AudioChoice("That's a fair point; however, let's also examine the long-term impact.", "نکته منصفانه‌ای است؛ اما بیایید تأثیر بلندمدت را هم بررسی کنیم.", listOf("این نکته کاملاً اشتباه است.", "تأثیر بلندمدت مهم نیست.", "بحث تمام شد."), "That's a fair point = پذیرش محترمانه نظر طرف مقابل."),
                    AudioChoice("Listening to authentic podcasts trains your ear for natural rhythm and intonation.", "گوش دادن به پادکست‌های اصیل گوش تو را برای ریتم و آهنگ طبیعی زبان تربیت می‌کند.", listOf("پادکست برای زبان‌آموز مفید نیست.", "تلفظ اهمیتی ندارد.", "ریتم زبان مصنوعی است."), "intonation = آهنگ و افت‌وخیز طبیعی صدا.")
                ),
                writingDrills = listOf(
                    WritingDrill("لطفاً بیشتر توضیح دهید", "Could you elaborate on that", listOf("Could you elaborate on that", "Can you elaborate on that", "Please elaborate on that"), "elaborate on...", "درخواست توضیح تکمیلی در جلسه."),
                    WritingDrill("در نهایت، کیفیت مهم‌تر است", "Ultimately, quality matters more", listOf("Ultimately, quality matters more", "Ultimately quality matters more"), "Ultimately", "قید جمع‌بندی قدرتمند.")
                ),
                speakDrills = listOf(
                    SpeakDrill("To sum up, clear structure makes any presentation effortless to follow", "در جمع‌بندی، ساختار روشن باعث می‌شود دنبال کردن هر ارائه‌ای آسان شود", "ساختار طلایی برای پایان ارائه."),
                    SpeakDrill("From my perspective, active listening is just as vital as speaking", "از دیدگاه من، شنیدن فعال به اندازه صحبت کردن حیاتی است", "From my perspective = از نگاه من.")
                )
            ).build(),

            // UNIT 40
            CefrUnitBlueprint(
                id = "en_b2_u10", number = 40,
                titleFa = "جمع‌بندی جامع و آزمون استادی سطح B2",
                subtitleFa = "تلفیق همه مهارت‌های B2: آمادگی کامل برای IELTS 6.5 و ورود به سطح پیشرفته C1",
                grammarGuideFa = "در این یونیت پایانی سطح B2، تمام ستون‌های فرامتوسط را در موقعیت‌های واقعی ترکیب می‌کنید: مجهول پیشرفته، گذشته کامل، نقل‌قول، شرطی‌های سوم و ترکیبی، انگلیسی کاری و Phrasal Verbs. با تکمیل ۴ مرحله این یونیت به استادی واقعی B2 می‌رسید!",
                timedTitleFa = "آزمون استادی سطح B2: دروازه ورود به C1",
                timedSeconds = 100,
                lessonTitles = listOf("مرور ساختارهای کلیدی" to "Passive & Past Perfect", "مرور شرطی و نقل‌قول" to "Conditionals & Reported Speech", "شنیداری سطح IELTS 6.5" to "درک مکالمات تخصصی", "تولید متن مستقل B2" to "نوشتار ساختارمند", "مکالمه روان و دفاع از نظر" to "کاربرد واقعی B2", "آزمون استادی B2" to "جشن تسلط فرامتوسط"),
                vocabSetA = listOf("Comprehensive" to "جامع و فراگیر", "Proficient" to "ماهر و مسلط", "Milestone" to "نقطه عطف / گام مهم", "Breakthrough" to "دستاورد و جهش بزرگ"),
                vocabSetB = listOf("Articulate" to "به روشنی بیان کردن", "Sustain" to "حفظ و تداوم بخشیدن", "Evaluate" to "ارزیابی کردن", "Accomplish" to "با موفقیت به انجام رساندن"),
                grammarDrills = listOf(
                    GrammarDrill("By the time the report was published, the flaws had already ___ addressed.", "تا زمانی که گزارش منتشر شد، ایرادها از قبل برطرف شده بودند.", "been", listOf("be", "being", "was"), "ترکیب گذشته کامل + مجهول: had already been addressed!"),
                    GrammarDrill("The director asked whether the updated budget ___ been approved.", "مدیر پرسید آیا بودجه جدید تصویب شده بود.", "had", listOf("has", "was", "did"), "نقل‌قول سوالی + مجهول گذشته کامل."),
                    GrammarDrill("If we hadn't collaborated so effectively, we wouldn't ___ celebrating today.", "اگر این‌قدر مؤثر همکاری نکرده بودیم، امروز در حال جشن گرفتن نبودیم.", "be", listOf("have", "were", "are"), "شرطی ترکیبی (گذشته ← حال استمراری امروز)."),
                    GrammarDrill("Every candidate is expected to ___ their ideas clearly and concisely.", "از هر داوطلب انتظار می‌رود ایده‌هایش را شفاف و موجز بیان کند.", "articulate", listOf("articulating", "articulated", "articulation"), "articulate ideas = بیان روشن و دقیق افکار.")
                ),
                sentenceBuilds = listOf(
                    SentenceBuild("ما به یک نقطه عطف مهم در یادگیری رسیده‌ایم", listOf("We", "have", "reached", "an", "important", "milestone", "in", "learning"), listOf("reach", "a"), "reach a milestone = رسیدن به یک دستاورد کلیدی."),
                    SentenceBuild("با وجود چالش‌های اولیه، نتیجه جامع و دقیق بود", listOf("Despite", "the", "initial", "challenges", "the", "result", "was", "comprehensive"), listOf("Although", "were"), "Despite + عبارت اسمی."),
                    SentenceBuild("تیم باید پیشرفت را به صورت منظم ارزیابی کند", listOf("The", "team", "should", "evaluate", "progress", "regularly"), listOf("evaluating", "regular"), "evaluate progress = ارزیابی روند پیشرفت."),
                    SentenceBuild("تمرین روزانه برای حفظ روانی زبان ضروری است", listOf("Daily", "practice", "is", "essential", "to", "sustain", "fluency"), listOf("sustaining", "fluent"), "sustain fluency = حفظ و تداوم روانی زبان.")
                ),
                audioChoices = listOf(
                    AudioChoice("Reaching B2 means you can handle work, study, and travel independently in English.", "رسیدن به سطح B2 یعنی می‌توانی کار، تحصیل و سفر را به‌طور مستقل به انگلیسی مدیریت کنی.", listOf("در سطح B2 فقط سلام و احوالپرسی می‌دانی.", "نیاز به مترجم همیشگی داری.", "B2 سطح مبتدی است."), "تعریف رسمی شورای اروپا از کاربر مستقل B2."),
                    AudioChoice("Had we not practiced speaking every day, this breakthrough would have taken twice as long.", "اگر هر روز مکالمه تمرین نکرده بودیم، این جهش دو برابر زمان می‌برد.", listOf("تمرین روزانه بی‌تأثیر بود.", "جهشی رخ نداد.", "مکالمه لازم نیست."), "پیش‌نمایشی شیک از ساختارهای C1!"),
                    AudioChoice("Congratulations! You have achieved true B2 mastery across all 10 units!", "تبریک! در هر ۱۰ یونیت سطح B2 به استادی واقعی دست یافتی!", listOf("هنوز در یونیت اول هستی.", "آزمون لغو شد.", "دوره تمام نشده."), "اکنون با اعتمادبه‌نفس کامل آماده فتح سطح پیشرفته C1 هستی!")
                ),
                writingDrills = listOf(
                    WritingDrill("ما به دستاورد بزرگی رسیدیم", "We achieved a major breakthrough", listOf("We achieved a major breakthrough", "We reached a major breakthrough", "We made a major breakthrough"), "major breakthrough", "کالوکیشن دقیق B2."),
                    WritingDrill("من اکنون در انگلیسی مسلط هستم", "I am now proficient in English", listOf("I am now proficient in English", "I'm now proficient in English"), "proficient in...", "حرف اضافه proficient برابر با in است.")
                ),
                speakDrills = listOf(
                    SpeakDrill("Despite all the obstacles, I am proud of reaching true B2 mastery", "با وجود همه موانع، به رسیدن به استادی واقعی سطح B2 افتخار می‌کنم", "تبریک برای تکمیل ۶۰ درس سطح B2!"),
                    SpeakDrill("I can now articulate complex ideas clearly and confidently in English", "اکنون می‌توانم ایده‌های پیچیده را به روشنی و با اعتمادبه‌نفس به انگلیسی بیان کنم", "آماده ورود به سطح پیشرفته C1!")
                )
            ).build()
        )
    )
}
