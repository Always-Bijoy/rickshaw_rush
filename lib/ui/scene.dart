import 'dart:math';
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import 'art.dart';

/// One part of the city and its colours.
class Area {
  const Area(
    this.name,
    this.nameBn,
    this.skyTop,
    this.skyLow,
    this.far,
    this.near,
    this.path,
    this.road,
    this.jam,
    this.paint,
  );
  final String name, nameBn;
  final Color skyTop, skyLow, far, near;

  /// Footpath, ring road, the jammed street, road markings.
  final Color path, road, jam, paint;

  static const all = [
    Area(
      'Old Dhaka',
      'পুরান ঢাকা',
      Color(0xFFFF9466),
      Color(0xFFFFDC9A),
      Color(0xFFF0A08A),
      Color(0xFFE0567F),
      Color(0xFFF6D3A2),
      Color(0xFF6A5670),
      Color(0xFF80698A),
      Color(0xFFFFE2A8),
    ),
    Area(
      'New Market',
      'নিউ মার্কেট',
      Color(0xFF29B6D8),
      Color(0xFFC4F1EC),
      Color(0xFF7CCFD0),
      Color(0xFF0C8D94),
      Color(0xFFF3E3C0),
      Color(0xFF3E6373),
      Color(0xFF54798A),
      Color(0xFFE9F7E8),
    ),
    Area(
      'Shahbag',
      'শাহবাগ',
      Color(0xFFFF7FA6),
      Color(0xFFFFE0D0),
      Color(0xFFE9A0B4),
      Color(0xFF9C3D73),
      Color(0xFFF7D9CB),
      Color(0xFF7A5148),
      Color(0xFF94685C),
      Color(0xFFFFE6CF),
    ),
    Area(
      'Motijheel',
      'মতিঝিল',
      Color(0xFF5C8DF0),
      Color(0xFFD6E6FF),
      Color(0xFF9DB9EE),
      Color(0xFF3B5FB5),
      Color(0xFFE2DFE8),
      Color(0xFF4C5672),
      Color(0xFF636E8C),
      Color(0xFFFFF0B8),
    ),
    Area(
      'Gulshan',
      'গুলশান',
      Color(0xFF1C1447),
      Color(0xFF7B3A8E),
      Color(0xFF3B2A72),
      Color(0xFF241A55),
      Color(0xFF8E7BB8),
      Color(0xFF332C5C),
      Color(0xFF484077),
      Color(0xFFBFB4F2),
    ),
    Area(
      'Sadarghat',
      'সদরঘাট',
      Color(0xFFFF6A4D),
      Color(0xFFFFC861),
      Color(0xFFE88A5C),
      Color(0xFF8A2F55),
      Color(0xFFEFC98E),
      Color(0xFF1F5F6E),
      Color(0xFF327888),
      Color(0xFFD5F5EE),
    ),
  ];
}

