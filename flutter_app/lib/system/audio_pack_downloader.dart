import 'dart:math' as math;
import 'dart:typed_data';
import 'package:http/http.dart' as http;
import 'audio_cache_models.dart';
import 'audio_pack_codec.dart';

enum PackDownloadPhase {
  idle,
  scanning,
  resuming,
  downloading,
  unpacking,
  complete,
  error,
}

class LevelPackProgress {
  final String courseId;
  final String levelCode;
  final PackDownloadPhase phase;
  final int downloadedBytes;
  final int totalPackBytes;
  final int resumedFromBytes;
  final int unpackedClips;
  final int totalClips;
  final String? errorMessageFa;

  const LevelPackProgress({
    required this.courseId,
    required this.levelCode,
    this.phase = PackDownloadPhase.idle,
    this.downloadedBytes = 0,
    this.totalPackBytes = 0,
    this.resumedFromBytes = 0,
    this.unpackedClips = 0,
    this.totalClips = 0,
    this.errorMessageFa,
  });

  String get packId => '${courseId.toLowerCase()}:${levelCode.toLowerCase()}';

  bool get isActive =>
      phase == PackDownloadPhase.scanning ||
      phase == PackDownloadPhase.resuming ||
      phase == PackDownloadPhase.downloading ||
      phase == PackDownloadPhase.unpacking;

  bool get isComplete => phase == PackDownloadPhase.complete;
  bool get hasError => phase == PackDownloadPhase.error;
  bool get wasResumed => resumedFromBytes > 0;

  /// Smooth monotonic progress in [0.0, 1.0]:
  ///   - 0%..88%  : single-bundle `.polpack` byte download (resumable via HTTP 206)
  ///   - 88%..100%: fast on-device extraction into persistent cache
  double get progress {
    switch (phase) {
      case PackDownloadPhase.complete:
        return 1.0;
      case PackDownloadPhase.unpacking:
        final unpackRatio =
            totalClips > 0 ? (unpackedClips / totalClips).clamp(0.0, 1.0) : 1.0;
        return (0.88 + 0.12 * unpackRatio).clamp(0.0, 1.0);
      case PackDownloadPhase.downloading:
      case PackDownloadPhase.resuming:
      case PackDownloadPhase.error:
        if (totalPackBytes > 0) {
          return (0.88 * (downloadedBytes / totalPackBytes)).clamp(0.0, 0.88);
        }
        return totalClips > 0 ? (unpackedClips / totalClips).clamp(0.0, 1.0) : 0.0;
      case PackDownloadPhase.scanning:
        if (totalPackBytes > 0 && downloadedBytes > 0) {
          return (0.88 * (downloadedBytes / totalPackBytes)).clamp(0.0, 0.88);
        }
        return 0.03;
      case PackDownloadPhase.idle:
        return 0.0;
    }
  }

  int get resumedPercent =>
      totalPackBytes > 0 ? ((resumedFromBytes / totalPackBytes) * 100).round().clamp(1, 99) : 0;

  static String formatBytesFa(int bytes) {
    if (bytes <= 0) return '۰ کیلوبایت';
    if (bytes < 1024 * 1024) {
      return '${(bytes / 1024).round()} کیلوبایت';
    }
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} مگابایت';
  }
}

/// Single-file resumable `.polpack` downloader & on-device unpacker.
///
/// 1. Scans local persistent storage (`IndexedDB` on Web / filesystem on Native) to see
///    if clips are already unpacked OR if a partial download checkpoint exists.
/// 2. Downloads the entire CEFR level from ONE single `.polpack` bundle using HTTP `Range`
///    (`206 Partial Content`) in 256 KB checkpointed chunks — eliminating hundreds of tiny
///    per-file HTTP requests while guaranteeing exact byte-level resume after any disconnect
///    or app restart.
/// 3. Unpacks every normal + slow MP3 directly on-device into persistent cache.
class ResumableAudioPackDownloader {
  static const int defaultChunkSizeBytes = 256 * 1024; // 256 KB per resumable checkpoint

