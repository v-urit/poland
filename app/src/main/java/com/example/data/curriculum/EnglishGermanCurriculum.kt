package com.example.data.curriculum

import com.example.data.model.CourseLevel
import com.example.data.model.CourseSection
import com.example.data.model.Exercise
import com.example.data.model.LanguageCourse
import com.example.data.model.LessonIconType
import com.example.data.model.LessonItem
import com.example.data.model.UnitItem

object EnglishGermanCurriculum {

    fun buildEnglishCourse(): LanguageCourse = LanguageCourse(
        id = "en",
        nameFa = "انگلیسی",
        nativeName = "English",
        flagEmoji = "🇬🇧",
        ttsLanguageTag = "en-US",
        sections = listOf(
            CourseSection(
                id = "en_sec_basic",
                level = CourseLevel.BASIC,
                titleFa = "بخش ۱: مبانی و مکالمه روزمره",
                subtitleFa = "سلام و احوالپرسی، معرفی خود و کافه‌گردی",
                units = listOf(
                    UnitItem(
                        id = "en_u1",
                        number = 1,
                        titleFa = "سلام و آشنایی",
                        subtitleFa = "عبارات پایه‌ای ملاقات و معرفی خود",
                        grammarGuideFa = "در انگلیسی برای معرفی خود از «I am» (مخفف I'm) استفاده می‌کنیم. فعل am همراه با ضمیر I می‌آید.",
                        lessons = listOf(
                            LessonItem(
                                id = "en_u1_l1",
                                unitId = "en_u1",
                                orderIndex = 0,
                                titleFa = "احوالپرسی اول",
                                topicFa = "سلام و تشکر",
                                iconType = LessonIconType.STAR,
                                exercises = listOf(
                                    Exercise.MultipleChoice(
                                        id = "en_u1_l1_q1",
                                        promptFa = "معنی صحیح این عبارت چیست؟",
                                        targetText = "Good morning!",
                                        options = listOf("صبح بخیر!", "شب بخیر!", "خداحافظ!", "متشکرم!"),
                                        correctAnswer = "صبح بخیر!",
                                        grammarTipFa = "Good morning تا قبل از ظهر برای سلام کردن به کار می‌رود."
                                    ),
                                    Exercise.MatchingPairs(
                                        id = "en_u1_l1_q2",
                                        promptFa = "کلمات انگلیسی را به معادل فارسی وصل کنید",
                                        pairs = listOf(
                                            "Hello" to "سلام",
                                            "Thank you" to "ممنونم",
                                            "Please" to "لطفاً",
                                            "Goodbye" to "خداحافظ"
                                        ),
                                        grammarTipFa = "استفاده از Please در انتهای درخواست‌ها جمله را بسیار مودبانه می‌کند."
                                    ),
                                    Exercise.WordBank(
                                        id = "en_u1_l1_q3",
                                        promptFa = "این جمله را به انگلیسی بسازید: «حال شما چطور است؟»",
                                        targetText = "How are you?",
                                        orderedTokens = listOf("How", "are", "you?"),
                                        distractors = listOf("is", "name", "am"),
                                        grammarTipFa = "همراه با ضمیر you همیشه از فعل are استفاده می‌کنیم."
                                    ),
                                    Exercise.Listening(
                                        id = "en_u1_l1_q4",
                                        promptFa = "گوش دهید و گزینه درست را انتخاب کنید",
                                        targetText = "Nice to meet you",
                                        options = listOf("از آشنایی با شما خوشبختم", "اسم من علی است", "صبح بخیر دوست من", "فردا می‌بینمت"),
                                        correctAnswer = "از آشنایی با شما خوشبختم",
                                        grammarTipFa = "عبارت Nice to meet you در اولین برخورد گفته می‌شود."
                                    ),
                                    Exercise.Speaking(
                                        id = "en_u1_l1_q5",
                                        promptFa = "این جمله را با صدای بلند بخوانید",
                                        targetText = "Hello, nice to meet you",
                                        meaningFa = "سلام، از آشنایی با شما خوشبختم",
                                        grammarTipFa = "تاکید صدا روی کلمه Nice و meet طبیعی‌تر است."
                                    )
                                )
                            ),
                            LessonItem(
                                id = "en_u1_l2",
                                unitId = "en_u1",
                                orderIndex = 1,
                                titleFa = "معرفی خود",
                                topicFa = "نام و ملیت",
                                iconType = LessonIconType.CHAT,
                                exercises = listOf(
                                    Exercise.FillBlank(
                                        id = "en_u1_l2_q1",
                                        promptFa = "جای خالی را کامل کنید",
                                        sentenceWithBlank = "My name ___ Sara.",
                                        translationFa = "اسم من سارا است.",
                                        options = listOf("is", "are", "am", "be"),
                                        correctAnswer = "is",
                                        grammarTipFa = "چون My name مفرد (سوم شخص) است از فعل is استفاده می‌کنیم."
                                    ),
                                    Exercise.WordBank(
                                        id = "en_u1_l2_q2",
                                        promptFa = "جمله را بسازید: «من اهل ایران هستم»",
                                        targetText = "I am from Iran",
                                        orderedTokens = listOf("I", "am", "from", "Iran"),
                                        distractors = listOf("in", "is", "you"),
                                        grammarTipFa = "برای بیان اصالت و کشور از حرف اضافه from استفاده می‌شود."
                                    ),
                                    Exercise.TypeTranslation(
                                        id = "en_u1_l2_q3",
                                        promptFa = "به انگلیسی بنویسید: «من دانشجو هستم»",
                                        targetText = "I am a student",
                                        acceptedAnswers = listOf("I am a student", "I'm a student"),
                                        hintFa = "حرف تعریف a را قبل از student فراموش نکنید",
                                        grammarTipFa = "در انگلیسی قبل از شغل‌ها و نقش‌های مفرد از a یا an استفاده می‌کنیم."
                                    ),
                                    Exercise.Listening(
                                        id = "en_u1_l2_q4",
                                        promptFa = "شنیداری: جمله پخش‌شده چه می‌گوید؟",
                                        targetText = "Where are you from?",
                                        options = listOf("اهل کجا هستید؟", "چند سالتان است؟", "کجا زندگی می‌کنید؟", "شغلتان چیست؟"),
                                        correctAnswer = "اهل کجا هستید؟",
                                        grammarTipFa = "در سوالات با Where، فعل کمکی are قبل از فاعل you قرار می‌گیرد."
                                    )
                                )
                            ),
                            LessonItem(
                                id = "en_u1_l3",
                                unitId = "en_u1",
                                orderIndex = 2,
                                titleFa = "سفارش در کافه",
                                topicFa = "نوشیدنی و خوراکی",
                                iconType = LessonIconType.BOOK,
                                exercises = listOf(
                                    Exercise.MultipleChoice(
                                        id = "en_u1_l3_q1",
                                        promptFa = "مودبانه‌ترین راه برای سفارش قهوه چیست؟",
                                        targetText = "I would like a coffee, please.",
                                        options = listOf("لطفاً یک قهوه می‌خواهم.", "قهوه ندارید؟", "من قهوه دوست ندارم.", "حساب لطفا."),
                                        correctAnswer = "لطفاً یک قهوه می‌خواهم.",
                                        grammarTipFa = "I would like (یا I'd like) بسیار مودبانه‌تر از I want است."
                                    ),
                                    Exercise.MatchingPairs(
                                        id = "en_u1_l3_q2",
                                        promptFa = "کلمات کافه را جفت کنید",
                                        pairs = listOf(
                                            "Water" to "آب",
                                            "Tea" to "چای",
                                            "Bread" to "نان",
                                            "Check" to "صورت‌حساب"
                                        ),
                                        grammarTipFa = "در انگلیسی آمریکایی Check و در بریتانیایی Bill برای صورت‌حساب استفاده می‌شود."
                                    ),
                                    Exercise.WordBank(
                                        id = "en_u1_l3_q3",
                                        promptFa = "بسازید: «چای با شکر لطفاً»",
                                        targetText = "Tea with sugar please",
                                        orderedTokens = listOf("Tea", "with", "sugar", "please"),
                                        distractors = listOf("without", "coffee", "milk"),
                                        grammarTipFa = "حرف اضافه with به معنی «با» و without به معنی «بدون» است."
                                    ),
                                    Exercise.FillBlank(
                                        id = "en_u1_l3_q4",
                                        promptFa = "جای خالی را پر کنید",
                                        sentenceWithBlank = "How ___ is this sandwich?",
                                        translationFa = "قیمت این ساندویچ چقدر است؟",
                                        options = listOf("much", "many", "old", "long"),
                                        correctAnswer = "much",
                                        grammarTipFa = "برای پرسیدن قیمت همیشه از How much استفاده می‌کنیم."
                                    )
                                )
                            )
                        ),
                        timedChallengeTitleFa = "چالش تایمی یونیت ۱: مسافر سریع",
                        timedChallengeSeconds = 90,
                        timedExercises = listOf(
                            Exercise.MultipleChoice("en_u1_t1", "معنی «Good evening» چیست؟", "Good evening", listOf("عصر بخیر", "صبح بخیر", "شب بخیر", "ببخشید"), "عصر بخیر", "از حدود ساعت ۵ عصر به بعد استفاده می‌شود."),
                            Exercise.FillBlank("en_u1_t2", "کامل کنید:", "She ___ from Tehran.", "او اهل تهران است.", listOf("is", "are", "am", "were"), "is", "با She فعل is می‌آید."),
                            Exercise.WordBank("en_u1_t3", "جمله بسازید: «لطفاً یک آب»", "A water please", listOf("A", "water", "please"), listOf("two", "tea"), "کوتاه و کاربردی در سفر."),
                            Exercise.MultipleChoice("en_u1_t4", "معنی «Excuse me» چیست؟", "Excuse me", listOf("ببخشید (جلب توجه)", "ممنونم", "خواهش می‌کنم", "خوشبختم"), "ببخشید (جلب توجه)", "قبل از پرسیدن سوال از غریبه‌ها کاربرد دارد."),
                            Exercise.FillBlank("en_u1_t5", "کامل کنید:", "We ___ happy today.", "ما امروز خوشحالیم.", listOf("are", "is", "am", "be"), "are", "همراه با ضمایر جمع (We/They) فعل are می‌آید.")
                        )
                    )
                )
            ),
            CourseSection(
                id = "en_sec_inter",
                level = CourseLevel.INTERMEDIATE,
                titleFa = "بخش ۲: سفر، کار و زمان‌های گذشته",
                subtitleFa = "مکالمه فرودگاه، بیان خاطرات و برنامه‌ریزی",
                units = listOf(
                    UnitItem(
                        id = "en_u2",
                        number = 2,
                        titleFa = "سفر و فرودگاه",
                        subtitleFa = "رزرو هتل، زمان گذشته و مسیرپرسی",
                        grammarGuideFa = "در گذشته ساده (Past Simple) بسیاری از افعال با -ed تمام می‌شوند، اما افعال بی‌قاعده مثل go → went شکل خاص خود را دارند.",
                        lessons = listOf(
                            LessonItem(
                                id = "en_u2_l1",
                                unitId = "en_u2",
                                orderIndex = 0,
                                titleFa = "در فرودگاه",
                                topicFa = "پرواز و گیت",
                                iconType = LessonIconType.HEADPHONES,
                                exercises = listOf(
                                    Exercise.Listening("en_u2_l1_q1", "گوش دهید و معنی را انتخاب کنید", "Where is the boarding gate?", listOf("گیت سوار شدن کجاست؟", "چمدان من گم شده است", "پرواز تاخیر دارد", "پاسپورت من اینجاست"), "گیت سوار شدن کجاست؟", "Boarding gate به دروازه ورود به هواپیما گفته می‌شود."),
                                    Exercise.FillBlank("en_u2_l1_q2", "فعل گذشته درست را انتخاب کنید", "Yesterday I ___ to Paris.", "دیروز به پاریس پرواز کردم.", listOf("flew", "fly", "flying", "flies"), "flew", "گذشته فعل بی‌قاعده fly برابر با flew است."),
                                    Exercise.WordBank("en_u2_l1_q3", "بسازید: «پرواز من تاخیر دارد»", "My flight is delayed", listOf("My", "flight", "is", "delayed"), listOf("are", "gate", "cancelled"), "از delayed برای تاخیر پرواز استفاده می‌کنیم."),
                                    Exercise.TypeTranslation("en_u2_l1_q4", "به انگلیسی بنویسید: «پاسپورت من کجاست؟»", "Where is my passport?", listOf("Where is my passport?", "Where is my passport", "Where's my passport?"), "سوال با Where is شروع می‌شود", "برای پرسیدن مکان یک شیء مفرد از Where is استفاده می‌شود.")
                                )
                            ),
                            LessonItem(
                                id = "en_u2_l2",
                                unitId = "en_u2",
                                orderIndex = 1,
                                titleFa = "رزرو و آدرس",
                                topicFa = "هتل و شهرگردی",
                                iconType = LessonIconType.GRAMMAR,
                                exercises = listOf(
                                    Exercise.MatchingPairs("en_u2_l2_q1", "واژگان سفر را جفت کنید", listOf("Reservation" to "رزرو", "Luggage" to "چمدان", "Map" to "نقشه", "Ticket" to "بلیط"), "Luggage اسم غیرقابل شمارش است و جمع بسته نمی‌شود."),
                                    Exercise.FillBlank("en_u2_l2_q2", "جای خالی را پر کنید", "Could you ___ me the way to the station?", "ممكن است راه ایستگاه را به من نشان دهید؟", listOf("show", "showing", "showed", "shows"), "show", "بعد از فعل‌های ناقص (Could/Can/Should) همیشه شکل ساده فعل می‌آید."),
                                    Exercise.Speaking("en_u2_l2_q3", "بخوانید و تلفظ را تمرین کنید", "I have a reservation for two nights", "من برای دو شب رزرو دارم", "کلمه reservation با تاکید روی بخش va تلفظ می‌شود.")
                                )
                            )
                        ),
                        timedChallengeTitleFa = "چالش تایمی یونیت ۲: پرواز بی‌نقص",
                        timedChallengeSeconds = 85,
                        timedExercises = listOf(
                            Exercise.FillBlank("en_u2_t1", "گذشته ساده:", "We ___ a great hotel.", "یک هتل عالی پیدا کردیم.", listOf("found", "find", "finding", "finds"), "found", "گذشته find برابر با found است."),
                            Exercise.MultipleChoice("en_u2_t2", "معنی «Departure» چیست؟", "Departure", listOf("پرواز خروجی / حرکت", "ورود", "تاخیر", "گمرک"), "پرواز خروجی / حرکت", "در تابلوهای فرودگاه Departure یعنی حرکت و Arrival یعنی ورود."),
                            Exercise.WordBank("en_u2_t3", "بسازید: «ممنون از کمک شما»", "Thank you for your help", listOf("Thank", "you", "for", "your", "help"), listOf("to", "helping"), "بعد از Thank you حرف اضافه for می‌آید.")
                        )
                    )
                )
            ),
            CourseSection(
                id = "en_sec_adv",
                level = CourseLevel.ADVANCED,
                titleFa = "بخش ۳: بیان پیشرفته و اصطلاحات",
                subtitleFa = "جملات شرطی، مذاکره کاری و اصطلاحات نیتیو",
                units = listOf(
                    UnitItem(
                        id = "en_u3",
                        number = 3,
                        titleFa = "استدلال و جملات شرطی",
                        subtitleFa = "سطح B2: بیان فرضیات و گفتگوهای حرفه‌ای",
                        grammarGuideFa = "در شرطی نوع دوم (Second Conditional) برای شرایط فرضی از ساختار If + Past Simple, would + verb استفاده می‌کنیم.",
                        lessons = listOf(
                            LessonItem(
                                id = "en_u3_l1",
                                unitId = "en_u3",
                                orderIndex = 0,
                                titleFa = "شرطی‌های پیشرفته",
                                topicFa = "بیان فرضیات",
                                iconType = LessonIconType.TROPHY,
                                exercises = listOf(
                                    Exercise.FillBlank("en_u3_l1_q1", "ساختار شرطی دوم را کامل کنید", "If I ___ more time, I would learn three languages.", "اگر وقت بیشتری داشتم، سه زبان یاد می‌گرفتم.", listOf("had", "have", "will have", "am having"), "had", "در بخش if شرطی نوع دوم از گذشته ساده (had) استفاده می‌شود."),
                                    Exercise.MultipleChoice("en_u3_l1_q2", "معنی اصطلاح «Break the ice» چیست؟", "Break the ice", listOf("یخ جمع را آب کردن / سر صحبت را باز کردن", "یخ شکستن واقعی", "بحث را تمام کردن", "تصمیم عجولانه گرفتن"), "یخ جمع را آب کردن / سر صحبت را باز کردن", "این اصطلاح در جلسات و مهمانی‌ها بسیار رایج است."),
                                    Exercise.WordBank("en_u3_l1_q3", "بسازید: «با وجود باران، پیاده‌روی کردیم»", "Despite the rain we walked", listOf("Despite", "the", "rain", "we", "walked"), listOf("although", "of", "walking"), "بعد از Despite مستقیم اسم می‌آید و هرگز of ندارد.")
                                )
                            )
                        ),
                        timedChallengeTitleFa = "چالش تایمی B2: استاد مکالمه",
                        timedChallengeSeconds = 80,
                        timedExercises = listOf(
                            Exercise.FillBlank("en_u3_t1", "کامل کنید:", "She has lived here ___ five years.", "او پنج سال است اینجا زندگی می‌کند.", listOf("for", "since", "during", "from"), "for", "برای مدت زمان از for و برای نقطه شروع از since استفاده می‌کنیم."),
                            Exercise.MultipleChoice("en_u3_t2", "معنی «On the same page» چیست؟", "On the same page", listOf("هم‌نظر و هماهنگ بودن", "خواندن یک کتاب", "در یک کلاس بودن", "مخالف بودن"), "هم‌نظر و هماهنگ بودن", "اصطلاح بسیار پرکاربرد در محیط کار.")
                        )
                    )
                )
            )
        )
    )

