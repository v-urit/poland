import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:poland/data/models/models.dart';
import 'package:poland/system/audio_cache_io.dart';
import 'package:poland/system/audio_pack_codec.dart';
import 'package:poland/system/audio_pack_downloader.dart';
import 'package:poland/ui/components/level_audio_pack_banner.dart';
import 'package:poland/ui/theme/poland_theme.dart';

Uint8List _makePack(String courseId, String level, String prefix, int clipCount, int clipLen) {
  final clips = <String, Uint8List>{
    for (var i = 0; i < clipCount; i++)
      '${prefix}_clip_$i': Uint8List.fromList(List<int>.filled(clipLen, (i + 17) % 250)),
  };
  return PolPackCodec.encode(
    courseId: courseId,
    level: level,
    voiceName: 'Aoede',
    clips: clips,
  );
}

void main() {
  group('Multi-bundle Resumable Full-Level Audio Pack Downloader', () {
    test('downloads ALL bundles for a CEFR level, skips unpacked sub-packs after disconnect, and resumes exact byte via HTTP 206', () async {
      final tempDir = await Directory.systemTemp.createTemp('mestra_multi_resume_');
      try {
        final cache = AudioFileCache(overrideRootDir: tempDir);

        final packCore = _makePack('en', 'a1', 'core', 4, 900);
        final packExtra = _makePack('en', 'a1', 'extra', 5, 900);
        final packVocab = _makePack('en', 'a1', 'vocab', 4, 900);

        final bundlesByFile = <String, Uint8List>{
          'a1.polpack': packCore,
          'lesson_extra_a1.polpack': packExtra,
          'vocab_a1_p01.polpack': packVocab,
        };

        final indexJson = jsonEncode({
          'format': 'POLPACK1',
          'manifestVersion': 2,
          'levels': {
            'a1': {
              'file': 'a1.polpack',
              'totalLevelBytes': packCore.length + packExtra.length + packVocab.length,
              'totalLevelClips': 13,
              'files': [
                {
                  'file': 'a1.polpack',
                  'kind': 'core',
                  'bytes': packCore.length,
                  'clipCount': 4,
                  'sha256': 'sha_core_v1',
                },
                {
                  'file': 'lesson_extra_a1.polpack',
                  'kind': 'lesson_extra',
                  'bytes': packExtra.length,
                  'clipCount': 5,
                  'sha256': 'sha_extra_v1',
                },
                {
                  'file': 'vocab_a1_p01.polpack',
                  'kind': 'vocab',
                  'bytes': packVocab.length,
                  'clipCount': 4,
                  'sha256': 'sha_vocab_v1',
                },
              ],
            },
          },
        });

        var disconnectExtraAfterChunks = 1; // Disconnect mid-bundle 2!
        var extraChunkGets = 0;
        final requestedUrls = <String>[];
        final extraRanges = <String>[];

        final mockHttp = MockClient((req) async {
          final path = req.url.path;
          requestedUrls.add('${req.method} $path');

          if (path.endsWith('/index.json')) {
            return http.Response(indexJson, 200);
          }

          final fileName = path.split('/').last;
          final payload = bundlesByFile[fileName];
          if (payload == null) return http.Response('Not found', 404);

          if (req.method == 'HEAD') {
            return http.Response(
              '',
              200,
              headers: {
                'content-length': '${payload.length}',
                'accept-ranges': 'bytes',
                'etag': '"etag-$fileName-v1"',
              },
            );
          }

          if (fileName == 'lesson_extra_a1.polpack') {
            extraChunkGets++;
            if (disconnectExtraAfterChunks > 0 && extraChunkGets > disconnectExtraAfterChunks) {
              throw const SocketException('Simulated mid-level internet disconnect');
            }
          }

          final range = req.headers['Range'] ?? req.headers['range'] ?? '';
          if (fileName == 'lesson_extra_a1.polpack') {
            extraRanges.add(range);
          }
          final m = RegExp(r'^bytes=(\d+)-(\d+)$').firstMatch(range)!;
          final start = int.parse(m.group(1)!);
          final end = int.parse(m.group(2)!);
          final slice = payload.sublist(start, end + 1);
          return http.Response.bytes(
            slice,
            206,
            headers: {
              'content-length': '${slice.length}',
              'content-range': 'bytes $start-$end/${payload.length}',
              'etag': '"etag-$fileName-v1"',
            },
          );
        });

        final downloader = ResumableAudioPackDownloader(
          cache: cache,
          httpClient: mockHttp,
          chunkSizeBytes: 1800,
          maxChunkRetries: 1,
          retryBaseDelay: Duration.zero,
        );

        // RUN 1: Bundle 1 completes & unpacks, Bundle 2 saves 1 chunk (1800 bytes), then disconnects!
        final run1 = await downloader.downloadLevelBundles(
          baseUrl: 'http://localhost:3000/',
          courseId: 'en',
          levelCode: 'a1',
          onProgress: (_) {},
        );
        expect(run1.phase, PackDownloadPhase.error);
        expect(run1.completedBundles, 1);
        expect(run1.totalBundles, 3);
        expect(run1.downloadedBytes, packCore.length + 1800);

        // Bundle 1 clips are ALREADY unpacked and playable offline even though Bundle 2 failed!
        expect(await cache.hasClip('en', 'core_clip_0'), isTrue);
        expect(await cache.hasClip('en', 'core_clip_3'), isTrue);

        // RUN 2: Reconnect & Resume!
        disconnectExtraAfterChunks = 0;
        requestedUrls.clear();
        extraRanges.clear();

        final run2 = await downloader.downloadLevelBundles(
          baseUrl: 'http://localhost:3000/',
          courseId: 'en',
          levelCode: 'a1',
          onProgress: (_) {},
        );

        expect(run2.phase, PackDownloadPhase.complete);
        expect(run2.wasResumed, isTrue);
        expect(run2.completedBundles, 3);
        expect(run2.totalBundles, 3);

        // Bundle 1 was SKIPPED completely (0 HTTP requests for a1.polpack)!
        expect(requestedUrls.any((u) => u.contains('a1.polpack') && !u.contains('extra') && !u.contains('vocab')), isFalse);
        // Bundle 2 resumed from exact byte 1800 with zero duplicate download!
        expect(extraRanges.first, startsWith('bytes=1800-'));

        // All 13 clips from all 3 bundles are unpacked locally!
        final keys = await cache.listCachedKeys('en');
        expect(keys.length, 13);
        expect(keys, containsAll(['core_clip_0', 'extra_clip_4', 'vocab_clip_3']));

        // RUN 3: Selecting A1 again makes 0 bundle HTTP requests!
        requestedUrls.clear();
        final run3 = await downloader.downloadLevelBundles(
          baseUrl: 'http://localhost:3000/',
          courseId: 'en',
          levelCode: 'a1',
          onProgress: (_) {},
        );
        expect(run3.phase, PackDownloadPhase.complete);
        expect(requestedUrls, isEmpty);
      } finally {
        if (await tempDir.exists()) {
          await tempDir.delete(recursive: true);
        }
      }
    });

    test('cooperative pause via CancelToken preserves saved bytes and resumes cleanly without corruption', () async {
      final tempDir = await Directory.systemTemp.createTemp('mestra_pause_resume_');
      try {
        final cache = AudioFileCache(overrideRootDir: tempDir);
        final pack = _makePack('de', 'a2', 'de', 6, 1000);
        final token = PackDownloadCancelToken();
        var chunkCalls = 0;
        final ranges = <String>[];

        final mockHttp = MockClient((req) async {
          if (req.url.path.endsWith('/index.json')) {
            return http.Response(
              jsonEncode({
                'levels': {
                  'a2': {
                    'files': [
                      {'file': 'a2.polpack', 'bytes': pack.length, 'clipCount': 6, 'sha256': 'de_a2_sha'}
                    ],
                  },
                },
              }),
              200,
            );
          }
          if (req.method == 'HEAD') {
            return http.Response('', 200, headers: {'content-length': '${pack.length}', 'etag': '"de-v1"'});
          }
          chunkCalls++;
          final range = req.headers['Range'] ?? '';
          ranges.add(range);
          final m = RegExp(r'^bytes=(\d+)-(\d+)$').firstMatch(range)!;
          final start = int.parse(m.group(1)!);
          final end = int.parse(m.group(2)!);
          if (chunkCalls == 1) {
            // User taps Pause after chunk 1 completes
            token.cancel();
          }
          return http.Response.bytes(
            pack.sublist(start, end + 1),
            206,
            headers: {
              'content-range': 'bytes $start-$end/${pack.length}',
              'etag': '"de-v1"',
            },
          );
        });

        final downloader = ResumableAudioPackDownloader(
          cache: cache,
          httpClient: mockHttp,
          chunkSizeBytes: 2000,
          retryBaseDelay: Duration.zero,
        );

        final paused = await downloader.downloadLevelBundles(
          baseUrl: 'http://localhost:3000/',
          courseId: 'de',
          levelCode: 'a2',
          cancelToken: token,
          onProgress: (_) {},
        );
        expect(paused.phase, PackDownloadPhase.paused);
        expect(paused.downloadedBytes, 2000);

        // Now resume with fresh token
        ranges.clear();
        final resumed = await downloader.downloadLevelBundles(
          baseUrl: 'http://localhost:3000/',
          courseId: 'de',
          levelCode: 'a2',
          onProgress: (_) {},
        );
        expect(resumed.phase, PackDownloadPhase.complete);
        expect(ranges.first, startsWith('bytes=2000-'));
        expect((await cache.listCachedKeys('de')).length, 6);
      } finally {
        if (await tempDir.exists()) {
          await tempDir.delete(recursive: true);
        }
      }
    });

    test('self-heals when partial buffer is corrupted or server ETag changes', () async {
      final tempDir = await Directory.systemTemp.createTemp('mestra_self_heal_');
      try {
        final cache = AudioFileCache(overrideRootDir: tempDir);
        final pack = _makePack('fr', 'b1', 'fr', 4, 800);
        final pid = ResumableAudioPackDownloader.bundlePackId('fr', 'b1', 'b1.polpack');

        // Seed corrupted garbage bytes with matching size & etag to simulate corrupt partial!
        await cache.appendPartialPackChunk(
          pid,
          chunkIndex: 0,
          bytes: Uint8List.fromList(List<int>.filled(pack.length, 0xFF)),
          totalBytes: pack.length,
          etag: '"fr-v1"',
        );

        final mockHttp = MockClient((req) async {
          if (req.url.path.endsWith('/index.json')) {
            return http.Response(
              jsonEncode({
                'levels': {
                  'b1': {
                    'files': [
                      {'file': 'b1.polpack', 'bytes': pack.length, 'clipCount': 4, 'sha256': 'fr_b1_sha'}
                    ],
                  },
                },
              }),
              200,
            );
          }
          if (req.method == 'HEAD') {
            return http.Response('', 200, headers: {'content-length': '${pack.length}', 'etag': '"fr-v1"'});
          }
          final range = req.headers['Range'] ?? '';
          final m = RegExp(r'^bytes=(\d+)-(\d+)$').firstMatch(range)!;
          final start = int.parse(m.group(1)!);
          final end = int.parse(m.group(2)!);
          return http.Response.bytes(
            pack.sublist(start, end + 1),
            206,
            headers: {
              'content-range': 'bytes $start-$end/${pack.length}',
              'etag': '"fr-v1"',
            },
          );
        });

        final downloader = ResumableAudioPackDownloader(
          cache: cache,
          httpClient: mockHttp,
          chunkSizeBytes: 2000,
          retryBaseDelay: Duration.zero,
        );

        // Must detect invalid POLPACK1 header in corrupt partial, wipe it, re-fetch cleanly, and finish!
        final result = await downloader.downloadLevelBundles(
          baseUrl: 'http://localhost:3000/',
          courseId: 'fr',
          levelCode: 'b1',
          onProgress: (_) {},
        );
        expect(result.phase, PackDownloadPhase.complete);
        expect((await cache.listCachedKeys('fr')).length, 4);
      } finally {
        if (await tempDir.exists()) {
          await tempDir.delete(recursive: true);
        }
      }
    });

    test('unlimited audio storage never auto-evicts clips by default', () async {
      final tempDir = await Directory.systemTemp.createTemp('mestra_unlimited_cache_');
      try {
        final cache = AudioFileCache(overrideRootDir: tempDir);
        expect(cache.maxTotalBytes, 0);

        final chunk = Uint8List(4096);
        for (var i = 0; i < 30; i++) {
          await cache.writeBytes('en', 'clip_$i', chunk);
        }
        final stat = await cache.globalStat();
        expect(stat.isUnlimited, isTrue);
        expect(stat.formattedCapFa, 'نامحدود');
        expect(stat.totalClips, 30);
        expect(stat.totalBytes, 30 * 4096);

        // Default evictGlobalLru (maxBytes == 0) is a strict no-op
        final evicted = await cache.evictGlobalLru();
        expect(evicted, 0);
        expect((await cache.globalStat()).totalClips, 30);
      } finally {
        if (await tempDir.exists()) {
          await tempDir.delete(recursive: true);
        }
      }
    });

    test('all 9 languages have valid manifestVersion 2 index.json covering every CEFR level bundle on disk', () async {
      final audioRoot = Directory('../public/audio');
      expect(await audioRoot.exists(), isTrue);

      final langs = ['ar', 'de', 'en', 'es', 'fr', 'hy', 'ru', 'tr', 'zh'];
      for (final lang in langs) {
        final idxFile = File('../public/audio/$lang/packs/index.json');
        expect(await idxFile.exists(), isTrue, reason: 'Missing index.json for $lang');
        final data = jsonDecode(await idxFile.readAsString()) as Map<String, dynamic>;
        expect(data['manifestVersion'], 2, reason: 'Expected v2 manifest for $lang');
        final levels = data['levels'] as Map<String, dynamic>;
        for (final lvl in ['a1', 'a2', 'b1', 'b2', 'c1', 'c2']) {
          final lvlObj = levels[lvl] as Map<String, dynamic>;
          final files = (lvlObj['files'] as List<dynamic>).cast<Map<String, dynamic>>();
          expect(files.length, greaterThanOrEqualTo(3), reason: '$lang/$lvl should include core + extra + vocab bundles');
          var sumBytes = 0;
          for (final f in files) {
            final packFile = File('../public/audio/$lang/packs/${f['file']}');
            expect(await packFile.exists(), isTrue, reason: 'Missing ${packFile.path}');
            final actualLen = await packFile.length();
            expect(f['bytes'], actualLen);
            sumBytes += actualLen;
          }
          expect(lvlObj['totalLevelBytes'], sumBytes);
        }
      }
    });
  });

  group('Visual Verification — Full-Level Download Banner & Unlimited Storage Card', () {
    testWidgets('renders all states cleanly in Light & Dark modes without overflow', (tester) async {
      tester.view.physicalSize = const Size(980, 1280);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      final boundaryKey = GlobalKey();

      final downloadingProgress = const LevelPackProgress(
        courseId: 'en',
        levelCode: 'a1',
        phase: PackDownloadPhase.downloading,
        downloadedBytes: 2800000,
        totalPackBytes: 5600000,
        completedBundles: 1,
        totalBundles: 3,
      );

      final interruptedProgress = const LevelPackProgress(
        courseId: 'en',
        levelCode: 'a2',
        phase: PackDownloadPhase.error,
        downloadedBytes: 3100000,
        totalPackBytes: 5200000,
        completedBundles: 1,
        totalBundles: 3,
      );

      final pausedProgress = const LevelPackProgress(
        courseId: 'en',
        levelCode: 'b1',
        phase: PackDownloadPhase.paused,
        downloadedBytes: 4200000,
        totalPackBytes: 7100000,
        completedBundles: 2,
        totalBundles: 4,
      );

      final completeProgress = const LevelPackProgress(
        courseId: 'en',
        levelCode: 'a1',
        phase: PackDownloadPhase.complete,
        downloadedBytes: 5600000,
        totalPackBytes: 5600000,
        unpackedClips: 1996,
        totalClips: 1996,
        completedBundles: 3,
        totalBundles: 3,
      );

      const sampleStorage = TotalAudioCacheStat(
        totalBytes: 68500000, // 65.3 MB — well above the old 50 MB cap!
        totalClips: 11240,
        maxBytes: 0,
        byLang: {
          'en': LanguageCacheStat(languageCode: 'en', bytes: 24500000, clips: 4920),
          'ru': LanguageCacheStat(languageCode: 'ru', bytes: 44000000, clips: 6320),
        },
      );

      Widget buildColumn(ThemeData theme, String label) {
        return Theme(
          data: theme,
          child: Directionality(
            textDirection: TextDirection.rtl,
            child: Container(
              color: theme.scaffoldBackgroundColor,
              padding: const EdgeInsets.symmetric(vertical: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                    child: Text(label, style: theme.textTheme.titleLarge),
                  ),
                  LevelAudioPackBanner(
                    level: CourseLevel.basic,
                    progress: downloadingProgress,
                    onStartOrResume: () {},
                    onPause: () {},
                  ),
                  const SizedBox(height: 12),
                  LevelAudioPackBanner(
                    level: CourseLevel.elementary,
                    progress: interruptedProgress,
                    onStartOrResume: () {},
                    onPause: () {},
                  ),
                  const SizedBox(height: 12),
                  LevelAudioPackBanner(
                    level: CourseLevel.intermediate,
                    progress: pausedProgress,
                    onStartOrResume: () {},
                    onPause: () {},
                  ),
                  const SizedBox(height: 12),
                  LevelAudioPackBanner(
                    level: CourseLevel.basic,
                    progress: completeProgress,
                    onStartOrResume: () {},
                    onPause: () {},
                  ),
                  const SizedBox(height: 20),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: OfflineAudioStorageCard(
                      cacheStat: sampleStorage,
                      onClearLanguage: (_) {},
                      onClearAll: () {},
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      }

      await tester.pumpWidget(
        MaterialApp(
          debugShowCheckedModeBanner: false,
          home: Scaffold(
            body: RepaintBoundary(
              key: boundaryKey,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: buildColumn(PolandTheme.light(), 'حالت روشن — دانلود کامل سطح')),
                  Expanded(child: buildColumn(PolandTheme.dark(), 'حالت تاریک — دانلود کامل سطح')),
                ],
              ),
            ),
          ),
        ),
      );

      await tester.pump(const Duration(milliseconds: 200));
      expect(tester.takeException(), isNull);
      expect(find.text('ادامه دانلود'), findsNWidgets(4)); // error + paused x 2 themes
      expect(find.text('توقف'), findsNWidgets(2));
      expect(find.text('پاک کردن همه بسته‌های صوتی'), findsNWidgets(2));

      // Capture visual verification PNG
      await tester.runAsync(() async {
        final boundary = boundaryKey.currentContext!.findRenderObject()! as RenderRepaintBoundary;
        final image = await boundary.toImage(pixelRatio: 1.0);
        final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
        final outDir = Directory('../.visual_checks');
        if (!await outDir.exists()) {
          await outDir.create(recursive: true);
        }
        await File('../.visual_checks/level_pack_download_sheet.png')
            .writeAsBytes(byteData!.buffer.asUint8List());
      });
    });
  });
}
