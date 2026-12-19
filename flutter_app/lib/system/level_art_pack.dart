import 'dart:typed_data' show BytesBuilder;
import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import '../data/curriculum/cefr_vocab_bank_repository.dart';
import '../data/curriculum/visual_concept_catalog.dart';
import '../data/models/models.dart';
import 'art_index.dart';
import 'audio_cache_stub.dart'
    if (dart.library.js_interop) 'audio_cache_web.dart'
    if (dart.library.io) 'audio_cache_io.dart';
import 'audio_pack_downloader.dart';

/// Content-addressed WebPs use one shared namespace in the persistent media cache.
class LevelArtPack {
  static const namespace = 'art';
  static final storage = AudioFileCache();
  static final shared = LevelArtPack(storage, http.Client());
  final AudioCacheStorage cache;
  final http.Client client;
  final revision = ValueNotifier<int>(0);
  final Map<String, Future<void>> _pending = {};
  final Map<VisualConceptId, (String, int)> index;

  LevelArtPack(this.cache, this.client, {this.index = artIndex});

  static Set<VisualConceptId> select(
    Iterable<CefrVocabEntry> words,
    Iterable<Exercise> exercises,
  ) {
    final ids = <VisualConceptId>{};
    void add(VisualConceptId? id) {
      if (id != null) ids.add(id);
    }
    void match(String text, String fa) =>
        add(VisualConceptCatalog.match(targetText: text, meaningFa: fa));
    for (final word in words) {
      match(word.word, word.meaningFa);
    }
    for (final ex in exercises) {
      if (ex is ImageSelectExercise) {
        add(VisualConceptCatalog.fromKey(ex.correctConceptKey));
        for (final option in ex.options) {
          add(VisualConceptCatalog.fromKey(option.conceptKey));
        }
      } else if (ex is VocabIntroExercise) {
        add(VisualConceptCatalog.fromKey(ex.visualConceptKey));
        match(ex.targetText, ex.meaningFa);
      } else if (ex is FillBlankExercise) {
        add(VisualConceptCatalog.fromKey(ex.visualConceptKey) ??
            VisualConceptCatalog.matchForBlank(
              correctAnswer: ex.correctAnswer,
              sentenceWithBlank: ex.sentenceWithBlank,
              translationFa: ex.translationFa,
            ));
      } else if (ex is MatchingPairsExercise) {
        for (final pair in ex.pairs) {
          match(pair.$1, pair.$2);
        }
      } else if (ex is SpeakingExercise) {
        match(ex.targetText, ex.meaningFa);
      } else if (ex is MultipleChoiceExercise) {
        match(ex.targetText, ex.correctAnswer);
      }
    }
    return ids;
  }

  static Future<Set<VisualConceptId>> forSection(String lang, CourseSection section) async {
    final words = await CefrVocabBankRepository.loadLevelVocab(lang, section.level);
    if (words.isEmpty) throw StateError('Missing vocabulary for $lang');
    return forLevel(words, section);
  }

  static Set<VisualConceptId> forLevel(Iterable<CefrVocabEntry> words, CourseSection section) {
    return select(words, [
      for (final unit in section.units) ...[
        ...unit.timedExercises,
        for (final lesson in unit.lessons) ...lesson.exercises,
      ],
    ]);
  }

  Future<Uint8List?> read(VisualConceptId id) async {
    final (digest, size) = index[id]!;
    final data = await cache.readBytes(namespace, digest);
    if (data == null || data.length != size || sha256.convert(data).toString() != digest) {
      return null;
    }
    return data;
  }

  Future<bool> ready(Set<VisualConceptId> ids) async {
    final keys = await cache.listCachedKeys(namespace);
    return ids.every((id) => keys.contains(index[id]!.$1));
  }

  Future<void> _fetch(String base, VisualConceptId id) async {
    final (key, size) = index[id]!;
    final request = http.Request('GET', Uri.parse('${base}art/v1/$key'));
    final response = await client.send(request).timeout(const Duration(seconds: 20));
    if (response.statusCode != 200 ||
        (response.contentLength != null && response.contentLength != size)) {
      await response.stream.listen(null).cancel();
      throw StateError('Image unavailable');
    }
    final buffer = BytesBuilder(copy: false);
    await for (final chunk in response.stream.timeout(const Duration(seconds: 20))) {
      if (buffer.length + chunk.length > size) throw StateError('Oversized image');
      buffer.add(chunk);
    }
    final data = buffer.takeBytes();
    if (data.length != size || sha256.convert(data).toString() != key) {
      throw StateError('Invalid image');
    }
    await cache.writeBytes(namespace, key, data, ext: 'webp');
    if (await read(id) == null) throw StateError('Image not saved');
  }

  Future<void> download(String base, Set<VisualConceptId> ids,
      PackDownloadCancelToken token, void Function(int, int) progress) async {
    final queue = ids.iterator;
    var done = 0;
    var failed = false;
    progress(0, ids.length);
    Future<void> worker() async {
      try {
        while (!failed && !token.isCancelled && queue.moveNext()) {
          final id = queue.current;
          if (await read(id) == null) {
            if (token.isCancelled || failed) return;
            final key = index[id]!.$1;
            await _pending.putIfAbsent(key, () => _fetch(base, id)
                .whenComplete(() { _pending.remove(key); }));
          }
          if (!token.isCancelled && !failed) progress(++done, ids.length);
        }
      } catch (_) {
        failed = true;
        rethrow;
      }
    }
    try {
      await Future.wait(List.generate(4, (_) => worker()));
    } finally {
      revision.value++;
    }
  }

  Future<void> drain() async {
    await Future.wait(_pending.values.toList().map((job) => job.catchError((_) {})));
  }
}
