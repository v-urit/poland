import 'dart:convert';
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
  paused,
  complete,
  error,
}

/// Cooperative cancellation handle for cleanly pausing or switching level downloads
/// without losing any already-saved bytes or unpacked bundles.
class PackDownloadCancelToken {
  bool _cancelled = false;
  bool get isCancelled => _cancelled;

  void cancel() {
    _cancelled = true;
  }
}

/// Descriptor for one `.polpack` archive file belonging to a CEFR level
/// (e.g. `a1.polpack`, `lesson_extra_a1.polpack`, `vocab_a1_p01.polpack`).
class PackBundleRef {
  final String file;
  final String kind;
  final int bytes;
  final int clipCount;
  final String sha256;

  const PackBundleRef({
    required this.file,
    this.kind = 'core',
    this.bytes = 0,
    this.clipCount = 0,
    this.sha256 = '',
  });

  factory PackBundleRef.fromJson(Map<String, dynamic> json) => PackBundleRef(
        file: (json['file'] as String? ?? '').trim(),
        kind: (json['kind'] as String? ?? 'core').trim(),
        bytes: (json['bytes'] as num?)?.toInt() ?? 0,
        clipCount: (json['clipCount'] as num?)?.toInt() ?? 0,
        sha256: (json['sha256'] as String? ?? '').trim(),
      );
}

/// Complete manifest of all `.polpack` bundles that make up a single CEFR level.
class LevelPackManifest {
  final String courseId;
  final String levelCode;
  final List<PackBundleRef> bundles;
  final int totalBytes;
  final int totalClips;

  const LevelPackManifest({
    required this.courseId,
    required this.levelCode,
    required this.bundles,
    required this.totalBytes,
    required this.totalClips,
  });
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
  final int completedBundles;
  final int totalBundles;
  final int imageCount;
  final int savedImages;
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
    this.completedBundles = 0,
    this.totalBundles = 0,
    this.imageCount = 0,
    this.savedImages = 0,
    this.errorMessageFa,
  });

  String get packId => '${courseId.toLowerCase()}:${levelCode.toLowerCase()}';

  bool get isActive =>
      phase == PackDownloadPhase.scanning ||
      phase == PackDownloadPhase.resuming ||
      phase == PackDownloadPhase.downloading ||
      phase == PackDownloadPhase.unpacking;

  bool get isPaused => phase == PackDownloadPhase.paused;
  bool get isComplete => phase == PackDownloadPhase.complete;
  bool get hasError => phase == PackDownloadPhase.error;
  bool get wasResumed => resumedFromBytes > 0;
  bool get canResume => hasError || isPaused;

  /// Smooth monotonic progress in [0.0, 1.0].
  double get progress {
    if (imageCount > 0) return (savedImages / imageCount).clamp(0.0, 1.0);
    switch (phase) {
      case PackDownloadPhase.complete:
        return 1.0;
      case PackDownloadPhase.unpacking:
        if (totalPackBytes > 0 && totalBundles > 1) {
          final byteRatio = (downloadedBytes / totalPackBytes).clamp(0.0, 1.0);
          return (0.94 * byteRatio).clamp(0.0, 0.99);
        }
        final unpackRatio =
            totalClips > 0 ? (unpackedClips / totalClips).clamp(0.0, 1.0) : 1.0;
        return (0.88 + 0.12 * unpackRatio).clamp(0.0, 1.0);
      case PackDownloadPhase.downloading:
      case PackDownloadPhase.resuming:
      case PackDownloadPhase.paused:
      case PackDownloadPhase.error:
        if (totalPackBytes > 0) {
          final ceiling = totalBundles > 1 ? 0.96 : 0.88;
          return (ceiling * (downloadedBytes / totalPackBytes)).clamp(0.0, ceiling);
        }
        return totalClips > 0 ? (unpackedClips / totalClips).clamp(0.0, 1.0) : 0.0;
      case PackDownloadPhase.scanning:
        if (totalPackBytes > 0 && downloadedBytes > 0) {
          return (0.92 * (downloadedBytes / totalPackBytes)).clamp(0.0, 0.92);
        }
        return 0.03;
      case PackDownloadPhase.idle:
        return 0.0;
    }
  }

  int get percent => (progress * 100).round().clamp(0, 100);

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

