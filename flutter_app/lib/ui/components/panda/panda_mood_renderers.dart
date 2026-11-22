import 'dart:math';
import 'package:flutter/material.dart';
import 'panda_rig_primitives.dart';

class PandaRigState {
  final double breathe; // 0..1 smooth sinusoidal breathing
  final double action; // 0..1 primary mood animation cycle
  final double secondary; // 0..1 secondary subtle sway / head tilt / look scan
  final double blink; // 0..1 natural eyelid blink spike
  final double particle; // 0..1 continuous linear particle/glint cycle

  const PandaRigState({
    required this.breathe,
    required this.action,
    required this.secondary,
    required this.blink,
    required this.particle,
  });
}

/// 1. EATING BAMBOO — Chubby sitting baby panda munching a green bamboo stalk!
void drawEatingBambooPanda(Canvas canvas, Size size, PandaRigState rig) {
  final w = size.width;
  final h = size.height;
  final u = min(w, h);
  final stroke = inkStrokePaint(u);

  final chewWave = sin(rig.action * 2 * pi);
  final chewUp = chewWave * 0.5 + 0.5;
  final breathWave = sin(rig.breathe * 2 * pi);
  final breathDy = breathWave * u * 0.005;

  // Ground shadow
  canvas.drawOval(
    Rect.fromLTWH(w * 0.16, h * 0.78, w * 0.66, h * 0.13),
    Paint()..color = Colors.black.withValues(alpha: 0.11),
  );

  // Fluffy little white pom-pom tail
  withPivotRotate(canvas, breathWave * 3.0, Offset(w * 0.25, h * 0.74), () {
    final tx = w * 0.21;
    final ty = h * 0.75;
    final tr = u * 0.055;
    canvas.drawCircle(Offset(tx, ty), tr, Paint()..color = PandaPalette.furLight);
    canvas.drawCircle(Offset(tx - tr * 0.45, ty - tr * 0.25), tr * 0.75, Paint()..color = PandaPalette.furLight);
    canvas.drawCircle(Offset(tx, ty), tr, stroke);
  });

  // Chubby round mochi sitting body
  final bodyCx = w * 0.44;
  final bodyCy = h * 0.68 + breathDy;
  final bodyRx = u * 0.24;
  final bodyRy = u * 0.20;
  final bodyRect = Rect.fromLTWH(bodyCx - bodyRx, bodyCy - bodyRy, bodyRx * 2, bodyRy * 2);
  canvas.drawOval(
    bodyRect,
    Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [PandaPalette.furLight, PandaPalette.furCream],
      ).createShader(bodyRect),
  );

  // Black panda shoulder wrap band
  final shoulderBand = Path()
    ..moveTo(bodyCx - bodyRx * 0.94, bodyCy - bodyRy * 0.45)
    ..quadraticBezierTo(bodyCx, bodyCy - bodyRy * 0.12, bodyCx + bodyRx * 0.94, bodyCy - bodyRy * 0.48)
    ..lineTo(bodyCx + bodyRx * 0.85, bodyCy - bodyRy * 0.88)
    ..quadraticBezierTo(bodyCx, bodyCy - bodyRy * 0.64, bodyCx - bodyRx * 0.85, bodyCy - bodyRy * 0.88)
    ..close();
  canvas.drawPath(shoulderBand, Paint()..color = PandaPalette.darkFur);
  canvas.drawOval(bodyRect, stroke);

  // Back-right chubby dark hind foot
  drawChubbyPaw(
    canvas,
    center: Offset(w * 0.70, h * 0.77),
    rx: u * 0.088,
    ry: u * 0.10,
    angleDeg: 18,
    unit: u,
  );

  // Articulated chubby mochi head
  final headCx = w * 0.49;
  final headCy = h * 0.42 + breathDy + chewUp * u * 0.008;
  final headRx = u * 0.255;
  final headRy = u * 0.215;
  final headTilt = -2.5 + chewWave * 1.4;

  withPivotRotate(canvas, headTilt, Offset(headCx, headCy + headRy * 0.5), () {
    drawPandaEar(
      canvas,
      center: Offset(headCx - headRx * 0.78, headCy - headRy * 0.68),
      radiusX: u * 0.072,
      radiusY: u * 0.068,
      angleDeg: -28 - chewWave * 1.6,
      unit: u,
    );
    drawPandaEar(
      canvas,
      center: Offset(headCx + headRx * 0.66, headCy - headRy * 0.74),
      radiusX: u * 0.068,
      radiusY: u * 0.064,
      angleDeg: 22 + chewWave * 1.4,
      unit: u,
    );

    drawMochiHeadBase(canvas, headCx, headCy, headRx, headRy, u, cheekPuff: chewUp * 0.85);
    drawCheekBlush(
      canvas,
      headCx + headRx * 0.08,
      headCy,
      headRx,
      headRy,
      alpha: 0.62,
      offsetXFrac: 0.56,
      offsetYFrac: 0.28,
    );

    final happyMunch = sin(rig.secondary * 2 * pi) > 0.76;
    drawPandaEyes(
      canvas,
      cx: headCx + headRx * 0.11,
      cy: headCy,
      rx: headRx * 0.94,
      ry: headRy,
      unit: u,
      expression: happyMunch ? EyeExpression.happyArc : EyeExpression.wideCurious,
      blinkAmount: rig.blink,
      lookX: 0.22,
      lookY: -0.10,
      patchOffsetXFrac: 0.40,
      patchOffsetYFrac: 0.04,
    );

    drawPandaSnout(
      canvas,
      cx: headCx + headRx * 0.14,
      cy: headCy,
      rx: headRx,
      ry: headRy,
      unit: u,
      mouthStyle: MouthStyle.chewingMunch,
      chewPhase: rig.action,
      yFrac: 0.24,
    );
  });

  // Thick segmented juicy green Bamboo Stalk
  final bamX = w * 0.62;
  final bamTop = h * 0.53 + breathDy * 0.3;
  final bamW = u * 0.135;
  final bamH = u * 0.30;

  withPivotRotate(canvas, 6.0, Offset(bamX, bamTop + bamH * 0.7), () {
    final bamPath = Path()
      ..moveTo(bamX - bamW * 0.46, bamTop + bamW * 0.18)
      ..quadraticBezierTo(bamX - bamW * 0.12, bamTop + bamW * 0.34, bamX + bamW * 0.10, bamTop + bamW * 0.14)
      ..quadraticBezierTo(bamX + bamW * 0.34, bamTop + bamW * 0.04, bamX + bamW * 0.48, bamTop + bamW * 0.20)
      ..lineTo(bamX + bamW * 0.44, bamTop + bamH)
      ..quadraticBezierTo(bamX, bamTop + bamH + u * 0.022, bamX - bamW * 0.44, bamTop + bamH)
      ..close();
    canvas.drawPath(
      bamPath,
      Paint()
        ..shader = const LinearGradient(
          colors: [PandaPalette.bambooDark, PandaPalette.bambooMain, PandaPalette.bambooLight],
        ).createShader(Rect.fromLTRB(bamX - bamW * 0.5, bamTop, bamX + bamW * 0.5, bamTop + bamH)),
    );
    canvas.drawOval(
      Rect.fromLTWH(bamX - bamW * 0.38, bamTop + bamW * 0.10, bamW * 0.76, bamW * 0.20),
      Paint()..color = PandaPalette.bambooInside,
    );
    canvas.drawLine(
      Offset(bamX - bamW * 0.45, bamTop + bamH * 0.52),
      Offset(bamX + bamW * 0.45, bamTop + bamH * 0.50),
      Paint()
        ..color = PandaPalette.bambooDark
        ..strokeWidth = max(u * 0.017, 1.8)
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawPath(bamPath, stroke);

    drawBambooLeaf(
      canvas,
      origin: Offset(bamX + bamW * 0.40, bamTop + bamH * 0.50),
      length: u * 0.11,
      angleDeg: -28 + breathWave * 3.0,
      unit: u,
    );
  });

  // Front chubby dark paws holding bamboo steady
  drawChubbyPaw(
    canvas,
    center: Offset(w * 0.53, h * 0.65 + breathDy * 0.3),
    rx: u * 0.088,
    ry: u * 0.056,
    angleDeg: 16,
    unit: u,
  );
  drawChubbyPaw(
    canvas,
    center: Offset(w * 0.68, h * 0.64 + breathDy * 0.3),
    rx: u * 0.062,
    ry: u * 0.050,
    angleDeg: -18,
    unit: u,
  );

  // Front-left chubby dark hind foot
  drawChubbyPaw(
    canvas,
    center: Offset(w * 0.50, h * 0.79),
    rx: u * 0.105,
    ry: u * 0.082,
    angleDeg: -16,
    unit: u,
  );
}

