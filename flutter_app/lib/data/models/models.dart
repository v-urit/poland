import 'package:flutter/material.dart';
import 'quest_models.dart';
import 'streak_models.dart';
export 'quest_models.dart';
export 'streak_models.dart';

enum ThemeModeSetting {
  system('مطابق سیستم'),
  light('روشن'),
  dark('تاریک');

  final String labelFa;
  const ThemeModeSetting(this.labelFa);

  static ThemeModeSetting fromName(String? value) {
    return ThemeModeSetting.values.firstWhere(
      (e) => e.name.toUpperCase() == (value ?? '').toUpperCase(),
      orElse: () => ThemeModeSetting.system,
    );
  }

  ThemeMode toFlutterThemeMode() {
    switch (this) {
      case ThemeModeSetting.system:
        return ThemeMode.system;
      case ThemeModeSetting.light:
        return ThemeMode.light;
      case ThemeModeSetting.dark:
        return ThemeMode.dark;
    }
  }
}

enum PandaIconStage {
  day1Sleep(
    stageNumber: 1,
    aliasSuffix: '.LauncherDay1Sleep',
    dayLabelFa: 'روز اول (فعال)',
    titleFa: 'اُرا در حالت آرام و آسوده',
    descriptionFa: 'خیالش راحته! با انجام هر درس، آیکون برنامه فوراً به این حالت برمی‌گرده.',
    previewAsset: 'assets/images/img_panda_day1_sleep.png',
  ),
  day2Peek(
    stageNumber: 2,
    aliasSuffix: '.LauncherDay2Peek',
    dayLabelFa: 'روز دوم غیبت',
    titleFa: 'نگاه با یک چشم بیدار',
    descriptionFa: 'یه چشمش رو باز کرده ببینه چرا امروز نیومدی تمرین کنی!',
    previewAsset: 'assets/images/img_panda_day2_peek.png',
  ),
  day3Suspicious(
    stageNumber: 3,
    aliasSuffix: '.LauncherDay3Suspicious',
    dayLabelFa: 'روز سوم غیبت',
    titleFa: 'نگاه کنجکاو و شکاک اُرا',
    descriptionFa: 'با شک و تردید نگاهت می‌کنه... نکنه یادگیری زبان رو ول کردی؟',
    previewAsset: 'assets/images/img_panda_day3_suspicious.png',
  ),
  day4Surprised(
    stageNumber: 4,
    aliasSuffix: '.LauncherDay4Surprised',
    dayLabelFa: 'روز چهارم غیبت',
    titleFa: 'تعجب با چشمان باز',
    descriptionFa: 'چشماش گرد شده و باورش نمی‌شه هنوز سر نزدی!',
    previewAsset: 'assets/images/img_panda_day4_surprised.png',
  ),
  day5SitUp(
    stageNumber: 5,
    aliasSuffix: '.LauncherDay5SitUp',
    dayLabelFa: 'روز پنجم و ششم',
    titleFa: 'بلند شده و خیره نشسته',
    descriptionFa: 'دیگه نخوابیده! صاف نشسته و جدی منتظره برگردی درس بخونی.',
    previewAsset: 'assets/images/img_panda_day5_situp.png',
  ),
  day7EmptyGray(
    stageNumber: 6,
    aliasSuffix: '.LauncherDay7EmptyGray',
    dayLabelFa: 'روز هفتم به بعد',
    titleFa: 'اُرا خاموش و خاکستری',
    descriptionFa: 'اُرا منتظر بازگشت توست! با انجام فقط یک درس دوباره روشن و درخشان می‌شه.',
    previewAsset: null,
  );

  final int stageNumber;
  final String aliasSuffix;
  final String dayLabelFa;
  final String titleFa;
  final String descriptionFa;
  final String? previewAsset;

  const PandaIconStage({
    required this.stageNumber,
    required this.aliasSuffix,
    required this.dayLabelFa,
    required this.titleFa,
    required this.descriptionFa,
    required this.previewAsset,
  });

