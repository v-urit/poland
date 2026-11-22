import 'dart:math';
import 'package:flutter/material.dart';

/// Shared storybook palette and rigged anatomical primitives for Poland Panda.
/// Exact 1-to-1 Dart Canvas port of PandaRigPrimitives.kt.
class PandaPalette {
  PandaPalette._();

  static const Color ink = Color(0xFF2B231E);
  static const Color furLight = Color(0xFFFDFBF6);
  static const Color furCream = Color(0xFFF6F1E5);
  static const Color furShade = Color(0xFFE7DFCE);
  static const Color darkFur = Color(0xFF39302B);
  static const Color darkFurDeep = Color(0xFF28211D);
  static const Color darkFurHi = Color(0xFF52463F);
  static const Color pawPad = Color(0xFF8C7365);
  static const Color blush = Color(0xFFF49D9C);
  static const Color tongue = Color(0xFFFF7B8A);

  // Khaki bucket hat (Peeking & Grumpy)
  static const Color hatMain = Color(0xFFD8C48B);
  static const Color hatHighlight = Color(0xFFEBDCA9);
  static const Color hatUnder = Color(0xFFB59E62);
  static const Color hatStitch = Color(0xFF8C7743);

  // Brown Hoodie (Cool Sunglasses)
  static const Color hoodieMain = Color(0xFF936D4B);
  static const Color hoodieDark = Color(0xFF705034);
  static const Color hoodieLight = Color(0xFFB08965);
  static const Color glassesLens = Color(0xFF1A1818);

  // Kung-Fu Gi & Props
  static const Color giMain = Color(0xFFC9A678);
  static const Color giShadow = Color(0xFFA68255);
  static const Color beltBlack = Color(0xFF2C2623);
  static const Color headbandWhite = Color(0xFFFAF7F0);
  static const Color stoneMain = Color(0xFFA59C90);
  static const Color stoneShadow = Color(0xFF857B70);

  // Bamboo
  static const Color bambooMain = Color(0xFF6BA644);
  static const Color bambooLight = Color(0xFF88C45E);
  static const Color bambooDark = Color(0xFF47752A);
  static const Color bambooInside = Color(0xFFAEDB7E);

  // Gaming Pillow & Console
  static const Color pillowMain = Color(0xFFFAF6EE);
  static const Color pillowShade = Color(0xFFE2DACE);
  static const Color consoleBody = Color(0xFFD9C7A7);
  static const Color consoleDark = Color(0xFFB5A180);
  static const Color consoleGlow = Color(0xFF7CE8FF);

  // Wood Desk (Peeking)
  static const Color woodTop = Color(0xFFB48C63);
  static const Color woodGrain = Color(0xFF8D6843);
  static const Color woodHighlight = Color(0xFFC9A279);

  // FX
  static const Color goldStar = Color(0xFFFFC800);
  static const Color pinkHeart = Color(0xFFFF6B8B);
  static const Color steamTint = Color(0xFFE9E2D4);
}

enum EyeExpression {
  normal,
  happyArc,
  grumpy,
  determined,
  wideCurious,
}

enum MouthStyle {
  tinyCurious,
  grumpyPout,
  chewingMunch,
  coolSmirk,
  happyOpen,
}

Paint inkStrokePaint(double unit, {double weight = 0.022, Color color = PandaPalette.ink}) =>
    Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = (unit * weight).clamp(1.8, 4.4)
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

void withPivotRotate(Canvas canvas, double degrees, Offset pivot, VoidCallback draw) {
  canvas.save();
  canvas.translate(pivot.dx, pivot.dy);
  canvas.rotate(degrees * pi / 180.0);
  canvas.translate(-pivot.dx, -pivot.dy);
  draw();
  canvas.restore();
}

void drawDashedPath(Canvas canvas, Path path, Paint paint, double dashLen, double gapLen) {
  for (final metric in path.computeMetrics()) {
    double dist = 0;
    while (dist < metric.length) {
      final next = (dist + dashLen).clamp(0.0, metric.length);
      canvas.drawPath(metric.extractPath(dist, next), paint);
      dist += dashLen + gapLen;
    }
  }
}

