package com.example.data.curriculum

import com.example.data.model.CourseLevel
import com.example.data.model.CourseSection
import com.example.data.model.Exercise
import com.example.data.model.LanguageCourse
import com.example.data.model.LessonIconType
import com.example.data.model.LessonItem
import com.example.data.model.UnitItem

object FrenchSpanishCurriculum {

    fun buildFrenchCourse(): LanguageCourse = LanguageCourse(
        id = "fr",
        nameFa = "فرانسوی",
        nativeName = "Français",
        flagEmoji = "🇫🇷",
        ttsLanguageTag = "fr-FR",
        sections = listOf(
            CourseSection(
                id = "fr_sec_basic",
                level = CourseLevel.BASIC,
                titleFa = "بخش ۱: فرانسوی پایه (A1)",
                subtitleFa = "سلام، تلفظ شیرین فرانسوی و کافه‌های پاریس",
                units = listOf(
                    UnitItem(
                        id = "fr_u1",
                        number = 1,
                        titleFa = "سلام و آشنایی در پاریس",
                        subtitleFa = "عبارات ضروری روزمره و ادب فرانسوی",
                        grammarGuideFa = "در فرانسوی، اغلب حروف بی‌صدای انتهای کلمات (مثل s و t در Merci beaucoup یا Salut) تلفظ نمی‌شوند.",
                        lessons = listOf(
                            LessonItem(
                                id = "fr_u1_l1",
                                unitId = "fr_u1",
                                orderIndex = 0,
                                titleFa = "بونژور و تشکر",
                                topicFa = "احوالپرسی",
                                iconType = LessonIconType.STAR,
                                exercises = listOf(
                                    Exercise.MultipleChoice("fr_u1_l1_q1", "معنی «Bonjour» چیست؟", "Bonjour", listOf("سلام / روز بخیر", "شب بخیر", "خداحافظ", "ببخشید"), "سلام / روز بخیر", "در فرانسه هنگام ورود به هر مغازه یا کافه گفتن Bonjour نشانه ادب است."),
                                    Exercise.MatchingPairs("fr_u1_l1_q2", "کلمات فرانسوی را به فارسی وصل کنید", listOf("Merci" to "ممنون", "Oui" to "بله", "Non" to "خیر", "Au revoir" to "خداحافظ"), "Merci beaucoup یعنی خیلی ممنونم."),
                                    Exercise.WordBank("fr_u1_l1_q3", "جمله بسازید: «اسم من مینا است»", "Je m'appelle Mina", listOf("Je", "m'appelle", "Mina"), listOf("suis", "tu", "es"), "برای معرفی نام از فعل انعکاسی s'appeler استفاده می‌کنیم."),
                                    Exercise.Listening("fr_u1_l1_q4", "گوش دهید و معنی را انتخاب کنید", "Comment ça va ?", listOf("حالت چطوره؟", "کجا می‌روی؟", "اسم تو چیست؟", "ساعت چند است؟"), "حالت چطوره؟", "پاسخ کوتاه و رایج آن «Ça va bien, merci !» است.")
                                )
                            ),
                            LessonItem(
                                id = "fr_u1_l2",
                                unitId = "fr_u1",
                                orderIndex = 1,
                                titleFa = "کافه و نانوایی",
                                topicFa = "سفارش مودبانه",
                                iconType = LessonIconType.CHAT,
                                exercises = listOf(
                                    Exercise.FillBlank("fr_u1_l2_q1", "جای خالی را کامل کنید", "Je ___ un croissant, s'il vous plaît.", "لطفاً یک کروسان می‌خواهم.", listOf("voudrais", "suis", "vais", "parle"), "voudrais", "Je voudrais مودبانه‌ترین راه سفارش دادن در فرانسوی است."),
                                    Exercise.Speaking("fr_u1_l2_q2", "با صدای بلند بخوانید", "Un café, s'il vous plaît", "لطفاً یک قهوه", "عبارت s'il vous plaît در حالت رسمی به معنی لطفاً است.")
                                )
                            )
                        ),
                        timedChallengeTitleFa = "چالش تایمی فرانسوی A1",
                        timedChallengeSeconds = 90,
                        timedExercises = listOf(
                            Exercise.MultipleChoice("fr_u1_t1", "معنی «Bonsoir» چیست؟", "Bonsoir", listOf("عصر بخیر / شب بخیر", "صبح بخیر", "ببخشید", "خوش آمدید"), "عصر بخیر / شب بخیر", "از حدود ساعت ۶ عصر به جای Bonjour استفاده می‌شود."),
                            Exercise.FillBlank("fr_u1_t2", "کامل کنید:", "Je ___ étudiant.", "من دانشجو هستم.", listOf("suis", "es", "est", "sommes"), "suis", "صرف فعل être با Je به صورت Je suis است.")
                        )
                    )
                )
            ),
            CourseSection(
                id = "fr_sec_inter",
                level = CourseLevel.INTERMEDIATE,
                titleFa = "بخش ۲: سفر و مکالمه متوسط (A2–B1)",
                subtitleFa = "زمان گذشته Passé Composé و برنامه‌ریزی",
                units = listOf(
                    UnitItem(
                        id = "fr_u2",
                        number = 2,
                        titleFa = "خاطرات سفر",
                        subtitleFa = "استفاده از Passé Composé",
                        grammarGuideFa = "گذشته نقلی در فرانسوی معمولاً با فعل کمکی avoir + اسم مفعول ساخته می‌شود (مثلاً J'ai visité).",
                        lessons = listOf(
                            LessonItem(
                                id = "fr_u2_l1",
                                unitId = "fr_u2",
                                orderIndex = 0,
                                titleFa = "گذشته نقلی",
                                topicFa = "Passé Composé",
                                iconType = LessonIconType.GRAMMAR,
                                exercises = listOf(
                                    Exercise.FillBlank("fr_u2_l1_q1", "فعل کمکی درست را انتخاب کنید", "J'___ visité le musée du Louvre.", "از موزه لوور بازدید کردم.", listOf("ai", "suis", "as", "est"), "ai", "فعل visiter با فعل کمکی avoir (J'ai) صرف می‌شود.")
                                )
                            )
                        ),
                        timedChallengeTitleFa = "چالش تایمی فرانسوی B1",
                        timedChallengeSeconds = 85,
                        timedExercises = listOf(
                            Exercise.MultipleChoice("fr_u2_t1", "معنی «C'est magnifique !» چیست؟", "C'est magnifique !", listOf("شگفت‌انگیز است!", "خیلی دور است", "گرسنه‌ام", "باران می‌آید"), "شگفت‌انگیز است!", "صفتی پرکاربرد برای تحسین مناظر و هنر.")
                        )
                    )
                )
            ),
            CourseSection(
                id = "fr_sec_adv",
                level = CourseLevel.ADVANCED,
                titleFa = "بخش ۳: فرانسوی پیشرفته (B2)",
                subtitleFa = "وجوه التزامی Subjonctif و بیان نظر",
                units = listOf(
                    UnitItem(
                        id = "fr_u3",
                        number = 3,
                        titleFa = "بیان دیدگاه و Subjonctif",
                        subtitleFa = "ساختارهای پیشرفته گفتاری و نوشتاری",
                        grammarGuideFa = "پس از عباراتی مانند «Il faut que» (لازم است که)، فعل در وجه Subjonctif صرف می‌شود.",
                        lessons = listOf(
                            LessonItem(
                                id = "fr_u3_l1",
                                unitId = "fr_u3",
                                orderIndex = 0,
                                titleFa = "ساختار Il faut que",
                                topicFa = "Subjonctif",
                                iconType = LessonIconType.TROPHY,
                                exercises = listOf(
                                    Exercise.FillBlank("fr_u3_l1_q1", "کامل کنید", "Il faut que tu ___ patient.", "لازم است که صبور باشی.", listOf("sois", "es", "seras", "étais"), "sois", "صرف فعل être در وجه Subjonctif برای tu برابر با sois است.")
                                )
                            )
                        ),
                        timedChallengeTitleFa = "چالش تایمی فرانسوی B2",
                        timedChallengeSeconds = 80,
                        timedExercises = listOf(
                            Exercise.MultipleChoice("fr_u3_t1", "معنی «Cependant» چیست؟", "Cependant", listOf("با این حال / اما", "بنابراین", "علاوه بر این", "ابتدا"), "با این حال / اما", "ربط‌دهنده رسمی و کلیدی در نگارش B2.")
                        )
                    )
                )
            )
        )
    )

