import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../data/curriculum/visual_concept_catalog.dart';

/// Shared lesson illustrations with vector and symbol fallbacks.
class VectorObjectArt extends StatelessWidget {
  static const columns = 8;
  static const rows = 6;
  static const artwork = <VisualConceptId, int>{
    VisualConceptId.u1f347: 0, // 🍇
    VisualConceptId.u1f353: 1, // 🍓
    VisualConceptId.u1f351: 2, // 🍑
    VisualConceptId.u1f349: 3, // 🍉
    VisualConceptId.u1f34d: 4, // 🍍
    VisualConceptId.u1f352: 5, // 🍒
    VisualConceptId.u1f350: 6, // 🍐
    VisualConceptId.u1f34b: 7, // 🍋
    VisualConceptId.u1f345: 8, // 🍅
    VisualConceptId.u1f954: 9, // 🥔
    VisualConceptId.u1f955: 10, // 🥕
    VisualConceptId.u1f952: 11, // 🥒
    VisualConceptId.u1f9c5: 12, // 🧅
    VisualConceptId.bellPepper: 13, // 🫑
    VisualConceptId.u1f9c4: 14, // 🧄
    VisualConceptId.u1f346: 15, // 🍆
    VisualConceptId.u1f469_200d_2695_fe0f: 16, // 👩‍⚕️
    VisualConceptId.u1f468_200d_1f373: 17, // 👨‍🍳
    VisualConceptId.u1f469_200d_1f692: 18, // 👩‍🚒
    VisualConceptId.u1f468_200d_1f680: 19, // 👨‍🚀
    VisualConceptId.u1f469_200d_1f3eb: 20, // 👩‍🏫
    VisualConceptId.u1f46e: 21, // 👮
    VisualConceptId.nurse: 22, // پرستار
    VisualConceptId.engineer: 23, // مهندس
    VisualConceptId.u1f695: 24, // 🚕
    VisualConceptId.u1f681: 25, // 🚁
    VisualConceptId.u26f5: 26, // ⛵
    VisualConceptId.u1f691: 27, // 🚑
    VisualConceptId.u1f680: 28, // 🚀
    VisualConceptId.u1f69c: 29, // 🚜
    VisualConceptId.u1f687: 30, // 🚇
    VisualConceptId.car: 31, // 🚗
    VisualConceptId.u1f418: 32, // 🐘
    VisualConceptId.u1f407: 33, // 🐇
    VisualConceptId.u1f412: 34, // 🐒
    VisualConceptId.u1f992: 35, // 🦒
    VisualConceptId.u1f42f: 36, // 🐯
    VisualConceptId.u1f98a: 37, // 🦊
    VisualConceptId.u1f411: 38, // 🐑
    VisualConceptId.u1f410: 39, // 🐐
    VisualConceptId.u1f414: 40, // 🐔
    VisualConceptId.u1f986: 41, // 🦆
    VisualConceptId.u1f422: 42, // 🐢
    VisualConceptId.u1f438: 43, // 🐸
    VisualConceptId.u1f981: 44, // 🦁
    VisualConceptId.u1f43b: 45, // 🐻
    VisualConceptId.u1f416: 46, // 🐖
    VisualConceptId.u1f98b: 47, // 🦋
  };
  final VisualConceptId concept;
  final double size;

  const VectorObjectArt({
    super.key,
    required this.concept,
    this.size = 86,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cell = artwork[concept];
    if (cell != null) {
      // One shared decoded texture. Clip just the selected 192 px tile.
      return Semantics(image: true, label: concept.defaultLabelFa, child: SizedBox.square(
        dimension: size,
        child: ClipRect(child: OverflowBox(
          minWidth: size * columns, maxWidth: size * columns,
          minHeight: size * rows, maxHeight: size * rows,
          alignment: Alignment(
            2 * (cell % columns) / (columns - 1) - 1,
            2 * (cell ~/ columns) / (rows - 1) - 1,
          ),
          child: Image.asset('assets/art/vocabulary.webp', fit: BoxFit.fill,
              excludeFromSemantics: true, filterQuality: FilterQuality.medium),
        )),
      ));
    }
    final symbol = concept.symbol;
    if (symbol != null) {
      return Semantics(
        image: true,
        label: concept.defaultLabelFa,
        child: ExcludeSemantics(child: SizedBox.square(
          dimension: size,
          child: Center(child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(symbol, textScaler: TextScaler.noScaling,
                style: TextStyle(inherit: false, fontSize: size * .82, height: 1.1,
                    color: isDark ? Colors.white : Colors.black87,
                    fontFamilyFallback: const ['Noto Color Emoji', 'Apple Color Emoji', 'Segoe UI Emoji'])),
          )),
        )),
      );
    }
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _VectorObjectPainter(concept: concept, isDark: isDark),
      ),
    );
  }
}

class _VectorObjectPainter extends CustomPainter {
  final VisualConceptId concept;
  final bool isDark;

  const _VectorObjectPainter({required this.concept, required this.isDark});

  Paint _fill(Color c) => Paint()
    ..color = c
    ..style = PaintingStyle.fill
    ..isAntiAlias = true;

  Paint _stroke(Color c, double w, {StrokeCap cap = StrokeCap.round}) => Paint()
    ..color = c
    ..style = PaintingStyle.stroke
    ..strokeWidth = w
    ..strokeCap = cap
    ..strokeJoin = StrokeJoin.round
    ..isAntiAlias = true;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    final scale = math.min(size.width, size.height) / 100.0;
    canvas.scale(scale, scale);