/// Iconic chubby mochi-cheek head path: gently domed top, plump lower cheeks, soft rounded chin.
Path createMochiHeadPath(
  double cx,
  double cy,
  double rx,
  double ry, {
  double cheekPuff = 0.0,
}) {
  final puff = rx * 0.08 * cheekPuff;
  return Path()
    ..moveTo(cx, cy - ry * 0.94)
    ..cubicTo(
      cx + rx * 0.62, cy - ry * 0.94,
      cx + rx * 0.98 + puff * 0.4, cy - ry * 0.34,
      cx + rx * 1.05 + puff, cy + ry * 0.24,
    )
    ..cubicTo(
      cx + rx * 1.08 + puff, cy + ry * 0.78,
      cx + rx * 0.56, cy + ry * 0.97,
      cx, cy + ry * 0.96,
    )
    ..cubicTo(
      cx - rx * 0.56, cy + ry * 0.97,
      cx - rx * 1.08 - puff, cy + ry * 0.78,
      cx - rx * 1.05 - puff, cy + ry * 0.24,
    )
    ..cubicTo(
      cx - rx * 0.98 - puff * 0.4, cy - ry * 0.34,
      cx - rx * 0.62, cy - ry * 0.94,
      cx, cy - ry * 0.94,
    )
    ..close();
}

/// Draws one articulated round fuzzy panda ear with subtle highlight and ink outline.
void drawPandaEar(
  Canvas canvas, {
  required Offset center,
  required double radiusX,
  required double radiusY,
  required double angleDeg,
  required double unit,
}) {
  withPivotRotate(canvas, angleDeg, center, () {
    final rect = Rect.fromLTWH(
      center.dx - radiusX,
      center.dy - radiusY,
      radiusX * 2,
      radiusY * 2,
    );
    canvas.drawOval(rect, Paint()..color = PandaPalette.darkFur);
    canvas.drawOval(
      Rect.fromLTWH(
        center.dx - radiusX * 0.62,
        center.dy - radiusY * 0.70,
        radiusX * 1.05,
        radiusY * 0.78,
      ),
      Paint()..color = PandaPalette.darkFurHi.withValues(alpha: 0.55),
    );
    canvas.drawOval(rect, inkStrokePaint(unit));
  });
}

/// Draws the chubby mochi head base with soft lower shadow and warm storybook outline.
void drawMochiHeadBase(
  Canvas canvas,
  double cx,
  double cy,
  double rx,
  double ry,
  double unit, {
  double cheekPuff = 0.0,
}) {
  final headPath = createMochiHeadPath(cx, cy, rx, ry, cheekPuff: cheekPuff);
  canvas.drawPath(
    headPath,
    Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [PandaPalette.furLight, PandaPalette.furCream],
      ).createShader(Rect.fromLTRB(cx - rx, cy - ry, cx + rx, cy + ry)),
  );

  // Gentle bottom chin shadow arc for soft 2D volume
  final shadePath = Path()
    ..moveTo(cx - rx * 0.88, cy + ry * 0.52)
    ..cubicTo(
      cx - rx * 0.45, cy + ry * 0.88,
      cx + rx * 0.45, cy + ry * 0.88,
      cx + rx * 0.88, cy + ry * 0.52,
    )
    ..cubicTo(
      cx + rx * 0.55, cy + ry * 0.99,
      cx - rx * 0.55, cy + ry * 0.99,
      cx - rx * 0.88, cy + ry * 0.52,
    )
    ..close();
  canvas.drawPath(shadePath, Paint()..color = PandaPalette.furShade.withValues(alpha: 0.55));
  canvas.drawPath(headPath, inkStrokePaint(unit));
}

