import 'dart:math';
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import '../game/level.dart';

const ink = Color(0xFF2B1238), cream = Color(0xFFFFF4DC), gold = Color(0xFFFFC52E);
const magenta = Color(0xFFD81E6F), leaf = Color(0xFF0E9F6E), sky = Color(0xFF12B5CB);

/// Passenger and rickshaw colours.
const cartColours = [
  Color(0xFFEB2B3E), // red
  Color(0xFF2378F0), // blue
  Color(0xFFFFC21C), // yellow
  Color(0xFF17A84F), // green
  Color(0xFFFF77B7), // pink
  Color(0xFF8A3FD6), // purple
  Color(0xFFF7F0E4), // white
];

Color darker(Color c, double by) => Color.lerp(c, const Color(0xFF1C0730), by)!;
Color lighter(Color c, double by) => Color.lerp(c, const Color(0xFFFFFFFF), by)!;

Paint fill(Color c) => Paint()..color = c;
Paint line(Color c, double w) => Paint()
  ..color = c
  ..style = PaintingStyle.stroke
  ..strokeWidth = w
  ..strokeCap = StrokeCap.round
  ..strokeJoin = StrokeJoin.round;

RRect box(double l, double t, double w, double h, double r) =>
    RRect.fromRectAndRadius(Rect.fromLTWH(l, t, w, h), Radius.circular(r));

extension Draw on Canvas {
  /// A filled shape with the thick painted outline used everywhere.
  void inked(Path p, Color c, [double w = 5]) {
    drawPath(p, fill(c));
    drawPath(p, line(ink, w));
  }

  void inkedBox(RRect r, Color c, [double w = 5]) {
    drawRRect(r, fill(c));
    drawRRect(r, line(ink, w));
  }

  void dot(double x, double y, double r, Color c) => drawCircle(Offset(x, y), r, fill(c));
}

/// Petals around a centre, the building block of rickshaw art.
void flower(
  Canvas c,
  Offset at,
  double r,
  Color petal,
  Color heart, {
  int petals = 6,
  double turn = 0,
}) {
  final p = fill(petal);
  for (var i = 0; i < petals; i++) {
    c.save();
    c.translate(at.dx, at.dy);
    c.rotate(turn + i * 2 * pi / petals);
    c.drawOval(Rect.fromCenter(center: Offset(0, -r * 0.6), width: r * 0.62, height: r * 0.85), p);
    c.restore();
  }
  c.drawCircle(at, r * 0.3, fill(heart));
}

Path star(Offset at, double r, {int points = 5, double inner = 0.45}) {
  final p = Path();
  for (var i = 0; i < points * 2; i++) {
    final a = -pi / 2 + i * pi / points, q = i.isEven ? r : r * inner;
    final o = at + Offset(cos(a) * q, sin(a) * q);
    i == 0 ? p.moveTo(o.dx, o.dy) : p.lineTo(o.dx, o.dy);
  }
  return p..close();
}

/// Shapes that stand for the colours, for players who mix colours up.
void symbol(Canvas c, int colour, Offset at, double r) {
  final p = fill(ink);
  switch (colour) {
    case 0:
      c.drawCircle(at, r * 0.8, p);
    case 1:
      c.drawRect(Rect.fromCircle(center: at, radius: r * 0.72), p);
    case 2:
      c.drawPath(star(at, r), p);
    case 3:
      c.drawPath(star(at, r, points: 3, inner: 0.5), p);
    case 4:
      flower(c, at, r, ink, ink, petals: 5);
    case 5:
      c.drawPath(star(at, r, points: 2, inner: 0.7), p);
    default:
      c.drawCircle(at, r * 0.62, line(ink, r * 0.42));
  }
}

const hoodCount = 6, panelCount = 6, trimCount = 5;

