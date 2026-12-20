part of 'league_trophy_badge.dart';

/// Paths use a 200-unit square registered to the transparent cup artwork.
class _CupLight extends CustomPainter {
  _CupLight(this.name, this.progress) : super(repaint: progress);

  final String name;
  final Animation<double> progress;

  @override
  void paint(Canvas canvas, Size size) {
    final t = progress.value;
    if (t <= 0 || t >= 1) return;
    canvas.save();
    canvas.clipRect(Offset.zero & size);
    canvas.scale(size.width / 200, size.height / 200);
    _LightPass(canvas, t * 2.1, size.shortestSide < 52).draw(name);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_CupLight oldDelegate) =>
      oldDelegate.name != name || oldDelegate.progress != progress;
}

class _LightPass {
  _LightPass(this.canvas, this.time, this.small);
  final Canvas canvas;
  final double time;
  final bool small;

  Color tint(int rgb, double opacity) =>
      Color(0xff000000 | rgb).withValues(alpha: opacity.clamp(0.0, 1.0).toDouble());

  double pulse(double start, double duration) {
    final t = (time - start) / duration;
    return t <= 0 || t >= 1 ? 0 : sin(pi * t);
  }

  void glow(Offset center, double radius, int rgb, double alpha) {
    if (alpha <= 0 || radius <= 0) return;
    final bounds = Rect.fromCircle(center: center, radius: radius);
    final shader = RadialGradient(
      colors: [tint(0xffffff, alpha), tint(rgb, alpha * .79), tint(rgb, 0)],
      stops: const [0, .36, 1],
    ).createShader(bounds);
    canvas.drawCircle(center, radius, Paint()..shader = shader);
  }

  void bloom(double start, double duration, double x, double y, double radius,
      int rgb, double alpha) {
    final p = pulse(start, duration);
    if (p > 0) glow(Offset(x, y), radius * (.68 + .32 * p), rgb, p * alpha);
  }

  void star(double start, double duration, double x, double y, double radius, int rgb) {
    final p = pulse(start, duration);
    if (p == 0) return;
    final r = radius * p * (small ? 1.2 : 1);
    glow(Offset(x, y), r * 1.5, rgb, p * .9);
    canvas.save();
    canvas.translate(x, y);
    canvas.rotate((time - start) / duration * .7 - .35);
    final shape = Path()..moveTo(0, -r);
    for (var i = 0; i < 4; i++) {
      final a = pi * i / 2;
      shape.quadraticBezierTo(r * .13 * (cos(a) + sin(a)), r * .13 * (sin(a) - cos(a)),
          r * cos(a), r * sin(a));
    }
    canvas.drawPath(shape, Paint()..color = tint(0xffffff, p));
    canvas.restore();
  }

  void facet(double start, double duration, double x, double y, double u, double v,
      double a, double b, int rgb) {
    final p = pulse(start, duration);
    if (p == 0) return;
    final shape = Path()..moveTo(x, y)..lineTo(u, v)..lineTo(a, b)..close();
    canvas.drawPath(shape, Paint()..color = tint(rgb, p * .62));
  }

  void leaf(double start, double x, double y, double u, double v, double side) {
    facet(start, .65, 100 + side * x, y, 100 + side * u, v,
        100 + side * ((x + u) / 2 + 7), (y + v) / 2 - 7, 0xbaff67);
  }

  void comet(double start, double duration, int rgb, Offset Function(double) point) {
    final t = (time - start) / duration;
    if (t <= 0 || t >= 1) return;
    final p = sin(pi * t);
    final head = t * t * (3 - 2 * t);
    final path = Path();
    for (var i = 0; i <= 8; i++) {
      final xy = point(max(0.0, head - (8 - i) * .029));
      if (i == 0) {
        path.moveTo(xy.dx, xy.dy);
      } else {
        path.lineTo(xy.dx, xy.dy);
      }
    }
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..strokeWidth = small ? 6 : 4
      ..color = tint(rgb, p * .88);
    canvas.drawPath(path, stroke);
    stroke.strokeWidth *= .43;
    canvas.drawPath(path, stroke..color = tint(0xffffff, p));
    glow(point(head), small ? 16 : 12, rgb, p);
  }