/// Cheek blush intentionally omitted for clean, non-blushing panda fur cheeks.
void drawCheekBlush(
  Canvas canvas,
  double cx,
  double cy,
  double rx,
  double ry, {
  double alpha = 0.0,
  double offsetXFrac = 0.62,
  double offsetYFrac = 0.30,
}) {
  // Intentionally empty — user requested clean cheeks without rosy blush.
}

/// Draws tilted panda eye patches + live animated pupils + eyelids (blinking) + expressive brows!
void drawPandaEyes(
  Canvas canvas, {
  required double cx,
  required double cy,
  required double rx,
  required double ry,
  required double unit,
  EyeExpression expression = EyeExpression.normal,
  double blinkAmount = 0.0,
  double lookX = 0.0,
  double lookY = 0.0,
  double patchOffsetXFrac = 0.41,
  double patchOffsetYFrac = 0.06,
  double scale = 1.0,
}) {
  final patchW = rx * 0.44 * scale;
  final patchH = ry * 0.48 * scale;

  for (final dir in const [-1.0, 1.0]) {
    final px = cx + dir * rx * patchOffsetXFrac;
    final py = cy + ry * patchOffsetYFrac;
    final patchTilt = dir * -22.0;

    // 1. Dark tilted oval eye patch
    withPivotRotate(canvas, patchTilt, Offset(px, py), () {
      final patchRect = Rect.fromLTWH(
        px - patchW * 0.54,
        py - patchH * 0.52,
        patchW * 1.08,
        patchH * 1.04,
      );
      canvas.drawOval(patchRect, Paint()..color = PandaPalette.darkFur);
      canvas.drawOval(
        patchRect,
        inkStrokePaint(unit, weight: 0.011, color: PandaPalette.ink.withValues(alpha: 0.55)),
      );
    });

    // 2. Eye center
    final ex = px - dir * patchW * 0.08 + lookX * patchW * 0.16;
    final ey = py - patchH * 0.02 + lookY * patchH * 0.12;
    final eyeR = patchW * (expression == EyeExpression.wideCurious ? 0.27 : 0.23);

    final isClosed = blinkAmount > 0.72 || expression == EyeExpression.happyArc;
    if (isClosed) {
      final arcPath = Path();
      if (expression == EyeExpression.happyArc) {
        arcPath
          ..moveTo(ex - eyeR * 1.2, ey + eyeR * 0.25)
          ..quadraticBezierTo(ex, ey - eyeR * 1.15, ex + eyeR * 1.2, ey + eyeR * 0.25);
      } else {
        arcPath
          ..moveTo(ex - eyeR * 1.1, ey + eyeR * 0.1)
          ..quadraticBezierTo(ex, ey + eyeR * 0.55, ex + eyeR * 1.1, ey + eyeR * 0.1);
      }
      canvas.drawPath(
        arcPath,
        Paint()
          ..color = PandaPalette.furLight
          ..style = PaintingStyle.stroke
          ..strokeWidth = max(unit * 0.018, 1.8)
          ..strokeCap = StrokeCap.round,
      );
    } else {
      final openY = (1.0 - blinkAmount * 0.85).clamp(0.15, 1.0);
      canvas.save();
      canvas.translate(ex, ey);
      canvas.scale(1.0, openY);
      canvas.translate(-ex, -ey);
      canvas.drawCircle(Offset(ex, ey), eyeR, Paint()..color = const Color(0xFF14100E));
      canvas.drawCircle(
        Offset(ex - eyeR * 0.28, ey - eyeR * 0.28),
        eyeR * 0.42,
        Paint()..color = Colors.white,
      );
      canvas.drawCircle(
        Offset(ex + eyeR * 0.30, ey + eyeR * 0.32),
        eyeR * 0.17,
        Paint()..color = Colors.white.withValues(alpha: 0.75),
      );
      canvas.restore();
    }

    // 3. Expressive Furrowed Brows
    if (expression == EyeExpression.grumpy || expression == EyeExpression.determined) {
      final outerX = px + dir * patchW * 0.52;
      final innerX = px - dir * patchW * 0.52;
      final outerY = py - patchH * 0.56;
      final innerY = py - patchH * (expression == EyeExpression.grumpy ? 0.08 : 0.17);
      final cutPath = Path()
        ..moveTo(outerX, outerY - patchH * 0.24)
        ..lineTo(innerX, outerY - patchH * 0.24)
        ..lineTo(innerX, innerY)
        ..lineTo(outerX, outerY)
        ..close();
      canvas.drawPath(
        cutPath,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [PandaPalette.furLight, PandaPalette.furCream],
          ).createShader(Rect.fromLTRB(cx - rx, cy - ry, cx + rx, cy + ry)),
      );
      final browStart = Offset(px + dir * patchW * 0.44, py - patchH * 0.52);
      final browEnd = Offset(
        px - dir * patchW * 0.46,
        py - patchH * (expression == EyeExpression.grumpy ? 0.08 : 0.17),
      );
      canvas.drawLine(
        browStart,
        browEnd,
        Paint()
          ..color = PandaPalette.ink
          ..strokeWidth = (unit * 0.025).clamp(2.0, 4.8)
          ..strokeCap = StrokeCap.round,
      );
    }
  }
}