/// Bulletproof multi-bundle resumable CEFR level `.polpack` downloader & on-device unpacker.
///
/// Architecture guarantees:
/// 1. **Full CEFR Level Coverage**: Reads `audio/<lang>/packs/index.json` to download ALL
///    bundles for the selected level (`a1.polpack`, `lesson_extra_a1.polpack`,
///    `vocab_a1_p01.polpack`..`pNN.polpack`), never piece-by-piece per lesson.
/// 2. **Zero Lost Progress on Disconnect / Refresh / Retry**:
///    - Completed sub-packs are recorded persistently (`markCompletedPack`) and skipped with
///      0 HTTP requests on resume.
///    - Interrupted sub-packs persist 256 KB checkpoints and resume from the exact byte offset
///      via HTTP `Range` (`206 Partial Content`) with `ETag`, `Content-Length`, and
///      `Content-Range` validation.
/// 3. **Self-Healing & Resilient**:
///    - Transient chunk glitches automatically retry with exponential backoff before pausing.
///    - `416 Range Not Satisfiable`, `ETag` change, or corrupt partial header automatically
///      clears ONLY that broken partial and recovers cleanly on the next pass.
///    - Cooperative `PackDownloadCancelToken` allows instant Pause or level switch without
///      corrupting checkpoints.
/// 4. **Unlimited Storage**: Never evicts previously downloaded levels.
class ResumableAudioPackDownloader {
  static const int defaultChunkSizeBytes = 256 * 1024; // 256 KB per resumable checkpoint

  final AudioCacheStorage cache;
  final http.Client httpClient;
  final int chunkSizeBytes;
  final int maxChunkRetries;
  final Duration retryBaseDelay;

  final Map<String, Map<String, LevelPackManifest>> _manifestCache = {};

  ResumableAudioPackDownloader({
    required this.cache,
    required this.httpClient,
    this.chunkSizeBytes = defaultChunkSizeBytes,
    this.maxChunkRetries = 2,
    this.retryBaseDelay = const Duration(milliseconds: 450),
  });

  static String bundlePackId(String courseId, String levelCode, String fileName) =>
      '${courseId.trim().toLowerCase()}:${levelCode.trim().toLowerCase()}:${fileName.trim().toLowerCase()}';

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

  /// Fetches and parses `audio/<lang>/packs/index.json` to discover all `.polpack`
  /// bundles belonging to `(courseId, levelCode)`. Falls back to `[<levelCode>.polpack]`
  /// if the server manifest is unavailable or uses v1 schema.
  Future<LevelPackManifest> fetchLevelManifest({
    required String baseUrl,
    required String courseId,
    required String levelCode,
    bool forceRefresh = false,
  }) async {
    final lang = courseId.trim().toLowerCase();
    final level = levelCode.trim().toLowerCase();
    final cacheKey = '$baseUrl|$lang';

    if (!forceRefresh) {
      final cachedLang = _manifestCache[cacheKey];
      if (cachedLang != null && cachedLang.containsKey(level)) {
        return cachedLang[level]!;
      }
    }

    try {
      final indexUri = Uri.parse('${baseUrl}audio/$lang/packs/index.json');
      final res = await httpClient.get(indexUri).timeout(const Duration(seconds: 12));
      if (res.statusCode == 200 && res.bodyBytes.isNotEmpty) {
        final decoded = jsonDecode(utf8.decode(res.bodyBytes));
        if (decoded is Map<String, dynamic>) {
          final levelsRaw = decoded['levels'];
          if (levelsRaw is Map<String, dynamic>) {
            final parsedLang = <String, LevelPackManifest>{};
            for (final entry in levelsRaw.entries) {
              final lvlKey = entry.key.trim().toLowerCase();
              final lvlObj = entry.value;
              if (lvlObj is! Map<String, dynamic>) continue;

              final bundles = <PackBundleRef>[];
              final filesList = lvlObj['files'];
              if (filesList is List && filesList.isNotEmpty) {
                for (final item in filesList) {
                  if (item is Map<String, dynamic>) {
                    final ref = PackBundleRef.fromJson(item);
                    if (ref.file.isNotEmpty) bundles.add(ref);
                  }
                }
              }
              if (bundles.isEmpty) {
                final fallbackFile = (lvlObj['file'] as String? ?? '$lvlKey.polpack').trim();
                bundles.add(
                  PackBundleRef(
                    file: fallbackFile,
                    kind: 'core',
                    bytes: (lvlObj['totalBytes'] as num?)?.toInt() ?? 0,
                    clipCount: (lvlObj['clipCount'] as num?)?.toInt() ?? 0,
                    sha256: (lvlObj['sha256'] as String? ?? '').trim(),
                  ),
                );
              }
              final sumBytes = bundles.fold<int>(0, (s, b) => s + b.bytes);
              final sumClips = bundles.fold<int>(0, (s, b) => s + b.clipCount);
              parsedLang[lvlKey] = LevelPackManifest(
                courseId: lang,
                levelCode: lvlKey,
                bundles: bundles,
                totalBytes: math.max(
                  sumBytes,
                  (lvlObj['totalLevelBytes'] as num?)?.toInt() ?? 0,
                ),
                totalClips: math.max(
                  sumClips,
                  (lvlObj['totalLevelClips'] as num?)?.toInt() ?? 0,
                ),
              );
            }
            if (parsedLang.isNotEmpty) {
              _manifestCache[cacheKey] = parsedLang;
              if (parsedLang.containsKey(level)) {
                return parsedLang[level]!;
              }
            }
          }
        }
      }
    } catch (_) {
      // Fall back cleanly to single-bundle manifest
    }

    return LevelPackManifest(
      courseId: lang,
      levelCode: level,
      bundles: [PackBundleRef(file: '$level.polpack')],
      totalBytes: 0,
      totalClips: 0,
    );
  }