/// 2. NO HAPPY — Ultra-chubby round mochi panda in Khaki Bucket Hat, grumpy brows, steam puffs!
void drawNoHappyPanda(Canvas canvas, Size size, PandaRigState rig) {
  final w = size.width;
  final h = size.height;
  final u = min(w, h);
  final stroke = inkStrokePaint(u);

  final huff = 0.5 - 0.5 * cos(rig.action * 2 * pi);
  final tremble = sin(rig.action * 8 * pi) * u * 0.006 * huff;
  final cx = w * 0.5 + tremble;

  // Ground shadow oval
  canvas.drawOval(
    Rect.fromLTWH(w * 0.20, h * 0.83, w * 0.60, h * 0.09),
    Paint()..color = Colors.black.withValues(alpha: 0.15),
  );

  // Stubby legs
  drawChubbyPaw(canvas, center: Offset(cx - u * 0.14, h * 0.82), rx: u * 0.095, ry: u * 0.072, angleDeg: -8, unit: u);
  drawChubbyPaw(canvas, center: Offset(cx + u * 0.14, h * 0.82), rx: u * 0.095, ry: u * 0.072, angleDeg: 8, unit: u);

  // Plump belly + flaring stubby arms
  final bodyCy = h * 0.69 - huff * u * 0.012;
  final bodyRx = u * (0.245 + huff * 0.014);
  final bodyRy = u * (0.185 + huff * 0.008);
  final armFlare = huff * 12.0;

  drawChubbyPaw(canvas, center: Offset(cx - bodyRx * 1.02, bodyCy + u * 0.01), rx: u * 0.082, ry: u * 0.115, angleDeg: 22 + armFlare, unit: u);
  drawChubbyPaw(canvas, center: Offset(cx + bodyRx * 1.02, bodyCy + u * 0.01), rx: u * 0.082, ry: u * 0.115, angleDeg: -22 - armFlare, unit: u);

  final bodyRect = Rect.fromLTWH(cx - bodyRx, bodyCy - bodyRy, bodyRx * 2, bodyRy * 2);
  canvas.drawOval(
    bodyRect,
    Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [PandaPalette.furLight, PandaPalette.furCream],
      ).createShader(bodyRect),
  );

  final chestBand = Path()
    ..moveTo(cx - bodyRx * 0.96, bodyCy - bodyRy * 0.18)
    ..quadraticBezierTo(cx, bodyCy - bodyRy * 0.34, cx + bodyRx * 0.96, bodyCy - bodyRy * 0.18)
    ..lineTo(cx + bodyRx * 0.84, bodyCy - bodyRy * 0.96)
    ..lineTo(cx - bodyRx * 0.84, bodyCy - bodyRy * 0.96)
    ..close();
  canvas.drawPath(chestBand, Paint()..color = PandaPalette.darkFur);
  canvas.drawOval(bodyRect, stroke);

  // Articulated chubby head + Khaki Bucket Hat
  final headCy = h * 0.45 - huff * u * 0.018;
  final headRx = u * 0.27;
  final headRy = u * 0.21;
  final headTilt = sin(rig.secondary * 2 * pi) * 2.6 - huff * 2.2;

  withPivotRotate(canvas, headTilt, Offset(cx, headCy + headRy * 0.6), () {
    drawPandaEar(
      canvas,
      center: Offset(cx - headRx * 0.82, headCy - headRy * 0.72),
      radiusX: u * 0.070,
      radiusY: u * 0.068,
      angleDeg: -32 - huff * 9,
      unit: u,
    );
    drawPandaEar(
      canvas,
      center: Offset(cx + headRx * 0.82, headCy - headRy * 0.76),
      radiusX: u * 0.066,
      radiusY: u * 0.064,
      angleDeg: 28 + huff * 9,
      unit: u,
    );

    drawMochiHeadBase(canvas, cx, headCy, headRx, headRy, u, cheekPuff: huff * 0.45);

    final glareX = sin(rig.secondary * 2 * pi) * 0.32;
    drawPandaEyes(
      canvas,
      cx: cx,
      cy: headCy + headRy * 0.06,
      rx: headRx,
      ry: headRy,
      unit: u,
      expression: EyeExpression.grumpy,
      blinkAmount: rig.blink,
      lookX: glareX,
      lookY: 0.08,
      patchOffsetXFrac: 0.40,
      patchOffsetYFrac: 0.06,
    );

    drawPandaSnout(
      canvas,
      cx: cx,
      cy: headCy + headRy * 0.04,
      rx: headRx,
      ry: headRy,
      unit: u,
      mouthStyle: MouthStyle.grumpyPout,
      yFrac: 0.26,
    );

    drawKhakiBucketHat(
      canvas,
      cx: cx,
      topY: headCy - headRy * 0.86,
      rx: headRx * 0.94,
      ry: headRy * 0.82,
      unit: u,
      tiltDeg: -7 + huff * 3,
    );
  });

  // Rising grumpy steam puffs
  final steamT1 = rig.particle;
  final steamT2 = (rig.particle + 0.5) % 1.0;
  final a1 = sin(steamT1 * pi).clamp(0.0, 1.0);
  final a2 = sin(steamT2 * pi).clamp(0.0, 1.0);
  drawStoryPuffCloud(
    canvas,
    Offset(w * 0.30, h * 0.17 - steamT1 * u * 0.085),
    u * 0.030,
    PandaPalette.steamTint.withValues(alpha: 0.55 * a1),
    PandaPalette.ink.withValues(alpha: 0.72 * a1),
    u,
  );
  drawStoryPuffCloud(
    canvas,
    Offset(w * 0.72, h * 0.18 - steamT2 * u * 0.085),
    u * 0.025,
    PandaPalette.steamTint.withValues(alpha: 0.55 * a2),
    PandaPalette.ink.withValues(alpha: 0.72 * a2),
    u,
  );
}