  static PandaIconStage fromInactiveDays(int daysInactive) {
    if (daysInactive <= 1) return PandaIconStage.day1Sleep;
    if (daysInactive == 2) return PandaIconStage.day2Peek;
    if (daysInactive == 3) return PandaIconStage.day3Suspicious;
    if (daysInactive == 4) return PandaIconStage.day4Surprised;
    if (daysInactive <= 6) return PandaIconStage.day5SitUp;
    return PandaIconStage.day7EmptyGray;
  }

  static PandaIconStage fromStageNumber(int num) {
    return PandaIconStage.values.firstWhere(
      (s) => s.stageNumber == num,
      orElse: () => PandaIconStage.day1Sleep,
    );
  }
}

enum LeagueTier {
  bronze(1, 'لیگ برنز', 0, 0xFFCD7F32, 0xFFF2B679, 0xFF8C4E18, 0xFFFFE0B2),
  silver(2, 'لیگ نقره', 120, 0xFFA4B1BC, 0xFFE6EEF5, 0xFF647380, 0xFFFFFFFF),
  gold(3, 'لیگ طلا', 260, 0xFFFFC800, 0xFFFFEB85, 0xFFC28700, 0xFFFFF8D6),
  sapphire(4, 'لیگ سافایر', 420, 0xFF1CB0F6, 0xFF8BE0FF, 0xFF0E6FA3, 0xFFE0F7FF),
  ruby(5, 'لیگ روبی', 620, 0xFFFF4B4B, 0xFFFF9696, 0xFFB01E28, 0xFFFFD6D9),
  emerald(6, 'لیگ زمرد', 860, 0xFF58CC02, 0xFFA5F26B, 0xFF348200, 0xFFE4FFCC),
  amethyst(7, 'لیگ آمیتیست', 1150, 0xFFCE82FF, 0xFFEAC2FF, 0xFF7B3CB0, 0xFFF6E6FF),
  pearl(8, 'لیگ مروارید', 1500, 0xFFFF86D0, 0xFFFFD1EE, 0xFFB8458B, 0xFFFFF0F9),
  obsidian(9, 'لیگ ابسیدین', 1950, 0xFF3B4252, 0xFF78849E, 0xFF1A1E26, 0xFFFFC800),
  diamond(10, 'لیگ الماس', 2500, 0xFF00D8FF, 0xFFB8F7FF, 0xFF0086B3, 0xFFFFFFFF);

  final int order;
  final String titleFa;
  final int minWeeklyXp;
  final int accentHex;
  final int highlightHex;
  final int shadowHex;
  final int gemHex;

  const LeagueTier(
    this.order,
    this.titleFa,
    this.minWeeklyXp,
    this.accentHex,
    this.highlightHex,
    this.shadowHex,
    this.gemHex,
  );

  LeagueTier? nextTier() {
    final nextIdx = index + 1;
    if (nextIdx < LeagueTier.values.length) {
      return LeagueTier.values[nextIdx];
    }
    return null;
  }

  static LeagueTier fromWeeklyXp(int xp) {
    LeagueTier result = LeagueTier.bronze;
    for (final t in LeagueTier.values) {
      if (xp >= t.minWeeklyXp) result = t;
    }
    return result;
  }

  static LeagueTier fromNameSafe(String raw) {
    return LeagueTier.values.firstWhere(
      (e) => e.name.toUpperCase() == raw.toUpperCase(),
      orElse: () => LeagueTier.bronze,
    );
  }
}

enum CourseLevel {
  basic('مبتدی', 'A1'),
  elementary('مقدماتی', 'A2'),
  intermediate('متوسط', 'B1'),
  upperIntermediate('متوسط رو به بالا', 'B2'),
  advanced('پیشرفته', 'C1'),
  mastery('حرفه‌ای', 'C2');

