import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:poland/ui/components/halftone_dot_ripple.dart';

void main() {
  group('HalftoneWaveMath pure deterministic invariants', () {
    test('idle frames t=0.0 and t=1.0 emit zero envelope and hidden samples', () {
      expect(HalftoneWaveMath.globalEnvelope(0.0), 0.0);
      expect(HalftoneWaveMath.globalEnvelope(1.0), 0.0);
      expect(HalftoneWaveMath.globalEnvelope(-0.2), 0.0);
      expect(HalftoneWaveMath.globalEnvelope(1.4), 0.0);

      for (final t in [0.0, 1.0]) {
        for (final normDist in [0.0, 0.25, 0.5, 0.75, 1.0]) {
          final sample = HalftoneWaveMath.sampleCell(
            t: t,
            normDist: normDist,
            col: 4,
            row: 6,
          );
          expect(sample.radiusFactor, 0.0);
          expect(sample.alpha, 0.0);
        }
      }
    });

    test('wavefront radius expands strictly monotonically across t in 0..1', () {
      double prev = double.negativeInfinity;
      for (int i = 0; i <= 20; i++) {
        final t = i / 20.0;
        final r = HalftoneWaveMath.wavefrontRadius(t);
        expect(r, greaterThan(prev));
        prev = r;
      }
      expect(HalftoneWaveMath.wavefrontRadius(1.0), greaterThan(1.0));
    });

    test('peak crest cells have rich dot radius and far-away cells stay hidden', () {
      const t = 0.42;
      final crest = HalftoneWaveMath.wavefrontRadius(t);
      final atCrest = HalftoneWaveMath.sampleCell(
        t: t,
        normDist: crest,
        col: 2,
        row: 2,
      );
      expect(atCrest.radiusFactor, greaterThan(0.70));
      expect(atCrest.alpha, greaterThan(0.75));
      expect(atCrest.colorPosition, inInclusiveRange(0.35, 0.65));

      final farBehind = HalftoneWaveMath.sampleCell(
        t: t,
        normDist: (crest - 0.85).clamp(0.0, 1.0),
        col: 2,
        row: 2,
      );
      expect(farBehind.radiusFactor, 0.0);
      expect(farBehind.alpha, 0.0);
    });

    test('sampleColor interpolates cleanly across leading -> peak -> trailing', () {
      const p = HalftoneWavePalette.violetDeploy;
      expect(HalftoneWaveMath.sampleColor(p, 0.0), p.leadingColor);
      expect(HalftoneWaveMath.sampleColor(p, 0.5), p.peakColor);
      expect(HalftoneWaveMath.sampleColor(p, 1.0), p.trailingColor);
    });

    test('HalftoneWavePalette.forCourse supports all 9 app languages + fallback', () {
      const ids = ['en', 'es', 'fr', 'de', 'tr', 'ar', 'zh', 'ru', 'hy', 'unknown'];
      for (final id in ids) {
        final palette = HalftoneWavePalette.forCourse(id);
        expect(palette.leadingColor.a, greaterThan(0.9));
        expect(palette.peakColor.a, greaterThan(0.9));
        expect(palette.trailingColor.a, greaterThan(0.9));
      }
    });
  });

  group('HalftoneDotRippleOverlay widget behavior', () {
    testWidgets('plays smoothly when triggerKey flips and settles to idle', (tester) async {
      bool activated = false;
      late StateSetter setLocalState;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Center(
              child: StatefulBuilder(
                builder: (context, setState) {
                  setLocalState = setState;
                  return SizedBox(
                    width: 280,
                    height: 110,
                    child: HalftoneDotRippleOverlay(
                      triggerKey: activated,
                      palette: HalftoneWavePalette.emeraldConfirm,
                      duration: const Duration(milliseconds: 600),
                      child: Container(
                        alignment: Alignment.center,
                        color: Colors.white,
                        child: Text(activated ? 'فعال شد ✓' : 'خرید'),
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        ),
      );

      // At rest initially -> no active ripple CustomPaint inside overlay
      expect(find.text('خرید'), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(HalftoneDotRippleOverlay),
          matching: find.byType(CustomPaint),
        ),
        findsNothing,
      );

      // Flip triggerKey -> ripple activates mid-animation
      setLocalState(() => activated = true);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 220));
      expect(find.text('فعال شد ✓'), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(HalftoneDotRippleOverlay),
          matching: find.byType(CustomPaint),
        ),
        findsOneWidget,
      );

      // Complete animation -> settles back to zero-overhead SizedBox.shrink
      await tester.pumpAndSettle();
      expect(
        find.descendant(
          of: find.byType(HalftoneDotRippleOverlay),
          matching: find.byType(CustomPaint),
        ),
        findsNothing,
      );
    });

    testWidgets('respects disableAnimations accessibility preference', (tester) async {
      await tester.pumpWidget(
        const MediaQuery(
          data: MediaQueryData(disableAnimations: true),
          child: MaterialApp(
            home: Scaffold(
              body: SizedBox(
                width: 240,
                height: 100,
                child: HalftoneDotRippleOverlay(
                  playOnMount: true,
                  child: ColoredBox(color: Colors.white),
                ),
              ),
            ),
          ),
        ),
      );

      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));
      expect(
        find.descendant(
          of: find.byType(HalftoneDotRippleOverlay),
          matching: find.byType(CustomPaint),
        ),
        findsNothing,
      );
    });

    testWidgets('renders Light + Dark multi-frame visual verification sheet PNG', (tester) async {
      final repaintKey = GlobalKey();
      const frames = [0.0, 0.22, 0.45, 0.72, 1.0];
      const rows = <(String, HalftoneWavePalette, Alignment, bool)>[
        ('Amber Victory (Light)', HalftoneWavePalette.amberVictory, Alignment.bottomCenter, false),
        ('Violet Deploy (Light)', HalftoneWavePalette.violetDeploy, Alignment.center, false),
        ('Emerald Confirm (Light)', HalftoneWavePalette.emeraldConfirm, Alignment.centerLeft, false),
        ('Silver Mercury (Dark)', HalftoneWavePalette.silverMercury, Alignment.bottomCenter, true),
        ('Violet Deploy (Dark)', HalftoneWavePalette.violetDeploy, Alignment.center, true),
        ('Emerald Confirm (Dark)', HalftoneWavePalette.emeraldConfirm, Alignment.centerLeft, true),
      ];

      tester.view.physicalSize = const Size(1280, 960);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        MaterialApp(
          debugShowCheckedModeBanner: false,
          home: Scaffold(
            backgroundColor: const Color(0xFF18181B),
            body: Center(
              child: RepaintBoundary(
                key: repaintKey,
                child: Container(
                  width: 1220,
                  padding: const EdgeInsets.all(20),
                  color: const Color(0xFF18181B),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Halftone Dot-Matrix Ripple Verification Sheet (t = 0.00 -> 1.00, Light & Dark)',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 14),
                      for (final row in rows) ...[
                        Row(
                          children: [
                            SizedBox(
                              width: 170,
                              child: Text(
                                row.$1,
                                style: const TextStyle(
                                  color: Color(0xFFD4D4D8),
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            for (final t in frames)
                              Expanded(
                                child: Padding(
                                  padding: const EdgeInsets.all(5),
                                  child: ClipRRect(
                                    borderRadius: BorderRadius.circular(18),
                                    child: SizedBox(
                                      height: 118,
                                      child: Stack(
                                        fit: StackFit.expand,
                                        children: [
                                          Container(
                                            padding: const EdgeInsets.all(12),
                                            decoration: BoxDecoration(
                                              color: row.$4
                                                  ? const Color(0xFF0E1117)
                                                  : const Color(0xFFF8FAFC),
                                              borderRadius: BorderRadius.circular(18),
                                              border: Border.all(
                                                color: row.$4
                                                    ? const Color(0xFF27272A)
                                                    : const Color(0xFFE2E8F0),
                                                width: 1.5,
                                              ),
                                            ),
                                            child: Column(
                                              crossAxisAlignment: CrossAxisAlignment.start,
                                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                              children: [
                                                Text(
                                                  't = ${t.toStringAsFixed(2)}',
                                                  style: TextStyle(
                                                    fontSize: 11,
                                                    fontWeight: FontWeight.w700,
                                                    color: row.$4
                                                        ? const Color(0xFFA1A1AA)
                                                        : const Color(0xFF64748B),
                                                  ),
                                                ),
                                                Text(
                                                  t < 0.45 ? 'Deploy 2.5.0' : 'Live & Active ✓',
                                                  style: TextStyle(
                                                    fontSize: 15,
                                                    fontWeight: FontWeight.w800,
                                                    color: row.$4
                                                        ? Colors.white
                                                        : const Color(0xFF0F172A),
                                                  ),
                                                ),
                                                Container(
                                                  height: 28,
                                                  alignment: Alignment.center,
                                                  decoration: BoxDecoration(
                                                    color: row.$4
                                                        ? Colors.white
                                                        : const Color(0xFF0F172A),
                                                    borderRadius: BorderRadius.circular(10),
                                                  ),
                                                  child: Text(
                                                    t < 0.45 ? 'Activate' : 'Confirmed',
                                                    style: TextStyle(
                                                      fontSize: 11,
                                                      fontWeight: FontWeight.w700,
                                                      color: row.$4
                                                          ? const Color(0xFF0F172A)
                                                          : Colors.white,
                                                    ),
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                          CustomPaint(
                                            painter: HalftoneDotRipplePainter(
                                              progress: t,
                                              origin: row.$3,
                                              palette: row.$2,
                                              isDark: row.$4,
                                              dotSpacing: 7.5,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pump();

      await tester.runAsync(() async {
        final boundary = repaintKey.currentContext!.findRenderObject()! as RenderRepaintBoundary;
        final image = await boundary.toImage(pixelRatio: 1.5);
        final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
        final bytes = byteData!.buffer.asUint8List();

        final outDir = Directory('../.visual_checks');
        if (!outDir.existsSync()) {
          outDir.createSync(recursive: true);
        }
        final outFile = File('${outDir.path}/halftone_dot_ripple_sheet.png');
        await outFile.writeAsBytes(bytes);
        expect(outFile.existsSync(), isTrue);
        expect(bytes.length, greaterThan(20000));
      });
    });
  });
}
