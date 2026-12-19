import 'dart:collection';
import 'dart:convert';
import 'dart:js_interop';
import 'dart:typed_data';
import 'audio_cache_models.dart';

export 'audio_cache_models.dart';

@JS('window.__polandAudioDb')
external _JsAudioDb? get _polandAudioDb;

extension type _JsAudioDb._(JSObject _) implements JSObject {
  external JSPromise<JSUint8Array?> readClip(String lang, String key);
  external JSPromise<JSBoolean> hasClip(String lang, String key);
  external JSPromise<JSString> listKeysForLang(String lang);
  external JSPromise<JSString> getGlobalStat();
  external JSPromise<JSNumber> evictGlobalLru(int maxBytes, String protectedIdsJson);
  external JSPromise<JSBoolean> writeClip(String lang, String key, JSUint8Array bytes);
  external JSPromise<JSBoolean> writeClipsBatch(
    String lang,
    JSArray<JSString> keys,
    JSArray<JSUint8Array> buffers,
  );
  external JSPromise<JSAny?> clearLang(String lang);
  external JSPromise<JSAny?> clearAll();
  external JSPromise<JSString> getPartialMeta(String packId);
  external JSPromise<JSBoolean> appendPartialChunk(
    String packId,
    int chunkIndex,
    JSUint8Array chunkBytes,
    int totalBytes,
    String etag,
  );
  external JSPromise<JSUint8Array?> assemblePartialBytes(String packId);
  external JSPromise<JSAny?> clearPartial(String packId);
  external JSPromise<JSString> getCompletedPack(String packId);
  external JSPromise<JSBoolean> markCompletedPack(String packId, String signature);
  external JSPromise<JSAny?> clearCompletedPacksForLang(String lang);
}

/// Unlimited persistent IndexedDB-backed offline audio store for Flutter Web.
/// Keeps a fast bounded L1 RAM mirror (~16 MB) for instant playback while
/// IndexedDB holds complete CEFR levels permanently without any 50 MB cap.
class AudioFileCache implements AudioCacheStorage {
  static const int defaultMaxBytesPerLanguage = TotalAudioCacheStat.defaultMaxTotalBytes;
  static const int defaultMaxTotalBytes = TotalAudioCacheStat.defaultMaxTotalBytes;

  final int maxBytesPerLanguage;
  final int maxTotalBytes;

  final LinkedHashMap<String, Uint8List> _memEntries = LinkedHashMap<String, Uint8List>();
  int _memTotalBytes = 0;

  // Fallback in-memory stores if IndexedDB is blocked in private browsing
  final Map<String, PartialPackMeta> _memPartialMeta = {};
  final Map<String, List<Uint8List>> _memPartialChunks = {};
  final Map<String, String> _memCompletedPacks = {};

  AudioFileCache({
    this.maxBytesPerLanguage = defaultMaxTotalBytes,
    this.maxTotalBytes = defaultMaxTotalBytes,
  });

  static String _sanitizeLang(String raw) {
    final code = raw.trim().toLowerCase().split('-').first.replaceAll(RegExp(r'[^a-z]'), '');
    return code.isEmpty ? 'en' : code;
  }

  static String _fullKey(String lang, String key) => '$lang:$key';

  void _putMem(String lang, String key, Uint8List bytes) {
    final fk = _fullKey(lang, key);
    final prev = _memEntries.remove(fk);
    if (prev != null) _memTotalBytes -= prev.length;

    // Keep L1 RAM mirror lean (~16 MB) while IndexedDB storage is unlimited
    const l1Cap = 16 * 1024 * 1024;
    if (bytes.length > l1Cap) return;
    while (_memEntries.isNotEmpty && _memTotalBytes + bytes.length > l1Cap) {
      final oldestKey = _memEntries.keys.first;
      final removed = _memEntries.remove(oldestKey);
      if (removed != null) _memTotalBytes -= removed.length;
    }
    _memEntries[fk] = bytes;
    _memTotalBytes += bytes.length;
  }

