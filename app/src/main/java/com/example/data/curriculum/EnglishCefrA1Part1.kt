package com.example.data.curriculum

import com.example.data.curriculum.A1StepBuilder.blank
import com.example.data.curriculum.A1StepBuilder.build
import com.example.data.curriculum.A1StepBuilder.chooseMeaning
import com.example.data.curriculum.A1StepBuilder.listen
import com.example.data.curriculum.A1StepBuilder.match
import com.example.data.curriculum.A1StepBuilder.newWord
import com.example.data.curriculum.A1StepBuilder.reverseEn
import com.example.data.curriculum.A1StepBuilder.speak
import com.example.data.curriculum.A1StepBuilder.type
import com.example.data.model.LessonIconType
import com.example.data.model.LessonItem
import com.example.data.model.UnitItem

/**
 * Hand-crafted True-Zero CEFR A1 English Curriculum — Part 1 (Units 1 to 5, 30 Lessons).
 * Starts gently with single words ("Hello", "Bye", "Yes", "No") and builds strictly
 * step-by-step with zero untaught grammar or vocabulary leaps.
 */
internal object EnglishCefrA1Part1 {

    fun units1To5(): List<UnitItem> = listOf(
        unit1FirstWords(),
        unit2ToBeAndIntro(),
        unit3NumbersAndTime(),
        unit4FamilyAndPossessives(),
        unit5WaterFoodAndCafe()
    )

