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
 * Hand-crafted True-Zero CEFR A1 English Curriculum — Part 2 (Units 6 to 10, 30 Lessons).
 * Continues gently from Colors & Objects -> House & Locations -> Jobs & Places ->
 * Present Simple Daily Routine -> Likes, Can/Can't & A1 Graduation.
 */
internal object EnglishCefrA1Part2 {

    fun units6To10(): List<UnitItem> = listOf(
        unit6ColorsObjectsArticles(),
        unit7HouseAndLocations(),
        unit8JobsAndCityPlaces(),
        unit9DailyRoutinePresentSimple(),
        unit10LikesCanAndGraduation()
    )

    // =========================================================================
    // UNIT 6: رنگ‌ها، اشیای روزمره و a / an / this / that
    // =========================================================================
    private fun unit6ColorsObjectsArticles() = UnitItem(
        id = "en_a1_u6",
        number = 6,
        titleFa = "رنگ‌ها، اشیا و a / an / this / that",
        subtitleFa = "رنگ‌های اصلی، وسایل روزمره، قانون a و an و اشاره نزدیک و دور",
        grammarGuideFa = "قبل از اسم مفردی که با صدای صامت شروع می‌شود a (مثل a book) و قبل از صدای مصوت an (مثل an apple, an egg) می‌آوریم. This برای نزدیک (این) و That برای دور (آن) است.",
        timedChallengeTitleFa = "چالش تایمی یونیت ۶: رنگ‌ها و اشیا",
        timedChallengeSeconds = 85,
        lessons = listOf(
            LessonItem(
                id = "en_a1_u6_l1", unitId = "en_a1_u6", orderIndex = 0,
                titleFa = "رنگ‌های اصلی", topicFa = "Red, Blue, Green, White, Black",
                iconType = LessonIconType.STAR,
                exercises = listOf(
                    newWord("en_a1_u6_l1_q1", "Red", "قرمز", listOf("آبی", "سبز", "سیاه"), "Red = قرمز."),
                    newWord("en_a1_u6_l1_q2", "Blue", "آبی", listOf("قرمز", "سفید", "سبز"), "Blue = آبی."),
                    match("en_a1_u6_l1_q3", listOf("Red" to "قرمز", "Blue" to "آبی", "Green" to "سبز", "Black" to "سیاه")),
                    listen("en_a1_u6_l1_q4", "A red apple", "یک سیب قرمز", listOf("یک فنجان آبی", "یک گربه سیاه", "یک کتاب سبز"), "رنگ (صفت) همیشه قبل از اسم می‌آید: red apple."),
                    build("en_a1_u6_l1_q5", "یک فنجان آبی", listOf("A", "blue", "cup"), listOf("red", "an"), "A blue cup.")
                )
            ),
            LessonItem(
                id = "en_a1_u6_l2", unitId = "en_a1_u6", orderIndex = 1,
                titleFa = "وسایل روزمره", topicFa = "Pen, Bag, Phone, Key",
                iconType = LessonIconType.BOOK,
                exercises = listOf(
                    newWord("en_a1_u6_l2_q1", "Bag", "کیف", listOf("خودکار", "کلید", "گوشی"), "Bag = کیف."),
                    newWord("en_a1_u6_l2_q2", "Phone", "تلفن / گوشی", listOf("کیف", "کتاب", "کلید"), "Phone = تلفن / موبایل."),
                    match("en_a1_u6_l2_q3", listOf("Pen" to "خودکار", "Bag" to "کیف", "Phone" to "گوشی", "Key" to "کلید")),
                    listen("en_a1_u6_l2_q4", "My black bag", "کیف سیاه من", listOf("خودکار قرمز من", "کلید کوچک من", "گوشی سفید من"), "ترتیب: صفت ملکی (My) + رنگ (black) + اسم (bag)."),
                    build("en_a1_u6_l2_q5", "یک خودکار سیاه", listOf("A", "black", "pen"), listOf("white", "an"), "A black pen.")
                )
            ),
            LessonItem(
                id = "en_a1_u6_l3", unitId = "en_a1_u6", orderIndex = 2,
                titleFa = "قانون ساده a و an", topicFa = "A book / An apple / An egg",
                iconType = LessonIconType.GRAMMAR,
                exercises = listOf(
                    newWord("en_a1_u6_l3_q1", "Orange", "پرتقال", listOf("سیب", "تخم‌مرغ", "کیف"), "Orange با صدای مصوت شروع می‌شود، پس an می‌گیرد: an orange."),
                    blank("en_a1_u6_l3_q2", "I have ___ apple.", "من یک سیب دارم.", "an", listOf("a", "are", "two"), "چون apple با صدای مصوت شروع می‌شود، an می‌گیرد."),
                    blank("en_a1_u6_l3_q3", "This is ___ book.", "این یک کتاب است.", "a", listOf("an", "is", "are"), "چون book با صدای صامت b شروع می‌شود، a می‌گیرد."),
                    blank("en_a1_u6_l3_q4", "I want ___ egg.", "من یک تخم‌مرغ می‌خواهم.", "an", listOf("a", "two", "am"), "egg با صدای مصوت شروع می‌شود: an egg."),
                    build("en_a1_u6_l3_q5", "یک پرتقال و یک کتاب", listOf("An", "orange", "and", "a", "book"), listOf("the", "two"), "تفاوت زیبای An orange و a book!")
                )
            ),
            LessonItem(
                id = "en_a1_u6_l4", unitId = "en_a1_u6", orderIndex = 3,
                titleFa = "این و آن (This / That)", topicFa = "This / That + Big / Small",
                iconType = LessonIconType.CHAT,
                exercises = listOf(
                    newWord("en_a1_u6_l4_q1", "Big", "بزرگ", listOf("کوچک", "سرد", "قرمز"), "Big = بزرگ."),
                    newWord("en_a1_u6_l4_q2", "Small", "کوچک", listOf("بزرگ", "داغ", "خوب"), "Small = کوچک."),
                    match("en_a1_u6_l4_q3", listOf("This" to "این (نزدیک)", "That" to "آن (دور)", "Big" to "بزرگ", "Small" to "کوچک")),
                    blank("en_a1_u6_l4_q4", "___ is my phone.", "این گوشی من است.", "This", listOf("Are", "Am", "Two"), "برای اشاره به چیز نزدیک از This استفاده می‌کنیم."),
                    build("en_a1_u6_l4_q5", "آن کیف کوچک است", listOf("That", "bag", "is", "small"), listOf("big", "are"), "That bag = آن کیف.")
                )
            ),
            LessonItem(
                id = "en_a1_u6_l5", unitId = "en_a1_u6", orderIndex = 4,
                titleFa = "توصیف وسایل من", topicFa = "کاربرد رنگ‌ها، اشیا و a/an",
                iconType = LessonIconType.CHAT,
                exercises = listOf(
                    chooseMeaning("en_a1_u6_l5_q1", "White", "سفید", listOf("سیاه", "سبز", "آبی"), "White = سفید."),
                    blank("en_a1_u6_l5_q2", "That is ___ orange.", "آن یک پرتقال است.", "an", listOf("a", "are", "two"), "An orange."),
                    listen("en_a1_u6_l5_q3", "This is my green pen", "این خودکار سبز من است", listOf("آن کیف سیاه من است", "این گوشی سفید است", "دو کلید بزرگ"), "ترکیب کامل یونیت ۶!"),
                    type("en_a1_u6_l5_q4", "یک سیب قرمز", "A red apple", listOf("a red apple"), "A red ...", "چون red با صامت r شروع می‌شود، قبل از red حرف a می‌آید!"),
                    speak("en_a1_u6_l5_q5", "This is my big bag", "این کیف بزرگ من است", "تلفظ واضح This و big bag.")
                )
            ),
            LessonItem(
                id = "en_a1_u6_l6", unitId = "en_a1_u6", orderIndex = 5,
                titleFa = "آزمون استادی یونیت ۶", topicFa = "تسلط بر رنگ‌ها، اشیا و a/an",
                iconType = LessonIconType.TROPHY,
                exercises = listOf(
                    reverseEn("en_a1_u6_l6_q1", "کلید", "Key", listOf("Bag", "Pen", "Phone"), "Key = کلید."),
                    blank("en_a1_u6_l6_q2", "I have ___ orange and a blue pen.", "من یک پرتقال و یک خودکار آبی دارم.", "an", listOf("a", "are", "two"), "قبل از صدای مصوت orange همیشه an می‌آید."),
                    listen("en_a1_u6_l6_q3", "That big bag is white", "آن کیف بزرگ سفید است", listOf("این خودکار کوچک سیاه است", "گوشی من قرمز است", "یک سیب سبز"), "ترکیب اشاره دور، اندازه و رنگ."),
                    build("en_a1_u6_l6_q4", "این گوشی سیاه من است", listOf("This", "is", "my", "black", "phone"), listOf("that", "white"), "This is my black phone."),
                    speak("en_a1_u6_l6_q5", "This is an apple and that is a red book", "این یک سیب است و آن یک کتاب قرمز است", "تفاوت زیبای This/That و an/a!")
                )
            )
        ),
        timedExercises = listOf(
            chooseMeaning("en_a1_u6_t1", "Green", "سبز", listOf("قرمز", "آبی", "سفید"), "Green = سبز."),
            blank("en_a1_u6_t2", "I have ___ egg.", "من یک تخم‌مرغ دارم.", "an", listOf("a", "two", "are"), "An egg."),
            blank("en_a1_u6_t3", "My phone ___ black.", "گوشی من سیاه است.", "is", listOf("are", "am", "an"), "My phone مفرد است."),
            build("en_a1_u6_t4", "آن کتاب بزرگ است", listOf("That", "book", "is", "big"), listOf("small", "are"), "That book is big."),
            chooseMeaning("en_a1_u6_t5", "Key", "کلید", listOf("کیف", "خودکار", "گوشی"), "Key = کلید.")
        )
    )

