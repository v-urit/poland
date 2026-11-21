package com.example.data.curriculum

import java.util.concurrent.ConcurrentHashMap

/**
 * Universal Vocalized Persian Pronunciation Engine (تلفظ فارسی با اِعراب کامل َ ِ ُ ّ)
 * for ALL 7 languages in Poland:
 * - en (English)
 * - es (Spanish)
 * - de (German)
 * - fr (French)
 * - ru (Russian)
 * - ar (Arabic — full Tashkeel / Harakat vocalization)
 * - zh (Mandarin Chinese — complete Hanzi -> Pinyin -> Vocalized Persian)
 *
 * Results are cached per (courseId, text) for instant O(1) Compose rendering.
 */
object PersianPronunciationEngine {

    private val cache = ConcurrentHashMap<String, String>()

    fun transcribe(text: String, courseId: String): String {
        val trimmed = text.trim()
        if (trimmed.isEmpty()) return ""
        val key = "$courseId|$trimmed"
        return cache.getOrPut(key) {
            val raw = when (courseId) {
                "en" -> EnglishPronunciation.transcribe(trimmed)
                "es" -> EuropeanPronunciation.transcribeSpanish(trimmed)
                "de" -> EuropeanPronunciation.transcribeGerman(trimmed)
                "fr" -> EuropeanPronunciation.transcribeFrench(trimmed)
                "ru" -> EuropeanPronunciation.transcribeRussian(trimmed)
                "ar" -> ArabicChinesePronunciation.transcribeArabic(trimmed)
                "zh" -> ArabicChinesePronunciation.transcribeChinese(trimmed)
                else -> EnglishPronunciation.transcribe(trimmed)
            }
            raw.replace(Regex("\\s+"), " ").trim()
        }
    }
}