  @override
  Future<Uint8List?> readBytes(String languageCode, String key) async {
    final lang = _sanitizeLang(languageCode);
    final fk = _fullKey(lang, key);
    final hit = _memEntries.remove(fk);
    if (hit != null) {
      _memEntries[fk] = hit;
      return hit;
    }
    final db = _polandAudioDb;
    if (db != null) {
      try {
        final jsBytes = await db.readClip(lang, key).toDart;
        if (jsBytes != null) {
          final dartBytes = jsBytes.toDart;
          if (dartBytes.isNotEmpty) {
            _putMem(lang, key, dartBytes);
            return dartBytes;
          }
        }
      } catch (_) {}
    }
    return null;
  }

  @override
  Future<bool> hasClip(String languageCode, String key) async {
    final lang = _sanitizeLang(languageCode);
    if (_memEntries.containsKey(_fullKey(lang, key))) return true;
    final db = _polandAudioDb;
    if (db != null) {
      try {
        final ok = await db.hasClip(lang, key).toDart;
        return ok.toDart;
      } catch (_) {}
    }
    return false;
  }

  @override
  Future<Set<String>> listCachedKeys(String languageCode) async {
    final lang = _sanitizeLang(languageCode);
    final prefix = '$lang:';
    final keys = <String>{
      for (final fk in _memEntries.keys)
        if (fk.startsWith(prefix)) fk.substring(prefix.length),
    };
    final db = _polandAudioDb;
    if (db != null) {
      try {
        final raw = (await db.listKeysForLang(lang).toDart).toDart;
        final parsed = jsonDecode(raw) as Map<String, dynamic>;
        final dbKeys = (parsed['keys'] as List<dynamic>?) ?? const [];
        for (final k in dbKeys) {
          if (k is String && k.isNotEmpty) keys.add(k);
        }
      } catch (_) {}
    }
    return keys;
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
    final db = _polandAudioDb;
    if (ext == 'webp') {
      if (db == null || !(await db.writeClip(lang, key, bytes.toJS).toDart).toDart) {
        throw StateError('Offline image storage unavailable');
      }
      _putMem(lang, key, bytes);
      return null;
    }
    _putMem(lang, key, bytes);
    if (db != null) {
      try {
        await db.writeClip(lang, key, bytes.toJS).toDart;
      } catch (_) {}
    }
    return null;
  }

  @override
  Future<void> writeBatch(String languageCode, Map<String, Uint8List> clips) async {
    if (clips.isEmpty) return;
    final lang = _sanitizeLang(languageCode);
    for (final e in clips.entries) {
      _putMem(lang, e.key, e.value);
    }
    final db = _polandAudioDb;
    if (db != null) {
      try {
        final jsKeys = clips.keys.map((k) => k.toJS).toList(growable: false).toJS;
        final jsBufs = clips.values.map((b) => b.toJS).toList(growable: false).toJS;
        await db.writeClipsBatch(lang, jsKeys, jsBufs).toDart;
      } catch (_) {}
    }
  }

  /// Explicit manual eviction only (no-op when `maxBytes <= 0`).
  @override
  Future<int> evictGlobalLru({
    int maxBytes = TotalAudioCacheStat.defaultMaxTotalBytes,
    Set<String> protectedFullKeys = const {},
  }) async {
    if (maxBytes <= 0) return 0;
    final db = _polandAudioDb;
    if (db != null) {
      try {
        final count = await db
            .evictGlobalLru(maxBytes, jsonEncode(protectedFullKeys.toList()))
            .toDart;
        return count.toDartInt;
      } catch (_) {}
    }
    if (_memTotalBytes <= maxBytes) return 0;
    final target = (maxBytes * 0.85).floor();
    final keys = _memEntries.keys.toList(growable: false);
    var evicted = 0;
    for (final fk in keys) {
      if (_memTotalBytes <= target) break;
      if (protectedFullKeys.contains(fk)) continue;
      final removed = _memEntries.remove(fk);
      if (removed != null) {
        _memTotalBytes -= removed.length;
        evicted++;
      }
    }
    return evicted;
  }