    // =========================================================================
    // UNIT 7: خانه، اتاق‌ها و There is / There are + in / on / under
    // =========================================================================
    private fun unit7HouseAndLocations() = UnitItem(
        id = "en_a1_u7",
        number = 7,
        titleFa = "خانه، اتاق‌ها و مکان اشیا",
        subtitleFa = "اتاق‌ها، وسایل ساده خانه، There is / There are و in / on / under",
        grammarGuideFa = "برای بیان وجود یک چیز مفرد از There is (مثلاً There is a bed) و برای چند چیز جمع از There are (مثلاً There are two chairs) استفاده می‌کنیم. in = داخل، on = روی، under = زیر.",
        timedChallengeTitleFa = "چالش تایمی یونیت ۷: خانه من",
        timedChallengeSeconds = 85,
        lessons = listOf(
            LessonItem(
                id = "en_a1_u7_l1", unitId = "en_a1_u7", orderIndex = 0,
                titleFa = "اتاق‌های خانه", topicFa = "House, Room, Kitchen, Bedroom",
                iconType = LessonIconType.STAR,
                exercises = listOf(
                    newWord("en_a1_u7_l1_q1", "House", "خانه", listOf("اتاق", "آشپزخانه", "میز"), "House = خانه."),
                    newWord("en_a1_u7_l1_q2", "Kitchen", "آشپزخانه", listOf("اتاق خواب", "پنجره", "در"), "Kitchen = آشپزخانه."),
                    match("en_a1_u7_l1_q3", listOf("House" to "خانه", "Room" to "اتاق", "Kitchen" to "آشپزخانه", "Bedroom" to "اتاق خواب")),
                    listen("en_a1_u7_l1_q4", "My house is big", "خانه من بزرگ است", listOf("اتاق من کوچک است", "آشپزخانه سفید است", "این یک صندلی است"), "جمله ساده توصیف خانه."),
                    build("en_a1_u7_l1_q5", "یک آشپزخانه سفید", listOf("A", "white", "kitchen"), listOf("black", "rooms"), "A white kitchen.")
                )
            ),
            LessonItem(
                id = "en_a1_u7_l2", unitId = "en_a1_u7", orderIndex = 1,
                titleFa = "وسایل ساده خانه", topicFa = "Table, Chair, Door, Window",
                iconType = LessonIconType.BOOK,
                exercises = listOf(
                    newWord("en_a1_u7_l2_q1", "Table", "میز", listOf("صندلی", "تخت", "پنجره"), "Table = میز."),
                    newWord("en_a1_u7_l2_q2", "Chair", "صندلی", listOf("میز", "در", "اتاق"), "Chair = صندلی."),
                    match("en_a1_u7_l2_q3", listOf("Table" to "میز", "Chair" to "صندلی", "Door" to "در", "Window" to "پنجره")),
                    listen("en_a1_u7_l2_q4", "Two big windows", "دو پنجره بزرگ", listOf("یک در کوچک", "سه صندلی قرمز", "یک میز سفید"), "عدد + صفت + اسم جمع."),
                    build("en_a1_u7_l2_q5", "در بزرگ است", listOf("The", "door", "is", "big"), listOf("are", "small"), "The door is big.")
                )
            ),
            LessonItem(
                id = "en_a1_u7_l3", unitId = "en_a1_u7", orderIndex = 2,
                titleFa = "وجود داشتن (There is / are)", topicFa = "Bed, Lamp, Sofa",
                iconType = LessonIconType.GRAMMAR,
                exercises = listOf(
                    newWord("en_a1_u7_l3_q1", "Bed", "تخت‌خواب", listOf("مبل", "چراغ", "میز"), "Bed = تخت‌خواب."),
                    newWord("en_a1_u7_l3_q2", "Sofa", "مبل", listOf("تخت‌خواب", "صندلی", "پنجره"), "Sofa = مبل."),
                    blank("en_a1_u7_l3_q3", "There ___ a bed in my room.", "یک تخت در اتاقم هست.", "is", listOf("are", "am", "have"), "چون a bed مفرد است، There is می‌آید."),
                    blank("en_a1_u7_l3_q4", "There ___ two chairs.", "دو صندلی وجود دارد.", "are", listOf("is", "am", "a"), "چون two chairs جمع است، There are می‌آید."),
                    build("en_a1_u7_l3_q5", "یک مبل در اتاق هست", listOf("There", "is", "a", "sofa", "in", "the", "room"), listOf("are", "on"), "There is a sofa...")
                )
            ),
            LessonItem(
                id = "en_a1_u7_l4", unitId = "en_a1_u7", orderIndex = 3,
                titleFa = "کجاست؟ (in / on / under)", topicFa = "In, On, Under, Near",
                iconType = LessonIconType.HEADPHONES,
                exercises = listOf(
                    newWord("en_a1_u7_l4_q1", "On", "رویِ", listOf("داخلِ", "زیرِ", "کنارِ"), "On the table = روی میز."),
                    newWord("en_a1_u7_l4_q2", "Under", "زیرِ", listOf("رویِ", "داخلِ", "از"), "Under the bed = زیر تخت."),
                    match("en_a1_u7_l4_q3", listOf("In" to "داخلِ", "On" to "رویِ", "Under" to "زیرِ", "Near" to "نزدیکِ")),
                    blank("en_a1_u7_l4_q4", "The book is ___ the table.", "کتاب روی میز است.", "on", listOf("in", "am", "is"), "روی سطح میز: on the table."),
                    build("en_a1_u7_l4_q5", "گربه زیر صندلی است", listOf("The", "cat", "is", "under", "the", "chair"), listOf("on", "are"), "Under the chair = زیر صندلی.")
                )
            ),
            LessonItem(
                id = "en_a1_u7_l5", unitId = "en_a1_u7", orderIndex = 4,
                titleFa = "توصیف اتاق من", topicFa = "کاربرد There is/are و حروف اضافه مکان",
                iconType = LessonIconType.CHAT,
                exercises = listOf(
                    newWord("en_a1_u7_l5_q1", "Lamp", "چراغ / آباژور", listOf("پنجره", "در", "مبل"), "Lamp = چراغ."),
                    blank("en_a1_u7_l5_q2", "My keys are ___ the bag.", "کلیدهایم داخل کیف هستند.", "in", listOf("on", "under", "is"), "داخل کیف: in the bag."),
                    listen("en_a1_u7_l5_q3", "There is a lamp on the table", "یک چراغ روی میز هست", listOf("یک گربه زیر میز هست", "دو صندلی در اتاق هست", "پنجره بزرگ است"), "جمله کامل و روان A1!"),
                    type("en_a1_u7_l5_q4", "روی میز", "On the table", listOf("on the table"), "On the ...", "کوتاه و دقیق!"),
                    speak("en_a1_u7_l5_q5", "There is a bed in my room", "یک تخت در اتاقم هست", "آرام و شمرده بخوان.")
                )
            ),
            LessonItem(
                id = "en_a1_u7_l6", unitId = "en_a1_u7", orderIndex = 5,
                titleFa = "آزمون استادی یونیت ۷", topicFa = "تسلط بر خانه، اتاق‌ها و مکان اشیا",
                iconType = LessonIconType.TROPHY,
                exercises = listOf(
                    reverseEn("en_a1_u7_l6_q1", "آشپزخانه", "Kitchen", listOf("Bedroom", "Window", "Table"), "Kitchen = آشپزخانه."),
                    blank("en_a1_u7_l6_q2", "There ___ two lamps on the table.", "دو چراغ روی میز هست.", "are", listOf("is", "am", "in"), "چون two lamps جمع است از There are استفاده می‌کنیم."),
                    listen("en_a1_u7_l6_q3", "My phone is under the sofa", "گوشی من زیر مبل است", listOf("کتاب روی صندلی است", "کلید داخل کیف است", "اتاق خواب بزرگ است"), "under = زیرِ."),
                    build("en_a1_u7_l6_q4", "یک صندلی نزدیک پنجره هست", listOf("There", "is", "a", "chair", "near", "the", "window"), listOf("are", "under"), "There is + a chair + near the window."),
                    speak("en_a1_u7_l6_q5", "There is a big table in my kitchen", "یک میز بزرگ در آشپزخانه‌ام هست", "با اعتمادبه‌نفس خانه‌ات را توصیف کن!")
                )
            )
        ),
        timedExercises = listOf(
            chooseMeaning("en_a1_u7_t1", "Window", "پنجره", listOf("در", "میز", "تخت"), "Window = پنجره."),
            blank("en_a1_u7_t2", "There ___ a table in the kitchen.", "یک میز در آشپزخانه هست.", "is", listOf("are", "am", "in"), "مفرد = There is."),
            blank("en_a1_u7_t3", "There ___ three rooms.", "سه اتاق وجود دارد.", "are", listOf("is", "am", "on"), "جمع = There are."),
            blank("en_a1_u7_t4", "The pen is ___ the bag.", "خودکار داخل کیف است.", "in", listOf("under", "is", "are"), "in = داخل."),
            build("en_a1_u7_t5", "کتاب روی میز است", listOf("The", "book", "is", "on", "the", "table"), listOf("under", "are"), "The book is on the table.")
        )
    )