    fun buildSpanishCourse(): LanguageCourse = LanguageCourse(
        id = "es",
        nameFa = "اسپانیایی",
        nativeName = "Español",
        flagEmoji = "🇪🇸",
        ttsLanguageTag = "es-ES",
        sections = listOf(
            CourseSection(
                id = "es_sec_basic",
                level = CourseLevel.BASIC,
                titleFa = "بخش ۱: اسپانیایی پایه (A1)",
                subtitleFa = "سلام و احوالپرسی، تفاوت Ser و Estar و غذاها",
                units = listOf(
                    UnitItem(
                        id = "es_u1",
                        number = 1,
                        titleFa = "سلام و معرفی در مادرید",
                        subtitleFa = "شروع شیرین و پرانرژی با اسپانیایی",
                        grammarGuideFa = "در اسپانیایی حرف «h» در ابتدای کلمات مثل Hola (سلام) همیشه بی‌صداست و «اولا» تلفظ می‌شود!",
                        lessons = listOf(
                            LessonItem(
                                id = "es_u1_l1",
                                unitId = "es_u1",
                                orderIndex = 0,
                                titleFa = "سلام و ادب",
                                topicFa = "Hola & Gracias",
                                iconType = LessonIconType.STAR,
                                exercises = listOf(
                                    Exercise.MultipleChoice("es_u1_l1_q1", "معنی «¡Buenos días!» چیست؟", "¡Buenos días!", listOf("صبح بخیر!", "شب بخیر!", "خداحافظ!", "ببخشید!"), "صبح بخیر!", "در اسپانیایی علامت تعجب و سوال وارونه در ابتدای جمله قرار می‌گیرد."),
                                    Exercise.MatchingPairs("es_u1_l1_q2", "کلمات اسپانیایی را جفت کنید", listOf("Hola" to "سلام", "Gracias" to "ممنون", "Por favor" to "لطفاً", "Adiós" to "خداحافظ"), "Por favor همواره درخواست شما را صمیمی و مودبانه می‌کند."),
                                    Exercise.WordBank("es_u1_l1_q3", "جمله بسازید: «من اهل ایران هستم»", "Yo soy de Irán", listOf("Yo", "soy", "de", "Irán"), listOf("estoy", "en", "eres"), "برای بیان ملیت و ویژگی‌های دائمی از فعل ser (soy) استفاده می‌شود."),
                                    Exercise.Listening("es_u1_l1_q4", "گوش دهید و معنی را انتخاب کنید", "¿Cómo estás?", listOf("حالت چطوره؟", "اسمت چیه؟", "کجا زندگی می‌کنی؟", "چقدر میشه؟"), "حالت چطوره؟", "برای حال و احوال که موقتی است از فعل estar استفاده می‌کنیم.")
                                )
                            ),
                            LessonItem(
                                id = "es_u1_l2",
                                unitId = "es_u1",
                                orderIndex = 1,
                                titleFa = "تفاوت Ser و Estar",
                                topicFa = "هستی و موقعیت",
                                iconType = LessonIconType.CHAT,
                                exercises = listOf(
                                    Exercise.FillBlank("es_u1_l2_q1", "کدام فعل برای مکان درست است؟", "El hotel ___ cerca de la plaza.", "هتل نزدیک میدان است.", listOf("está", "es", "son", "estoy"), "está", "برای بیان موقعیت مکانی همیشه از فعل estar استفاده می‌کنیم."),
                                    Exercise.Speaking("es_u1_l2_q2", "بخوانید و تمرین کنید", "Un café con leche, por favor", "لطفاً یک قهوه با شیر", "تلفظ حروف صدادار در اسپانیایی بسیار شفاف و ثابت است.")
                                )
                            )
                        ),
                        timedChallengeTitleFa = "چالش تایمی اسپانیایی A1",
                        timedChallengeSeconds = 90,
                        timedExercises = listOf(
                            Exercise.MultipleChoice("es_u1_t1", "معنی «¡Mucho gusto!» چیست؟", "¡Mucho gusto!", listOf("از آشنایی خوشبختم!", "خیلی خوشمزه است!", "ببخشید!", "شب بخیر!"), "از آشنایی خوشبختم!", "عبارتی گرم برای آشنایی با دوستان جدید."),
                            Exercise.FillBlank("es_u1_t2", "کامل کنید:", "Nosotros ___ amigos.", "ما دوست هستیم.", listOf("somos", "estamos", "soy", "es"), "somos", "صرف فعل ser برای Nosotros برابر با somos است.")
                        )
                    )
                )
            ),
            CourseSection(
                id = "es_sec_inter",
                level = CourseLevel.INTERMEDIATE,
                titleFa = "بخش ۲: سفر و فرهنگ (A2–B1)",
                subtitleFa = "زمان گذشته Pretérito و مکالمات واقعی",
                units = listOf(
                    UnitItem(
                        id = "es_u2",
                        number = 2,
                        titleFa = "گشت‌وگذار در بارسلونا",
                        subtitleFa = "بیان کارهای انجام‌شده در گذشته",
                        grammarGuideFa = "در گذشته ساده اسپانیایی (Pretérito Indefinido)، افعال مختوم به -ar برای اول شخص با -é تمام می‌شوند (مثل hablé).",
                        lessons = listOf(
                            LessonItem(
                                id = "es_u2_l1",
                                unitId = "es_u2",
                                orderIndex = 0,
                                titleFa = "گذشته ساده",
                                topicFa = "Pretérito",
                                iconType = LessonIconType.GRAMMAR,
                                exercises = listOf(
                                    Exercise.FillBlank("es_u2_l1_q1", "جای خالی را کامل کنید", "Ayer ___ español con mis amigos.", "دیروز با دوستانم اسپانیایی صحبت کردم.", listOf("hablé", "hablo", "hablar", "hablas"), "hablé", "علامت آکسان روی é نشان می‌دهد فعل در گذشته برای «من» است.")
                                )
                            )
                        ),
                        timedChallengeTitleFa = "چالش تایمی اسپانیایی B1",
                        timedChallengeSeconds = 85,
                        timedExercises = listOf(
                            Exercise.MultipleChoice("es_u2_t1", "معنی «¿Cuánto cuesta?» چیست؟", "¿Cuánto cuesta?", listOf("قیمتش چقدر است؟", "ساعت چند است؟", "کجاست؟", "چه روزی است؟"), "قیمتش چقدر است؟", "برای خرید در بازار و فروشگاه‌ها بسیار ضروری است.")
                        )
                    )
                )
            ),
            CourseSection(
                id = "es_sec_adv",
                level = CourseLevel.ADVANCED,
                titleFa = "بخش ۳: اسپانیایی پیشرفته (B2)",
                subtitleFa = "Subjuntivo و اصطلاحات بومی",
                units = listOf(
                    UnitItem(
                        id = "es_u3",
                        number = 3,
                        titleFa = "آرزوها و Subjuntivo",
                        subtitleFa = "بیان امید، تردید و توصیه در سطح پیشرفته",
                        grammarGuideFa = "پس از فعل «Espero que» (امیدوارم که)، فعل دوم باید در وجه Subjuntivo صرف شود.",
                        lessons = listOf(
                            LessonItem(
                                id = "es_u3_l1",
                                unitId = "es_u3",
                                orderIndex = 0,
                                titleFa = "امید و آرزو",
                                topicFa = "Subjuntivo",
                                iconType = LessonIconType.TROPHY,
                                exercises = listOf(
                                    Exercise.FillBlank("es_u3_l1_q1", "کامل کنید", "Espero que ___ un buen día.", "امیدوارم روز خوبی داشته باشی.", listOf("tengas", "tienes", "tendrás", "tuviste"), "tengas", "tengas شکل وجه التزامی فعل tener برای tú است.")
                                )
                            )
                        ),
                        timedChallengeTitleFa = "چالش تایمی اسپانیایی B2",
                        timedChallengeSeconds = 80,
                        timedExercises = listOf(
                            Exercise.MultipleChoice("es_u3_t1", "معنی «Sin embargo» چیست؟", "Sin embargo", listOf("با این حال / اما", "در واقع", "به همین دلیل", "البته"), "با این حال / اما", "عبارت ربط بسیار شیک در گفتار و نوشتار سطح B2.")
                        )
                    )
                )
            )
        )
    )
}
