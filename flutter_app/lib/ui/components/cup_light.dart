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

  void draw(String name) {
    switch (name) {
      case 'bronze':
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
        // Trace the crescent, with a second cool reflection on the lip.
        arc(.04, 1.25, 100, 59, 21, .53, 4.12, 0xd9eeff);
        star(.76, .66, 104, 35, 14, 0xc3e6ff);
        trail(1.03, .85, 43, 16, 93, 30, 153, 17, 0xe9f9ff);
        break;
      case 'gold':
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
        // Keep the black disc unobscured as the corona revolves.
        arc(.02, 1.85, 100, 86, 20, 2.45, 2 * pi, 0xff9825);
        arc(.22, 1.48, 100, 86, 20, 2.45 + pi, 2 * pi, 0xffc555);
        star(1.17, .78, 118, 79, 20, 0xffb837);
        break;
      case 'diamond':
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
        for (final side in [-1.0, 1.0]) {
          trail(.05, 1.14, 100 + 31 * side, 114, 100 + 90 * side, 86,
              100 + 91 * side, 15, 0xffd451);
          star(.76, .7, 100 + 84 * side, 24, 13, 0xffee98);
        }
        trail(.69, 1.05, 41, 22, 100, 42, 159, 22, 0xffeb9a);
        star(1.18, .79, 100, 165, 18, 0xffdf6c);
        break;
      case 'rank2':
        for (final side in [-1.0, 1.0]) {
          ray(.08, .59, 100 + 41 * side, 110, 100 + 80 * side, 91, 0xacf2ff);
          ray(.43, .64, 100 + 56 * side, 85, 100 + 92 * side, 54, 0xcdeaff);
          ray(.77, .69, 100 + 61 * side, 62, 100 + 73 * side, 23, 0xcef9ff);
        }
        star(1.08, .84, 100, 163, 16, 0x73c7ff);
        break;
      case 'rank3':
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
