import 'dart:convert';
import 'package:flutter/foundation.dart' show compute;
import 'package:flutter/services.dart';
import '../models/models.dart';

/// Single authentic CEFR vocabulary entry stored in lazy per-level JSON shards
/// (`assets/vocab/<courseId>/<levelCode>.json`).
class CefrVocabEntry {
  final String id;
  final String courseId;
  final String levelCode; // a1, a2, b1, b2, c1, c2
  final String word;
  final String posFa;
  final String topicFa;
  final String meaningFa;
  final String pronunciationFa;
  final String exampleTarget;
  final String exampleFa;

  const CefrVocabEntry({
    required this.id,
    required this.courseId,
    required this.levelCode,
    required this.word,
    required this.posFa,
    required this.topicFa,
    required this.meaningFa,
    required this.pronunciationFa,
    required this.exampleTarget,
    required this.exampleFa,
  });

  factory CefrVocabEntry.fromJson(
    Map<String, dynamic> j, {
    required String courseId,
    required String levelCode,
  }) {
    return CefrVocabEntry(
      id: (j['id'] as String?) ?? '${courseId}_${levelCode}_${j['w']}',
      courseId: courseId,
      levelCode: levelCode,
      word: (j['w'] as String?) ?? (j['word'] as String?) ?? '',
      posFa: (j['p'] as String?) ?? (j['posFa'] as String?) ?? 'واژه',
      topicFa: (j['t'] as String?) ?? (j['topicFa'] as String?) ?? 'عمومی',
      meaningFa: (j['m'] as String?) ?? (j['meaningFa'] as String?) ?? '',
      pronunciationFa: (j['pr'] as String?) ?? (j['pronunciationFa'] as String?) ?? '',
      exampleTarget: (j['ex'] as String?) ?? (j['exampleTarget'] as String?) ?? '',
      exampleFa: (j['exFa'] as String?) ?? (j['exampleFa'] as String?) ?? '',
    );
  }
}

/// Official international CEFR target word count per language and level
/// (aligned with Oxford/Cambridge, Cervantes/DELE, Goethe, DELF/DALF, TÖMER,
/// ALPT, TORFL/ТРКИ, HSK 3.0, and YSU CEFR standards).
class CefrVocabTarget {
  final int newWords;
  final int cumulativeWords;
  final String standardNameFa;

  const CefrVocabTarget({
    required this.newWords,
    required this.cumulativeWords,
    required this.standardNameFa,
  });
}

/// Lazy per-language, per-level CEFR Vocabulary Bank loader with in-memory caching.
class CefrVocabBankRepository {
  CefrVocabBankRepository._();

  static final Map<String, List<CefrVocabEntry>> _cache = {};
  static final _courseEntries = <String, List<CefrVocabEntry>>{};
  static final _requests = <String, Future<List<CefrVocabEntry>>>{};