    // =========================================================================
    // UNIT 8: شغل‌ها و مکان‌های شهر (Teacher, Doctor, School, Hospital, Work)
    // =========================================================================
    private fun unit8JobsAndCityPlaces() = UnitItem(
        id = "en_a1_u8",
        number = 8,
        titleFa = "شغل‌ها و مکان‌های شهر",
        subtitleFa = "معرفی مشاغل پایه، مکان‌های شهر و محل کار (work in / at)",
        grammarGuideFa = "قبل از شغل مفرد همیشه a یا an می‌آوریم (She is a doctor / He is an engineer). برای بیان محل کار از work in یا work at استفاده می‌کنیم.",
        timedChallengeTitleFa = "چالش تایمی یونیت ۸: شغل‌ها و شهر",
        timedChallengeSeconds = 85,
        lessons = listOf(
            LessonItem(
                id = "en_a1_u8_l1", unitId = "en_a1_u8", orderIndex = 0,
                titleFa = "شغل‌های پایه", topicFa = "Teacher, Doctor, Nurse, Driver",
                iconType = LessonIconType.STAR,
                exercises = listOf(
                    newWord("en_a1_u8_l1_q1", "Teacher", "معلم", listOf("پزشک", "پرستار", "راننده"), "Teacher = معلم."),
                    newWord("en_a1_u8_l1_q2", "Doctor", "پزشک", listOf("معلم", "دانشجو", "دوست"), "Doctor = پزشک."),
                    match("en_a1_u8_l1_q3", listOf("Teacher" to "معلم", "Doctor" to "پزشک", "Nurse" to "پرستار", "Driver" to "راننده")),
                    listen("en_a1_u8_l1_q4", "She is a doctor", "او یک پزشک است", listOf("او یک معلم است", "او یک راننده است", "من دانشجو هستم"), "قبل از شغل مفرد a یادت نرود!"),
                    build("en_a1_u8_l1_q5", "پدر من معلم است", listOf("My", "father", "is", "a", "teacher"), listOf("an", "are"), "در انگلیسی قبل از teacher حرف a می‌آوریم.")
                )
            ),
            LessonItem(
                id = "en_a1_u8_l2", unitId = "en_a1_u8", orderIndex = 1,
                titleFa = "شغل‌های بیشتر با a و an", topicFa = "Engineer, Artist, Chef, Worker",
                iconType = LessonIconType.GRAMMAR,
                exercises = listOf(
                    newWord("en_a1_u8_l2_q1", "Engineer", "مهندس", listOf("هنرمند", "سرآشپز", "پزشک"), "Engineer با صدای مصوت شروع می‌شود: an engineer."),
                    newWord("en_a1_u8_l2_q2", "Artist", "هنرمند", listOf("مهندس", "معلم", "پرستار"), "Artist با صدای مصوت شروع می‌شود: an artist."),
                    match("en_a1_u8_l2_q3", listOf("Engineer" to "مهندس", "Artist" to "هنرمند", "Chef" to "سرآشپز", "Worker" to "کارگر / کارمند")),
                    blank("en_a1_u8_l2_q4", "My brother is ___ engineer.", "برادرم مهندس است.", "an", listOf("a", "are", "in"), "چون engineer با مصوت شروع می‌شود، an می‌گیرد."),
                    build("en_a1_u8_l2_q5", "او یک هنرمند است", listOf("She", "is", "an", "artist"), listOf("a", "are"), "She is an artist.")
                )
            ),
            LessonItem(
                id = "en_a1_u8_l3", unitId = "en_a1_u8", orderIndex = 2,
                titleFa = "مکان‌های شهر", topicFa = "School, Hospital, Park, Shop",
                iconType = LessonIconType.BOOK,
                exercises = listOf(
                    newWord("en_a1_u8_l3_q1", "School", "مدرسه", listOf("بیمارستان", "پارک", "مغازه"), "School = مدرسه."),
                    newWord("en_a1_u8_l3_q2", "Hospital", "بیمارستان", listOf("مدرسه", "خانه", "دفتر"), "Hospital = بیمارستان."),
                    match("en_a1_u8_l3_q3", listOf("School" to "مدرسه", "Hospital" to "بیمارستان", "Park" to "پارک", "Shop" to "مغازه")),
                    listen("en_a1_u8_l3_q4", "The park is near my house", "پارک نزدیک خانه من است", listOf("مدرسه بزرگ است", "بیمارستان دور است", "مغازه کوچک است"), "واژه near را از یونیت ۷ به یاد داری!"),
                    build("en_a1_u8_l3_q5", "یک مدرسه بزرگ", listOf("A", "big", "school"), listOf("an", "small"), "A big school.")
                )
            ),
            LessonItem(
                id = "en_a1_u8_l4", unitId = "en_a1_u8", orderIndex = 3,
                titleFa = "کجا کار می‌کنی؟", topicFa = "Work, Office, City",
                iconType = LessonIconType.HEADPHONES,
                exercises = listOf(
                    newWord("en_a1_u8_l4_q1", "Work", "کار کردن", listOf("خوابیدن", "خانه", "مدرسه"), "I work = من کار می‌کنم."),
                    newWord("en_a1_u8_l4_q2", "Office", "دفتر کار", listOf("پارک", "مغازه", "آشپزخانه"), "An office = یک دفتر کار."),
                    blank("en_a1_u8_l4_q3", "I ___ in a shop.", "من در یک مغازه کار می‌کنم.", "work", listOf("am", "is", "are"), "با I شکل ساده فعل (work) می‌آید."),
                    blank("en_a1_u8_l4_q4", "She works in ___ hospital.", "او در یک بیمارستان کار می‌کند.", "a", listOf("an", "are", "two"), "hospital با صدای h صامت شروع می‌شود پس a می‌گیرد."),
                    build("en_a1_u8_l4_q5", "من در یک دفتر کار می‌کنم", listOf("I", "work", "in", "an", "office"), listOf("a", "am"), "office با صدای مصوت است: an office.")
                )
            ),
            LessonItem(
                id = "en_a1_u8_l5", unitId = "en_a1_u8", orderIndex = 4,
                titleFa = "شغل و شهر من", topicFa = "گفتگو درباره شغل و محل کار",
                iconType = LessonIconType.CHAT,
                exercises = listOf(
                    newWord("en_a1_u8_l5_q1", "City", "شهر", listOf("خانه", "کشور", "پارک"), "City = شهر."),
                    blank("en_a1_u8_l5_q2", "He is ___ chef.", "او سرآشپز است.", "a", listOf("an", "are", "in"), "A chef."),
                    listen("en_a1_u8_l5_q3", "My sister is a nurse", "خواهرم پرستار است", listOf("برادرم پزشک است", "مادرم معلم است", "پدرم راننده است"), "جمله کاملاً طبیعی و پایه."),
                    type("en_a1_u8_l5_q4", "من یک معلم هستم", "I am a teacher", listOf("I'm a teacher", "i am a teacher"), "I am a ...", "عالی!"),
                    speak("en_a1_u8_l5_q5", "I work in a big city", "من در یک شهر بزرگ کار می‌کنم", "آرام و با اطمینان بخوان.")
                )
            ),
            LessonItem(
                id = "en_a1_u8_l6", unitId = "en_a1_u8", orderIndex = 5,
                titleFa = "آزمون استادی یونیت ۸", topicFa = "تسلط بر مشاغل و مکان‌های شهر",
                iconType = LessonIconType.TROPHY,
                exercises = listOf(
                    reverseEn("en_a1_u8_l6_q1", "بیمارستان", "Hospital", listOf("School", "Office", "Park"), "Hospital = بیمارستان."),
                    blank("en_a1_u8_l6_q2", "My mother is ___ artist.", "مادرم هنرمند است.", "an", listOf("a", "is", "are"), "artist با مصوت شروع می‌شود: an artist."),
                    listen("en_a1_u8_l6_q3", "He is a chef and works in a big city", "او سرآشپز است و در یک شهر بزرگ کار می‌کند", listOf("او معلم است", "او در بیمارستان کار می‌کند", "پارک نزدیک مدرسه است"), "ترکیب عالی شغل و محل کار."),
                    build("en_a1_u8_l6_q4", "برادر من در یک مدرسه کار می‌کند", listOf("My", "brother", "works", "in", "a", "school"), listOf("work", "an"), "چون My brother سوم شخص مفرد است: works."),
                    speak("en_a1_u8_l6_q5", "My father is a doctor in this city", "پدرم در این شهر پزشک است", "تلفظ روان و دقیق!")
                )
            )
        ),
        timedExercises = listOf(
            chooseMeaning("en_a1_u8_t1", "Nurse", "پرستار", listOf("پزشک", "معلم", "راننده"), "Nurse = پرستار."),
            blank("en_a1_u8_t2", "He is ___ engineer.", "او مهندس است.", "an", listOf("a", "is", "are"), "An engineer."),
            blank("en_a1_u8_t3", "I ___ at a school.", "من در یک مدرسه کار می‌کنم.", "work", listOf("am", "is", "are"), "I work."),
            build("en_a1_u8_t4", "او یک پزشک است", listOf("She", "is", "a", "doctor"), listOf("an", "are"), "She is a doctor."),
            chooseMeaning("en_a1_u8_t5", "Hospital", "بیمارستان", listOf("مدرسه", "مغازه", "پارک"), "Hospital = بیمارستان.")
        )
    )

