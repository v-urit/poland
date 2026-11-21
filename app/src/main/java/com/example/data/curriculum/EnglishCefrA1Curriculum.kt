package com.example.data.curriculum

import com.example.data.model.CourseLevel
import com.example.data.model.CourseSection

/**
 * Complete CEFR Level A1 (Breakthrough / Absolute Beginner):
 * 10 Hand-Crafted Units • 60 Micro-Stepped Lessons • 10 Timed Boss Challenges (240 Progressive 4-Stage Rounds).
 * Starts gently from single words ("Hello", "Bye", "Yes", "No") and builds strictly cumulatively.
 */
object EnglishCefrA1Curriculum {

    fun buildSectionA1(): CourseSection = CourseSection(
        id = "en_sec_a1",
        level = CourseLevel.BASIC,
        titleFa = "سطح A1: مبتدی مطلق (Breakthrough)",
        subtitleFa = "۱۰ یونیت گام‌به‌گام (۶۰ درس) — از اولین کلمات تا تسلط پایه روزمره",
        cefrStandardNameFa = "استاندارد جهانی CEFR • سطح A1 (Breakthrough)",
        startPointFa = "صفر مطلق: تک‌واژه‌های Hello، Bye، Yes، No و ادب پایه",
        endGoalFa = "معرفی کامل، اعداد ۱ تا ۱۰۰، خانواده، غذا، رنگ‌ها، خانه، شغل، حال ساده و can/can't",
        targetVocabFa = "۷۰۰+ واژه هسته‌ای (Oxford 3000 — A1)",
        examEquivalentFa = "معادل IELTS 3.0–3.5 | Cambridge Starters–Movers",
        canDoSkillsFa = listOf(
            "سلام، تشکر، معرفی خود، اعداد ۱ تا ۱۰۰، ساعت و اعضای خانواده",
            "سفارش ساده غذا، رنگ‌ها، اشیای روزمره، توصیف خانه و شغل‌ها",
            "بیان روتین روزمره با حال ساده و بیان علایق و توانایی‌ها با can"
        ),
        units = EnglishCefrA1Part1.units1To5() + EnglishCefrA1Part2.units6To10()
    )
}