/// Draws the cute glossy tiny oval panda nose + animated mouth & chewing cheek puffs.
void drawPandaSnout(
  Canvas canvas, {
  required double cx,
  required double cy,
  required double rx,
  required double ry,
  required double unit,
  MouthStyle mouthStyle = MouthStyle.tinyCurious,
  double chewPhase = 0.0,
  double yFrac = 0.24,
}) {
  final ny = cy + ry * yFrac;
  final noseW = rx * 0.18;
  final noseH = ry * 0.115;

  canvas.drawOval(
    Rect.fromLTWH(cx - noseW * 0.5, ny - noseH * 0.5, noseW, noseH),
    Paint()..color = PandaPalette.darkFurDeep,
  );
  canvas.drawOval(
    Rect.fromLTWH(cx - noseW * 0.24, ny - noseH * 0.34, noseW * 0.34, noseH * 0.26),
    Paint()..color = Colors.white.withValues(alpha: 0.55),
  );

  final stroke = inkStrokePaint(unit, weight: 0.017);
  final my = ny + noseH * 0.55;

  switch (mouthStyle) {
    case MouthStyle.tinyCurious:
      canvas.drawLine(Offset(cx, ny + noseH * 0.42), Offset(cx, my + ry * 0.05), stroke);
      canvas.drawLine(Offset(cx, my + ry * 0.04), Offset(cx - rx * 0.08, my + ry * 0.11), stroke);
      canvas.drawLine(Offset(cx, my + ry * 0.04), Offset(cx + rx * 0.08, my + ry * 0.11), stroke);
      break;
    case MouthStyle.grumpyPout:
      final frown = Path()
        ..moveTo(cx - rx * 0.09, my + ry * 0.13)
        ..quadraticBezierTo(cx, my + ry * 0.01, cx + rx * 0.09, my + ry * 0.13);
      canvas.drawLine(Offset(cx, ny + noseH * 0.40), Offset(cx, my + ry * 0.05), stroke);
      canvas.drawPath(frown, stroke);
      break;
    case MouthStyle.coolSmirk:
      final path = Path()
        ..moveTo(cx - rx * 0.08, my + ry * 0.12)
        ..lineTo(cx, my + ry * 0.03)
        ..lineTo(cx + rx * 0.09, my + ry * 0.11);
      canvas.drawPath(path, stroke);
      break;
    case MouthStyle.chewingMunch:
      final munchOpen = max(0.0, sin(chewPhase * pi));
      final wPath = Path()
        ..moveTo(cx - rx * 0.13, my + ry * 0.06)
        ..quadraticBezierTo(cx - rx * 0.06, my + ry * (0.14 + munchOpen * 0.05), cx, my + ry * 0.03)
        ..quadraticBezierTo(cx + rx * 0.06, my + ry * (0.14 + munchOpen * 0.05), cx + rx * 0.13, my + ry * 0.06);
      if (munchOpen > 0.35) {
        canvas.drawOval(
          Rect.fromLTWH(cx - rx * 0.065, my + ry * 0.05, rx * 0.13, ry * (0.09 * munchOpen)),
          Paint()..color = PandaPalette.tongue.withValues(alpha: 0.85),
        );
      }
      canvas.drawPath(wPath, stroke);
      final puffOut = rx * (0.20 + munchOpen * 0.05);
      final puffStroke = inkStrokePaint(unit, weight: 0.013, color: PandaPalette.ink.withValues(alpha: 0.78));
      final leftPuff = Path()
        ..moveTo(cx - puffOut, my - ry * 0.03)
        ..quadraticBezierTo(cx - puffOut - rx * 0.06, my + ry * 0.07, cx - puffOut + rx * 0.02, my + ry * 0.15);
      final rightPuff = Path()
        ..moveTo(cx + puffOut, my - ry * 0.03)
        ..quadraticBezierTo(cx + puffOut + rx * 0.06, my + ry * 0.07, cx + puffOut - rx * 0.02, my + ry * 0.15);
      canvas.drawPath(leftPuff, puffStroke);
      canvas.drawPath(rightPuff, puffStroke);
      break;
    case MouthStyle.happyOpen:
      final mouthPath = Path()
        ..moveTo(cx - rx * 0.16, my + ry * 0.04)
        ..quadraticBezierTo(cx, my + ry * 0.08, cx + rx * 0.16, my + ry * 0.04)
        ..cubicTo(
          cx + rx * 0.16, my + ry * 0.28,
          cx - rx * 0.16, my + ry * 0.28,
          cx - rx * 0.16, my + ry * 0.04,
        )
        ..close();
      canvas.drawPath(mouthPath, Paint()..color = const Color(0xFF5D2A2C));
      canvas.drawOval(
        Rect.fromLTWH(cx - rx * 0.09, my + ry * 0.13, rx * 0.18, ry * 0.11),
        Paint()..color = PandaPalette.tongue,
      );
      canvas.drawPath(mouthPath, stroke);
      break;
  }
}

