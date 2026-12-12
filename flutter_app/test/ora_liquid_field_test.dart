import 'dart:io';
import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:poland/ui/components/animated_poland_panda.dart';
import 'package:poland/ui/components/ora/ora_kinematics.dart';
import 'package:poland/ui/components/ora/ora_liquid_field.dart';
import 'package:poland/ui/components/ora/ora_orb_renderer.dart';
import 'package:poland/ui/components/panda/panda_mood_renderers.dart';

void main() {
  group('OraLiquidField — Anisotropic 3D Liquid Physics & Voice-AI Driver', () {
    test('speaking and listening deform anisotropically (never uniform circle scaling)', () {
      for (final mood in const [PandaMood.speaking, PandaMood.listening]) {
        final anisoValues = <double>[];
        final peakAngles = <double>[];

        for (int i = 0; i < 16; i++) {
          final t = i / 16.0;
          final rig = PandaRigState(
            breathe: t,
            secondary: (t * 0.7) % 1.0,
            blink: 0.0,
            action: t,
            particle: (t * 1.3) % 1.0,
          );
          final k = OraPoseKinematics.compute(mood: mood, rig: rig);
          // Uniform balloon scaling is removed for speaking/listening
          expect(k.scaleX, equals(1.0), reason: '$mood must not uniformly scaleX');
          expect(k.scaleY, equals(1.0), reason: '$mood must not uniformly scaleY');

          final field = OraLiquidField.compute(mood: mood, rig: rig, kinematics: k);
          anisoValues.add(field.measureAnisotropy());

          // Locate the dominant outward liquid lobe angle
          double maxR = -1.0;
          double maxTheta = 0.0;
          for (int s = 0; s < 64; s++) {
            final theta = (s / 64.0) * 2 * pi;
            final r = field.sampleRadiusFactor(theta);
            if (r > maxR) {
              maxR = r;
              maxTheta = theta;
            }
          }
          peakAngles.add(maxTheta);
        }

        final avgAniso = anisoValues.reduce((a, b) => a + b) / anisoValues.length;
        expect(
          avgAniso,
          inInclusiveRange(
            mood == PandaMood.speaking ? 0.055 : 0.040,
            mood == PandaMood.speaking ? 0.120 : 0.090,
          ),
          reason:
              '$mood should show cohesive liquid-mercury anisotropy (alive, never watery; got $avgAniso)',
        );

        // Dominant bulge direction must shift across angles over time (not frozen on one axis)
        final distinctAngles = peakAngles.map((a) => (a * 10).round()).toSet();
        expect(
          distinctAngles.length,
          greaterThanOrEqualTo(5),
          reason: '$mood peak liquid lobe should drift smoothly in multiple directions',
        );
      }
    });

    test('mercury surface tension keeps idle cohesive and strongly damps choppy capillary ripples', () {
      const rig = PandaRigState(
        breathe: 0.25,
        secondary: 0.40,
        blink: 0.0,
        action: 0.35,
        particle: 0.60,
      );

      for (final mood in const [PandaMood.eatingBamboo, PandaMood.peekingCurious, PandaMood.sleeping]) {
        final k = OraPoseKinematics.compute(mood: mood, rig: rig);
        final field = OraLiquidField.compute(mood: mood, rig: rig, kinematics: k);
        final aniso = field.measureAnisotropy();
        expect(
          aniso,
          inInclusiveRange(0.016, 0.052),
          reason: 'Idle $mood should feel like a taut, heavy mercury bead (got $aniso)',
        );
      }

      for (final mood in PandaMood.values) {
        final k = OraPoseKinematics.compute(mood: mood, rig: rig);
        final field = OraLiquidField.compute(mood: mood, rig: rig, kinematics: k);
        expect(
          field.amp4 + field.amp5,
          lessThan(field.amp2 * 0.45),
          reason: '$mood high-frequency capillary ripples must stay tightly damped like mercury',
        );
      }
    });

    test('volume/area conservation holds across high-energy liquid deformations', () {
      const rig = PandaRigState(
        breathe: 0.25,
        secondary: 0.40,
        blink: 0.0,
        action: 0.35,
        particle: 0.60,
      );
      const drive = OraVoiceDrive(
        amplitude: 0.90,
        lowBand: 0.92,
        midBand: 0.84,
        highBand: 0.72,
        directionAngle: 0.85,
        isSpeaking: true,
      );
      final k = OraPoseKinematics.compute(mood: PandaMood.speaking, rig: rig);
      final field = OraLiquidField.compute(
        mood: PandaMood.speaking,
        rig: rig,
        kinematics: k,
        voiceDrive: drive,
      );

      // Integrate r^2(theta) over 128 angles: incompressible 2D cross-section area ~ pi * R^2
      double sumR2 = 0.0;
      const samples = 128;
      for (int i = 0; i < samples; i++) {
        final r = field.sampleRadiusFactor((i / samples) * 2 * pi);
        sumR2 += r * r;
      }
      final meanR2 = sumR2 / samples;
      // With cohesive mercury vocal expand (~0.02), meanR2 stays tightly bounded around ~1.01..1.08
      expect(meanR2, inInclusiveRange(0.96, 1.12),
          reason: 'Liquid cross-sectional area should remain smoothly conserved (meanR2=$meanR2)');
      expect(field.measureAnisotropy(), inInclusiveRange(0.085, 0.175),
          reason: 'Peak Voice-AI speech should resonate like dense mercury without triangular or watery distortion');
    });

    test('OraVoiceDrive bands independently modulate harmonic modes and membrane', () {
      const rig = PandaRigState(breathe: 0.2, secondary: 0.3, blink: 0.0, action: 0.5, particle: 0.4);
      final k = OraPoseKinematics.compute(mood: PandaMood.eatingBamboo, rig: rig);

      final idle = OraLiquidField.compute(mood: PandaMood.eatingBamboo, rig: rig, kinematics: k);
      final lowHeavy = OraLiquidField.compute(
        mood: PandaMood.eatingBamboo,
        rig: rig,
        kinematics: k,
        voiceDrive: const OraVoiceDrive(amplitude: 0.7, lowBand: 1.0, midBand: 0.1, highBand: 0.1),
      );
      final midHeavy = OraLiquidField.compute(
        mood: PandaMood.eatingBamboo,
        rig: rig,
        kinematics: k,
        voiceDrive: const OraVoiceDrive(amplitude: 0.7, lowBand: 0.1, midBand: 1.0, highBand: 0.1),
      );
      final highHeavy = OraLiquidField.compute(
        mood: PandaMood.eatingBamboo,
        rig: rig,
        kinematics: k,
        voiceDrive: const OraVoiceDrive(amplitude: 0.7, lowBand: 0.1, midBand: 0.1, highBand: 1.0),
      );

      expect(lowHeavy.amp2, greaterThan(midHeavy.amp2));
      expect(midHeavy.amp3, greaterThan(lowHeavy.amp3));
      expect(highHeavy.amp5, greaterThan(lowHeavy.amp5));
      expect(lowHeavy.membraneIntensity, greaterThan(idle.membraneIntensity + 0.5));

      final fromLevel = OraVoiceDrive.fromLevel(0.8, timePhase: 0.3, isSpeaking: true);
      expect(fromLevel.amplitude, closeTo(0.8, 1e-6));
      expect(fromLevel.lowBand, greaterThan(0.4));
      expect(fromLevel.midBand, greaterThan(0.3));
      expect(fromLevel.highBand, greaterThan(0.3));
    });

    test('temporal wrap-around continuity across all 4 repeating clocks (zero snap)', () {
      final clocks = [
        ('breathe', (double t) => PandaRigState(breathe: t, secondary: 0.3, blink: 0, action: 0.4, particle: 0.5)),
        ('secondary', (double t) => PandaRigState(breathe: 0.3, secondary: t, blink: 0, action: 0.4, particle: 0.5)),
        ('action', (double t) => PandaRigState(breathe: 0.3, secondary: 0.4, blink: 0, action: t, particle: 0.5)),
        ('particle', (double t) => PandaRigState(breathe: 0.3, secondary: 0.4, blink: 0, action: 0.5, particle: t)),
      ];

      for (final (name, buildRig) in clocks) {
        final r0 = buildRig(0.0);
        final r1 = buildRig(1.0);
        final k0 = OraPoseKinematics.compute(mood: PandaMood.speaking, rig: r0);
        final k1 = OraPoseKinematics.compute(mood: PandaMood.speaking, rig: r1);
        final f0 = OraLiquidField.compute(mood: PandaMood.speaking, rig: r0, kinematics: k0);
        final f1 = OraLiquidField.compute(mood: PandaMood.speaking, rig: r1, kinematics: k1);

        // Compare boundary contour samples at 16 angles
        for (int i = 0; i < 16; i++) {
          final theta = (i / 16.0) * 2 * pi;
          final d = (f0.sampleRadiusFactor(theta) - f1.sampleRadiusFactor(theta)).abs();
          expect(d, lessThan(1e-6), reason: 'Clock "$name" snapped on wrap-around at angle $theta');
        }

        // Compare innerFlowAngle modulo 2*pi
        final flowCosDiff = (cos(f0.innerFlowAngle) - cos(f1.innerFlowAngle)).abs();
        final flowSinDiff = (sin(f0.innerFlowAngle) - sin(f1.innerFlowAngle)).abs();
        expect(flowCosDiff, lessThan(1e-6), reason: 'innerFlowAngle cos snapped on "$name"');
        expect(flowSinDiff, lessThan(1e-6), reason: 'innerFlowAngle sin snapped on "$name"');
      }
    });
  });

  testWidgets('Render visual inspection sheet of Ora 3D liquid dispersion (Light & Dark + Voice-AI)',
      (tester) async {
    tester.view.physicalSize = const Size(1480, 720);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    final boundaryKey = GlobalKey();

    Widget cell({
      required String label,
      required PandaMood mood,
      required PandaRigState rig,
      required bool isDark,
      OraVoiceDrive? voiceDrive,
    }) {
      return Container(
        width: 154,
        height: 184,
        padding: const EdgeInsets.all(6),
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF0E131E) : const Color(0xFFF3F6FB),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: isDark ? const Color(0xFF232C3F) : const Color(0xFFDCE4F0),
          ),
        ),
        child: Column(
          children: [
            Expanded(
              child: CustomPaint(
                size: const Size(138, 138),
                painter: OraOrbPainter(
                  mood: mood,
                  rig: rig,
                  isDark: isDark,
                  voiceDrive: voiceDrive,
                ),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              label,
              maxLines: 2,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.w600,
                color: isDark ? const Color(0xFFE2E8F5) : const Color(0xFF1F2A3E),
              ),
            ),
          ],
        ),
      );
    }

    Widget themeBlock(bool isDark) {
      return Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF070B12) : const Color(0xFFFFFFFF),
          borderRadius: BorderRadius.circular(24),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              isDark ? 'DARK MODE — 3D LIQUID ORA' : 'LIGHT MODE — 3D LIQUID ORA',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w800,
                color: isDark ? Colors.white : const Color(0xFF111827),
              ),
            ),
            const SizedBox(height: 10),
            // Row 1: Speaking liquid phase progression
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                for (final t in const [0.08, 0.33, 0.58, 0.83])
                  cell(
                    label: 'speaking t=${t.toStringAsFixed(2)}',
                    mood: PandaMood.speaking,
                    rig: PandaRigState(breathe: t, secondary: (t * 0.7) % 1, blink: 0, action: t, particle: t),
                    isDark: isDark,
                  ),
              ],
            ),
            const SizedBox(height: 10),
            // Row 2: Live Voice-AI telemetry driving different emotions!
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                cell(
                  label: 'VoiceAI 0.35\nlistening',
                  mood: PandaMood.listening,
                  rig: const PandaRigState(breathe: 0.2, secondary: 0.3, blink: 0, action: 0.25, particle: 0.3),
                  isDark: isDark,
                  voiceDrive: const OraVoiceDrive(
                    amplitude: 0.38,
                    lowBand: 0.30,
                    midBand: 0.45,
                    highBand: 0.35,
                    directionAngle: -0.6,
                    isSpeaking: false,
                  ),
                ),
                cell(
                  label: 'VoiceAI 0.72\nspeaking (low)',
                  mood: PandaMood.speaking,
                  rig: const PandaRigState(breathe: 0.45, secondary: 0.6, blink: 0, action: 0.4, particle: 0.55),
                  isDark: isDark,
                  voiceDrive: const OraVoiceDrive(
                    amplitude: 0.72,
                    lowBand: 0.90,
                    midBand: 0.55,
                    highBand: 0.40,
                    directionAngle: 0.7,
                    isSpeaking: true,
                  ),
                ),
                cell(
                  label: 'VoiceAI 0.95\nspeaking (peak)',
                  mood: PandaMood.speaking,
                  rig: const PandaRigState(breathe: 0.72, secondary: 0.15, blink: 0, action: 0.75, particle: 0.2),
                  isDark: isDark,
                  voiceDrive: const OraVoiceDrive(
                    amplitude: 0.95,
                    lowBand: 0.88,
                    midBand: 0.96,
                    highBand: 0.85,
                    directionAngle: 2.1,
                    isSpeaking: true,
                  ),
                ),
                cell(
                  label: 'VoiceAI 0.85\nhappy+talk',
                  mood: PandaMood.happyPeekCheer,
                  rig: const PandaRigState(breathe: 0.3, secondary: 0.5, blink: 0, action: 0.28, particle: 0.4),
                  isDark: isDark,
                  voiceDrive: const OraVoiceDrive(
                    amplitude: 0.85,
                    lowBand: 0.75,
                    midBand: 0.88,
                    highBand: 0.70,
                    directionAngle: -1.3,
                    isSpeaking: true,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            // Row 3: Distinct personality moods with living liquid volume
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                cell(
                  label: 'thinking',
                  mood: PandaMood.thinking,
                  rig: const PandaRigState(breathe: 0.3, secondary: 0.4, blink: 0, action: 0.35, particle: 0.5),
                  isDark: isDark,
                ),
                cell(
                  label: 'approvingNod',
                  mood: PandaMood.approvingNod,
                  rig: const PandaRigState(breathe: 0.2, secondary: 0.2, blink: 0, action: 0.32, particle: 0.2),
                  isDark: isDark,
                ),
                cell(
                  label: 'chillGaming',
                  mood: PandaMood.chillGaming,
                  rig: const PandaRigState(breathe: 0.5, secondary: 0.65, blink: 0, action: 0.45, particle: 0.7),
                  isDark: isDark,
                ),
                cell(
                  label: 'sleeping',
                  mood: PandaMood.sleeping,
                  rig: const PandaRigState(breathe: 0.4, secondary: 0.2, blink: 0, action: 0.5, particle: 0.3),
                  isDark: isDark,
                ),
              ],
            ),
          ],
        ),
      );
    }

    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        home: Scaffold(
          backgroundColor: const Color(0xFF1A2232),
          body: RepaintBoundary(
            key: boundaryKey,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: themeBlock(false)),
                  const SizedBox(width: 16),
                  Expanded(child: themeBlock(true)),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Capture PNG to /.visual_checks/ora_liquid_voice_ai_sheet.png
    await tester.runAsync(() async {
      final boundary = boundaryKey.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final image = await boundary.toImage(pixelRatio: 1.0);
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      final outDir = Directory('../.visual_checks');
      if (!outDir.existsSync()) outDir.createSync(recursive: true);
      final outFile = File('${outDir.path}/ora_liquid_voice_ai_sheet.png');
      await outFile.writeAsBytes(byteData!.buffer.asUint8List());
    });
  });
}
