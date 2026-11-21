package com.example

import com.example.data.curriculum.CurriculumRepository
import com.example.data.model.Exercise
import org.junit.Assert.*
import org.junit.Test

/**
 * Local JVM unit tests for curriculum integrity and gentle A1 progression.
 */
class ExampleUnitTest {
  @Test
  fun englishCefrCurriculum_buildsAllSectionsAndLessonsWithoutErrors() {
    val english = CurriculumRepository.getCourse("en")
    assertEquals(6, english.sections.size)

    // A1..C1 each have 10 mastery units (60 lessons), plus C2 bonus (6 units, 36 lessons)
    val unitCounts = english.sections.map { it.units.size }
    assertEquals(listOf(10, 10, 10, 10, 10, 6), unitCounts)

    val allUnits = english.sections.flatMap { it.units }
    assertEquals(56, allUnits.size)
    assertEquals(allUnits.size, allUnits.map { it.id }.toSet().size)

    val allLessons = allUnits.flatMap { it.lessons }
    assertEquals(336, allLessons.size)
    assertEquals(allLessons.size, allLessons.map { it.id }.toSet().size)

    // Verify A1 Unit 1 Lesson 1 starts gently from a single beginner word ("Hello")
    val firstA1Exercise = allUnits.first().lessons.first().exercises.first()
    assertTrue(firstA1Exercise is Exercise.MultipleChoice)
    assertEquals("Hello", (firstA1Exercise as Exercise.MultipleChoice).targetText)

    allUnits.forEach { unit ->
      assertEquals("Expected 6 lessons in ${unit.id}", 6, unit.lessons.size)
      assertTrue("Timed challenge exercises empty for ${unit.id}", unit.timedExercises.size >= 5)
      val allUnitExercises = unit.lessons.flatMap { it.exercises } + unit.timedExercises
      allUnitExercises.forEach { ex ->
        when (ex) {
          is Exercise.VocabIntro -> {
            assertTrue("VocabIntro empty target for ${ex.id}", ex.targetText.isNotBlank())
            assertTrue("VocabIntro empty meaning for ${ex.id}", ex.meaningFa.isNotBlank())
          }
          is Exercise.MultipleChoice -> {
            assertTrue("MC options < 2 for ${ex.id}", ex.options.size >= 2)
            assertTrue("MC missing correctAnswer for ${ex.id}", ex.options.contains(ex.correctAnswer))
          }
          is Exercise.FillBlank -> {
            assertTrue("FillBlank options < 2 for ${ex.id}", ex.options.size >= 2)
            assertTrue("FillBlank missing correctAnswer for ${ex.id}", ex.options.contains(ex.correctAnswer))
          }
          is Exercise.Listening -> {
            assertTrue("Listening options < 2 for ${ex.id}", ex.options.size >= 2)
            assertTrue("Listening missing correctAnswer for ${ex.id}", ex.options.contains(ex.correctAnswer))
          }
          is Exercise.WordBank -> {
            assertTrue("WordBank empty tokens for ${ex.id}", ex.orderedTokens.isNotEmpty())
            val tokenLowers = ex.orderedTokens.map { it.lowercase() }.toSet()
            ex.distractors.forEach { d ->
              assertFalse("Duplicate WordBank distractor '$d' in ${ex.id}", d.lowercase() in tokenLowers)
            }
          }
          is Exercise.MatchingPairs -> {
            assertTrue("MatchingPairs < 3 for ${ex.id}", ex.pairs.size >= 3)
          }
          is Exercise.TypeTranslation -> {
            assertTrue("TypeTranslation empty accepted for ${ex.id}", ex.acceptedAnswers.isNotEmpty())
          }
          is Exercise.Speaking -> {
            assertTrue("Speaking empty target for ${ex.id}", ex.targetText.isNotBlank())
          }
        }
      }
    }
  }