    switch (concept) {
      case VisualConceptId.milk:
        _drawMilk(canvas);
      case VisualConceptId.sugar:
        _drawSugar(canvas);
      case VisualConceptId.tea:
        _drawTea(canvas);
      case VisualConceptId.coffee:
        _drawCoffee(canvas);
      case VisualConceptId.water:
        _drawWater(canvas);
      case VisualConceptId.cookie:
        _drawCookie(canvas);
      case VisualConceptId.bread:
        _drawBread(canvas);
      case VisualConceptId.apple:
        _drawApple(canvas);
      case VisualConceptId.banana:
        _drawBanana(canvas);
      case VisualConceptId.orange:
        _drawOrange(canvas);
      case VisualConceptId.egg:
        _drawEgg(canvas);
      case VisualConceptId.cheese:
        _drawCheese(canvas);
      case VisualConceptId.soup:
        _drawSoup(canvas);
      case VisualConceptId.rice:
        _drawRice(canvas);
      case VisualConceptId.meat:
        _drawMeat(canvas);
      case VisualConceptId.fish:
        _drawFish(canvas);
      case VisualConceptId.cake:
        _drawCake(canvas);
      case VisualConceptId.juice:
        _drawJuice(canvas);
      case VisualConceptId.salt:
        _drawSalt(canvas);
      case VisualConceptId.iceCream:
        _drawIceCream(canvas);
      case VisualConceptId.pizza:
        _drawPizza(canvas);
      case VisualConceptId.salad:
        _drawSalad(canvas);
      case VisualConceptId.honey:
        _drawHoney(canvas);
      case VisualConceptId.butter:
        _drawButter(canvas);
      case VisualConceptId.cat:
        _drawCat(canvas);
      case VisualConceptId.dog:
        _drawDog(canvas);
      case VisualConceptId.bird:
        _drawBird(canvas);
      case VisualConceptId.horse:
        _drawHorse(canvas);
      case VisualConceptId.cow:
        _drawCow(canvas);
      case VisualConceptId.book:
        _drawBook(canvas);
      case VisualConceptId.pen:
        _drawPen(canvas);
      case VisualConceptId.key:
        _drawKey(canvas);
      case VisualConceptId.phone:
        _drawPhone(canvas);
      case VisualConceptId.bag:
        _drawBag(canvas);
      case VisualConceptId.cup:
        _drawCup(canvas);
      case VisualConceptId.chair:
        _drawChair(canvas);
      case VisualConceptId.table:
        _drawTable(canvas);
      case VisualConceptId.bed:
        _drawBed(canvas);
      case VisualConceptId.door:
        _drawDoor(canvas);
      case VisualConceptId.window:
        _drawWindow(canvas);
      case VisualConceptId.clock:
        _drawClock(canvas);
      case VisualConceptId.watch:
        _drawWatch(canvas);
      case VisualConceptId.camera:
        _drawCamera(canvas);
      case VisualConceptId.computer:
        _drawComputer(canvas);
      case VisualConceptId.letter:
        _drawLetter(canvas);
      case VisualConceptId.newspaper:
        _drawNewspaper(canvas);
      case VisualConceptId.money:
        _drawMoney(canvas);
      case VisualConceptId.ticket:
        _drawTicket(canvas);
      case VisualConceptId.passport:
        _drawPassport(canvas);
      case VisualConceptId.gift:
        _drawGift(canvas);
      case VisualConceptId.umbrella:
        _drawUmbrella(canvas);
      case VisualConceptId.glasses:
        _drawGlasses(canvas);
      case VisualConceptId.hat:
        _drawHat(canvas);
      case VisualConceptId.shirt:
        _drawShirt(canvas);
      case VisualConceptId.shoe:
        _drawShoe(canvas);
      case VisualConceptId.mirror:
        _drawMirror(canvas);
      case VisualConceptId.lamp:
        _drawLamp(canvas);
      case VisualConceptId.car:
        _drawCar(canvas);
      case VisualConceptId.bus:
        _drawBus(canvas);
      case VisualConceptId.train:
        _drawTrain(canvas);
      case VisualConceptId.airplane:
        _drawAirplane(canvas);
      case VisualConceptId.bicycle:
        _drawBicycle(canvas);
      case VisualConceptId.ship:
        _drawShip(canvas);
      case VisualConceptId.house:
        _drawHouse(canvas);
      case VisualConceptId.school:
        _drawSchool(canvas);
      case VisualConceptId.hospital:
        _drawHospital(canvas);
      case VisualConceptId.shop:
        _drawShop(canvas);
      case VisualConceptId.restaurant:
        _drawRestaurant(canvas);
      case VisualConceptId.hotel:
        _drawHotel(canvas);
      case VisualConceptId.park:
        _drawPark(canvas);
      case VisualConceptId.airport:
        _drawAirport(canvas);
      case VisualConceptId.sun:
        _drawSun(canvas);
      case VisualConceptId.moon:
        _drawMoon(canvas);
      case VisualConceptId.star:
        _drawStar(canvas);
      case VisualConceptId.rain:
        _drawRain(canvas);
      case VisualConceptId.snow:
        _drawSnow(canvas);
      case VisualConceptId.fire:
        _drawFire(canvas);
      case VisualConceptId.tree:
        _drawTree(canvas);
      case VisualConceptId.flower:
        _drawFlower(canvas);
      case VisualConceptId.mountain:
        _drawMountain(canvas);
      case VisualConceptId.sea:
        _drawSea(canvas);
      default:
        assert(concept.symbol != null);
    }
    canvas.restore();
  }

  void _shadowOval(Canvas c, double cx, double cy, double rx, double ry) {
    c.drawOval(
      Rect.fromCenter(center: Offset(cx, cy), width: rx * 2, height: ry * 2),
      _fill(isDark ? const Color(0x33000000) : const Color(0x18000000)),
    );
  }

  // ── Drinks & Food ──
  void _drawMilk(Canvas c) {
    _shadowOval(c, 50, 88, 30, 5);
    // Carton body
    c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(20, 32, 36, 54), const Radius.circular(6)), _fill(const Color(0xFFEDF6FC)));
    c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(20, 44, 36, 30), const Radius.circular(2)), _fill(const Color(0xFF49AEEB)));
    // Carton roof
    final roof = Path()
      ..moveTo(20, 32)
      ..lineTo(30, 18)
      ..lineTo(48, 18)
      ..lineTo(56, 32)
      ..close();
    c.drawPath(roof, _fill(const Color(0xFFBAE2F9)));
    c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(30, 12, 16, 7), const Radius.circular(3)), _fill(const Color(0xFF288CC9)));
    c.drawCircle(const Offset(38, 59), 7, _fill(Colors.white));
    // Glass of milk in front
    final glass = Path()
      ..moveTo(54, 48)
      ..lineTo(80, 48)
      ..lineTo(75, 86)
      ..lineTo(59, 86)
      ..close();
    c.drawPath(glass, _fill(const Color(0xFFC5E6F7)));
    final milkFill = Path()
      ..moveTo(56, 56)
      ..lineTo(78, 56)
      ..lineTo(74, 83)
      ..lineTo(60, 83)
      ..close();
    c.drawPath(milkFill, _fill(Colors.white));
    c.drawPath(glass, _stroke(const Color(0xFF91CEEE), 2));
  }

  void _drawSugar(Canvas c) {
    _shadowOval(c, 50, 88, 30, 5);
    // Blue sugar bag matching clean geometric packet
    c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(22, 20, 52, 66), const Radius.circular(10)), _fill(const Color(0xFF1CB0F6)));
    c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(27, 13, 42, 11), const Radius.circular(5)), _fill(const Color(0xFF0E8AC9)));
    c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(22, 29, 52, 6), const Radius.circular(2)), _fill(const Color(0xFF8BE0FF)));
    c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(22, 74, 52, 6), const Radius.circular(2)), _fill(const Color(0xFF8BE0FF)));
    // White teacup emblem on packet
    final cup = Path()
      ..moveTo(35, 50)
      ..quadraticBezierTo(36, 65, 48, 65)
      ..quadraticBezierTo(60, 65, 61, 50)
      ..close();
    c.drawPath(cup, _fill(Colors.white));
    c.drawArc(const Rect.fromLTWH(57, 52, 9, 9), -math.pi / 2, math.pi, false, _stroke(Colors.white, 2.5));
    c.drawCircle(const Offset(45, 41), 2.2, _fill(Colors.white));
    c.drawCircle(const Offset(52, 43), 2.2, _fill(Colors.white));
    // Sugar cubes at bottom-right
    c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(64, 62, 16, 15), const Radius.circular(3)), _fill(const Color(0xFFF4F4F5)));
    c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(58, 72, 16, 15), const Radius.circular(3)), _fill(Colors.white));
    c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(72, 73, 15, 14), const Radius.circular(3)), _fill(const Color(0xFFE4E4E7)));
  }

  void _drawTea(Canvas c) {
    _shadowOval(c, 50, 86, 28, 5);
    // Saucer
    c.drawOval(const Rect.fromLTWH(16, 72, 66, 14), _fill(const Color(0xFFF9C80E)));
    // Mug body
    final mug = Path()
      ..moveTo(23, 38)
      ..lineTo(71, 38)
      ..quadraticBezierTo(70, 77, 47, 77)
      ..quadraticBezierTo(24, 77, 23, 38)
      ..close();
    c.drawPath(mug, _fill(const Color(0xFF1CB0F6)));
    // Handle
    c.drawArc(const Rect.fromLTWH(67, 45, 16, 20), -math.pi / 2, math.pi, false, _stroke(const Color(0xFF1CB0F6), 5.5));
    // Tea liquid top
    c.drawOval(const Rect.fromLTWH(25, 34, 44, 10), _fill(const Color(0xFFD97706)));
    // Teabag string + tag
    c.drawLine(const Offset(52, 40), const Offset(59, 60), _stroke(const Color(0xFFE4E4E7), 1.8));
    c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(53, 56, 11, 13), const Radius.circular(2)), _fill(const Color(0xFF58CC02)));
    // Steam
    c.drawArc(const Rect.fromLTWH(38, 16, 8, 14), -0.4, 2.2, false, _stroke(const Color(0xFFA1A1AA), 2.5));
    c.drawArc(const Rect.fromLTWH(50, 14, 8, 14), -0.4, 2.2, false, _stroke(const Color(0xFFA1A1AA), 2.5));
  }

  void _drawCoffee(Canvas c) {
    _shadowOval(c, 50, 88, 28, 5);
    // Glass coffee pot / carafe
    c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(26, 36, 46, 48), const Radius.circular(18)), _fill(const Color(0xFF6B3E26)));
    c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(26, 32, 46, 16), const Radius.circular(6)), _fill(const Color(0xFFD4ECFA)));
    c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(24, 22, 50, 11), const Radius.circular(4)), _fill(const Color(0xFF3F2316)));
    // Handle
    c.drawArc(const Rect.fromLTWH(66, 36, 18, 28), -math.pi / 2, math.pi, false, _stroke(const Color(0xFF3F2316), 6));
    // Specular highlight
    c.drawLine(const Offset(34, 46), const Offset(34, 68), _stroke(const Color(0x55FFFFFF), 4));
  }

  void _drawWater(Canvas c) {
    _shadowOval(c, 50, 88, 26, 5);
    final drop = Path()
      ..moveTo(50, 14)
      ..cubicTo(74, 42, 78, 58, 78, 66)
      ..arcToPoint(const Offset(22, 66), radius: const Radius.circular(28))
      ..cubicTo(22, 58, 26, 42, 50, 14)
      ..close();
    c.drawPath(drop, _fill(const Color(0xFF1CB0F6)));
    c.drawArc(const Rect.fromLTWH(31, 46, 16, 26), 2.2, 1.3, false, _stroke(const Color(0xFFBAE6FD), 4.5));
  }

  void _drawCookie(Canvas c) {
    _shadowOval(c, 50, 86, 28, 5);
    // Back cookie
    c.drawCircle(const Offset(58, 46), 26, _fill(const Color(0xFFB4692D)));
    // Front cookie
    c.drawCircle(const Offset(43, 57), 27, _fill(const Color(0xFFDE8F47)));
    const chips = [
      Offset(35, 48), Offset(52, 45), Offset(40, 62), Offset(56, 63), Offset(32, 66), Offset(46, 54),
    ];
    for (final pt in chips) {
      c.drawCircle(pt, 3.6, _fill(const Color(0xFF4A2511)));
    }
  }

  void _drawBread(Canvas c) {
    _shadowOval(c, 50, 82, 34, 5);
    c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(14, 34, 72, 42), const Radius.circular(21)), _fill(const Color(0xFFD98A3C)));
    c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(20, 40, 60, 26), const Radius.circular(14)), _fill(const Color(0xFFF5C16C)));
    for (final dx in [33.0, 49.0, 65.0]) {
      c.drawLine(Offset(dx - 4, 41), Offset(dx + 4, 51), _stroke(const Color(0xFFB86B21), 4));
    }
  }

  void _drawApple(Canvas c) {
    _shadowOval(c, 50, 88, 24, 5);
    c.drawCircle(const Offset(40, 56), 23, _fill(const Color(0xFFEF4444)));
    c.drawCircle(const Offset(60, 56), 23, _fill(const Color(0xFFDC2626)));
    c.drawOval(const Rect.fromLTWH(28, 38, 44, 44), _fill(const Color(0xFFEF4444)));
    c.drawLine(const Offset(50, 36), const Offset(54, 20), _stroke(const Color(0xFF78350F), 4.5));
    c.drawOval(const Rect.fromLTWH(53, 18, 16, 10), _fill(const Color(0xFF22C55E)));
    c.drawArc(const Rect.fromLTWH(31, 45, 14, 22), 2.5, 1.3, false, _stroke(const Color(0x66FFFFFF), 4));
  }

  void _drawBanana(Canvas c) {
    _shadowOval(c, 52, 85, 28, 5);
    final b = Path()
      ..moveTo(22, 66)
      ..quadraticBezierTo(52, 86, 82, 34)
      ..quadraticBezierTo(84, 22, 76, 20)
      ..quadraticBezierTo(60, 58, 22, 56)
      ..close();
    c.drawPath(b, _fill(const Color(0xFFFACC15)));
    c.drawPath(b, _stroke(const Color(0xFFEAB308), 2));
    c.drawRect(const Rect.fromLTWH(74, 17, 6, 6), _fill(const Color(0xFF78350F)));
  }

  void _drawOrange(Canvas c) {
    _shadowOval(c, 50, 88, 25, 5);
    c.drawCircle(const Offset(50, 56), 29, _fill(const Color(0xFFF97316)));
    c.drawCircle(const Offset(42, 46), 6, _fill(const Color(0xFFFB923C)));
    c.drawOval(const Rect.fromLTWH(49, 17, 16, 10), _fill(const Color(0xFF22C55E)));
  }

  void _drawEgg(Canvas c) {
    _shadowOval(c, 50, 88, 22, 5);
    final egg = Path()
      ..moveTo(50, 18)
      ..cubicTo(72, 18, 76, 56, 72, 72)
      ..arcToPoint(const Offset(28, 72), radius: const Radius.circular(24))
      ..cubicTo(24, 56, 28, 18, 50, 18)
      ..close();
    c.drawPath(egg, _fill(const Color(0xFFFEF3C7)));
    c.drawPath(egg, _stroke(const Color(0xFFF59E0B), 2));
  }

  void _drawCheese(Canvas c) {
    _shadowOval(c, 50, 84, 32, 5);
    final wedge = Path()
      ..moveTo(16, 52)
      ..lineTo(82, 30)
      ..lineTo(84, 72)
      ..lineTo(16, 76)
      ..close();
    c.drawPath(wedge, _fill(const Color(0xFFFACC15)));
    c.drawCircle(const Offset(40, 62), 6, _fill(const Color(0xFFD97706)));
    c.drawCircle(const Offset(64, 56), 8, _fill(const Color(0xFFD97706)));
    c.drawCircle(const Offset(56, 43), 4, _fill(const Color(0xFFD97706)));
  }

  void _drawSoup(Canvas c) {
    _shadowOval(c, 50, 84, 30, 5);
    c.drawArc(const Rect.fromLTWH(16, 36, 68, 52), 0, math.pi, true, _fill(const Color(0xFFEA580C)));
    c.drawOval(const Rect.fromLTWH(16, 48, 68, 18), _fill(const Color(0xFFFDE047)));
    c.drawCircle(const Offset(38, 56), 4, _fill(const Color(0xFF22C55E)));
    c.drawCircle(const Offset(58, 58), 4, _fill(const Color(0xFFEF4444)));
    c.drawLine(const Offset(40, 32), const Offset(40, 18), _stroke(const Color(0xFFA1A1AA), 3));
    c.drawLine(const Offset(58, 30), const Offset(58, 16), _stroke(const Color(0xFFA1A1AA), 3));
  }

  void _drawRice(Canvas c) {
    _shadowOval(c, 50, 85, 28, 5);
    c.drawArc(const Rect.fromLTWH(18, 22, 64, 52), math.pi, math.pi, true, _fill(Colors.white));
    c.drawArc(const Rect.fromLTWH(16, 26, 68, 60), 0, math.pi, true, _fill(const Color(0xFF38BDF8)));
    c.drawRect(const Rect.fromLTWH(34, 80, 32, 6), _fill(const Color(0xFF0284C7)));
    c.drawLine(const Offset(58, 38), const Offset(82, 16), _stroke(const Color(0xFF92400E), 3.5));
    c.drawLine(const Offset(64, 42), const Offset(88, 22), _stroke(const Color(0xFF92400E), 3.5));
  }

  void _drawMeat(Canvas c) {
    _shadowOval(c, 50, 82, 32, 5);
    c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(16, 32, 68, 44), const Radius.circular(20)), _fill(const Color(0xFFB91C1C)));
    c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(22, 38, 56, 30), const Radius.circular(14)), _fill(const Color(0xFFEF4444)));
    c.drawCircle(const Offset(36, 50), 6, _fill(const Color(0xFFFEE2E2)));
    c.drawLine(const Offset(50, 44), const Offset(66, 60), _stroke(const Color(0xFFFCA5A5), 4));
  }

  void _drawFish(Canvas c) {
    _shadowOval(c, 50, 84, 28, 5);
    final tail = Path()..moveTo(70, 50)..lineTo(88, 34)..lineTo(88, 66)..close();
    c.drawPath(tail, _fill(const Color(0xFF0284C7)));
    c.drawOval(const Rect.fromLTWH(16, 30, 58, 40), _fill(const Color(0xFF38BDF8)));
    c.drawCircle(const Offset(30, 46), 4, _fill(Colors.white));
    c.drawCircle(const Offset(29, 46), 2, _fill(const Color(0xFF0F172A)));
  }

  void _drawCake(Canvas c) {
    _shadowOval(c, 50, 86, 30, 5);
    c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(20, 44, 60, 38), const Radius.circular(8)), _fill(const Color(0xFFFDE68A)));
    c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(20, 58, 60, 8), const Radius.circular(2)), _fill(const Color(0xFFF472B6)));
    c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(18, 38, 64, 14), const Radius.circular(7)), _fill(const Color(0xFFEC4899)));
    c.drawRect(const Rect.fromLTWH(47, 22, 6, 18), _fill(const Color(0xFF38BDF8)));
    c.drawOval(const Rect.fromLTWH(46, 12, 8, 12), _fill(const Color(0xFFFACC15)));
  }

  void _drawJuice(Canvas c) {
    _shadowOval(c, 50, 88, 22, 5);
    final cup = Path()..moveTo(30, 36)..lineTo(70, 36)..lineTo(64, 84)..lineTo(36, 84)..close();
    c.drawPath(cup, _fill(const Color(0xFFF97316)));
    c.drawLine(const Offset(55, 36), const Offset(68, 14), _stroke(const Color(0xFFEF4444), 4.5));
    c.drawCircle(const Offset(66, 38), 11, _fill(const Color(0xFFFACC15)));
  }

  void _drawSalt(Canvas c) {
    _shadowOval(c, 50, 86, 22, 5);
    final jar = Path()..moveTo(34, 34)..lineTo(66, 34)..lineTo(72, 82)..lineTo(28, 82)..close();
    c.drawPath(jar, _fill(const Color(0xFFE4E4E7)));
    c.drawArc(const Rect.fromLTWH(34, 20, 32, 26), math.pi, math.pi, true, _fill(const Color(0xFF94A3B8)));
    c.drawRect(const Rect.fromLTWH(37, 50, 26, 22), _fill(const Color(0xFF38BDF8)));
  }

  void _drawIceCream(Canvas c) {
    _shadowOval(c, 50, 90, 18, 4);
    final cone = Path()..moveTo(34, 48)..lineTo(66, 48)..lineTo(50, 88)..close();
    c.drawPath(cone, _fill(const Color(0xFFD97706)));
    c.drawCircle(const Offset(42, 42), 16, _fill(const Color(0xFFF472B6)));
    c.drawCircle(const Offset(58, 42), 16, _fill(const Color(0xFFFDE68A)));
    c.drawCircle(const Offset(50, 28), 16, _fill(const Color(0xFF38BDF8)));
  }

  void _drawPizza(Canvas c) {
    _shadowOval(c, 50, 84, 26, 5);
    final slice = Path()..moveTo(50, 18)..lineTo(84, 74)..lineTo(16, 74)..close();
    c.drawPath(slice, _fill(const Color(0xFFFACC15)));
    c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(15, 68, 70, 12), const Radius.circular(6)), _fill(const Color(0xFFD97706)));
    c.drawCircle(const Offset(50, 44), 6, _fill(const Color(0xFFEF4444)));
    c.drawCircle(const Offset(40, 60), 5.5, _fill(const Color(0xFFEF4444)));
    c.drawCircle(const Offset(62, 58), 5.5, _fill(const Color(0xFFEF4444)));
  }

  void _drawSalad(Canvas c) {
    _shadowOval(c, 50, 84, 28, 5);
    c.drawCircle(const Offset(36, 44), 14, _fill(const Color(0xFF22C55E)));
    c.drawCircle(const Offset(52, 38), 16, _fill(const Color(0xFF4ADE80)));
    c.drawCircle(const Offset(64, 44), 13, _fill(const Color(0xFF16A34A)));
    c.drawCircle(const Offset(46, 44), 5, _fill(const Color(0xFFEF4444)));
    c.drawArc(const Rect.fromLTWH(18, 22, 64, 60), 0, math.pi, true, _fill(const Color(0xFFF8FAFC)));
    c.drawArc(const Rect.fromLTWH(18, 22, 64, 60), 0, math.pi, true, _stroke(const Color(0xFFCBD5E1), 2.5));
  }

  void _drawHoney(Canvas c) {
    _shadowOval(c, 50, 88, 24, 5);
    c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(26, 30, 48, 54), const Radius.circular(14)), _fill(const Color(0xFFF59E0B)));
    c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(32, 20, 36, 12), const Radius.circular(4)), _fill(const Color(0xFF78350F)));
    c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(34, 48, 32, 20), const Radius.circular(5)), _fill(const Color(0xFFFEF3C7)));
  }

  void _drawButter(Canvas c) {
    _shadowOval(c, 50, 82, 34, 5);
    c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(14, 64, 72, 12), const Radius.circular(6)), _fill(const Color(0xFFE2E8F0)));
    c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(24, 38, 52, 28), const Radius.circular(6)), _fill(const Color(0xFFFDE047)));
  }

  // ── Animals ──
  void _drawCat(Canvas c) {
    _shadowOval(c, 50, 88, 28, 5);
    // Ears
    final e1 = Path()..moveTo(24, 42)..lineTo(28, 16)..lineTo(46, 32)..close();
    final e2 = Path()..moveTo(76, 42)..lineTo(72, 16)..lineTo(54, 32)..close();
    c.drawPath(e1, _fill(const Color(0xFFF97316)));
    c.drawPath(e2, _fill(const Color(0xFFF97316)));
    c.drawCircle(const Offset(50, 56), 28, _fill(const Color(0xFFFB923C)));
    c.drawCircle(const Offset(40, 52), 4, _fill(const Color(0xFF1E293B)));
    c.drawCircle(const Offset(60, 52), 4, _fill(const Color(0xFF1E293B)));
    c.drawCircle(const Offset(50, 60), 4, _fill(const Color(0xFFF472B6)));
  }

  void _drawDog(Canvas c) {
    _shadowOval(c, 50, 88, 28, 5);
    c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(16, 32, 18, 38), const Radius.circular(9)), _fill(const Color(0xFF78350F)));
    c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(66, 32, 18, 38), const Radius.circular(9)), _fill(const Color(0xFF78350F)));
    c.drawCircle(const Offset(50, 54), 27, _fill(const Color(0xFFD97706)));
    c.drawOval(const Rect.fromLTWH(38, 54, 24, 18), _fill(const Color(0xFFFEF3C7)));
    c.drawCircle(const Offset(40, 46), 4, _fill(const Color(0xFF0F172A)));
    c.drawCircle(const Offset(60, 46), 4, _fill(const Color(0xFF0F172A)));
    c.drawCircle(const Offset(50, 57), 5, _fill(const Color(0xFF0F172A)));
  }

  void _drawBird(Canvas c) {
    _shadowOval(c, 50, 86, 22, 5);
    c.drawCircle(const Offset(50, 56), 24, _fill(const Color(0xFF38BDF8)));
    final beak = Path()..moveTo(70, 46)..lineTo(86, 52)..lineTo(70, 58)..close();
    c.drawPath(beak, _fill(const Color(0xFFF59E0B)));
    c.drawOval(const Rect.fromLTWH(28, 50, 26, 18), _fill(const Color(0xFF0284C7)));
    c.drawCircle(const Offset(60, 46), 4, _fill(const Color(0xFF0F172A)));
  }

  void _drawHorse(Canvas c) {
    _shadowOval(c, 50, 88, 24, 5);
    final neck = Path()..moveTo(32, 82)..lineTo(36, 30)..lineTo(58, 24)..lineTo(76, 48)..lineTo(66, 58)..lineTo(54, 52)..lineTo(56, 82)..close();
    c.drawPath(neck, _fill(const Color(0xFF92400E)));
    c.drawCircle(const Offset(56, 34), 3.5, _fill(Colors.white));
  }

  void _drawCow(Canvas c) {
    _shadowOval(c, 50, 88, 26, 5);
    c.drawCircle(const Offset(50, 54), 26, _fill(Colors.white));
    c.drawCircle(const Offset(36, 42), 9, _fill(const Color(0xFF1E293B)));
    c.drawCircle(const Offset(60, 48), 4, _fill(const Color(0xFF1E293B)));
    c.drawOval(const Rect.fromLTWH(32, 56, 36, 22), _fill(const Color(0xFFFDA4AF)));
  }

  // ── Everyday Objects ──
  void _drawBook(Canvas c) {
    _shadowOval(c, 50, 88, 28, 5);
    c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(24, 18, 54, 66), const Radius.circular(8)), _fill(const Color(0xFF2563EB)));
    c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(24, 18, 12, 66), const Radius.circular(4)), _fill(const Color(0xFF1D4ED8)));
    c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(26, 72, 50, 10), const Radius.circular(4)), _fill(Colors.white));
    c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(42, 32, 26, 12), const Radius.circular(3)), _fill(const Color(0xFF93C5FD)));
  }

  void _drawPen(Canvas c) {
    _shadowOval(c, 50, 88, 24, 4);
    c.save();
    c.translate(50, 50);
    c.rotate(-0.65);
    c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(-34, -8, 54, 16), const Radius.circular(6)), _fill(const Color(0xFF2563EB)));
    final tip = Path()..moveTo(20, -8)..lineTo(38, 0)..lineTo(20, 8)..close();
    c.drawPath(tip, _fill(const Color(0xFFFACC15)));
    c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(-38, -8, 10, 16), const Radius.circular(4)), _fill(const Color(0xFFEF4444)));
    c.restore();
  }

  void _drawKey(Canvas c) {
    _shadowOval(c, 50, 86, 26, 4);
    c.drawCircle(const Offset(34, 50), 18, _fill(const Color(0xFFF59E0B)));
    c.drawCircle(const Offset(34, 50), 8, _fill(isDark ? const Color(0xFF18181B) : Colors.white));
    c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(48, 45, 38, 10), const Radius.circular(4)), _fill(const Color(0xFFF59E0B)));
    c.drawRect(const Rect.fromLTWH(68, 54, 6, 12), _fill(const Color(0xFFF59E0B)));
    c.drawRect(const Rect.fromLTWH(78, 54, 6, 9), _fill(const Color(0xFFF59E0B)));
  }

  void _drawPhone(Canvas c) {
    _shadowOval(c, 50, 90, 22, 4);
    c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(30, 12, 40, 74), const Radius.circular(10)), _fill(const Color(0xFF18181B)));
    c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(34, 20, 32, 56), const Radius.circular(4)), _fill(const Color(0xFF38BDF8)));
    c.drawCircle(const Offset(50, 81), 3, _fill(const Color(0xFF71717A)));
  }

  void _drawBag(Canvas c) {
    _shadowOval(c, 50, 88, 28, 5);
    c.drawArc(const Rect.fromLTWH(38, 14, 24, 20), math.pi, math.pi, false, _stroke(const Color(0xFFB45309), 5));
    c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(24, 26, 52, 58), const Radius.circular(14)), _fill(const Color(0xFFD97706)));
    c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(32, 50, 36, 22), const Radius.circular(6)), _fill(const Color(0xFFB45309)));
  }

  void _drawCup(Canvas c) {
    _drawTea(c);
  }

  void _drawChair(Canvas c) {
    _shadowOval(c, 50, 88, 24, 4);
    c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(30, 16, 40, 34), const Radius.circular(6)), _fill(const Color(0xFFB45309)));
    c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(26, 50, 48, 10), const Radius.circular(4)), _fill(const Color(0xFFD97706)));
    c.drawRect(const Rect.fromLTWH(30, 60, 7, 26), _fill(const Color(0xFF92400E)));
    c.drawRect(const Rect.fromLTWH(63, 60, 7, 26), _fill(const Color(0xFF92400E)));
  }

  void _drawTable(Canvas c) {
    _shadowOval(c, 50, 86, 36, 4);
    c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(14, 34, 72, 12), const Radius.circular(5)), _fill(const Color(0xFFD97706)));
    c.drawRect(const Rect.fromLTWH(22, 46, 8, 38), _fill(const Color(0xFF92400E)));
    c.drawRect(const Rect.fromLTWH(70, 46, 8, 38), _fill(const Color(0xFF92400E)));
  }

  void _drawBed(Canvas c) {
    _shadowOval(c, 50, 84, 38, 4);
    c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(14, 30, 10, 50), const Radius.circular(4)), _fill(const Color(0xFF78350F)));
    c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(76, 48, 10, 32), const Radius.circular(4)), _fill(const Color(0xFF78350F)));
    c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(24, 52, 54, 20), const Radius.circular(4)), _fill(const Color(0xFF38BDF8)));
    c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(25, 42, 18, 12), const Radius.circular(5)), _fill(Colors.white));
  }

  void _drawDoor(Canvas c) {
    _shadowOval(c, 50, 88, 24, 4);
    c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(28, 14, 44, 72), const Radius.circular(4)), _fill(const Color(0xFFB45309)));
    c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(35, 22, 30, 22), const Radius.circular(3)), _fill(const Color(0xFF92400E)));
    c.drawCircle(const Offset(63, 52), 4, _fill(const Color(0xFFFACC15)));
  }

  void _drawWindow(Canvas c) {
    c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(18, 18, 64, 64), const Radius.circular(6)), _fill(const Color(0xFF92400E)));
    c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(24, 24, 52, 52), const Radius.circular(2)), _fill(const Color(0xFF7DD3FC)));
    c.drawLine(const Offset(50, 22), const Offset(50, 78), _stroke(const Color(0xFF92400E), 4));
    c.drawLine(const Offset(22, 50), const Offset(78, 50), _stroke(const Color(0xFF92400E), 4));
  }

  void _drawClock(Canvas c) {
    _shadowOval(c, 50, 88, 26, 4);
    c.drawCircle(const Offset(50, 50), 34, _fill(const Color(0xFFEF4444)));
    c.drawCircle(const Offset(50, 50), 27, _fill(Colors.white));
    c.drawLine(const Offset(50, 50), const Offset(50, 32), _stroke(const Color(0xFF0F172A), 3.5));
    c.drawLine(const Offset(50, 50), const Offset(64, 54), _stroke(const Color(0xFF0F172A), 3.5));
  }

  void _drawWatch(Canvas c) {
    c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(40, 10, 20, 80), const Radius.circular(6)), _fill(const Color(0xFF334155)));
    c.drawCircle(const Offset(50, 50), 22, _fill(const Color(0xFFF8FAFC)));
    c.drawCircle(const Offset(50, 50), 22, _stroke(const Color(0xFFF59E0B), 4));
    c.drawLine(const Offset(50, 50), const Offset(50, 38), _stroke(const Color(0xFF0F172A), 2.8));
    c.drawLine(const Offset(50, 50), const Offset(59, 52), _stroke(const Color(0xFF0F172A), 2.8));
  }

  void _drawCamera(Canvas c) {
    _shadowOval(c, 50, 84, 30, 5);
    c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(34, 22, 24, 12), const Radius.circular(4)), _fill(const Color(0xFF334155)));
    c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(16, 30, 68, 48), const Radius.circular(10)), _fill(const Color(0xFF1E293B)));
    c.drawCircle(const Offset(50, 54), 17, _fill(const Color(0xFF38BDF8)));
    c.drawCircle(const Offset(50, 54), 10, _fill(const Color(0xFF0F172A)));
    c.drawCircle(const Offset(70, 40), 4, _fill(const Color(0xFFFACC15)));
  }

  void _drawComputer(Canvas c) {
    _shadowOval(c, 50, 84, 36, 4);
    c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(20, 22, 60, 42), const Radius.circular(6)), _fill(const Color(0xFF1E293B)));
    c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(25, 27, 50, 32), const Radius.circular(3)), _fill(const Color(0xFF38BDF8)));
    c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(12, 66, 76, 10), const Radius.circular(4)), _fill(const Color(0xFF94A3B8)));
  }

  void _drawLetter(Canvas c) {
    _shadowOval(c, 50, 80, 32, 4);
    c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(16, 28, 68, 46), const Radius.circular(6)), _fill(const Color(0xFFF8FAFC)));
    c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(16, 28, 68, 46), const Radius.circular(6)), _stroke(const Color(0xFFCBD5E1), 2.5));
    final flap = Path()..moveTo(18, 30)..lineTo(50, 56)..lineTo(82, 30);
    c.drawPath(flap, _stroke(const Color(0xFF38BDF8), 3));
  }

  void _drawNewspaper(Canvas c) {
    _shadowOval(c, 50, 86, 30, 4);
    c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(20, 18, 60, 66), const Radius.circular(6)), _fill(const Color(0xFFE2E8F0)));
    c.drawRect(const Rect.fromLTWH(28, 26, 44, 12), _fill(const Color(0xFF334155)));
    c.drawRect(const Rect.fromLTWH(28, 44, 20, 22), _fill(const Color(0xFF38BDF8)));
    c.drawLine(const Offset(54, 48), const Offset(70, 48), _stroke(const Color(0xFF64748B), 3));
    c.drawLine(const Offset(54, 58), const Offset(70, 58), _stroke(const Color(0xFF64748B), 3));
  }

  void _drawMoney(Canvas c) {
    _shadowOval(c, 50, 80, 34, 5);
    c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(14, 30, 72, 42), const Radius.circular(6)), _fill(const Color(0xFF22C55E)));
    c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(20, 36, 60, 30), const Radius.circular(3)), _stroke(const Color(0xFF86EFAC), 2.5));
    c.drawCircle(const Offset(50, 51), 11, _fill(const Color(0xFF15803D)));
  }

  void _drawTicket(Canvas c) {
    _shadowOval(c, 50, 78, 32, 4);
    c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(14, 32, 72, 38), const Radius.circular(8)), _fill(const Color(0xFFEC4899)));
    c.drawLine(const Offset(62, 34), const Offset(62, 68), _stroke(Colors.white, 2.5));
    c.drawRect(const Rect.fromLTWH(24, 44, 28, 6), _fill(Colors.white));
    c.drawRect(const Rect.fromLTWH(24, 55, 18, 5), _fill(const Color(0xFFFBCFE8)));
  }

  void _drawPassport(Canvas c) {
    _shadowOval(c, 50, 88, 22, 4);
    c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(26, 16, 48, 68), const Radius.circular(8)), _fill(const Color(0xFF1E3A8A)));
    c.drawCircle(const Offset(50, 48), 14, _stroke(const Color(0xFFFACC15), 2.5));
    c.drawRect(const Rect.fromLTWH(34, 70, 32, 5), _fill(const Color(0xFFFACC15)));
  }

  void _drawGift(Canvas c) {
    _shadowOval(c, 50, 88, 28, 5);
    c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(22, 38, 56, 46), const Radius.circular(6)), _fill(const Color(0xFFEF4444)));
    c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(18, 28, 64, 14), const Radius.circular(5)), _fill(const Color(0xFFDC2626)));
    c.drawRect(const Rect.fromLTWH(45, 28, 10, 56), _fill(const Color(0xFFFACC15)));
    c.drawCircle(const Offset(42, 22), 8, _stroke(const Color(0xFFFACC15), 4));
    c.drawCircle(const Offset(58, 22), 8, _stroke(const Color(0xFFFACC15), 4));
  }

  void _drawUmbrella(Canvas c) {
    c.drawArc(const Rect.fromLTWH(14, 20, 72, 60), math.pi, math.pi, true, _fill(const Color(0xFF8B5CF6)));
    c.drawLine(const Offset(50, 20), const Offset(50, 80), _stroke(const Color(0xFF475569), 4));
    c.drawArc(const Rect.fromLTWH(38, 72, 12, 12), 0, math.pi, false, _stroke(const Color(0xFF475569), 4));
  }

  void _drawGlasses(Canvas c) {
    c.drawCircle(const Offset(32, 54), 16, _fill(const Color(0x3338BDF8)));
    c.drawCircle(const Offset(68, 54), 16, _fill(const Color(0x3338BDF8)));
    c.drawCircle(const Offset(32, 54), 16, _stroke(const Color(0xFF1E293B), 5));
    c.drawCircle(const Offset(68, 54), 16, _stroke(const Color(0xFF1E293B), 5));
    c.drawLine(const Offset(47, 52), const Offset(53, 52), _stroke(const Color(0xFF1E293B), 5));
  }

  void _drawHat(Canvas c) {
    _shadowOval(c, 50, 76, 36, 5);
    c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(28, 26, 44, 34), const Radius.circular(14)), _fill(const Color(0xFF2563EB)));
    c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(28, 48, 44, 8), const Radius.circular(2)), _fill(const Color(0xFFFACC15)));
    c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(12, 56, 76, 12), const Radius.circular(6)), _fill(const Color(0xFF1D4ED8)));
  }

  void _drawShirt(Canvas c) {
    _shadowOval(c, 50, 86, 26, 4);
    final sh = Path()
      ..moveTo(32, 20)
      ..lineTo(14, 36)
      ..lineTo(24, 48)
      ..lineTo(32, 42)
      ..lineTo(32, 82)
      ..lineTo(68, 82)
      ..lineTo(68, 42)
      ..lineTo(76, 48)
      ..lineTo(86, 36)
      ..lineTo(68, 20)
      ..close();
    c.drawPath(sh, _fill(const Color(0xFF10B981)));
    c.drawArc(const Rect.fromLTWH(40, 14, 20, 14), 0, math.pi, true, _fill(isDark ? const Color(0xFF18181B) : Colors.white));
  }

  void _drawShoe(Canvas c) {
    _shadowOval(c, 50, 82, 34, 4);
    final shoe = Path()
      ..moveTo(20, 44)
      ..lineTo(44, 40)
      ..lineTo(54, 56)
      ..lineTo(84, 62)
      ..lineTo(84, 76)
      ..lineTo(18, 76)
      ..close();
    c.drawPath(shoe, _fill(const Color(0xFF2563EB)));
    c.drawRect(const Rect.fromLTWH(18, 70, 66, 8), _fill(Colors.white));
  }

  void _drawMirror(Canvas c) {
    _shadowOval(c, 50, 88, 22, 4);
    c.drawOval(const Rect.fromLTWH(28, 16, 44, 64), _fill(const Color(0xFF7DD3FC)));
    c.drawOval(const Rect.fromLTWH(28, 16, 44, 64), _stroke(const Color(0xFFF59E0B), 5));
    c.drawLine(const Offset(40, 32), const Offset(56, 54), _stroke(Colors.white, 3.5));
  }

  void _drawLamp(Canvas c) {
    _shadowOval(c, 50, 88, 22, 4);
    final shade = Path()..moveTo(32, 20)..lineTo(68, 20)..lineTo(78, 48)..lineTo(22, 48)..close();
    c.drawPath(shade, _fill(const Color(0xFFFACC15)));
    c.drawRect(const Rect.fromLTWH(46, 48, 8, 30), _fill(const Color(0xFF64748B)));
    c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(32, 76, 36, 10), const Radius.circular(5)), _fill(const Color(0xFF475569)));
  }

  // ── Transport & Places ──
  void _drawCar(Canvas c) {
    _shadowOval(c, 50, 80, 36, 5);
    c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(22, 28, 52, 28), const Radius.circular(12)), _fill(const Color(0xFFEF4444)));
    c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(10, 46, 80, 24), const Radius.circular(10)), _fill(const Color(0xFFDC2626)));
    c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(28, 34, 40, 14), const Radius.circular(5)), _fill(const Color(0xFFBAE6FD)));
    c.drawCircle(const Offset(28, 70), 10, _fill(const Color(0xFF1E293B)));
    c.drawCircle(const Offset(72, 70), 10, _fill(const Color(0xFF1E293B)));
    c.drawCircle(const Offset(28, 70), 4, _fill(Colors.white));
    c.drawCircle(const Offset(72, 70), 4, _fill(Colors.white));
  }

  void _drawBus(Canvas c) {
    _shadowOval(c, 50, 82, 38, 5);
    c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(14, 24, 72, 48), const Radius.circular(10)), _fill(const Color(0xFFFACC15)));
    c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(20, 32, 60, 18), const Radius.circular(4)), _fill(const Color(0xFFBAE6FD)));
    c.drawCircle(const Offset(30, 72), 9, _fill(const Color(0xFF1E293B)));
    c.drawCircle(const Offset(70, 72), 9, _fill(const Color(0xFF1E293B)));
  }

  void _drawTrain(Canvas c) {
    _shadowOval(c, 50, 86, 30, 4);
    c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(24, 18, 52, 58), const Radius.circular(14)), _fill(const Color(0xFF2563EB)));
    c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(31, 28, 38, 22), const Radius.circular(6)), _fill(const Color(0xFFBAE6FD)));
    c.drawCircle(const Offset(34, 62), 5, _fill(const Color(0xFFFACC15)));
    c.drawCircle(const Offset(66, 62), 5, _fill(const Color(0xFFFACC15)));
  }

  void _drawAirplane(Canvas c) {
    final wing = Path()..moveTo(36, 48)..lineTo(66, 16)..lineTo(74, 16)..lineTo(54, 48)..lineTo(74, 82)..lineTo(66, 82)..close();
    c.drawPath(wing, _fill(const Color(0xFF38BDF8)));
    c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(16, 42, 68, 16), const Radius.circular(8)), _fill(const Color(0xFFE2E8F0)));
    c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(20, 46, 12, 8), const Radius.circular(4)), _fill(const Color(0xFF0F172A)));
  }

  void _drawBicycle(Canvas c) {
    c.drawCircle(const Offset(26, 66), 16, _stroke(const Color(0xFF1E293B), 4.5));
    c.drawCircle(const Offset(74, 66), 16, _stroke(const Color(0xFF1E293B), 4.5));
    c.drawLine(const Offset(26, 66), const Offset(48, 66), _stroke(const Color(0xFFEF4444), 4));
    c.drawLine(const Offset(48, 66), const Offset(62, 42), _stroke(const Color(0xFFEF4444), 4));
    c.drawLine(const Offset(26, 66), const Offset(40, 44), _stroke(const Color(0xFFEF4444), 4));
    c.drawLine(const Offset(62, 42), const Offset(74, 66), _stroke(const Color(0xFFEF4444), 4));
    c.drawLine(const Offset(40, 44), const Offset(62, 42), _stroke(const Color(0xFFEF4444), 4));
  }

  void _drawShip(Canvas c) {
    final hull = Path()..moveTo(14, 58)..lineTo(86, 58)..lineTo(74, 78)..lineTo(26, 78)..close();
    c.drawPath(hull, _fill(const Color(0xFFEF4444)));
    c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(30, 36, 40, 22), const Radius.circular(4)), _fill(Colors.white));
    c.drawRect(const Rect.fromLTWH(44, 22, 12, 16), _fill(const Color(0xFF1E293B)));
  }

  void _drawHouse(Canvas c) {
    _shadowOval(c, 50, 88, 34, 4);
    c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(22, 44, 56, 40), const Radius.circular(4)), _fill(const Color(0xFFFEF3C7)));
    final roof = Path()..moveTo(14, 48)..lineTo(50, 16)..lineTo(86, 48)..close();
    c.drawPath(roof, _fill(const Color(0xFFEF4444)));
    c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(42, 58, 16, 26), const Radius.circular(3)), _fill(const Color(0xFF92400E)));
  }

  void _drawSchool(Canvas c) {
    _shadowOval(c, 50, 88, 36, 4);
    c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(16, 40, 68, 44), const Radius.circular(4)), _fill(const Color(0xFFF59E0B)));
    c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(36, 24, 28, 60), const Radius.circular(4)), _fill(const Color(0xFFD97706)));
    c.drawCircle(const Offset(50, 38), 7, _fill(Colors.white));
    c.drawRect(const Rect.fromLTWH(42, 60, 16, 24), _fill(const Color(0xFF78350F)));
  }

  void _drawHospital(Canvas c) {
    _shadowOval(c, 50, 88, 32, 4);
    c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(22, 22, 56, 62), const Radius.circular(6)), _fill(Colors.white));
    c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(22, 22, 56, 62), const Radius.circular(6)), _stroke(const Color(0xFFCBD5E1), 2.5));
    c.drawRect(const Rect.fromLTWH(45, 34, 10, 28), _fill(const Color(0xFFEF4444)));
    c.drawRect(const Rect.fromLTWH(36, 43, 28, 10), _fill(const Color(0xFFEF4444)));
  }

  void _drawShop(Canvas c) {
    _shadowOval(c, 50, 88, 34, 4);
    c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(20, 42, 60, 42), const Radius.circular(4)), _fill(const Color(0xFFE2E8F0)));
    c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(16, 24, 68, 22), const Radius.circular(6)), _fill(const Color(0xFFEF4444)));
    c.drawRect(const Rect.fromLTWH(34, 24, 14, 22), _fill(Colors.white));
    c.drawRect(const Rect.fromLTWH(62, 24, 14, 22), _fill(Colors.white));
    c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(32, 52, 36, 20), const Radius.circular(4)), _fill(const Color(0xFF38BDF8)));
  }

  void _drawRestaurant(Canvas c) {
    _shadowOval(c, 50, 84, 30, 4);
    c.drawCircle(const Offset(50, 52), 26, _fill(Colors.white));
    c.drawCircle(const Offset(50, 52), 26, _stroke(const Color(0xFFCBD5E1), 3));
    c.drawCircle(const Offset(50, 52), 16, _fill(const Color(0xFFEF4444)));
  }

  void _drawHotel(Canvas c) {
    _shadowOval(c, 50, 88, 30, 4);
    c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(24, 18, 52, 66), const Radius.circular(6)), _fill(const Color(0xFF3B82F6)));
    for (final y in [28.0, 44.0]) {
      c.drawRect(Rect.fromLTWH(32, y, 10, 10), _fill(const Color(0xFFFDE047)));
      c.drawRect(Rect.fromLTWH(58, y, 10, 10), _fill(const Color(0xFFFDE047)));
    }
    c.drawRect(const Rect.fromLTWH(42, 62, 16, 22), _fill(const Color(0xFF1E3A8A)));
  }

  void _drawPark(Canvas c) {
    _drawTree(c);
  }

  void _drawAirport(Canvas c) {
    _drawAirplane(c);
  }

  // ── Nature ──
  void _drawSun(Canvas c) {
    c.drawCircle(const Offset(50, 50), 22, _fill(const Color(0xFFFACC15)));
    for (var i = 0; i < 8; i++) {
      final a = i * math.pi / 4;
      c.drawLine(
        Offset(50 + math.cos(a) * 29, 50 + math.sin(a) * 29),
        Offset(50 + math.cos(a) * 38, 50 + math.sin(a) * 38),
        _stroke(const Color(0xFFFACC15), 5),
      );
    }
  }

  void _drawMoon(Canvas c) {
    c.drawCircle(const Offset(50, 50), 28, _fill(const Color(0xFFFACC15)));
    c.drawCircle(
      const Offset(60, 42),
      23,
      _fill(isDark ? const Color(0xFF18181B) : Colors.white),
    );
  }

  void _drawStar(Canvas c) {
    final p = Path();
    for (var i = 0; i < 10; i++) {
      final r = i.isEven ? 34.0 : 15.0;
      final a = -math.pi / 2 + i * math.pi / 5;
      final pt = Offset(50 + math.cos(a) * r, 52 + math.sin(a) * r);
      if (i == 0) {
        p.moveTo(pt.dx, pt.dy);
      } else {
        p.lineTo(pt.dx, pt.dy);
      }
    }
    p.close();
    c.drawPath(p, _fill(const Color(0xFFFACC15)));
  }

  void _drawRain(Canvas c) {
    c.drawCircle(const Offset(36, 44), 16, _fill(const Color(0xFF94A3B8)));
    c.drawCircle(const Offset(54, 38), 20, _fill(const Color(0xFF94A3B8)));
    c.drawCircle(const Offset(68, 46), 14, _fill(const Color(0xFF94A3B8)));
    c.drawLine(const Offset(34, 66), const Offset(30, 80), _stroke(const Color(0xFF38BDF8), 4.5));
    c.drawLine(const Offset(50, 66), const Offset(46, 80), _stroke(const Color(0xFF38BDF8), 4.5));
    c.drawLine(const Offset(66, 66), const Offset(62, 80), _stroke(const Color(0xFF38BDF8), 4.5));
  }

  void _drawSnow(Canvas c) {
    for (var i = 0; i < 3; i++) {
      final a = i * math.pi / 3;
      c.drawLine(
        Offset(50 + math.cos(a) * 30, 50 + math.sin(a) * 30),
        Offset(50 - math.cos(a) * 30, 50 - math.sin(a) * 30),
        _stroke(const Color(0xFF38BDF8), 5),
      );
    }
    c.drawCircle(const Offset(50, 50), 7, _fill(const Color(0xFFBAE6FD)));
  }

  void _drawFire(Canvas c) {
    final outer = Path()
      ..moveTo(50, 16)
      ..cubicTo(82, 46, 76, 84, 50, 84)
      ..cubicTo(24, 84, 18, 46, 50, 16)
      ..close();
    c.drawPath(outer, _fill(const Color(0xFFF97316)));
    final inner = Path()
      ..moveTo(50, 42)
      ..cubicTo(68, 58, 64, 84, 50, 84)
      ..cubicTo(36, 84, 32, 58, 50, 42)
      ..close();
    c.drawPath(inner, _fill(const Color(0xFFFACC15)));
  }

  void _drawTree(Canvas c) {
    _shadowOval(c, 50, 88, 22, 4);
    c.drawRect(const Rect.fromLTWH(44, 56, 12, 30), _fill(const Color(0xFF92400E)));
    c.drawCircle(const Offset(50, 38), 22, _fill(const Color(0xFF22C55E)));
    c.drawCircle(const Offset(36, 46), 14, _fill(const Color(0xFF16A34A)));
    c.drawCircle(const Offset(64, 46), 14, _fill(const Color(0xFF16A34A)));
  }

  void _drawFlower(Canvas c) {
    _shadowOval(c, 50, 88, 18, 4);
    c.drawLine(const Offset(50, 44), const Offset(50, 84), _stroke(const Color(0xFF16A34A), 5));
    for (var i = 0; i < 6; i++) {
      final a = i * math.pi / 3;
      c.drawCircle(Offset(50 + math.cos(a) * 14, 38 + math.sin(a) * 14), 10, _fill(const Color(0xFFEC4899)));
    }
    c.drawCircle(const Offset(50, 38), 9, _fill(const Color(0xFFFACC15)));
  }

  void _drawMountain(Canvas c) {
    final back = Path()..moveTo(12, 82)..lineTo(42, 32)..lineTo(72, 82)..close();
    c.drawPath(back, _fill(const Color(0xFF475569)));
    final front = Path()..moveTo(34, 82)..lineTo(66, 22)..lineTo(90, 82)..close();
    c.drawPath(front, _fill(const Color(0xFF64748B)));
    final snowCap = Path()..moveTo(54, 46)..lineTo(66, 22)..lineTo(76, 46)..lineTo(66, 40)..close();
    c.drawPath(snowCap, _fill(Colors.white));
  }

  void _drawSea(Canvas c) {
    final w1 = Path()
      ..moveTo(12, 54)
      ..quadraticBezierTo(30, 40, 50, 54)
      ..quadraticBezierTo(70, 68, 88, 54);
    c.drawPath(w1, _stroke(const Color(0xFF0284C7), 6));
    final w2 = Path()
      ..moveTo(12, 70)
      ..quadraticBezierTo(30, 56, 50, 70)
      ..quadraticBezierTo(70, 84, 88, 70);
    c.drawPath(w2, _stroke(const Color(0xFF38BDF8), 6));
    c.drawCircle(const Offset(50, 28), 12, _fill(const Color(0xFFFACC15)));
  }

  @override
  bool shouldRepaint(covariant _VectorObjectPainter oldDelegate) =>
      oldDelegate.concept != concept || oldDelegate.isDark != isDark;
}