  /// Quickly inspects local storage against [manifest] without downloading anything.
  /// Returns `complete` if all bundles are already unpacked, `paused` if partial
  /// progress is saved on device, or `idle` if nothing has been downloaded yet.
  Future<LevelPackProgress> inspectLocalLevelStatus({
    required LevelPackManifest manifest,
  }) async {
    final lang = manifest.courseId;
    final level = manifest.levelCode;
    final existingKeys = await cache.listCachedKeys(lang);
    final hasAnyClips = existingKeys.isNotEmpty;

    var completedBundles = 0;
    var downloadedBytes = 0;
    var unpackedClips = 0;
    var hasPartial = false;

    for (final b in manifest.bundles) {
      final pid = bundlePackId(lang, level, b.file);
      final done = hasAnyClips &&
          await cache.hasCompletedPack(
            pid,
            expectedSignature: b.sha256.isNotEmpty ? b.sha256 : null,
          );
      if (done) {
        completedBundles++;
        downloadedBytes += b.bytes;
        unpackedClips += b.clipCount;
      } else {
        final partial = await cache.getPartialPackMeta(pid);
        if (partial != null && partial.downloadedBytes > 0) {
          hasPartial = true;
          downloadedBytes += math.min(
            partial.downloadedBytes,
            b.bytes > 0 ? b.bytes : partial.totalBytes,
          );
        }
      }
    }

    if (manifest.bundles.isNotEmpty && completedBundles == manifest.bundles.length) {
      return LevelPackProgress(
        courseId: lang,
        levelCode: level,
        phase: PackDownloadPhase.complete,
        downloadedBytes: manifest.totalBytes,
        totalPackBytes: manifest.totalBytes,
        unpackedClips: manifest.totalClips,
        totalClips: manifest.totalClips,
        completedBundles: completedBundles,
        totalBundles: manifest.bundles.length,
      );
    }

    if (completedBundles > 0 || hasPartial) {
      return LevelPackProgress(
        courseId: lang,
        levelCode: level,
        phase: PackDownloadPhase.paused,
        downloadedBytes: downloadedBytes,
        totalPackBytes: manifest.totalBytes,
        resumedFromBytes: downloadedBytes,
        unpackedClips: unpackedClips,
        totalClips: manifest.totalClips,
        completedBundles: completedBundles,
        totalBundles: manifest.bundles.length,
      );
    }

    return LevelPackProgress(
      courseId: lang,
      levelCode: level,
      phase: PackDownloadPhase.idle,
      downloadedBytes: 0,
      totalPackBytes: manifest.totalBytes,
      unpackedClips: 0,
      totalClips: manifest.totalClips,
      completedBundles: 0,
      totalBundles: manifest.bundles.length,
    );
  }