  final String titleFa;
  final String badge;
  const CourseLevel(this.titleFa, this.badge);

  static CourseLevel fromName(String raw) {
    final norm = raw.toUpperCase().replaceAll('_', '');
    for (final l in CourseLevel.values) {
      if (l.name.toUpperCase() == norm || l.badge == raw.toUpperCase()) return l;
    }
    return CourseLevel.basic;
  }
}

enum LessonIconType {
  star,
  book,
  chat,
  headphones,
  trophy,
  grammar;

  static LessonIconType fromName(String raw) {
    return LessonIconType.values.firstWhere(
      (e) => e.name.toUpperCase() == raw.toUpperCase(),
      orElse: () => LessonIconType.star,
    );
  }
}

enum UnitSourceKind {
  core,
  vocab,
}

class CourseSummary {
  final String id;
  final String nameFa;
  final String nativeName;
  final String flagEmoji;
  final String ttsLanguageTag;
  final int sectionCount;
  final int unitCount;
  final int lessonCount;
  final List<CourseLevel> levels;

  const CourseSummary({
    required this.id,
    required this.nameFa,
    required this.nativeName,
    required this.flagEmoji,
    required this.ttsLanguageTag,
    this.sectionCount = 6,
    this.unitCount = 56,
    this.lessonCount = 336,
    this.levels = CourseLevel.values,
  });

  factory CourseSummary.fromJson(Map<String, dynamic> json) {
    final rawLevels = (json['levels'] as List<dynamic>?) ?? const [];
    return CourseSummary(
      id: json['id'] as String,
      nameFa: json['nameFa'] as String,
      nativeName: json['nativeName'] as String,
      flagEmoji: json['flagEmoji'] as String,
      ttsLanguageTag: json['ttsLanguageTag'] as String,
      sectionCount: (json['sectionCount'] as num?)?.toInt() ?? 6,
      unitCount: (json['unitCount'] as num?)?.toInt() ?? 56,
      lessonCount: (json['lessonCount'] as num?)?.toInt() ?? 336,
      levels: rawLevels.isEmpty
          ? CourseLevel.values
          : rawLevels.map((l) => CourseLevel.fromName(l.toString())).toList(growable: false),
    );
  }

  factory CourseSummary.fromCourse(LanguageCourse c) {
    final units = c.units;
    final lessons = units.fold<int>(0, (s, u) => s + u.lessons.length);
    return CourseSummary(
      id: c.id,
      nameFa: c.nameFa,
      nativeName: c.nativeName,
      flagEmoji: c.flagEmoji,
      ttsLanguageTag: c.ttsLanguageTag,
      sectionCount: c.sections.length,
      unitCount: units.length,
      lessonCount: lessons,
      levels: c.sections.map((s) => s.level).toList(growable: false),
    );
  }
}

class LanguageCourse {
  final String id;
  final String nameFa;
  final String nativeName;
  final String flagEmoji;
  final String ttsLanguageTag;
  final List<CourseSection> sections;

  const LanguageCourse({
    required this.id,
    required this.nameFa,
    required this.nativeName,
    required this.flagEmoji,
    required this.ttsLanguageTag,
    required this.sections,
  });

  List<UnitItem> get units => sections.expand((s) => s.units).toList(growable: false);

  factory LanguageCourse.fromJson(Map<String, dynamic> json) {
    return LanguageCourse(
      id: json['id'] as String,
      nameFa: json['nameFa'] as String,
      nativeName: json['nativeName'] as String,
      flagEmoji: json['flagEmoji'] as String,
      ttsLanguageTag: json['ttsLanguageTag'] as String,
      sections: (json['sections'] as List<dynamic>)
          .map((e) => CourseSection.fromJson(e as Map<String, dynamic>))
          .toList(growable: false),
    );
  }
}