/// Draws the signature Khaki Stitched Explorer Bucket Hat.
void drawKhakiBucketHat(
  Canvas canvas, {
  required double cx,
  required double topY,
  required double rx,
  required double ry,
  required double unit,
  double tiltDeg = -6.0,
}) {
  withPivotRotate(canvas, tiltDeg, Offset(cx, topY + ry * 0.35), () {
    final stroke = inkStrokePaint(unit);

    // 1. Underside shadow brim
    final underBrim = Path()
      ..moveTo(cx - rx * 1.24, topY + ry * 0.62)
      ..quadraticBezierTo(cx, topY + ry * 0.12, cx + rx * 1.24, topY + ry * 0.62)
      ..quadraticBezierTo(cx, topY + ry * 0.44, cx - rx * 1.24, topY + ry * 0.62)
      ..close();
    canvas.drawPath(underBrim, Paint()..color = PandaPalette.hatUnder);

    // 2. Main dome + flaring floppy brim silhouette
    final hatPath = Path()
      ..moveTo(cx - rx * 1.26, topY + ry * 0.60)
      ..cubicTo(
        cx - rx * 1.12, topY + ry * 0.25,
        cx - rx * 0.92, topY - ry * 0.05,
        cx - rx * 0.72, topY - ry * 0.36,
      )
      ..cubicTo(
        cx - rx * 0.36, topY - ry * 0.68,
        cx + rx * 0.36, topY - ry * 0.68,
        cx + rx * 0.72, topY - ry * 0.36,
      )
      ..cubicTo(
        cx + rx * 0.92, topY - ry * 0.05,
        cx + rx * 1.12, topY + ry * 0.25,
        cx + rx * 1.26, topY + ry * 0.60,
      )
      ..quadraticBezierTo(cx, topY + ry * 0.14, cx - rx * 1.26, topY + ry * 0.60)
      ..close();
    canvas.drawPath(
      hatPath,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            PandaPalette.hatHighlight,
            PandaPalette.hatMain,
            PandaPalette.hatUnder.withValues(alpha: 0.85),
          ],
        ).createShader(Rect.fromLTRB(cx - rx * 1.3, topY - ry * 0.65, cx + rx * 1.3, topY + ry * 0.62)),
    );

    // Hat crown band seam line
    final bandPath = Path()
      ..moveTo(cx - rx * 0.86, topY + ry * 0.08)
      ..quadraticBezierTo(cx, topY - ry * 0.22, cx + rx * 0.86, topY + ry * 0.08);
    canvas.drawPath(
      bandPath,
      inkStrokePaint(unit, weight: 0.012, color: PandaPalette.ink.withValues(alpha: 0.55)),
    );

    // Vertical crown panel dashed stitch
    final stitchPaint = Paint()
      ..color = PandaPalette.hatStitch.withValues(alpha: 0.65)
      ..style = PaintingStyle.stroke
      ..strokeWidth = (unit * 0.011).clamp(1.0, 2.2)
      ..strokeCap = StrokeCap.round;

    final crownStitch = Path()
      ..moveTo(cx - rx * 0.14, topY - ry * 0.56)
      ..quadraticBezierTo(cx - rx * 0.05, topY - ry * 0.26, cx - rx * 0.08, topY - ry * 0.08);
    drawDashedPath(canvas, crownStitch, stitchPaint, unit * 0.025, unit * 0.02);

    // Brim curved dashed stitch line
    final brimStitch = Path()
      ..moveTo(cx - rx * 1.06, topY + ry * 0.36)
      ..quadraticBezierTo(cx, topY - ry * 0.02, cx + rx * 1.06, topY + ry * 0.36);
    drawDashedPath(canvas, brimStitch, stitchPaint, unit * 0.025, unit * 0.02);

    canvas.drawPath(hatPath, stroke);
  });
}