/// 3. COOL SUNGLASSES — Brown Hoodie, folded arms, Wayfarer sunglasses with sweeping glint!
void drawCoolSunglassesPanda(Canvas canvas, Size size, PandaRigState rig) {
  final w = size.width;
  final h = size.height;
  final u = min(w, h);
  final stroke = inkStrokePaint(u);

  final swagger = sin(rig.action * 2 * pi);
  final breathDy = sin(rig.breathe * 2 * pi) * u * 0.008;
  final cx = w * 0.50;

  // Ground shadow line
  canvas.drawLine(
    Offset(w * 0.25, h * 0.88),
    Offset(w * 0.75, h * 0.88),
    Paint()
      ..color = PandaPalette.ink.withValues(alpha: 0.5)
      ..strokeWidth = max(u * 0.016, 1.8)
      ..strokeCap = StrokeCap.round,
  );

  // Stubby legs
  final leftLegRRect = RRect.fromRectAndRadius(
    Rect.fromLTWH(cx - u * 0.175, h * 0.74, u * 0.135, u * 0.145),
    Radius.circular(u * 0.05),
  );
  final rightLegRRect = RRect.fromRectAndRadius(
    Rect.fromLTWH(cx + u * 0.04, h * 0.74, u * 0.135, u * 0.145),
    Radius.circular(u * 0.05),
  );
  canvas.drawRRect(leftLegRRect, Paint()..color = PandaPalette.darkFur);
  canvas.drawRRect(leftLegRRect, stroke);
  canvas.drawRRect(rightLegRRect, Paint()..color = PandaPalette.darkFur);
  canvas.drawRRect(rightLegRRect, stroke);

  // Peeking white belly
  final bellyRect = Rect.fromLTWH(cx - u * 0.175, h * 0.67, u * 0.35, u * 0.12);
  canvas.drawOval(bellyRect, Paint()..color = PandaPalette.furCream);
  canvas.drawOval(bellyRect, stroke);

  // Brown Pullover Hoodie body
  final hoodTop = h * 0.49 + breathDy;
  final hoodPath = Path()
    ..moveTo(cx - u * 0.19, hoodTop)
    ..cubicTo(cx - u * 0.24, hoodTop + u * 0.08, cx - u * 0.23, hoodTop + u * 0.20, cx - u * 0.20, hoodTop + u * 0.24)
    ..quadraticBezierTo(cx, hoodTop + u * 0.265, cx + u * 0.20, hoodTop + u * 0.24)
    ..cubicTo(cx + u * 0.23, hoodTop + u * 0.20, cx + u * 0.24, hoodTop + u * 0.08, cx + u * 0.19, hoodTop)
    ..close();
  canvas.drawPath(
    hoodPath,
    Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [PandaPalette.hoodieLight, PandaPalette.hoodieMain, PandaPalette.hoodieDark],
      ).createShader(Rect.fromLTRB(cx - u * 0.24, hoodTop, cx + u * 0.24, hoodTop + u * 0.26)),
  );
  canvas.drawLine(
    Offset(cx - u * 0.12, hoodTop + u * 0.22),
    Offset(cx + u * 0.12, hoodTop + u * 0.22),
    Paint()
      ..color = PandaPalette.hoodieDark
      ..strokeWidth = max(u * 0.015, 1.6)
      ..strokeCap = StrokeCap.round,
  );
  canvas.drawPath(hoodPath, stroke);

  // Bunched hoodie collar
  final collarPath = Path()
    ..moveTo(cx - u * 0.21, hoodTop + u * 0.02)
    ..quadraticBezierTo(cx, hoodTop + u * 0.09, cx + u * 0.21, hoodTop + u * 0.02)
    ..quadraticBezierTo(cx + u * 0.22, hoodTop - u * 0.04, cx, hoodTop - u * 0.02)
    ..quadraticBezierTo(cx - u * 0.22, hoodTop - u * 0.04, cx - u * 0.21, hoodTop + u * 0.02)
    ..close();
  canvas.drawPath(collarPath, Paint()..color = PandaPalette.hoodieMain);
  canvas.drawPath(collarPath, stroke);

  // Crossed hoodie arms
  final armLift = -swagger * u * 0.008;
  withPivotRotate(canvas, -10, Offset(cx + u * 0.06, hoodTop + u * 0.14 + armLift), () {
    final rr = RRect.fromRectAndRadius(
      Rect.fromLTWH(cx - u * 0.11, hoodTop + u * 0.09 + armLift, u * 0.34, u * 0.095),
      Radius.circular(u * 0.048),
    );
    canvas.drawRRect(rr, Paint()..color = PandaPalette.hoodieMain);
    canvas.drawRRect(rr, stroke);
  });
  withPivotRotate(canvas, 11, Offset(cx - u * 0.05, hoodTop + u * 0.14 + armLift), () {
    final rr = RRect.fromRectAndRadius(
      Rect.fromLTWH(cx - u * 0.23, hoodTop + u * 0.095 + armLift, u * 0.34, u * 0.095),
      Radius.circular(u * 0.048),
    );
    canvas.drawRRect(rr, Paint()..color = PandaPalette.hoodieLight);
    canvas.drawRRect(rr, stroke);
  });
  drawChubbyPaw(
    canvas,
    center: Offset(cx + u * 0.09, hoodTop + u * 0.115 + armLift),
    rx: u * 0.045,
    ry: u * 0.036,
    angleDeg: -15,
    unit: u,
  );

  // Articulated cool-nodding head + Wayfarer sunglasses
  final headCx = cx;
  final headCy = h * 0.36 + breathDy - swagger * u * 0.012;
  final headRx = u * 0.235;
  final headRy = u * 0.195;
  final headTilt = -5.0 + swagger * 5.5;

  withPivotRotate(canvas, headTilt, Offset(headCx, headCy + headRy * 0.7), () {
    drawPandaEar(canvas, center: Offset(headCx - headRx * 0.80, headCy - headRy * 0.76), radiusX: u * 0.066, radiusY: u * 0.062, angleDeg: -26, unit: u);
    drawPandaEar(canvas, center: Offset(headCx + headRx * 0.76, headCy - headRy * 0.80), radiusX: u * 0.066, radiusY: u * 0.062, angleDeg: 24, unit: u);

    drawMochiHeadBase(canvas, headCx, headCy, headRx, headRy, u);
    drawCheekBlush(canvas, headCx, headCy, headRx, headRy, alpha: 0.45, offsetXFrac: 0.64, offsetYFrac: 0.26);

    drawPandaSnout(
      canvas,
      cx: headCx + headRx * 0.04,
      cy: headCy,
      rx: headRx,
      ry: headRy,
      unit: u,
      mouthStyle: MouthStyle.coolSmirk,
      yFrac: 0.22,
    );

    final gy = headCy - headRy * 0.06;
    final lensW = headRx * 0.82;
    final lensH = headRy * 0.56;
    final bridgeW = headRx * 0.18;

    withPivotRotate(canvas, -4, Offset(headCx, gy), () {
      final leftOrigin = Offset(headCx - bridgeW * 0.5 - lensW, gy - lensH * 0.48);
      final rightOrigin = Offset(headCx + bridgeW * 0.5, gy - lensH * 0.48);

      canvas.drawLine(
        Offset(headCx - bridgeW * 0.8, gy - lensH * 0.24),
        Offset(headCx + bridgeW * 0.8, gy - lensH * 0.24),
        Paint()
          ..color = PandaPalette.glassesLens
          ..strokeWidth = max(u * 0.028, 3.0)
          ..strokeCap = StrokeCap.round,
      );

      final lensRadius = Radius.elliptical(lensH * 0.36, lensH * 0.45);
      canvas.drawRRect(
        RRect.fromRectAndRadius(Rect.fromLTWH(leftOrigin.dx, leftOrigin.dy, lensW, lensH), lensRadius),
        Paint()..color = PandaPalette.glassesLens,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(Rect.fromLTWH(rightOrigin.dx, rightOrigin.dy, lensW, lensH), lensRadius),
        Paint()..color = PandaPalette.glassesLens,
      );

      // Sweeping diagonal white specular glint
      final glintPos = rig.particle * 2.2 - 0.4;
      if (glintPos >= -0.15 && glintPos <= 1.15) {
        for (final origin in [leftOrigin, rightOrigin]) {
          final gx = origin.dx + glintPos * lensW;
          canvas.save();
          canvas.clipRect(Rect.fromLTRB(origin.dx + 2, origin.dy + 2, origin.dx + lensW - 2, origin.dy + lensH - 2));
          canvas.drawLine(
            Offset(gx - lensH * 0.35, origin.dy + lensH),
            Offset(gx + lensH * 0.35, origin.dy),
            Paint()
              ..color = Colors.white.withValues(alpha: 0.72)
              ..strokeWidth = max(u * 0.024, 2.2)
              ..strokeCap = StrokeCap.round,
          );
          canvas.restore();
        }
      }

      // Subtle static lens highlights
      final hiPaint = Paint()
        ..color = Colors.white.withValues(alpha: 0.25)
        ..strokeWidth = max(u * 0.012, 1.4)
        ..strokeCap = StrokeCap.round;
      canvas.drawLine(
        Offset(leftOrigin.dx + lensW * 0.18, leftOrigin.dy + lensH * 0.25),
        Offset(leftOrigin.dx + lensW * 0.42, leftOrigin.dy + lensH * 0.25),
        hiPaint,
      );
      canvas.drawLine(
        Offset(rightOrigin.dx + lensW * 0.18, rightOrigin.dy + lensH * 0.25),
        Offset(rightOrigin.dx + lensW * 0.42, rightOrigin.dy + lensH * 0.25),
        hiPaint,
      );
    });
  });

  // Twinkling sparkles + outlined mini hearts
  final pulse = 0.80 + 0.25 * sin(rig.particle * 2 * pi);
  drawStorySparkle(canvas, Offset(w * 0.82, h * 0.28), u * 0.056 * pulse, PandaPalette.goldStar, u);
  drawStorySparkle(canvas, Offset(w * 0.85, h * 0.46), u * 0.036 * (1.5 - pulse * 0.5), PandaPalette.furCream, u);
  drawStorySparkle(canvas, Offset(w * 0.16, h * 0.26), u * 0.038 * pulse, PandaPalette.goldStar.withValues(alpha: 0.85), u);
  drawStoryHeart(canvas, Offset(w * 0.17, h * 0.62 - swagger * u * 0.02), u * 0.030, PandaPalette.ink.withValues(alpha: 0.72), u, outlineOnly: true);
  drawStoryHeart(canvas, Offset(w * 0.83, h * 0.68 + swagger * u * 0.02), u * 0.026, PandaPalette.ink.withValues(alpha: 0.72), u, outlineOnly: true);
}