  static const Map<String, Map<String, CefrVocabTarget>> officialTargets = {
    'en': {
      'a1': CefrVocabTarget(newWords: 1000, cumulativeWords: 1000, standardNameFa: 'Oxford 3000 · CEFR A1'),
      'a2': CefrVocabTarget(newWords: 1000, cumulativeWords: 2000, standardNameFa: 'Oxford 3000 · CEFR A2'),
      'b1': CefrVocabTarget(newWords: 2000, cumulativeWords: 4000, standardNameFa: 'Oxford 3000/5000 · CEFR B1'),
      'b2': CefrVocabTarget(newWords: 2000, cumulativeWords: 6000, standardNameFa: 'Oxford 5000 · CEFR B2'),
      'c1': CefrVocabTarget(newWords: 4000, cumulativeWords: 10000, standardNameFa: 'Cambridge CAE · CEFR C1'),
      'c2': CefrVocabTarget(newWords: 6000, cumulativeWords: 16000, standardNameFa: 'Cambridge CPE · CEFR C2'),
    },
    'es': {
      'a1': CefrVocabTarget(newWords: 700, cumulativeWords: 700, standardNameFa: 'Instituto Cervantes · DELE A1'),
      'a2': CefrVocabTarget(newWords: 800, cumulativeWords: 1500, standardNameFa: 'Instituto Cervantes · DELE A2'),
      'b1': CefrVocabTarget(newWords: 1500, cumulativeWords: 3000, standardNameFa: 'Instituto Cervantes · DELE B1'),
      'b2': CefrVocabTarget(newWords: 2000, cumulativeWords: 5000, standardNameFa: 'Instituto Cervantes · DELE B2'),
      'c1': CefrVocabTarget(newWords: 4000, cumulativeWords: 9000, standardNameFa: 'Instituto Cervantes · DELE C1'),
      'c2': CefrVocabTarget(newWords: 6000, cumulativeWords: 15000, standardNameFa: 'Instituto Cervantes · DELE C2'),
    },
    'de': {
      'a1': CefrVocabTarget(newWords: 650, cumulativeWords: 650, standardNameFa: 'Goethe-Institut · A1'),
      'a2': CefrVocabTarget(newWords: 650, cumulativeWords: 1300, standardNameFa: 'Goethe-Institut · A2'),
      'b1': CefrVocabTarget(newWords: 1100, cumulativeWords: 2400, standardNameFa: 'Goethe-Institut · B1'),
      'b2': CefrVocabTarget(newWords: 2600, cumulativeWords: 5000, standardNameFa: 'Goethe-Institut · B2'),
      'c1': CefrVocabTarget(newWords: 3500, cumulativeWords: 8500, standardNameFa: 'Goethe-Institut · C1'),
      'c2': CefrVocabTarget(newWords: 6500, cumulativeWords: 15000, standardNameFa: 'Goethe-Institut · C2'),
    },
    'fr': {
      'a1': CefrVocabTarget(newWords: 600, cumulativeWords: 600, standardNameFa: 'DELF A1 · FLELex'),
      'a2': CefrVocabTarget(newWords: 700, cumulativeWords: 1300, standardNameFa: 'DELF A2 · FLELex'),
      'b1': CefrVocabTarget(newWords: 1500, cumulativeWords: 2800, standardNameFa: 'DELF B1 · FLELex'),
      'b2': CefrVocabTarget(newWords: 2200, cumulativeWords: 5000, standardNameFa: 'DELF B2 · FLELex'),
      'c1': CefrVocabTarget(newWords: 3500, cumulativeWords: 8500, standardNameFa: 'DALF C1 · FLELex'),
      'c2': CefrVocabTarget(newWords: 7500, cumulativeWords: 16000, standardNameFa: 'DALF C2 · FLELex'),
    },
    'tr': {
      'a1': CefrVocabTarget(newWords: 700, cumulativeWords: 700, standardNameFa: 'TÖMER · A1'),
      'a2': CefrVocabTarget(newWords: 800, cumulativeWords: 1500, standardNameFa: 'TÖMER · A2'),
      'b1': CefrVocabTarget(newWords: 1500, cumulativeWords: 3000, standardNameFa: 'TÖMER · B1'),
      'b2': CefrVocabTarget(newWords: 2000, cumulativeWords: 5000, standardNameFa: 'TÖMER · B2'),
      'c1': CefrVocabTarget(newWords: 3500, cumulativeWords: 8500, standardNameFa: 'TÖMER · C1'),
      'c2': CefrVocabTarget(newWords: 3500, cumulativeWords: 12000, standardNameFa: 'TÖMER · C2'),
    },
    'ar': {
      'a1': CefrVocabTarget(newWords: 600, cumulativeWords: 600, standardNameFa: 'ALPT · CEFR A1'),
      'a2': CefrVocabTarget(newWords: 700, cumulativeWords: 1300, standardNameFa: 'ALPT · CEFR A2'),
      'b1': CefrVocabTarget(newWords: 1500, cumulativeWords: 2800, standardNameFa: 'ALPT · CEFR B1'),
      'b2': CefrVocabTarget(newWords: 2200, cumulativeWords: 5000, standardNameFa: 'ALPT · CEFR B2'),
      'c1': CefrVocabTarget(newWords: 3000, cumulativeWords: 8000, standardNameFa: 'ALPT · CEFR C1'),
      'c2': CefrVocabTarget(newWords: 4000, cumulativeWords: 12000, standardNameFa: 'ALPT · CEFR C2'),
    },
    'ru': {
      'a1': CefrVocabTarget(newWords: 800, cumulativeWords: 800, standardNameFa: 'ТРКИ ТЭУ · A1'),
      'a2': CefrVocabTarget(newWords: 500, cumulativeWords: 1300, standardNameFa: 'ТРКИ ТБУ · A2'),
      'b1': CefrVocabTarget(newWords: 1000, cumulativeWords: 2300, standardNameFa: 'ТРКИ-I · B1'),
      'b2': CefrVocabTarget(newWords: 3700, cumulativeWords: 6000, standardNameFa: 'ТРКИ-II · B2'),
      'c1': CefrVocabTarget(newWords: 6000, cumulativeWords: 12000, standardNameFa: 'ТРКИ-III · C1'),
      'c2': CefrVocabTarget(newWords: 8000, cumulativeWords: 20000, standardNameFa: 'ТРКИ-IV · C2'),
    },
    'zh': {
      'a1': CefrVocabTarget(newWords: 500, cumulativeWords: 500, standardNameFa: 'HSK 3.0 · سطوح ۱–۲ (A1)'),
      'a2': CefrVocabTarget(newWords: 500, cumulativeWords: 1000, standardNameFa: 'HSK 3.0 · سطح ۳ (A2)'),
      'b1': CefrVocabTarget(newWords: 1000, cumulativeWords: 2000, standardNameFa: 'HSK 3.0 · سطح ۴ (B1)'),
      'b2': CefrVocabTarget(newWords: 1600, cumulativeWords: 3600, standardNameFa: 'HSK 3.0 · سطح ۵ (B2)'),
      'c1': CefrVocabTarget(newWords: 1800, cumulativeWords: 5400, standardNameFa: 'HSK 3.0 · سطح ۶ (C1)'),
      'c2': CefrVocabTarget(newWords: 5600, cumulativeWords: 11000, standardNameFa: 'HSK 3.0 · سطوح ۷–۹ (C2)'),
    },
    'hy': {
      'a1': CefrVocabTarget(newWords: 600, cumulativeWords: 600, standardNameFa: 'YSU CEFR · A1'),
      'a2': CefrVocabTarget(newWords: 700, cumulativeWords: 1300, standardNameFa: 'YSU CEFR · A2'),
      'b1': CefrVocabTarget(newWords: 1500, cumulativeWords: 2800, standardNameFa: 'YSU CEFR · B1'),
      'b2': CefrVocabTarget(newWords: 2200, cumulativeWords: 5000, standardNameFa: 'YSU CEFR · B2'),
      'c1': CefrVocabTarget(newWords: 3000, cumulativeWords: 8000, standardNameFa: 'YSU CEFR · C1'),
      'c2': CefrVocabTarget(newWords: 4000, cumulativeWords: 12000, standardNameFa: 'YSU CEFR · C2'),
    },
  };

