import 'dart:math';
import 'package:flutter/material.dart';
import '../animated_poland_panda.dart';
import '../panda/panda_mood_renderers.dart';
import 'ora_kinematics.dart';
import 'ora_liquid_field.dart';

/// Original sculptural 3D living companion orb for **Ora (اُرا)**.
///
/// Key design principles:
/// - **Organic Soft-Body 3D Sphere**: Silky round 3D form that breathes, squashes,
///   stretches, cushions on landing, leans with follow-through, and nods naturally in 2.5D.
/// - **Strictly Symmetrical, Equal-Sized Eyes & Zero Mouth**: Every mood has a genuinely
///   distinct, immediately readable eye silhouette (smiling D-crescents, sleek specular
///   visors, wide wonder circles, upward thinking eyes, cozy half-lids, laughing chevrons,
///   peaceful sleeping U-arcs, heroic flat-top focus eyes, warm empathy eyes — ZERO angry frowns).
/// - **Voice-Orb Pulsing**: During `speaking` and `listening`, the sphere breathes in organic
///   acoustic cadence with tailored minimal wave rings / inward arcs.
/// - **Refined Light & Dark Studio Finishes**:
///   * Light Mode: Luminous satin alabaster-silver pearl sphere with deep charcoal eyes.
///   * Dark Mode:  Sleek smoked brushed-titanium obsidian sphere with luminous white eyes
///     and crisp pearl Fresnel rim lighting.
class OraOrbPainter extends CustomPainter {
  final PandaMood mood;
  final PandaRigState rig;
  final bool isDark;
  final OraVoiceDrive? voiceDrive;