/// 4. CHILL GAMING — Chubby panda lounging back on fluffy pillow playing handheld!
void drawChillGamingPanda(Canvas canvas, Size size, PandaRigState rig) {
  final w = size.width;
  final h = size.height;
  final u = min(w, h);
  final stroke = inkStrokePaint(u);

  final tapWave = sin(rig.action * 2 * pi);
  final breathDy = sin(rig.breathe * 2 * pi) * u * 0.008;

  // Floor baseline
  canvas.drawLine(
    Offset(w * 0.06, h * 0.84),
    Offset(w * 0.94, h * 0.84),
    Paint()
      ..color = PandaPalette.ink.withValues(alpha: 0.65)
      ..strokeWidth = max(u * 0.018, 1.8)
      ..strokeCap = StrokeCap.round,
  );

  // Plush cream pillow
  final pillowPath = Path()
    ..moveTo(w * 0.15, h * 0.78)
    ..cubicTo(w * 0.13, h * 0.55, w * 0.25, h * 0.44, w * 0.52, h * 0.45)
    ..cubicTo(w * 0.78, h * 0.44, w * 0.91, h * 0.52, w * 0.87, h * 0.76)
    ..cubicTo(w * 0.85, h * 0.85, w * 0.68, h * 0.86, w * 0.50, h * 0.84)
    ..cubicTo(w * 0.32, h * 0.86, w * 0.16, h * 0.85, w * 0.15, h * 0.78)
    ..close();
  canvas.drawPath(
    pillowPath,
    Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [PandaPalette.pillowMain, PandaPalette.pillowShade],
      ).createShader(Rect.fromLTRB(0, h * 0.44, w, h * 0.86)),
  );
  final creasePaint = Paint()
    ..color = PandaPalette.ink.withValues(alpha: 0.35)
    ..strokeWidth = u * 0.012
    ..strokeCap = StrokeCap.round;
  canvas.drawLine(Offset(w * 0.72, h * 0.60), Offset(w * 0.83, h * 0.56), creasePaint);
  canvas.drawLine(Offset(w * 0.73, h * 0.70), Offset(w * 0.84, h * 0.72), creasePaint);
  canvas.drawPath(pillowPath, stroke);

  for (final pt in [Offset(w * 0.88, h * 0.56), Offset(w * 0.85, h * 0.82)]) {
    canvas.drawCircle(pt, u * 0.024, Paint()..color = PandaPalette.pillowMain);
    canvas.drawCircle(pt, u * 0.024, inkStrokePaint(u, weight: 0.015));
  }

  // Lounging belly
  final bodyCx = w * 0.44;
  final bodyCy = h * 0.70 + breathDy;
  final bodyRx = u * 0.24;
  final bodyRy = u * 0.175;
  final bodyRect = Rect.fromLTWH(bodyCx - bodyRx, bodyCy - bodyRy, bodyRx * 2, bodyRy * 2);
  canvas.drawOval(
    bodyRect,
    Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [PandaPalette.furLight, PandaPalette.furCream],
      ).createShader(bodyRect),
  );
  canvas.drawOval(bodyRect, stroke);

  // Wiggling feet with paw pads
  final footWiggle = sin(rig.secondary * 2 * pi) * 7.0;
  drawChubbyPaw(canvas, center: Offset(w * 0.22, h * 0.76), rx: u * 0.088, ry: u * 0.098, angleDeg: -26 + footWiggle, unit: u, showPads: true);
  drawChubbyPaw(canvas, center: Offset(w * 0.56, h * 0.80), rx: u * 0.105, ry: u * 0.088, angleDeg: 18 - footWiggle, unit: u, showPads: true);

  // Articulated head peeking behind console
  final headCx = w * 0.48;
  final headCy = h * 0.47 + breathDy * 0.8;
  final headRx = u * 0.225;
  final headRy = u * 0.185;
  final headTilt = sin(rig.secondary * 2 * pi) * 3.2;

  withPivotRotate(canvas, headTilt, Offset(headCx, headCy + headRy * 0.6), () {
    drawPandaEar(canvas, center: Offset(headCx - headRx * 0.76, headCy - headRy * 0.78), radiusX: u * 0.064, radiusY: u * 0.060, angleDeg: -24, unit: u);
    drawPandaEar(canvas, center: Offset(headCx + headRx * 0.74, headCy - headRy * 0.80), radiusX: u * 0.064, radiusY: u * 0.060, angleDeg: 24, unit: u);
    drawMochiHeadBase(canvas, headCx, headCy, headRx, headRy, u);

    final glowAlpha = 0.18 + 0.10 * sin(rig.particle * 4 * pi);
    canvas.drawOval(
      Rect.fromLTWH(headCx - headRx * 0.55, headCy + headRy * 0.05, headRx * 1.1, headRy * 0.65),
      Paint()..color = PandaPalette.consoleGlow.withValues(alpha: glowAlpha),
    );

    final scanX = sin(rig.secondary * 2 * pi) * 0.48;
    drawPandaEyes(
      canvas,
      cx: headCx,
      cy: headCy,
      rx: headRx,
      ry: headRy,
      unit: u,
      expression: EyeExpression.normal,
      blinkAmount: rig.blink,
      lookX: scanX,
      lookY: 0.26,
      patchOffsetXFrac: 0.42,
      patchOffsetYFrac: 0.08,
    );
  });

  // Beige handheld console
  final consoleTilt = -5.0 + tapWave * 3.5;
  final consoleCx = w * 0.45;
  final consoleCy = h * 0.57 + breathDy * 0.5;
  final consoleW = u * 0.22;
  final consoleH = u * 0.13;

  withPivotRotate(canvas, consoleTilt, Offset(consoleCx, consoleCy), () {
    final cRect = Rect.fromLTWH(consoleCx - consoleW * 0.5, consoleCy - consoleH * 0.5, consoleW, consoleH);
    final cRRect = RRect.fromRectAndRadius(cRect, Radius.circular(u * 0.028));
    canvas.drawRRect(
      cRRect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [PandaPalette.consoleBody, PandaPalette.consoleDark],
        ).createShader(cRect),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(consoleCx + consoleW * 0.26, consoleCy - consoleH * 0.30, u * 0.022, u * 0.044),
        Radius.circular(u * 0.01),
      ),
      Paint()..color = PandaPalette.consoleDark,
    );
    canvas.drawRRect(cRRect, stroke);
  });

  // Tapping paws
  final leftTap = tapWave * u * 0.012;
  final rightTap = -tapWave * u * 0.012;
  drawChubbyPaw(canvas, center: Offset(w * 0.33, h * 0.62 + leftTap), rx: u * 0.105, ry: u * 0.052, angleDeg: -34 + tapWave * 5, unit: u);
  drawChubbyPaw(canvas, center: Offset(w * 0.58, h * 0.64 + rightTap), rx: u * 0.115, ry: u * 0.054, angleDeg: 32 - tapWave * 5, unit: u);

  // Rising hearts
  final heartT1 = rig.particle;
  final heartT2 = (rig.particle + 0.52) % 1.0;
  final a1 = sin(heartT1 * pi).clamp(0.0, 1.0);
  final a2 = sin(heartT2 * pi).clamp(0.0, 1.0);
  drawStoryHeart(canvas, Offset(w * 0.25, h * 0.34 - heartT1 * u * 0.14), u * 0.028, PandaPalette.ink.withValues(alpha: a1 * 0.85), u);
  drawStoryHeart(canvas, Offset(w * 0.29, h * 0.28 - heartT2 * u * 0.14), u * 0.020, PandaPalette.pinkHeart.withValues(alpha: a2 * 0.90), u);
}