class CourseSection {
  final String id;
  final CourseLevel level;
  final String titleFa;
  final String subtitleFa;
  final List<UnitItem> units;
  final String cefrStandardNameFa;
  final String startPointFa;
  final String endGoalFa;
  final String targetVocabFa;
  final String examEquivalentFa;
  final List<String> canDoSkillsFa;

  const CourseSection({
    required this.id,
    required this.level,
    required this.titleFa,
    required this.subtitleFa,
    required this.units,
    this.cefrStandardNameFa = '',
    this.startPointFa = '',
    this.endGoalFa = '',
    this.targetVocabFa = '',
    this.examEquivalentFa = '',
    this.canDoSkillsFa = const [],
  });

  factory CourseSection.fromJson(Map<String, dynamic> json) {
    return CourseSection(
      id: json['id'] as String,
      level: CourseLevel.fromName(json['level'] as String),
      titleFa: json['titleFa'] as String,
      subtitleFa: json['subtitleFa'] as String,
      units: (json['units'] as List<dynamic>)
          .map((e) => UnitItem.fromJson(e as Map<String, dynamic>))
          .toList(growable: false),
      cefrStandardNameFa: (json['cefrStandardNameFa'] as String?) ?? '',
      startPointFa: (json['startPointFa'] as String?) ?? '',
      endGoalFa: (json['endGoalFa'] as String?) ?? '',
      targetVocabFa: (json['targetVocabFa'] as String?) ?? '',
      examEquivalentFa: (json['examEquivalentFa'] as String?) ?? '',
      canDoSkillsFa: ((json['canDoSkillsFa'] as List<dynamic>?) ?? const [])
          .map((e) => e.toString())
          .toList(growable: false),
    );
  }
}

class UnitItem {
  final String id;
  final int number;
  final String titleFa;
  final String subtitleFa;
  final String grammarGuideFa;
  final List<LessonItem> lessons;
  final String timedChallengeTitleFa;
  final int timedChallengeSeconds;
  final List<Exercise> timedExercises;
  final UnitSourceKind sourceKind;
  final String topicFa;
  final String cefrLevelCode;
  final int vocabWordCount;

  const UnitItem({
    required this.id,
    required this.number,
    required this.titleFa,
    required this.subtitleFa,
    required this.grammarGuideFa,
    required this.lessons,
    required this.timedChallengeTitleFa,
    this.timedChallengeSeconds = 90,
    required this.timedExercises,
    this.sourceKind = UnitSourceKind.core,
    this.topicFa = '',
    this.cefrLevelCode = '',
    this.vocabWordCount = 0,
  });

  bool get isDynamicVocab => sourceKind == UnitSourceKind.vocab;

  factory UnitItem.fromJson(Map<String, dynamic> json) {
    return UnitItem(
      id: json['id'] as String,
      number: (json['number'] as num).toInt(),
      titleFa: json['titleFa'] as String,
      subtitleFa: json['subtitleFa'] as String,
      grammarGuideFa: (json['grammarGuideFa'] as String?) ?? '',
      lessons: (json['lessons'] as List<dynamic>)
          .map((e) => LessonItem.fromJson(e as Map<String, dynamic>))
          .toList(growable: false),
      timedChallengeTitleFa: (json['timedChallengeTitleFa'] as String?) ?? '',
      timedChallengeSeconds: (json['timedChallengeSeconds'] as num?)?.toInt() ?? 90,
      timedExercises: ((json['timedExercises'] as List<dynamic>?) ?? const [])
          .map((e) => Exercise.fromJson(e as Map<String, dynamic>))
          .toList(growable: false),
    );
  }
}

class LessonItem {
  final String id;
  final String unitId;
  final int orderIndex;
  final String titleFa;
  final String topicFa;
  final LessonIconType iconType;
  final List<Exercise> exercises;
  final bool isDynamicVocab;
  final String cefrLevelCode;
  final int vocabStartIndex;
  final int vocabEndIndex;
  final bool isUnitMasteryReview;