  @Test
  fun lessonRoundEngine_generatesFourDistinctProgressiveRoundsForEveryLesson() {
    // Verify the 4 universal mastery stages: آموزش -> آزمون -> املا -> آزمون طلایی
    assertTrue(com.example.data.curriculum.LessonRoundEngine.metadataFor(1).stageTitleFa.contains("آموزش"))
    assertTrue(com.example.data.curriculum.LessonRoundEngine.metadataFor(2).stageTitleFa.contains("آزمون"))
    assertTrue(com.example.data.curriculum.LessonRoundEngine.metadataFor(3).stageTitleFa.contains("املا"))
    assertTrue(com.example.data.curriculum.LessonRoundEngine.metadataFor(4).stageTitleFa.contains("طلایی"))

    val english = CurriculumRepository.getCourse("en")
    val allUnits = english.sections.flatMap { it.units }

    allUnits.forEach { unit ->
      unit.lessons.forEach { lesson ->
        val r1 = com.example.data.curriculum.LessonRoundEngine.buildExercisesForRound(lesson, 1, unit)
        val r2 = com.example.data.curriculum.LessonRoundEngine.buildExercisesForRound(lesson, 2, unit)
        val r3 = com.example.data.curriculum.LessonRoundEngine.buildExercisesForRound(lesson, 3, unit)
        val r4 = com.example.data.curriculum.LessonRoundEngine.buildExercisesForRound(lesson, 4, unit)

        assertTrue("R1 empty for ${lesson.id}", r1.size >= 3)
        assertTrue("R2 empty for ${lesson.id}", r2.size >= 4)
        assertTrue("R3 empty for ${lesson.id}", r3.size >= 4)
        assertTrue("R4 empty for ${lesson.id}", r4.size >= 5)

        // All 4 rounds must have unique IDs and distinct exercise sequences
        val sigs = listOf(r1, r2, r3, r4).map { round ->
          val ids = round.map { it.id }
          assertEquals("Duplicate exercise ID in ${lesson.id}", ids.size, ids.toSet().size)
          round.map { "${it::class.simpleName}:${it.promptFa.take(18)}" }
        }
        assertTrue("Rounds 1-4 not distinct enough for ${lesson.id}", sigs.toSet().size >= 3)

        // Round 1 (آموزش و تست فوری) MUST teach first with VocabIntro, test immediately, and NEVER cold-type!
        assertTrue("R1 must start with VocabIntro teach card in ${lesson.id}", r1.first() is Exercise.VocabIntro)
        assertTrue("R1 must include immediate MultipleChoice check in ${lesson.id}", r1.any { it is Exercise.MultipleChoice && !it.isReverseFaToEn })
        assertFalse("R1 must NOT contain cold TypeTranslation in ${lesson.id}", r1.any { it is Exercise.TypeTranslation })

        // Round 2 (آزمون معنی و شنیداری) MUST test both directions + Listening
        assertTrue("R2 missing direct meaning check in ${lesson.id}", r2.any { it is Exercise.MultipleChoice && !it.isReverseFaToEn })
        assertTrue("R2 missing reverse FA->EN in ${lesson.id}", r2.any { it is Exercise.MultipleChoice && it.isReverseFaToEn })
        assertTrue("R2 missing Listening in ${lesson.id}", r2.any { it is Exercise.Listening })

        // Round 3 (املا و نوشتار) MUST include Spelling (TypeTranslation) AND Speaking
        assertTrue("R3 missing Spelling (TypeTranslation) in ${lesson.id}", r3.any { it is Exercise.TypeTranslation })
        assertTrue("R3 missing Speaking in ${lesson.id}", r3.any { it is Exercise.Speaking })

        // Round 4 (آزمون طلایی 🏆) MUST combine Meaning + Reverse + Listening + Spelling + Speaking!
        assertTrue("R4 missing direct meaning check in ${lesson.id}", r4.any { it is Exercise.MultipleChoice && !it.isReverseFaToEn })
        assertTrue("R4 missing reverse recall in ${lesson.id}", r4.any { it is Exercise.MultipleChoice && it.isReverseFaToEn })
        assertTrue("R4 missing Listening in ${lesson.id}", r4.any { it is Exercise.Listening })
        assertTrue("R4 missing Spelling (TypeTranslation) in ${lesson.id}", r4.any { it is Exercise.TypeTranslation })
        assertTrue("R4 missing Speaking in ${lesson.id}", r4.any { it is Exercise.Speaking })
      }
    }
  }