/// 5. KUNG FU — Tan Gi, Black Belt, White Yin-Yang Headband, Palm Thrust & Chi Arc!
void drawKungFuPanda(Canvas canvas, Size size, PandaRigState rig) {
  final w = size.width;
  final h = size.height;
  final u = min(w, h);
  final stroke = inkStrokePaint(u);

  final rawStrike = 0.5 - 0.5 * cos(rig.action * 2 * pi);
  final strike = (rawStrike * rawStrike).clamp(0.0, 1.0);
  final stanceDip = strike * u * 0.026;
  final wind = sin(rig.particle * 2 * pi);
  final cx = w * 0.52;

  // Ground shadow
  canvas.drawOval(
    Rect.fromLTWH(w * 0.26, h * 0.80, w * 0.52, h * 0.08),
    Paint()..color = Colors.black.withValues(alpha: 0.12),
  );

  // 3 stacked Zen balancing stones
  final stoneX = w * 0.15;
  final stoneStroke = inkStrokePaint(u, weight: 0.015);
  final s1 = Rect.fromLTWH(stoneX - u * 0.072, h * 0.76, u * 0.144, u * 0.068);
  final s2 = Rect.fromLTWH(stoneX - u * 0.056, h * 0.705, u * 0.112, u * 0.056);
  final s3 = Rect.fromLTWH(stoneX - u * 0.036, h * 0.665, u * 0.072, u * 0.042);
  canvas.drawOval(s1, Paint()..color = PandaPalette.stoneShadow);
  canvas.drawOval(s1, stoneStroke);
  canvas.drawOval(s2, Paint()..color = PandaPalette.stoneMain);
  canvas.drawOval(s2, stoneStroke);
  canvas.drawOval(s3, Paint()..color = PandaPalette.stoneMain);
  canvas.drawOval(s3, stoneStroke);

  // Right bamboo shoot
  final shootX = w * 0.87;
  canvas.drawLine(
    Offset(shootX, h * 0.83),
    Offset(shootX, h * 0.65),
    Paint()
      ..color = PandaPalette.bambooDark
      ..strokeWidth = u * 0.018
      ..strokeCap = StrokeCap.round,
  );
  drawBambooLeaf(canvas, origin: Offset(shootX, h * 0.72), length: u * 0.07, angleDeg: -35 + wind * 8, unit: u);
  drawBambooLeaf(canvas, origin: Offset(shootX, h * 0.68), length: u * 0.065, angleDeg: 210 + wind * 8, unit: u);

  // Wide Kung-Fu horse-stance legs
  final leftLeg = Path()
    ..moveTo(cx - u * 0.08, h * 0.68 + stanceDip)
    ..quadraticBezierTo(cx - u * 0.22, h * 0.70 + stanceDip, cx - u * 0.25, h * 0.82)
    ..lineTo(cx - u * 0.13, h * 0.83)
    ..quadraticBezierTo(cx - u * 0.11, h * 0.74 + stanceDip, cx - u * 0.01, h * 0.74 + stanceDip)
    ..close();
  final rightLeg = Path()
    ..moveTo(cx + u * 0.08, h * 0.68 + stanceDip)
    ..quadraticBezierTo(cx + u * 0.21, h * 0.70 + stanceDip, cx + u * 0.22, h * 0.82)
    ..lineTo(cx + u * 0.10, h * 0.83)
    ..quadraticBezierTo(cx + u * 0.09, h * 0.74 + stanceDip, cx + u * 0.01, h * 0.74 + stanceDip)
    ..close();
  canvas.drawPath(leftLeg, Paint()..color = PandaPalette.darkFur);
  canvas.drawPath(leftLeg, stroke);
  canvas.drawPath(rightLeg, Paint()..color = PandaPalette.darkFur);
  canvas.drawPath(rightLeg, stroke);

  // Striking front-left palm arm
  final strikeReach = strike * u * 0.075;
  final palmX = cx - u * 0.28 - strikeReach;
  final palmY = h * 0.54 - strike * u * 0.03 + stanceDip;
  final armPath = Path()
    ..moveTo(cx - u * 0.12, h * 0.56 + stanceDip)
    ..lineTo(palmX + u * 0.03, palmY - u * 0.03)
    ..lineTo(palmX + u * 0.01, palmY + u * 0.055)
    ..lineTo(cx - u * 0.12, h * 0.65 + stanceDip)
    ..close();
  canvas.drawPath(armPath, Paint()..color = PandaPalette.darkFur);
  canvas.drawPath(armPath, stroke);
  drawChubbyPaw(
    canvas,
    center: Offset(palmX, palmY),
    rx: u * 0.048,
    ry: u * 0.068,
    angleDeg: -24 - strike * 10,
    unit: u,
    showPads: true,
  );

  // Chi energy arc at peak thrust
  if (strike > 0.35) {
    canvas.drawArc(
      Rect.fromLTWH(palmX - u * 0.11, palmY - u * 0.10, u * 0.18, u * 0.20),
      140 * pi / 180,
      78 * pi / 180,
      false,
      Paint()
        ..color = PandaPalette.goldStar.withValues(alpha: ((strike - 0.35) * 1.1).clamp(0.0, 1.0))
        ..style = PaintingStyle.stroke
        ..strokeWidth = max(u * 0.020, 2.0)
        ..strokeCap = StrokeCap.round,
    );
  }

  // Tan Gi Tunic
  final giTop = h * 0.52 + stanceDip;
  final giPath = Path()
    ..moveTo(cx - u * 0.15, giTop)
    ..lineTo(cx - u * 0.21, giTop + u * 0.22)
    ..quadraticBezierTo(cx, giTop + u * 0.26, cx + u * 0.21, giTop + u * 0.22)
    ..lineTo(cx + u * 0.15, giTop)
    ..close();
  canvas.drawPath(
    giPath,
    Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [PandaPalette.giMain, PandaPalette.giShadow],
      ).createShader(Rect.fromLTRB(cx - u * 0.21, giTop, cx + u * 0.21, giTop + u * 0.26)),
  );
  final lapelPaint = Paint()
    ..color = PandaPalette.ink
    ..strokeWidth = u * 0.016
    ..strokeCap = StrokeCap.round;
  canvas.drawLine(Offset(cx - u * 0.09, giTop + u * 0.01), Offset(cx + u * 0.08, giTop + u * 0.15), lapelPaint);
  canvas.drawLine(Offset(cx + u * 0.09, giTop + u * 0.01), Offset(cx - u * 0.02, giTop + u * 0.10), lapelPaint);
  canvas.drawPath(giPath, stroke);

  // Black Belt + fluttering tails
  final beltY = giTop + u * 0.155;
  canvas.drawRRect(
    RRect.fromRectAndRadius(
      Rect.fromLTWH(cx - u * 0.19, beltY, u * 0.38, u * 0.038),
      Radius.circular(u * 0.012),
    ),
    Paint()..color = PandaPalette.beltBlack,
  );
  final beltSway = wind * u * 0.018 + strike * u * 0.02;
  canvas.drawLine(
    Offset(cx + u * 0.02, beltY + u * 0.02),
    Offset(cx - u * 0.01 + beltSway, beltY + u * 0.12),
    Paint()
      ..color = PandaPalette.beltBlack
      ..strokeWidth = u * 0.030
      ..strokeCap = StrokeCap.round,
  );
  canvas.drawLine(
    Offset(cx + u * 0.05, beltY + u * 0.02),
    Offset(cx + u * 0.09 + beltSway, beltY + u * 0.11),
    Paint()
      ..color = PandaPalette.beltBlack
      ..strokeWidth = u * 0.028
      ..strokeCap = StrokeCap.round,
  );

  // Chambered guard fist
  drawChubbyPaw(
    canvas,
    center: Offset(cx + u * 0.16 + strike * u * 0.025, giTop + u * 0.12),
    rx: u * 0.068,
    ry: u * 0.058,
    angleDeg: 16,
    unit: u,
  );

  // Determined Head + Yin-Yang Headband + fluttering ribbons
  final headCx = cx - strike * u * 0.02;
  final headCy = h * 0.36 + stanceDip;
  final headRx = u * 0.22;
  final headRy = u * 0.185;

  withPivotRotate(canvas, -3 - strike * 4, Offset(headCx, headCy + headRy * 0.7), () {
    drawPandaEar(canvas, center: Offset(headCx - headRx * 0.76, headCy - headRy * 0.78), radiusX: u * 0.062, radiusY: u * 0.058, angleDeg: -26, unit: u);
    drawPandaEar(canvas, center: Offset(headCx + headRx * 0.76, headCy - headRy * 0.78), radiusX: u * 0.062, radiusY: u * 0.058, angleDeg: 26, unit: u);

    final tailBase = Offset(headCx + headRx * 0.88, headCy - headRy * 0.28);
    final tail1 = Path()
      ..moveTo(tailBase.dx, tailBase.dy)
      ..quadraticBezierTo(tailBase.dx + u * 0.08, tailBase.dy - u * 0.04 + wind * u * 0.03, tailBase.dx + u * 0.16, tailBase.dy - u * 0.01 + wind * u * 0.05)
      ..lineTo(tailBase.dx + u * 0.14, tailBase.dy + u * 0.045 + wind * u * 0.05)
      ..quadraticBezierTo(tailBase.dx + u * 0.07, tailBase.dy + u * 0.02 + wind * u * 0.02, tailBase.dx, tailBase.dy + u * 0.04)
      ..close();
    final tail2 = Path()
      ..moveTo(tailBase.dx, tailBase.dy + u * 0.02)
      ..quadraticBezierTo(tailBase.dx + u * 0.06, tailBase.dy + u * 0.08 - wind * u * 0.02, tailBase.dx + u * 0.12, tailBase.dy + u * 0.12 + wind * u * 0.03)
      ..lineTo(tailBase.dx + u * 0.08, tailBase.dy + u * 0.14 + wind * u * 0.03)
      ..quadraticBezierTo(tailBase.dx + u * 0.03, tailBase.dy + u * 0.08, tailBase.dx - u * 0.01, tailBase.dy + u * 0.05)
      ..close();
    final ribbonStroke = inkStrokePaint(u, weight: 0.015);
    canvas.drawPath(tail1, Paint()..color = PandaPalette.headbandWhite);
    canvas.drawPath(tail1, ribbonStroke);
    canvas.drawPath(tail2, Paint()..color = PandaPalette.headbandWhite);
    canvas.drawPath(tail2, ribbonStroke);

    drawMochiHeadBase(canvas, headCx, headCy, headRx, headRy, u);
    drawCheekBlush(canvas, headCx - headRx * 0.06, headCy, headRx, headRy, alpha: 0.52, offsetXFrac: 0.62, offsetYFrac: 0.28);

    drawPandaEyes(
      canvas,
      cx: headCx - headRx * 0.08,
      cy: headCy + headRy * 0.04,
      rx: headRx,
      ry: headRy,
      unit: u,
      expression: EyeExpression.determined,
      blinkAmount: rig.blink,
      lookX: -0.35,
      lookY: 0,
      patchOffsetXFrac: 0.39,
      patchOffsetYFrac: 0.06,
    );

    drawPandaSnout(
      canvas,
      cx: headCx - headRx * 0.10,
      cy: headCy + headRy * 0.04,
      rx: headRx,
      ry: headRy,
      unit: u,
      mouthStyle: MouthStyle.grumpyPout,
      yFrac: 0.24,
    );

    // White Headband + Yin-Yang emblem
    final hbTop = headCy - headRy * 0.56;
    final hbPath = Path()
      ..moveTo(headCx - headRx * 0.90, hbTop + headRy * 0.04)
      ..quadraticBezierTo(headCx, hbTop - headRy * 0.12, headCx + headRx * 0.92, hbTop + headRy * 0.06)
      ..lineTo(headCx + headRx * 0.95, hbTop + headRy * 0.32)
      ..quadraticBezierTo(headCx, hbTop + headRy * 0.14, headCx - headRx * 0.94, hbTop + headRy * 0.30)
      ..close();
    canvas.drawPath(hbPath, Paint()..color = PandaPalette.headbandWhite);
    canvas.drawPath(hbPath, inkStrokePaint(u, weight: 0.016));

    final yyCenter = Offset(headCx - headRx * 0.08, hbTop + headRy * 0.10);
    final yyR = u * 0.032;
    canvas.drawCircle(yyCenter, yyR, Paint()..color = PandaPalette.ink);
    canvas.drawArc(
      Rect.fromCircle(center: yyCenter, radius: yyR),
      -pi / 2,
      pi,
      true,
      Paint()..color = PandaPalette.headbandWhite,
    );
    canvas.drawCircle(Offset(yyCenter.dx, yyCenter.dy - yyR * 0.48), yyR * 0.48, Paint()..color = PandaPalette.headbandWhite);
    canvas.drawCircle(Offset(yyCenter.dx, yyCenter.dy + yyR * 0.48), yyR * 0.48, Paint()..color = PandaPalette.ink);
    canvas.drawCircle(Offset(yyCenter.dx, yyCenter.dy - yyR * 0.48), yyR * 0.18, Paint()..color = PandaPalette.ink);
    canvas.drawCircle(Offset(yyCenter.dx, yyCenter.dy + yyR * 0.48), yyR * 0.18, Paint()..color = PandaPalette.headbandWhite);
    canvas.drawCircle(yyCenter, yyR, inkStrokePaint(u, weight: 0.010));
  });
}

