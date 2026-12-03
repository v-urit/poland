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
}

/// Persistent IndexedDB-backed audio cache + resumable partial pack store for Flutter Web.
/// Maintains a fast L1 in-memory LRU mirror while persisting every unpacked clip AND every
/// downloaded `.polpack` chunk in browser IndexedDB so reloads / disconnects never lose progress!
class AudioFileCache implements AudioCacheStorage {
  static const int defaultMaxBytesPerLanguage = 60 * 1024 * 1024; // 60 MB per language

  final int maxBytesPerLanguage;
  final Map<String, LinkedHashMap<String, Uint8List>> _memByLang = {};
  final Map<String, int> _memBytesByLang = {};

  // Fallback in-memory partial store if IndexedDB is blocked in private browsing
  final Map<String, PartialPackMeta> _memPartialMeta = {};
  final Map<String, List<Uint8List>> _memPartialChunks = {};

  AudioFileCache({
    this.maxBytesPerLanguage = defaultMaxBytesPerLanguage,
  });

  static String _sanitizeLang(String raw) {
    final code = raw.trim().toLowerCase().split('-').first.replaceAll(RegExp(r'[^a-z]'), '');
    return code.isEmpty ? 'en' : code;
  }

  void _putMem(String lang, String key, Uint8List bytes) {
    final bucket = _memByLang.putIfAbsent(lang, () => LinkedHashMap<String, Uint8List>());
    var total = _memBytesByLang[lang] ?? 0;
    final prev = bucket.remove(key);
    if (prev != null) total -= prev.length;

    // Keep L1 RAM mirror capped at 18 MB per language while IndexedDB holds the full pack
    const l1Cap = 18 * 1024 * 1024;
    while (bucket.isNotEmpty && total + bytes.length > l1Cap) {
      final oldestKey = bucket.keys.first;
      final removed = bucket.remove(oldestKey);
      if (removed != null) total -= removed.length;
    }
    bucket[key] = bytes;
    total += bytes.length;
    _memBytesByLang[lang] = total;
  }

  Future<Uint8List?> readBytes(String languageCode, String key) async {
    final lang = _sanitizeLang(languageCode);
    final bucket = _memByLang[lang];
    if (bucket != null) {
      final hit = bucket.remove(key);
      if (hit != null) {
        bucket[key] = hit;
        return hit;
      }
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

  Future<bool> hasClip(String languageCode, String key) async {
    final lang = _sanitizeLang(languageCode);
    if (_memByLang[lang]?.containsKey(key) ?? false) return true;
    final db = _polandAudioDb;
    if (db != null) {
      try {
        final ok = await db.hasClip(lang, key).toDart;
        return ok.toDart;
      } catch (_) {}
    }
    return false;
  }

  Future<Set<String>> listCachedKeys(String languageCode) async {
    final lang = _sanitizeLang(languageCode);
    final keys = <String>{...(_memByLang[lang]?.keys ?? const <String>[])};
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

  Future<String?> writeBytes(
    String languageCode,
    String key,
    Uint8List bytes, {
    String ext = 'mp3',
  }) async {
    if (bytes.length > maxBytesPerLanguage) return null;
    final lang = _sanitizeLang(languageCode);
    _putMem(lang, key, bytes);
    final db = _polandAudioDb;
    if (db != null) {
      try {
        await db.writeClip(lang, key, bytes.toJS).toDart;
      } catch (_) {}
    }
    return null;
  }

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
      final list = _memPartialChunks.putIfAbsent(packId, () => <Uint8List>[]);
      if (chunkIndex < list.length) {
        list[chunkIndex] = bytes;
      } else {
        list.add(bytes);
      }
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
        if (keys.isNotEmpty || (_memByLang[lang]?.isEmpty ?? true)) {
          return LanguageCacheStat(
            languageCode: lang,
            bytes: bytes,
            clips: keys.length,
          );
        }
      } catch (_) {}
    }
    return LanguageCacheStat(
      languageCode: lang,
      bytes: _memBytesByLang[lang] ?? 0,
      clips: _memByLang[lang]?.length ?? 0,
    );
  }

  Future<Map<String, LanguageCacheStat>> allLanguageStats() async {
    const knownLangs = ['en', 'es', 'de', 'zh', 'ar', 'ru', 'fr', 'tr', 'hy'];
    final out = <String, LanguageCacheStat>{};
    for (final lang in knownLangs) {
      final stat = await languageStat(lang);
      if (stat.clips > 0) out[lang] = stat;
    }
    return out;
  }

  Future<void> clearLanguage(String languageCode) async {
    final lang = _sanitizeLang(languageCode);
    _memByLang.remove(lang);
    _memBytesByLang.remove(lang);
    final db = _polandAudioDb;
    if (db != null) {
      try {
        await db.clearLang(lang).toDart;
      } catch (_) {}
    }
  }

  Future<void> clearAll() async {
    _memByLang.clear();
    _memBytesByLang.clear();
    _memPartialMeta.clear();
    _memPartialChunks.clear();
    final db = _polandAudioDb;
    if (db != null) {
      try {
        await db.clearAll().toDart;
      } catch (_) {}
    }
  }
}