    // =========================================================================
    // UNIT 1: اولین کلمات و سلام (True Zero: single words -> short greetings)
    // =========================================================================
    private fun unit1FirstWords() = UnitItem(
        id = "en_a1_u1",
        number = 1,
        titleFa = "اولین کلمات و سلام",
        subtitleFa = "شروع از صفر: سلام، بله، نه، لطفاً، ممنون و احوالپرسی ساده",
        grammarGuideFa = "در انگلیسی برای سلام از Hello یا Hi و برای خداحافظی از Bye یا Goodbye استفاده می‌کنیم. برای ادب روزمره Please (لطفاً) و Thank you (ممنونم) بسیار پرکاربرد هستند.",
        timedChallengeTitleFa = "چالش تایمی یونیت ۱: اولین سلام‌ها",
        timedChallengeSeconds = 85,
        lessons = listOf(
            // Lesson 1: ONLY Hello, Hi, Bye, Yes, No
            LessonItem(
                id = "en_a1_u1_l1", unitId = "en_a1_u1", orderIndex = 0,
                titleFa = "سلام و خداحافظ", topicFa = "Hello, Hi, Bye, Yes, No",
                iconType = LessonIconType.STAR,
                exercises = listOf(
                    newWord("en_a1_u1_l1_q1", "Hello", "سلام", listOf("خداحافظ", "بله", "نه"), "Hello ساده‌ترین و رایج‌ترین راه سلام کردن در انگلیسی است."),
                    newWord("en_a1_u1_l1_q2", "Bye", "خداحافظ", listOf("سلام", "بله", "نه"), "Bye شکل کوتاه و دوستانه Goodbye به معنی خداحافظ است."),
                    match("en_a1_u1_l1_q3", listOf("Hello" to "سلام", "Bye" to "خداحافظ", "Yes" to "بله", "No" to "نه")),
                    listen("en_a1_u1_l1_q4", "Hello", "سلام", listOf("خداحافظ", "بله", "نه"), "تلفظ Hello: هِلو."),
                    build("en_a1_u1_l1_q5", "سلام، علی!", listOf("Hello", "Ali"), listOf("No", "Bye"), "برای صدا زدن کسی بعد از Hello مستقیم اسمش را می‌آوریم.")
                )
            ),
            // Lesson 2: ONLY Please, Thank you, Sorry, Excuse me + Yes/No
            LessonItem(
                id = "en_a1_u1_l2", unitId = "en_a1_u1", orderIndex = 1,
                titleFa = "لطفاً و ممنون", topicFa = "Please, Thank you, Sorry",
                iconType = LessonIconType.BOOK,
                exercises = listOf(
                    newWord("en_a1_u1_l2_q1", "Please", "لطفاً", listOf("ممنونم", "ببخشید", "سلام"), "Please را برای درخواست مودبانه به کار می‌بریم."),
                    newWord("en_a1_u1_l2_q2", "Thank you", "ممنونم", listOf("لطفاً", "خداحافظ", "نه"), "Thank you یعنی متشکرم / ممنونم."),
                    match("en_a1_u1_l2_q3", listOf("Please" to "لطفاً", "Thank you" to "ممنونم", "Sorry" to "متأسفم", "Excuse me" to "ببخشید (جلب توجه)")),
                    build("en_a1_u1_l2_q4", "بله، لطفاً", listOf("Yes", "please"), listOf("No", "bye"), "پاسخ کوتاه و مودبانه: Yes, please!"),
                    build("en_a1_u1_l2_q5", "نه، ممنونم", listOf("No", "thank", "you"), listOf("Yes", "sorry"), "پاسخ مودبانه برای رد کردن: No, thank you.")
                )
            ),
            // Lesson 3: Good morning, Good afternoon, Good evening, Good night
            LessonItem(
                id = "en_a1_u1_l3", unitId = "en_a1_u1", orderIndex = 2,
                titleFa = "صبح بخیر و شب بخیر", topicFa = "Good morning / Good night",
                iconType = LessonIconType.HEADPHONES,
                exercises = listOf(
                    newWord("en_a1_u1_l3_q1", "Good morning", "صبح بخیر", listOf("شب بخیر", "عصر بخیر", "خداحافظ"), "Good = خوب، Morning = صبح."),
                    newWord("en_a1_u1_l3_q2", "Good night", "شب بخیر", listOf("صبح بخیر", "سلام", "لطفاً"), "Good night هنگام خوابیدن یا خداحافظی شبانه گفته می‌شود."),
                    match("en_a1_u1_l3_q3", listOf("Good morning" to "صبح بخیر", "Good afternoon" to "بعدازظهر بخیر", "Good evening" to "عصر بخیر", "Good night" to "شب بخیر")),
                    listen("en_a1_u1_l3_q4", "Good morning", "صبح بخیر", listOf("شب بخیر", "عصر بخیر", "ببخشید"), "تلفظ morning بدون تأکید شدید روی r در بریتانیایی و با r نرم در آمریکایی است."),
                    build("en_a1_u1_l3_q5", "شب بخیر، خداحافظ", listOf("Good", "night", "bye"), listOf("morning", "yes"), "عبارت ساده برای خداحافظی آخر شب.")
                )
            ),
            // Lesson 4: How are you? / I am fine / Good / And you?
            LessonItem(
                id = "en_a1_u1_l4", unitId = "en_a1_u1", orderIndex = 3,
                titleFa = "حالت چطوره؟", topicFa = "How are you? / I am fine",
                iconType = LessonIconType.CHAT,
                exercises = listOf(
                    newWord("en_a1_u1_l4_q1", "How are you?", "حالت چطور است؟", listOf("اسمت چیست؟", "صبح بخیر", "خداحافظ"), "رایج‌ترین سوال احوالپرسی در زبان انگلیسی."),
                    newWord("en_a1_u1_l4_q2", "Fine", "خوب / روبه‌راه", listOf("خداحافظ", "ببخشید", "صبح"), "در پاسخ احوالپرسی می‌گوییم: I am fine."),
                    listen("en_a1_u1_l4_q3", "How are you?", "حالت چطور است؟", listOf("شب بخیر", "ممنونم", "بله، لطفاً"), "گوش بده چطور کلمات How are you به نرمی پشت سر هم می‌آیند."),
                    build("en_a1_u1_l4_q4", "حالت چطور است؟", listOf("How", "are", "you?"), listOf("fine", "bye"), "ترتیب کلمات: How + are + you?"),
                    build("en_a1_u1_l4_q5", "من خوبم، ممنونم", listOf("I", "am", "fine", "thank", "you"), listOf("no", "sorry"), "پاسخ استاندارد و مودبانه احوالپرسی.")
                )
            ),
            // Lesson 5: Unit 1 Synthesis (ONLY taught words!)
            LessonItem(
                id = "en_a1_u1_l5", unitId = "en_a1_u1", orderIndex = 4,
                titleFa = "اولین مکالمه کامل", topicFa = "کاربرد واقعی سلام و احوالپرسی",
                iconType = LessonIconType.CHAT,
                exercises = listOf(
                    newWord("en_a1_u1_l5_q1", "Goodbye", "خداحافظ", listOf("سلام", "ممنونم", "صبح بخیر"), "Goodbye شکل رسمی‌تر Bye است."),
                    blank("en_a1_u1_l5_q2", "How ___ you?", "حالت چطور است؟", "are", listOf("fine", "hi", "no"), "در عبارت How are you همیشه کلمه are وسط می‌آید."),
                    listen("en_a1_u1_l5_q3", "Good morning, how are you?", "صبح بخیر، حالت چطور است؟", listOf("شب بخیر، خداحافظ", "نه، ممنونم", "ببخشید، لطفاً"), "ترکیب دو عبارت که در درس‌های ۳ و ۴ یاد گرفتی!"),
                    type("en_a1_u1_l5_q4", "صبح بخیر", "Good morning", listOf("good morning"), "دو کلمه: Good ...", "آفرین! اولین عبارت انگلیسی‌ات را نوشتی."),
                    speak("en_a1_u1_l5_q5", "Hello, I am fine, thank you", "سلام، من خوبم، ممنونم", "آرام و با لبخند بخوان!")
                )
            ),
            LessonItem(
                id = "en_a1_u1_l6", unitId = "en_a1_u1", orderIndex = 5,
                titleFa = "آزمون استادی یونیت ۱", topicFa = "تسلط کامل بر سلام و ادب روزمره",
                iconType = LessonIconType.TROPHY,
                exercises = listOf(
                    reverseEn("en_a1_u1_l6_q1", "ممنونم", "Thank you", listOf("Please", "Sorry", "Goodbye"), "Thank you برای تشکر مودبانه در همه موقعیت‌ها."),
                    listen("en_a1_u1_l6_q2", "Good evening, please", "عصر بخیر، لطفاً", listOf("شب بخیر، ممنون", "صبح بخیر، خداحافظ", "حالت چطور است؟"), "عصر بخیر = Good evening."),
                    blank("en_a1_u1_l6_q3", "Good ___, how are you?", "صبح بخیر، حالت چطور است؟", "morning", listOf("bye", "no", "sorry"), "Good morning = صبح بخیر."),
                    build("en_a1_u1_l6_q4", "متأسفم، نه، ممنونم", listOf("Sorry", "no", "thank", "you"), listOf("yes", "hello"), "پاسخ کاملاً مودبانه برای رد کردن درخواست."),
                    speak("en_a1_u1_l6_q5", "Good morning, I am fine, thank you", "صبح بخیر، من خوبم، ممنونم", "عالی! بر تمام عبارت‌های یونیت ۱ مسلط شدی.")
                )
            )
        ),
        timedExercises = listOf(
            chooseMeaning("en_a1_u1_t1", "Please", "لطفاً", listOf("ممنونم", "سلام", "شب بخیر"), "Please = لطفاً."),
            chooseMeaning("en_a1_u1_t2", "Good evening", "عصر بخیر", listOf("صبح بخیر", "شب بخیر", "ببخشید"), "Evening = عصر."),
            blank("en_a1_u1_t3", "I ___ fine, thank you.", "من خوبم، ممنونم.", "am", listOf("are", "bye", "no"), "همراه با I کلمه am می‌آید."),
            build("en_a1_u1_t4", "بله، لطفاً", listOf("Yes", "please"), listOf("No", "sorry"), "Yes, please."),
            chooseMeaning("en_a1_u1_t5", "Sorry", "ببخشید / متأسفم", listOf("ممنونم", "سلام", "بله"), "Sorry = متأسفم.")
        )
    )

