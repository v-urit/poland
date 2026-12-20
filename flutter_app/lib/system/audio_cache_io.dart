import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'audio_cache_models.dart';

export 'audio_cache_models.dart';

/// Unlimited persistent offline audio storage + crash-safe resumable `.polpack`
/// download checkpoints for native platforms (Android/iOS/Desktop).
class AudioFileCache implements AudioCacheStorage {
  static const String _cacheRootName = 'poland_studio_audio_v6';
  static const int defaultMaxBytesPerLanguage = TotalAudioCacheStat.defaultMaxTotalBytes;
  static const int defaultMaxTotalBytes = TotalAudioCacheStat.defaultMaxTotalBytes;

  final int maxBytesPerLanguage;
  final int maxTotalBytes;
  final Directory? _overrideRootDir;

  AudioFileCache({
    this.maxBytesPerLanguage = defaultMaxTotalBytes,
    this.maxTotalBytes = defaultMaxTotalBytes,
    Directory? overrideRootDir,
  }) : _overrideRootDir = overrideRootDir;

  static String _sanitizeLang(String raw) {
    final code = raw.trim().toLowerCase().split('-').first.replaceAll(RegExp(r'[^a-z]'), '');
    return code.isEmpty ? 'en' : code;
  }

  static String _sanitizePackId(String raw) =>
      raw.trim().toLowerCase().replaceAll(RegExp(r'[^a-z0-9_\-]'), '_');

  Future<Directory?> _rootDir() async {
    try {
      if (_overrideRootDir != null) {
        if (!await _overrideRootDir.exists()) {
          await _overrideRootDir.create(recursive: true);
        }
        return _overrideRootDir;
      }
      Directory base;
      try {
        // Use persistent ApplicationSupportDirectory so OS cache cleaners
        // never silently wipe downloaded offline CEFR levels.
        base = await getApplicationSupportDirectory();
      } catch (_) {
        base = await getTemporaryDirectory();
      }
      return Directory(p.join(base.path, _cacheRootName));
    } catch (_) {
      return null;
    }
  }

  Future<Directory?> _langDir(String languageCode) async {
    final root = await _rootDir();
    if (root == null) return null;
    return Directory(p.join(root.path, _sanitizeLang(languageCode)));
  }

  Future<Directory?> _partialsDir() async {
    final root = await _rootDir();
    if (root == null) return null;
    return Directory(p.join(root.path, '_partials'));
  }

  Future<File?> _completedPacksFile() async {
    final dir = await _partialsDir();
    if (dir == null) return null;
    return File(p.join(dir.path, '_completed_packs.json'));
  }

  Future<Map<String, String>> _readCompletedPacksMap() async {
    final f = await _completedPacksFile();
    if (f == null || !await f.exists()) return {};
    try {
      final decoded = jsonDecode(await f.readAsString());
      if (decoded is Map) {
        return {
          for (final e in decoded.entries) e.key.toString(): (e.value ?? '').toString(),
        };
      }
    } catch (_) {}
    return {};
  }

  Future<void> _writeCompletedPacksMap(Map<String, String> map) async {
    final dir = await _partialsDir();
    final f = await _completedPacksFile();
    if (dir == null || f == null) return;
    try {
      await dir.create(recursive: true);
      final tmp = File('${f.path}.tmp');
      await tmp.writeAsString(jsonEncode(map), flush: true);
      await tmp.rename(f.path);
    } catch (_) {}
  }

  Future<File?> _findExistingFile(String languageCode, String key) async {
    final dir = await _langDir(languageCode);
    if (dir == null) return null;
    for (final ext in const ['mp3', 'wav', 'webp']) {
      final f = File(p.join(dir.path, '$key.$ext'));
      if (await f.exists()) return f;
    }
    return null;
  }

  Future<void> _touch(File file) async {
    try {
      await file.setLastModified(DateTime.now());
    } catch (_) {}
  }

  @override
  Future<Uint8List?> readBytes(String languageCode, String key) async {
    final file = await _findExistingFile(languageCode, key);
    if (file != null) {
      try {
        await _touch(file);
        return await file.readAsBytes();
      } catch (_) {}
    }
    return null;
  }

  Future<String?> cachedFilePath(String languageCode, String key) async {
    final file = await _findExistingFile(languageCode, key);
    if (file != null) {
      await _touch(file);
      return file.path;
    }
    return null;
  }

  @override
  Future<bool> hasClip(String languageCode, String key) async {
    return (await _findExistingFile(languageCode, key)) != null;
  }

  @override
  Future<Set<String>> listCachedKeys(String languageCode) async {
    final dir = await _langDir(languageCode);
    final keys = <String>{};
    if (dir == null || !await dir.exists()) return keys;
    try {
      await for (final entity in dir.list(followLinks: false)) {
        if (entity is File) {
          final name = p.basename(entity.path);
          if (name.endsWith('.tmp')) continue;
          final base = p.basenameWithoutExtension(entity.path);
          if (base.isNotEmpty) keys.add(base);
        }
      }
    } catch (_) {}
    return keys;
  }