/// 6. PEEKING CURIOUS — Bucket Hat Panda resting chin on paws over wooden desk!
void drawPeekingCuriousPanda(Canvas canvas, Size size, PandaRigState rig) {
  final w = size.width;
  final h = size.height;
  final u = min(w, h);
  final stroke = inkStrokePaint(u);

  final tiltDeg = sin(rig.secondary * 2 * pi) * 5.0;
  final breathDy = sin(rig.breathe * 2 * pi) * u * 0.007;
  final lookX = sin(rig.action * 2 * pi) * 0.42;
  final lookY = sin(rig.action * 2 * pi + pi / 2) * 0.12;
  final earTwitch = sin(rig.action * 4 * pi) * 5.5;

  final cx = w * 0.50;
  final headCy = h * 0.52 + breathDy;
  final headRx = u * 0.34;
  final headRy = u * 0.27;

  // Shoulders behind desk
  final shoulderRect = Rect.fromLTWH(cx - u * 0.38, h * 0.66, u * 0.76, u * 0.28);
  canvas.drawOval(shoulderRect, Paint()..color = PandaPalette.darkFur);
  canvas.drawOval(shoulderRect, stroke);

  // Articulated curious head
  withPivotRotate(canvas, tiltDeg, Offset(cx, h * 0.76), () {
    drawPandaEar(
      canvas,
      center: Offset(cx - headRx * 0.86, headCy - headRy * 0.74),
      radiusX: u * 0.095,
      radiusY: u * 0.088,
      angleDeg: -32 + earTwitch,
      unit: u,
    );
    drawPandaEar(
      canvas,
      center: Offset(cx + headRx * 0.86, headCy - headRy * 0.78),
      radiusX: u * 0.092,
      radiusY: u * 0.086,
      angleDeg: 28 - earTwitch * 0.6,
      unit: u,
    );

    drawMochiHeadBase(canvas, cx, headCy, headRx, headRy, u);
    drawCheekBlush(canvas, cx, headCy, headRx, headRy, alpha: 0.65, offsetXFrac: 0.64, offsetYFrac: 0.26);

    drawPandaEyes(
      canvas,
      cx: cx,
      cy: headCy + headRy * 0.04,
      rx: headRx,
      ry: headRy,
      unit: u,
      expression: EyeExpression.wideCurious,
      blinkAmount: rig.blink,
      lookX: lookX,
      lookY: lookY,
      patchOffsetXFrac: 0.42,
      patchOffsetYFrac: 0.04,
      scale: 1.04,
    );

    drawPandaSnout(
      canvas,
      cx: cx,
      cy: headCy + headRy * 0.04,
      rx: headRx,
      ry: headRy,
      unit: u,
      mouthStyle: MouthStyle.tinyCurious,
      yFrac: 0.26,
    );

    drawKhakiBucketHat(
      canvas,
      cx: cx,
      topY: headCy - headRy * 0.86,
      rx: headRx * 0.98,
      ry: headRy * 0.84,
      unit: u,
      tiltDeg: -6,
    );
  });

  // Warm wooden desk
  final deskY = h * 0.81;
  final deskRect = Rect.fromLTWH(w * 0.04, deskY, w * 0.92, h * 0.13);
  final deskRRect = RRect.fromRectAndRadius(deskRect, Radius.circular(u * 0.03));
  canvas.drawRRect(
    deskRRect,
    Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [PandaPalette.woodHighlight, PandaPalette.woodTop, PandaPalette.woodGrain],
      ).createShader(deskRect),
  );
  final grainPaint = Paint()
    ..color = PandaPalette.woodGrain.withValues(alpha: 0.55)
    ..strokeWidth = u * 0.012
    ..strokeCap = StrokeCap.round;
  canvas.drawLine(Offset(w * 0.10, deskY + h * 0.055), Offset(w * 0.36, deskY + h * 0.055), grainPaint);
  canvas.drawLine(Offset(w * 0.62, deskY + h * 0.085), Offset(w * 0.88, deskY + h * 0.085), grainPaint);
  canvas.drawRRect(deskRRect, stroke);

  // Cute furry paws propped on desk
  final pawSquish = sin(rig.secondary * 2 * pi) * u * 0.008;
  drawChubbyPaw(
    canvas,
    center: Offset(cx - u * 0.20, deskY - u * 0.025 + pawSquish),
    rx: u * 0.115,
    ry: u * 0.095,
    angleDeg: -14,
    unit: u,
    showToeLines: true,
  );
  drawChubbyPaw(
    canvas,
    center: Offset(cx + u * 0.20, deskY - u * 0.025 - pawSquish),
    rx: u * 0.115,
    ry: u * 0.095,
    angleDeg: 14,
    unit: u,
    showToeLines: true,
  );
}