  const LessonItem({
    required this.id,
    required this.unitId,
    required this.orderIndex,
    required this.titleFa,
    required this.topicFa,
    required this.iconType,
    required this.exercises,
    this.isDynamicVocab = false,
    this.cefrLevelCode = '',
    this.vocabStartIndex = 0,
    this.vocabEndIndex = 0,
    this.isUnitMasteryReview = false,
  });

  factory LessonItem.fromJson(Map<String, dynamic> json) {
    return LessonItem(
      id: json['id'] as String,
      unitId: json['unitId'] as String,
      orderIndex: (json['orderIndex'] as num).toInt(),
      titleFa: json['titleFa'] as String,
      topicFa: json['topicFa'] as String,
      iconType: LessonIconType.fromName((json['iconType'] as String?) ?? 'STAR'),
      exercises: (json['exercises'] as List<dynamic>)
          .map((e) => Exercise.fromJson(e as Map<String, dynamic>))
          .toList(growable: false),
    );
  }
}

sealed class Exercise {
  String get id;
  String get promptFa;
  String get targetText;
  String get correctAnswer;
  String get grammarTipFa;

  const Exercise();

  factory Exercise.fromJson(Map<String, dynamic> json) {
    final type = json['type'] as String;
    switch (type) {
      case 'vocab_intro':
        return VocabIntroExercise(
          id: json['id'] as String,
          promptFa: json['promptFa'] as String,
          targetText: json['targetText'] as String,
          meaningFa: json['meaningFa'] as String,
          grammarTipFa: (json['grammarTipFa'] as String?) ?? '',
          indexLabelFa: (json['indexLabelFa'] as String?) ?? '',
          visualConceptKey: json['visualConceptKey'] as String?,
        );
      case 'multiple_choice':
        return MultipleChoiceExercise(
          id: json['id'] as String,
          promptFa: json['promptFa'] as String,
          targetText: json['targetText'] as String,
          options: (json['options'] as List<dynamic>).map((e) => e.toString()).toList(growable: false),
          correctAnswer: json['correctAnswer'] as String,
          grammarTipFa: (json['grammarTipFa'] as String?) ?? '',
          speakTarget: (json['speakTarget'] as bool?) ?? true,
          isReverseFaToEn: (json['isReverseFaToEn'] as bool?) ?? false,
          isPreviousMistake: (json['isPreviousMistake'] as bool?) ?? false,
        );
      case 'word_bank':
        return WordBankExercise(
          id: json['id'] as String,
          promptFa: json['promptFa'] as String,
          targetText: json['targetText'] as String,
          orderedTokens: (json['orderedTokens'] as List<dynamic>).map((e) => e.toString()).toList(growable: false),
          distractors: ((json['distractors'] as List<dynamic>?) ?? const []).map((e) => e.toString()).toList(growable: false),
          grammarTipFa: (json['grammarTipFa'] as String?) ?? '',
          isLetterSpelling: (json['isLetterSpelling'] as bool?) ?? false,
          isListeningWordBank: (json['isListeningWordBank'] as bool?) ?? false,
          isPreviousMistake: (json['isPreviousMistake'] as bool?) ?? false,
        );
      case 'matching_pairs':
        return MatchingPairsExercise(
          id: json['id'] as String,
          promptFa: json['promptFa'] as String,
          pairs: (json['pairs'] as List<dynamic>)
              .map((p) {
                final pair = p as List<dynamic>;
                return (pair[0].toString(), pair[1].toString());
              })
              .toList(growable: false),
          grammarTipFa: (json['grammarTipFa'] as String?) ?? '',
        );
      case 'listening':
        return ListeningExercise(
          id: json['id'] as String,
          promptFa: json['promptFa'] as String,
          targetText: json['targetText'] as String,
          options: (json['options'] as List<dynamic>).map((e) => e.toString()).toList(growable: false),
          correctAnswer: json['correctAnswer'] as String,
          grammarTipFa: (json['grammarTipFa'] as String?) ?? '',
        );
      case 'fill_blank':
        return FillBlankExercise(
          id: json['id'] as String,
          promptFa: json['promptFa'] as String,
          sentenceWithBlank: json['sentenceWithBlank'] as String,
          translationFa: (json['translationFa'] as String?) ?? '',
          options: (json['options'] as List<dynamic>).map((e) => e.toString()).toList(growable: false),
          correctAnswer: json['correctAnswer'] as String,
          grammarTipFa: (json['grammarTipFa'] as String?) ?? '',
          visualConceptKey: json['visualConceptKey'] as String?,
        );
      case 'type_translation':
        return TypeTranslationExercise(
          id: json['id'] as String,
          promptFa: json['promptFa'] as String,
          targetText: json['targetText'] as String,
          acceptedAnswers: (json['acceptedAnswers'] as List<dynamic>).map((e) => e.toString()).toList(growable: false),
          hintFa: (json['hintFa'] as String?) ?? '',
          grammarTipFa: (json['grammarTipFa'] as String?) ?? '',
          isPreviousMistake: (json['isPreviousMistake'] as bool?) ?? false,
        );
      case 'speaking':
        return SpeakingExercise(
          id: json['id'] as String,
          promptFa: json['promptFa'] as String,
          targetText: json['targetText'] as String,
          meaningFa: json['meaningFa'] as String,
          grammarTipFa: (json['grammarTipFa'] as String?) ?? '',
        );
      case 'image_select':
        return ImageSelectExercise(
          id: json['id'] as String,
          promptFa: json['promptFa'] as String,
          targetText: json['targetText'] as String,
          correctConceptKey: json['correctConceptKey'] as String,
          options: (json['options'] as List<dynamic>)
              .map((o) => ImageChoiceOption.fromJson(Map<String, dynamic>.from(o as Map)))
              .toList(growable: false),
          grammarTipFa: (json['grammarTipFa'] as String?) ?? '',
        );
      case 'chat_complete':
        return ChatCompleteExercise(
          id: json['id'] as String,
          promptFa: json['promptFa'] as String,
          speakerLineTarget: json['speakerLineTarget'] as String,
          speakerLineFa: (json['speakerLineFa'] as String?) ?? '',
          replyPrefixTarget: (json['replyPrefixTarget'] as String?) ?? '',
          options: (json['options'] as List<dynamic>).map((e) => e.toString()).toList(growable: false),
          correctAnswer: json['correctAnswer'] as String,
          grammarTipFa: (json['grammarTipFa'] as String?) ?? '',
          speakerAvatarSeed: (json['speakerAvatarSeed'] as num?)?.toInt() ?? 1,
        );
      default:
        throw FormatException('Unknown Exercise type: $type');
    }
  }
}

