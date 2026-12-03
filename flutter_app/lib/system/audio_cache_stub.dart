import 'dart:collection';
import 'dart:typed_data';
import 'audio_cache_models.dart';

export 'audio_cache_models.dart';

/// Pure in-memory LRU audio cache & partial-pack checkpoint store (used for unit tests
/// and non-IO / non-Web targets).
class AudioFileCache implements AudioCacheStorage {
  static const int defaultMaxBytesPerLanguage = 60 * 1024 * 1024;

  final int maxBytesPerLanguage;
  final Map<String, LinkedHashMap<String, Uint8List>> _byLang = {};
  final Map<String, int> _bytesByLang = {};
  final Map<String, PartialPackMeta> _partialMeta = {};
  final Map<String, List<Uint8List>> _partialChunks = {};

  AudioFileCache({
    this.maxBytesPerLanguage = defaultMaxBytesPerLanguage,
  });

  static String _sanitizeLang(String raw) {
    final code = raw.trim().toLowerCase().split('-').first.replaceAll(RegExp(r'[^a-z]'), '');
    return code.isEmpty ? 'en' : code;
  }

  Future<Uint8List?> readBytes(String languageCode, String key) async {
    final lang = _sanitizeLang(languageCode);
    final bucket = _byLang[lang];
    if (bucket == null) return null;
    final hit = bucket.remove(key);
    if (hit == null) return null;
    bucket[key] = hit;
    return hit;
  }

  Future<bool> hasClip(String languageCode, String key) async {
    final lang = _sanitizeLang(languageCode);
    return _byLang[lang]?.containsKey(key) ?? false;
  }

  Future<Set<String>> listCachedKeys(String languageCode) async {
    final lang = _sanitizeLang(languageCode);
    return {...(_byLang[lang]?.keys ?? const <String>[])};
  }

  Future<String?> writeBytes(
    String languageCode,
    String key,
    Uint8List bytes, {
    String ext = 'mp3',
  }) async {
    if (bytes.length > maxBytesPerLanguage) return null;
    final lang = _sanitizeLang(languageCode);
    final bucket = _byLang.putIfAbsent(lang, () => LinkedHashMap<String, Uint8List>());
    var total = _bytesByLang[lang] ?? 0;

    final prev = bucket.remove(key);
    if (prev != null) {
      total -= prev.length;
    }

    while (bucket.isNotEmpty && total + bytes.length > maxBytesPerLanguage) {
      final oldestKey = bucket.keys.first;
      final removed = bucket.remove(oldestKey);
      if (removed != null) {
        total -= removed.length;
      }
    }

    bucket[key] = bytes;
    total += bytes.length;
    _bytesByLang[lang] = total;
    return null;
  }

  Future<void> writeBatch(String languageCode, Map<String, Uint8List> clips) async {
    for (final e in clips.entries) {
      await writeBytes(languageCode, e.key, e.value);
    }
  }

  Future<PartialPackMeta?> getPartialPackMeta(String packId) async => _partialMeta[packId];

  Future<void> appendPartialPackChunk(
    String packId, {
    required int chunkIndex,
    required Uint8List bytes,
    required int totalBytes,
    String etag = '',
  }) async {
    final list = _partialChunks.putIfAbsent(packId, () => <Uint8List>[]);
    if (chunkIndex < list.length) {
      list[chunkIndex] = bytes;
    } else {
      list.add(bytes);
    }
    final downloaded = list.fold<int>(0, (s, c) => s + c.length);
    _partialMeta[packId] = PartialPackMeta(
      packId: packId,
      totalBytes: totalBytes,
      downloadedBytes: downloaded,
      chunkCount: list.length,
      etag: etag,
    );
  }

  Future<Uint8List?> readPartialPackBytes(String packId) async {
    final list = _partialChunks[packId];
    if (list == null || list.isEmpty) return null;
    final total = list.fold<int>(0, (s, c) => s + c.length);
    final merged = Uint8List(total);
    var offset = 0;
    for (final chunk in list) {
      merged.setRange(offset, offset + chunk.length, chunk);
      offset += chunk.length;
    }
    return merged;
  }

  Future<void> clearPartialPack(String packId) async {
    _partialMeta.remove(packId);
    _partialChunks.remove(packId);
  }

  Future<String?> cachedFilePath(String languageCode, String key) async => null;

  Future<int> languageSizeBytes(String languageCode) async =>
      _bytesByLang[_sanitizeLang(languageCode)] ?? 0;

  Future<int> languageEntryCount(String languageCode) async =>
      _byLang[_sanitizeLang(languageCode)]?.length ?? 0;

  Future<LanguageCacheStat> languageStat(String languageCode) async {
    final lang = _sanitizeLang(languageCode);
    return LanguageCacheStat(
      languageCode: lang,
      bytes: _bytesByLang[lang] ?? 0,
      clips: _byLang[lang]?.length ?? 0,
    );
  }

  Future<Map<String, LanguageCacheStat>> allLanguageStats() async {
    final out = <String, LanguageCacheStat>{};
    for (final lang in _byLang.keys) {
      out[lang] = await languageStat(lang);
    }
    return out;
  }

  Future<void> clearLanguage(String languageCode) async {
    final lang = _sanitizeLang(languageCode);
    _byLang.remove(lang);
    _bytesByLang.remove(lang);
  }

  Future<void> clearAll() async {
    _byLang.clear();
    _bytesByLang.clear();
    _partialMeta.clear();
    _partialChunks.clear();
  }
}