  @Test
  fun acousticSoundEngine_synthesizesNonEmptyAudibleBuffers() {
    val engine = com.example.system.AcousticSoundEngine()
    val buffers = mapOf(
      "correct" to engine.correctBuffer,
      "wrong" to engine.wrongBuffer,
      "mastery" to engine.masteryFanfareBuffer,
      "pairMatch" to engine.pairMatchBuffer,
      "softTap" to engine.softTapBuffer,
      "tick" to engine.tickBuffer
    )
    buffers.forEach { (name, pcm) ->
      assertTrue("$name buffer too short", pcm.size > 4000)
      val peak = pcm.maxOf { kotlin.math.abs(it.toInt()) }
      assertTrue("$name buffer is silent (peak=$peak)", peak > 3000)
    }

    // Verify studio loudness normalization lifts quiet speech PCM cleanly and fades edges to 0
    val sampleCount = 2400
    val quietPcm = ByteArray(sampleCount * 2)
    for (i in 0 until sampleCount) {
      val s = (kotlin.math.sin(2.0 * kotlin.math.PI * 440.0 * i / 24000.0) * 6000.0).toInt().toShort()
      quietPcm[i * 2] = (s.toInt() and 0xFF).toByte()
      quietPcm[i * 2 + 1] = ((s.toInt() shr 8) and 0xFF).toByte()
    }
    val normalized = engine.normalizeAndDeClickPcm16(quietPcm, 24000)
    assertEquals(quietPcm.size, normalized.size)
    // First and last sample should be faded smoothly to 0 (click-free)
    val firstSample = ((normalized[1].toInt() shl 8) or (normalized[0].toInt() and 0xFF)).toShort()
    val lastSample = ((normalized[normalized.size - 1].toInt() shl 8) or (normalized[normalized.size - 2].toInt() and 0xFF)).toShort()
    assertEquals(0, firstSample.toInt())
    assertEquals(0, lastSample.toInt())
    engine.release()
  }

  @Test
  fun curriculumRepository_extractsCleanA1ToC2EnglishPhrasesForSingleNarrator() {
    val phrases = CurriculumRepository.extractAllSpeakablePhrases("en")
    assertTrue("Expected rich A1..C2 English phrase list, got ${phrases.size}", phrases.size >= 400)
    assertTrue("Expected 'Hello' in A1 phrases", phrases.contains("Hello"))
    phrases.forEach { p ->
      assertFalse("Persian characters leaked into speech phrase: $p", p.any { it in '\u0600'..'\u06FF' })
    }
  }

  @Test
  fun releaseAuthAndNetworkHelpers_enforceHttpsAndDeterministicNonceHash() {
    // Production domains default to HTTPS; local emulator/loopback keeps HTTP for dev
    assertEquals(
      "https://api.polandapp.ir/",
      com.example.data.remote.PolandApiFactory.normalizeBaseUrl("api.polandapp.ir")
    )
    assertEquals(
      "https://api.polandapp.ir/",
      com.example.data.remote.PolandApiFactory.normalizeBaseUrl("https://api.polandapp.ir///")
    )
    assertEquals(
      "http://10.0.2.2:8080/",
      com.example.data.remote.PolandApiFactory.normalizeBaseUrl("10.0.2.2:8080")
    )

    // SHA-256 hex nonce matches Go backend sha256Hex("hello") exactly
    assertEquals(
      "2cf24dba5fb0a30e26e83b2ac5b9e29e1b161e5c1fa7425e73043362938b9824",
      com.example.system.GoogleSignInManager.sha256Hex("hello")
    )
  }

