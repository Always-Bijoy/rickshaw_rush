// Draws the app icon into build/. Run: flutter test tool/icon_test.dart
import 'dart:io';
import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rickshaw_rush/ui/art.dart';

void main() => testWidgets('icon', (t) async {
  await t.runAsync(() async {
    for (final front in [false, true]) {
      final rec = ui.PictureRecorder(), c = Canvas(rec);
      if (!front) {
        c.drawPaint(fill(const Color(0xFFFFB81F)));
        for (var i = 0; i < 14; i++) {
          final a = i * 2 * pi / 14;
          c.drawPath(
            Path()
              ..moveTo(512, 560)
              ..lineTo(512 + cos(a) * 1200, 560 + sin(a) * 1200)
              ..lineTo(512 + cos(a + 0.22) * 1200, 560 + sin(a + 0.22) * 1200)
              ..close(),
            fill(const Color(0xFFFF8A2B)),
          );
        }
        c.translate(512, 960);
        c.scale(2.95);
      } else {
        // Android's adaptive icon shows the middle two thirds.
        c.translate(512, 795);
        c.scale(1.9);
      }
      rickshawBehind(c, hood: 2, panel: 3, trim: 0);
      final img = await rec.endRecording().toImage(1024, 1024);
      final png = await img.toByteData(format: ui.ImageByteFormat.png);
      File('build/icon${front ? '_front' : ''}.png').writeAsBytesSync(png!.buffer.asUint8List());
    }
  });
});