  @override
  Future<TotalAudioCacheStat> globalStat() async {
    final db = _polandAudioDb;
    if (db != null) {
      try {
        final raw = (await db.getGlobalStat().toDart).toDart;
        final parsed = jsonDecode(raw) as Map<String, dynamic>;
        final totalBytes = (parsed['totalBytes'] as num?)?.toInt() ?? 0;
        final totalClips = (parsed['totalClips'] as num?)?.toInt() ?? 0;
        final rawByLang = (parsed['byLang'] as Map<String, dynamic>?) ?? const {};
        final byLang = <String, LanguageCacheStat>{};
        for (final entry in rawByLang.entries) {
          final m = entry.value as Map<String, dynamic>;
          byLang[entry.key] = LanguageCacheStat(
            languageCode: entry.key,
            bytes: (m['bytes'] as num?)?.toInt() ?? 0,
            clips: (m['clips'] as num?)?.toInt() ?? 0,
          );
        }
        return TotalAudioCacheStat(
          totalBytes: totalBytes,
          totalClips: totalClips,
          maxBytes: maxTotalBytes,
          byLang: byLang,
        );
      } catch (_) {}
    }
    final byLang = await allLanguageStats();
    return TotalAudioCacheStat(
      totalBytes: _memTotalBytes,
      totalClips: _memEntries.length,
      maxBytes: maxTotalBytes,
      byLang: byLang,
    );
  }

  @override
  Future<PartialPackMeta?> getPartialPackMeta(String packId) async {
    final db = _polandAudioDb;
    if (db != null) {
      try {
        final raw = (await db.getPartialMeta(packId).toDart).toDart;
        if (raw.isNotEmpty) {
          return PartialPackMeta.fromJson(jsonDecode(raw) as Map<String, dynamic>);
        }
      } catch (_) {}
    }
    return _memPartialMeta[packId];
  }

  @override
  Future<void> appendPartialPackChunk(
    String packId, {
    required int chunkIndex,
    required Uint8List bytes,
    required int totalBytes,
    String etag = '',
  }) async {
    final db = _polandAudioDb;
    var persisted = false;
    if (db != null) {
      try {
        final ok = await db
            .appendPartialChunk(packId, chunkIndex, bytes.toJS, totalBytes, etag)
            .toDart;
        persisted = ok.toDart;
      } catch (_) {}
    }
    if (!persisted) {
      if (chunkIndex == 0) {
        _memPartialChunks[packId] = <Uint8List>[bytes];
      } else {
        final list = _memPartialChunks.putIfAbsent(packId, () => <Uint8List>[]);
        if (chunkIndex < list.length) {
          list[chunkIndex] = bytes;
        } else {
          list.add(bytes);
        }
      }
      final list = _memPartialChunks[packId]!;
      final downloaded = list.fold<int>(0, (s, c) => s + c.length);
      _memPartialMeta[packId] = PartialPackMeta(
        packId: packId,
        totalBytes: totalBytes,
        downloadedBytes: downloaded,
        chunkCount: list.length,
        etag: etag,
      );
    }
  }

  @override
  Future<Uint8List?> readPartialPackBytes(String packId) async {
    final db = _polandAudioDb;
    if (db != null) {
      try {
        final jsBytes = await db.assemblePartialBytes(packId).toDart;
        if (jsBytes != null) {
          final merged = jsBytes.toDart;
          if (merged.isNotEmpty) return merged;
        }
      } catch (_) {}
    }
    final list = _memPartialChunks[packId];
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
    _memPartialMeta.remove(packId);
    _memPartialChunks.remove(packId);
    final db = _polandAudioDb;
    if (db != null) {
      try {
        await db.clearPartial(packId).toDart;
      } catch (_) {}
    }
  }

