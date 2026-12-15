import 'dart:typed_data';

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

/// Global cross-language offline audio storage summary.
/// Storage is unlimited by default (`maxBytes == 0`) — downloaded CEFR levels
/// remain available offline until the learner explicitly clears them.
class TotalAudioCacheStat {
  /// `0` means unlimited storage (no 50 MB cap, no automatic LRU eviction).
  static const int defaultMaxTotalBytes = 0;

  final int totalBytes;
  final int totalClips;
  final int maxBytes;
  final Map<String, LanguageCacheStat> byLang;

  const TotalAudioCacheStat({
    this.totalBytes = 0,
    this.totalClips = 0,
    this.maxBytes = defaultMaxTotalBytes,
    this.byLang = const {},
  });

  bool get isUnlimited => maxBytes <= 0;

  double get usedRatio =>
      maxBytes > 0 ? (totalBytes / maxBytes).clamp(0.0, 1.0) : 0.0;

  String get formattedSizeFa {
    if (totalBytes <= 0) return '۰ مگابایت';
    if (totalBytes < 1024 * 1024) {
      return '${(totalBytes / 1024).round()} کیلوبایت';
    }
    return '${(totalBytes / (1024 * 1024)).toStringAsFixed(1)} مگابایت';
  }

  String get formattedCapFa =>
      maxBytes <= 0 ? 'نامحدود' : '${(maxBytes / (1024 * 1024)).round()} مگابایت';
}

/// Persistent metadata tracking an in-progress / interrupted `.polpack` download
/// so the app can scan where the learner left off and resume via HTTP Range (`206`).
class PartialPackMeta {
  final String packId;
  final int totalBytes;
  final int downloadedBytes;
  final int chunkCount;
  final String etag;

  const PartialPackMeta({
    required this.packId,
    required this.totalBytes,
    required this.downloadedBytes,
    required this.chunkCount,
    this.etag = '',
  });

  double get progress =>
      totalBytes > 0 ? (downloadedBytes / totalBytes).clamp(0.0, 1.0) : 0.0;

  bool get isComplete => totalBytes > 0 && downloadedBytes >= totalBytes;

  factory PartialPackMeta.fromJson(Map<String, dynamic> json) => PartialPackMeta(
        packId: (json['packId'] as String?) ?? '',
        totalBytes: (json['totalBytes'] as num?)?.toInt() ?? 0,
        downloadedBytes: (json['downloadedBytes'] as num?)?.toInt() ?? 0,
        chunkCount: (json['chunkCount'] as num?)?.toInt() ?? 0,
        etag: (json['etag'] as String?) ?? '',
      );

  Map<String, dynamic> toJson() => {
        'packId': packId,
        'totalBytes': totalBytes,
        'downloadedBytes': downloadedBytes,
        'chunkCount': chunkCount,
        'etag': etag,
      };
}

/// Unified persistent audio cache & resumable partial-pack interface shared across
/// Flutter Web (IndexedDB), Native (Filesystem), and unit tests (In-Memory).
abstract class AudioCacheStorage {
  Future<Uint8List?> readBytes(String languageCode, String key);
  Future<bool> hasClip(String languageCode, String key);
  Future<Set<String>> listCachedKeys(String languageCode);
  Future<String?> writeBytes(String languageCode, String key, Uint8List bytes, {String ext = 'mp3'});
  Future<void> writeBatch(String languageCode, Map<String, Uint8List> clips);
  Future<TotalAudioCacheStat> globalStat();
  Future<int> evictGlobalLru({
    int maxBytes = TotalAudioCacheStat.defaultMaxTotalBytes,
    Set<String> protectedFullKeys = const {},
  });
  Future<void> clearLanguage(String languageCode);
  Future<void> clearAll();

  // Resumable partial `.polpack` download checkpoints
  Future<PartialPackMeta?> getPartialPackMeta(String packId);
  Future<void> appendPartialPackChunk(
    String packId, {
    required int chunkIndex,
    required Uint8List bytes,
    required int totalBytes,
    String etag = '',
  });
  Future<Uint8List?> readPartialPackBytes(String packId);
  Future<void> clearPartialPack(String packId);

  // Persistent completed sub-pack markers (enables instant skip on resume/reload)
  Future<bool> hasCompletedPack(String packId, {String? expectedSignature});
  Future<void> markCompletedPack(String packId, {String signature = ''});
  Future<void> clearCompletedPacksForLang(String languageCode);
}