    // =========================================================================
    // UNIT 2: من، تو، او و فعل هستم (I / You / He / She / We / They + To Be)
    // =========================================================================
    private fun unit2ToBeAndIntro() = UnitItem(
        id = "en_a1_u2",
        number = 2,
        titleFa = "من، تو، او و فعل هستم",
        subtitleFa = "ضمایر فاعلی، فعل am / is / are و معرفی ساده خود",
        grammarGuideFa = "فعل «بودن» در انگلیسی سه شکل دارد: I am (من هستم) • He/She is (او هست) • You/We/They are (تو/ما/آن‌ها هستید). برای منفی کردن فقط not اضافه می‌کنیم.",
        timedChallengeTitleFa = "چالش تایمی یونیت ۲: استاد معرفی",
        timedChallengeSeconds = 85,
        lessons = listOf(
            LessonItem(
                id = "en_a1_u2_l1", unitId = "en_a1_u2", orderIndex = 0,
                titleFa = "من و تو (I / You)", topicFa = "I am / You are",
                iconType = LessonIconType.STAR,
                exercises = listOf(
                    newWord("en_a1_u2_l1_q1", "I", "من", listOf("تو", "او", "ما"), "ضمیر «من» همیشه با حرف بزرگ I نوشته می‌شود."),
                    newWord("en_a1_u2_l1_q2", "You", "تو / شما", listOf("من", "آن‌ها", "نام"), "در انگلیسی برای «تو» و «شما» هر دو از You استفاده می‌شود."),
                    match("en_a1_u2_l1_q3", listOf("I" to "من", "You" to "تو / شما", "Man" to "مرد", "Woman" to "زن")),
                    blank("en_a1_u2_l1_q4", "I ___ Ali.", "من علی هستم.", "am", listOf("are", "is", "no"), "برای I همیشه فعل am می‌آید."),
                    build("en_a1_u2_l1_q5", "تو سارا هستی", listOf("You", "are", "Sara"), listOf("am", "is"), "برای You همیشه فعل are می‌آید.")
                )
            ),
            LessonItem(
                id = "en_a1_u2_l2", unitId = "en_a1_u2", orderIndex = 1,
                titleFa = "او و نام (He / She)", topicFa = "He is / She is / Name",
                iconType = LessonIconType.GRAMMAR,
                exercises = listOf(
                    newWord("en_a1_u2_l2_q1", "He", "او (آقا / پسر)", listOf("او (خانم)", "من", "ما"), "He برای اشاره به یک مرد یا پسر است."),
                    newWord("en_a1_u2_l2_q2", "She", "او (خانم / دختر)", listOf("او (آقا)", "تو", "آن‌ها"), "She برای اشاره به یک زن یا دختر است."),
                    match("en_a1_u2_l2_q3", listOf("He" to "او (پسر/مرد)", "She" to "او (دختر/زن)", "Boy" to "پسر", "Girl" to "دختر")),
                    blank("en_a1_u2_l2_q4", "She ___ Mina.", "او مینا است.", "is", listOf("am", "are", "you"), "برای He و She همیشه فعل is می‌آید."),
                    build("en_a1_u2_l2_q5", "اسم من رضا است", listOf("My", "name", "is", "Reza"), listOf("am", "are"), "My name (اسم من) مفرد است و is می‌گیرد.")
                )
            ),
            LessonItem(
                id = "en_a1_u2_l3", unitId = "en_a1_u2", orderIndex = 2,
                titleFa = "ما و آن‌ها (We / They)", topicFa = "We are / They are",
                iconType = LessonIconType.BOOK,
                exercises = listOf(
                    newWord("en_a1_u2_l3_q1", "We", "ما", listOf("آن‌ها", "من", "او"), "We یعنی «ما»."),
                    newWord("en_a1_u2_l3_q2", "They", "آن‌ها", listOf("ما", "تو", "دوست"), "They یعنی «آن‌ها»."),
                    match("en_a1_u2_l3_q3", listOf("We" to "ما", "They" to "آن‌ها", "Friend" to "دوست", "Student" to "دانش‌آموز / دانشجو")),
                    blank("en_a1_u2_l3_q4", "We ___ friends.", "ما دوست هستیم.", "are", listOf("is", "am", "hi"), "برای We و They همیشه فعل are می‌آید."),
                    build("en_a1_u2_l3_q5", "آن‌ها دانشجو هستند", listOf("They", "are", "students"), listOf("is", "am"), "برای جمع به آخر student حرف s اضافه می‌کنیم: students.")
                )
            ),
            LessonItem(
                id = "en_a1_u2_l4", unitId = "en_a1_u2", orderIndex = 3,
                titleFa = "جملات منفی و سوالی", topicFa = "not / Are you...?",
                iconType = LessonIconType.HEADPHONES,
                exercises = listOf(
                    newWord("en_a1_u2_l4_q1", "Happy", "خوشحال", listOf("غمگین", "دوست", "پسر"), "Happy = خوشحال."),
                    newWord("en_a1_u2_l4_q2", "Sad", "غمگین", listOf("خوشحال", "خوب", "بله"), "Sad = غمگین."),
                    blank("en_a1_u2_l4_q3", "I am ___ sad.", "من غمگین نیستم.", "not", listOf("no", "yes", "are"), "برای منفی کردن am/is/are بعد از آن not می‌آوریم."),
                    listen("en_a1_u2_l4_q4", "Are you happy?", "آیا تو خوشحال هستی؟", listOf("من غمگینم", "او خوشحال است", "اسمت چیست؟"), "برای سوالی کردن، Are به اول جمله می‌آید."),
                    build("en_a1_u2_l4_q5", "آیا تو دانشجو هستی؟", listOf("Are", "you", "a", "student?"), listOf("Is", "am"), "سوال با Are you شروع می‌شود.")
                )
            ),
            LessonItem(
                id = "en_a1_u2_l5", unitId = "en_a1_u2", orderIndex = 4,
                titleFa = "معرفی کامل من", topicFa = "اهل کجایی؟ (مکالمه یونیت ۲)",
                iconType = LessonIconType.CHAT,
                exercises = listOf(
                    newWord("en_a1_u2_l5_q1", "From", "از / اهلِ", listOf("در", "با", "نه"), "I am from Iran = من اهل ایران هستم."),
                    build("en_a1_u2_l5_q2", "من اهل ایران هستم", listOf("I", "am", "from", "Iran"), listOf("is", "are"), "ترتیب ساده: I + am + from + نام کشور."),
                    listen("en_a1_u2_l5_q3", "Where are you from?", "اهل کجا هستی؟", listOf("اسمت چیست؟", "حالت چطور است؟", "او اهل ایران است"), "Where = کجا."),
                    type("en_a1_u2_l5_q4", "من علی هستم", "I am Ali", listOf("I'm Ali", "i am ali"), "I am ...", "می‌توانی I am یا I'm بنویسی."),
                    speak("en_a1_u2_l5_q5", "Hello, I am from Iran", "سلام، من اهل ایران هستم", "با صدای واضح و آرام بگو!")
                )
            ),
            LessonItem(
                id = "en_a1_u2_l6", unitId = "en_a1_u2", orderIndex = 5,
                titleFa = "آزمون استادی یونیت ۲", topicFa = "تسلط کامل بر ضمایر و فعل To Be",
                iconType = LessonIconType.TROPHY,
                exercises = listOf(
                    reverseEn("en_a1_u2_l6_q1", "دانشجو / دانش‌آموز", "Student", listOf("Friend", "Woman", "Name"), "Student = دانشجو / دانش‌آموز."),
                    blank("en_a1_u2_l6_q2", "___ they happy?", "آیا آن‌ها خوشحال هستند؟", "Are", listOf("Is", "Am", "Not"), "برای سوالی کردن با they، کلمه Are اول جمله می‌آید."),
                    listen("en_a1_u2_l6_q3", "My name is Sara and I am from Iran", "اسم من سارا است و اهل ایران هستم", listOf("اسم او رضا است", "آن‌ها دوستان من هستند", "من غمگین نیستم"), "معرفی کامل و طبیعی!"),
                    build("en_a1_u2_l6_q4", "او یک دانشجوی خوشحال است", listOf("She", "is", "a", "happy", "student"), listOf("are", "sad"), "ترتیب: She + is + a + صفت + اسم."),
                    speak("en_a1_u2_l6_q5", "My name is Ali and I am a student", "اسم من علی است و دانشجو هستم", "با اعتمادبه‌نفس خودت را معرفی کن!")
                )
            )
        ),
        timedExercises = listOf(
            blank("en_a1_u2_t1", "I ___ a student.", "من یک دانشجو هستم.", "am", listOf("is", "are", "not"), "I am."),
            blank("en_a1_u2_t2", "He ___ happy.", "او خوشحال است.", "is", listOf("am", "are", "you"), "He is."),
            blank("en_a1_u2_t3", "They ___ my friends.", "آن‌ها دوستان من هستند.", "are", listOf("is", "am", "not"), "They are."),
            build("en_a1_u2_t4", "او غمگین نیست", listOf("She", "is", "not", "sad"), listOf("are", "am"), "is not = نیست."),
            chooseMeaning("en_a1_u2_t5", "Where are you from?", "اهل کجا هستی؟", listOf("حالت چطور است؟", "خوشحال هستی؟", "دوست من کجاست؟"), "پرسش ملیت و زادگاه.")
        )
    )