  /// Downloads ALL `.polpack` bundles belonging to an entire CEFR level (`A1`..`C2`),
  /// resuming seamlessly across disconnects, retries, refreshes, and pauses.
  Future<LevelPackProgress> downloadLevelBundles({
    required String baseUrl,
    required String courseId,
    required String levelCode,
    required void Function(LevelPackProgress progress) onProgress,
    LevelPackManifest? overrideManifest,
    PackDownloadCancelToken? cancelToken,
  }) async {
    final lang = courseId.trim().toLowerCase();
    final level = levelCode.trim().toLowerCase();

    void emit(LevelPackProgress state) => onProgress(state);

    emit(LevelPackProgress(
      courseId: lang,
      levelCode: level,
      phase: PackDownloadPhase.scanning,
    ));

    final manifest = overrideManifest ??
        await fetchLevelManifest(
          baseUrl: baseUrl,
          courseId: lang,
          levelCode: level,
        );

    final bundles = manifest.bundles;
    if (bundles.isEmpty) {
      final done = LevelPackProgress(
        courseId: lang,
        levelCode: level,
        phase: PackDownloadPhase.complete,
      );
      emit(done);
      return done;
    }

    final existingKeys = await cache.listCachedKeys(lang);
    final hasAnyClipsInLang = existingKeys.isNotEmpty;

    // 1. Scan completed sub-packs & saved partial byte checkpoints across the whole level
    final bundleCompleted = List<bool>.filled(bundles.length, false);
    final bundleTotalBytes = List<int>.generate(bundles.length, (i) => bundles[i].bytes);
    final bundleSavedBytes = List<int>.filled(bundles.length, 0);

    var completedBundles = 0;
    var unpackedClips = 0;
    var initialSavedBytes = 0;

    for (var i = 0; i < bundles.length; i++) {
      final b = bundles[i];
      final pid = bundlePackId(lang, level, b.file);
      final markedDone = hasAnyClipsInLang &&
          await cache.hasCompletedPack(
            pid,
            expectedSignature: b.sha256.isNotEmpty ? b.sha256 : null,
          );
      if (markedDone) {
        bundleCompleted[i] = true;
        completedBundles++;
        unpackedClips += b.clipCount;
        bundleSavedBytes[i] = b.bytes;
        initialSavedBytes += b.bytes;
        await cache.clearPartialPack(pid);
      } else {
        final partial = await cache.getPartialPackMeta(pid);
        if (partial != null && partial.downloadedBytes > 0) {
          if (bundleTotalBytes[i] <= 0 && partial.totalBytes > 0) {
            bundleTotalBytes[i] = partial.totalBytes;
          }
          final capped = bundleTotalBytes[i] > 0
              ? math.min(partial.downloadedBytes, bundleTotalBytes[i])
              : partial.downloadedBytes;
          bundleSavedBytes[i] = capped;
          initialSavedBytes += capped;
        }
      }
    }

    int sumTotalBytes() => bundleTotalBytes.fold<int>(0, (s, v) => s + v);
    int sumDownloadedBytes() => bundleSavedBytes.fold<int>(0, (s, v) => s + v);
    final totalClipsTarget = manifest.totalClips;

    if (completedBundles == bundles.length) {
      final totalB = sumTotalBytes();
      final done = LevelPackProgress(
        courseId: lang,
        levelCode: level,
        phase: PackDownloadPhase.complete,
        downloadedBytes: totalB,
        totalPackBytes: totalB,
        unpackedClips: totalClipsTarget,
        totalClips: totalClipsTarget,
        completedBundles: completedBundles,
        totalBundles: bundles.length,
      );
      emit(done);
      return done;
    }

    final resumedFrom = initialSavedBytes;
    if (resumedFrom > 0) {
      emit(LevelPackProgress(
        courseId: lang,
        levelCode: level,
        phase: PackDownloadPhase.resuming,
        downloadedBytes: resumedFrom,
        totalPackBytes: sumTotalBytes(),
        resumedFromBytes: resumedFrom,
        unpackedClips: unpackedClips,
        totalClips: totalClipsTarget,
        completedBundles: completedBundles,
        totalBundles: bundles.length,
      ));
    }

    // 2. Process each remaining bundle sequentially with exact byte-level resume
    for (var i = 0; i < bundles.length; i++) {
      if (bundleCompleted[i]) continue;
      if (cancelToken?.isCancelled == true) {
        final paused = LevelPackProgress(
          courseId: lang,
          levelCode: level,
          phase: PackDownloadPhase.paused,
          downloadedBytes: sumDownloadedBytes(),
          totalPackBytes: sumTotalBytes(),
          resumedFromBytes: resumedFrom,
          unpackedClips: unpackedClips,
          totalClips: totalClipsTarget,
          completedBundles: completedBundles,
          totalBundles: bundles.length,
        );
        emit(paused);
        return paused;
      }

      final bundle = bundles[i];
      final pid = bundlePackId(lang, level, bundle.file);
      final packUri = Uri.parse('${baseUrl}audio/$lang/packs/${bundle.file}');

      // Allow at most 1 automatic self-heal retry if a partial turns out corrupted on unpack
      var unpackAttempts = 0;
      while (true) {
        unpackAttempts++;
        final savedPartial = await cache.getPartialPackMeta(pid);
        var serverTotal = bundleTotalBytes[i] > 0
            ? bundleTotalBytes[i]
            : (savedPartial?.totalBytes ?? 0);
        var serverEtag = savedPartial?.etag ?? '';

        // HEAD probe with transient retries to validate live file size + ETag
        final headResult = await _headWithRetry(packUri, cancelToken: cancelToken);
        if (cancelToken?.isCancelled == true) {
          final paused = LevelPackProgress(
            courseId: lang,
            levelCode: level,
            phase: PackDownloadPhase.paused,
            downloadedBytes: sumDownloadedBytes(),
            totalPackBytes: sumTotalBytes(),
            resumedFromBytes: resumedFrom,
            unpackedClips: unpackedClips,
            totalClips: totalClipsTarget,
            completedBundles: completedBundles,
            totalBundles: bundles.length,
          );
          emit(paused);
          return paused;
        }
        if (headResult == null) {
          final err = LevelPackProgress(
            courseId: lang,
            levelCode: level,
            phase: PackDownloadPhase.error,
            downloadedBytes: sumDownloadedBytes(),
            totalPackBytes: sumTotalBytes(),
            resumedFromBytes: resumedFrom,
            unpackedClips: unpackedClips,
            totalClips: totalClipsTarget,
            completedBundles: completedBundles,
            totalBundles: bundles.length,
            errorMessageFa: sumDownloadedBytes() > 0
                ? 'اتصال اینترنت قطع شد؛ پیشرفت تا این لحظه ذخیره شده و با زدن ادامه دانلود از همین نقطه ادامه می‌یابد.'
                : 'اتصال به سرور برقرار نشد. پس از وصل شدن اینترنت دوباره تلاش کن.',
          );
          emit(err);
          return err;
        }
        if (headResult.statusCode == 404) {
          final err = LevelPackProgress(
            courseId: lang,
            levelCode: level,
            phase: PackDownloadPhase.error,
            downloadedBytes: sumDownloadedBytes(),
            totalPackBytes: sumTotalBytes(),
            resumedFromBytes: resumedFrom,
            unpackedClips: unpackedClips,
            totalClips: totalClipsTarget,
            completedBundles: completedBundles,
            totalBundles: bundles.length,
            errorMessageFa: 'بسته صوتی این سطح روی سرور پیدا نشد.',
          );
          emit(err);
          return err;
        }
        if (headResult.statusCode == 200) {
          final cl = int.tryParse(headResult.headers['content-length'] ?? '');
          if (cl != null && cl > 0) {
            serverTotal = cl;
            bundleTotalBytes[i] = cl;
          }
          final hdrEtag = headResult.headers['etag'] ?? '';
          if (hdrEtag.isNotEmpty) serverEtag = hdrEtag;
        }

        if (serverTotal <= 0) {
          final err = LevelPackProgress(
            courseId: lang,
            levelCode: level,
            phase: PackDownloadPhase.error,
            downloadedBytes: sumDownloadedBytes(),
            totalPackBytes: sumTotalBytes(),
            resumedFromBytes: resumedFrom,
            unpackedClips: unpackedClips,
            totalClips: totalClipsTarget,
            completedBundles: completedBundles,
            totalBundles: bundles.length,
            errorMessageFa: 'حجم بسته صوتی نامعتبر است.',
          );
          emit(err);
          return err;
        }

        var offset = 0;
        var chunkIndex = 0;
        final partialValid = savedPartial != null &&
            savedPartial.downloadedBytes > 0 &&
            savedPartial.downloadedBytes <= serverTotal &&
            (savedPartial.totalBytes == 0 || savedPartial.totalBytes == serverTotal) &&
            (savedPartial.etag.isEmpty || serverEtag.isEmpty || savedPartial.etag == serverEtag);

        if (partialValid) {
          offset = savedPartial.downloadedBytes;
          chunkIndex = savedPartial.chunkCount;
          bundleSavedBytes[i] = offset;
        } else {
          if (savedPartial != null) {
            await cache.clearPartialPack(pid);
          }
          bundleSavedBytes[i] = 0;
        }

        emit(LevelPackProgress(
          courseId: lang,
          levelCode: level,
          phase: resumedFrom > 0 ? PackDownloadPhase.resuming : PackDownloadPhase.downloading,
          downloadedBytes: sumDownloadedBytes(),
          totalPackBytes: sumTotalBytes(),
          resumedFromBytes: resumedFrom,
          unpackedClips: unpackedClips,
          totalClips: totalClipsTarget,
          completedBundles: completedBundles,
          totalBundles: bundles.length,
        ));

        // Chunked HTTP Range (206) download loop with per-chunk retry & 416 self-heal
        var rangeResetUsed = false;
        while (offset < serverTotal) {
          if (cancelToken?.isCancelled == true) {
            final paused = LevelPackProgress(
              courseId: lang,
              levelCode: level,
              phase: PackDownloadPhase.paused,
              downloadedBytes: sumDownloadedBytes(),
              totalPackBytes: sumTotalBytes(),
              resumedFromBytes: resumedFrom,
              unpackedClips: unpackedClips,
              totalClips: totalClipsTarget,
              completedBundles: completedBundles,
              totalBundles: bundles.length,
            );
            emit(paused);
            return paused;
          }

          final end = math.min(offset + chunkSizeBytes - 1, serverTotal - 1);
          final res = await _getRangeWithRetry(
            packUri,
            start: offset,
            end: end,
            cancelToken: cancelToken,
          );

          if (res == null) {
            if (cancelToken?.isCancelled == true) {
              final paused = LevelPackProgress(
                courseId: lang,
                levelCode: level,
                phase: PackDownloadPhase.paused,
                downloadedBytes: sumDownloadedBytes(),
                totalPackBytes: sumTotalBytes(),
                resumedFromBytes: resumedFrom,
                unpackedClips: unpackedClips,
                totalClips: totalClipsTarget,
                completedBundles: completedBundles,
                totalBundles: bundles.length,
              );
              emit(paused);
              return paused;
            }
            final savedNow = sumDownloadedBytes();
            final err = LevelPackProgress(
              courseId: lang,
              levelCode: level,
              phase: PackDownloadPhase.error,
              downloadedBytes: savedNow,
              totalPackBytes: sumTotalBytes(),
              resumedFromBytes: resumedFrom,
              unpackedClips: unpackedClips,
              totalClips: totalClipsTarget,
              completedBundles: completedBundles,
              totalBundles: bundles.length,
              errorMessageFa: savedNow > 0
                  ? 'اینترنت قطع شد؛ پیشرفت تا این لحظه ذخیره شده و با ادامه دانلود از همین نقطه ادامه می‌یابد.'
                  : 'خطا در دانلود بسته صوتی. لطفاً اتصال اینترنت را بررسی و دوباره تلاش کن.',
            );
            emit(err);
            return err;
          }

          if (res.statusCode == 206) {
            final chunk = res.bodyBytes;
            // Validate Content-Range start matches requested offset if server sent it
            final contentRange = res.headers['content-range'] ?? '';
            if (contentRange.isNotEmpty) {
              final match = RegExp(r'^bytes\s+(\d+)-(\d+)/(\d+|\*)$').firstMatch(contentRange);
              if (match != null) {
                final rangeStart = int.tryParse(match.group(1) ?? '');
                if (rangeStart != null && rangeStart != offset) {
                  // Offset mismatch from a proxy — reset this bundle cleanly once
                  if (!rangeResetUsed) {
                    rangeResetUsed = true;
                    await cache.clearPartialPack(pid);
                    offset = 0;
                    chunkIndex = 0;
                    bundleSavedBytes[i] = 0;
                    continue;
                  }
                }
              }
            }
            if (chunk.isEmpty) {
              final err = LevelPackProgress(
                courseId: lang,
                levelCode: level,
                phase: PackDownloadPhase.error,
                downloadedBytes: sumDownloadedBytes(),
                totalPackBytes: sumTotalBytes(),
                resumedFromBytes: resumedFrom,
                unpackedClips: unpackedClips,
                totalClips: totalClipsTarget,
                completedBundles: completedBundles,
                totalBundles: bundles.length,
                errorMessageFa: 'ارتباط با سرور ناپایدار بود. پیشرفت ذخیره شد؛ دوباره بزن.',
              );
              emit(err);
              return err;
            }
            await cache.appendPartialPackChunk(
              pid,
              chunkIndex: chunkIndex,
              bytes: chunk,
              totalBytes: serverTotal,
              etag: serverEtag,
            );
            offset += chunk.length;
            chunkIndex++;
            bundleSavedBytes[i] = math.min(offset, serverTotal);
            emit(LevelPackProgress(
              courseId: lang,
              levelCode: level,
              phase: resumedFrom > 0 ? PackDownloadPhase.resuming : PackDownloadPhase.downloading,
              downloadedBytes: sumDownloadedBytes(),
              totalPackBytes: sumTotalBytes(),
              resumedFromBytes: resumedFrom,
              unpackedClips: unpackedClips,
              totalClips: totalClipsTarget,
              completedBundles: completedBundles,
              totalBundles: bundles.length,
            ));
          } else if (res.statusCode == 200) {
            // Proxy returned full payload instead of 206 — persist cleanly in one shot
            final fullBytes = res.bodyBytes;
            await cache.clearPartialPack(pid);
            await cache.appendPartialPackChunk(
              pid,
              chunkIndex: 0,
              bytes: fullBytes,
              totalBytes: fullBytes.length,
              etag: serverEtag,
            );
            offset = fullBytes.length;
            serverTotal = fullBytes.length;
            bundleTotalBytes[i] = fullBytes.length;
            bundleSavedBytes[i] = fullBytes.length;
            emit(LevelPackProgress(
              courseId: lang,
              levelCode: level,
              phase: PackDownloadPhase.downloading,
              downloadedBytes: sumDownloadedBytes(),
              totalPackBytes: sumTotalBytes(),
              resumedFromBytes: resumedFrom,
              unpackedClips: unpackedClips,
              totalClips: totalClipsTarget,
              completedBundles: completedBundles,
              totalBundles: bundles.length,
            ));
            break;
          } else if (res.statusCode == 416 && !rangeResetUsed) {
            // Range Not Satisfiable — self-heal by wiping ONLY this bundle's stale partial
            rangeResetUsed = true;
            await cache.clearPartialPack(pid);
            offset = 0;
            chunkIndex = 0;
            bundleSavedBytes[i] = 0;
          } else {
            final err = LevelPackProgress(
              courseId: lang,
              levelCode: level,
              phase: PackDownloadPhase.error,
              downloadedBytes: sumDownloadedBytes(),
              totalPackBytes: sumTotalBytes(),
              resumedFromBytes: resumedFrom,
              unpackedClips: unpackedClips,
              totalClips: totalClipsTarget,
              completedBundles: completedBundles,
              totalBundles: bundles.length,
              errorMessageFa: 'پاسخ سرور نامعتبر بود (HTTP ${res.statusCode}). دوباره تلاش کن.',
            );
            emit(err);
            return err;
          }
        }

        // Unpack this finished bundle immediately on-device!
        emit(LevelPackProgress(
          courseId: lang,
          levelCode: level,
          phase: PackDownloadPhase.unpacking,
          downloadedBytes: sumDownloadedBytes(),
          totalPackBytes: sumTotalBytes(),
          resumedFromBytes: resumedFrom,
          unpackedClips: unpackedClips,
          totalClips: totalClipsTarget,
          completedBundles: completedBundles,
          totalBundles: bundles.length,
        ));

        final packBytes = await cache.readPartialPackBytes(pid);
        final header = (packBytes != null && packBytes.length == serverTotal)
            ? PolPackCodec.parseHeader(packBytes)
            : (packBytes != null ? PolPackCodec.parseHeader(packBytes) : null);

        if (packBytes == null || header == null) {
          // Self-heal corrupt partial once by clearing ONLY this bundle and redownloading
          await cache.clearPartialPack(pid);
          bundleSavedBytes[i] = 0;
          if (unpackAttempts < 2) {
            continue;
          }
          final err = LevelPackProgress(
            courseId: lang,
            levelCode: level,
            phase: PackDownloadPhase.error,
            downloadedBytes: sumDownloadedBytes(),
            totalPackBytes: sumTotalBytes(),
            resumedFromBytes: resumedFrom,
            unpackedClips: unpackedClips,
            totalClips: totalClipsTarget,
            completedBundles: completedBundles,
            totalBundles: bundles.length,
            errorMessageFa: 'بخشی از فایل صوتی ناقص بود و پاک‌سازی شد؛ دوباره ادامه دانلود را بزن.',
          );
          emit(err);
          return err;
        }

        const unpackBatchSize = 50;
        final batch = <String, Uint8List>{};
        for (final entry in header.entries) {
          if (existingKeys.contains(entry.key)) {
            unpackedClips++;
            continue;
          }
          final slice = PolPackCodec.sliceEntry(packBytes, header, entry);
          if (slice != null && slice.isNotEmpty) {
            batch[entry.key] = slice;
            existingKeys.add(entry.key);
            unpackedClips++;
          }
          if (batch.length >= unpackBatchSize) {
            await cache.writeBatch(lang, Map<String, Uint8List>.from(batch));
            batch.clear();
          }
        }
        if (batch.isNotEmpty) {
          await cache.writeBatch(lang, batch);
          batch.clear();
        }

        final sig = bundle.sha256.isNotEmpty ? bundle.sha256 : serverEtag;
        await cache.markCompletedPack(pid, signature: sig);
        await cache.clearPartialPack(pid);
        bundleCompleted[i] = true;
        completedBundles++;
        bundleSavedBytes[i] = serverTotal;

        emit(LevelPackProgress(
          courseId: lang,
          levelCode: level,
          phase: completedBundles == bundles.length
              ? PackDownloadPhase.complete
              : (resumedFrom > 0 ? PackDownloadPhase.resuming : PackDownloadPhase.downloading),
          downloadedBytes: sumDownloadedBytes(),
          totalPackBytes: sumTotalBytes(),
          resumedFromBytes: resumedFrom,
          unpackedClips: math.max(unpackedClips, totalClipsTarget > 0 && completedBundles == bundles.length ? totalClipsTarget : unpackedClips),
          totalClips: math.max(totalClipsTarget, unpackedClips),
          completedBundles: completedBundles,
          totalBundles: bundles.length,
        ));
        break;
      }
    }

    final totalB = sumTotalBytes();
    final complete = LevelPackProgress(
      courseId: lang,
      levelCode: level,
      phase: PackDownloadPhase.complete,
      downloadedBytes: totalB,
      totalPackBytes: totalB,
      resumedFromBytes: resumedFrom,
      unpackedClips: math.max(unpackedClips, totalClipsTarget),
      totalClips: math.max(totalClipsTarget, unpackedClips),
      completedBundles: bundles.length,
      totalBundles: bundles.length,
    );
    emit(complete);
    return complete;
  }