/// Draws a cute chubby rounded dark paw with optional lighter paw pads or toe creases.
void drawChubbyPaw(
  Canvas canvas, {
  required Offset center,
  required double rx,
  required double ry,
  required double angleDeg,
  required double unit,
  bool showPads = false,
  bool showToeLines = false,
}) {
  withPivotRotate(canvas, angleDeg, center, () {
    final rect = Rect.fromLTWH(center.dx - rx, center.dy - ry, rx * 2, ry * 2);
    canvas.drawOval(rect, Paint()..color = PandaPalette.darkFur);
    canvas.drawOval(
      Rect.fromLTWH(center.dx - rx * 0.62, center.dy - ry * 0.68, rx * 1.0, ry * 0.72),
      Paint()..color = PandaPalette.darkFurHi.withValues(alpha: 0.42),
    );
    if (showPads) {
      canvas.drawOval(
        Rect.fromLTWH(center.dx - rx * 0.36, center.dy - ry * 0.06, rx * 0.72, ry * 0.56),
        Paint()..color = PandaPalette.pawPad,
      );
      for (var i = -1; i <= 1; i++) {
        canvas.drawCircle(
          Offset(center.dx + i * rx * 0.34, center.dy - ry * 0.38 + (i == 0 ? -ry * 0.08 : 0.0)),
          rx * 0.16,
          Paint()..color = PandaPalette.pawPad,
        );
      }
    }
    if (showToeLines) {
      final toePaint = inkStrokePaint(unit, weight: 0.013);
      for (final i in const [-0.28, 0.0, 0.28]) {
        canvas.drawLine(
          Offset(center.dx + rx * i, center.dy - ry * 0.92),
          Offset(center.dx + rx * i * 0.85, center.dy - ry * 0.35),
          toePaint,
        );
      }
    }
    canvas.drawOval(rect, inkStrokePaint(unit));
  });
}