    // =========================================================================
    // UNIT 3: اعداد ۱ تا ۱۰۰، شمارش، سن و ساعت ساده
    // =========================================================================
    private fun unit3NumbersAndTime() = UnitItem(
        id = "en_a1_u3",
        number = 3,
        titleFa = "اعداد، شمارش و ساعت ساده",
        subtitleFa = "ابتدا ۱ تا ۱۰، سپس جمع ساده، اعداد بزرگ‌تر، سن و ساعت",
        grammarGuideFa = "اعداد پایه از One (۱) تا Ten (۱۰) شروع می‌شوند. برای بیان سن همیشه از فعل am/is/are استفاده می‌کنیم (I am ten) و برای ساعت دقیق از o'clock کمک می‌گیریم.",
        timedChallengeTitleFa = "چالش تایمی یونیت ۳: اعداد و ساعت",
        timedChallengeSeconds = 85,
        lessons = listOf(
            // Lesson 1: Numbers 1 to 5!
            LessonItem(
                id = "en_a1_u3_l1", unitId = "en_a1_u3", orderIndex = 0,
                titleFa = "اعداد ۱ تا ۵", topicFa = "One, Two, Three, Four, Five",
                iconType = LessonIconType.STAR,
                exercises = listOf(
                    newWord("en_a1_u3_l1_q1", "One", "یک (۱)", listOf("دو (۲)", "سه (۳)", "پنج (۵)"), "One = عدد ۱ (تلفظ: وان)."),
                    newWord("en_a1_u3_l1_q2", "Three", "سه (۳)", listOf("یک (۱)", "چهار (۴)", "پنج (۵)"), "Three = عدد ۳."),
                    match("en_a1_u3_l1_q3", listOf("One" to "یک", "Two" to "دو", "Four" to "چهار", "Five" to "پنج")),
                    listen("en_a1_u3_l1_q4", "Five", "پنج (۵)", listOf("دو (۲)", "چهار (۴)", "یک (۱)"), "Five = ۵."),
                    build("en_a1_u3_l1_q5", "یک، دو، سه", listOf("One", "two", "three"), listOf("five", "four"), "شمارش پایه ۱، ۲، ۳!")
                )
            ),
            // Lesson 2: Numbers 6 to 10!
            LessonItem(
                id = "en_a1_u3_l2", unitId = "en_a1_u3", orderIndex = 1,
                titleFa = "اعداد ۶ تا ۱۰", topicFa = "Six, Seven, Eight, Nine, Ten",
                iconType = LessonIconType.BOOK,
                exercises = listOf(
                    newWord("en_a1_u3_l2_q1", "Six", "شش (۶)", listOf("هفت (۷)", "هشت (۸)", "ده (۱۰)"), "Six = عدد ۶."),
                    newWord("en_a1_u3_l2_q2", "Ten", "ده (۱۰)", listOf("نه (۹)", "هفت (۷)", "شش (۶)"), "Ten = عدد ۱۰."),
                    match("en_a1_u3_l2_q3", listOf("Six" to "شش", "Seven" to "هفت", "Eight" to "هشت", "Nine" to "نه")),
                    listen("en_a1_u3_l2_q4", "Eight", "هشت (۸)", listOf("شش (۶)", "نه (۹)", "ده (۱۰)"), "در کلمه Eight حروف gh خوانده نمی‌شوند (اِیت)."),
                    build("en_a1_u3_l2_q5", "هشت، نه، ده", listOf("Eight", "nine", "ten"), listOf("six", "seven"), "عالی! الان ۱ تا ۱۰ را کامل بلدی.")
                )
            ),
            // Lesson 3: Counting simple nouns (Plurals with -s)
            LessonItem(
                id = "en_a1_u3_l3", unitId = "en_a1_u3", orderIndex = 2,
                titleFa = "شمارش و جمع ساده", topicFa = "One cat / Two books",
                iconType = LessonIconType.GRAMMAR,
                exercises = listOf(
                    newWord("en_a1_u3_l3_q1", "Cat", "گربه", listOf("سگ", "کتاب", "سیب"), "Cat = گربه."),
                    newWord("en_a1_u3_l3_q2", "Book", "کتاب", listOf("گربه", "سگ", "پنج"), "Book = کتاب."),
                    match("en_a1_u3_l3_q3", listOf("Cat" to "گربه", "Dog" to "سگ", "Book" to "کتاب", "Apple" to "سیب")),
                    blank("en_a1_u3_l3_q4", "I have two ___.", "من دو کتاب دارم.", "books", listOf("book", "cat", "one"), "وقتی تعداد بیشتر از ۱ باشد، به آخر اسم s اضافه می‌کنیم."),
                    build("en_a1_u3_l3_q5", "سه گربه", listOf("Three", "cats"), listOf("cat", "two"), "برای جمع گربه‌ها: cats.")
                )
            ),
            // Lesson 4: Bigger numbers (20..100) & Age
            LessonItem(
                id = "en_a1_u3_l4", unitId = "en_a1_u3", orderIndex = 3,
                titleFa = "اعداد ۲۰ تا ۱۰۰ و سن", topicFa = "How old are you?",
                iconType = LessonIconType.CHAT,
                exercises = listOf(
                    newWord("en_a1_u3_l4_q1", "Twenty", "بیست (۲۰)", listOf("سی (۳۰)", "پنجاه (۵۰)", "صد (۱۰۰)"), "Twenty = ۲۰."),
                    newWord("en_a1_u3_l4_q2", "Year", "سال", listOf("ساعت", "عدد", "روز"), "Years old یعنی «ساله»: I am twenty years old."),
                    match("en_a1_u3_l4_q3", listOf("Twenty" to "بیست", "Thirty" to "سی", "Fifty" to "پنجاه", "Hundred" to "صد")),
                    blank("en_a1_u3_l4_q4", "I ___ twenty years old.", "من بیست ساله هستم.", "am", listOf("have", "is", "are"), "برای سن در انگلیسی همیشه از am/is/are استفاده می‌کنیم (نه have!)."),
                    build("en_a1_u3_l4_q5", "چند سالت است؟", listOf("How", "old", "are", "you?"), listOf("is", "am"), "سوال استاندارد پرسیدن سن.")
                )
            ),
            // Lesson 5: Simple Time (O'clock) & Unit 3 Review
            LessonItem(
                id = "en_a1_u3_l5", unitId = "en_a1_u3", orderIndex = 4,
                titleFa = "ساعت ساده و زمان", topicFa = "What time is it? / o'clock",
                iconType = LessonIconType.CHAT,
                exercises = listOf(
                    newWord("en_a1_u3_l5_q1", "Time", "زمان / ساعت", listOf("کتاب", "سن", "عدد"), "What time is it? = ساعت چند است؟"),
                    listen("en_a1_u3_l5_q2", "It is five o'clock", "ساعت پنج است", listOf("ساعت دو است", "من پنج ساله‌ام", "پنج کتاب"), "o'clock برای ساعت‌های رُند استفاده می‌شود."),
                    build("en_a1_u3_l5_q3", "ساعت چند است؟", listOf("What", "time", "is", "it?"), listOf("are", "old"), "برای بیان زمان از ضمیر it استفاده می‌کنیم."),
                    type("en_a1_u3_l5_q4", "سه کتاب", "Three books", listOf("three books", "3 books"), "Three ...", "جمع book می‌شود books."),
                    speak("en_a1_u3_l5_q5", "It is seven o'clock", "ساعت هفت است", "تلفظ واضح seven o'clock.")
                )
            ),
            LessonItem(
                id = "en_a1_u3_l6", unitId = "en_a1_u3", orderIndex = 5,
                titleFa = "آزمون استادی یونیت ۳", topicFa = "تسلط بر اعداد، جمع، سن و ساعت",
                iconType = LessonIconType.TROPHY,
                exercises = listOf(
                    reverseEn("en_a1_u3_l6_q1", "زمان / ساعت", "Time", listOf("Year", "Book", "Ten"), "Time = زمان / ساعت."),
                    blank("en_a1_u3_l6_q2", "How ___ are you?", "چند سالت است؟", "old", listOf("time", "five", "ten"), "How old are you? = چند سالت است؟"),
                    listen("en_a1_u3_l6_q3", "I have four books and two cats", "من چهار کتاب و دو گربه دارم", listOf("ساعت چهار است", "او دو سیب دارد", "پنج سگ در خانه"), "شمارش و جمع اسامی در یک جمله واقعی."),
                    build("en_a1_u3_l6_q4", "او سی ساله است", listOf("He", "is", "thirty", "years", "old"), listOf("am", "have"), "برای بیان سن همیشه فعل To Be می‌آید."),
                    speak("en_a1_u3_l6_q5", "What time is it? It is nine o'clock", "ساعت چند است؟ ساعت نه است", "پرسش و پاسخ ساعت را روان بگو!")
                )
            )
        ),
        timedExercises = listOf(
            chooseMeaning("en_a1_u3_t1", "Seven", "هفت (۷)", listOf("شش (۶)", "هشت (۸)", "نه (۹)"), "Seven = ۷."),
            blank("en_a1_u3_t2", "She ___ ten years old.", "او ده ساله است.", "is", listOf("am", "are", "have"), "با She فعل is می‌آید."),
            blank("en_a1_u3_t3", "Four ___", "چهار سیب", "apples", listOf("apple", "is", "one"), "جمع apple با s."),
            build("en_a1_u3_t4", "ساعت سه است", listOf("It", "is", "three", "o'clock"), listOf("are", "two"), "It is + عدد + o'clock."),
            chooseMeaning("en_a1_u3_t5", "Fifty", "پنجاه (۵۰)", listOf("بیست (۲۰)", "سی (۳۰)", "صد (۱۰۰)"), "Fifty = ۵۰.")
        )
    )