  Future<http.Response?> _headWithRetry(
    Uri uri, {
    PackDownloadCancelToken? cancelToken,
  }) async {
    for (var attempt = 0; attempt <= maxChunkRetries; attempt++) {
      if (cancelToken?.isCancelled == true) return null;
      try {
        final res = await httpClient.head(uri).timeout(const Duration(seconds: 12));
        if (res.statusCode == 200 || res.statusCode == 404) return res;
        if (attempt == maxChunkRetries) return res;
      } catch (_) {
        if (attempt == maxChunkRetries) return null;
      }
      if (retryBaseDelay > Duration.zero) {
        await Future<void>.delayed(retryBaseDelay * (1 << attempt));
      }
    }
    return null;
  }

  Future<http.Response?> _getRangeWithRetry(
    Uri uri, {
    required int start,
    required int end,
    PackDownloadCancelToken? cancelToken,
  }) async {
    for (var attempt = 0; attempt <= maxChunkRetries; attempt++) {
      if (cancelToken?.isCancelled == true) return null;
      try {
        final res = await httpClient.get(
          uri,
          headers: {'Range': 'bytes=$start-$end'},
        ).timeout(const Duration(seconds: 20));
        if (res.statusCode == 206 || res.statusCode == 200 || res.statusCode == 416) {
          return res;
        }
        if (attempt == maxChunkRetries) return res;
      } catch (_) {
        if (attempt == maxChunkRetries) return null;
      }
      if (retryBaseDelay > Duration.zero) {
        await Future<void>.delayed(retryBaseDelay * (1 << attempt));
      }
    }
    return null;
  }