  const OraOrbPainter({
    required this.mood,
    required this.rig,
    required this.isDark,
    this.voiceDrive,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final u = min(w, h);
    if (u <= 0) return;

    final k = OraPoseKinematics.compute(mood: mood, rig: rig);
    final liquid = OraLiquidField.compute(
      mood: mood,
      rig: rig,
      kinematics: k,
      voiceDrive: voiceDrive,
    );
    final secondary = sin(rig.secondary * 2 * pi);
    final action = sin(rig.action * 2 * pi);

    final baseCx = w * 0.50;
    final baseCy = h * 0.485;
    final radius = u * 0.340;
    final center = Offset(baseCx + k.dx * u, baseCy + k.dy * u);

    final palette = _OraSpherePalette.forMood(mood: mood, isDark: isDark);

    // 1. Soft grounded ambient-occlusion floor shadow tracking X, elevation & fluid base width
    _drawGroundShadow(
      canvas: canvas,
      baseCenter: Offset(baseCx + k.dx * u * 0.72, h * 0.885),
      radius: radius,
      elevationDy: k.dy * u,
      scaleX: k.scaleX * (1.0 + k.bottomFlatten * 0.45),
      u: u,
      palette: palette,
    );

    // 2. Sculptural 3D Liquid Volume + Asymmetric Outer Fluid Membrane + 2.5D Symmetrical Eyes
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(k.tiltRad);
    canvas.scale(k.scaleX, k.scaleY);

    // 2a. Anisotropic outer liquid plasma/vapor membrane (replaces rigid compass circles!)
    if (liquid.membraneIntensity > 0.04) {
      _drawAnisotropicLiquidMembrane(
        canvas: canvas,
        liquid: liquid,
        radius: radius,
        u: u,
        palette: palette,
      );
    }

    // 2b. Primary C² Catmull-Rom 3D liquid droplet body
    final bodyPath = liquid.buildSmoothLiquidPath(radius: radius, controlPoints: 44);

    _drawOrganicLiquidBody(
      canvas: canvas,
      bodyPath: bodyPath,
      liquid: liquid,
      radius: radius,
      u: u,
      palette: palette,
      kinematics: k,
    );

    // 2c. Crisp, strictly equal-sized symmetrical expressive eyes riding gently on the 3D fluid
    _drawProjectedSymmetricalEyes(
      canvas: canvas,
      bodyPath: bodyPath,
      radius: radius,
      u: u,
      palette: palette,
      kinematics: k,
      secondary: secondary,
      action: action,
    );

    canvas.restore();
  }

  void _drawGroundShadow({
    required Canvas canvas,
    required Offset baseCenter,
    required double radius,
    required double elevationDy,
    required double scaleX,
    required double u,
    required _OraSpherePalette palette,
  }) {
    final lift = (1.0 + elevationDy / (u * 0.24)).clamp(0.60, 1.22);
    final shadowRx = radius * 0.76 * lift * scaleX;
    final shadowRy = radius * 0.152 * lift;

    canvas.drawOval(
      Rect.fromCenter(center: baseCenter, width: shadowRx * 2.1, height: shadowRy * 2.1),
      Paint()
        ..color = palette.shadowOuter
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, max(1.8, u * 0.036)),
    );
    canvas.drawOval(
      Rect.fromCenter(center: baseCenter, width: shadowRx * 1.22, height: shadowRy * 1.05),
      Paint()
        ..color = palette.shadowCore
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, max(1.0, u * 0.016)),
    );
  }

  /// Cohesive liquid-mercury surface-tension halo that pulses smoothly with voice/listening
  /// energy while hugging the dense metallic droplet tightly (never splashing like thin water).
  void _drawAnisotropicLiquidMembrane({
    required Canvas canvas,
    required OraLiquidField liquid,
    required double radius,
    required double u,
    required _OraSpherePalette palette,
  }) {
    final intensity = liquid.membraneIntensity;
    final isListening = mood == PandaMood.listening ||
        (voiceDrive != null && voiceDrive!.amplitude > 0.01 && !voiceDrive!.isSpeaking);

    // 1. Primary cohesive liquid-mercury meniscus halo hugging the taut harmonic contour
    final outerVeil = liquid.buildSmoothLiquidPath(
      radius: radius,
      controlPoints: 40,
      amplitudeScale: 1.12,
      radiusMultiplier: 1.032 + intensity * 0.038,
    );
    canvas.drawPath(
      outerVeil,
      Paint()
        ..color = palette.accentTint.withValues(
          alpha: (isDark ? 0.22 : 0.14) * intensity,
        )
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, max(2.4, u * 0.040)),
    );

    // 2. Two tightly-bound translucent mercury resonance shells (inward for listening, outward for speaking)
    for (int i = 0; i < 2; i++) {
      final rawPhase = (rig.particle + i * 0.5) % 1.0;
      final phase = isListening ? (1.0 - rawPhase) : rawPhase;
      final waveEnv = sin(phase * pi).clamp(0.0, 1.0);
      final fillAlpha = waveEnv * intensity * (isDark ? 0.09 : 0.06);
      final edgeAlpha = waveEnv * intensity * (isDark ? 0.28 : 0.18);
      if (edgeAlpha <= 0.012) continue;

      final dispersionPath = liquid.buildSmoothLiquidPath(
        radius: radius,
        controlPoints: 40,
        amplitudeScale: 1.06 + phase * 0.16,
        radiusMultiplier: 1.014 + phase * 0.085,
      );

      // Soft translucent meniscus bloom
      canvas.drawPath(
        dispersionPath,
        Paint()
          ..color = palette.accentTint.withValues(alpha: fillAlpha)
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, max(1.8, u * (0.022 + phase * 0.016))),
      );

      // Feathered liquid-metal meniscus edge
      canvas.drawPath(
        dispersionPath,
        Paint()
          ..color = palette.accentTint.withValues(alpha: edgeAlpha)
          ..style = PaintingStyle.stroke
          ..strokeWidth = max(1.2, u * (0.018 - phase * 0.005))
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, max(1.0, u * (0.012 + phase * 0.008))),
      );
    }
  }

  /// Renders a dense, high-surface-tension 3D liquid-mercury pearl / obsidian-mercury droplet
  /// with focused metallic specular reflection, controlled subsurface horizon tint, and a taut meniscus rim.
  void _drawOrganicLiquidBody({
    required Canvas canvas,
    required Path bodyPath,
    required OraLiquidField liquid,
    required double radius,
    required double u,
    required _OraSpherePalette palette,
    required OraPoseKinematics kinematics,
  }) {
    final bounds = bodyPath.getBounds();
    final flowCos = cos(liquid.innerFlowAngle);
    final flowSin = sin(liquid.innerFlowAngle);

    // Light core shifts subtly with 2.5D head pitch/yaw + dense mercury curvature
    final lightAlignX = (-0.30 - sin(kinematics.yawRad) * 0.14 + flowCos * 0.04).clamp(-0.62, 0.20);
    final lightAlignY = (-0.36 - sin(kinematics.pitchRad) * 0.16 + flowSin * 0.035).clamp(-0.68, 0.10);

    // 1. Primary 3D volumetric liquid-metal shading
    canvas.drawPath(
      bodyPath,
      Paint()
        ..shader = RadialGradient(
          center: Alignment(lightAlignX, lightAlignY),
          radius: 1.08,
          colors: palette.bodyStops,
          stops: const [0.0, 0.34, 0.72, 1.0],
        ).createShader(bounds),
    );

    canvas.save();
    canvas.clipPath(bodyPath);

    // 2. Concentrated lower-horizon chromatic reflection (dense mercury reflects color near its meniscus)
    final swirlCenter1 = Offset(
      flowCos * radius * 0.26,
      radius * 0.50 + flowSin * radius * 0.14,
    );
    final swirlRect1 = Rect.fromCenter(
      center: swirlCenter1,
      width: radius * (1.64 + liquid.innerFlowEnergy * 0.26),
      height: radius * (0.96 + liquid.innerFlowEnergy * 0.18),
    );
    canvas.drawOval(
      swirlRect1,
      Paint()
        ..shader = RadialGradient(
          colors: [
            palette.accentTint.withValues(
              alpha: (palette.bounceAlpha * (0.88 + liquid.innerFlowEnergy * 0.55)).clamp(0.0, 0.42),
            ),
            palette.accentTint.withValues(alpha: 0.0),
          ],
          stops: const [0.0, 0.90],
        ).createShader(swirlRect1)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, max(1.8, u * 0.030)),
    );

    // 3. Subtle mid-surface metallic sheen drift (tighter & less translucent than water)
    final swirlCenter2 = Offset(
      -flowSin * radius * 0.32,
      -radius * 0.12 + flowCos * radius * 0.20,
    );
    final swirlRect2 = Rect.fromCenter(
      center: swirlCenter2,
      width: radius * 1.42,
      height: radius * 0.92,
    );
    canvas.drawOval(
      swirlRect2,
      Paint()
        ..shader = RadialGradient(
          colors: [
            palette.accentTint.withValues(
              alpha: (isDark ? 0.13 : 0.09) * (0.60 + liquid.innerFlowEnergy * 0.48),
            ),
            Colors.transparent,
          ],
          stops: const [0.0, 0.88],
        ).createShader(swirlRect2)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, max(2.0, u * 0.036)),
    );

    // 4. Studio upper-left reflection + sleek curved liquid-mercury specular ribbon
    canvas.save();
    canvas.translate(
      -radius * 0.28 - sin(kinematics.yawRad) * radius * 0.08 + flowCos * radius * 0.024,
      -radius * 0.43 - sin(kinematics.pitchRad) * radius * 0.10 - kinematics.topLift * radius * 0.30,
    );
    canvas.rotate(-0.48 + kinematics.shearX * 0.45 + flowSin * 0.05);
    // Soft satin studio surround
    canvas.drawOval(
      Rect.fromCenter(center: Offset.zero, width: radius * 0.82, height: radius * 0.36),
      Paint()
        ..shader = RadialGradient(
          colors: [
            Colors.white.withValues(alpha: palette.keyHighlightAlpha * 0.92),
            Colors.white.withValues(alpha: palette.keyHighlightAlpha * 0.24),
            Colors.white.withValues(alpha: 0.0),
          ],
          stops: const [0.0, 0.52, 1.0],
        ).createShader(
          Rect.fromCenter(center: Offset.zero, width: radius * 0.82, height: radius * 0.36),
        )
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, max(1.3, u * 0.024)),
    );
    // Sleek reflective mercury specular ribbon
    canvas.drawOval(
      Rect.fromCenter(center: Offset(-radius * 0.03, -radius * 0.03), width: radius * 0.52, height: radius * 0.17),
      Paint()
        ..shader = RadialGradient(
          colors: [
            Colors.white.withValues(alpha: (palette.keyHighlightAlpha * (isDark ? 0.78 : 0.92)).clamp(0.0, 0.90)),
            Colors.white.withValues(alpha: 0.0),
          ],
          stops: const [0.0, 1.0],
        ).createShader(
          Rect.fromCenter(center: Offset(-radius * 0.03, -radius * 0.03), width: radius * 0.52, height: radius * 0.17),
        )
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, max(1.0, u * 0.014)),
    );
    canvas.restore();

    // 5. Crisp contour-hugging upper Fresnel meniscus highlight (taut liquid-metal tension)
    canvas.drawPath(
      bodyPath,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment(-0.78 + flowCos * 0.10, -1.0),
          end: const Alignment(0.42, 0.32),
          colors: [
            palette.fresnelRim.withValues(alpha: (palette.fresnelAlpha * 1.08).clamp(0.0, 0.96)),
            palette.fresnelRim.withValues(alpha: palette.fresnelAlpha * 0.22),
            Colors.transparent,
          ],
          stops: const [0.0, 0.44, 0.78],
        ).createShader(bounds)
        ..style = PaintingStyle.stroke
        ..strokeWidth = max(1.4, u * 0.026)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, max(0.8, u * 0.011)),
    );

    // 6. Contour-hugging lower mercury ambient occlusion & metallic Fresnel edge bounce
    canvas.drawPath(
      bodyPath,
      Paint()
        ..shader = LinearGradient(
          begin: const Alignment(0.0, -0.05),
          end: Alignment(flowCos * 0.28, 1.0),
          colors: [
            Colors.transparent,
            palette.innerBottomShadow,
            palette.accentTint.withValues(alpha: isDark ? 0.36 : 0.22),
          ],
          stops: const [0.0, 0.66, 1.0],
        ).createShader(bounds)
        ..style = PaintingStyle.stroke
        ..strokeWidth = max(1.6, u * 0.030)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, max(1.0, u * 0.016)),
    );

    // 7. For `thinking`: sleek luminous optical liquid current hugging the exact morphing contour
    if (mood == PandaMood.thinking) {
      final startAngle = rig.action * 2 * pi;
      const sweep = pi * 0.68;
      const steps = 16;
      final sweepPath = Path();
      for (int i = 0; i <= steps; i++) {
        final theta = startAngle + (i / steps) * sweep;
        final pt = liquid.samplePoint(theta, radius: radius * 0.89);
        if (i == 0) {
          sweepPath.moveTo(pt.dx, pt.dy);
        } else {
          sweepPath.lineTo(pt.dx, pt.dy);
        }
      }
      canvas.drawPath(
        sweepPath,
        Paint()
          ..color = palette.accentTint.withValues(alpha: isDark ? 0.72 : 0.48)
          ..style = PaintingStyle.stroke
          ..strokeWidth = max(1.8, u * 0.026)
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, max(1.0, u * 0.016)),
      );
    }

    canvas.restore();

    // 8. Crisp mercury meniscus outer hairline hugging the taut liquid contour
    canvas.drawPath(
      bodyPath,
      Paint()
        ..color = palette.outerHairline
        ..style = PaintingStyle.stroke
        ..strokeWidth = max(0.95, u * 0.012),
    );
  }

  /// Strictly symmetrical, equal-sized expressive eyes projected onto the 2.5D curved sphere.
  /// ZERO mouth. ZERO angry frowns. Every mood has a distinct, charming, readable eye silhouette.
  void _drawProjectedSymmetricalEyes({
    required Canvas canvas,
    required Path bodyPath,
    required double radius,
    required double u,
    required _OraSpherePalette palette,
    required OraPoseKinematics kinematics,
    required double secondary,
    required double action,
  }) {
    final cosYaw = cos(kinematics.yawRad);
    if (cosYaw <= 0.06) return;

    final sinYaw = sin(kinematics.yawRad);
    final cosPitch = cos(kinematics.pitchRad).clamp(0.68, 1.0);
    final sinPitch = sin(kinematics.pitchRad);

    final faceOffsetX = sinYaw * radius * 0.58;
    final faceOffsetY = sinPitch * radius * 0.52 - radius * 0.02 - kinematics.topLift * radius * 0.22;

    final yawScaleX = cosYaw.clamp(0.18, 1.0);
    final pitchScaleY = cosPitch;
    final edgeAlpha = ((cosYaw - 0.06) / 0.24).clamp(0.0, 1.0);

    final eyeSpacing = mood == PandaMood.peekingCurious
        ? radius * 0.315
        : (mood == PandaMood.coolSunglasses ? radius * 0.305 : radius * 0.29);

    canvas.save();
    canvas.clipPath(bodyPath);
    canvas.translate(faceOffsetX, faceOffsetY);
    canvas.scale(yawScaleX, pitchScaleY);

    final leftCenter = Offset(-eyeSpacing, 0.0);
    final rightCenter = Offset(eyeSpacing, 0.0);

    // Subtle warm cheek-blush glow for joyful, cozy, approving, and peaceful sleeping moods
    if (mood.isCelebration ||
        mood == PandaMood.approvingNod ||
        mood == PandaMood.chillGaming ||
        mood == PandaMood.sleeping ||
        mood == PandaMood.speaking) {
      final blushColor = mood.isCelebration
          ? const Color(0xFFF59E0B)
          : (mood == PandaMood.sleeping ? const Color(0xFFF472B6) : palette.accentTint);
      final blushPaint = Paint()
        ..color = blushColor.withValues(alpha: (isDark ? 0.22 : 0.16) * edgeAlpha)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, max(2.2, u * 0.042));
      canvas.drawOval(
        Rect.fromCenter(
          center: leftCenter.translate(-radius * 0.10, radius * 0.23),
          width: radius * 0.26,
          height: radius * 0.12,
        ),
        blushPaint,
      );
      canvas.drawOval(
        Rect.fromCenter(
          center: rightCenter.translate(radius * 0.10, radius * 0.23),
          width: radius * 0.26,
          height: radius * 0.12,
        ),
        blushPaint,
      );
    }

    // Soft optical glow behind eyes in Dark Mode
    if (isDark && mood != PandaMood.sleeping) {
      final glowPaint = Paint()
        ..color = palette.eyeGlow.withValues(
          alpha: (0.28 + kinematics.voicePulse * 0.14 + kinematics.joyEnergy * 0.12) * edgeAlpha,
        )
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, max(1.4, u * 0.028));
      canvas.drawCircle(leftCenter, radius * 0.155, glowPaint);
      canvas.drawCircle(rightCenter, radius * 0.155, glowPaint);
    }

    final eyeColor = palette.eyeColor.withValues(alpha: edgeAlpha);
    final fillPaint = Paint()
      ..color = eyeColor
      ..style = PaintingStyle.fill;

    final blinkScale = (1.0 - rig.blink * 0.90).clamp(0.10, 1.0);
    final capsuleW = radius * 0.185;
    final capsuleH = radius * 0.32;

    switch (mood) {
      // 1. Calm Friendly Idle — crisp welcoming vertical ovals with bright catchlight
      case PandaMood.eatingBamboo:
        for (final c in [leftCenter, rightCenter]) {
          _drawCapsuleEye(
            canvas: canvas,
            center: c,
            width: capsuleW,
            height: capsuleH * blinkScale,
            fillPaint: fillPaint,
            radius: radius,
            showCatchlight: blinkScale > 0.45,
          );
        }
        break;

      // 2. Deep Curious Thought — full bright rounded ovals gazing noticeably UP-RIGHT + violet halo
      case PandaMood.thinking:
        final thinkOpen = blinkScale.clamp(0.28, 1.0);
        final lookShift = Offset(radius * 0.11 + secondary * radius * 0.05, -radius * 0.13);
        for (final c in [leftCenter, rightCenter]) {
          _drawCapsuleEye(
            canvas: canvas,
            center: c + lookShift,
            width: radius * 0.21,
            height: radius * 0.27 * thinkOpen,
            fillPaint: fillPaint,
            radius: radius,
            showCatchlight: thinkOpen > 0.40,
            doubleCatchlight: true,
            primaryFraction: const Offset(0.18, -0.24),
          );
        }
        break;

      // 3. Speaking — warm smooth rounded smiling vocal eyes expanding smoothly with voice cadence
      case PandaMood.speaking:
        final pulse = kinematics.voicePulse;
        final speakW = radius * (0.24 + pulse * 0.035);
        final speakH = radius * (0.27 + pulse * 0.06) * blinkScale.clamp(0.22, 1.0);
        for (final c in [leftCenter, rightCenter]) {
          _drawSmoothJoyBeanEye(
            canvas: canvas,
            center: c,
            width: speakW,
            height: speakH,
            smileCurve: 0.16 + pulse * 0.06,
            fillPaint: fillPaint,
            radius: radius,
            doubleCatchlight: true,
          );
        }
        break;

      // 4. Listening — tall, wide, super-attentive glossy eyes with double catchlights + side arcs
      case PandaMood.listening:
        final listenScale = 1.06 + kinematics.voicePulse * 0.06;
        for (final c in [leftCenter, rightCenter]) {
          _drawCapsuleEye(
            canvas: canvas,
            center: c,
            width: capsuleW * 1.24 * listenScale,
            height: capsuleH * 1.14 * listenScale * blinkScale.clamp(0.24, 1.0),
            fillPaint: fillPaint,
            radius: radius,
            showCatchlight: blinkScale > 0.42,
            doubleCatchlight: true,
          );
        }
        break;

      // 5. In-lesson Warm Approval — plump friendly smooth smiling bean eyes + nod
      case PandaMood.approvingNod:
        final nodSoften = (kinematics.pitchRad.clamp(0.0, 0.40) / 0.40);
        final approveW = radius * (0.265 + nodSoften * 0.02);
        final approveH = radius * (0.26 - nodSoften * 0.025) * blinkScale.clamp(0.32, 1.0);
        for (final c in [leftCenter, rightCenter]) {
          _drawSmoothJoyBeanEye(
            canvas: canvas,
            center: c,
            width: approveW,
            height: approveH,
            smileCurve: 0.22 + nodSoften * 0.06,
            fillPaint: fillPaint,
            radius: radius,
            doubleCatchlight: true,
          );
        }
        break;

      // 6–12. 7 GENUINELY DISTINCT JOYFUL CELEBRATION EXPRESSIONS
      case PandaMood.happyJump:
        _drawHappyArchPair(
          canvas: canvas,
          leftCenter: leftCenter,
          rightCenter: rightCenter,
          radius: radius,
          eyeColor: eyeColor,
          joyEnergy: kinematics.joyEnergy,
          halfW: radius * 0.155,
          archH: radius * 0.175,
          strokeW: max(2.6, radius * 0.142),
        );
        break;

      case PandaMood.happyNod:
        // Plump beaming smooth smiling crescent-bean eyes!
        for (final c in [leftCenter, rightCenter]) {
          _drawSmoothJoyBeanEye(
            canvas: canvas,
            center: c.translate(0, -kinematics.joyEnergy * radius * 0.02),
            width: radius * 0.275,
            height: radius * 0.25,
            smileCurve: 0.26,
            fillPaint: fillPaint,
            radius: radius,
            doubleCatchlight: true,
          );
        }
        break;

      case PandaMood.happyWiggle:
        // Joyful laughing curved chevron eyes (> <) — super charming laugh!
        _drawLaughingChevrons(
          canvas: canvas,
          leftCenter: leftCenter,
          rightCenter: rightCenter,
          radius: radius,
          eyeColor: eyeColor,
          joyEnergy: kinematics.joyEnergy,
        );
        break;

      case PandaMood.happyBounceDouble:
        // Tall jubilant wide smile arches
        _drawHappyArchPair(
          canvas: canvas,
          leftCenter: leftCenter,
          rightCenter: rightCenter,
          radius: radius,
          eyeColor: eyeColor,
          joyEnergy: kinematics.joyEnergy,
          halfW: radius * 0.165,
          archH: radius * 0.195,
          strokeW: max(2.8, radius * 0.148),
        );
        break;

      case PandaMood.happySpinCheer:
        // Soaring joyful crescent arcs during 360° twirl
        _drawHappyArchPair(
          canvas: canvas,
          leftCenter: leftCenter,
          rightCenter: rightCenter,
          radius: radius,
          eyeColor: eyeColor,
          joyEnergy: kinematics.joyEnergy,
          halfW: radius * 0.15,
          archH: radius * 0.16,
          strokeW: max(2.5, radius * 0.135),
        );
        break;

      case PandaMood.happyFloat:
        // Serene wide blissful gentle smile arcs
        _drawHappyArchPair(
          canvas: canvas,
          leftCenter: leftCenter,
          rightCenter: rightCenter,
          radius: radius,
          eyeColor: eyeColor,
          joyEnergy: kinematics.joyEnergy,
          halfW: radius * 0.175,
          archH: radius * 0.125,
          strokeW: max(2.2, radius * 0.118),
        );
        break;

      case PandaMood.happyPeekCheer:
        // Big gleaming excited smiling oval eyes with bright double catchlights!
        for (final c in [leftCenter, rightCenter]) {
          _drawSmoothJoyBeanEye(
            canvas: canvas,
            center: c.translate(0, -radius * 0.02),
            width: radius * 0.275,
            height: radius * 0.30,
            smileCurve: 0.20,
            fillPaint: fillPaint,
            radius: radius,
            doubleCatchlight: true,
          );
        }
        break;

      // 13–18. 6 GENTLE, CARING, ZERO-FROWN EMPATHETIC EXPRESSIONS (soft rounded puppy eyes, NO harsh flat cuts!)
      case PandaMood.disapprovingShake:
        for (final isLeft in [true, false]) {
          final c = isLeft ? leftCenter : rightCenter;
          _drawSoftPuppyEye(
            canvas: canvas,
            center: c,
            width: radius * 0.22,
            height: radius * 0.27 * blinkScale.clamp(0.28, 1.0),
            tiltRad: isLeft ? -0.14 : 0.14,
            fillPaint: fillPaint,
            radius: radius,
          );
        }
        break;

      case PandaMood.sadSigh:
        // Gentle downward-tilted soft sigh eyes (soft rounded curves, zero anger)
        for (final isLeft in [true, false]) {
          final c = isLeft ? leftCenter : rightCenter;
          _drawSoftPuppyEye(
            canvas: canvas,
            center: c.translate(0, radius * 0.05),
            width: radius * 0.23,
            height: radius * 0.23 * blinkScale.clamp(0.24, 1.0),
            tiltRad: isLeft ? -0.18 : 0.18,
            fillPaint: fillPaint,
            radius: radius,
          );
        }
        break;

      case PandaMood.sadDroop:
        // Gentle downward-gazing puppy eyes with big bright specular dots
        for (final isLeft in [true, false]) {
          final c = isLeft ? leftCenter : rightCenter;
          _drawSoftPuppyEye(
            canvas: canvas,
            center: c.translate(0, radius * 0.11),
            width: radius * 0.22,
            height: radius * 0.24 * blinkScale.clamp(0.24, 1.0),
            tiltRad: isLeft ? -0.20 : 0.20,
            fillPaint: fillPaint,
            radius: radius,
          );
        }
        break;

      case PandaMood.sadWobble:
        // Soft hesitant eyes slightly closer together with gentle sympathetic tilt
        for (final isLeft in [true, false]) {
          final c = isLeft ? leftCenter : rightCenter;
          _drawSoftPuppyEye(
            canvas: canvas,
            center: c.translate(isLeft ? radius * 0.025 : -radius * 0.025, radius * 0.03),
            width: radius * 0.215,
            height: radius * 0.26 * blinkScale.clamp(0.26, 1.0),
            tiltRad: isLeft ? -0.12 : 0.12,
            fillPaint: fillPaint,
            radius: radius,
          );
        }
        break;

      case PandaMood.sadShrink:
        // Shy tucked-down smaller wide-eyed peek
        for (final c in [leftCenter, rightCenter]) {
          _drawCapsuleEye(
            canvas: canvas,
            center: c.translate(0, radius * 0.09),
            width: radius * 0.195,
            height: radius * 0.21 * blinkScale.clamp(0.26, 1.0),
            fillPaint: fillPaint,
            radius: radius,
            showCatchlight: true,
            doubleCatchlight: true,
          );
        }
        break;

      case PandaMood.noHappy:
        // Warm compassionate gentle eyes (zero anger, zero flat cut!)
        for (final isLeft in [true, false]) {
          final c = isLeft ? leftCenter : rightCenter;
          _drawSoftPuppyEye(
            canvas: canvas,
            center: c.translate(0, radius * 0.06),
            width: radius * 0.225,
            height: radius * 0.24 * blinkScale.clamp(0.24, 1.0),
            tiltRad: isLeft ? -0.16 : 0.16,
            fillPaint: fillPaint,
            radius: radius,
          );
        }
        break;

      // 19. Curious Discovery — wide bright eager eyes peeking slightly sideways with double glints
      case PandaMood.peekingCurious:
        final peekShift = Offset(secondary * radius * 0.07, -radius * 0.04);
        for (final c in [leftCenter, rightCenter]) {
          _drawCapsuleEye(
            canvas: canvas,
            center: c + peekShift,
            width: radius * 0.22,
            height: radius * 0.35 * blinkScale.clamp(0.22, 1.0),
            fillPaint: fillPaint,
            radius: radius,
            showCatchlight: blinkScale > 0.42,
            doubleCatchlight: true,
          );
        }
        break;

      // 20. Energized Ready Champion (`kungFu`) — bright big determined oval eyes with gleaming spark, ZERO frown!
      case PandaMood.kungFu:
        for (final c in [leftCenter, rightCenter]) {
          _drawEnergizedFocusEye(
            canvas: canvas,
            center: c,
            width: radius * 0.25,
            height: radius * 0.28 * blinkScale.clamp(0.32, 1.0),
            fillPaint: fillPaint,
            accentColor: palette.accentTint,
            radius: radius,
          );
        }
        break;

      // 21. Stylish Confident Gleam (`coolSunglasses`) — smooth rounded studio-lens eyes with crisp glass sheen!
      case PandaMood.coolSunglasses:
        for (final c in [leftCenter, rightCenter]) {
          _drawStylishLensEye(
            canvas: canvas,
            center: c,
            width: radius * 0.29,
            height: radius * 0.23,
            fillPaint: fillPaint,
            radius: radius,
          );
        }
        break;

      // 22. Cozy Relaxed Groove (`chillGaming`) — warm smiling thick mellow arcs with cyan glow (NEVER bored!)
      case PandaMood.chillGaming:
        final bob = action * radius * 0.022;
        final chillPaint = Paint()
          ..color = eyeColor
          ..style = PaintingStyle.stroke
          ..strokeWidth = max(2.6, radius * 0.135)
          ..strokeCap = StrokeCap.round;
        for (final c in [leftCenter, rightCenter]) {
          final cx = c.dx;
          final cy = c.dy + radius * 0.045 + bob;
          final halfW = radius * 0.16;
          final archH = radius * 0.105;
          final path = Path()
            ..moveTo(cx - halfW, cy)
            ..quadraticBezierTo(cx, cy - archH * 1.45, cx + halfW, cy);
          canvas.drawPath(path, chillPaint);
        }
        break;

      // 23. Pure Awe & Wonder (`surprised`) — HUGE gleaming circular eyes with crisp double catchlights!
      case PandaMood.surprised:
        final r = radius * 0.168 * (0.97 + (sin(rig.action * 2 * pi) * 0.5 + 0.5) * 0.08);
        for (final c in [leftCenter, rightCenter]) {
          final lifted = c.translate(0, -radius * 0.045);
          canvas.drawCircle(lifted, r, fillPaint);
          _drawCatchlights(
            canvas: canvas,
            center: lifted,
            eyeW: r * 2.0,
            eyeH: r * 2.0,
            radius: radius,
            doubleCatchlight: true,
          );
        }
        break;

      // 24. Peaceful Cozy Rest (`sleeping`) — gentle wide soft U-closed eyelids (never grumpy!)
      case PandaMood.sleeping:
        final sleepPaint = Paint()
          ..color = eyeColor.withValues(alpha: 0.86)
          ..style = PaintingStyle.stroke
          ..strokeWidth = max(2.1, radius * 0.105)
          ..strokeCap = StrokeCap.round;
        for (final c in [leftCenter, rightCenter]) {
          final cx = c.dx;
          final cy = c.dy + radius * 0.03;
          final halfW = radius * 0.145;
          final dipH = radius * 0.115;
          final path = Path()
            ..moveTo(cx - halfW, cy - dipH * 0.30)
            ..quadraticBezierTo(cx, cy + dipH * 1.15, cx + halfW, cy - dipH * 0.30);
          canvas.drawPath(path, sleepPaint);
        }
        break;
    }

    canvas.restore();
  }

  /// Crisp symmetrical catchlights (works beautifully on both Light Pearl & Dark Obsidian)
  void _drawCatchlights({
    required Canvas canvas,
    required Offset center,
    required double eyeW,
    required double eyeH,
    required double radius,
    required bool doubleCatchlight,
    Offset primaryFraction = const Offset(-0.18, -0.22),
  }) {
    final specularColor = isDark
        ? const Color(0xFF18181B).withValues(alpha: 0.30)
        : Colors.white.withValues(alpha: 0.92);
    final primaryR = max(1.0, min(eyeW, eyeH) * 0.175);
    canvas.drawCircle(
      center.translate(eyeW * primaryFraction.dx, eyeH * primaryFraction.dy),
      primaryR,
      Paint()..color = specularColor,
    );
    if (doubleCatchlight) {
      canvas.drawCircle(
        center.translate(eyeW * 0.18, eyeH * 0.16),
        max(0.75, primaryR * 0.52),
        Paint()..color = specularColor.withValues(alpha: isDark ? 0.24 : 0.78),
      );
    }
  }

  void _drawCapsuleEye({
    required Canvas canvas,
    required Offset center,
    required double width,
    required double height,
    required Paint fillPaint,
    required double radius,
    required bool showCatchlight,
    bool doubleCatchlight = false,
    Offset primaryFraction = const Offset(-0.18, -0.22),
  }) {
    final safeH = max(width * 0.22, height);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: center, width: width, height: safeH),
        Radius.circular(min(width, safeH) * 0.5),
      ),
      fillPaint,
    );
    if (showCatchlight) {
      _drawCatchlights(
        canvas: canvas,
        center: center,
        eyeW: width,
        eyeH: safeH,
        radius: radius,
        doubleCatchlight: doubleCatchlight,
        primaryFraction: primaryFraction,
      );
    }
  }

  /// Smooth, plump joyful oval-bean eye with soft rounded bottom smile (NO sharp corners or pointy notches!)
  void _drawSmoothJoyBeanEye({
    required Canvas canvas,
    required Offset center,
    required double width,
    required double height,
    required double smileCurve,
    required Paint fillPaint,
    required double radius,
    required bool doubleCatchlight,
  }) {
    final safeH = max(width * 0.55, height);
    final ovalRect = Rect.fromCenter(center: center, width: width, height: safeH);

    // Draw full plump rounded oval, then softly subtract only a smooth wide lower cheek curve
    // using Path.combine so corners stay organically rounded & welcoming like EVE!
    final baseOval = Path()..addOval(ovalRect);
    final cheekHeight = safeH * (0.55 + smileCurve);
    final cheekRect = Rect.fromCenter(
      center: Offset(center.dx, center.dy + safeH * (0.74 - smileCurve * 0.62)),
      width: width * 1.48,
      height: cheekHeight,
    );
    final cheekCut = Path()..addOval(cheekRect);
    final smoothBean = Path.combine(PathOperation.difference, baseOval, cheekCut);

    canvas.drawPath(smoothBean, fillPaint);
    _drawCatchlights(
      canvas: canvas,
      center: center.translate(0, -safeH * smileCurve * 0.35),
      eyeW: width,
      eyeH: safeH * 0.85,
      radius: radius,
      doubleCatchlight: doubleCatchlight,
    );
  }

  /// Joyful arched smile eyes (`^ ^`) with customizable fullness
  void _drawHappyArchPair({
    required Canvas canvas,
    required Offset leftCenter,
    required Offset rightCenter,
    required double radius,
    required Color eyeColor,
    required double joyEnergy,
    required double halfW,
    required double archH,
    required double strokeW,
  }) {
    final joyLift = joyEnergy * radius * 0.032;
    final joyStroke = Paint()
      ..color = eyeColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeW
      ..strokeCap = StrokeCap.round;

    for (final c in [leftCenter, rightCenter]) {
      final cx = c.dx;
      final cy = c.dy + radius * 0.055 - joyLift;
      final path = Path()
        ..moveTo(cx - halfW, cy)
        ..quadraticBezierTo(cx, cy - archH * 1.68, cx + halfW, cy);
      canvas.drawPath(path, joyStroke);
    }
  }

  /// Playful laughing curved chevron eyes (`> <`) for `happyWiggle`
  void _drawLaughingChevrons({
    required Canvas canvas,
    required Offset leftCenter,
    required Offset rightCenter,
    required double radius,
    required Color eyeColor,
    required double joyEnergy,
  }) {
    final strokeW = max(2.4, radius * 0.132);
    final paint = Paint()
      ..color = eyeColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeW
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final w = radius * 0.135;
    final h = radius * 0.118;
    final lift = -joyEnergy * radius * 0.022;

    final lx = leftCenter.dx;
    final ly = leftCenter.dy + lift;
    final leftPath = Path()
      ..moveTo(lx - w * 0.85, ly - h)
      ..quadraticBezierTo(lx + w * 0.95, ly, lx - w * 0.85, ly + h);
    canvas.drawPath(leftPath, paint);

    final rx = rightCenter.dx;
    final ry = rightCenter.dy + lift;
    final rightPath = Path()
      ..moveTo(rx + w * 0.85, ry - h)
      ..quadraticBezierTo(rx - w * 0.95, ry, rx + w * 0.85, ry + h);
    canvas.drawPath(rightPath, paint);
  }

  /// Friendly sleek rounded studio-lens eye with crisp diagonal glass sheen for `coolSunglasses`
  void _drawStylishLensEye({
    required Canvas canvas,
    required Offset center,
    required double width,
    required double height,
    required Paint fillPaint,
    required double radius,
  }) {
    final rrect = RRect.fromRectAndRadius(
      Rect.fromCenter(center: center, width: width, height: height),
      Radius.circular(height * 0.48),
    );
    canvas.drawRRect(rrect, fillPaint);

    // Crisp studio diagonal glass sheen inside each smooth rounded lens
    canvas.save();
    canvas.clipRRect(rrect);
    final sheenPaint = Paint()
      ..color = (isDark ? const Color(0xFF18181B) : Colors.white)
          .withValues(alpha: isDark ? 0.30 : 0.68)
      ..style = PaintingStyle.stroke
      ..strokeWidth = max(1.8, height * 0.22)
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(
      center.translate(-width * 0.26, height * 0.56),
      center.translate(width * 0.08, -height * 0.56),
      sheenPaint,
    );
    canvas.restore();
  }

  /// Bright energized determined eye with subtle glowing inner focus spark (ZERO frown or flat lid!)
  void _drawEnergizedFocusEye({
    required Canvas canvas,
    required Offset center,
    required double width,
    required double height,
    required Paint fillPaint,
    required Color accentColor,
    required double radius,
  }) {
    final safeH = max(width * 0.72, height);
    final rrect = RRect.fromRectAndRadius(
      Rect.fromCenter(center: center, width: width, height: safeH),
      Radius.circular(min(width, safeH) * 0.46),
    );
    canvas.drawRRect(rrect, fillPaint);
    // Warm energetic accent ring glint inside lower iris + crisp white catchlight on top
    canvas.drawCircle(
      center.translate(0, safeH * 0.12),
      min(width, safeH) * 0.16,
      Paint()..color = accentColor.withValues(alpha: isDark ? 0.48 : 0.62),
    );
    _drawCatchlights(
      canvas: canvas,
      center: center,
      eyeW: width,
      eyeH: safeH,
      radius: radius,
      doubleCatchlight: true,
    );
  }

  /// Gentle, warm rounded puppy-eye for caring/empathetic moments (ZERO flat cut, ZERO anger!)
  void _drawSoftPuppyEye({
    required Canvas canvas,
    required Offset center,
    required double width,
    required double height,
    required double tiltRad,
    required Paint fillPaint,
    required double radius,
  }) {
    final safeH = max(width * 0.68, height);
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(tiltRad);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset.zero, width: width, height: safeH),
        Radius.circular(min(width, safeH) * 0.5),
      ),
      fillPaint,
    );
    _drawCatchlights(
      canvas: canvas,
      center: Offset.zero,
      eyeW: width,
      eyeH: safeH,
      radius: radius,
      doubleCatchlight: true,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant OraOrbPainter oldDelegate) =>
      oldDelegate.mood != mood ||
      oldDelegate.isDark != isDark ||
      oldDelegate.voiceDrive?.amplitude != voiceDrive?.amplitude ||
      oldDelegate.voiceDrive?.lowBand != voiceDrive?.lowBand ||
      oldDelegate.voiceDrive?.midBand != voiceDrive?.midBand ||
      oldDelegate.voiceDrive?.highBand != voiceDrive?.highBand ||
      oldDelegate.voiceDrive?.isSpeaking != voiceDrive?.isSpeaking ||
      oldDelegate.rig.breathe != rig.breathe ||
      oldDelegate.rig.action != rig.action ||
      oldDelegate.rig.secondary != rig.secondary ||
      oldDelegate.rig.blink != rig.blink ||
      oldDelegate.rig.particle != rig.particle;
}

