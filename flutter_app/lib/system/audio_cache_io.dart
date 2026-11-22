import 'dart:io';
import 'dart:typed_data';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

class LanguageCacheStat {
  final String languageCode;
  final int bytes;
  final int clips;

  const LanguageCacheStat({
    required this.languageCode,
    required this.bytes,
    required this.clips,
  });
}

/// Per-language isolated bounded LRU file cache for native platforms (Android/iOS/Desktop).
/// Each language lives in its own folder (`<tempDir>/poland_studio_audio_v6/<lang>/`)
/// so switching languages never evicts another language, and each language can be
/// downloaded or cleared independently.
class AudioFileCache {
  static const String _cacheRootName = 'poland_studio_audio_v6';
  static const int defaultMaxBytesPerLanguage = 25 * 1024 * 1024; // 25 MB per language

  final int maxBytesPerLanguage;
  final Directory? _overrideRootDir;

  AudioFileCache({
    this.maxBytesPerLanguage = defaultMaxBytesPerLanguage,
    Directory? overrideRootDir,
  }) : _overrideRootDir = overrideRootDir;

  static String _sanitizeLang(String raw) {
    final code = raw.trim().toLowerCase().split('-').first.replaceAll(RegExp(r'[^a-z]'), '');
    return code.isEmpty ? 'en' : code;
  }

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

  Future<String?> writeBytes(
    String languageCode,
    String key,
    Uint8List bytes, {
    String ext = 'mp3',
  }) async {
    final dir = await _langDir(languageCode);
    if (dir == null) return null;
    final cleanExt = ext == 'wav' ? 'wav' : 'mp3';
    final file = File(p.join(dir.path, '$key.$cleanExt'));
    try {
      await dir.create(recursive: true);
      await file.writeAsBytes(bytes, flush: true);
      await _evictLanguageIfNeeded(dir, protectedPath: file.path);
      return file.path;
    } catch (_) {
      return null;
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
          out[lang] = await languageStat(lang);
        }
      }
    } catch (_) {}
    return out;
  }

  Future<void> clearLanguage(String languageCode) async {
    final dir = await _langDir(languageCode);
    if (dir == null || !await dir.exists()) return;
    try {
      await dir.delete(recursive: true);
    } catch (_) {}
  }

  Future<void> clearAll() async {
    final root = await _rootDir();
    if (root == null || !await root.exists()) return;
    try {
      await root.delete(recursive: true);
    } catch (_) {}
  }

  Future<void> _evictLanguageIfNeeded(Directory dir, {String? protectedPath}) async {
    try {
      final entries = <(File file, int size, DateTime modified)>[];
      var total = 0;
      await for (final entity in dir.list(followLinks: false)) {
        if (entity is File) {
          final stat = await entity.stat();
          total += stat.size;
          entries.add((entity, stat.size, stat.modified));
        }
      }
      if (total <= maxBytesPerLanguage) return;

      entries.sort((a, b) => a.$3.compareTo(b.$3));
      final target = (maxBytesPerLanguage * 0.85).floor();
      for (final item in entries) {
        if (total <= target) break;
        if (protectedPath != null && item.$1.path == protectedPath) continue;
        try {
          await item.$1.delete();
          total -= item.$2;
        } catch (_) {}
      }
    } catch (_) {}
  }
}