class VocabIntroExercise extends Exercise {
  @override
  final String id;
  @override
  final String promptFa;
  @override
  final String targetText;
  final String meaningFa;
  @override
  final String grammarTipFa;
  final String indexLabelFa;
  final String? visualConceptKey;

  const VocabIntroExercise({
    required this.id,
    required this.promptFa,
    required this.targetText,
    required this.meaningFa,
    required this.grammarTipFa,
    this.indexLabelFa = '',
    this.visualConceptKey,
  });

  @override
  String get correctAnswer => meaningFa;
}

class MultipleChoiceExercise extends Exercise {
  @override
  final String id;
  @override
  final String promptFa;
  @override
  final String targetText;
  final List<String> options;
  @override
  final String correctAnswer;
  @override
  final String grammarTipFa;
  final bool speakTarget;
  final bool isReverseFaToEn;
  final bool isPreviousMistake;

  const MultipleChoiceExercise({
    required this.id,
    required this.promptFa,
    required this.targetText,
    required this.options,
    required this.correctAnswer,
    required this.grammarTipFa,
    this.speakTarget = true,
    this.isReverseFaToEn = false,
    this.isPreviousMistake = false,
  });
}

class WordBankExercise extends Exercise {
  @override
  final String id;
  @override
  final String promptFa;
  @override
  final String targetText;
  final List<String> orderedTokens;
  final List<String> distractors;
  @override
  final String grammarTipFa;
  final bool isLetterSpelling;
  final bool isListeningWordBank;
  final bool isPreviousMistake;