    // =========================================================================
    // UNIT 9: کارهای روزمره و زمان حال ساده (Present Simple)
    // =========================================================================
    private fun unit9DailyRoutinePresentSimple() = UnitItem(
        id = "en_a1_u9",
        number = 9,
        titleFa = "کارهای روزمره و زمان حال ساده",
        subtitleFa = "افعال روزانه، قانون s سوم شخص، سوال و منفی با Do/Does و قیدهای تکرار",
        grammarGuideFa = "در حال ساده برای I/You/We/They شکل ساده فعل می‌آید (I read). برای He/She/It به آخر فعل s می‌چسبد (She reads). در سوالی و منفی با Do/Does فعل ساده می‌ماند!",
        timedChallengeTitleFa = "چالش تایمی یونیت ۹: زمان حال ساده",
        timedChallengeSeconds = 90,
        lessons = listOf(
            LessonItem(
                id = "en_a1_u9_l1", unitId = "en_a1_u9", orderIndex = 0,
                titleFa = "افعال پایه روزمره", topicFa = "Eat, Drink, Read, Sleep",
                iconType = LessonIconType.STAR,
                exercises = listOf(
                    newWord("en_a1_u9_l1_q1", "Eat", "خوردن", listOf("نوشیدن", "خواندن", "خوابیدن"), "I eat bread = من نان می‌خورم."),
                    newWord("en_a1_u9_l1_q2", "Drink", "نوشیدن", listOf("خوردن", "کار کردن", "رفتن"), "I drink water = من آب می‌نوشم."),
                    match("en_a1_u9_l1_q3", listOf("Eat" to "خوردن", "Drink" to "نوشیدن", "Read" to "خواندن", "Sleep" to "خوابیدن")),
                    listen("en_a1_u9_l1_q4", "I drink tea every morning", "من هر صبح چای می‌نوشم", listOf("من هر شب کتاب می‌خوانم", "من نان می‌خورم", "من ساعت هفت می‌خوابم"), "every morning = هر صبح."),
                    build("en_a1_u9_l1_q5", "من یک کتاب می‌خوانم", listOf("I", "read", "a", "book"), listOf("eat", "drink"), "فاعل + فعل + مفعول: I read a book.")
                )
            ),
            LessonItem(
                id = "en_a1_u9_l2", unitId = "en_a1_u9", orderIndex = 1,
                titleFa = "برنامه صبح تا شب", topicFa = "Wake up, Walk, Study, Go",
                iconType = LessonIconType.BOOK,
                exercises = listOf(
                    newWord("en_a1_u9_l2_q1", "Wake up", "بیدار شدن", listOf("خوابیدن", "درس خواندن", "راه رفتن"), "I wake up at seven = ساعت هفت بیدار می‌شوم."),
                    newWord("en_a1_u9_l2_q2", "Study", "درس خواندن / مطالعه کردن", listOf("خوردن", "نوشیدن", "بیدار شدن"), "I study English = من انگلیسی مطالعه می‌کنم."),
                    match("en_a1_u9_l2_q3", listOf("Wake up" to "بیدار شدن", "Walk" to "پیاده‌روی کردن", "Study" to "مطالعه کردن", "Go" to "رفتن")),
                    blank("en_a1_u9_l2_q4", "I wake up ___ seven o'clock.", "من ساعت هفت بیدار می‌شوم.", "at", listOf("in", "on", "is"), "قبل از ساعت دقیق همیشه حرف اضافه at می‌آید."),
                    build("en_a1_u9_l2_q5", "من به مدرسه می‌روم", listOf("I", "go", "to", "school"), listOf("at", "in"), "go to school = به مدرسه رفتن.")
                )
            ),
            LessonItem(
                id = "en_a1_u9_l3", unitId = "en_a1_u9", orderIndex = 2,
                titleFa = "قانون s برای He و She", topicFa = "He eats / She reads / He works",
                iconType = LessonIconType.GRAMMAR,
                exercises = listOf(
                    blank("en_a1_u9_l3_q1", "She ___ a book every day.", "او هر روز یک کتاب می‌خواند.", "reads", listOf("read", "is", "am"), "چون فاعل She (سوم شخص مفرد) است، فعل s می‌گیرد: reads."),
                    blank("en_a1_u9_l3_q2", "He ___ water.", "او آب می‌نوشد.", "drinks", listOf("drink", "are", "am"), "He drinks."),
                    blank("en_a1_u9_l3_q3", "Ali ___ in a hospital.", "علی در بیمارستان کار می‌کند.", "works", listOf("work", "is", "are"), "Ali مفرد است (معادل He)، پس works."),
                    listen("en_a1_u9_l3_q4", "She eats an apple every morning", "او هر صبح یک سیب می‌خورد", listOf("او هر شب چای می‌نوشد", "او در خانه می‌خوابد", "او به مدرسه می‌رود"), "به صدای s در eats دقت کن!"),
                    build("en_a1_u9_l3_q5", "او هر روز انگلیسی می‌خواند", listOf("He", "studies", "English", "every", "day"), listOf("study", "is"), "فعل study برای He/She می‌شود studies.")
                )
            ),
            LessonItem(
                id = "en_a1_u9_l4", unitId = "en_a1_u9", orderIndex = 3,
                titleFa = "سوال و منفی با Do / Does", topicFa = "Do you...? / I don't / Does she...?",
                iconType = LessonIconType.HEADPHONES,
                exercises = listOf(
                    blank("en_a1_u9_l4_q1", "___ you drink coffee?", "آیا تو قهوه می‌نوشی؟", "Do", listOf("Does", "Are", "Is"), "برای سوالی کردن افعال اصلی با you از Do استفاده می‌کنیم."),
                    blank("en_a1_u9_l4_q2", "I ___ not drink coffee.", "من قهوه نمی‌نوشم.", "do", listOf("am", "is", "does"), "برای منفی کردن افعال اصلی با I از do not (don't) استفاده می‌کنیم."),
                    blank("en_a1_u9_l4_q3", "___ she work here?", "آیا او اینجا کار می‌کند؟", "Does", listOf("Do", "Is", "Are"), "برای He/She از Does استفاده می‌کنیم و s فعل اصلی حذف می‌شود!"),
                    listen("en_a1_u9_l4_q4", "Do you study English?", "آیا انگلیسی می‌خوانی؟", listOf("آیا به مدرسه می‌روی؟", "آیا چای می‌نوشی؟", "من انگلیسی نمی‌خوانم"), "سوال پرکاربرد با Do you...!"),
                    build("en_a1_u9_l4_q5", "من چای نمی‌نوشم", listOf("I", "do", "not", "drink", "tea"), listOf("am", "drinks"), "I do not drink tea (مخفف: I don't drink tea).")
                )
            ),
            LessonItem(
                id = "en_a1_u9_l5", unitId = "en_a1_u9", orderIndex = 4,
                titleFa = "همیشه و هرگز (قیدهای تکرار)", topicFa = "Always, Usually, Sometimes, Never",
                iconType = LessonIconType.CHAT,
                exercises = listOf(
                    newWord("en_a1_u9_l5_q1", "Always", "همیشه", listOf("هرگز", "گاهی", "معمولاً"), "Always = همیشه."),
                    newWord("en_a1_u9_l5_q2", "Never", "هرگز", listOf("همیشه", "گاهی", "هر روز"), "Never = هرگز."),
                    match("en_a1_u9_l5_q3", listOf("Always" to "همیشه", "Usually" to "معمولاً", "Sometimes" to "گاهی اوقات", "Never" to "هرگز")),
                    type("en_a1_u9_l5_q4", "من آب می‌نوشم", "I drink water", listOf("i drink water"), "I drink ...", "ساده، دقیق و صحیح!"),
                    speak("en_a1_u9_l5_q5", "I always drink water in the morning", "من همیشه صبح آب می‌نوشم", "جمله‌ای روان و طبیعی!")
                )
            ),
            LessonItem(
                id = "en_a1_u9_l6", unitId = "en_a1_u9", orderIndex = 5,
                titleFa = "آزمون استادی یونیت ۹", topicFa = "تسلط کامل بر زمان حال ساده",
                iconType = LessonIconType.TROPHY,
                exercises = listOf(
                    reverseEn("en_a1_u9_l6_q1", "بیدار شدن", "Wake up", listOf("Sleep", "Study", "Drink"), "Wake up = بیدار شدن."),
                    blank("en_a1_u9_l6_q2", "___ your sister study English?", "آیا خواهرت انگلیسی می‌خواند؟", "Does", listOf("Do", "Is", "Are"), "برای your sister (معادل She) از Does استفاده می‌کنیم."),
                    listen("en_a1_u9_l6_q3", "I usually walk to school at eight o'clock", "من معمولاً ساعت هشت پیاده به مدرسه می‌روم", listOf("من هر شب کتاب می‌خوانم", "او ساعت شش بیدار می‌شود", "ما چای می‌نوشیم"), "بیان کامل برنامه روزانه!"),
                    build("en_a1_u9_l6_q4", "او هر صبح نان و پنیر می‌خورد", listOf("She", "eats", "bread", "and", "cheese", "every", "morning"), listOf("eat", "drinks"), "برای She به آخر eat حرف s اضافه می‌شود."),
                    speak("en_a1_u9_l6_q5", "I always study English every day", "من همیشه هر روز انگلیسی مطالعه می‌کنم", "عادت قهرمانان یادگیری زبان!")
                )
            )
        ),
        timedExercises = listOf(
            chooseMeaning("en_a1_u9_t1", "Wake up", "بیدار شدن", listOf("خوابیدن", "خوردن", "رفتن"), "Wake up = بیدار شدن."),
            blank("en_a1_u9_t2", "He ___ bread every morning.", "او هر صبح نان می‌خورد.", "eats", listOf("eat", "is", "am"), "He eats."),
            blank("en_a1_u9_t3", "___ you read books?", "آیا کتاب می‌خوانی؟", "Do", listOf("Does", "Are", "Is"), "Do you...?"),
            blank("en_a1_u9_t4", "I wake up ___ six o'clock.", "من ساعت شش بیدار می‌شوم.", "at", listOf("in", "on", "to"), "ساعت دقیق = at."),
            build("en_a1_u9_t5", "او هرگز قهوه نمی‌نوشد", listOf("He", "never", "drinks", "coffee"), listOf("drink", "do"), "He never drinks coffee.")
        )
    )