  void trail(double start, double duration, double x, double y, double u, double v,
      double a, double b, int rgb) {
    comet(start, duration, rgb, (t) {
      final s = 1 - t;
      return Offset(s*s*x + 2*s*t*u + t*t*a, s*s*y + 2*s*t*v + t*t*b);
    });
  }

  void ray(double start, double duration, double x, double y, double a, double b, int rgb) =>
      trail(start, duration, x, y, (x + a) / 2, (y + b) / 2, a, b, rgb);

  void arc(double start, double duration, double x, double y, double r,
      double angle, double sweep, int rgb) {
    comet(start, duration, rgb, (t) => Offset(
      x + r * cos(angle + sweep * t), y + r * sin(angle + sweep * t),
    ));
  }

  // Vector effects share the same coordinates as the engraved artwork.
  void disc(double x, double y, double r, int color, double alpha) {
    if (r <= 0 || alpha <= 0) return;
    canvas.drawCircle(Offset(x, y), r, Paint()..color = tint(color, alpha));
  }

  void ring(double x, double y, double rx, double ry, double tilt, double width,
      int color, double alpha) {
    if (alpha <= 0 || rx <= 0 || ry <= 0) return;
    canvas.save();
    canvas.translate(x, y);
    canvas.rotate(tilt);
    canvas.drawOval(Rect.fromCenter(center: Offset.zero, width: 2 * rx, height: 2 * ry),
        Paint()..style = PaintingStyle.stroke..strokeWidth = width..color = tint(color, alpha));
    canvas.restore();
  }

  void shard(double x, double y, double angle, double length, double width,
      int color, double alpha) {
    if (alpha <= 0 || length <= 0) return;
    canvas.save();
    canvas.translate(x, y);
    canvas.rotate(angle);
    final path = Path()..moveTo(0, 0)..lineTo(length * .32, -width)
      ..lineTo(length, 0)..lineTo(length * .32, width)..close();
    canvas.drawPath(path, Paint()..color = tint(color, alpha));
    canvas.restore();
  }

  // The tongue bends at the tip while its root remains on the ruby handle.
  void flame(double x, double y, double width, double height, double bend,
      int color, double alpha) {
    if (alpha <= 0 || height <= 0) return;
    final path = Path()..moveTo(x, y)
      ..cubicTo(x - width, y - height * .32, x + bend - width, y - height * .55,
          x + bend, y - height)
      ..cubicTo(x + bend * .45, y - height * .64, x + width, y - height * .35, x, y);
    canvas.drawPath(path, Paint()..color = tint(color, alpha));
  }

  void shadowDisc(double x, double y, double r, double shift, double alpha) {
    if (alpha <= 0) return;
    canvas.save();
    canvas.clipPath(Path()..addOval(Rect.fromCircle(center: Offset(x, y), radius: r)));
    disc(x + shift, y, r * .98, 0x121323, alpha);
    canvas.restore();
  }