/// Hand-drawn 4-point storybook sparkle star.
void drawStorySparkle(
  Canvas canvas,
  Offset center,
  double radius,
  Color fillColor,
  double unit, {
  bool outlined = true,
}) {
  final path = Path()
    ..moveTo(center.dx, center.dy - radius)
    ..quadraticBezierTo(center.dx, center.dy, center.dx + radius * 0.82, center.dy)
    ..quadraticBezierTo(center.dx, center.dy, center.dx, center.dy + radius)
    ..quadraticBezierTo(center.dx, center.dy, center.dx - radius * 0.82, center.dy)
    ..quadraticBezierTo(center.dx, center.dy, center.dx, center.dy - radius)
    ..close();
  canvas.drawPath(path, Paint()..color = fillColor);
  if (outlined) {
    canvas.drawPath(
      path,
      inkStrokePaint(unit, weight: 0.011, color: PandaPalette.ink.withValues(alpha: 0.78)),
    );
  }
}

/// Hand-drawn tiny storybook heart (filled or sketched outline).
void drawStoryHeart(
  Canvas canvas,
  Offset center,
  double size,
  Color color,
  double unit, {
  bool outlineOnly = false,
}) {
  final path = Path()
    ..moveTo(center.dx, center.dy + size * 0.55)
    ..cubicTo(
      center.dx - size * 1.15, center.dy - size * 0.08,
      center.dx - size * 0.58, center.dy - size * 0.95,
      center.dx, center.dy - size * 0.24,
    )
    ..cubicTo(
      center.dx + size * 0.58, center.dy - size * 0.95,
      center.dx + size * 1.15, center.dy - size * 0.08,
      center.dx, center.dy + size * 0.55,
    )
    ..close();
  if (outlineOnly) {
    canvas.drawPath(path, inkStrokePaint(unit, weight: 0.012, color: color));
  } else {
    canvas.drawPath(path, Paint()..color = color);
  }
}

/// Hand-drawn puffy little cloud / flower puff.
void drawStoryPuffCloud(
  Canvas canvas,
  Offset center,
  double radius,
  Color fillColor,
  Color strokeColor,
  double unit,
) {
  final path = Path();
  const lobes = 5;
  for (var i = 0; i < lobes; i++) {
    final a1 = (i * 360.0 / lobes) * pi / 180.0;
    final a2 = ((i + 0.5) * 360.0 / lobes) * pi / 180.0;
    final a3 = ((i + 1.0) * 360.0 / lobes) * pi / 180.0;
    final x1 = center.dx + radius * 0.72 * cos(a1);
    final y1 = center.dy + radius * 0.72 * sin(a1);
    final cx = center.dx + radius * 1.22 * cos(a2);
    final cy = center.dy + radius * 1.22 * sin(a2);
    final x3 = center.dx + radius * 0.72 * cos(a3);
    final y3 = center.dy + radius * 0.72 * sin(a3);
    if (i == 0) path.moveTo(x1, y1);
    path.quadraticBezierTo(cx, cy, x3, y3);
  }
  path.close();
  canvas.drawPath(path, Paint()..color = fillColor);
  canvas.drawPath(path, inkStrokePaint(unit, weight: 0.012, color: strokeColor));
}

/// Small segmented bamboo leaf for chewing/kung-fu accents.
void drawBambooLeaf(
  Canvas canvas, {
  required Offset origin,
  required double length,
  required double angleDeg,
  required double unit,
  double alpha = 1.0,
}) {
  withPivotRotate(canvas, angleDeg, origin, () {
    final leaf = Path()
      ..moveTo(origin.dx, origin.dy)
      ..quadraticBezierTo(origin.dx + length * 0.45, origin.dy - length * 0.42, origin.dx + length, origin.dy - length * 0.08)
      ..quadraticBezierTo(origin.dx + length * 0.55, origin.dy + length * 0.36, origin.dx, origin.dy)
      ..close();
    canvas.drawPath(leaf, Paint()..color = PandaPalette.bambooLight.withValues(alpha: alpha));
    canvas.drawPath(
      leaf,
      inkStrokePaint(unit, weight: 0.011, color: PandaPalette.ink.withValues(alpha: alpha * 0.85)),
    );
  });
}