    // =========================================================================
    // UNIT 10: علایق (like)، توانایی (can/can't)، روزها و جشن پایان A1
    // =========================================================================
    private fun unit10LikesCanAndGraduation() = UnitItem(
        id = "en_a1_u10",
        number = 10,
        titleFa = "علایق، توانایی (can) و پایان A1",
        subtitleFa = "بیان علایق، مهارت‌ها با can/can't، روزهای هفته و جشن ورود به A2",
        grammarGuideFa = "برای بیان توانایی از can و برای ناتوانی از can't + شکل ساده فعل استفاده می‌کنیم (I can swim / She can cook — بدون s و بدون to!).",
        timedChallengeTitleFa = "آزمون نهایی سطح A1: عبور به A2",
        timedChallengeSeconds = 95,
        lessons = listOf(
            LessonItem(
                id = "en_a1_u10_l1", unitId = "en_a1_u10", orderIndex = 0,
                titleFa = "دوست داشتن (like / love)", topicFa = "Like, Love, Music, Movie",
                iconType = LessonIconType.STAR,
                exercises = listOf(
                    newWord("en_a1_u10_l1_q1", "Like", "دوست داشتن", listOf("خوردن", "رفتن", "شنیدن"), "I like tea = من چای دوست دارم."),
                    newWord("en_a1_u10_l1_q2", "Music", "موسیقی", listOf("فیلم", "کتاب", "پارک"), "Music = موسیقی."),
                    match("en_a1_u10_l1_q3", listOf("Like" to "دوست داشتن", "Love" to "عاشق بودن", "Music" to "موسیقی", "Movie" to "فیلم")),
                    blank("en_a1_u10_l1_q4", "She ___ apples.", "او سیب دوست دارد.", "likes", listOf("like", "is", "are"), "برای She فعل like حرف s می‌گیرد: likes."),
                    build("en_a1_u10_l1_q5", "من موسیقی دوست دارم", listOf("I", "like", "music"), listOf("likes", "am"), "I like music.")
                )
            ),
            LessonItem(
                id = "en_a1_u10_l2", unitId = "en_a1_u10", orderIndex = 1,
                titleFa = "توانایی با can", topicFa = "Swim, Cook, Drive, Run",
                iconType = LessonIconType.GRAMMAR,
                exercises = listOf(
                    newWord("en_a1_u10_l2_q1", "Swim", "شنا کردن", listOf("آشپزی کردن", "دویدن", "رانندگی کردن"), "Swim = شنا کردن."),
                    newWord("en_a1_u10_l2_q2", "Cook", "آشپزی کردن", listOf("شنا کردن", "خواندن", "خوابیدن"), "Cook = آشپزی کردن."),
                    match("en_a1_u10_l2_q3", listOf("Swim" to "شنا کردن", "Cook" to "آشپزی کردن", "Drive" to "رانندگی کردن", "Run" to "دویدن")),
                    blank("en_a1_u10_l2_q4", "She ___ cook very well.", "او خیلی خوب می‌تواند آشپزی کند.", "can", listOf("cans", "is", "does"), "can برای همه ضمایر ثابت است و هرگز s نمی‌گیرد!"),
                    build("en_a1_u10_l2_q5", "من می‌توانم شنا کنم", listOf("I", "can", "swim"), listOf("am", "to"), "بعد از can مستقیم شکل ساده فعل می‌آید (بدون to).")
                )
            ),
            LessonItem(
                id = "en_a1_u10_l3", unitId = "en_a1_u10", orderIndex = 2,
                titleFa = "ناتوانی و سوال با can't", topicFa = "Can't / Can you...? / Speak",
                iconType = LessonIconType.HEADPHONES,
                exercises = listOf(
                    newWord("en_a1_u10_l3_q1", "Speak", "صحبت کردن", listOf("نوشتن", "دویدن", "شنا کردن"), "Speak English = انگلیسی صحبت کردن."),
                    newWord("en_a1_u10_l3_q2", "Write", "نوشتن", listOf("خواندن", "صحبت کردن", "خوابیدن"), "Write = نوشتن."),
                    blank("en_a1_u10_l3_q3", "___ you drive?", "آیا می‌توانی رانندگی کنی؟", "Can", listOf("Are", "Do", "Is"), "برای سوالی کردن توانایی، Can به اول جمله می‌آید."),
                    listen("en_a1_u10_l3_q4", "I can speak English", "من می‌توانم انگلیسی صحبت کنم", listOf("من نمی‌توانم شنا کنم", "او می‌تواند آشپزی کند", "آیا می‌توانی بنویسی؟"), "عالی! جمله‌ای که الان واقعاً درباره تو صدق می‌کند."),
                    build("en_a1_u10_l3_q5", "او نمی‌تواند شنا کند", listOf("He", "can't", "swim"), listOf("not", "isn't"), "منفی can می‌شود can't (cannot).")
                )
            ),
            LessonItem(
                id = "en_a1_u10_l4", unitId = "en_a1_u10", orderIndex = 3,
                titleFa = "امروز، فردا و روزهای هفته", topicFa = "Today, Tomorrow, Monday, Friday",
                iconType = LessonIconType.BOOK,
                exercises = listOf(
                    newWord("en_a1_u10_l4_q1", "Today", "امروز", listOf("فردا", "دوشنبه", "جمعه"), "Today = امروز."),
                    newWord("en_a1_u10_l4_q2", "Tomorrow", "فردا", listOf("امروز", "صبح", "شب"), "Tomorrow = فردا."),
                    match("en_a1_u10_l4_q3", listOf("Today" to "امروز", "Tomorrow" to "فردا", "Monday" to "دوشنبه", "Friday" to "جمعه")),
                    blank("en_a1_u10_l4_q4", "I study English ___ Monday.", "من دوشنبه‌ها انگلیسی می‌خوانم.", "on", listOf("at", "in", "is"), "قبل از روزهای هفته همیشه حرف اضافه on می‌آید."),
                    build("en_a1_u10_l4_q5", "فردا می‌بینمت", listOf("See", "you", "tomorrow"), listOf("today", "hello"), "See you tomorrow = فردا می‌بینمت!")
                )
            ),
            LessonItem(
                id = "en_a1_u10_l5", unitId = "en_a1_u10", orderIndex = 4,
                titleFa = "مکالمه علایق و مهارت‌ها", topicFa = "جمع‌بندی مهارت‌های A1",
                iconType = LessonIconType.CHAT,
                exercises = listOf(
                    blank("en_a1_u10_l5_q1", "My sister ___ a doctor and she works in a hospital.", "خواهرم پزشک است و در بیمارستان کار می‌کند.", "is", listOf("am", "are", "can"), "مرور To Be و شغل‌ها!"),
                    blank("en_a1_u10_l5_q2", "___ you like hot tea?", "آیا چای داغ دوست داری؟", "Do", listOf("Are", "Does", "Is"), "مرور حال ساده و خوراکی‌ها!"),
                    listen("en_a1_u10_l5_q3", "I can read and speak basic English", "من می‌توانم انگلیسی پایه را بخوانم و صحبت کنم", listOf("من امروز به پارک می‌روم", "آن‌ها دو گربه دارند", "ساعت هفت است"), "عالی! الان درک شنیداری پایه‌ات قوی شده."),
                    type("en_a1_u10_l5_q4", "من می‌توانم آشپزی کنم", "I can cook", listOf("i can cook"), "I can ...", "دقیق و عالی!"),
                    speak("en_a1_u10_l5_q5", "Hello, I can speak English now", "سلام، من الان می‌توانم انگلیسی صحبت کنم", "آماده آزمون نهایی استادی A1 هستی!")
                )
            ),
            LessonItem(
                id = "en_a1_u10_l6", unitId = "en_a1_u10", orderIndex = 5,
                titleFa = "آزمون جامع استادی سطح A1", topicFa = "جشن تسلط کامل A1 و ورود به A2",
                iconType = LessonIconType.TROPHY,
                exercises = listOf(
                    reverseEn("en_a1_u10_l6_q1", "صحبت کردن", "Speak", listOf("Write", "Swim", "Cook"), "Speak = صحبت کردن."),
                    blank("en_a1_u10_l6_q2", "Can your brother ___ a car?", "آیا برادرت می‌تواند رانندگی کند؟", "drive", listOf("drives", "is", "to"), "بعد از can همیشه شکل ساده فعل بدون s می‌آید."),
                    listen("en_a1_u10_l6_q3", "I love music and I study English on Friday", "من عاشق موسیقی‌ام و جمعه‌ها انگلیسی می‌خوانم", listOf("من امروز شنا می‌کنم", "او نمی‌تواند آشپزی کند", "فردا می‌بینمت"), "ترکیب علایق، حال ساده و روزهای هفته!"),
                    build("en_a1_u10_l6_q4", "ما می‌توانیم انگلیسی بخوانیم و بنویسیم", listOf("We", "can", "read", "and", "write", "English"), listOf("are", "to"), "We can read and write English."),
                    speak("en_a1_u10_l6_q5", "I can speak English and I am ready for A2", "من می‌توانم انگلیسی صحبت کنم و آماده سطح A2 هستم", "تبریک! پایه A1 تو اکنون مستحکم و آماده صعود به A2 است 🏆")
                )
            )
        ),
        timedExercises = listOf(
            chooseMeaning("en_a1_u10_t1", "Swim", "شنا کردن", listOf("دویدن", "نوشتن", "آشپزی کردن"), "Swim = شنا کردن."),
            blank("en_a1_u10_t2", "She ___ speak English.", "او می‌تواند انگلیسی صحبت کند.", "can", listOf("cans", "is", "are"), "can بدون s."),
            blank("en_a1_u10_t3", "We go to the park ___ Friday.", "ما جمعه به پارک می‌رویم.", "on", listOf("at", "in", "is"), "قبل از روزهای هفته on می‌آید."),
            build("en_a1_u10_t4", "آیا می‌توانی رانندگی کنی؟", listOf("Can", "you", "drive?"), listOf("Do", "Are"), "Can you drive?"),
            chooseMeaning("en_a1_u10_t5", "Tomorrow", "فردا", listOf("امروز", "جمعه", "دوشنبه"), "Tomorrow = فردا.")
        )
    )
}