    // =========================================================================
    // UNIT 4: خانواده من و مالکیت (Mom/Dad -> Sister/Brother -> my/your/his/her)
    // =========================================================================
    private fun unit4FamilyAndPossessives() = UnitItem(
        id = "en_a1_u4",
        number = 4,
        titleFa = "خانواده من و مالکیت",
        subtitleFa = "مادر، پدر، خواهر، برادر و صفات ملکی my / your / his / her",
        grammarGuideFa = "صفات ملکی قبل از اسم می‌آیند: my (مال من)، your (مال تو)، his (مال او آقا)، her (مال او خانم). مثال: my mother (مادر من)، her brother (برادر او).",
        timedChallengeTitleFa = "چالش تایمی یونیت ۴: خانواده من",
        timedChallengeSeconds = 85,
        lessons = listOf(
            LessonItem(
                id = "en_a1_u4_l1", unitId = "en_a1_u4", orderIndex = 0,
                titleFa = "مادر و پدر", topicFa = "Mother, Father, Baby, Family",
                iconType = LessonIconType.STAR,
                exercises = listOf(
                    newWord("en_a1_u4_l1_q1", "Mother", "مادر", listOf("پدر", "برادر", "دوست"), "Mother = مادر (به صورت صمیمی: Mom)."),
                    newWord("en_a1_u4_l1_q2", "Father", "پدر", listOf("مادر", "نوزاد", "خواهر"), "Father = پدر (به صورت صمیمی: Dad)."),
                    match("en_a1_u4_l1_q3", listOf("Mother" to "مادر", "Father" to "پدر", "Baby" to "نوزاد", "Family" to "خانواده")),
                    listen("en_a1_u4_l1_q4", "My family", "خانواده من", listOf("پدر من", "دوست من", "کتاب من"), "My = مالِ من."),
                    build("en_a1_u4_l1_q5", "این مادر من است", listOf("This", "is", "my", "mother"), listOf("father", "are"), "This is = این است.")
                )
            ),
            LessonItem(
                id = "en_a1_u4_l2", unitId = "en_a1_u4", orderIndex = 1,
                titleFa = "خواهر و برادر", topicFa = "Sister, Brother, Son, Daughter",
                iconType = LessonIconType.BOOK,
                exercises = listOf(
                    newWord("en_a1_u4_l2_q1", "Sister", "خواهر", listOf("برادر", "مادر", "پسر"), "Sister = خواهر."),
                    newWord("en_a1_u4_l2_q2", "Brother", "برادر", listOf("خواهر", "پدر", "دختر"), "Brother = برادر."),
                    match("en_a1_u4_l2_q3", listOf("Sister" to "خواهر", "Brother" to "برادر", "Son" to "پسر (فرزند)", "Daughter" to "دختر (فرزند)")),
                    blank("en_a1_u4_l2_q4", "I ___ one sister.", "من یک خواهر دارم.", "have", listOf("am", "is", "are"), "فعل have یعنی «داشتن»."),
                    build("en_a1_u4_l2_q5", "من دو برادر دارم", listOf("I", "have", "two", "brothers"), listOf("brother", "am"), "چون دو نفر هستند brother جمع (brothers) می‌شود.")
                )
            ),
            LessonItem(
                id = "en_a1_u4_l3", unitId = "en_a1_u4", orderIndex = 2,
                titleFa = "مال من و مال تو", topicFa = "my, your, his, her",
                iconType = LessonIconType.GRAMMAR,
                exercises = listOf(
                    newWord("en_a1_u4_l3_q1", "His", "مال او (آقا)", listOf("مال او (خانم)", "مال من", "مال تو"), "His name = اسم او (برای پسر/مرد)."),
                    newWord("en_a1_u4_l3_q2", "Her", "مال او (خانم)", listOf("مال او (آقا)", "مال ما", "مال من"), "Her name = اسم او (برای دختر/زن)."),
                    match("en_a1_u4_l3_q3", listOf("My" to "مال من", "Your" to "مال تو", "His" to "مال او (آقا)", "Her" to "مال او (خانم)")),
                    blank("en_a1_u4_l3_q4", "This is my sister. ___ name is Sara.", "این خواهرم است. اسمش سارا است.", "Her", listOf("His", "My", "You"), "چون خواهر خانم است، از Her استفاده می‌کنیم."),
                    build("en_a1_u4_l3_q5", "پدر او مهربان است", listOf("His", "father", "is", "kind"), listOf("Her", "are"), "kind = مهربان.")
                )
            ),
            LessonItem(
                id = "en_a1_u4_l4", unitId = "en_a1_u4", orderIndex = 3,
                titleFa = "پدربزرگ، مادربزرگ و 's", topicFa = "Grandfather, Grandmother, 's",
                iconType = LessonIconType.HEADPHONES,
                exercises = listOf(
                    newWord("en_a1_u4_l4_q1", "Grandmother", "مادربزرگ", listOf("پدربزرگ", "مادر", "خاله"), "Grand + mother = مادربزرگ."),
                    newWord("en_a1_u4_l4_q2", "Grandfather", "پدربزرگ", listOf("مادربزرگ", "پدر", "عمو"), "Grand + father = پدربزرگ."),
                    match("en_a1_u4_l4_q3", listOf("Grandmother" to "مادربزرگ", "Grandfather" to "پدربزرگ", "Uncle" to "عمو / دایی", "Aunt" to "عمه / خاله")),
                    blank("en_a1_u4_l4_q4", "This is ___ book.", "این کتاب علی است.", "Ali's", listOf("Ali", "is", "his"), "برای نشان دادن مالکیت یک فرد، 's به انتهای اسمش می‌چسبانیم."),
                    listen("en_a1_u4_l4_q5", "My mother is happy", "مادر من خوشحال است", listOf("پدر من غمگین است", "خواهر من اینجاست", "مادربزرگ من مهربان است"), "ترکیب ساده صفت ملکی + عضو خانواده + صفت.")
                )
            ),
            LessonItem(
                id = "en_a1_u4_l5", unitId = "en_a1_u4", orderIndex = 4,
                titleFa = "معرفی خانواده من", topicFa = "کاربرد عملی اعضای خانواده",
                iconType = LessonIconType.CHAT,
                exercises = listOf(
                    chooseMeaning("en_a1_u4_l5_q1", "Our family", "خانواده ما", listOf("خانواده من", "خانواده آن‌ها", "برادر من"), "Our = مال ما."),
                    blank("en_a1_u4_l5_q2", "That is ___ sister.", "آن خواهر سارا است.", "Sara's", listOf("Sara", "she", "are"), "Sara's sister = خواهر سارا."),
                    build("en_a1_u4_l5_q3", "من خانواده بزرگی دارم", listOf("I", "have", "a", "big", "family"), listOf("am", "is"), "big = بزرگ."),
                    type("en_a1_u4_l5_q4", "مادر من", "My mother", listOf("my mother", "my mom"), "My ...", "عالی و کوتاه!"),
                    speak("en_a1_u4_l5_q5", "I love my family", "من خانواده‌ام را دوست دارم", "تلفظ نرم love my family.")
                )
            ),
            LessonItem(
                id = "en_a1_u4_l6", unitId = "en_a1_u4", orderIndex = 5,
                titleFa = "آزمون استادی یونیت ۴", topicFa = "تسلط بر خانواده و صفات ملکی",
                iconType = LessonIconType.TROPHY,
                exercises = listOf(
                    reverseEn("en_a1_u4_l6_q1", "خانواده", "Family", listOf("Mother", "Sister", "Uncle"), "Family = خانواده."),
                    blank("en_a1_u4_l6_q2", "This is my brother. ___ name is Reza.", "این برادرم است. اسمش رضا است.", "His", listOf("Her", "My", "Your"), "چون برادر آقا است از His استفاده می‌کنیم."),
                    listen("en_a1_u4_l6_q3", "My grandmother is very kind", "مادربزرگ من خیلی مهربان است", listOf("پدربزرگ من خوشحال است", "خواهر من دانشجو است", "پدر من اینجاست"), "kind = مهربان."),
                    build("en_a1_u4_l6_q4", "من یک خواهر و دو برادر دارم", listOf("I", "have", "one", "sister", "and", "two", "brothers"), listOf("am", "brother"), "دقت کن sister مفرد و brothers جمع است!"),
                    speak("en_a1_u4_l6_q5", "This is my family and my mother is happy", "این خانواده من است و مادرم خوشحال است", "تلفظ روان و گرم!")
                )
            )
        ),
        timedExercises = listOf(
            chooseMeaning("en_a1_u4_t1", "Brother", "برادر", listOf("خواهر", "پدر", "عمو"), "Brother = برادر."),
            blank("en_a1_u4_t2", "He is my brother. ___ name is Amir.", "او برادرم است. اسمش امیر است.", "His", listOf("Her", "My", "She"), "برای آقا از His استفاده می‌کنیم."),
            blank("en_a1_u4_t3", "I ___ two sisters.", "من دو خواهر دارم.", "have", listOf("am", "is", "are"), "I have = من دارم."),
            build("en_a1_u4_t4", "این پدر من است", listOf("This", "is", "my", "father"), listOf("mother", "are"), "This is my father."),
            chooseMeaning("en_a1_u4_t5", "Grandmother", "مادربزرگ", listOf("پدربزرگ", "خاله", "خواهر"), "Grandmother = مادربزرگ.")
        )
    )