  /// Backward-compatible single-bundle download & unpack helper (used by legacy callers
  /// and single-pack unit tests).
  Future<LevelPackProgress> downloadAndUnpack({
    required String baseUrl,
    required String courseId,
    required String levelCode,
    required List<String> expectedClipKeys,
    required void Function(LevelPackProgress progress) onProgress,
    PackDownloadCancelToken? cancelToken,
  }) async {
    final lang = courseId.trim().toLowerCase();
    final level = levelCode.trim().toLowerCase();
    final packId = '$lang:$level';
    final totalExpectedClips = expectedClipKeys.length;

    void emit(LevelPackProgress state) => onProgress(state);

    emit(LevelPackProgress(
      courseId: lang,
      levelCode: level,
      phase: PackDownloadPhase.scanning,
      totalClips: totalExpectedClips,
      totalBundles: 1,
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
        completedBundles: 1,
        totalBundles: 1,
      );
      emit(done);
      return done;
    }

    final savedPartial = await cache.getPartialPackMeta(packId);
    final packUri = Uri.parse('${baseUrl}audio/$lang/packs/$level.polpack');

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
          totalBundles: 1,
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
        totalBundles: 1,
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
        totalBundles: 1,
        errorMessageFa: 'حجم بسته صوتی نامعتبر است.',
      );
      emit(err);
      return err;
    }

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
        totalBundles: 1,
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
        totalBundles: 1,
      ));
    }

    while (offset < totalPackBytes) {
      if (cancelToken?.isCancelled == true) {
        final paused = LevelPackProgress(
          courseId: lang,
          levelCode: level,
          phase: PackDownloadPhase.paused,
          downloadedBytes: offset,
          totalPackBytes: totalPackBytes,
          resumedFromBytes: resumedFrom,
          unpackedClips: alreadyUnpacked,
          totalClips: totalExpectedClips,
          totalBundles: 1,
        );
        emit(paused);
        return paused;
      }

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
            totalBundles: 1,
          ));
        } else if (res.statusCode == 200) {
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
            totalBundles: 1,
          ));
          break;
        } else {
          throw StateError('HTTP ${res.statusCode}');
        }
      } catch (_) {
        final err = LevelPackProgress(
          courseId: lang,
          levelCode: level,
          phase: PackDownloadPhase.error,
          downloadedBytes: offset,
          totalPackBytes: totalPackBytes,
          resumedFromBytes: resumedFrom,
          unpackedClips: alreadyUnpacked,
          totalClips: totalExpectedClips,
          totalBundles: 1,
          errorMessageFa: offset > 0
              ? 'اینترنت قطع شد؛ پیشرفت تا این لحظه ذخیره شده و با تلاش مجدد از ادامه دانلود می‌شود.'
              : 'خطا در دانلود بسته صوتی. لطفاً اتصال اینترنت را بررسی و دوباره تلاش کن.',
        );
        emit(err);
        return err;
      }
    }

    emit(LevelPackProgress(
      courseId: lang,
      levelCode: level,
      phase: PackDownloadPhase.unpacking,
      downloadedBytes: totalPackBytes,
      totalPackBytes: totalPackBytes,
      resumedFromBytes: resumedFrom,
      unpackedClips: alreadyUnpacked,
      totalClips: totalExpectedClips,
      totalBundles: 1,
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
        totalBundles: 1,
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
          totalBundles: 1,
        ));
      }
    }
    if (batch.isNotEmpty) {
      await cache.writeBatch(lang, batch);
      batch.clear();
    }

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
      completedBundles: 1,
      totalBundles: 1,
    );
    emit(complete);
    return complete;
  }
}