  @Test
  fun multilingualCefrCourses_validateStructureRoundsAndSpeechExtraction() {
    val allIds = CurriculumRepository.allCourses.map { it.id }
    assertEquals(listOf("en", "es", "de", "zh", "ar", "ru", "fr"), allIds)

    val expectedTrueZeroGreetings = mapOf(
      "en" to "Hello",
      "es" to "Hola",
      "de" to "Hallo",
      "zh" to "你好",
      "ar" to "مرحباً",
      "ru" to "Привет",
      "fr" to "Bonjour"
    )
    expectedTrueZeroGreetings.forEach { (cid, greeting) ->
      val course = CurriculumRepository.getCourse(cid)
      val firstEx = course.sections.first().units.first().lessons.first().exercises.first()
      assertTrue("Expected MultipleChoice first exercise in $cid", firstEx is Exercise.MultipleChoice)
      assertEquals("True-Zero Unit 1 Lesson 1 must start with '$greeting' in $cid", greeting, (firstEx as Exercise.MultipleChoice).targetText)
    }

    val newCefrIds = listOf("es", "de", "zh", "ar", "ru", "fr")
    val globalLessonIds = mutableSetOf<String>()
    val globalUnitIds = mutableSetOf<String>()

    newCefrIds.forEach { cid ->
      val course = CurriculumRepository.getCourse(cid)
      assertEquals("Expected 6 CEFR sections (A1..C2) in $cid", 6, course.sections.size)
      assertEquals(
        "Expected exact CEFR levels A1..C2 in $cid",
        listOf("A1", "A2", "B1", "B2", "C1", "C2"),
        course.sections.map { it.level.badge }
      )
      assertEquals(
        "Expected 12 rich units (4 A1, 2 A2, 2 B1, 1 B2, 1 C1, 2 C2) in $cid",
        listOf(4, 2, 2, 1, 1, 2),
        course.sections.map { it.units.size }
      )
      val units = course.sections.flatMap { it.units }
      assertEquals("Expected 12 units in $cid", 12, units.size)
      val allLessons = units.flatMap { it.lessons }
      assertEquals("Expected 72 four-round lessons in $cid", 72, allLessons.size)

      units.forEach { unit ->
        assertTrue("Duplicate unit id ${unit.id}", globalUnitIds.add(unit.id))
        assertEquals("Expected 6 lessons in ${unit.id}", 6, unit.lessons.size)
        assertTrue("Expected >= 4 timed exercises in ${unit.id}", unit.timedExercises.size >= 4)

        unit.lessons.forEach { lesson ->
          assertTrue("Duplicate lesson id ${lesson.id}", globalLessonIds.add(lesson.id))

          // Verify all 4 progressive rounds follow Teach-First -> Meaning Quiz -> Spelling -> Golden Mastery
          val r1 = com.example.data.curriculum.LessonRoundEngine.buildExercisesForRound(lesson, 1, unit, course.nameFa)
          val r2 = com.example.data.curriculum.LessonRoundEngine.buildExercisesForRound(lesson, 2, unit, course.nameFa)
          val r3 = com.example.data.curriculum.LessonRoundEngine.buildExercisesForRound(lesson, 3, unit, course.nameFa)
          val r4 = com.example.data.curriculum.LessonRoundEngine.buildExercisesForRound(lesson, 4, unit, course.nameFa)
          assertTrue("R1 must start with VocabIntro in ${lesson.id}", r1.first() is Exercise.VocabIntro)
          assertTrue("R1 missing quick check MultipleChoice in ${lesson.id}", r1.any { it is Exercise.MultipleChoice && !it.isReverseFaToEn })
          assertFalse("R1 must not have TypeTranslation in ${lesson.id}", r1.any { it is Exercise.TypeTranslation })
          assertTrue("R2 too short in ${lesson.id}", r2.size >= 4)
          assertTrue("R3 too short in ${lesson.id}", r3.size >= 4)
          assertTrue("R4 too short in ${lesson.id}", r4.size >= 5)
          assertTrue("R2 missing reverse recall in ${lesson.id}", r2.any { it is Exercise.MultipleChoice && it.isReverseFaToEn })
          assertTrue("R3 missing Spelling (TypeTranslation) in ${lesson.id}", r3.any { it is Exercise.TypeTranslation })
          assertTrue("R3 missing Speaking in ${lesson.id}", r3.any { it is Exercise.Speaking })
          assertTrue("R4 missing direct meaning check in ${lesson.id}", r4.any { it is Exercise.MultipleChoice && !it.isReverseFaToEn })
          assertTrue("R4 missing reverse recall in ${lesson.id}", r4.any { it is Exercise.MultipleChoice && it.isReverseFaToEn })
          assertTrue("R4 missing Listening in ${lesson.id}", r4.any { it is Exercise.Listening })
          assertTrue("R4 missing Spelling (TypeTranslation) in ${lesson.id}", r4.any { it is Exercise.TypeTranslation })
          assertTrue("R4 missing Speaking in ${lesson.id}", r4.any { it is Exercise.Speaking })

          lesson.exercises.forEach { ex ->
            when (ex) {
              is Exercise.VocabIntro -> {
                assertTrue("VocabIntro empty target for ${ex.id}", ex.targetText.isNotBlank())
                assertTrue("VocabIntro empty meaning for ${ex.id}", ex.meaningFa.isNotBlank())
              }
              is Exercise.MultipleChoice -> {
                assertTrue("MC options < 2 for ${ex.id}", ex.options.size >= 2)
                assertTrue("MC missing correctAnswer for ${ex.id}", ex.options.contains(ex.correctAnswer))
              }
              is Exercise.FillBlank -> {
                assertTrue("FillBlank options < 2 for ${ex.id}", ex.options.size >= 2)
                assertTrue("FillBlank missing correctAnswer for ${ex.id}", ex.options.contains(ex.correctAnswer))
              }
              is Exercise.Listening -> {
                assertTrue("Listening options < 2 for ${ex.id}", ex.options.size >= 2)
                assertTrue("Listening missing correctAnswer for ${ex.id}", ex.options.contains(ex.correctAnswer))
              }
              is Exercise.WordBank -> {
                assertTrue("WordBank empty tokens for ${ex.id}", ex.orderedTokens.isNotEmpty())
                val tokenLowers = ex.orderedTokens.map { it.lowercase() }.toSet()
                ex.distractors.forEach { d ->
                  assertFalse("Duplicate WordBank distractor '$d' in ${ex.id}", d.lowercase() in tokenLowers)
                }
              }
              is Exercise.MatchingPairs -> assertTrue("MatchingPairs < 3 for ${ex.id}", ex.pairs.size >= 3)
              is Exercise.TypeTranslation -> assertTrue("TypeTranslation empty accepted for ${ex.id}", ex.acceptedAnswers.isNotEmpty())
              is Exercise.Speaking -> assertTrue("Speaking empty target for ${ex.id}", ex.targetText.isNotBlank())
            }
          }
        }
      }

      // Speakable phrase extraction must populate rich A1..C2 phrases for EVERY language including Arabic!
      val phrases = CurriculumRepository.extractAllSpeakablePhrases(cid)
      assertTrue("Expected >= 130 speakable phrases for $cid, got ${phrases.size}", phrases.size >= 130)

      // Every coach scenario must have a native starter line for this language
      CurriculumRepository.coachScenarios.forEach { sc ->
        assertTrue(
          "Missing coach starter for $cid in ${sc.id}",
          sc.starterByCourse[cid]?.isNotBlank() == true
        )
      }
    }

    // Verify dedicated single studio narrator per language (7 distinct official voices, zero overlap)
    val narrators = CurriculumRepository.allCourses.map { course ->
      com.example.system.AudioFeedbackManager.narratorForLanguage(course.ttsLanguageTag)
    }
    assertEquals(7, narrators.size)
    assertEquals(
      "Every language must have its own unique dedicated studio narrator voice",
      7,
      narrators.map { it.voiceName }.toSet().size
    )
    narrators.forEach { n ->
      assertTrue("Narrator voiceName blank", n.voiceName.isNotBlank())
      assertTrue("Narrator Persian name blank", n.displayNameFa.isNotBlank())
      assertTrue("Narrator promptLanguageSpec blank", n.promptLanguageSpec.isNotBlank())
    }

    // Multi-script answer normalization checks (Spanish accents, German ß, Russian ё, Arabic harakat, Chinese spacing)
    assertEquals(
      com.example.ui.screens.normalizeAnswer("¿Cuánto cuesta?"),
      com.example.ui.screens.normalizeAnswer("cuanto cuesta")
    )
    assertEquals(
      com.example.ui.screens.normalizeAnswer("Ich heiße Sara"),
      com.example.ui.screens.normalizeAnswer("ich heisse sara")
    )
    assertEquals(
      com.example.ui.screens.normalizeAnswer("Счёт, пожалуйста"),
      com.example.ui.screens.normalizeAnswer("счет пожалуйста")
    )
    assertEquals(
      com.example.ui.screens.normalizeAnswer("أريد قهوةً من فضلك"),
      com.example.ui.screens.normalizeAnswer("اريد قهوه من فضلك")
    )
    assertEquals(
      com.example.ui.screens.normalizeAnswer("我 是 学生"),
      com.example.ui.screens.normalizeAnswer("我是学生")
    )
  }