  const WordBankExercise({
    required this.id,
    required this.promptFa,
    required this.targetText,
    required this.orderedTokens,
    required this.distractors,
    required this.grammarTipFa,
    this.isLetterSpelling = false,
    this.isListeningWordBank = false,
    this.isPreviousMistake = false,
  });

  @override
  String get correctAnswer => orderedTokens.join(isLetterSpelling ? '' : ' ');
}

class MatchingPairsExercise extends Exercise {
  @override
  final String id;
  @override
  final String promptFa;
  final List<(String, String)> pairs;
  @override
  final String grammarTipFa;

  const MatchingPairsExercise({
    required this.id,
    required this.promptFa,
    required this.pairs,
    required this.grammarTipFa,
  });

  @override
  String get targetText => pairs.isNotEmpty ? pairs.first.$1 : '';

  @override
  String get correctAnswer => pairs.map((p) => '${p.$1}=${p.$2}').join(' | ');
}

class ListeningExercise extends Exercise {
  @override
  final String id;
  @override
  final String promptFa;
  @override
  final String targetText;
  final List<String> options;
  @override
  final String correctAnswer;
  @override
  final String grammarTipFa;

  const ListeningExercise({
    required this.id,
    required this.promptFa,
    required this.targetText,
    required this.options,
    required this.correctAnswer,
    required this.grammarTipFa,
  });
}

class FillBlankExercise extends Exercise {
  @override
  final String id;
  @override
  final String promptFa;
  final String sentenceWithBlank;
  final String translationFa;
  final List<String> options;
  @override
  final String correctAnswer;
  @override
  final String grammarTipFa;
  final String? visualConceptKey;

  const FillBlankExercise({
    required this.id,
    required this.promptFa,
    required this.sentenceWithBlank,
    required this.translationFa,
    required this.options,
    required this.correctAnswer,
    required this.grammarTipFa,
    this.visualConceptKey,
  });

  @override
  String get targetText => sentenceWithBlank.replaceAll('___', correctAnswer);
}

class TypeTranslationExercise extends Exercise {
  @override
  final String id;
  @override
  final String promptFa;
  @override
  final String targetText;
  final List<String> acceptedAnswers;
  final String hintFa;
  @override
  final String grammarTipFa;
  final bool isPreviousMistake;

  const TypeTranslationExercise({
    required this.id,
    required this.promptFa,
    required this.targetText,
    required this.acceptedAnswers,
    required this.hintFa,
    required this.grammarTipFa,
    this.isPreviousMistake = false,
  });

  @override
  String get correctAnswer => acceptedAnswers.isNotEmpty ? acceptedAnswers.first : '';
}

class SpeakingExercise extends Exercise {
  @override
  final String id;
  @override
  final String promptFa;
  @override
  final String targetText;
  final String meaningFa;
  @override
  final String grammarTipFa;

  const SpeakingExercise({
    required this.id,
    required this.promptFa,
    required this.targetText,
    required this.meaningFa,
    required this.grammarTipFa,
  });

  @override
  String get correctAnswer => targetText;
}

class ImageChoiceOption {
  final String conceptKey;
  final String labelTarget;
  final String labelFa;

  const ImageChoiceOption({
    required this.conceptKey,
    this.labelTarget = '',
    this.labelFa = '',
  });

  factory ImageChoiceOption.fromJson(Map<String, dynamic> j) => ImageChoiceOption(
        conceptKey: (j['conceptKey'] as String?) ?? '',
        labelTarget: (j['labelTarget'] as String?) ?? '',
        labelFa: (j['labelFa'] as String?) ?? '',
      );
}