/// Fills [area] with one of the hood patterns.
void hoodPattern(Canvas c, int id, Rect area, Color base, {double unit = 24}) {
  final light = base.computeLuminance() > 0.45;
  final a = light ? magenta : cream, b = light ? leaf : gold;
  int col = 0;
  Iterable<Offset> spots(double dx, double dy) sync* {
    var row = 0;
    for (var y = area.top + dy / 2; y < area.bottom + dy; y += dy, row++) {
      for (var x = area.left + (row.isOdd ? 0 : dx / 2); x < area.right + dx; x += dx) {
        col++;
        yield Offset(x, y);
      }
    }
  }

  switch (id) {
    case 1:
      for (final o in spots(unit * 0.8, unit * 0.55)) {
        c.drawCircle(o, unit * 0.15, fill(col.isEven ? a : b));
      }
    case 2:
      for (final o in spots(unit * 1.15, unit * 0.85)) {
        flower(c, o, unit * 0.44, a, b);
      }
    case 3:
      for (var y = area.top; y < area.bottom + unit; y += unit * 0.5) {
        final p = Path()..moveTo(area.left, y);
        var up = true;
        for (var x = area.left; x < area.right + unit; x += unit * 0.45) {
          p.lineTo(x, y + (up ? 0 : unit * 0.32));
          up = !up;
        }
        c.drawPath(p, line(((y - area.top) / (unit * 0.5)).round().isEven ? a : b, unit * 0.13));
      }
    case 4:
      for (final o in spots(unit * 1.1, unit * 0.72)) {
        c.drawOval(Rect.fromCenter(center: o, width: unit * 0.74, height: unit * 0.92), fill(b));
        c.drawCircle(o + Offset(0, unit * 0.1), unit * 0.26, fill(sky));
        c.drawCircle(o + Offset(0, unit * 0.14), unit * 0.13, fill(ink));
      }
    case 5:
      for (final o in spots(unit * 1.0, unit * 0.7)) {
        if (col.isEven) {
          c.drawPath(star(o, unit * 0.3), fill(b));
        } else {
          c.drawPath(
            Path.combine(
              PathOperation.difference,
              Path()..addOval(Rect.fromCircle(center: o, radius: unit * 0.28)),
              Path()..addOval(
                Rect.fromCircle(center: o + Offset(unit * 0.14, -unit * 0.06), radius: unit * 0.24),
              ),
            ),
            fill(a),
          );
        }
      }
    default:
      for (var x = area.left + unit * 0.4; x < area.right; x += unit * 0.8) {
        c.drawLine(
          Offset(x, area.top),
          Offset(x, area.bottom),
          line(darker(base, 0.18), unit * 0.1),
        );
      }
  }
}

/// Where passengers sit, in hundredths of a cell from the middle.
List<Offset> seatsOf(Kind k) => switch (k) {
  Kind.rickshaw => const [Offset(-17, 27), Offset(17, 27)],
  Kind.van => const [Offset(-19, 5), Offset(19, 5), Offset(-19, 62), Offset(19, 62)],
  Kind.bus => const [],
};

/// Draws carts from above, pointing up, 100 units to a cell. Kept as pictures
/// because dozens are on screen at once.
abstract final class CartArt {
  static final _kept = <(Kind, int, int, int, bool), ui.Picture>{};

  static ui.Picture of(Kind kind, int colour, {int hood = 0, int trim = 0, bool symbols = false}) =>
      _kept.putIfAbsent((kind, colour, hood, trim, symbols), () {
        final rec = ui.PictureRecorder(), c = Canvas(rec);
        switch (kind) {
          case Kind.rickshaw:
            _rickshaw(c, colour, hood, trim, symbols);
          case Kind.van:
            _van(c, colour, hood, trim, symbols);
          case Kind.bus:
            _bus(c);
        }
        return rec.endRecording();
      });

  static ui.Picture sheet(Kind kind) => _kept.putIfAbsent((kind, -9, 0, 0, false), () {
    final rec = ui.PictureRecorder(), c = Canvas(rec);
    _sheet(c, kind);
    return rec.endRecording();
  });

  static void _shadow(Canvas c, RRect r) =>
      c.drawRRect(r.shift(const Offset(5, 7)), fill(const Color(0x40100020)));

  static void _wheel(Canvas c, double x, double y, double h) {
    c.drawRRect(box(x - 6, y - h / 2, 12, h, 6), fill(ink));
    c.drawRRect(box(x - 2, y - h / 4, 4, h / 2, 2), fill(const Color(0xFF9C8FA8)));
  }

  /// The front half that both carts share: wheel, handlebar and the puller.
  static void _puller(Canvas c, double y, Color body) {
    _wheel(c, 0, y - 50, 48);
    c.drawPath(
      Path()
        ..moveTo(-13, y - 30)
        ..quadraticBezierTo(0, y - 52, 13, y - 30),
      line(ink, 14),
    );
    c.drawPath(
      Path()
        ..moveTo(-13, y - 30)
        ..quadraticBezierTo(0, y - 52, 13, y - 30),
      line(body, 7),
    );
    c.drawLine(Offset(0, y - 34), Offset(0, y + 30), line(ink, 9));
    final bar = Path()
      ..moveTo(-28, y - 20)
      ..quadraticBezierTo(-18, y - 33, 0, y - 31)
      ..quadraticBezierTo(18, y - 33, 28, y - 20);
    c.drawPath(bar, line(ink, 8));
    c.drawPath(bar, line(const Color(0xFFD9DDE6), 3.5));
    // Arms, vest and gamcha.
    const skin = Color(0xFFA8683E);
    for (final s in [-1.0, 1.0]) {
      c.drawLine(Offset(s * 17, y + 4), Offset(s * 26, y - 18), line(ink, 13));
      c.drawLine(Offset(s * 17, y + 4), Offset(s * 26, y - 18), line(skin, 7));
    }
    c.inked(
      Path()..addOval(Rect.fromCenter(center: Offset(0, y + 6), width: 48, height: 27)),
      const Color(0xFFFDFBF4),
      4,
    );
    c.drawPath(
      Path()
        ..moveTo(-13, y + 15)
        ..quadraticBezierTo(0, y + 4, 13, y + 15),
      line(magenta, 6),
    );
    c.inked(
      Path()..addOval(Rect.fromCircle(center: Offset(0, y), radius: 13)),
      const Color(0xFF3A2030),
      4,
    );
    c.drawArc(
      Rect.fromCircle(center: Offset(0, y), radius: 9),
      pi * 1.1,
      pi * 0.8,
      false,
      line(gold, 5),
    );
  }

