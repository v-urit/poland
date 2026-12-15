import 'dart:collection';
import 'dart:typed_data';
import 'audio_cache_models.dart';

export 'audio_cache_models.dart';

/// Unlimited in-memory audio cache & resumable partial-pack checkpoint store
/// (used for unit tests and non-IO / non-Web targets).
class AudioFileCache implements AudioCacheStorage {
  static const int defaultMaxBytesPerLanguage = TotalAudioCacheStat.defaultMaxTotalBytes;
  static const int defaultMaxTotalBytes = TotalAudioCacheStat.defaultMaxTotalBytes;

  final int maxBytesPerLanguage;
  final int maxTotalBytes;

  final LinkedHashMap<String, Uint8List> _entries = LinkedHashMap<String, Uint8List>();
  int _totalBytes = 0;

  final Map<String, PartialPackMeta> _partialMeta = {};
  final Map<String, List<Uint8List>> _partialChunks = {};
  final Map<String, String> _completedPacks = {};

  AudioFileCache({
    this.maxBytesPerLanguage = defaultMaxTotalBytes,
    this.maxTotalBytes = defaultMaxTotalBytes,
  });

  static String _sanitizeLang(String raw) {
    final code = raw.trim().toLowerCase().split('-').first.replaceAll(RegExp(r'[^a-z]'), '');
    return code.isEmpty ? 'en' : code;
  }

  static String _fullKey(String lang, String key) => '$lang:$key';

  @override
  Future<Uint8List?> readBytes(String languageCode, String key) async {
    final fk = _fullKey(_sanitizeLang(languageCode), key);
    final hit = _entries.remove(fk);
    if (hit == null) return null;
    _entries[fk] = hit;
    return hit;
  }

  @override
  Future<bool> hasClip(String languageCode, String key) async {
    return _entries.containsKey(_fullKey(_sanitizeLang(languageCode), key));
  }

  @override
  Future<Set<String>> listCachedKeys(String languageCode) async {
    final prefix = '${_sanitizeLang(languageCode)}:';
    final out = <String>{};
    for (final fk in _entries.keys) {
      if (fk.startsWith(prefix)) {
        out.add(fk.substring(prefix.length));
      }
    }
    return out;
  }

  @override
  Future<String?> writeBytes(
    String languageCode,
    String key,
    Uint8List bytes, {
    String ext = 'mp3',
  }) async {
    if (maxTotalBytes > 0 && bytes.length > maxTotalBytes) return null;
    final lang = _sanitizeLang(languageCode);
    final fk = _fullKey(lang, key);
    final prev = _entries.remove(fk);
    if (prev != null) _totalBytes -= prev.length;

    _entries[fk] = bytes;
    _totalBytes += bytes.length;
    return null;
  }

  @override
  Future<void> writeBatch(String languageCode, Map<String, Uint8List> clips) async {
    for (final e in clips.entries) {
      await writeBytes(languageCode, e.key, e.value);
    }
  }

  @override
  Future<int> evictGlobalLru({
    int maxBytes = TotalAudioCacheStat.defaultMaxTotalBytes,
    Set<String> protectedFullKeys = const {},
  }) async {
    if (maxBytes <= 0 || _totalBytes <= maxBytes) return 0;
    final target = (maxBytes * 0.85).floor();
    final candidates = _entries.keys.toList(growable: false);
    var evicted = 0;
    for (final fk in candidates) {
      if (_totalBytes <= target) break;
      if (protectedFullKeys.contains(fk)) continue;
      final removed = _entries.remove(fk);
      if (removed != null) {
        _totalBytes -= removed.length;
        evicted++;
      }
    }
    return evicted;
  }

  @override
  Future<TotalAudioCacheStat> globalStat() async {
    final byLang = await allLanguageStats();
    return TotalAudioCacheStat(
      totalBytes: _totalBytes,
      totalClips: _entries.length,
      maxBytes: maxTotalBytes,
      byLang: byLang,
    );
  }

  @override
  Future<PartialPackMeta?> getPartialPackMeta(String packId) async => _partialMeta[packId];

