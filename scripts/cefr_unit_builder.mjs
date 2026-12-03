#!/usr/bin/env node
/**
 * Shared CEFR A1–C2 Unit Builder for Poland (پولند).
 * Builds authentic 6-lesson units strictly aligned with `Exercise.fromJson` in
 * `flutter_app/lib/data/models/models.dart` and the 4-Round Duolingo Engine.
 */

export function buildUnitJson(langConfig, spec, numberInSection) {
  const {
    langNameFa,
    blankFallbackPool,
    tokenizeTarget = (s) => s.split(/\s+/).filter(Boolean),
  } = langConfig;

  const { id, titleFa, subtitleFa, grammarGuideFa, items } = spec;
  if (!Array.isArray(items) || items.length < 12) {
    throw new Error(`Unit ${id} must contain at least 12 items (got ${items?.length})`);
  }

  const group1 = items.slice(0, 4);
  const group2 = items.slice(4, 8);
  const group3 = items.slice(8, 12);

  const pickDistractorsFa = (pool, correctFa) => {
    const out = [correctFa];
    const seen = new Set([correctFa.trim()]);
    for (const row of pool) {
      const fa = String(row[1]).trim();
      if (fa && !seen.has(fa)) {
        seen.add(fa);
        out.push(fa);
        if (out.length === 4) break;
      }
    }
    return out;
  };

  const pickDistractorsTarget = (pool, correctTarget) => {
    const out = [correctTarget];
    const seen = new Set([correctTarget.trim()]);
    for (const row of pool) {
      const t = String(row[0]).trim();
      if (t && !seen.has(t)) {
        seen.add(t);
        out.push(t);
        if (out.length === 4) break;
      }
    }
    return out;
  };

  const pickDistractorTokens = (pool, correctTokens) => {
    const used = new Set(correctTokens.map((t) => t.toLowerCase()));
    const out = [];
    for (const [target] of pool) {
      for (const tok of tokenizeTarget(target)) {
        const clean = tok.trim();
        if (clean && !used.has(clean.toLowerCase())) {
          used.add(clean.toLowerCase());
          out.push(clean);
          if (out.length >= 2) return out;
        }
      }
    }
    return out;
  };

  const makeVocabLesson = (lessonNum, title, iconType, grp) => {
    const lid = `${id}_l${lessonNum}`;
    const exercises = [];
    grp.forEach(([target, fa, tip], idx) => {
      exercises.push({
        type: 'multiple_choice',
        id: `${lid}_q${idx + 1}`,
        promptFa: 'واژه و عبارت جدید: معنی صحیح کدام است؟',
        targetText: target,
        options: pickDistractorsFa(items, fa),
        correctAnswer: fa,
        grammarTipFa: tip,
        speakTarget: true,
        isReverseFaToEn: false,
      });
    });
    exercises.push({
      type: 'matching_pairs',
      id: `${lid}_q5`,
      promptFa: `هر عبارت ${langNameFa} را به معادل فارسی وصل کنید`,
      pairs: grp.map(([target, fa]) => [target, fa]),
      grammarTipFa: 'عالی! جفت‌سازی باعث تثبیت سریع واژگان جدید در حافظه بلندمدت می‌شود.',
    });
    exercises.push({
      type: 'listening',
      id: `${lid}_q6`,
      promptFa: 'گوش دهید و عبارت درست را انتخاب کنید',
      targetText: grp[0][0],
      options: pickDistractorsTarget(items, grp[0][0]),
      correctAnswer: grp[0][0],
      grammarTipFa: grp[0][2],
    });
    exercises.push({
      type: 'speaking',
      id: `${lid}_q7`,
      promptFa: 'با صدای بلند و شفاف تلفظ کنید',
      targetText: grp[1][0],
      meaningFa: grp[1][1],
      grammarTipFa: grp[1][2],
    });
    return {
      id: lid,
      unitId: id,
      orderIndex: lessonNum - 1,
      titleFa: title,
      topicFa: grp.map((x) => x[0]).slice(0, 3).join(' • '),
      iconType,
      exercises,
    };
  };

  // Lesson 4: Sentence patterns & listening across group1 + group2
  const l4Items = [group1[2], group1[3], group2[0], group2[2]];
  const l4Tokens = tokenizeTarget(group2[2][0]);
  const l4 = {
    id: `${id}_l4`,
    unitId: id,
    orderIndex: 3,
    titleFa: 'کاربرد در جمله و شنیداری',
    topicFa: 'ساختارهای کلیدی و درک شنیداری',
    iconType: 'CHAT',
    exercises: [
      ...l4Items.slice(0, 3).map(([target, fa, tip], idx) => ({
        type: 'multiple_choice',
        id: `${id}_l4_q${idx + 1}`,
        promptFa: 'معنی صحیح این عبارت کدام است؟',
        targetText: target,
        options: pickDistractorsFa(items, fa),
        correctAnswer: fa,
        grammarTipFa: tip,
        speakTarget: true,
        isReverseFaToEn: false,
      })),
      {
        type: 'matching_pairs',
        id: `${id}_l4_q4`,
        promptFa: 'عبارت‌های کلیدی را جفت کنید',
        pairs: l4Items.map(([target, fa]) => [target, fa]),
        grammarTipFa: 'مرور ترکیبی کمک می‌کند بین مفاهیم نزدیک تفاوت بگذارید.',
      },
      {
        type: 'listening',
        id: `${id}_l4_q5`,
        promptFa: 'گوش دهید و جمله درست را انتخاب کنید',
        targetText: group2[1][0],
        options: pickDistractorsTarget(items, group2[1][0]),
        correctAnswer: group2[1][0],
        grammarTipFa: group2[1][2],
      },
      {
        type: 'word_bank',
        id: `${id}_l4_q6`,
        promptFa: 'کلمات را به ترتیب درست بچینید',
        targetText: group2[2][1],
        orderedTokens: l4Tokens,
        distractors: pickDistractorTokens(items, l4Tokens),
        grammarTipFa: group2[2][2],
        isLetterSpelling: false,
      },
      {
        type: 'speaking',
        id: `${id}_l4_q7`,
        promptFa: `جمله زیر را با آهنگ طبیعی ${langNameFa} بخوانید`,
        targetText: group2[3][0],
        meaningFa: group2[3][1],
        grammarTipFa: group2[3][2],
      },
    ],
  };

  // Auto-derive fill-in-the-blank exercises from explicit blank items or multi-token sentences
  const deriveBlank = (item) => {
    if (item.length >= 5 && item[3] && item[4]) {
      return item;
    }
    const toks = tokenizeTarget(item[0]);
    if (toks.length >= 2) {
      const targetTok = toks[Math.min(1, toks.length - 1)];
      const sentenceWithBlank = item[0].replace(targetTok, '___');
      return [item[0], item[1], item[2], sentenceWithBlank, targetTok];
    }
    return [item[0], item[1], item[2], '___', item[0]];
  };

  const blankCandidates = items.filter((x) => x.length >= 5 && x[3] && x[4]);
  const b1 = blankCandidates[0] || deriveBlank(group3[0]);
  const b2 = blankCandidates[1] || deriveBlank(group3[1]);

  const makeBlankOptions = (ans) => {
    const opts = [ans];
    const seen = new Set([ans.toLowerCase()]);
    // Prefer tokens from the same unit first, then fallback pool
    for (const row of items) {
      for (const tok of tokenizeTarget(row[0])) {
        const clean = tok.replace(/[.,?!؟،։՞՜«»"']/g, '').trim();
        if (clean && clean.length >= 2 && !seen.has(clean.toLowerCase())) {
          seen.add(clean.toLowerCase());
          opts.push(clean);
          if (opts.length === 4) return opts;
        }
      }
    }
    for (const cand of blankFallbackPool) {
      if (!seen.has(cand.toLowerCase())) {
        seen.add(cand.toLowerCase());
        opts.push(cand);
        if (opts.length === 4) break;
      }
    }
    return opts;
  };

  // Lesson 5: Context, fill-in-the-blank & writing
  const l5Tokens = tokenizeTarget(group3[2][0]);
  const l5HintStart = tokenizeTarget(group3[3][0])[0] || group3[3][0].slice(0, 3);
  const l5 = {
    id: `${id}_l5`,
    unitId: id,
    orderIndex: 4,
    titleFa: 'جمله‌سازی و گرامر کاربردی',
    topicFa: 'تکمیل جمله، ترجمه و کاربرد واقعی',
    iconType: 'BOOK',
    exercises: [
      {
        type: 'multiple_choice',
        id: `${id}_l5_q1`,
        promptFa: 'معنی دقیق این جمله چیست؟',
        targetText: group3[0][0],
        options: pickDistractorsFa(items, group3[0][1]),
        correctAnswer: group3[0][1],
        grammarTipFa: group3[0][2],
        speakTarget: true,
        isReverseFaToEn: false,
      },
      {
        type: 'multiple_choice',
        id: `${id}_l5_q2`,
        promptFa: `معادل ${langNameFa} این عبارت کدام است؟`,
        targetText: group3[1][1],
        options: pickDistractorsTarget(items, group3[1][0]),
        correctAnswer: group3[1][0],
        grammarTipFa: group3[1][2],
        speakTarget: false,
        isReverseFaToEn: true,
      },
      {
        type: 'fill_blank',
        id: `${id}_l5_q3`,
        promptFa: 'جای خالی را با واژه درست کامل کنید',
        sentenceWithBlank: b1[3],
        translationFa: b1[1],
        options: makeBlankOptions(b1[4]),
        correctAnswer: b1[4],
        grammarTipFa: b1[2],
      },
      {
        type: 'word_bank',
        id: `${id}_l5_q4`,
        promptFa: `جمله ${langNameFa} را با کاشی‌ها بسازید`,
        targetText: group3[2][1],
        orderedTokens: l5Tokens,
        distractors: pickDistractorTokens(items, l5Tokens),
        grammarTipFa: group3[2][2],
        isLetterSpelling: false,
      },
      {
        type: 'type_translation',
        id: `${id}_l5_q5`,
        promptFa: `معادل ${langNameFa} را تایپ کنید`,
        targetText: group3[3][1],
        acceptedAnswers: [group3[3][0]],
        hintFa: `شروع با: ${l5HintStart}`,
        grammarTipFa: group3[3][2],
      },
      {
        type: 'speaking',
        id: `${id}_l5_q6`,
        promptFa: 'با اعتمادبه‌نفس تلفظ کنید',
        targetText: group3[0][0],
        meaningFa: group3[0][1],
        grammarTipFa: group3[0][2],
      },
    ],
  };

  // Lesson 6: Mastery Trophy Review
  const l6HintStart = tokenizeTarget(group2[0][0])[0] || group2[0][0].slice(0, 3);
  const l6 = {
    id: `${id}_l6`,
    unitId: id,
    orderIndex: 5,
    titleFa: `آزمون استادی: ${titleFa}`,
    topicFa: 'مرور جامع واژگان، شنیداری و گرامر یونیت',
    iconType: 'TROPHY',
    exercises: [
      {
        type: 'matching_pairs',
        id: `${id}_l6_q1`,
        promptFa: 'مرور کلیدی: همه عبارت‌ها را جفت کنید',
        pairs: [group1[0], group2[0], group3[0], group3[3]].map(([t, fa]) => [t, fa]),
        grammarTipFa: 'مرور کامل ستون‌های اصلی یونیت!',
      },
      {
        type: 'listening',
        id: `${id}_l6_q2`,
        promptFa: 'بشنوید و دقیق‌ترین گزینه را انتخاب کنید',
        targetText: group3[1][0],
        options: pickDistractorsTarget(items, group3[1][0]),
        correctAnswer: group3[1][0],
        grammarTipFa: group3[1][2],
      },
      {
        type: 'fill_blank',
        id: `${id}_l6_q3`,
        promptFa: 'جای خالی را کامل کنید',
        sentenceWithBlank: b2[3],
        translationFa: b2[1],
        options: makeBlankOptions(b2[4]),
        correctAnswer: b2[4],
        grammarTipFa: b2[2],
      },
      {
        type: 'type_translation',
        id: `${id}_l6_q4`,
        promptFa: `به ${langNameFa} بنویسید`,
        targetText: group2[0][1],
        acceptedAnswers: [group2[0][0]],
        hintFa: `شروع با: ${l6HintStart}`,
        grammarTipFa: group2[0][2],
      },
      {
        type: 'speaking',
        id: `${id}_l6_q5`,
        promptFa: 'تلفظ نهایی یونیت را تمرین کنید',
        targetText: group3[2][0],
        meaningFa: group3[2][1],
        grammarTipFa: group3[2][2],
      },
    ],
  };

  const lessons = [
    makeVocabLesson(1, 'واژگان و مفاهیم پایه', 'STAR', group1),
    makeVocabLesson(2, 'گسترش واژگان و عبارات', 'CHAT', group2),
    makeVocabLesson(3, 'جملات کاربردی و شنیداری', 'HEADPHONES', group3),
    l4,
    l5,
    l6,
  ];

  const timedExercises = [
    {
      type: 'multiple_choice',
      id: `${id}_t1`,
      promptFa: 'معنی صحیح این عبارت کدام است؟',
      targetText: group1[0][0],
      options: pickDistractorsFa(items, group1[0][1]),
      correctAnswer: group1[0][1],
      grammarTipFa: group1[0][2],
      speakTarget: true,
      isReverseFaToEn: false,
    },
    {
      type: 'multiple_choice',
      id: `${id}_t2`,
      promptFa: `معادل ${langNameFa} این عبارت کدام است؟`,
      targetText: group2[1][1],
      options: pickDistractorsTarget(items, group2[1][0]),
      correctAnswer: group2[1][0],
      grammarTipFa: group2[1][2],
      speakTarget: false,
      isReverseFaToEn: true,
    },
    {
      type: 'listening',
      id: `${id}_t3`,
      promptFa: 'گوش دهید و عبارت درست را انتخاب کنید',
      targetText: group3[0][0],
      options: pickDistractorsTarget(items, group3[0][0]),
      correctAnswer: group3[0][0],
      grammarTipFa: group3[0][2],
    },
    {
      type: 'fill_blank',
      id: `${id}_t4`,
      promptFa: 'جای خالی را کامل کنید',
      sentenceWithBlank: b1[3],
      translationFa: b1[1],
      options: makeBlankOptions(b1[4]),
      correctAnswer: b1[4],
      grammarTipFa: b1[2],
    },
  ];

  return {
    id,
    number: numberInSection,
    titleFa,
    subtitleFa,
    grammarGuideFa,
    timedChallengeTitleFa: `چالش تایمی ${langNameFa} • یونیت ${numberInSection}`,
    timedChallengeSeconds: 85,
    timedExercises,
    lessons,
  };
}

export function applyUnitsToCourse(data, courseId, langConfig, unitSpecs) {
  const course = data.courses.find((c) => c.id === courseId);
  if (!course) throw new Error(`Course ${courseId} not found in courses.json!`);

  let added = 0;
  let updated = 0;
  for (const spec of unitSpecs) {
    const sec = course.sections.find((s) => s.level === spec.level);
    if (!sec) throw new Error(`Section ${spec.level} not found in ${courseId}`);
    const existingIdx = sec.units.findIndex((u) => u.id === spec.id);
    if (existingIdx !== -1) {
      const num = sec.units[existingIdx].number ?? existingIdx + 1;
      sec.units[existingIdx] = buildUnitJson(langConfig, spec, num);
      updated++;
    } else {
      const nextNumber = sec.units.length + 1;
      sec.units.push(buildUnitJson(langConfig, spec, nextNumber));
      added++;
    }
  }
  const counts = course.sections.map((s) => `${s.level}:${s.units.length}`).join(',');
  const total = course.sections.reduce((a, s) => a + s.units.length, 0);
  return { courseId, added, updated, totalUnits: total, totalLessons: total * 6, counts };
}