  static void _seat(Canvas c, Offset o) {
    c.drawCircle(o, 14.5, fill(ink));
    c.drawCircle(o, 11, fill(const Color(0xFFFFFFFF)));
  }

  static void _badge(Canvas c, int colour, Offset o) {
    c.drawCircle(o, 17, fill(ink));
    c.drawCircle(o, 14, fill(const Color(0xFFFFFFFF)));
    symbol(c, colour, o, 9.5);
  }

  static void _edge(Canvas c, int trim, Path along, {double gap = 9}) {
    if (trim == 0) return;
    for (final m in along.computeMetrics()) {
      var k = 0;
      for (var d = gap / 2; d < m.length; d += gap, k++) {
        final o = m.getTangentForOffset(d)!.position;
        switch (trim) {
          case 1:
            c.drawCircle(o, 4, fill([magenta, gold, sky][k % 3]));
          case 2:
            c.drawCircle(o, 4.6, fill(k.isEven ? const Color(0xFFFF8A00) : gold));
          case 3:
            c.drawPath(star(o, 6, points: 3, inner: 0.5), fill([leaf, cream, magenta][k % 3]));
          default:
            c.drawCircle(o, 5.5, fill(const Color(0x66FFF3A0)));
            c.drawCircle(o, 3, fill(const Color(0xFFFFFBD8)));
        }
      }
    }
  }

  static void _rickshaw(Canvas c, int colour, int hood, int trim, bool symbols) {
    final base = cartColours[colour];
    _shadow(c, box(-42, -4, 84, 98, 18));
    _shadow(c, box(-10, -92, 20, 90, 10));
    _wheel(c, -40, 44, 56);
    _wheel(c, 40, 44, 56);
    _puller(c, -38, base);
    // Footboard and mudguards.
    c.inked(
      Path()
        ..moveTo(-24, -14)
        ..quadraticBezierTo(0, -20, 24, -14)
        ..lineTo(37, 14)
        ..lineTo(37, 66)
        ..lineTo(-37, 66)
        ..lineTo(-37, 14)
        ..close(),
      base,
    );
    c.drawPath(
      Path()
        ..moveTo(-15, 1)
        ..lineTo(0, -9)
        ..lineTo(15, 1),
      line(darker(base, 0.42), 5),
    );
    c.inkedBox(box(-35, 11, 70, 32, 9), darker(base, 0.34), 4);
    for (final s in seatsOf(Kind.rickshaw)) {
      _seat(c, s);
    }
    // The folded hood.
    final top = Path()
      ..moveTo(-44, 50)
      ..quadraticBezierTo(0, 34, 44, 50)
      ..lineTo(41, 80)
      ..quadraticBezierTo(37, 95, 18, 95)
      ..lineTo(-18, 95)
      ..quadraticBezierTo(-37, 95, -41, 80)
      ..close();
    c.drawPath(top, fill(lighter(base, 0.12)));
    c.save();
    c.clipPath(top);
    hoodPattern(c, hood, const Rect.fromLTRB(-46, 40, 46, 97), base);
    c.restore();
    c.drawPath(top, line(ink, 5));
    _edge(
      c,
      trim,
      Path()
        ..moveTo(-42, 52)
        ..quadraticBezierTo(0, 36, 42, 52),
    );
    if (symbols) _badge(c, colour, const Offset(0, 71));
  }

  static void _van(Canvas c, int colour, int hood, int trim, bool symbols) {
    final base = cartColours[colour];
    _shadow(c, box(-42, -48, 84, 192, 10));
    _shadow(c, box(-10, -142, 20, 90, 10));
    _wheel(c, -42, 66, 62);
    _wheel(c, 42, 66, 62);
    _puller(c, -88, base);
    final bed = box(-38, -58, 76, 202, 9);
    c.drawRRect(bed, fill(base));
    c.save();
    c.clipRRect(bed);
    for (var y = -36.0; y < 144; y += 22) {
      c.drawLine(Offset(-40, y), Offset(40, y), line(darker(base, 0.2), 2.5));
    }
    c.drawRect(const Rect.fromLTRB(-40, 98, 40, 146), fill(lighter(base, 0.12)));
    hoodPattern(c, hood, const Rect.fromLTRB(-42, 100, 42, 146), base);
    c.restore();
    c.drawRRect(bed, line(ink, 5));
    c.drawLine(const Offset(-36, 97), const Offset(36, 97), line(ink, 4));
    c.drawPath(
      Path()
        ..moveTo(-15, -31)
        ..lineTo(0, -42)
        ..lineTo(15, -31),
      line(darker(base, 0.42), 5),
    );
    for (final s in seatsOf(Kind.van)) {
      _seat(c, s);
    }
    _edge(c, trim, Path()..addRRect(bed.deflate(1)), gap: 14);
    if (symbols) _badge(c, colour, const Offset(0, 121));
  }