  @override
  Future<void> appendPartialPackChunk(
    String packId, {
    required int chunkIndex,
    required Uint8List bytes,
    required int totalBytes,
    String etag = '',
  }) async {
    if (chunkIndex == 0) {
      _partialChunks[packId] = <Uint8List>[bytes];
    } else {
      final list = _partialChunks.putIfAbsent(packId, () => <Uint8List>[]);
      if (chunkIndex < list.length) {
        list[chunkIndex] = bytes;
      } else {
        list.add(bytes);
      }
    }
    final list = _partialChunks[packId]!;
    final downloaded = list.fold<int>(0, (s, c) => s + c.length);
    _partialMeta[packId] = PartialPackMeta(
      packId: packId,
      totalBytes: totalBytes,
      downloadedBytes: downloaded,
      chunkCount: list.length,
      etag: etag,
    );
  }

  @override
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

  @override
  Future<void> clearPartialPack(String packId) async {
    _partialMeta.remove(packId);
    _partialChunks.remove(packId);
  }

  @override
  Future<bool> hasCompletedPack(String packId, {String? expectedSignature}) async {
    if (!_completedPacks.containsKey(packId)) return false;
    if (expectedSignature != null && expectedSignature.isNotEmpty) {
      return _completedPacks[packId] == expectedSignature;
    }
    return true;
  }

  @override
  Future<void> markCompletedPack(String packId, {String signature = ''}) async {
    _completedPacks[packId] = signature;
  }

  @override
  Future<void> clearCompletedPacksForLang(String languageCode) async {
    final prefix = '${_sanitizeLang(languageCode)}:';
    _completedPacks.removeWhere((k, _) => k.startsWith(prefix));
  }

  Future<String?> cachedFilePath(String languageCode, String key) async => null;

  Future<int> languageSizeBytes(String languageCode) async =>
      (await languageStat(languageCode)).bytes;

  Future<int> languageEntryCount(String languageCode) async =>
      (await languageStat(languageCode)).clips;

  Future<LanguageCacheStat> languageStat(String languageCode) async {
    final lang = _sanitizeLang(languageCode);
    final prefix = '$lang:';
    var bytes = 0;
    var clips = 0;
    for (final entry in _entries.entries) {
      if (entry.key.startsWith(prefix)) {
        bytes += entry.value.length;
        clips++;
      }
    }
    return LanguageCacheStat(languageCode: lang, bytes: bytes, clips: clips);
  }

  Future<Map<String, LanguageCacheStat>> allLanguageStats() async {
    final byLangBytes = <String, int>{};
    final byLangClips = <String, int>{};
    for (final entry in _entries.entries) {
      final sep = entry.key.indexOf(':');
      if (sep <= 0) continue;
      final lang = entry.key.substring(0, sep);
      byLangBytes[lang] = (byLangBytes[lang] ?? 0) + entry.value.length;
      byLangClips[lang] = (byLangClips[lang] ?? 0) + 1;
    }
    return {
      for (final lang in byLangBytes.keys)
        lang: LanguageCacheStat(
          languageCode: lang,
          bytes: byLangBytes[lang] ?? 0,
          clips: byLangClips[lang] ?? 0,
        ),
    };
  }

  @override
  Future<void> clearLanguage(String languageCode) async {
    final prefix = '${_sanitizeLang(languageCode)}:';
    final toRemove = _entries.keys.where((k) => k.startsWith(prefix)).toList();
    for (final k in toRemove) {
      final removed = _entries.remove(k);
      if (removed != null) _totalBytes -= removed.length;
    }
    _partialMeta.removeWhere((k, _) => k.startsWith(prefix));
    _partialChunks.removeWhere((k, _) => k.startsWith(prefix));
    _completedPacks.removeWhere((k, _) => k.startsWith(prefix));
  }

  @override
  Future<void> clearAll() async {
    _entries.clear();
    _totalBytes = 0;
    _partialMeta.clear();
    _partialChunks.clear();
    _completedPacks.clear();
  }
}