/// Duolingo-style "Select the correct image" 2x2 visual association challenge.
class ImageSelectExercise extends Exercise {
  @override
  final String id;
  @override
  final String promptFa;
  @override
  final String targetText;
  final String correctConceptKey;
  final List<ImageChoiceOption> options;
  @override
  final String grammarTipFa;

  const ImageSelectExercise({
    required this.id,
    required this.promptFa,
    required this.targetText,
    required this.correctConceptKey,
    required this.options,
    required this.grammarTipFa,
  });

  @override
  String get correctAnswer => correctConceptKey;
}

/// Duolingo-style "Complete the chat" two-bubble contextual dialogue challenge.
class ChatCompleteExercise extends Exercise {
  @override
  final String id;
  @override
  final String promptFa;
  final String speakerLineTarget;
  final String speakerLineFa;
  final String replyPrefixTarget;
  final List<String> options;
  @override
  final String correctAnswer;
  @override
  final String grammarTipFa;
  final int speakerAvatarSeed;

  const ChatCompleteExercise({
    required this.id,
    required this.promptFa,
    required this.speakerLineTarget,
    this.speakerLineFa = '',
    this.replyPrefixTarget = '',
    required this.options,
    required this.correctAnswer,
    required this.grammarTipFa,
    this.speakerAvatarSeed = 1,
  });

  @override
  String get targetText => speakerLineTarget;
}

class CoachScenario {
  final String id;
  final String titleFa;
  final String subtitleFa;
  final String emoji;
  final Map<String, String> starterByCourse;

  const CoachScenario({
    required this.id,
    required this.titleFa,
    required this.subtitleFa,
    required this.emoji,
    required this.starterByCourse,
  });

  factory CoachScenario.fromJson(Map<String, dynamic> json) {
    final starters = (json['starterByCourse'] as Map<String, dynamic>? ?? const {})
        .map((k, v) => MapEntry(k, v.toString()));
    return CoachScenario(
      id: json['id'] as String,
      titleFa: json['titleFa'] as String,
      subtitleFa: json['subtitleFa'] as String,
      emoji: json['emoji'] as String,
      starterByCourse: starters,
    );
  }
}

class CoachMessage {
  final String id;
  final bool fromUser;
  final String text;
  final bool isSampleNotice;

  const CoachMessage({
    required this.id,
    required this.fromUser,
    required this.text,
    this.isSampleNotice = false,
  });
}

class ShopOffer {
  final String id;
  final String titleFa;
  final String descriptionFa;
  final int costGems;
  final String emoji;

  const ShopOffer({
    required this.id,
    required this.titleFa,
    required this.descriptionFa,
    required this.costGems,
    required this.emoji,
  });

  factory ShopOffer.fromJson(Map<String, dynamic> json) {
    return ShopOffer(
      id: json['id'] as String,
      titleFa: json['titleFa'] as String,
      descriptionFa: json['descriptionFa'] as String,
      costGems: (json['costGems'] as num).toInt(),
      emoji: json['emoji'] as String,
    );
  }
}

class LessonFinishOutcome {
  final int xpEarned;
  final int gemsEarned;
  final int newCompletionCount;
  final bool justBecameGolden;
  final int streakDays;
  final bool isTimedNewRecord;
  final int accuracyPercent;
  final int elapsedSeconds;
  final StreakCelebrationEvent? streakCelebration;
  final LessonQuestUpdateEvent? questUpdate;

  const LessonFinishOutcome({
    required this.xpEarned,
    required this.gemsEarned,
    required this.newCompletionCount,
    required this.justBecameGolden,
    required this.streakDays,
    this.isTimedNewRecord = false,
    this.accuracyPercent = 100,
    this.elapsedSeconds = 60,
    this.streakCelebration,
    this.questUpdate,
  });
}