  static void _bus(Canvas c) {
    const red = Color(0xFFD7263D);
    _shadow(c, box(-88, -190, 176, 380, 24));
    for (final y in [-120.0, 110.0]) {
      _wheel(c, -90, y, 64);
      _wheel(c, 90, y, 64);
    }
    c.inkedBox(box(-88, -190, 176, 380, 24), red, 7);
    c.inked(
      Path()
        ..moveTo(-70, -176)
        ..quadraticBezierTo(0, -194, 70, -176)
        ..lineTo(62, -142)
        ..quadraticBezierTo(0, -156, -62, -142)
        ..close(),
      const Color(0xFFA9E4F2),
      5,
    );
    c.inkedBox(box(-68, -124, 136, 290, 12), lighter(red, 0.16), 5);
    c.drawRRect(box(-68, -44, 136, 26, 0), fill(cream));
    c.drawRRect(box(-68, 118, 136, 26, 0), fill(cream));
    // Bags and baskets tied to the roof.
    c.inkedBox(box(-52, -108, 52, 46, 8), const Color(0xFFC98B4B), 4);
    c.drawLine(const Offset(-52, -86), const Offset(0, -86), line(ink, 3));
    c.inkedBox(box(12, -102, 40, 38, 6), sky, 4);
    c.inked(
      Path()..addOval(Rect.fromCircle(center: const Offset(28, 86), radius: 23)),
      const Color(0xFFD9A441),
      4,
    );
    c.inked(Path()..addOval(Rect.fromCircle(center: const Offset(28, 86), radius: 13)), leaf, 3);
    c.inkedBox(box(-54, 62, 54, 42, 8), leaf, 4);
    final t = TextPainter(
      text: const TextSpan(
        text: 'ঢাকা',
        style: TextStyle(
          fontFamily: 'Baloo',
          fontSize: 62,
          height: 1,
          color: cream,
          fontVariations: [FontVariation('wght', 800)],
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    t.paint(c, Offset(-t.width / 2, 20 - t.height / 2));
  }

  static void _sheet(Canvas c, Kind kind) {
    final h = kind.long * 50.0 - 6;
    final p = Path()..moveTo(-14, -h + 4);
    p
      ..quadraticBezierTo(0, -h - 4, 14, -h + 4)
      ..lineTo(24, -h + 48)
      ..quadraticBezierTo(46, -h + 72, 43, 10)
      ..quadraticBezierTo(48, h * 0.6, 42, h - 4)
      ..quadraticBezierTo(20, h - 12, 0, h)
      ..quadraticBezierTo(-20, h - 12, -42, h - 4)
      ..quadraticBezierTo(-48, h * 0.6, -43, 10)
      ..quadraticBezierTo(-46, -h + 72, -24, -h + 48)
      ..close();
    c.drawPath(p.shift(const Offset(5, 7)), fill(const Color(0x40100020)));
    c.drawPath(p, fill(const Color(0xFF9DB4C9)));
    c.save();
    c.clipPath(p);
    for (final x in [-26.0, 4.0, 30.0]) {
      c.drawPath(
        Path()
          ..moveTo(x * 0.3, -h)
          ..quadraticBezierTo(x * 1.4, 0, x, h),
        line(const Color(0xFFC9DAE8), 6),
      );
    }
    c.drawLine(Offset(-50, h * 0.55), Offset(50, h * 0.5), line(const Color(0xFFE0A030), 4));
    c.restore();
    c.drawPath(p, line(ink, 5));
    final t = TextPainter(
      text: const TextSpan(
        text: '?',
        style: TextStyle(
          fontFamily: 'Baloo',
          fontSize: 66,
          height: 1,
          color: Color(0xFFFFFFFF),
          shadows: [Shadow(color: ink, blurRadius: 0, offset: Offset(3, 4))],
          fontVariations: [FontVariation('wght', 800)],
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    t.paint(c, Offset(-t.width / 2, -t.height / 2 + 2));
  }
}

const _skins = [Color(0xFFC98A5A), Color(0xFFA8683E), Color(0xFFDFA878), Color(0xFF8E5532)];

/// A seated passenger seen from above, centred on the seat.
void riderAbove(Canvas c, int colour, int who) {
  final base = cartColours[colour];
  c.drawOval(Rect.fromCenter(center: const Offset(0, 1), width: 33, height: 25), fill(ink));
  c.drawOval(Rect.fromCenter(center: const Offset(0, 1), width: 27, height: 19), fill(base));
  final hair = who % 5 == 2 ? const Color(0xFFFFFFFF) : const Color(0xFF2C1B2E);
  c.drawCircle(Offset.zero, 9.5, fill(ink));
  c.drawCircle(Offset.zero, 7.5, fill(hair));
}

/// A waiting passenger. The feet are at the origin and the figure is 100 tall.
void person(
  Canvas c,
  int colour,
  int who, {
  bool symbols = false,
  double bob = 0,
  bool vip = false,
}) {
  final base = cartColours[colour], look = who % 5, skin = _skins[(who * 7) % 4];
  c.drawOval(
    Rect.fromCenter(center: const Offset(3, 0), width: 52, height: 13),
    fill(const Color(0x40100020)),
  );
  c.save();
  c.translate(0, -bob);
  final long = look == 1 || look == 3;
  if (!long) {
    for (final s in [-1.0, 1.0]) {
      c.inkedBox(box(s * 11 - 8, -26, 16, 25, 5), look == 2 ? cream : const Color(0xFF4A3B66), 4);
    }
  }
  final body = Path()
    ..moveTo(-15, -62)
    ..quadraticBezierTo(-27, -58, long ? -30 : -27, long ? -4 : -18)
    ..quadraticBezierTo(0, long ? 3 : -11, long ? 30 : 27, long ? -4 : -18)
    ..quadraticBezierTo(27, -58, 15, -62)
    ..close();
  c.inked(body, base, 5);
  c.drawPath(
    Path()
      ..moveTo(-26, -23)
      ..quadraticBezierTo(0, -14, 26, -23),
    line(darker(base, 0.28), 4),
  );
  if (look == 1) {
    c.drawPath(
      Path()
        ..moveTo(12, -58)
        ..quadraticBezierTo(-4, -36, -24, -28),
      line(lighter(base, 0.5), 8),
    );
  }
  if (look == 4)
    c.drawLine(const Offset(-10, -58), const Offset(18, -28), line(const Color(0xFF6B4226), 4));
  // Head.
  if (look == 1) {
    c.inked(
      Path()..addOval(Rect.fromCenter(center: const Offset(0, -77), width: 50, height: 50)),
      darker(base, 0.22),
      5,
    );
  } else if (look == 3) {
    for (final s in [-1.0, 1.0]) {
      c.drawCircle(Offset(s * 23, -70), 8.5, fill(ink));
    }
  }
  c.inked(
    Path()..addOval(Rect.fromCenter(center: const Offset(0, -77), width: 39, height: 40)),
    skin,
    4.5,
  );
  final hair = Path()
    ..moveTo(-19, -78)
    ..quadraticBezierTo(-22, -100, 0, -100)
    ..quadraticBezierTo(22, -100, 19, -78)
    ..quadraticBezierTo(8, -90, -19, -78)
    ..close();
  if (look == 2) {
    c.inked(
      Path()
        ..moveTo(-18, -84)
        ..quadraticBezierTo(-17, -104, 0, -104)
        ..quadraticBezierTo(17, -104, 18, -84)
        ..close(),
      const Color(0xFFFFFFFF),
      4,
    );
    c.drawPath(
      Path()
        ..moveTo(-13, -67)
        ..quadraticBezierTo(0, -46, 13, -67)
        ..close(),
      fill(const Color(0xFFF4F1EA)),
    );
  } else {
    c.drawPath(hair, fill(ink));
  }
  if (vip) {
    c.drawRRect(box(-16, -81, 14, 9, 4), fill(ink));
    c.drawRRect(box(2, -81, 14, 9, 4), fill(ink));
    c.drawLine(const Offset(-4, -78), const Offset(4, -78), line(ink, 3));
  } else {
    c.dot(-7, -76, 2.9, ink);
    c.dot(7, -76, 2.9, ink);
  }
  c.drawArc(
    Rect.fromCenter(center: const Offset(0, -69), width: 11, height: 8),
    0.2,
    pi - 0.4,
    false,
    line(ink, 2.6),
  );
  if (symbols) {
    c.drawCircle(const Offset(0, -38), 12.5, fill(const Color(0xFFFFFFFF)));
    symbol(c, colour, const Offset(0, -38), 8.5);
  }
  c.restore();
}

/// The gold umbrella over a VIP, with the taps left written on it.
void umbrella(Canvas c, String text) {
  c.drawLine(const Offset(26, -30), const Offset(26, -112), line(ink, 5));
  final p = Path()
    ..moveTo(-32, -104)
    ..quadraticBezierTo(-26, -152, 14, -154)
    ..quadraticBezierTo(56, -152, 62, -104)
    ..quadraticBezierTo(46, -114, 31, -104)
    ..quadraticBezierTo(15, -114, 0, -104)
    ..quadraticBezierTo(-16, -114, -32, -104)
    ..close();
  c.inked(p, gold, 5);
  final t = TextPainter(
    text: TextSpan(
      text: text,
      style: const TextStyle(
        fontFamily: 'Baloo',
        fontSize: 40,
        height: 1,
        color: ink,
        fontVariations: [FontVariation('wght', 800)],
      ),
    ),
    textDirection: TextDirection.ltr,
  )..layout();
  t.paint(c, Offset(14 - t.width / 2, -127 - t.height / 2));
}

/// One of the pictures painted on the back plate, filling [r].
void backPanel(Canvas c, int id, Rect r) {
  c.save();
  c.clipRect(r);
  c.translate(r.left, r.top);
  c.scale(r.width / 200, r.height / 100);
  void ground(Color a, Color b) => c.drawRect(
    const Rect.fromLTWH(0, 0, 200, 100),
    Paint()..shader = ui.Gradient.linear(Offset.zero, const Offset(0, 100), [a, b]),
  );
  void water() {
    c.drawRect(const Rect.fromLTWH(0, 66, 200, 34), fill(const Color(0xFF1B7FC4)));
    for (var i = 0; i < 9; i++) {
      final x = i * 24.0 + (i.isEven ? 0 : 8), y = 73.0 + (i % 3) * 9;
      c.drawLine(Offset(x, y), Offset(x + 14, y), line(const Color(0xFF9FE3F5), 2.4));
    }
  }

  switch (id) {
    case 1: // lotus
      ground(const Color(0xFF0B7A75), const Color(0xFF0FA3A3));
      for (final s in [-1.0, 1.0]) {
        c.drawOval(
          Rect.fromCenter(center: Offset(100 + s * 58, 82), width: 78, height: 20),
          fill(leaf),
        );
        c.drawOval(
          Rect.fromCenter(center: Offset(100 + s * 58, 80), width: 56, height: 10),
          fill(const Color(0xFF6FD28C)),
        );
      }
      for (final (a, col) in [
        (-1.15, magenta),
        (1.15, magenta),
        (-0.75, const Color(0xFFFF5FA2)),
        (0.75, const Color(0xFFFF5FA2)),
        (-0.36, const Color(0xFFFF9CC8)),
        (0.36, const Color(0xFFFF9CC8)),
        (0.0, const Color(0xFFFFD6E8)),
      ]) {
        c.save();
        c.translate(100, 84);
        c.rotate(a);
        c.inked(
          Path()
            ..moveTo(0, 0)
            ..quadraticBezierTo(-19, -34, 0, -68)
            ..quadraticBezierTo(19, -34, 0, 0),
          col,
          2.6,
        );
        c.restore();
      }
      for (final x in [24.0, 176.0]) {
        flower(c, Offset(x, 26), 14, gold, magenta);
      }
    case 2: // boat at sunset
      ground(const Color(0xFFFF7A3D), const Color(0xFFFFD25E));
      c.drawCircle(const Offset(148, 62), 24, fill(const Color(0xFFE8243C)));
      c.drawPath(
        Path()
          ..moveTo(0, 66)
          ..quadraticBezierTo(30, 42, 66, 66),
        fill(leaf),
      );
      water();
      c.drawLine(const Offset(88, 72), const Offset(88, 14), line(ink, 4));
      c.inked(
        Path()
          ..moveTo(92, 16)
          ..quadraticBezierTo(140, 36, 92, 62)
          ..close(),
        cream,
        3,
      );
      c.inked(
        Path()
          ..moveTo(84, 22)
          ..quadraticBezierTo(56, 40, 84, 60)
          ..close(),
        magenta,
        3,
      );
      c.inked(
        Path()
          ..moveTo(38, 62)
          ..quadraticBezierTo(90, 84, 146, 62)
          ..quadraticBezierTo(128, 90, 92, 90)
          ..quadraticBezierTo(56, 90, 38, 62),
        const Color(0xFF7A3E1D),
        3,
      );
    case 3: // peacock
      ground(const Color(0xFFFFC52E), const Color(0xFFFF8F2B));
      for (var ring = 2; ring >= 0; ring--) {
        for (var i = 0; i <= 10; i++) {
          final a = pi + i * pi / 10, q = 46.0 + ring * 17;
          final o = Offset(100 + cos(a) * q * 1.12, 98 + sin(a) * q);
          c.drawOval(Rect.fromCircle(center: o, radius: 12), fill(ink));
          c.drawOval(Rect.fromCircle(center: o, radius: 10), fill(leaf));
          c.drawCircle(o, 6.4, fill(gold));
          c.drawCircle(o, 4, fill(const Color(0xFF1746B5)));
        }
      }
      c.inked(
        Path()
          ..moveTo(78, 100)
          ..quadraticBezierTo(76, 66, 96, 58)
          ..quadraticBezierTo(90, 34, 104, 30)
          ..quadraticBezierTo(118, 32, 110, 58)
          ..quadraticBezierTo(126, 70, 122, 100)
          ..close(),
        const Color(0xFF1746B5),
        3,
      );
      c.drawPath(
        Path()..addPolygon(const [Offset(113, 38), Offset(126, 43), Offset(112, 46)], true),
        fill(magenta),
      );
      c.dot(106, 39, 2.6, cream);
      for (final x in [96.0, 103.0, 110.0]) {
        c.drawLine(Offset(103, 30), Offset(x, 18), line(ink, 2));
        c.dot(x, 17, 3, magenta);
      }
    case 4: // tiger
      ground(const Color(0xFF12633F), const Color(0xFF2FA85A));
      for (var i = 0; i < 9; i++) {
        final x = i * 25.0;
        c.drawPath(
          Path()
            ..moveTo(x - 8, 100)
            ..quadraticBezierTo(x - 2, 60, x + (i.isEven ? 12 : -12), 34)
            ..quadraticBezierTo(x + 8, 66, x + 8, 100),
          fill(const Color(0xFF7CCB4B)),
        );
      }
      const o = Color(0xFFFF8A1E);
      for (final s in [-1.0, 1.0]) {
        c.inked(
          Path()..addOval(Rect.fromCircle(center: Offset(100 + s * 31, 27), radius: 12)),
          o,
          3,
        );
        c.dot(100 + s * 31, 27, 6, magenta);
      }
      c.inked(
        Path()..addOval(Rect.fromCenter(center: const Offset(100, 57), width: 88, height: 76)),
        o,
        3,
      );
      for (final s in [-1.0, 1.0]) {
        for (final (y, l) in [(46.0, 16.0), (58.0, 20.0), (70.0, 15.0)]) {
          c.drawPath(
            Path()
              ..moveTo(100 + s * 44, y - 4)
              ..lineTo(100 + s * (44 - l), y)
              ..lineTo(100 + s * 43, y + 4),
            fill(ink),
          );
        }
        c.drawOval(
          Rect.fromCenter(center: Offset(100 + s * 11, 74), width: 27, height: 22),
          fill(cream),
        );
        c.drawOval(
          Rect.fromCenter(center: Offset(100 + s * 17, 50), width: 17, height: 15),
          fill(cream),
        );
        c.dot(100 + s * 16, 51, 4.6, ink);
      }
      for (final x in [-9.0, 0.0, 9.0]) {
        c.drawLine(Offset(100 + x, 23), Offset(100 + x * 0.7, 34), line(ink, 4));
      }
      c.drawPath(
        Path()..addPolygon(const [Offset(92, 63), Offset(108, 63), Offset(100, 72)], true),
        fill(magenta),
      );
      c.drawArc(const Rect.fromLTWH(89, 70, 22, 14), 0.2, pi - 0.4, false, line(ink, 3));
    case 5: // village
      ground(const Color(0xFF37B6E9), const Color(0xFFBFEFFF));
      c.drawCircle(const Offset(36, 26), 14, fill(gold));
      c.drawPath(
        Path()
          ..moveTo(0, 70)
          ..quadraticBezierTo(60, 46, 200, 66)
          ..lineTo(200, 100)
          ..lineTo(0, 100),
        fill(const Color(0xFF3FB34F)),
      );
      water();
      c.inkedBox(box(96, 46, 50, 28, 1), const Color(0xFFE8B96A), 3);
      c.drawRect(const Rect.fromLTWH(115, 56, 12, 18), fill(const Color(0xFF7A3E1D)));
      c.inked(
        Path()..addPolygon(const [
          Offset(86, 48),
          Offset(104, 26),
          Offset(140, 26),
          Offset(157, 48),
        ], true),
        magenta,
        3,
      );
      c.drawPath(
        Path()
          ..moveTo(176, 74)
          ..quadraticBezierTo(172, 44, 180, 22),
        line(const Color(0xFF7A3E1D), 6),
      );
      for (var i = 0; i < 6; i++) {
        c.save();
        c.translate(180, 22);
        c.rotate(i * pi / 3 + 0.3);
        c.drawOval(
          const Rect.fromLTWH(2, -5, 26, 10),
          fill(i.isEven ? leaf : const Color(0xFF0B7A4B)),
        );
        c.restore();
      }
    default:
      ground(const Color(0xFFB8C4D2), const Color(0xFF93A3B5));
      for (final x in [10.0, 190.0]) {
        for (final y in [12.0, 88.0]) {
          c.dot(x, y, 4, const Color(0xFF66778A));
        }
      }
  }
  c.restore();
}

/// The player's rickshaw seen from behind, about 300 wide and 300 tall, with
/// the road at y = 0.
void rickshawBehind(
  Canvas c, {
  required int hood,
  required int panel,
  required int trim,
  Color base = magenta,
  double t = 0,
}) {
  c.drawOval(
    Rect.fromCenter(center: const Offset(0, 0), width: 300, height: 30),
    fill(const Color(0x50100020)),
  );
  // Handlebar ends and the puller's shoulders peep out behind the hood.
  // Wheels.
  for (final s in [-1.0, 1.0]) {
    c.drawRRect(box(s * 118 - 11, -112, 22, 114, 11), fill(ink));
    c.drawRRect(box(s * 118 - 4, -96, 8, 82, 4), fill(const Color(0xFF9C8FA8)));
    c.inked(
      Path()
        ..moveTo(s * 98, -92)
        ..quadraticBezierTo(s * 104, -128, s * 124, -126)
        ..quadraticBezierTo(s * 142, -122, s * 140, -88)
        ..close(),
      gold,
      5,
    );
    c.dot(s * 120, -104, 5, magenta);
  }
  c.drawLine(const Offset(-110, -50), const Offset(110, -50), line(ink, 13));
  c.drawLine(const Offset(-108, -50), const Offset(108, -50), line(const Color(0xFFD9DDE6), 6));
  // Hood.
  final top = Path()
    ..moveTo(-98, -120)
    ..cubicTo(-112, -236, -78, -296, 0, -298)
    ..cubicTo(78, -296, 112, -236, 98, -120)
    ..close();
  c.drawPath(top, fill(base));
  c.save();
  c.clipPath(top);
  hoodPattern(c, hood, const Rect.fromLTRB(-112, -300, 112, -116), base, unit: 46);
  c.drawPath(
    Path()
      ..moveTo(-104, -120)
      ..cubicTo(-112, -236, -78, -290, 0, -292)
      ..cubicTo(-52, -276, -82, -220, -78, -120)
      ..close(),
    fill(const Color(0x26FFFFFF)),
  );
  c.drawRect(const Rect.fromLTRB(-112, -146, 112, -116), fill(const Color(0x33200030)));
  c.restore();
  c.drawPath(top, line(ink, 7));
  // Back plate.
  final plate = Path()
    ..moveTo(-104, -136)
    ..lineTo(104, -136)
    ..lineTo(94, -42)
    ..lineTo(-94, -42)
    ..close();
  c.save();
  c.clipPath(plate);
  backPanel(c, panel, const Rect.fromLTRB(-104, -136, 104, -42));
  c.restore();
  c.drawPath(plate, line(ink, 14));
  c.drawPath(plate, line(gold, 6));
  c.inkedBox(box(-60, -34, 120, 16, 5), leaf, 4);
  c.dot(-44, -26, 4, const Color(0xFFFF5A4D));
  c.dot(44, -26, 4, const Color(0xFFFF5A4D));
  _bigTrim(c, trim, t);
}

void _bigTrim(Canvas c, int trim, double t) {
  if (trim == 0) return;
  final rim = Path()
    ..moveTo(-98, -122)
    ..cubicTo(-112, -236, -78, -296, 0, -298)
    ..cubicTo(78, -296, 112, -236, 98, -122);
  final m = rim.computeMetrics().first;
  switch (trim) {
    case 1:
      for (var i = 0; i < 15; i++) {
        final x = -98 + i * 14.0, sway = sin(t * 2.4 + i * 0.7) * 3;
        final col = [magenta, gold, sky, leaf][i % 4];
        c.drawPath(
          Path()
            ..moveTo(x, -44)
            ..lineTo(x - 5 + sway, -14)
            ..lineTo(x + 5 + sway, -14)
            ..close(),
          fill(col),
        );
        c.dot(x, -42, 5, cream);
      }
    case 2:
      for (var i = 0; i < 34; i++) {
        final o = m.getTangentForOffset(m.length * (i + 0.5) / 34)!.position;
        c.dot(o.dx, o.dy, 10, const Color(0xFFD95B00));
        c.dot(o.dx, o.dy, 8, i.isEven ? const Color(0xFFFF8A00) : gold);
        c.dot(o.dx, o.dy, 3, const Color(0xFFD95B00));
      }
    case 3:
      for (var i = 0; i < 13; i++) {
        final tan = m.getTangentForOffset(m.length * (i + 0.5) / 13)!;
        c.save();
        c.translate(tan.position.dx, tan.position.dy);
        c.rotate(-tan.angle + sin(t * 3 + i) * 0.12);
        c.inked(
          Path()..addPolygon(const [Offset(-14, 0), Offset(14, 0), Offset(0, -26)], true),
          [leaf, magenta, gold, sky][i % 4],
          3.5,
        );
        c.restore();
      }
    default:
      for (var i = 0; i < 26; i++) {
        final o = m.getTangentForOffset(m.length * (i + 0.5) / 26)!.position;
        final on = (sin(t * 4 + i * 2.1) + 1) / 2;
        final col = [
          const Color(0xFFFFE96B),
          const Color(0xFFFF6FA8),
          const Color(0xFF7FF0FF),
        ][i % 3];
        c.dot(o.dx, o.dy, 13, col.withValues(alpha: 0.15 + on * 0.35));
        c.dot(o.dx, o.dy, 6.5, ink);
        c.dot(o.dx, o.dy, 5, Color.lerp(col, const Color(0xFFFFFFFF), on)!);
      }
  }
}