/// 7. HAPPY JUMP — Joyful celebratory mascot leap with orbiting confetti stars!
void drawHappyJumpPanda(Canvas canvas, Size size, PandaRigState rig) {
  final w = size.width;
  final h = size.height;
  final u = min(w, h);
  final stroke = inkStrokePaint(u);

  final jumpArc = sin(rig.action * pi);
  final liftY = -jumpArc * u * 0.14;
  final cx = w * 0.50;

  // Shrinking ground shadow while airborne
  final shadowScale = 1.0 - jumpArc * 0.34;
  canvas.drawOval(
    Rect.fromLTWH(cx - u * 0.26 * shadowScale, h * 0.84, u * 0.52 * shadowScale, u * 0.085 * shadowScale),
    Paint()..color = Colors.black.withValues(alpha: 0.14 * shadowScale),
  );

  canvas.save();
  canvas.translate(0, liftY);
  withPivotRotate(canvas, sin(rig.secondary * 2 * pi) * 5.5, Offset(cx, h * 0.60), () {
    // Kicking joyful feet
    drawChubbyPaw(canvas, center: Offset(cx - u * 0.13, h * 0.77 - jumpArc * u * 0.03), rx: u * 0.082, ry: u * 0.070, angleDeg: -26 - jumpArc * 20, unit: u, showPads: true);
    drawChubbyPaw(canvas, center: Offset(cx + u * 0.13, h * 0.77 - jumpArc * u * 0.03), rx: u * 0.082, ry: u * 0.070, angleDeg: 26 + jumpArc * 20, unit: u, showPads: true);

    // Arms flung HIGH in victory cheer \o/
    final cheerDeg = 28.0 + jumpArc * 38.0;
    drawChubbyPaw(canvas, center: Offset(cx - u * 0.25, h * 0.53 - jumpArc * u * 0.07), rx: u * 0.068, ry: u * 0.11, angleDeg: cheerDeg, unit: u);
    drawChubbyPaw(canvas, center: Offset(cx + u * 0.25, h * 0.53 - jumpArc * u * 0.07), rx: u * 0.068, ry: u * 0.11, angleDeg: -cheerDeg, unit: u);

    // Chubby torso + dark shoulder band
    final bodyCy = h * 0.65;
    final bodyRx = u * 0.215;
    final bodyRy = u * 0.175;
    final bodyRect = Rect.fromLTWH(cx - bodyRx, bodyCy - bodyRy, bodyRx * 2, bodyRy * 2);
    canvas.drawOval(
      bodyRect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [PandaPalette.furLight, PandaPalette.furCream],
        ).createShader(bodyRect),
    );
    final band = Path()
      ..moveTo(cx - bodyRx * 0.94, bodyCy - bodyRy * 0.24)
      ..quadraticBezierTo(cx, bodyCy - bodyRy * 0.42, cx + bodyRx * 0.94, bodyCy - bodyRy * 0.24)
      ..lineTo(cx + bodyRx * 0.80, bodyCy - bodyRy * 0.96)
      ..lineTo(cx - bodyRx * 0.80, bodyCy - bodyRy * 0.96)
      ..close();
    canvas.drawPath(band, Paint()..color = PandaPalette.darkFur);
    canvas.drawOval(bodyRect, stroke);

    // Joyful head + flopping ears + happy ^ ^ eyes + laughing mouth
    final headCy = h * 0.41;
    final headRx = u * 0.245;
    final headRy = u * 0.20;
    drawPandaEar(canvas, center: Offset(cx - headRx * 0.78, headCy - headRy * 0.76), radiusX: u * 0.068, radiusY: u * 0.064, angleDeg: -26 - jumpArc * 16, unit: u);
    drawPandaEar(canvas, center: Offset(cx + headRx * 0.78, headCy - headRy * 0.76), radiusX: u * 0.068, radiusY: u * 0.064, angleDeg: 26 + jumpArc * 16, unit: u);

    drawMochiHeadBase(canvas, cx, headCy, headRx, headRy, u);
    drawCheekBlush(canvas, cx, headCy, headRx, headRy, alpha: 0.72);
    drawPandaEyes(
      canvas,
      cx: cx,
      cy: headCy,
      rx: headRx,
      ry: headRy,
      unit: u,
      expression: EyeExpression.happyArc,
      blinkAmount: 0,
    );
    drawPandaSnout(canvas, cx: cx, cy: headCy, rx: headRx, ry: headRy, unit: u, mouthStyle: MouthStyle.happyOpen, yFrac: 0.22);
  });
  canvas.restore();

  // Orbiting celebratory confetti stars
  for (var i = 0; i < 6; i++) {
    final angle = (rig.particle * 360.0 + i * 60.0) * pi / 180.0;
    final rx = u * 0.42;
    final ry = u * 0.36;
    final px = w * 0.5 + rx * cos(angle);
    final py = h * 0.44 + ry * sin(angle);
    final col = switch (i % 3) {
      0 => PandaPalette.goldStar,
      1 => const Color(0xFF58CC02),
      _ => const Color(0xFF1CB0F6),
    };
    drawStorySparkle(canvas, Offset(px, py), u * 0.040, col, u, outlined: false);
  }
}