class _OraSpherePalette {
  final List<Color> bodyStops;
  final double keyHighlightAlpha;
  final Color accentTint;
  final double bounceAlpha;
  final Color fresnelRim;
  final double fresnelAlpha;
  final Color innerBottomShadow;
  final Color outerHairline;
  final Color eyeColor;
  final Color eyeGlow;
  final Color shadowOuter;
  final Color shadowCore;

  const _OraSpherePalette({
    required this.bodyStops,
    required this.keyHighlightAlpha,
    required this.accentTint,
    required this.bounceAlpha,
    required this.fresnelRim,
    required this.fresnelAlpha,
    required this.innerBottomShadow,
    required this.outerHairline,
    required this.eyeColor,
    required this.eyeGlow,
    required this.shadowOuter,
    required this.shadowCore,
  });

  factory _OraSpherePalette.forMood({
    required PandaMood mood,
    required bool isDark,
  }) {
    final Color accent = switch (mood) {
      PandaMood.speaking => const Color(0xFF059669), // Calm Studio Emerald
      PandaMood.listening => const Color(0xFF0284C7), // Crisp Studio Sky
      PandaMood.thinking => const Color(0xFF7C3AED), // Thoughtful Studio Violet
      PandaMood.approvingNod => const Color(0xFF10B981), // Warm Confirming Emerald-Mint
      PandaMood.disapprovingShake => const Color(0xFFE11D48), // Soft Coaching Rose
      PandaMood.happyJump => const Color(0xFFEAB308), // Radiant Brushed Gold
      PandaMood.happyNod => const Color(0xFFF59E0B), // Warm Proud Gold
      PandaMood.happyWiggle => const Color(0xFFFB923C), // Joyful Apricot Gold
      PandaMood.happyBounceDouble => const Color(0xFFEAB308), // Sunlit Gold
      PandaMood.happySpinCheer => const Color(0xFF10B981), // Champagne Emerald
      PandaMood.happyFloat => const Color(0xFFFACC15), // Luminous Champagne Gold
      PandaMood.happyPeekCheer => const Color(0xFF38BDF8), // Joyful Sky Spark
      PandaMood.sadSigh => const Color(0xFF64748B), // Quiet Slate Blue
      PandaMood.sadDroop => const Color(0xFF71717A), // Soft Empathetic Zinc
      PandaMood.sadWobble => const Color(0xFFE11D48), // Warm Soft Rose
      PandaMood.sadShrink => const Color(0xFF8B5CF6), // Gentle Shy Violet-Slate
      PandaMood.kungFu => const Color(0xFFEA580C), // Heroic Ember
      PandaMood.surprised => const Color(0xFF0D9488), // Bright Studio Teal
      PandaMood.chillGaming => const Color(0xFF06B6D4), // Cozy Flow Cyan
      PandaMood.noHappy => const Color(0xFF71717A), // Muted Zinc
      PandaMood.sleeping => const Color(0xFF818CF8), // Cozy Rest Indigo
      PandaMood.peekingCurious => const Color(0xFF0284C7), // Curious Sky
      PandaMood.coolSunglasses => const Color(0xFF3B82F6), // Sleek Studio Cobalt
      PandaMood.eatingBamboo => const Color(0xFF10B981), // Soft Warm Sage
    };

    final isQuietAccent = mood == PandaMood.sleeping || mood.isDefeat;

    if (isDark) {
      return _OraSpherePalette(
        bodyStops: const [
          Color(0xFF4B4E59),
          Color(0xFF272930),
          Color(0xFF16171C),
          Color(0xFF0D0E12),
        ],
        keyHighlightAlpha: 0.34,
        accentTint: accent,
        bounceAlpha: isQuietAccent ? 0.18 : 0.28,
        fresnelRim: const Color(0xFFFAFAFA),
        fresnelAlpha: 0.42,
        innerBottomShadow: const Color(0x55000000),
        outerHairline: const Color(0x42FAFAFA),
        eyeColor: const Color(0xFFFAFAFA),
        eyeGlow: const Color(0xFFFAFAFA),
        shadowOuter: const Color(0x48000000),
        shadowCore: const Color(0x66000000),
      );
    }

    return _OraSpherePalette(
      bodyStops: const [
        Color(0xFFFFFFFF),
        Color(0xFFF3F4F7),
        Color(0xFFDADDE5),
        Color(0xFFB5BAC6),
      ],
      keyHighlightAlpha: 0.86,
      accentTint: accent,
      bounceAlpha: isQuietAccent ? 0.14 : 0.21,
      fresnelRim: const Color(0xFFFFFFFF),
      fresnelAlpha: 0.88,
      innerBottomShadow: const Color(0x2218181B),
      outerHairline: const Color(0x2818181B),
      eyeColor: const Color(0xFF18181B),
      eyeGlow: accent,
      shadowOuter: const Color(0x1E09090B),
      shadowCore: const Color(0x2209090B),
    );
  }
}