  @override
  Future<String?> writeBytes(
    String languageCode,
    String key,
    Uint8List bytes, {
    String ext = 'mp3',
  }) async {
    final dir = await _langDir(languageCode);
    if (dir == null) return null;
    final cleanExt = const {'webp', 'wav'}.contains(ext) ? ext : 'mp3';
    final file = File(p.join(dir.path, '$key.$cleanExt'));
    final tmp = File('${file.path}.tmp');
    try {
      await dir.create(recursive: true);
      await tmp.writeAsBytes(bytes, flush: true);
      await tmp.rename(file.path);
      return file.path;
    } catch (_) {
      try {
        if (await tmp.exists()) await tmp.delete();
      } catch (_) {}
      return null;
    }
  }

  @override
  Future<void> writeBatch(String languageCode, Map<String, Uint8List> clips) async {
    if (clips.isEmpty) return;
    final dir = await _langDir(languageCode);
    if (dir == null) return;
    try {
      await dir.create(recursive: true);
      for (final entry in clips.entries) {
        final file = File(p.join(dir.path, '${entry.key}.mp3'));
        final tmp = File('${file.path}.tmp');
        try {
          await tmp.writeAsBytes(entry.value, flush: false);
          await tmp.rename(file.path);
        } catch (_) {
          try {
            if (await tmp.exists()) await tmp.delete();
          } catch (_) {}
        }
      }
    } catch (_) {}
  }