    // =========================================================================
    // UNIT 5: آب، نان، غذا و سفارش ساده در کافه
    // =========================================================================
    private fun unit5WaterFoodAndCafe() = UnitItem(
        id = "en_a1_u5",
        number = 5,
        titleFa = "آب، نان، غذا و کافه",
        subtitleFa = "خوراکی‌ها و نوشیدنی‌های پایه و سفارش مودبانه در کافه",
        grammarGuideFa = "در کافه برای سفارش مودبانه می‌توانی کوتاه بگویی «Tea, please» یا کامل‌تر بگویی «I would like tea, please» (لطفاً چای می‌خواهم).",
        timedChallengeTitleFa = "چالش تایمی یونیت ۵: سفارش در کافه",
        timedChallengeSeconds = 85,
        lessons = listOf(
            LessonItem(
                id = "en_a1_u5_l1", unitId = "en_a1_u5", orderIndex = 0,
                titleFa = "آب، نان، چای و قهوه", topicFa = "Water, Bread, Tea, Coffee",
                iconType = LessonIconType.STAR,
                exercises = listOf(
                    newWord("en_a1_u5_l1_q1", "Water", "آب", listOf("چای", "نان", "قهوه"), "Water = آب."),
                    newWord("en_a1_u5_l1_q2", "Bread", "نان", listOf("آب", "قهوه", "سیب"), "Bread = نان."),
                    match("en_a1_u5_l1_q3", listOf("Water" to "آب", "Bread" to "نان", "Tea" to "چای", "Coffee" to "قهوه")),
                    listen("en_a1_u5_l1_q4", "Water, please", "آب، لطفاً", listOf("چای، ممنون", "نان و قهوه", "صبح بخیر"), "ساده‌ترین راه درخواست آب در کافه!"),
                    build("en_a1_u5_l1_q5", "چای و نان، لطفاً", listOf("Tea", "and", "bread", "please"), listOf("water", "no"), "کلمه and به معنی «و» است.")
                )
            ),
            LessonItem(
                id = "en_a1_u5_l2", unitId = "en_a1_u5", orderIndex = 1,
                titleFa = "صبحانه و میوه", topicFa = "Milk, Egg, Cheese, Apple",
                iconType = LessonIconType.BOOK,
                exercises = listOf(
                    newWord("en_a1_u5_l2_q1", "Milk", "شیر", listOf("پنیر", "تخم‌مرغ", "آب"), "Milk = شیر."),
                    newWord("en_a1_u5_l2_q2", "Cheese", "پنیر", listOf("شیر", "نان", "چای"), "Cheese = پنیر."),
                    match("en_a1_u5_l2_q3", listOf("Milk" to "شیر", "Egg" to "تخم‌مرغ", "Cheese" to "پنیر", "Apple" to "سیب")),
                    listen("en_a1_u5_l2_q4", "Bread and cheese", "نان و پنیر", listOf("شیر و سیب", "چای و قهوه", "تخم‌مرغ و آب"), "ترکیب آشنای صبحانه!"),
                    build("en_a1_u5_l2_q5", "شیر و دو سیب", listOf("Milk", "and", "two", "apples"), listOf("apple", "tea"), "باز هم جمع با s را تمرین کردی!")
                )
            ),
            LessonItem(
                id = "en_a1_u5_l3", unitId = "en_a1_u5", orderIndex = 2,
                titleFa = "غذا و داغ و سرد", topicFa = "Rice, Soup, Hot, Cold",
                iconType = LessonIconType.GRAMMAR,
                exercises = listOf(
                    newWord("en_a1_u5_l3_q1", "Hot", "داغ / گرم", listOf("سرد", "خوب", "بزرگ"), "Hot tea = چای داغ."),
                    newWord("en_a1_u5_l3_q2", "Cold", "سرد", listOf("داغ", "تازه", "کوچک"), "Cold water = آب سرد."),
                    match("en_a1_u5_l3_q3", listOf("Rice" to "برنج", "Soup" to "سوپ", "Hot" to "داغ", "Cold" to "سرد")),
                    blank("en_a1_u5_l3_q4", "The tea ___ hot.", "چای داغ است.", "is", listOf("are", "am", "have"), "The tea مفرد است و فعل is می‌گیرد."),
                    build("en_a1_u5_l3_q5", "آب سرد، لطفاً", listOf("Cold", "water", "please"), listOf("hot", "tea"), "در انگلیسی صفت (Cold) همیشه قبل از اسم (water) می‌آید!")
                )
            ),
            LessonItem(
                id = "en_a1_u5_l4", unitId = "en_a1_u5", orderIndex = 3,
                titleFa = "سفارش مودبانه در کافه", topicFa = "Cup, Glass, I would like",
                iconType = LessonIconType.HEADPHONES,
                exercises = listOf(
                    newWord("en_a1_u5_l4_q1", "Cup", "فنجان", listOf("لیوان", "منو", "نان"), "A cup of tea = یک فنجان چای."),
                    newWord("en_a1_u5_l4_q2", "Glass", "لیوان", listOf("فنجان", "سوپ", "شیر"), "A glass of water = یک لیوان آب."),
                    match("en_a1_u5_l4_q3", listOf("Cup" to "فنجان", "Glass" to "لیوان", "Menu" to "منو", "Bill" to "صورت‌حساب")),
                    blank("en_a1_u5_l4_q4", "I ___ like a cup of tea, please.", "لطفاً یک فنجان چای می‌خواهم.", "would", listOf("am", "is", "are"), "I would like = مایلم / می‌خواهم (بسیار مودبانه)."),
                    build("en_a1_u5_l4_q5", "یک لیوان آب، لطفاً", listOf("A", "glass", "of", "water", "please"), listOf("cup", "tea"), "عبارت بسیار پرکاربرد در هر کافه و رستورانی.")
                )
            ),
            LessonItem(
                id = "en_a1_u5_l5", unitId = "en_a1_u5", orderIndex = 4,
                titleFa = "مکالمه در رستوران", topicFa = "سفارش و صورت‌حساب",
                iconType = LessonIconType.CHAT,
                exercises = listOf(
                    newWord("en_a1_u5_l5_q1", "Delicious", "خوشمزه", listOf("سرد", "داغ", "لیوان"), "The soup is delicious = سوپ خوشمزه است."),
                    listen("en_a1_u5_l5_q2", "I would like coffee, please", "لطفاً قهوه می‌خواهم", listOf("آب سرد می‌خواهم", "منو لطفاً", "نان و پنیر"), "سفارش مودبانه با I would like."),
                    build("en_a1_u5_l5_q3", "صورت‌حساب، لطفاً", listOf("The", "bill", "please"), listOf("menu", "cup"), "در پایان غذا می‌گوییم: The bill, please."),
                    type("en_a1_u5_l5_q4", "چای داغ", "Hot tea", listOf("hot tea"), "صفت قبل از اسم: Hot ...", "آفرین!"),
                    speak("en_a1_u5_l5_q5", "A cup of tea, please", "یک فنجان چای، لطفاً", "نرم و مودبانه بخوان!")
                )
            ),
            LessonItem(
                id = "en_a1_u5_l6", unitId = "en_a1_u5", orderIndex = 5,
                titleFa = "آزمون استادی یونیت ۵", topicFa = "تسلط کامل بر کافه و غذا",
                iconType = LessonIconType.TROPHY,
                exercises = listOf(
                    reverseEn("en_a1_u5_l6_q1", "صورت‌حساب", "Bill", listOf("Menu", "Cup", "Glass"), "Bill = صورت‌حساب."),
                    blank("en_a1_u5_l6_q2", "I would like a ___ of coffee, please.", "لطفاً یک فنجان قهوه می‌خواهم.", "cup", listOf("bread", "hot", "rice"), "برای چای و قهوه از cup (فنجان) استفاده می‌کنیم."),
                    listen("en_a1_u5_l6_q3", "The soup is hot and delicious", "سوپ داغ و خوشمزه است", listOf("آب سرد است", "چای و نان لطفاً", "منو اینجاست"), "توصیف طعم و دمای غذا!"),
                    build("en_a1_u5_l6_q4", "یک لیوان آب سرد می‌خواهم", listOf("I", "would", "like", "a", "glass", "of", "cold", "water"), listOf("cup", "hot"), "سفارش کامل و حرفه‌ای در کافه."),
                    speak("en_a1_u5_l6_q5", "Excuse me, the bill, please, thank you", "ببخشید، صورت‌حساب لطفاً، ممنونم", "عالی! الان راحت در هر کافه‌ای سفارش می‌دهی.")
                )
            )
        ),
        timedExercises = listOf(
            chooseMeaning("en_a1_u5_t1", "Bread", "نان", listOf("آب", "شیر", "برنج"), "Bread = نان."),
            chooseMeaning("en_a1_u5_t2", "Cold", "سرد", listOf("داغ", "خوب", "فنجان"), "Cold = سرد."),
            blank("en_a1_u5_t3", "I ___ like water, please.", "لطفاً آب می‌خواهم.", "would", listOf("am", "is", "have"), "I would like."),
            build("en_a1_u5_t4", "نان و پنیر", listOf("Bread", "and", "cheese"), listOf("milk", "rice"), "Bread and cheese."),
            chooseMeaning("en_a1_u5_t5", "Bill", "صورت‌حساب", listOf("منو", "لیوان", "فنجان"), "Bill = صورت‌حساب.")
        )
    )
}