  @Test
  fun strictCurriculumProgression_preventsAboveLevelLeaksAcrossAllLanguages() {
    val emptyProgress = emptyMap<String, com.example.data.local.LessonProgressEntity>()

    CurriculumRepository.allCourses.forEach { course ->
      // 1. At zero progress: ONLY Section 0 (A1) Unit 0 Lesson 0 is unlocked!
      assertTrue("A1 section must be unlocked for ${course.id}", com.example.data.curriculum.CurriculumProgression.isSectionUnlocked(course, 0, emptyProgress))
      for (secIdx in 1 until course.sections.size) {
        assertFalse(
          "Higher section $secIdx MUST be locked at zero progress in ${course.id}",
          com.example.data.curriculum.CurriculumProgression.isSectionUnlocked(course, secIdx, emptyProgress)
        )
        assertFalse(
          "Higher section $secIdx Unit 0 MUST be locked at zero progress in ${course.id}",
          com.example.data.curriculum.CurriculumProgression.isUnitUnlocked(course, secIdx, 0, emptyProgress)
        )
      }

      val a1Unit0 = course.sections[0].units[0]
      val a1Unit1 = course.sections[0].units[1]
      assertTrue(com.example.data.curriculum.CurriculumProgression.isLessonUnlocked(course, a1Unit0.lessons[0].id, emptyProgress))
      assertFalse(com.example.data.curriculum.CurriculumProgression.isLessonUnlocked(course, a1Unit0.lessons[1].id, emptyProgress))
      assertFalse(com.example.data.curriculum.CurriculumProgression.isLessonUnlocked(course, a1Unit1.lessons[0].id, emptyProgress))
      assertFalse(com.example.data.curriculum.CurriculumProgression.isTimedBossUnlocked(course, a1Unit0.id, emptyProgress))

      // 2. Completing ONLY Lesson 0 unlocks Lesson 1, NOT Lesson 2 and NOT Timed Boss!
      val afterLesson0 = mapOf(
        a1Unit0.lessons[0].id to com.example.data.local.LessonProgressEntity(
          lessonId = a1Unit0.lessons[0].id,
          courseId = course.id,
          unitId = a1Unit0.id,
          completions = 1
        )
      )
      assertTrue(com.example.data.curriculum.CurriculumProgression.isLessonUnlocked(course, a1Unit0.lessons[1].id, afterLesson0))
      assertFalse(com.example.data.curriculum.CurriculumProgression.isLessonUnlocked(course, a1Unit0.lessons[2].id, afterLesson0))
      assertFalse(
        "Timed Boss MUST stay locked until ALL lessons of Unit 1 finish in ${course.id}",
        com.example.data.curriculum.CurriculumProgression.isTimedBossUnlocked(course, a1Unit0.id, afterLesson0)
      )

      // 3. Completing ALL lessons of Unit 0 unlocks Timed Boss AND Unit 1 Lesson 0 (still NOT Section A2!)
      val afterUnit0 = a1Unit0.lessons.associate { l ->
        l.id to com.example.data.local.LessonProgressEntity(
          lessonId = l.id,
          courseId = course.id,
          unitId = l.unitId,
          completions = 1
        )
      }
      assertTrue(com.example.data.curriculum.CurriculumProgression.isTimedBossUnlocked(course, a1Unit0.id, afterUnit0))
      assertTrue(com.example.data.curriculum.CurriculumProgression.isLessonUnlocked(course, a1Unit1.lessons[0].id, afterUnit0))
      assertFalse(com.example.data.curriculum.CurriculumProgression.isSectionUnlocked(course, 1, afterUnit0))

      // 4. Completing ALL lessons in Section 0 (A1) unlocks Section 1 (A2) Unit 0 Lesson 0!
      val afterSection0 = course.sections[0].units.flatMap { it.lessons }.associate { l ->
        l.id to com.example.data.local.LessonProgressEntity(
          lessonId = l.id,
          courseId = course.id,
          unitId = l.unitId,
          completions = 1
        )
      }
      assertTrue(com.example.data.curriculum.CurriculumProgression.isSectionUnlocked(course, 1, afterSection0))
      assertTrue(com.example.data.curriculum.CurriculumProgression.isUnitUnlocked(course, 1, 0, afterSection0))
      assertFalse("Section B1 must still be locked when only A1 is finished in ${course.id}", com.example.data.curriculum.CurriculumProgression.isSectionUnlocked(course, 2, afterSection0))

      // 5. Anti-leak: unlockedLessonsFor at zero progress ONLY returns A1 Unit 0 Lesson 0!
      val starterUnlocked = com.example.data.curriculum.CurriculumProgression.unlockedLessonsFor(course, emptyProgress)
      assertEquals(listOf(a1Unit0.lessons[0].id), starterUnlocked.map { it.id })

      // 6. Anti-leak: LessonRoundEngine on Lesson 0 Round 2 NEVER pulls future Lesson 5 vocabulary as distractors!
      val l0 = a1Unit0.lessons[0]
      val l0Pairs = com.example.data.curriculum.LessonRoundEngine.extractVerifiedPairs(l0)
      val l0EnSet = l0Pairs.map { it.first.lowercase() }.toSet()
      val r2 = com.example.data.curriculum.LessonRoundEngine.buildExercisesForRound(l0, 2, a1Unit0, course.nameFa)
      r2.filterIsInstance<Exercise.MultipleChoice>().filter { it.isReverseFaToEn }.forEach { mc ->
        mc.options.forEach { opt ->
          assertTrue(
            "Future untaught option '$opt' leaked into Lesson 1 Round 2 of ${course.id}!",
            opt.lowercase() in l0EnSet
          )
        }
      }
    }
  }

