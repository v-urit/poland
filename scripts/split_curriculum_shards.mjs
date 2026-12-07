#!/usr/bin/env node
/**
 * Splits the monolithic `flutter_app/assets/curriculum/courses.json` (18 MB)
 * into a lightweight startup manifest + 9 independent per-language shards:
 *   - flutter_app/assets/curriculum/manifest.json (~15 KB)
 *   - flutter_app/assets/curriculum/courses/<lang>.json (~1.8 MB raw / ~160 KB gzip each)
 */
import fs from 'node:fs';
import path from 'node:path';

const ROOT = process.cwd();
const SRC = path.join(ROOT, 'flutter_app/assets/curriculum/courses.json');
const MANIFEST_OUT = path.join(ROOT, 'flutter_app/assets/curriculum/manifest.json');
const SHARDS_DIR = path.join(ROOT, 'flutter_app/assets/curriculum/courses');

const raw = JSON.parse(fs.readFileSync(SRC, 'utf8'));
const courses = Array.isArray(raw) ? raw : (raw.courses || []);

fs.mkdirSync(SHARDS_DIR, { recursive: true });

const courseSummaries = [];
for (const course of courses) {
  const sections = course.sections || [];
  let unitCount = 0;
  let lessonCount = 0;
  const levelBadges = [];
  for (const sec of sections) {
    const units = sec.units || [];
    unitCount += units.length;
    for (const u of units) {
      lessonCount += (u.lessons || []).length;
    }
    levelBadges.push(sec.level);
  }
  courseSummaries.push({
    id: course.id,
    nameFa: course.nameFa,
    nativeName: course.nativeName,
    flagEmoji: course.flagEmoji,
    ttsLanguageTag: course.ttsLanguageTag,
    sectionCount: sections.length,
    unitCount,
    lessonCount,
    levels: levelBadges,
  });

  const shardPath = path.join(SHARDS_DIR, `${course.id}.json`);
  fs.writeFileSync(shardPath, JSON.stringify(course), 'utf8');
}

const manifest = {
  version: 2,
  courseSummaries,
  coachScenarios: raw.coachScenarios || [],
  shopOffers: raw.shopOffers || [],
};
fs.writeFileSync(MANIFEST_OUT, JSON.stringify(manifest), 'utf8');

console.log(
  `Split ${courses.length} languages into ${SHARDS_DIR} + manifest (${(
    fs.statSync(MANIFEST_OUT).size / 1024
  ).toFixed(1)} KB)`,
);
for (const s of courseSummaries) {
  const sz = fs.statSync(path.join(SHARDS_DIR, `${s.id}.json`)).size;
  console.log(`  - ${s.id}: ${s.unitCount} units, ${s.lessonCount} lessons (${(sz / 1024).toFixed(0)} KB)`);
}