  final AudioCacheStorage cache;
  final http.Client httpClient;
  final int chunkSizeBytes;

  ResumableAudioPackDownloader({
    required this.cache,
    required this.httpClient,
    this.chunkSizeBytes = defaultChunkSizeBytes,
  });

  /// Scans persistent cache to check if all expected clip keys for a level are already stored.
  Future<bool> isLevelFullyCached({
    required String courseId,
    required List<String> expectedClipKeys,
  }) async {
    if (expectedClipKeys.isEmpty) return true;
    final cachedKeys = await cache.listCachedKeys(courseId);
    for (final key in expectedClipKeys) {
      if (!cachedKeys.contains(key)) return false;
    }
    return true;
  }

  /// Counts how many clips of a level are currently unpacked in persistent storage.
  Future<int> countCachedClips({
    required String courseId,
    required List<String> expectedClipKeys,
  }) async {
    if (expectedClipKeys.isEmpty) return 0;
    final cachedKeys = await cache.listCachedKeys(courseId);
    var hits = 0;
    for (final key in expectedClipKeys) {
      if (cachedKeys.contains(key)) hits++;
    }
    return hits;
  }

  /// Downloads (or resumes from exact saved byte) a single-file `.polpack` bundle and
  /// unpacks all MP3 clips into persistent storage on-device.
  Future<LevelPackProgress> downloadAndUnpack({
    required String baseUrl,
    required String courseId,
    required String levelCode,
    required List<String> expectedClipKeys,
    required void Function(LevelPackProgress progress) onProgress,
  }) async {
    final lang = courseId.trim().toLowerCase();
    final level = levelCode.trim().toLowerCase();
    final packId = '$lang:$level';
    final totalExpectedClips = expectedClipKeys.length;

    void emit(LevelPackProgress state) => onProgress(state);

    // Phase 1: Smart scan of local persistent storage
    emit(LevelPackProgress(
      courseId: lang,
      levelCode: level,
      phase: PackDownloadPhase.scanning,
      totalClips: totalExpectedClips,
    ));

    final existingKeys = await cache.listCachedKeys(lang);
    var alreadyUnpacked = 0;
    for (final k in expectedClipKeys) {
      if (existingKeys.contains(k)) alreadyUnpacked++;
    }

    if (totalExpectedClips > 0 && alreadyUnpacked >= totalExpectedClips) {
      await cache.clearPartialPack(packId);
      final done = LevelPackProgress(
        courseId: lang,
        levelCode: level,
        phase: PackDownloadPhase.complete,
        unpackedClips: totalExpectedClips,
        totalClips: totalExpectedClips,
      );
      emit(done);
      return done;
    }

    final savedPartial = await cache.getPartialPackMeta(packId);
    final packUri = Uri.parse('${baseUrl}audio/$lang/packs/$level.polpack');

    // Probe server file size + ETag via HEAD so we know exact total bytes and validate resume
    var totalPackBytes = savedPartial?.totalBytes ?? 0;
    var serverEtag = savedPartial?.etag ?? '';
    try {
      final headRes = await httpClient.head(packUri).timeout(const Duration(seconds: 12));
      if (headRes.statusCode == 200) {
        final cl = int.tryParse(headRes.headers['content-length'] ?? '');
        if (cl != null && cl > 0) totalPackBytes = cl;
        serverEtag = headRes.headers['etag'] ?? serverEtag;
      } else if (headRes.statusCode == 404) {
        final err = LevelPackProgress(
          courseId: lang,
          levelCode: level,
          phase: PackDownloadPhase.error,
          unpackedClips: alreadyUnpacked,
          totalClips: totalExpectedClips,
          errorMessageFa: 'بسته صوتی این سطح روی سرور پیدا نشد.',
        );
        emit(err);
        return err;
      }
    } catch (_) {
      final err = LevelPackProgress(
        courseId: lang,
        levelCode: level,
        phase: PackDownloadPhase.error,
        downloadedBytes: savedPartial?.downloadedBytes ?? 0,
        totalPackBytes: totalPackBytes,
        resumedFromBytes: savedPartial?.downloadedBytes ?? 0,
        unpackedClips: alreadyUnpacked,
        totalClips: totalExpectedClips,
        errorMessageFa: 'اتصال به سرور برقرار نشد. پس از وصل شدن اینترنت از همین نقطه ادامه می‌دهیم.',
      );
      emit(err);
      return err;
    }

    if (totalPackBytes <= 0) {
      final err = LevelPackProgress(
        courseId: lang,
        levelCode: level,
        phase: PackDownloadPhase.error,
        unpackedClips: alreadyUnpacked,
        totalClips: totalExpectedClips,
        errorMessageFa: 'حجم بسته صوتی نامعتبر است.',
      );
      emit(err);
      return err;
    }

    // Validate whether saved partial checkpoint matches current server bundle
    var offset = 0;
    var chunkIndex = 0;
    var resumedFrom = 0;

    final partialValid = savedPartial != null &&
        savedPartial.downloadedBytes > 0 &&
        savedPartial.downloadedBytes <= totalPackBytes &&
        (savedPartial.totalBytes == 0 || savedPartial.totalBytes == totalPackBytes) &&
        (savedPartial.etag.isEmpty || serverEtag.isEmpty || savedPartial.etag == serverEtag);

    if (partialValid) {
      offset = savedPartial.downloadedBytes;
      chunkIndex = savedPartial.chunkCount;
      resumedFrom = savedPartial.downloadedBytes;
      emit(LevelPackProgress(
        courseId: lang,
        levelCode: level,
        phase: PackDownloadPhase.resuming,
        downloadedBytes: offset,
        totalPackBytes: totalPackBytes,
        resumedFromBytes: resumedFrom,
        unpackedClips: alreadyUnpacked,
        totalClips: totalExpectedClips,
      ));
    } else {
      if (savedPartial != null) {
        await cache.clearPartialPack(packId);
      }
      emit(LevelPackProgress(
        courseId: lang,
        levelCode: level,
        phase: PackDownloadPhase.downloading,
        downloadedBytes: 0,
        totalPackBytes: totalPackBytes,
        unpackedClips: alreadyUnpacked,
        totalClips: totalExpectedClips,
      ));
    }

    // Phase 2: Resumable single-bundle chunked HTTP Range (206) download
    while (offset < totalPackBytes) {
      final end = math.min(offset + chunkSizeBytes - 1, totalPackBytes - 1);
      try {
        final res = await httpClient.get(
          packUri,
          headers: {'Range': 'bytes=$offset-$end'},
        ).timeout(const Duration(seconds: 20));

        if (res.statusCode == 206) {
          final chunk = res.bodyBytes;
          if (chunk.isEmpty) {
            throw StateError('Empty 206 chunk');
          }
          await cache.appendPartialPackChunk(
            packId,
            chunkIndex: chunkIndex,
            bytes: chunk,
            totalBytes: totalPackBytes,
            etag: serverEtag,
          );
          offset += chunk.length;
          chunkIndex++;
          emit(LevelPackProgress(
            courseId: lang,
            levelCode: level,
            phase: resumedFrom > 0 ? PackDownloadPhase.resuming : PackDownloadPhase.downloading,
            downloadedBytes: math.min(offset, totalPackBytes),
            totalPackBytes: totalPackBytes,
            resumedFromBytes: resumedFrom,
            unpackedClips: alreadyUnpacked,
            totalClips: totalExpectedClips,
          ));
        } else if (res.statusCode == 200) {
          // Proxy returned full payload instead of 206 — persist cleanly in one shot
          final fullBytes = res.bodyBytes;
          await cache.clearPartialPack(packId);
          await cache.appendPartialPackChunk(
            packId,
            chunkIndex: 0,
            bytes: fullBytes,
            totalBytes: fullBytes.length,
            etag: serverEtag,
          );
          offset = fullBytes.length;
          totalPackBytes = fullBytes.length;
          emit(LevelPackProgress(
            courseId: lang,
            levelCode: level,
            phase: PackDownloadPhase.downloading,
            downloadedBytes: totalPackBytes,
            totalPackBytes: totalPackBytes,
            resumedFromBytes: resumedFrom,
            unpackedClips: alreadyUnpacked,
            totalClips: totalExpectedClips,
          ));
          break;
        } else {
          throw StateError('HTTP ${res.statusCode}');
        }
      } catch (_) {
        // Keep all already-downloaded chunks safely persisted for exact resume!
        final err = LevelPackProgress(
          courseId: lang,
          levelCode: level,
          phase: PackDownloadPhase.error,
          downloadedBytes: offset,
          totalPackBytes: totalPackBytes,
          resumedFromBytes: resumedFrom,
          unpackedClips: alreadyUnpacked,
          totalClips: totalExpectedClips,
          errorMessageFa: offset > 0
              ? 'اینترنت قطع شد؛ پیشرفت تا این لحظه ذخیره شده و با تلاش مجدد از ادامه دانلود می‌شود.'
              : 'خطا در دانلود بسته صوتی. لطفاً اتصال اینترنت را بررسی و دوباره تلاش کن.',
        );
        emit(err);
        return err;
      }
    }

    // Phase 3: Fast on-device unpacking from the single downloaded `.polpack` buffer
    emit(LevelPackProgress(
      courseId: lang,
      levelCode: level,
      phase: PackDownloadPhase.unpacking,
      downloadedBytes: totalPackBytes,
      totalPackBytes: totalPackBytes,
      resumedFromBytes: resumedFrom,
      unpackedClips: alreadyUnpacked,
      totalClips: totalExpectedClips,
    ));

    final packBytes = await cache.readPartialPackBytes(packId);
    final header = packBytes != null ? PolPackCodec.parseHeader(packBytes) : null;
    if (packBytes == null || header == null) {
      await cache.clearPartialPack(packId);
      final err = LevelPackProgress(
        courseId: lang,
        levelCode: level,
        phase: PackDownloadPhase.error,
        unpackedClips: alreadyUnpacked,
        totalClips: totalExpectedClips,
        errorMessageFa: 'فایل بسته صوتی ناقص بود. لطفاً دوباره دانلود کن.',
      );
      emit(err);
      return err;
    }

    final targetTotalClips = math.max(totalExpectedClips, header.entries.length);
    var unpackedCount = alreadyUnpacked;
    const unpackBatchSize = 40;
    final batch = <String, Uint8List>{};

    for (final entry in header.entries) {
      if (existingKeys.contains(entry.key)) {
        continue;
      }
      final slice = PolPackCodec.sliceEntry(packBytes, header, entry);
      if (slice != null && slice.isNotEmpty) {
        batch[entry.key] = slice;
        existingKeys.add(entry.key);
        unpackedCount++;
      }
      if (batch.length >= unpackBatchSize) {
        await cache.writeBatch(lang, Map<String, Uint8List>.from(batch));
        batch.clear();
        emit(LevelPackProgress(
          courseId: lang,
          levelCode: level,
          phase: PackDownloadPhase.unpacking,
          downloadedBytes: totalPackBytes,
          totalPackBytes: totalPackBytes,
          resumedFromBytes: resumedFrom,
          unpackedClips: math.min(unpackedCount, targetTotalClips),
          totalClips: targetTotalClips,
        ));
      }
    }
    if (batch.isNotEmpty) {
      await cache.writeBatch(lang, batch);
      batch.clear();
    }

    // Clean up temporary partial download buffer now that all clips are unpacked!
    await cache.clearPartialPack(packId);

    final complete = LevelPackProgress(
      courseId: lang,
      levelCode: level,
      phase: PackDownloadPhase.complete,
      downloadedBytes: totalPackBytes,
      totalPackBytes: totalPackBytes,
      resumedFromBytes: resumedFrom,
      unpackedClips: targetTotalClips,
      totalClips: targetTotalClips,
    );
    emit(complete);
    return complete;
  }
}