    fun buildGermanCourse(): LanguageCourse = LanguageCourse(
        id = "de",
        nameFa = "آلمانی",
        nativeName = "Deutsch",
        flagEmoji = "🇩🇪",
        ttsLanguageTag = "de-DE",
        sections = listOf(
            CourseSection(
                id = "de_sec_basic",
                level = CourseLevel.BASIC,
                titleFa = "بخش ۱: شروع آلمانی (A1)",
                subtitleFa = "سلام، حروف تعریف der/die/das و کافه",
                units = listOf(
                    UnitItem(
                        id = "de_u1",
                        number = 1,
                        titleFa = "سلام و حروف تعریف",
                        subtitleFa = "آشنایی با مکالمات روزمره آلمانی",
                        grammarGuideFa = "در آلمانی تمام اسم‌ها با حرف بزرگ نوشته می‌شوند و سه جنس دارند: مذکر (der)، مؤنث (die) و خنثی (das).",
                        lessons = listOf(
                            LessonItem(
                                id = "de_u1_l1",
                                unitId = "de_u1",
                                orderIndex = 0,
                                titleFa = "سلام و تشکر",
                                topicFa = "Hallo & Danke",
                                iconType = LessonIconType.STAR,
                                exercises = listOf(
                                    Exercise.MultipleChoice("de_u1_l1_q1", "معنی «Guten Morgen» چیست؟", "Guten Morgen", listOf("صبح بخیر", "شب بخیر", "خدانگهدار", "ببخشید"), "صبح بخیر", "در آلمانی Morgen به معنی صبح است و با حرف بزرگ نوشته می‌شود."),
                                    Exercise.MatchingPairs("de_u1_l1_q2", "کلمات آلمانی را به فارسی وصل کنید", listOf("Hallo" to "سلام", "Danke" to "ممنون", "Bitte" to "خواهش می‌کنم / لطفاً", "Tschüss" to "خداحافظ"), "کلمه Bitte هم به معنی لطفاً و هم به معنی خواهش می‌کنم کاربرد دارد."),
                                    Exercise.WordBank("de_u1_l1_q3", "جمله بسازید: «اسم من رضا است»", "Ich heiße Reza", listOf("Ich", "heiße", "Reza"), listOf("bin", "du", "ist"), "فعل heißen برای بیان نام به کار می‌رود."),
                                    Exercise.Listening("de_u1_l1_q4", "گوش دهید و معنی را انتخاب کنید", "Wie geht es dir?", listOf("حالت چطور است؟", "اسمت چیست؟", "اهل کجایی؟", "ساعت چند است؟"), "حالت چطور است؟", "حالت رسمی این سوال «Wie geht es Ihnen?» است.")
                                )
                            ),
                            LessonItem(
                                id = "de_u1_l2",
                                unitId = "de_u1",
                                orderIndex = 1,
                                titleFa = "در کافه برلین",
                                topicFa = "der / die / das",
                                iconType = LessonIconType.CHAT,
                                exercises = listOf(
                                    Exercise.FillBlank("de_u1_l2_q1", "حرف تعریف درست را انتخاب کنید", "___ Wasser ist kalt.", "آب سرد است.", listOf("Das", "Der", "Die", "Den"), "Das", "اسم Wasser خنثی است و حرف تعریف das می‌گیرد."),
                                    Exercise.WordBank("de_u1_l2_q2", "بسازید: «من یک قهوه می‌خواهم»", "Ich möchte einen Kaffee", listOf("Ich", "möchte", "einen", "Kaffee"), listOf("ein", "Wasser", "trinkst"), "چون Kaffee مذکر و در حالت مفعولی (Akkusativ) است، einen می‌گیرد."),
                                    Exercise.Speaking("de_u1_l2_q3", "تلفظ را تمرین کنید", "Einen Kaffee bitte", "لطفاً یک قهوه", "در آلمانی حرف e در پایان کلمه bitte تلفظ می‌شود.")
                                )
                            )
                        ),
                        timedChallengeTitleFa = "چالش تایمی آلمانی A1",
                        timedChallengeSeconds = 90,
                        timedExercises = listOf(
                            Exercise.MultipleChoice("de_u1_t1", "معنی «Entschuldigung» چیست؟", "Entschuldigung", listOf("ببخشید / عذر می‌خواهم", "سپاسگزارم", "بفرمایید", "خداحافظ"), "ببخشید / عذر می‌خواهم", "کلمه‌ای کلیدی و مودبانه در آلمانی."),
                            Exercise.FillBlank("de_u1_t2", "کامل کنید:", "Ich ___ aus dem Iran.", "من اهل ایران هستم.", listOf("komme", "kommst", "kommt", "kommen"), "komme", "با ضمیر ich شناسه فعل -e است."),
                            Exercise.WordBank("de_u1_t3", "بسازید: «خیلی ممنون»", "Vielen Dank", listOf("Vielen", "Dank"), listOf("Bitte", "Gut"), "Vielen Dank حالت صمیمی و پرکاربرد تشکر است.")
                        )
                    )
                )
            ),
            CourseSection(
                id = "de_sec_inter",
                level = CourseLevel.INTERMEDIATE,
                titleFa = "بخش ۲: سفر و کار (A2–B1)",
                subtitleFa = "قطار، زمان گذشته Perfekt و جملات پیرو",
                units = listOf(
                    UnitItem(
                        id = "de_u2",
                        number = 2,
                        titleFa = "سفر با قطار و گذشته",
                        subtitleFa = "ساختار فعل در جایگاه دوم و انتهای جمله",
                        grammarGuideFa = "در زمان گذشته محاوره‌ای (Perfekt) فعل کمکی haben/sein در جایگاه دوم و اسم مفعول (Partizip II) در انتهای جمله می‌آید.",
                        lessons = listOf(
                            LessonItem(
                                id = "de_u2_l1",
                                unitId = "de_u2",
                                orderIndex = 0,
                                titleFa = "گذشته Perfekt",
                                topicFa = "سفر و خاطره",
                                iconType = LessonIconType.GRAMMAR,
                                exercises = listOf(
                                    Exercise.FillBlank("de_u2_l1_q1", "جای خالی را کامل کنید", "Ich ___ gestern Deutsch gelernt.", "دیروز آلمانی یاد گرفتم.", listOf("habe", "bin", "hat", "war"), "habe", "فعل lernen در گذشته با فعل کمکی haben صرف می‌شود."),
                                    Exercise.MultipleChoice("de_u2_l1_q2", "معنی «Der Zug hat Verspätung» چیست؟", "Der Zug hat Verspätung", listOf("قطار تاخیر دارد", "قطار رسید", "بلیط گران است", "ایستگاه بسته است"), "قطار تاخیر دارد", "Verspätung به معنی تاخیر است.")
                                )
                            )
                        ),
                        timedChallengeTitleFa = "چالش تایمی آلمانی B1",
                        timedChallengeSeconds = 85,
                        timedExercises = listOf(
                            Exercise.FillBlank("de_u2_t1", "کامل کنید:", "Ich lerne Deutsch, ___ ich in Berlin arbeiten möchte.", "آلمانی می‌خوانم چون می‌خواهم در برلین کار کنم.", listOf("weil", "und", "aber", "oder"), "weil", "بعد از حرف ربط weil فعل به انتهای جمله می‌رود.")
                        )
                    )
                )
            ),
            CourseSection(
                id = "de_sec_adv",
                level = CourseLevel.ADVANCED,
                titleFa = "بخش ۳: آلمانی پیشرفته (B2)",
                subtitleFa = "وجه التزامی Konjunktiv II و سبک رسمی",
                units = listOf(
                    UnitItem(
                        id = "de_u3",
                        number = 3,
                        titleFa = "مذاکره و Konjunktiv II",
                        subtitleFa = "بیان مودبانه و فرضیات پیچیده",
                        grammarGuideFa = "برای بیان آرزوها و درخواست‌های بسیار مودبانه از Konjunktiv II (مانند hätte, wäre, würde) استفاده می‌کنیم.",
                        lessons = listOf(
                            LessonItem(
                                id = "de_u3_l1",
                                unitId = "de_u3",
                                orderIndex = 0,
                                titleFa = "درخواست حرفه‌ای",
                                topicFa = "Konjunktiv II",
                                iconType = LessonIconType.TROPHY,
                                exercises = listOf(
                                    Exercise.FillBlank("de_u3_l1_q1", "جمله را تکمیل کنید", "Wenn ich Zeit ___, würde ich sofort kommen.", "اگر وقت داشتم، فوراً می‌آمدم.", listOf("hätte", "habe", "hatte", "bin"), "hätte", "hätte شکل Konjunktiv II فعل haben است.")
                                )
                            )
                        ),
                        timedChallengeTitleFa = "چالش تایمی آلمانی B2",
                        timedChallengeSeconds = 80,
                        timedExercises = listOf(
                            Exercise.MultipleChoice("de_u3_t1", "معنی «Meiner Meinung nach» چیست؟", "Meiner Meinung nach", listOf("به نظر من", "بدون شک", "در نتیجه", "با این حال"), "به نظر من", "بهترین عبارت برای شروع بیان دیدگاه در آزمون B2.")
                        )
                    )
                )
            )
        )
    )
}