  @override
  Future<PartialPackMeta?> getPartialPackMeta(String packId) async {
    final dir = await _partialsDir();
    if (dir == null || !await dir.exists()) return null;
    final safe = _sanitizePackId(packId);
    final metaFile = File(p.join(dir.path, '$safe.meta.json'));
    final dataFile = File(p.join(dir.path, '$safe.part'));
    if (!await metaFile.exists() || !await dataFile.exists()) return null;
    try {
      final parsed = PartialPackMeta.fromJson(
        jsonDecode(await metaFile.readAsString()) as Map<String, dynamic>,
      );
      final actualBytes = await dataFile.length();
      return PartialPackMeta(
        packId: packId,
        totalBytes: parsed.totalBytes,
        downloadedBytes: actualBytes,
        chunkCount: parsed.chunkCount,
        etag: parsed.etag,
      );
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> appendPartialPackChunk(
    String packId, {
    required int chunkIndex,
    required Uint8List bytes,
    required int totalBytes,
    String etag = '',
  }) async {
    final dir = await _partialsDir();
    if (dir == null) return;
    final safe = _sanitizePackId(packId);
    try {
      await dir.create(recursive: true);
      final dataFile = File(p.join(dir.path, '$safe.part'));
      final metaFile = File(p.join(dir.path, '$safe.meta.json'));
      if (chunkIndex == 0) {
        await dataFile.writeAsBytes(bytes, mode: FileMode.write, flush: true);
      } else {
        await dataFile.writeAsBytes(bytes, mode: FileMode.append, flush: true);
      }
      final newSize = await dataFile.length();
      final meta = PartialPackMeta(
        packId: packId,
        totalBytes: totalBytes,
        downloadedBytes: newSize,
        chunkCount: chunkIndex + 1,
        etag: etag,
      );
      final tmpMeta = File('${metaFile.path}.tmp');
      await tmpMeta.writeAsString(jsonEncode(meta.toJson()), flush: true);
      await tmpMeta.rename(metaFile.path);
    } catch (_) {}
  }

  @override
  Future<Uint8List?> readPartialPackBytes(String packId) async {
    final dir = await _partialsDir();
    if (dir == null) return null;
    final safe = _sanitizePackId(packId);
    final dataFile = File(p.join(dir.path, '$safe.part'));
    if (!await dataFile.exists()) return null;
    try {
      return await dataFile.readAsBytes();
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> clearPartialPack(String packId) async {
    final dir = await _partialsDir();
    if (dir == null || !await dir.exists()) return;
    final safe = _sanitizePackId(packId);
    for (final suffix in const ['.part', '.meta.json', '.meta.json.tmp']) {
      final f = File(p.join(dir.path, '$safe$suffix'));
      try {
        if (await f.exists()) await f.delete();
      } catch (_) {}
    }
  }

  @override
  Future<bool> hasCompletedPack(String packId, {String? expectedSignature}) async {
    final map = await _readCompletedPacksMap();
    if (!map.containsKey(packId)) return false;
    if (expectedSignature != null && expectedSignature.isNotEmpty) {
      return map[packId] == expectedSignature;
    }
    return true;
  }

  @override
  Future<void> markCompletedPack(String packId, {String signature = ''}) async {
    final map = await _readCompletedPacksMap();
    map[packId] = signature;
    await _writeCompletedPacksMap(map);
  }

  @override
  Future<void> clearCompletedPacksForLang(String languageCode) async {
    final lang = _sanitizeLang(languageCode);
    final prefix = '$lang:';
    final map = await _readCompletedPacksMap();
    final before = map.length;
    map.removeWhere((k, _) => k.startsWith(prefix));
    if (map.length != before) {
      await _writeCompletedPacksMap(map);
    }
  }

  Future<int> languageSizeBytes(String languageCode) async {
    final stat = await languageStat(languageCode);
    return stat.bytes;
  }

  Future<int> languageEntryCount(String languageCode) async {
    final stat = await languageStat(languageCode);
    return stat.clips;
  }

  Future<LanguageCacheStat> languageStat(String languageCode) async {
    final lang = _sanitizeLang(languageCode);
    final dir = await _langDir(lang);
    if (dir == null || !await dir.exists()) {
      return LanguageCacheStat(languageCode: lang, bytes: 0, clips: 0);
    }
    var bytes = 0;
    var clips = 0;
    try {
      await for (final entity in dir.list(followLinks: false)) {
        if (entity is File && !entity.path.endsWith('.tmp')) {
          final stat = await entity.stat();
          bytes += stat.size;
          clips++;
        }
      }
    } catch (_) {}
    return LanguageCacheStat(languageCode: lang, bytes: bytes, clips: clips);
  }

  Future<Map<String, LanguageCacheStat>> allLanguageStats() async {
    final root = await _rootDir();
    final out = <String, LanguageCacheStat>{};
    if (root == null || !await root.exists()) return out;
    try {
      await for (final entity in root.list(followLinks: false)) {
        if (entity is Directory) {
          final lang = p.basename(entity.path);
          if (lang.startsWith('_')) continue;
          out[lang] = await languageStat(lang);
        }
      }
    } catch (_) {}
    return out;
  }

  @override
  Future<TotalAudioCacheStat> globalStat() async {
    final byLang = await allLanguageStats();
    var totalBytes = 0;
    var totalClips = 0;
    for (final s in byLang.values) {
      totalBytes += s.bytes;
      totalClips += s.clips;
    }
    return TotalAudioCacheStat(
      totalBytes: totalBytes,
      totalClips: totalClips,
      maxBytes: maxTotalBytes,
      byLang: byLang,
    );
  }

  /// Explicit manual eviction only (never triggered automatically; no-op if `maxBytes <= 0`).
  @override
  Future<int> evictGlobalLru({
    int maxBytes = TotalAudioCacheStat.defaultMaxTotalBytes,
    Set<String> protectedFullKeys = const {},
  }) async {
    if (maxBytes <= 0) return 0;
    final root = await _rootDir();
    if (root == null || !await root.exists()) return 0;
    try {
      final entries = <(File file, String fullKey, int size, DateTime modified)>[];
      var total = 0;
      await for (final langEntity in root.list(followLinks: false)) {
        if (langEntity is! Directory) continue;
        final lang = p.basename(langEntity.path);
        if (lang.startsWith('_')) continue;
        await for (final entity in langEntity.list(followLinks: false)) {
          if (entity is File && !entity.path.endsWith('.tmp')) {
            final stat = await entity.stat();
            final stem = p.basenameWithoutExtension(entity.path);
            total += stat.size;
            entries.add((entity, '$lang:$stem', stat.size, stat.modified));
          }
        }
      }
      if (total <= maxBytes) return 0;

      entries.sort((a, b) => a.$4.compareTo(b.$4));
      final target = (maxBytes * 0.85).floor();
      var evicted = 0;
      for (final item in entries) {
        if (total <= target) break;
        if (protectedFullKeys.contains(item.$2)) continue;
        try {
          await item.$1.delete();
          total -= item.$3;
          evicted++;
        } catch (_) {}
      }
      return evicted;
    } catch (_) {
      return 0;
    }
  }

  @override
  Future<void> clearLanguage(String languageCode) async {
    final lang = _sanitizeLang(languageCode);
    final dir = await _langDir(lang);
    if (dir != null && await dir.exists()) {
      try {
        await dir.delete(recursive: true);
      } catch (_) {}
    }
    await clearCompletedPacksForLang(lang);
    final partialsDir = await _partialsDir();
    if (partialsDir != null && await partialsDir.exists()) {
      final safePrefix = '${lang}_';
      try {
        await for (final entity in partialsDir.list(followLinks: false)) {
          if (entity is File && p.basename(entity.path).startsWith(safePrefix)) {
            try {
              await entity.delete();
            } catch (_) {}
          }
        }
      } catch (_) {}
    }
  }

  @override
  Future<void> clearAll() async {
    final root = await _rootDir();
    if (root == null || !await root.exists()) return;
    try {
      await root.delete(recursive: true);
    } catch (_) {}
  }
}