  void draw(String name) {
    switch (name) {
      case 'bronze':
        // A miniature sunrise opens out from the embossed centre.
        final solar = pulse(.08, 1.86);
        for (int i = 0; i < 12; i++) {
          final a = i * pi / 6 + .5 * time;
          final reach = (i.isEven ? 44 : 26) * solar;
          shard(100 + 22 * cos(a), 79 + 22 * sin(a), a, reach,
              4.2 * solar, 0xffc25a, .83 * solar);
        }
        ring(100, 79, 24 + 20 * time, 24 + 20 * time, 0, 2.4, 0xffdb8b, .49 * solar);
        disc(100, 79, 18, 0xffda73, solar * .8);
        for (final side in [-1.0, 1.0]) {
          trail(.78, 1.12, 100 + side * 48, 107, 100 + side * 105, 84,
              100 + side * 74, 40, 0xffab59);
        }
        // Warm the centre first, then catch the ends of the eight sun rays.
        bloom(0, 1.65, 100, 79, 45, 0xff9f30, .68);
        for (int i = 0; i < 8; i++) {
          final a = i * pi / 4 - pi / 2;
          ray(.12 + i * .085, .59, 100 + 18 * cos(a), 79 + 18 * sin(a),
              100 + 46 * cos(a), 79 + 46 * sin(a), 0xffda73);
        }
        star(1.03, .76, 91, 67, 16, 0xfff0a1);
        break;
      case 'silver':
        // Wax and wane inside the moon inset, with an inclined lunar orbit.
        final moon = pulse(0, 2.05);
        final orbit = time * 3.8 - 1.8;
        bloom(.04, 1.87, 100, 59, 46, 0x92caff, .58);
        disc(100, 59, 23, 0xe7f7ff, moon);
        shadowDisc(100, 59, 23, 9 + 38 * moon * moon, moon);
        ring(100, 59, 49, 18, -.35, 2.6, 0xb5eaff, .73 * moon);
        star(.03, 1.96, 100 + 46 * cos(orbit) + 6 * sin(orbit),
            59 - 17 * cos(orbit) + 17 * sin(orbit), 12, 0x9beaff);
        star(.79, .84, 36, 34, 12, 0xe8faff);
        // Trace the crescent, with a second cool reflection on the lip.
        arc(.04, 1.25, 100, 59, 21, .53, 4.12, 0xd9eeff);
        star(.76, .66, 104, 35, 14, 0xc3e6ff);
        trail(1.03, .85, 43, 16, 93, 30, 153, 17, 0xe9f9ff);
        break;
      case 'gold':
        // The five tips send a second ring of smaller stars outwards.
        final burst = pulse(.42, 1.58);
        for (int i = 0; i < 5; i++) {
          final a = i * 2 * pi / 5 - pi / 2;
          final distance = 31 + 34 * min(1.0, time * .58);
          shard(100 + 27 * cos(a), 69 + 27 * sin(a), a, 34 * burst,
              4.4, 0xffec6a, burst);
          star(.48 + i * .048, 1.25, 100 + distance * cos(a),
              69 + distance * sin(a), 10, 0xffda42);
        }
        trail(1.08, .95, 48, 163, 99, 175, 152, 163, 0xffdb55);
        // Light each point, then let the central star flare.
        for (int i = 0; i < 5; i++) {
          final a = i * 2 * pi / 5 - pi / 2;
          ray(.08 + i * .13, .52, 100, 69, 100 + 34 * cos(a),
              69 + 34 * sin(a), 0xffed82);
        }
        bloom(.49, 1.1, 100, 69, 38, 0xffda30, .68);
        star(.82, 1.13, 100, 67, 30, 0xffe251);
        break;
      case 'sapphire':
        // Caustics split at the two crystal shoulders and fall down to the stem.
        for (final side in [-1.0, 1.0]) {
          for (int i = 0; i < 3; i++) {
            final p = pulse(.14 + i * .2, 1.1);
            shard(100 + side * 18, 69, (side > 0 ? 0.0 : pi) + side * (i - 1) * .49,
                74 * p, 6, i == 1 ? 0xe2ffff : 0x41cfff, p * .9);
            final fall = time - .63 - i * .19;
            final rain = pulse(.63 + i * .19, 1.04);
            shard(100 + side * (71 - 23 * fall + i * 6), 84 + 82 * fall * fall,
                -pi / 2, 23 * rain, 4, 0x69edff, rain);
          }
        }
        ray(1.1, .84, 100, 91, 100, 164, 0x84faff);
        star(1.4, .66, 100, 152, 15, 0x8edfff);
        // Two blue edge reflections converge at the cut stone.
        for (final side in [-1.0, 1.0]) {
          trail(.02, .87, 100 + 62 * side, 102, 100 + 109 * side, 70,
              100 + 77 * side, 27, 0x5cddff);
          facet(.57, .81, 100, 34, 100 + side * 22, 72, 100, 101, 0x59dfff);
          ray(.86, .72, 100 + 21 * side, 72, 100, 36, 0xbcf6ff);
        }
        star(1.13, .75, 100, 35, 17, 0x9feaff);
        break;
      case 'ruby':
        for (final side in [-1.0, 1.0]) {
          for (int i = 0; i < 3; i++) {
            final f = pulse(i * .15, 1.68);
            final x = 100 + side * (63 + i * 9);
            final y = 69.0 + i * 12;
            final sway = side * (8 * sin(10 * time + i * 2) - 5);
            final height = (53 + 9 * sin(13 * time + i)) * f;
            flame(x, y, 13 * f, height, sway, 0xff500c, .9 * f);
            flame(x, y - 2, 7 * f, height * .8, sway * .62, 0xffdf55, f);
          }
          for (int i = 0; i < 4; i++) {
            final t = time - .18 - .27 * i;
            final ember = pulse(.18 + .27 * i, .95);
            disc(100 + side * (53 + 11 * sin(i + 5 * t)), 72 - t * 70,
                3.6 * ember, 0xffdf68, ember);
          }
        }
        flame(100, 104, 14, 46 * pulse(.43, 1.51), 5 * sin(time * 10), 0xffba24, .83 * pulse(.43, 1.51));
        // Follow both bends of the flame handles and shed two small embers.
        bloom(.04, 1.57, 100, 91, 37, 0xff4821, .77);
        for (final side in [-1.0, 1.0]) {
          trail(.12, .91, 100 + 48 * side, 106, 100 + 101 * side, 69,
              100 + 70 * side, 43, 0xff7c1d);
          trail(.64, .75, 100 + 70 * side, 44, 100 + 55 * side, 25,
              100 + 74 * side, 8, 0xffc241);
          ray(.91, .77, 100 + 69 * side, 51, 100 + 51 * side, 12, 0xff9137);
        }
        star(1.09, .7, 92, 83, 13, 0xffc881);
        break;
      case 'emerald':
        // New shoots unfurl along the lower arc beneath the original laurels.
        for (final side in [-1.0, 1.0]) {
          trail(.42, 1.25, 100 + 13 * side, 148, 100 + 64 * side, 150,
              100 + 81 * side, 101, 0xaaff89);
          for (int i = 0; i < 5; i++) {
            final p = pulse(.36 + i * .16, 1.07);
            final theta = i * .22;
            final x = 100 + side * (18 + 73 * sin(theta));
            final y = 147 - 69 * (1 - cos(theta));
            final angle = (side > 0 ? 0.0 : pi) + side * (.96 - theta - .69 * p);
            shard(x, y, angle, 26 * p, 7 * p, 0x58dd72, p);
            shard(x, y, angle, 21 * p, 1.8 * p, 0xf1ff98, p);
          }
        }
        ring(100, 84, 18, 22, 0, 3, 0x85ffcb, pulse(.96, 1));
        // Light the two laurel branches from bottom to tip.
        for (final side in [-1.0, 1.0]) {
          trail(0, 1.46, 100 + side * 34, 119, 100 + side * 89, 84,
              100 + side * 51, 9, 0xcdff79);
          leaf(.05, 54, 111, 92, 89, side);
          leaf(.32, 65, 85, 92, 51, side);
          leaf(.59, 68, 61, 81, 21, side);
          leaf(.86, 59, 37, 50, 7, side);
        }
        bloom(1.08, .93, 100, 84, 30, 0x38ffbb, .65);
        star(1.23, .6, 100, 60, 12, 0xbaffd0);
        break;
      case 'amethyst':
        // Small two-tone crystals rise at alternating speeds outside the bowl.
        for (int i = -2; i <= 2; i++) {
          final x = 100.0 + i * 19;
          final start = .15 + (i + 2) * .21;
          facet(start, .81, x, 63, x + 17, 64, 100 + i * 9.0, 119, 0xf0b4ff);
          ray(start, .81, 100 + i * 9.0, 119, x, 63, 0xe7a6ff);
        }
        for (final side in [-1.0, 1.0]) {
          for (int i = 0; i < 3; i++) {
            final start = .12 + i * .32 + (side < 0 ? 0.0 : .12);
            final t = time - start;
            final p = pulse(start, 1.14);
            final x = 100 + side * (52 + 13 * i + 5 * sin(4 * t));
            final y = 153 - t * (55 + i * 12);
            final w = (8 + 4 * cos(6 * t)) * p;
            facet(start, 1.14, x, y - 13, x + w, y, x, y + 13, 0xf8ddff);
            facet(start, 1.14, x, y - 13, x - w, y, x, y + 13, 0xb85bff);
            disc(x, y - 11, 2.4 * p, 0xffe6ff, p);
          }
        }
        trail(.88, 1.05, 44, 53, 100, 69, 156, 53, 0xfeccff);
        // The crystal tips conduct light inwards in three stages.
        for (final side in [-1.0, 1.0]) {
          ray(.02, .68, 100 + 48 * side, 58, 100 + 62 * side, 32, 0xe9aaff);
          star(.31, .48, 100 + 62 * side, 32, 10, 0xecc0ff);
          ray(.42, .7, 100 + 29 * side, 56, 100 + 37 * side, 17, 0xc798ff);
          star(.72, .52, 100 + 37 * side, 17, 12, 0xedbcff);
        }
        ray(.74, .82, 100, 110, 100, 11, 0xf2bcff);
        bloom(.89, 1, 100, 44, 43, 0xd26fff, .68);
        star(1.06, .94, 100, 16, 16, 0xf3cbff);
        break;
      case 'pearl':
        // A shell opens in concentric waves; bubbles rise with a drifting highlight.
        for (int i = 0; i < 3; i++) {
          final wave = pulse(.17 + .32 * i, 1.19);
          final radius = 23 + 43 * (time - .17 - .32 * i);
          ring(100, 84, radius, radius * .65, -.2 + i * .2, 2.6,
              i == 1 ? 0x9dfaff : 0xffedce, .7 * wave);
        }
        for (int i = 0; i < 6; i++) {
          final start = .07 + i * .18;
          final t = time - start;
          final p = pulse(start, 1.03);
          final x = 100 + (i.isEven ? -1.0 : 1.0) * (38 + i * 7 + sin(t * 5) * 6);
          final y = 146 - 76 * t;
          final r = p * (i.isEven ? 9 : 6);
          disc(x, y, r, 0xe2d6ff, .41 * p);
          ring(x, y, r, r, 0, 1.6, 0xb2f8ff, p);
          disc(x - r * .38, y - r * .4, r * .31, 0xfff9ea, p);
        }
        // A soft fan of nacre, followed by a moving reflection on the pearl.
        for (int i = -3; i <= 3; i++) {
          final a = i * .27;
          bloom(.04 + (i + 3) * .14, .75, 100 + sin(a) * 55,
              84 - cos(a) * 55, 22, i < 0 ? 0xffc9bf : 0xe3e0ff, .67);
        }
        bloom(.64, 1.37, 100, 84, 34, 0xffefcf, .72);
        trail(.88, 1, 82, 86, 85, 61, 111, 70, 0xfff4ef);
        star(1.24, .69, 93, 72, 11, 0xffedf5);
        break;
      case 'obsidian':
        // Transit over the sun. The corona peaks only at totality.
        final eclipse = pulse(.01, 2.06);
        final totality = pulse(.5, 1.1);
        final travel = (time - 1.04) * 55;
        bloom(.04, 1.98, 100, 86, 51, 0xff7f16, .86);
        disc(100, 86, 20, 0xffcb5a, min(1.0, eclipse * 2));
        shadowDisc(100, 86, 20, travel, min(1.0, eclipse * 2));
        ring(100, 86, 21, 21, 0, 3.2, 0xffde86, eclipse);
        for (int i = 0; i < 16; i++) {
          final a = i * pi / 8 + time * .24;
          shard(100 + 22 * cos(a), 86 + 22 * sin(a), a,
              (24 + 12 * sin(i * 5 + time * 8)) * totality, 3.2, 0xffaa34, totality);
        }
        // Keep the black disc unobscured as the corona revolves.
        arc(.02, 1.85, 100, 86, 20, 2.45, 2 * pi, 0xff9825);
        arc(.22, 1.48, 100, 86, 20, 2.45 + pi, 2 * pi, 0xffc555);
        star(1.17, .78, 118, 79, 20, 0xffb837);
        break;
      case 'diamond':
        // Refract the beam into three colours and send it through both wings.
        for (final side in [-1.0, 1.0]) {
          for (int i = 0; i < 3; i++) {
            final p = pulse(.11 + i * .17, 1.02);
            final a = (side > 0 ? 0.0 : pi) + side * (.86 - .51 * i);
            shard(100 + side * 22, 61, a, 74 * p, 6.4 * p,
                i == 0 ? 0xb9a7ff : (i == 1 ? 0x59e5ff : 0xe9ffff), p);
          }
          for (int i = 0; i < 4; i++) {
            final t = time - .67 - i * .16;
            final p = pulse(.67 + i * .16, .89);
            final x = 100 + side * (43 + 13 * i - 11 * t);
            final y = 110 - 8 * i + t * t * 57;
            shard(x, y, -pi / 2 + side * (.56 + .5 * t), 24 * p, 6 * p, 0xd1f8ff, p);
            disc(x, y, 2.4 * p, 0x79ceff, p);
          }
        }
        ring(100, 51, 31 + 33 * time, 7 + 7 * time, -.14, 2.2, 0xc3fdff, pulse(.75, 1.16));
        // Sequential reflections on individual wing feathers, then refraction.
        for (final side in [-1.0, 1.0]) {
          ray(0, .63, 100 + 29 * side, 112, 100 + 54 * side, 115, 0xb2dbff);
          ray(.14, .63, 100 + 35 * side, 101, 100 + 76 * side, 92, 0xb6edff);
          ray(.28, .71, 100 + 41 * side, 90, 100 + 91 * side, 58, 0xe3fcff);
          trail(.4, .75, 100 + 40 * side, 81, 100 + 75 * side, 55,
              100 + 85 * side, 15, 0xd1f9ff);
          facet(.86, .74, 100, 79, 100 + 34 * side, 48, 100, 49, 0x5ce8ff);
        }
        ray(.86, .87, 65, 48, 135, 48, 0xc1faff);
        star(1.08, .92, 111, 36, 24, 0xc1faff);
        break;
      case 'rank1':
        // A paired gold fountain with gravity and rotating confetti.
        for (final side in [-1.0, 1.0]) {
          for (int i = 0; i < 7; i++) {
            final start = .07 + i * .1;
            final t = time - start;
            final p = pulse(start, 1.24);
            final x = 100 + side * (37 + (23 + 5 * i) * t - 8 * t * t);
            final y = 142 - (188 + i * 18) * t + 240 * t * t;
            shard(x, y, side * (5 * t + i), 18 * p, (3.4 + 2 * cos(13 * t)) * p,
                i.isEven ? 0xffd660 : 0xfff8cf, p);
          }
        }
        ring(100, 167, 21 + 30 * time, 10, 0, 3, 0xffdb58, pulse(.61, 1.36));
        for (final side in [-1.0, 1.0]) {
          trail(.05, 1.14, 100 + 31 * side, 114, 100 + 90 * side, 86,
              100 + 91 * side, 15, 0xffd451);
          star(.76, .7, 100 + 84 * side, 24, 13, 0xffee98);
        }
        trail(.69, 1.05, 41, 22, 100, 42, 159, 22, 0xffeb9a);
        star(1.18, .79, 100, 165, 18, 0xffdf6c);
        break;
      case 'rank2':
        // Silver ribbons circle the foot, then peel off as cold sparks.
        for (final side in [-1.0, 1.0]) {
          final p = pulse(.04, 1.92);
          ring(100, 152, 39 + 22 * p, 12, side * .34 * cos(time * 3),
              2.7, 0xacf2ff, .87 * p);
          trail(.12, 1.26, 100, 165, 100 + 94 * side, 157,
              100 + 74 * side, 62, 0xc1eeff);
          star(.55, 1.16, 100 + 71 * side, 133 - 15 * time, 13, 0xc6f4ff);
        }
        for (final side in [-1.0, 1.0]) {
          ray(.08, .59, 100 + 41 * side, 110, 100 + 80 * side, 91, 0xacf2ff);
          ray(.43, .64, 100 + 56 * side, 85, 100 + 92 * side, 54, 0xcdeaff);
          ray(.77, .69, 100 + 61 * side, 62, 100 + 73 * side, 23, 0xcef9ff);
        }
        star(1.08, .84, 100, 163, 16, 0x73c7ff);
        break;
      case 'rank3':
        // Copper wreath around the foot, followed by drifting embers.
        for (final side in [-1.0, 1.0]) {
          for (int i = 0; i < 5; i++) {
            final t = time - .13 * i;
            final p = pulse(.13 * i, 1.47);
            final a = .44 + i * .22;
            final x = 100 + side * (39 + 44 * sin(a));
            final y = 103 + 66 * cos(a) - 25 * t;
            shard(x, y, -pi / 2 + side * sin(4 * t), 17 * p, 6 * p, 0xff9d55, p);
            disc(x, y - 5, 2.7 * p, 0xffefb8, p);
          }
        }
        bloom(.02, 1.06, 100, 163, 22, 0xff7830, .8);
        for (final side in [-1.0, 1.0]) {
          trail(.28, 1.05, 100 + 43 * side, 112, 100 + 78 * side, 94,
              100 + 76 * side, 30, 0xffb275);
        }
        trail(.84, .93, 157, 21, 100, 36, 43, 21, 0xffdda3);
        star(1.23, .65, 48, 22, 12, 0xffac60);
        break;
    }
  }
}