  static String levelCodeOf(CourseLevel level) => level.badge.toLowerCase();

  static CefrVocabTarget? targetFor(String courseId, CourseLevel level) =>
      officialTargets[courseId]?[levelCodeOf(level)];

  /// Lazily loads a single level vocabulary shard (`assets/vocab/<courseId>/<level>.json`).
  /// Returns an empty list gracefully if that level shard has not been shipped yet.
  static Future<List<CefrVocabEntry>> loadLevelVocab(
    String courseId,
    CourseLevel level,
  ) async {
    final code = levelCodeOf(level);
    final id = courseId.trim().toLowerCase();
    final cacheKey = '${id}_$code';
    final cached = _cache[cacheKey];
    if (cached != null) return cached;
    return _requests.putIfAbsent(
      cacheKey,
      () => _readLevel(id, code, cacheKey).whenComplete(() {
        _requests.remove(cacheKey);
      }),
    );
  }

  static Future<List<CefrVocabEntry>> _readLevel(String id, String code, String cacheKey) async {
    try {
      final raw = await rootBundle.loadString('assets/vocab/$id/$code.json', cache: false);
      final list = await compute(_parseLevel, (raw, id, code), debugLabel: 'vocab-$cacheKey');
      _cache[cacheKey] = list;
      _courseEntries.remove(id);
      return list;
    } catch (_) {
      return const [];
    }
  }

  static List<CefrVocabEntry> _parseLevel((String, String, String) input) =>
      parseShardJson(input.$1, courseId: input.$2, levelCode: input.$3);

  /// Pure JSON parser (used both by [loadLevelVocab] and deterministic unit tests).
  static List<CefrVocabEntry> parseShardJson(
    String rawJson, {
    required String courseId,
    required String levelCode,
  }) {
    final decoded = jsonDecode(rawJson) as Map<String, dynamic>;
    final rawEntries = (decoded['entries'] as List<dynamic>? ?? const []);
    return rawEntries
        .map((e) => CefrVocabEntry.fromJson(
              Map<String, dynamic>.from(e as Map),
              courseId: courseId,
              levelCode: levelCode,
            ))
        .where((e) => e.word.isNotEmpty && e.meaningFa.isNotEmpty)
        .toList();
  }

  /// Returns all vocabulary entries currently cached in memory for [courseId]
  /// across loaded CEFR levels (used synchronously by AnswerGrader for same-meaning synonyms).
  static List<CefrVocabEntry> cachedEntriesForCourse(String courseId) {
    final id = courseId.trim().toLowerCase();
    return _courseEntries.putIfAbsent(
      id,
      () => List<CefrVocabEntry>.unmodifiable(
        _cache.entries.where((e) => e.key.startsWith('${id}_')).expand((e) => e.value),
      ),
    );
  }

  /// Allows tests to inject a parsed shard without Flutter asset bundle overhead.
  static void seedCacheForTest(String courseId, CourseLevel level, List<CefrVocabEntry> entries) {
    final id = courseId.trim().toLowerCase();
    _cache['${id}_${levelCodeOf(level)}'] = entries;
    _courseEntries.remove(id);
  }

  static void clearCache() {
    _cache.clear();
    _courseEntries.clear();
  }
}
