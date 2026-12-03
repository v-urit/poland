#!/usr/bin/env node
/**
 * Applies all 7 expanded CEFR A1–C2 language curricula (de, fr, tr, ar, ru, zh, hy)
 * to `flutter_app/assets/curriculum/courses.json`, bringing ALL 9 languages in Poland (پولند)
 * to the complete official CEFR A1–C2 standard:
 *   - 6 CEFR Sections: [10, 10, 10, 10, 10, 6]
 *   - 56 Units / 336 Lessons per language
 *   - 504 Units / 3,024 Lessons across all 9 languages
 */
import fs from 'node:fs';
import path from 'node:path';
import { applyUnitsToCourse } from './cefr_unit_builder.mjs';
import { DE_CONFIG, DE_UNITS } from './curriculum_data/de_units.mjs';
import { FR_CONFIG, FR_UNITS } from './curriculum_data/fr_units.mjs';
import { TR_CONFIG, TR_UNITS } from './curriculum_data/tr_units.mjs';
import { AR_CONFIG, AR_UNITS } from './curriculum_data/ar_units.mjs';
import { RU_CONFIG, RU_UNITS } from './curriculum_data/ru_units.mjs';
import { ZH_CONFIG, ZH_UNITS } from './curriculum_data/zh_units.mjs';
import { HY_CONFIG, HY_UNITS } from './curriculum_data/hy_units.mjs';

const COURSES_PATH = path.resolve('flutter_app/assets/curriculum/courses.json');
const EXPECTED_LEVELS = [
  ['BASIC', 10],
  ['ELEMENTARY', 10],
  ['INTERMEDIATE', 10],
  ['UPPER_INTERMEDIATE', 10],
  ['ADVANCED', 10],
  ['MASTERY', 6],
];

const data = JSON.parse(fs.readFileSync(COURSES_PATH, 'utf8'));

const modules = [
  ['de', DE_CONFIG, DE_UNITS],
  ['fr', FR_CONFIG, FR_UNITS],
  ['tr', TR_CONFIG, TR_UNITS],
  ['ar', AR_CONFIG, AR_UNITS],
  ['ru', RU_CONFIG, RU_UNITS],
  ['zh', ZH_CONFIG, ZH_UNITS],
  ['hy', HY_CONFIG, HY_UNITS],
];

for (const [courseId, config, units] of modules) {
  const res = applyUnitsToCourse(data, courseId, config, units);
  console.log(
    `[${res.courseId}] added=${res.added} updated=${res.updated} totalUnits=${res.totalUnits} totalLessons=${res.totalLessons} (${res.counts})`
  );
}

// Strict validation across ALL 9 courses
const seenUnitIds = new Set();
const seenLessonIds = new Set();
const seenExIds = new Set();
let grandUnits = 0;
let grandLessons = 0;
let grandExercises = 0;

for (const course of data.courses) {
  if (course.sections.length !== EXPECTED_LEVELS.length) {
    throw new Error(`Course ${course.id} has ${course.sections.length} sections (expected 6)`);
  }
  for (let i = 0; i < EXPECTED_LEVELS.length; i++) {
    const [expectedLevel, expectedCount] = EXPECTED_LEVELS[i];
    const sec = course.sections[i];
    if (sec.level !== expectedLevel) {
      throw new Error(`Course ${course.id} section ${i} is ${sec.level} (expected ${expectedLevel})`);
    }
    if (sec.units.length !== expectedCount) {
      throw new Error(
        `Course ${course.id} ${sec.level} has ${sec.units.length} units (expected ${expectedCount})`
      );
    }
    for (const unit of sec.units) {
      if (seenUnitIds.has(unit.id)) throw new Error(`Duplicate unit ID: ${unit.id}`);
      seenUnitIds.add(unit.id);
      grandUnits++;
      if (!Array.isArray(unit.lessons) || unit.lessons.length !== 6) {
        throw new Error(`Unit ${unit.id} has ${unit.lessons?.length} lessons (expected 6)`);
      }
      for (const lesson of unit.lessons) {
        if (seenLessonIds.has(lesson.id)) throw new Error(`Duplicate lesson ID: ${lesson.id}`);
        seenLessonIds.add(lesson.id);
        grandLessons++;
        if (!Array.isArray(lesson.exercises) || lesson.exercises.length < 4) {
          throw new Error(`Lesson ${lesson.id} has too few exercises`);
        }
        for (const ex of lesson.exercises) {
          if (seenExIds.has(ex.id)) throw new Error(`Duplicate exercise ID: ${ex.id}`);
          seenExIds.add(ex.id);
          grandExercises++;
          if (Array.isArray(ex.options)) {
            if (ex.options.length < 2) {
              throw new Error(`Exercise ${ex.id} has < 2 options`);
            }
            if (!ex.options.includes(ex.correctAnswer)) {
              throw new Error(`Exercise ${ex.id} correctAnswer not in options!`);
            }
          }
        }
      }
    }
  }
}

fs.writeFileSync(COURSES_PATH, JSON.stringify(data, null, 2) + '\n', 'utf8');
console.log(
  `\nSUCCESS: All ${data.courses.length} languages expanded & verified -> ${grandUnits} units, ${grandLessons} lessons, ${grandExercises} exercises.`
);