  @Test
  fun curriculumStatisticsAudit_printsVerifiedCountsForAllLanguages() {
    var grandSections = 0
    var grandUnits = 0
    var grandLessons = 0
    var grandRoundSessions = 0
    var grandTimedBosses = 0
    var grandUniqueTaughtItems = 0
    var grandSpeakablePhrases = 0

    println("=== POLAND VERIFIED CURRICULUM STATS ===")
    CurriculumRepository.allCourses.forEach { course ->
      val levels = course.sections.map { it.level.badge }
      val sections = course.sections.size
      val units = course.sections.sumOf { it.units.size }
      val lessons = course.sections.sumOf { s -> s.units.sumOf { it.lessons.size } }
      val roundSessions = lessons * 4
      val timedBosses = units
      val uniqueTaughtPairs = course.sections
        .flatMap { it.units }
        .flatMap { it.lessons }
        .flatMap { com.example.data.curriculum.LessonRoundEngine.extractVerifiedPairs(it) }
        .distinctBy { it.first.lowercase() }
      val singleWords = uniqueTaughtPairs.count { it.first.trim().split(Regex("\\s+")).size == 1 }
      val phrasesAndSentences = uniqueTaughtPairs.size - singleWords
      val speakable = CurriculumRepository.extractAllSpeakablePhrases(course.id).size
      val unitBreakdown = course.sections.joinToString(", ") { "${it.level.badge}:${it.units.size}u/${it.units.sumOf { u -> u.lessons.size }}l" }

      println(
        "LANG=${course.id} (${course.nameFa}) | levels=${levels.joinToString("-")} (${levels.size}) | " +
          "sections=$sections | units=$units | lessons=$lessons | 4roundSessions=$roundSessions | " +
          "bosses=$timedBosses | uniqueTaughtItems=${uniqueTaughtPairs.size} (words=$singleWords, phrases=$phrasesAndSentences) | " +
          "speakableAudio=$speakable | breakdown=[$unitBreakdown]"
      )

      grandSections += sections
      grandUnits += units
      grandLessons += lessons
      grandRoundSessions += roundSessions
      grandTimedBosses += timedBosses
      grandUniqueTaughtItems += uniqueTaughtPairs.size
      grandSpeakablePhrases += speakable
    }
    println(
      "TOTAL | languages=${CurriculumRepository.allCourses.size} | sections=$grandSections | " +
        "units=$grandUnits | lessons=$grandLessons | 4roundSessions=$grandRoundSessions | " +
        "bosses=$grandTimedBosses | uniqueTaughtItems=$grandUniqueTaughtItems | speakableAudio=$grandSpeakablePhrases"
    )
    println("=== END STATS ===")
    assertEquals(7, CurriculumRepository.allCourses.size)
  }