/// Sky, buildings and tangled wires. Drawn 400 wide with the ground at 200.
void paintSkyline(Canvas c, Size size, int area) {
  final a = Area.all[area];
  c.drawRect(
    Offset.zero & size,
    Paint()..shader = ui.Gradient.linear(Offset.zero, Offset(0, size.height), [a.skyTop, a.skyLow]),
  );
  c.save();
  final k = max(size.width / 400, size.height / 200);
  c.translate((size.width - 400 * k) / 2, size.height - 200 * k);
  c.scale(k);
  _far(c, a, area);
  final near = fill(a.near), dim = fill(darker(a.near, 0.25)), lit = fill(lighter(a.near, 0.42));
  void block(double x, double w, double h, {bool windows = true}) {
    c.drawRect(Rect.fromLTWH(x, 200 - h, w, h), near);
    c.drawRect(Rect.fromLTWH(x - 2, 200 - h - 4, w + 4, 6), dim);
    if (!windows) return;
    for (var y = 200 - h + 10; y < 190; y += 15) {
      for (var u = x + 6; u < x + w - 8; u += 13) {
        c.drawRect(
          Rect.fromLTWH(u, y, 6, 8),
          area == 4 && ((u * 3 + y).round() % 4 != 0) ? fill(const Color(0xFFFFD36B)) : lit,
        );
      }
    }
  }

  switch (area) {
    case 0: // The pink river palace.
      block(-4, 66, 74);
      block(336, 70, 86);
      c.drawRect(const Rect.fromLTWH(92, 136, 216, 64), near);
      c.drawRect(const Rect.fromLTWH(164, 112, 72, 88), near);
      c.drawPath(
        Path()
          ..moveTo(168, 112)
          ..cubicTo(164, 72, 186, 62, 200, 48)
          ..cubicTo(214, 62, 236, 72, 232, 112),
        dim,
      );
      c.drawLine(const Offset(200, 50), const Offset(200, 34), line(darker(a.near, 0.25), 3));
      c.drawRect(const Rect.fromLTWH(88, 130, 224, 7), dim);
      for (var x = 102.0; x < 300; x += 22) {
        if (x > 156 && x < 226) continue;
        c.drawRRect(box(x, 148, 12, 26, 6), lit);
      }
      for (final x in [172.0, 193.0, 214.0]) {
        c.drawRRect(box(x, 124, 13, 34, 6.5), lit);
      }
      c.drawPath(
        Path()..addPolygon(const [
          Offset(150, 200),
          Offset(172, 166),
          Offset(228, 166),
          Offset(250, 200),
        ], true),
        dim,
      );
    case 1: // Market arches and awnings.
      block(18, 74, 104);
      block(300, 84, 116);
      c.drawRect(const Rect.fromLTWH(110, 104, 172, 96), near);
      c.drawPath(
        Path()..addPolygon(const [Offset(104, 106), Offset(196, 66), Offset(288, 106)], true),
        dim,
      );
      for (final x in [122.0, 172.0, 222.0]) {
        c.drawRRect(
          RRect.fromRectAndCorners(
            Rect.fromLTWH(x, 122, 46, 80),
            topLeft: const Radius.circular(23),
            topRight: const Radius.circular(23),
          ),
          lit,
        );
      }
      for (var i = 0; i < 27; i++) {
        final x = i * 15.0;
        c.drawRRect(
          RRect.fromRectAndCorners(
            Rect.fromLTWH(x, 164, 15, 17),
            bottomLeft: const Radius.circular(8),
            bottomRight: const Radius.circular(8),
          ),
          fill([magenta, cream, gold][i % 3]),
        );
      }
    case 2: // Flower stalls under big trees.
      block(-6, 84, 88);
      block(318, 92, 100);
      for (final (x, r) in [(118.0, 44.0), (204.0, 54.0), (286.0, 40.0)]) {
        c.drawRect(Rect.fromLTWH(x - 6, 130, 12, 70), dim);
        final top = 200 - r * 1.9;
        for (final (dx, dy, q) in [
          (-0.6, 0.1, 0.62),
          (0.6, 0.1, 0.62),
          (0.0, -0.25, 0.8),
          (0.0, 0.25, 0.7),
        ]) {
          c.drawCircle(Offset(x + dx * r, top + dy * r), r * q, fill(const Color(0xFF1C8A5F)));
        }
        for (var i = 0; i < 9; i++) {
          final q = i * 2.4;
          c.drawCircle(
            Offset(x + cos(q) * r * 0.75, top + sin(q) * r * 0.6),
            5,
            fill(const Color(0xFFFF4B3E)),
          );
        }
      }
      for (var i = 0; i < 26; i++) {
        flower(
          c,
          Offset(8 + i * 15.6, 188 + (i % 2) * 7),
          10,
          [gold, cream, const Color(0xFFFF4B3E)][i % 3],
          magenta,
        );
      }
    case 3: // Office towers and the water lily fountain.
      block(6, 52, 150);
      block(62, 46, 112);
      block(290, 48, 126);
      block(342, 56, 164);
      block(112, 34, 84);
      block(252, 34, 92);
      for (final (q, col) in [(-1.2, 0.0), (1.2, 0.0), (-0.65, 0.35), (0.65, 0.35), (0.0, 0.7)]) {
        c.save();
        c.translate(200, 192);
        c.rotate(q);
        c.drawPath(
          Path()
            ..moveTo(0, 0)
            ..quadraticBezierTo(-22, -40, 0, -78)
            ..quadraticBezierTo(22, -40, 0, 0),
          fill(lighter(const Color(0xFFFFC9DE), col)),
        );
        c.restore();
      }
      c.drawOval(const Rect.fromLTWH(140, 182, 120, 22), fill(sky));
    case 4: // Glass towers at night.
      c.drawCircle(const Offset(318, 46), 20, fill(const Color(0xFFFFF3C4)));
      block(10, 58, 136);
      block(74, 44, 168);
      block(124, 60, 104);
      block(196, 50, 150);
      block(252, 64, 118);
      block(322, 40, 146);
      block(366, 50, 98);
    default: // Launches on the river.
      c.drawCircle(const Offset(290, 96), 30, fill(const Color(0xFFFFF0A8)));
      c.drawRect(const Rect.fromLTWH(-100, 146, 600, 60), fill(const Color(0xFF2B8A9C)));
      for (var i = 0; i < 16; i++) {
        final x = (i * 53) % 400.0, y = 156.0 + (i * 11) % 40;
        c.drawLine(Offset(x, y), Offset(x + 22, y), line(const Color(0xFFFFD98A), 2.4));
      }
      for (final (x, s) in [(28.0, 1.0), (232.0, 0.72)]) {
        c.save();
        c.translate(x, 178);
        c.scale(s);
        c.drawPath(
          Path()..addPolygon(const [
            Offset(-14, -26),
            Offset(178, -26),
            Offset(160, 8),
            Offset(4, 8),
          ], true),
          near,
        );
        for (final (y, w) in [(-48.0, 150.0), (-70.0, 132.0), (-90.0, 84.0)]) {
          c.drawRect(Rect.fromLTWH(10, y, w, 20), fill(cream));
          c.drawRect(Rect.fromLTWH(6, y - 3, w + 8, 4), fill(magenta));
          for (var u = 17.0; u < w; u += 14) {
            c.drawRect(Rect.fromLTWH(u, y + 6, 7, 8), near);
          }
        }
        c.drawRect(const Rect.fromLTWH(56, -112, 16, 22), dim);
        c.restore();
      }
  }
  // Dhaka's wires.
  final wire = line(darker(a.near, 0.55), 1.6);
  for (final (y, sag) in [(58.0, 30.0), (63.0, 22.0), (70.0, 34.0), (74.0, 18.0)]) {
    c.drawPath(
      Path()
        ..moveTo(-160, y + 8)
        ..quadraticBezierTo(-60, y + sag, 40, y)
        ..quadraticBezierTo(200, y + sag * 1.5, 372, y - 4)
        ..quadraticBezierTo(460, y + sag, 560, y),
      wire,
    );
  }
  for (final x in [40.0, 372.0]) {
    c.drawRect(Rect.fromLTWH(x - 3, 46, 6, 160), fill(darker(a.near, 0.55)));
    c.drawRect(Rect.fromLTWH(x - 15, 56, 30, 4), fill(darker(a.near, 0.55)));
    c.drawCircle(Offset(x + 5, 78), 8, wire);
  }
  c.restore();
}

void _far(Canvas c, Area a, int seed) {
  final r = Random(seed * 7 + 3), p = fill(a.far);
  for (var x = -100.0; x < 500;) {
    final w = 22.0 + r.nextInt(30), h = 90.0 + r.nextInt(70);
    c.drawRect(Rect.fromLTWH(x, 200 - h, w, h), p);
    if (r.nextInt(3) == 0) c.drawRect(Rect.fromLTWH(x + 5, 200 - h - 9, 11, 10), p);
    x += w + r.nextInt(8);
  }
}

class SkylinePainter extends CustomPainter {
  const SkylinePainter(this.area);
  final int area;
  @override
  void paint(Canvas canvas, Size size) {
    canvas.clipRect(Offset.zero & size);
    paintSkyline(canvas, size, area);
  }

  @override
  bool shouldRepaint(SkylinePainter old) => old.area != area;
}
