import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'audio_cache_models.dart';

export 'audio_cache_models.dart';

/// Global 50 MB bounded LRU file cache + disk-persisted resumable `.polpack`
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
      final dir = await getTemporaryDirectory();
      return Directory(p.join(dir.path, _cacheRootName));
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

  Future<File?> _findExistingFile(String languageCode, String key) async {
    final dir = await _langDir(languageCode);
    if (dir == null) return null;
    for (final ext in const ['mp3', 'wav']) {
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

  Future<bool> hasClip(String languageCode, String key) async {
    return (await _findExistingFile(languageCode, key)) != null;
  }

  Future<Set<String>> listCachedKeys(String languageCode) async {
    final dir = await _langDir(languageCode);
    final keys = <String>{};
    if (dir == null || !await dir.exists()) return keys;
    try {
      await for (final entity in dir.list(followLinks: false)) {
        if (entity is File) {
          final base = p.basenameWithoutExtension(entity.path);
          if (base.isNotEmpty) keys.add(base);
        }
      }
    } catch (_) {}
    return keys;
  }

  Future<String?> writeBytes(
    String languageCode,
    String key,
    Uint8List bytes, {
    String ext = 'mp3',
  }) async {
    final dir = await _langDir(languageCode);
    if (dir == null) return null;
    final cleanExt = ext == 'wav' ? 'wav' : 'mp3';
    final lang = _sanitizeLang(languageCode);
    final file = File(p.join(dir.path, '$key.$cleanExt'));
    try {
      await dir.create(recursive: true);
      await file.writeAsBytes(bytes, flush: true);
      await evictGlobalLru(
        maxBytes: maxTotalBytes,
        protectedFullKeys: {'$lang:$key'},
      );
      return file.path;
    } catch (_) {
      return null;
    }
  }

  Future<void> writeBatch(String languageCode, Map<String, Uint8List> clips) async {
    if (clips.isEmpty) return;
    final dir = await _langDir(languageCode);
    if (dir == null) return;
    final lang = _sanitizeLang(languageCode);
    try {
      await dir.create(recursive: true);
      for (final entry in clips.entries) {
        final file = File(p.join(dir.path, '${entry.key}.mp3'));
        await file.writeAsBytes(entry.value, flush: false);
      }
      await evictGlobalLru(
        maxBytes: maxTotalBytes,
        protectedFullKeys: {for (final k in clips.keys) '$lang:$k'},
      );
    } catch (_) {}
  }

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
      if (chunkIndex == 0 && await dataFile.exists()) {
        await dataFile.writeAsBytes(bytes, flush: true);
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
      await metaFile.writeAsString(jsonEncode(meta.toJson()), flush: true);
    } catch (_) {}
  }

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

  Future<void> clearPartialPack(String packId) async {
    final dir = await _partialsDir();
    if (dir == null || !await dir.exists()) return;
    final safe = _sanitizePackId(packId);
    for (final suffix in const ['.part', '.meta.json']) {
      final f = File(p.join(dir.path, '$safe$suffix'));
      try {
        if (await f.exists()) await f.delete();
      } catch (_) {}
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
        if (entity is File) {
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

  @override
  Future<int> evictGlobalLru({
    int maxBytes = TotalAudioCacheStat.defaultMaxTotalBytes,
    Set<String> protectedFullKeys = const {},
  }) async {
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
          if (entity is File) {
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

  Future<void> clearLanguage(String languageCode) async {
    final dir = await _langDir(languageCode);
    if (dir == null || !await dir.exists()) return;
    try {
      await dir.delete(recursive: true);
    } catch (_) {}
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