  @Test
  fun persianPronunciationEngine_coversAllSevenLanguagesWithoutUntranscribedScripts() {
    val engine = com.example.data.curriculum.PersianPronunciationEngine

    // 1. Spot-check authentic vocalized Persian pronunciations across all 7 languages
    assertEquals("هِلو", engine.transcribe("Hello", "en"))
    assertEquals("گود مُرنینگ", engine.transcribe("Good morning", "en"))
    assertEquals("اُلا", engine.transcribe("Hola", "es"))
    assertEquals("هالو", engine.transcribe("Hallo", "de"))
    assertEquals("بُنژور", engine.transcribe("Bonjour", "fr"))
    assertEquals("پریویِت", engine.transcribe("Привет", "ru"))
    assertEquals("مَرحَباً", engine.transcribe("مرحباً", "ar"))
    assertEquals("سَلام", engine.transcribe("سلام", "ar"))
    assertEquals("نی هائو", engine.transcribe("你好", "zh"))
    assertEquals("شیِه‌شیِه", engine.transcribe("谢谢", "zh"))

    // 2. Exhaustive audit across ALL 7 languages: every speakable phrase + every WordBank token + every FillBlank option
    val missingHanzi = linkedSetOf<Char>()
    CurriculumRepository.allCourses.forEach { course ->
      val allTargetStrings = linkedSetOf<String>()
      allTargetStrings.addAll(CurriculumRepository.extractAllSpeakablePhrases(course.id))
      course.sections.flatMap { it.units }.flatMap { it.lessons }.forEach { lesson ->
        lesson.exercises.forEach { ex ->
          when (ex) {
            is Exercise.WordBank -> {
              allTargetStrings.addAll(ex.orderedTokens)
              allTargetStrings.addAll(ex.distractors)
            }
            is Exercise.FillBlank -> {
              allTargetStrings.add(ex.sentenceWithBlank)
              allTargetStrings.addAll(ex.options)
            }
            is Exercise.MatchingPairs -> {
              ex.pairs.forEach { allTargetStrings.add(it.first) }
            }
            else -> Unit
          }
        }
      }

      allTargetStrings.forEach { phrase ->
        val pron = engine.transcribe(phrase, course.id)
        assertTrue(
          "Blank pronunciation for [${course.id}] '$phrase'",
          pron.isNotBlank()
        )
        // Must contain ZERO untranscribed Latin, Cyrillic, or CJK Hanzi characters
        val leftoverLatin = pron.filter { it in 'A'..'Z' || it in 'a'..'z' }
        val leftoverCyrillic = pron.filter { it in '\u0400'..'\u04FF' }
        val leftoverCjk = pron.filter { it in '\u4E00'..'\u9FFF' }
        if (leftoverCjk.isNotEmpty()) {
          leftoverCjk.forEach { missingHanzi.add(it) }
        }
        assertTrue(
          "Untranscribed Latin '$leftoverLatin' in [${course.id}] '$phrase' -> '$pron'",
          leftoverLatin.isEmpty()
        )
        assertTrue(
          "Untranscribed Cyrillic '$leftoverCyrillic' in [${course.id}] '$phrase' -> '$pron'",
          leftoverCyrillic.isEmpty()
        )
        // For Chinese, check every single Hanzi character was mapped (collect any missing for diagnostics)
        if (course.id == "zh") {
          phrase.filter { it in '\u4E00'..'\u9FFF' }.forEach { ch ->
            if (engine.transcribe(ch.toString(), "zh").isBlank()) {
              missingHanzi.add(ch)
            }
          }
        }
      }
    }
    assertTrue(
      "Missing Chinese Hanzi mappings: ${missingHanzi.joinToString(", ")}",
      missingHanzi.isEmpty()
    )
  }
}