  @override
  Future<bool> hasCompletedPack(String packId, {String? expectedSignature}) async {
    final db = _polandAudioDb;
    if (db != null) {
      try {
        final raw = (await db.getCompletedPack(packId).toDart).toDart;
        if (raw.isNotEmpty) {
          final parsed = jsonDecode(raw) as Map<String, dynamic>;
          final sig = (parsed['signature'] as String?) ?? '';
          if (expectedSignature != null && expectedSignature.isNotEmpty) {
            return sig == expectedSignature;
          }
          return true;
        }
      } catch (_) {}
    }
    if (!_memCompletedPacks.containsKey(packId)) return false;
    if (expectedSignature != null && expectedSignature.isNotEmpty) {
      return _memCompletedPacks[packId] == expectedSignature;
    }
    return true;
  }

  @override
  Future<void> markCompletedPack(String packId, {String signature = ''}) async {
    _memCompletedPacks[packId] = signature;
    final db = _polandAudioDb;
    if (db != null) {
      try {
        await db.markCompletedPack(packId, signature).toDart;
      } catch (_) {}
    }
  }

  @override
  Future<void> clearCompletedPacksForLang(String languageCode) async {
    final lang = _sanitizeLang(languageCode);
    final prefix = '$lang:';
    _memCompletedPacks.removeWhere((k, _) => k.startsWith(prefix));
    final db = _polandAudioDb;
    if (db != null) {
      try {
        await db.clearCompletedPacksForLang(lang).toDart;
      } catch (_) {}
    }
  }

  Future<String?> cachedFilePath(String languageCode, String key) async => null;

  Future<int> languageSizeBytes(String languageCode) async =>
      (await languageStat(languageCode)).bytes;

  Future<int> languageEntryCount(String languageCode) async =>
      (await languageStat(languageCode)).clips;

  Future<LanguageCacheStat> languageStat(String languageCode) async {
    final lang = _sanitizeLang(languageCode);
    final db = _polandAudioDb;
    if (db != null) {
      try {
        final raw = (await db.listKeysForLang(lang).toDart).toDart;
        final parsed = jsonDecode(raw) as Map<String, dynamic>;
        final keys = (parsed['keys'] as List<dynamic>?) ?? const [];
        final bytes = (parsed['totalBytes'] as num?)?.toInt() ?? 0;
        return LanguageCacheStat(
          languageCode: lang,
          bytes: bytes,
          clips: keys.length,
        );
      } catch (_) {}
    }
    final prefix = '$lang:';
    var bytes = 0;
    var clips = 0;
    for (final e in _memEntries.entries) {
      if (e.key.startsWith(prefix)) {
        bytes += e.value.length;
        clips++;
      }
    }
    return LanguageCacheStat(languageCode: lang, bytes: bytes, clips: clips);
  }

  Future<Map<String, LanguageCacheStat>> allLanguageStats() async {
    final stat = await globalStat();
    return stat.byLang;
  }

  @override
  Future<void> clearLanguage(String languageCode) async {
    final lang = _sanitizeLang(languageCode);
    final prefix = '$lang:';
    final toRemove = _memEntries.keys.where((k) => k.startsWith(prefix)).toList();
    for (final k in toRemove) {
      final removed = _memEntries.remove(k);
      if (removed != null) _memTotalBytes -= removed.length;
    }
    _memPartialMeta.removeWhere((k, _) => k.startsWith(prefix));
    _memPartialChunks.removeWhere((k, _) => k.startsWith(prefix));
    _memCompletedPacks.removeWhere((k, _) => k.startsWith(prefix));
    final db = _polandAudioDb;
    if (db != null) {
      try {
        await db.clearLang(lang).toDart;
      } catch (_) {}
    }
  }

  @override
  Future<void> clearAll() async {
    _memEntries.clear();
    _memTotalBytes = 0;
    _memPartialMeta.clear();
    _memPartialChunks.clear();
    _memCompletedPacks.clear();
    final db = _polandAudioDb;
    if (db != null) {
      try {
        await db.clearAll().toDart;
      } catch (_) {}
    }
  }
}
